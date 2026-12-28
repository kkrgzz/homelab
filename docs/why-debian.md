[Homelab](../README.md) / Decisions

# Why I moved from Proxmox to Debian

**Decision** · I installed Debian 13 directly on the mini PC. I’ll use virtual machines where isolation is worth the extra work. The [installation guide](debian-installation.md) covers a rebuild. The [network setup and recovery guide](debian-networking.md) records how the host reconnected without Ethernet after a reboot.

## What changed

I installed Proxmox to learn virtualization. It let me experiment with services and get remote access working over Tailscale. The hardest part to reproduce turned out to be networking. I had set up multiple Wi-Fi profiles and wired connectivity, but I could no longer explain the setup without going back to my notes.

The other weak point was storage. During a Jellyfin trial, media access became unreliable. Uploads through a web file manager felt slow, and I spent a lot of time fixing permissions. I didn’t record transfer rates or logs, so the cause is still open.

## Service and network choices

| Need | Approach | How I’ll know it works |
| --- | --- | --- |
| Move between networks | NetworkManager with DHCP, saved Wi-Fi networks and a preferred wired route | Boot without a cable, connect Ethernet, then unplug it and reconnect remotely. |
| Manage the server without a desktop | [Cockpit and SSH over Tailscale](remote-access.md) | Reach the server from a phone on mobile data without opening a router port. |
| Try and remove apps | One Docker Compose project per app, managed through [Dockge](../services/dockge/README.md) | Remove a test project and verify the study app still has its saved data. |
| Copy media from Windows | A [password-protected Samba share](storage-and-recovery.md#prevent-a-silent-write-to-the-wrong-drive) | Copy one file, play it in Jellyfin and confirm the player cannot modify it. |
| Run an agent using a model API | A separate KVM guest with its own workspace | Check that the guest has no media mounts, host credentials or Docker socket. |

The desktop’s wired connection ends at the home router. The mini PC still needs a reliable wireless path. On a typical Wi-Fi client connection, bridging multiple guest devices can require extra routing or NAT. With the main apps on Debian, I can use [libvirt’s NAT network](https://libvirt.org/formatnetwork.html#nat-based-network) for outbound traffic from a guest. Inbound access and restrictions on guest access to home devices need separate rules.

## Trade-offs

Proxmox puts guest consoles, snapshots and backups in one place. With Debian I’ll be responsible for documenting how each app stores and restores its data. Compose projects share a Docker host, so I’ll use a disposable VM for experiments that need broad privileges.

I’d reconsider Proxmox if managing several independent VMs becomes the main use of the server. The [network measurements](network-baseline.md) showed that changing the Wi-Fi settings already improved throughput and latency on Proxmox. I chose Debian to simplify day-to-day management.

## Implementation references

- [Debian 13 release information](https://www.debian.org/releases/trixie/) and [Debian wireless networking](https://wiki.debian.org/WiFi/HowToUse)
- [NetworkManager connection settings](https://networkmanager.dev/docs/api/latest/nm-settings-dbus.html) and [Proxmox networking models](https://github.com/proxmox/pve-docs/blob/master/pve-network.adoc)
- [Cockpit on Debian](https://cockpit-project.org/running.html) and [Dockge’s Compose workflow](https://github.com/louislam/dockge)
- [Hermes Agent security model](https://github.com/NousResearch/hermes-agent/blob/main/SECURITY.md)
