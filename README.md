# Homelab

A headless Debian 13 mini PC on home Wi-Fi. I use it to learn about self-hosting and to try new apps. My goal is to keep our German study sessions running even if I remove an experiment or unplug the media disk.

## Running today

| Task | How I do it |
| --- | --- |
| Connect to the host | [NetworkManager](docs/debian-networking.md) brings up Wi-Fi. I use [OpenSSH](docs/remote-access.md) on the LAN or over Tailscale. |
| Check the host, logs and disks | [Cockpit](services/cockpit/README.md) on the private HTTPS address, port **8443**. |
| Manage Compose projects | [Dockge](services/dockge/README.md) on the same host, port **443**. I can also use Docker Compose over SSH. |

Both panels use [Tailscale Serve](docs/remote-access.md#private-https-for-the-panels). The study app, Jellyfin, Samba and the Hermes VM are still planned.

## Rebuild order

1. **Prepare the host.** Read [why I moved from Proxmox](docs/why-debian.md), then follow the [Debian installation guide](docs/debian-installation.md). Verify the backups before erasing any disk.
2. **Get back online.** Set up [Wi-Fi and Ethernet](docs/debian-networking.md) and [remote access from Windows](docs/remote-access.md). Test a second SSH session before relying on it.
3. **Install the panels.** Follow the [Cockpit](services/cockpit/README.md#fresh-installation) and [Docker Engine and Dockge](services/dockge/README.md#docker-engine) guides. Each one includes its own checks and recovery steps.
4. **Restore one app at a time.** Use the [directory layout](docs/docker-directory-layout.md) to locate its files and the [recovery plan](docs/storage-and-recovery.md) to check the restored data. Record each deployment with the [service template](services/TEMPLATE.md).

## Next checks

- [ ] Restore the study app into an isolated test project and verify saved progress.
- [ ] Test SSH and both panels from another network, then repeat after an unattended boot when the local console is available.
- [ ] Run the [Wi-Fi fallback and cable tests](docs/debian-networking.md#acceptance-tests).
- [ ] Compare [real file transfers](docs/network-baseline.md#compare-file-transfers-and-storage) to NVMe and USB using the same client.
- [ ] Confirm that [a missing USB disk](docs/storage-and-recovery.md#prevent-a-silent-write-to-the-wrong-drive) cannot redirect media uploads onto the SSD.

<details>
<summary>Completed migration steps</summary>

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

</details>

## Hardware

| Component | Installed hardware |
| --- | --- |
| Processor and graphics | AMD Ryzen 5 6600H with Radeon 660M |
| Memory | 2 × 12 GB installed. Debian reported 20.26 GiB usable and the GPU reported 3 GiB of VRAM. |
| Internal drive | 1 TB Samsung NVMe SSD |
| External drive | 2 TB Seagate USB HDD, currently disconnected |
| Wi-Fi | Intel AX210, Wi-Fi 6E, 2×2, up to 160 MHz |
| Ethernet | Realtek RTL8125, 2.5 GbE |

The [network measurements](docs/network-baseline.md) document the original Proxmox host. Debian reconnected on 5 GHz at 80 MHz with power saving off. I still need to repeat the transfer tests on Debian.

## System layout

```mermaid
flowchart TD
    subgraph live["Running"]
        PC["Desktop"] -->|Ethernet| Router["Home router"]
        Router -->|Wi-Fi| Host["Debian 13 on NVMe"]
        Admin["Admin device"] -->|Tailscale| Host
        Host --> SSH["OpenSSH"]
        Host --> Serve["Tailscale Serve"]
        Serve -->|HTTPS 8443| Cockpit["Cockpit"]
        Serve -->|HTTPS 443| Dockge["Dockge"]
        Dockge --> Docker["Docker Engine"]
    end
    subgraph planned["Planned"]
        Study["Study app"] --> SSD["Application data on NVMe"]
        Jellyfin["Jellyfin"] -->|Settings and cache| SSD
        Jellyfin -->|Read only| Media["USB media library"]
        Share["Samba"] -->|Authenticated writes| Media
        VM["KVM guest for Hermes Agent"]
    end
    Docker -.-> Study
    Docker -.-> Jellyfin
    Host -.-> Share
    Host -.-> VM
```

## What stays private

This repository holds notes and sanitized examples. Real network profiles, host addresses, credentials, private application code and backups stay outside Git. The [ignore rules](.gitignore) cover local files such as `.env`, `interfaces` and `*.conf.pre-serve`. They cannot protect secrets pasted into a tracked document. Before publishing, I check untracked files with `git status --short` and review `git diff --cached`. [GitHub’s guidance on sensitive data](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/removing-sensitive-data-from-a-repository) covers accidental publication.
