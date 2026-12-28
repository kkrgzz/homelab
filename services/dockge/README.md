[Homelab](../../README.md) / Dockge

# Docker Engine and Dockge on Debian 13

I keep each application in a [separate Compose project](../../docs/docker-directory-layout.md#keeping-experiments-separate) so I can remove an experiment independently. Dockge lets me edit the Compose files in a browser. If the panel is down, I can still check a project over SSH with `sudo docker compose -f /opt/stacks/<project>/compose.yaml ps`.

## Docker Engine

On Debian 13 amd64, follow [Docker’s apt repository instructions](https://docs.docker.com/engine/install/debian/#install-using-the-repository) through the installation of the Engine, CLI, containerd, Buildx and Compose plugin. Review any existing container workloads before replacing conflicting packages. I use `sudo` because [Docker group membership grants root-level privileges](https://docs.docker.com/engine/install/linux-postinstall/).

```bash
sudo docker version --format 'Engine {{.Server.Version}}'
sudo docker compose version
sudo docker run --rm hello-world
systemctl is-enabled docker
ss -ltn 'sport = :5001'
```

On 2026-12-27 the server reported Engine 29.10.2 and Compose v5.8.1. The test image ran successfully, Docker was enabled at boot and TCP 5001 had no listener.

## First installation

Use this installer only on a fresh host with port 5001 free. If you have a backup of this panel, [restore it instead](#restore-an-existing-installation).

I adapted the [upstream Dockge configuration](https://github.com/louislam/dockge/blob/master/compose.yaml) to [publish port 5001 on loopback](https://docs.docker.com/engine/network/port-publishing/). Dockge controls the Docker daemon through its socket. Only trusted administrators should have access. The files under `/opt` live on the internal SSD.

| Host path | Purpose | Recovery |
| --- | --- | --- |
| `/opt/dockge/compose.yaml` | Starts the management panel independently of the projects it manages | Keep a copy of the deployed file and record the image version. |
| `/opt/dockge/data` | Dockge accounts and settings | Stop Dockge before making a private backup. |
| `/opt/stacks` | One directory per project, with Compose files and private environment files | Back up privately. Include application volumes and database exports separately. |
| `/var/run/docker.sock` | Access to the [Docker daemon](https://docs.docker.com/engine/security/#docker-daemon-attack-surface) | Docker recreates this socket. |

Review [compose.yaml](compose.yaml) and [install.sh](install.sh). The installer stops if either `/opt/dockge` or `/opt/stacks` already exists. It checks the Compose file, creates the directories and starts Dockge. Both sides of the stacks mount must use the same absolute path.

Open Windows PowerShell in the repository root, where `services\dockge` exists. Use the [SSH shortcut](../../docs/remote-access.md#windows-shortcut) or a verified `user@host` to copy just these two files to a temporary directory on Debian. Enter the sudo password only at the terminal prompt.

```powershell
$serverAlias = Read-Host 'SSH alias or user@host'
$stage = ssh.exe $serverAlias 'mktemp -d'
if ($LASTEXITCODE -ne 0 -or $stage -cnotmatch '^/tmp/tmp\.[A-Za-z0-9]+$') {
    throw 'Could not create a temporary directory on Debian.'
}
scp.exe .\services\dockge\compose.yaml .\services\dockge\install.sh "${serverAlias}:$stage/"
if ($LASTEXITCODE -ne 0) { throw 'Copy failed.' }
ssh.exe -t $serverAlias "bash $stage/install.sh"
if ($LASTEXITCODE -ne 0) { throw 'Check the deployment on Debian before retrying.' }
```

### First sign-in from Windows

Run this from PowerShell and keep the window open while using the panel.

```powershell
$serverAlias = Read-Host 'SSH alias or user@host'
ssh.exe -N -o ExitOnForwardFailure=yes -L 127.0.0.1:5001:127.0.0.1:5001 $serverAlias
```

Open `http://127.0.0.1:5001` on Windows. The [SSH tunnel](https://man.openbsd.org/ssh.1#L) forwards this local port to the mini PC. On a fresh installation, create the first Dockge administrator with a unique password. After a restore, sign in with the existing account. If a restored panel asks to create its first administrator, stop and check the data mount. Close the tunnel with Ctrl+C when finished.

## Private HTTPS access

After the first sign-in, follow the [shared Serve checks](../../docs/remote-access.md#private-https-for-the-panels). I reserve HTTPS port **443** for Dockge and [8443 for Cockpit](../cockpit/README.md#private-https-access). If another route already uses 443, resolve the conflict before continuing.

```bash
sudo tailscale serve --bg --https=443 http://127.0.0.1:5001
sudo tailscale serve status
```

Look for `tailnet only` and `/ proxy http://127.0.0.1:5001`. Open the full HTTPS URL on an authorized client. Check the dashboard and bookmark it. The SSH tunnel can stay closed.

To remove just this route, check that 443 still serves only Dockge, run `sudo tailscale serve --https=443 off` and inspect the status again. The [SSH tunnel](#first-sign-in-from-windows) remains available.

## Verification and recovery

```bash
sudo docker compose -f /opt/dockge/compose.yaml ps
sudo docker compose -f /opt/dockge/compose.yaml port dockge 5001
```

| Check on 2026-12-27 | Result |
| --- | --- |
| Container and port | `louislam/dockge:1` was healthy. Only `127.0.0.1:5001` was published. |
| Windows SSH tunnel | The page returned HTTP 200 and I created the first administrator. |
| HTTPS at home | The first request timed out. Subsequent requests returned HTTP 200 over TLS 1.3 with a verified Let's Encrypt certificate. The secure WebSocket completed the Engine.IO handshake. I signed in and the dashboard loaded. |

The [off-site and cold boot checks](../../docs/remote-access.md#checks-outside-the-home) still need recording.

### If setup stopped partway

Check `sudo docker info` and `sudo ls -ld /opt/dockge /opt/dockge/data /opt/stacks /opt/dockge/compose.yaml`. Inspect any existing directories before proceeding. The installer will refuse to overwrite them. Keep existing data intact.

If the Compose file and directories are in place, inspect `sudo docker compose -f /opt/dockge/compose.yaml logs --tail 50` locally. Fix the cause, then run the [startup checks below](#start-the-panel-and-check-it). If an installation was interrupted before copying the file, compare the paths with [install.sh](install.sh) and complete only the missing steps. On a previously used host, recover missing files from backup first.

## Restore an existing installation

This is the recovery procedure I plan to test. Docker Engine and Compose must be available on the replacement host. Skip the fresh installer.

1. **Back up the original.** Record the deployed image digest because the `:1` tag can change. Pause project edits and stop only Dockge with `sudo docker compose -f /opt/dockge/compose.yaml stop`. Save `/opt/dockge/` including its data and `/opt/stacks/` including hidden environment files, preserving ownership and permissions. Restart the original panel with `sudo docker compose -f /opt/dockge/compose.yaml start` if it is still needed.
2. **Protect application data separately.** Stopping this panel leaves application containers running. Follow the [backup checklist](../../docs/storage-and-recovery.md#before-a-rebuild) for their databases, uploads and volumes. Keep private copies off the host.
3. **Restore onto an empty target.** Keep [the 443 route](#private-https-access) off during recovery. Use the same absolute paths and saved permissions. Use `sudo ls -ld /opt/dockge /opt/dockge/data /opt/stacks /opt/dockge/compose.yaml` to compare ownership and modes with the backup. The initial directory mode was `0750` and the file mode was `0640`. Verify that the account data is present and the Compose file uses the intended image and loopback port before starting Docker Compose.

### Start the panel and check it

```bash
sudo docker compose -f /opt/dockge/compose.yaml config --quiet &&
  sudo docker compose -f /opt/dockge/compose.yaml up -d --wait --wait-timeout 120
```

Repeat the [health and port checks](#verification-and-recovery). Use the [SSH tunnel](#first-sign-in-from-windows) to check the administrator login and project list before restoring HTTPS. Restore and verify each application separately before starting it.
