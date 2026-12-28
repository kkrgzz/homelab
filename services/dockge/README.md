[Homelab](../../README.md) / Dockge

# Docker Engine and Dockge on Debian 13

I want to be able to remove an experiment without interrupting the study app. Each application gets a separate directory and Compose project. Dockge lets me edit the Compose files in a browser. If the panel is down, I can still check a project over SSH with `sudo docker compose -f /opt/stacks/<project>/compose.yaml ps`.

## Docker Engine

On Debian 13 amd64, follow [Docker’s apt repository instructions](https://docs.docker.com/engine/install/debian/#install-using-the-apt-repository) through the installation of the Engine, CLI, containerd, Buildx and Compose plugin. Review any existing container workloads before replacing conflicting packages. I use `sudo` because [Docker group membership grants root-level privileges](https://docs.docker.com/engine/install/linux-postinstall/).

```bash
sudo docker version --format 'Engine {{.Server.Version}}'
sudo docker compose version
sudo docker run --rm hello-world
systemctl is-enabled docker
ss -ltn 'sport = :5001'
```

On 2026-12-27 the server reported Engine 29.10.2 and Compose v5.8.1. The test image ran successfully, Docker was enabled at boot and TCP 5001 had no listener.

## First installation

I adapted the [upstream Dockge configuration](https://github.com/louislam/dockge/blob/master/compose.yaml) to [publish port 5001 on loopback](https://docs.docker.com/engine/network/port-publishing/). Dockge controls the Docker daemon through its socket. Only trusted administrators should have access. The files under `/opt` live on the internal SSD.

| Host path | Purpose | Recovery |
| --- | --- | --- |
| `/opt/dockge/compose.yaml` | Starts the management panel independently of the projects it manages | Keep a copy of the deployed file and record the image version. |
| `/opt/dockge/data` | Dockge accounts and settings | Stop Dockge before making a private backup. |
| `/opt/stacks` | One directory per project, with Compose files and private environment files | Back up privately. Include application volumes and database exports separately. |
| `/var/run/docker.sock` | Access to the [Docker daemon](https://docs.docker.com/engine/security/#docker-daemon-attack-surface) | Docker recreates this socket. |

Review [compose.yaml](compose.yaml) and [install.sh](install.sh). The installer stops if either destination directory already exists. It checks the Compose file, creates the directories and starts Dockge. Both sides of the stacks mount must use the same absolute path.

From the repository root in Windows PowerShell, use the [SSH shortcut](../../docs/debian-networking.md#windows-shortcut) to copy just these two files to a temporary directory on Debian. Enter the sudo password only at the terminal prompt.

```powershell
$serverAlias = Read-Host 'Local SSH alias'
$stage = ssh.exe $serverAlias 'mktemp -d'
if ($LASTEXITCODE -ne 0 -or $stage -cnotmatch '^/tmp/tmp\.[A-Za-z0-9]+$') {
    throw 'Could not create a temporary directory on Debian.'
}
scp.exe .\services\dockge\compose.yaml .\services\dockge\install.sh "${serverAlias}:$stage/"
if ($LASTEXITCODE -ne 0) { throw 'Copy failed.' }
ssh.exe -t $serverAlias "bash $stage/install.sh"
```

### First sign-in from Windows

Run this from PowerShell and keep the window open while using the panel.

```powershell
$serverAlias = Read-Host 'Local SSH alias'
ssh.exe -N -o ExitOnForwardFailure=yes -L 127.0.0.1:5001:127.0.0.1:5001 $serverAlias
```

Open `http://127.0.0.1:5001` on Windows. The [SSH tunnel](https://man.openbsd.org/ssh.1#L) forwards this local port to the mini PC. Create the first Dockge administrator with a unique password. Close the tunnel with Ctrl+C when finished.

## Private HTTPS access

For daily use, I bookmark the full HTTPS URL printed by `sudo tailscale serve status`. I can close the SSH tunnel. The browser connects to [Tailscale Serve](https://tailscale.com/docs/features/tailscale-serve) on TCP 443. Serve terminates TLS and forwards requests to Dockge on the same host at `http://127.0.0.1:5001`. Docker keeps the port on loopback.

Before enabling Serve, create the Dockge administrator, check the device name and review which users can reach the server on TCP 443. [Certificate Transparency logs](https://tailscale.com/docs/how-to/set-up-https-certificates#machine-names-in-the-public-ledger) make the full DNS name public. Access to the panel still depends on the tailnet policy and the Dockge login.

On Debian, inspect the existing routes with `sudo tailscale serve status`. I started with an empty configuration. If another application already uses the root path on HTTPS port 443, resolve that conflict first.

```bash
sudo tailscale serve --bg --https=443 http://127.0.0.1:5001
sudo tailscale serve status
```

If prompted, follow the private approval link for Serve and HTTPS. Leave Funnel off. Confirm that the status shows `tailnet only` and that the root path points to `http://127.0.0.1:5001`. Use the full DNS name in the URL so the browser can verify the certificate. Keep the URL and approval links out of Git.

The [background setting](https://tailscale.com/docs/reference/tailscale-cli/serve#effects-of-rebooting-and-restarting) persists across restarts. To remove this site's dedicated HTTPS listener, check that it still serves only Dockge, then run `sudo tailscale serve --https=443 off`. Verify with `sudo tailscale serve status`. The [SSH tunnel](#first-sign-in-from-windows) remains available for recovery.

## Verification and recovery

```bash
sudo docker compose -f /opt/dockge/compose.yaml ps
sudo docker compose -f /opt/dockge/compose.yaml port dockge 5001
```

On 2026-12-27 the container running `louislam/dockge:1` reported healthy. Docker published only `127.0.0.1:5001`, and the Windows client received the Dockge page through the SSH tunnel with HTTP 200. The image tag can change over time.

For the HTTPS test from Windows at home, the first request timed out. Subsequent requests returned the Dockge page with HTTP 200. The client verified the Let's Encrypt certificate against the full DNS name and negotiated TLS 1.3. The secure WebSocket opened and completed the Engine.IO handshake. I signed in with my existing Dockge account and the dashboard loaded without a certificate warning.

Access from another network and recovery after an unattended reboot remain untested.

If startup fails after the directories were created, inspect `sudo docker compose -f /opt/dockge/compose.yaml logs --tail 50` locally. Fix the cause and retry with `sudo docker compose -f /opt/dockge/compose.yaml up -d --wait`. Retain the data directories.

To stop just the panel, run `sudo docker compose -f /opt/dockge/compose.yaml stop`. This leaves the separate application projects running. For a rebuild, restore the private backups with their original permissions and the same absolute paths before starting the panel.
