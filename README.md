# Homelab

I run a home server on a mini PC that connects over Wi-Fi. I want to try new Docker apps without interrupting the app we use to study German. I also want to be able to move house, reconnect the server and find my files without having to reconstruct the network setup.

**Current state** · Proxmox VE is running. In the [pre-migration network tests](docs/network-baseline.md), uploads to the mini PC reached 626 Mbit/s over the LAN and 301 Mbit/s over Tailscale in the same session. I’ll use the LAN for large transfers at home and keep Tailscale for remote access.

**Next step** · [Test Wi-Fi from a live USB and prepare headless Debian 13](docs/debian-networking.md). The Debian profiles still need a cold boot test on this mini PC.

## What I’m documenting

| Question | Guide |
| --- | --- |
| Why change a working Proxmox setup? | [Choosing Debian for a Wi-Fi homelab](docs/why-debian.md) |
| How will the server reconnect after a reboot or a move? | [Debian networking, Wi-Fi fallback and Ethernet preference](docs/debian-networking.md) |
| Were slow uploads caused by Wi-Fi, Tailscale or storage? | [A repeatable transfer test](docs/network-baseline.md) |
| What should keep working if the USB drive disappears? | [Storage and recovery](docs/storage-and-recovery.md) |
| How will I record the next service I deploy? | [Service notes template](services/TEMPLATE.md) |

## Hardware

| Component | Installed hardware |
| --- | --- |
| Processor | AMD Ryzen 5 6600H |
| Memory | 24 GB |
| Internal drive | 1 TB Samsung NVMe SSD |
| External drive | 2 TB Seagate USB HDD |
| Network | Wi-Fi 6E and 2.5 GbE |

## Proposed layout

```mermaid
flowchart TD
    PC["Desktop on Ethernet"] --> Router["Home router"]
    Router -->|Wi-Fi| Host["Debian 13 on the mini PC"]
    Admin["Remote admin device"] -->|Tailscale| Host
    Host --> Tools["Cockpit and SSH"]
    Host --> Docker["Docker Compose and Dockge"]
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
- [ ] Compare actual file copies to the NVMe and USB disk, keeping the network path and client the same.
- [ ] Test the mini PC’s Wi-Fi adapter from a [Debian live USB](https://www.debian.org/CD/live/) without starting the installer.
- [ ] Verify local console access and save the current network configuration privately before replacing the host.
- [ ] After installation, [verify Wi-Fi power saving, reconnection, Ethernet preference and remote access](docs/debian-networking.md#acceptance-tests).
- [ ] Restore the study app from a separate backup and check saved progress.
- [ ] Confirm that a missing USB disk cannot redirect media uploads onto the SSD.

## What stays private

Only sanitized examples belong here. I keep real configuration files, keys, Wi-Fi profiles, device addresses, private application code and backups outside the repository. Before publishing, I review the staged changes with `git diff --cached` and check new files separately. [GitHub’s guidance on sensitive data](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/removing-sensitive-data-from-a-repository) covers what to do if a secret enters the history.
