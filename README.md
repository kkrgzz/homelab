# Homelab

I run a home server on a mini PC that connects over Wi-Fi. I want to try new Docker apps without interrupting the app we use to study German. I also want to be able to move house, reconnect the server and find my files without having to reconstruct the network setup.

**Current state** · The mini PC runs headless Debian 13. After a [reboot with NetworkManager](docs/debian-networking.md#first-reboot), it reconnected on 5 GHz with an 80 MHz channel and Wi-Fi power saving off. SSH works on the LAN.

**Remote access** · Tailscale Serve provides two private HTTPS endpoints on the same host. [Cockpit](services/cockpit/README.md#private-https-access) uses port 8443 and [Dockge](services/dockge/README.md#private-https-access) uses port 443. I tested both from Windows at home and keep [SSH](docs/debian-networking.md#remote-access) available for recovery. Off-site access still needs a test.

**Application management** · Dockge runs as its own Compose project on the internal SSD. I keep application projects in a separate directory so I can manage them from the command line if the panel is unavailable.

## What I’m documenting

| Question | Guide |
| --- | --- |
| Why change a working Proxmox setup? | [Choosing Debian for a Wi-Fi homelab](docs/why-debian.md) |
| How will the server reconnect after a reboot or a move? | [Debian networking, Wi-Fi fallback and Ethernet preference](docs/debian-networking.md) |
| How do I reach the management panel and check its certificate? | [Cockpit over Tailscale](services/cockpit/README.md) |
| How do I set up Docker and manage Compose projects? | [Docker Engine and Dockge](services/dockge/README.md) |
| Where do Compose files, application data and backups go? | [Docker directory layout](docs/docker-directory-layout.md) |
| Were slow uploads caused by Wi-Fi, Tailscale or storage? | [A repeatable transfer test and the Proxmox baseline](docs/network-baseline.md) |
| What should keep working if the USB drive disappears? | [Storage and recovery](docs/storage-and-recovery.md) |
| How will I record the next service I deploy? | [Service notes template](services/TEMPLATE.md) |

## Hardware

| Component | Installed hardware |
| --- | --- |
| Processor | AMD Ryzen 5 6600H |
| Memory | 24 GB |
| Internal drive | 1 TB Samsung NVMe SSD |
| External drive | 2 TB Seagate USB HDD |
| Wi-Fi | Intel AX210, Wi-Fi 6E, 2×2, up to 160 MHz |
| Ethernet | Realtek RTL8125, 2.5 GbE |

## Proposed layout

```mermaid
flowchart TD
    PC["Desktop on Ethernet"] --> Router["Home router"]
    Router -->|Wi-Fi| Host["Debian 13 on the mini PC"]
    Admin["Remote admin device"] -->|Tailscale| Host
    Host --> SSH["SSH"]
    Host --> Serve["Tailscale Serve"]
    Serve -->|HTTPS 8443| Cockpit["Cockpit"]
    Serve -->|HTTPS 443| Dockge["Dockge"]
    Dockge --> Docker["Docker Compose"]
    Host --> Share["Samba media share"]
    Host --> VM["KVM guest for Hermes Agent"]
    Docker --> Study["Study app"]
    Docker --> Jellyfin["Jellyfin"]
    Study --> SSD["NVMe storage"]
    Jellyfin -->|Settings and cache| SSD
    Jellyfin -->|Read only| Media["Media folder on USB disk"]
    Share -->|Authenticated writes| Media
```

The goal is to keep the study app running even with the USB drive unplugged. I still need to test that behavior after a cold boot.

## Migration checklist

- [x] Record TCP throughput in both directions over the LAN and Tailscale before changing the OS.
- [x] Compare Wi-Fi channel widths, idle latency and [internet latency with router QoS](docs/network-baseline.md#router-qos-under-upload-load).
- [x] Install Debian 13 using the amd64 netinst image and verify local SSH access.
- [x] Back up the Debian network configuration and move Wi-Fi from ifupdown to NetworkManager.
- [x] Verify the preferred profile, operating channel width and power saving after a reboot.
- [x] Connect Debian to Tailscale and compare the SSH host key with the saved LAN key.
- [x] Open a Debian shell from Windows over Tailscale using public key authentication.
- [x] Test the initial Cockpit login from Windows using the server’s Tailscale address.
- [x] Install Docker Engine and Compose, then run the test container.
- [x] Start Dockge, check its health and reach its web interface over SSH.
- [x] Enable private HTTPS for Dockge and verify its certificate and WebSocket connection from Windows.
- [x] Move Cockpit to private HTTPS on 8443, test its terminal and close direct access to 9090.
- [ ] Repeat the SSH login from outside the home network after an unattended boot.
- [ ] Run the remaining [cold boot, fallback and cable tests](docs/debian-networking.md#acceptance-tests).
- [ ] Compare actual file copies to the NVMe and USB disk, keeping the network path and client the same.
- [ ] Restore the study app from a separate backup and check saved progress.
- [ ] Confirm that a missing USB disk cannot redirect media uploads onto the SSD.

## What stays private

Only sanitized examples belong here. I keep real configuration files, keys, Wi-Fi profiles, device addresses, private application code and backups outside the repository. Before publishing, I review the staged changes with `git diff --cached` and check new files separately. [GitHub’s guidance on sensitive data](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/removing-sensitive-data-from-a-repository) covers what to do if a secret enters the history.
