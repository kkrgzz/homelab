[Homelab](../../README.md) / Cockpit

# Cockpit on Debian 13

I use Cockpit to check the mini PC’s health, logs, network and disks from a browser. SSH stays available for recovery, especially when working on the Wi-Fi connection that carries both sessions.

## Private HTTPS access

On a trusted device connected to Tailscale, open the full HTTPS URL on port **8443** from `sudo tailscale serve status`. Sign in with a regular Debian account. [Dockge](../dockge/README.md#private-https-access) uses port **443** on the same host. Neither panel requires an open SSH window.

| Connection | Endpoint | Certificate check |
| --- | --- | --- |
| Browser to Tailscale Serve | HTTPS on TCP 8443, restricted to the tailnet | The browser verifies the certificate for the full DNS name. Stop on any warning. |
| Serve to Cockpit on the mini PC | HTTPS at `127.0.0.1:9090` | [`https+insecure`](https://tailscale.com/docs/reference/tailscale-cli/serve#ignore-invalid-and-self-signed-certificate-checks) skips verification of Cockpit’s self-signed certificate on this local connection only. |

Use the [shared HTTPS checklist](../../docs/remote-access.md#private-https-for-the-panels) to review certificate disclosure and restrict 8443 to trusted administrators before starting Serve.

## Fresh installation

I installed [Cockpit from Debian stable](https://packages.debian.org/trixie/cockpit) with the NetworkManager and storage modules. The file manager had no installation candidate in the configured repositories. I left the repositories unchanged.

On a fresh host, [connect Debian to Tailscale](../../docs/remote-access.md#join-the-tailnet) first. Review `sudo tailscale serve status` and `ss -ltn 'sport = :9090 or sport = :8443'` for conflicts. Use the following steps on a new installation where both ports are free. The [socket override](https://docs.cockpit-project.org/cockpit-guide/370/guide/listen.html) goes in place before package installation so Cockpit listens only on loopback from the first start.

```bash
(
  set -eo pipefail
  sudo apt-get update
  dir=/etc/systemd/system/cockpit.socket.d
  sudo install -d "$dir"
  sudo test ! -e "$dir/20-serve.conf" || { echo 'Review existing override'; exit 1; }
  printf '%s\n' '[Socket]' 'ListenStream=' 'ListenStream=127.0.0.1:9090' |
    sudo tee "$dir/20-serve.conf" >/dev/null
  sudo systemctl daemon-reload
  sudo apt-get --no-remove install cockpit cockpit-networkmanager cockpit-storaged openssl
  sudo systemctl enable --now cockpit.socket
)
```

The empty `ListenStream=` clears inherited listeners. Run `ss -ltn 'sport = :9090'` and confirm that the only local address is `127.0.0.1:9090`. Then configure the [persistent Serve route](https://tailscale.com/docs/reference/tailscale-cli/serve#effects-of-rebooting-and-restarting).

```bash
sudo tailscale serve --bg --https=8443 https+insecure://127.0.0.1:9090
sudo tailscale serve status
```

Confirm that 8443 reports `tailnet only` and `/ proxy https+insecure://127.0.0.1:9090`. Sign in and run `whoami` in the browser terminal. Check that the dashboard and terminal both respond.

<details>
<summary>Migration from the original listener</summary>

I originally bound Cockpit directly to the host’s Tailscale IPv4 address on port 9090. From a separate SSH session I temporarily added the loopback listener without clearing the old one. I started Serve on 8443, signed in and tested the browser terminal before retiring direct access.

I kept the original file as `10-homelab.conf.pre-serve` in `/etc/systemd/system/cockpit.socket.d/` on the host. The active `20-serve.conf` now clears the inherited listeners and selects loopback as in the fresh installation above. After changing the socket, I used SSH to reload systemd, stop the old service and socket, and start the socket again. This interrupts active Cockpit sessions.

</details>

## Verification

```bash
systemctl is-enabled cockpit.socket
systemctl is-active cockpit.socket
ss -ltn 'sport = :9090'
sudo tailscale serve status
```

| Check on 2026-12-27 | Result |
| --- | --- |
| Debian packages | Cockpit and its web service reported `337-1+deb13u2`. |
| Sign-in on 8443 | The dashboard opened without a certificate warning. The browser terminal returned my regular Debian username for `whoami`. |
| Final socket | Debian showed only `127.0.0.1:9090`. A direct connection from Windows to the Tailscale IPv4 address on port 9090 was refused. |
| HTTPS after the switch | Both panels returned HTTP 200 over TLS 1.3. The client verified the Let's Encrypt certificate for the host. Both Serve routes reported `tailnet only`. |

The [off-site and cold boot checks](../../docs/remote-access.md#checks-outside-the-home) still need recording.

## Recovery and removal

If the page stops loading, use SSH to check the socket and Serve status above. Inspect `sudo journalctl -u cockpit.socket -u cockpit.service -n 40 --no-pager` locally. If only the Serve route is missing and 8443 is free, repeat the Serve command. If the socket settings need repair, restore the loopback override first, then run these commands from SSH.

```bash
sudo systemctl daemon-reload
sudo systemctl stop cockpit.service cockpit.socket
sudo systemctl start cockpit.socket
```

After checking that 8443 is still dedicated to Cockpit, remove its HTTPS listener with `sudo tailscale serve --https=8443 off`. Confirm that Dockge still appears on 443. Avoid resetting the entire Serve configuration. To take Cockpit offline as well, run `sudo systemctl disable --now cockpit.socket` and `sudo systemctl stop cockpit.service`. Verify that TCP 9090 has no listener.
