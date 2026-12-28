[Homelab](../README.md) / Installation

# Installing headless Debian 13

I replaced Proxmox on the internal Samsung NVMe with Debian 13.8.0 using the amd64 netinst image. The external USB hard drive was disconnected. These are instructions for a future rebuild. Where the original installer choices were not recorded, I give the settings I would choose next time.

**Start here only for a clean install.** A working Debian host can go straight to [networking](debian-networking.md) or [remote access](remote-access.md). Reinstallation interrupts SSH and Tailscale and erases the selected disk. I do this with a screen and keyboard at the mini PC.

## Before erasing anything

- Verify an independent copy of the applications, database exports, uploads and private settings using the [recovery checklist](storage-and-recovery.md#before-a-rebuild). Check old VMs and containers for anything else worth saving.
- Keep the Wi-Fi password, a record of the network profiles and a way to sign in to Tailscale available on another device. This public repo contains no credentials.
- Disconnect the USB **data disk** and other removable storage. Leave only the installer USB attached for boot. A disk name such as `nvme0n1` can change, so identify the target by model and capacity.

## Make the installer on Windows

1. Download the [Debian amd64 netinst image](https://www.debian.org/distrib/netinst). Confirm the release is Debian 13 (Trixie) for this guide. A newer point release is fine. Download the matching `SHA512SUMS` and signature from the same release directory.
2. Follow [Debian’s signature verification guide](https://www.debian.org/CD/verify) to authenticate the checksum file. In PowerShell, compare the full hash below with the entry for that exact ISO filename. Stop on a mismatch.

   ```powershell
   $iso = Read-Host 'Full path to the downloaded ISO, without quotes'
   (Get-FileHash -LiteralPath $iso -Algorithm SHA512).Hash
   ```

3. In [Rufus](https://rufus.ie/), check the **Device** name and capacity, then select the ISO. Writing it erases the selected USB stick. Choose **DD Image mode** if prompted, as described in the [Debian installation notes](https://wiki.debian.org/DebianInstall). Wait for the write to finish, then eject the stick.

## Installer choices

Boot the USB entry in the mini PC’s UEFI boot menu. Choose **Install** or **Graphical install**. The [installer](https://www.debian.org/releases/trixie/amd64/ch06s03.en.html) asks which software to put on the server later.

| Screen | Choice for this machine |
| --- | --- |
| Language, region and keyboard | Pick the settings for the local keyboard. Check punctuation before entering passwords. |
| Network interface | Use the Intel AX210 Wi-Fi adapter, previously `wlp3s0`. Join the home network and use DHCP. If the adapter is missing, see [loading missing firmware in the installer](https://www.debian.org/releases/trixie/amd64/ch06s04.en.html) before proceeding. |
| Hostname and domain | Choose a short hostname. Leave the domain blank unless the LAN uses one. The Tailscale device name and Windows SSH alias can be set independently later. |
| Root password | Leave both root password fields blank. Debian disables direct root password login and gives the first regular account access to `sudo`. |
| User account | Create a regular user with a strong, unique password. This is the account I use for the console, SSH and Cockpit. |
| Partition disks | For a dedicated, fully backed-up NVMe, my simple choice is **Guided – use entire disk** and **All files in one partition**. This assumes an unencrypted system that can boot unattended. Decide on disk encryption and how to unlock it before writing changes. |
| Confirm storage changes | Check the selected model, capacity and every device in the write summary. Old Proxmox LVM removal can destroy guest disks. If a volume spans an unexpected disk or there is data to recover, cancel. |
| Package mirror | Use a reachable Debian mirror. A netinst setup needs a working connection to download the selected packages. |
| Software selection | Select **SSH server** and **standard system utilities**. Clear **Debian desktop environment** and individual desktop choices. |
| Boot loader | Install GRUB on the internal disk when asked. Remove the installer when prompted and boot Debian from the NVMe. |

## First boot at the local console

Sign in as the regular user. These checks show the active addresses, the root filesystem and the SSH server’s identity. Keep the output private.

```bash
sudo -v
findmnt -no SOURCE,FSTYPE,TARGET /
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS
ip -br -4 addr
getent hosts deb.debian.org
systemctl is-enabled ssh
systemctl is-active ssh
sudo ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
```

Expect the internal disk to contain the root filesystem, a LAN address on the active adapter, a DNS result and SSH to be `enabled` and `active`. If needed, use the local console to repair networking first. If the SSH server task was missed, run the following once connectivity works.

```bash
sudo apt-get update
sudo apt-get install openssh-server
sudo systemctl enable --now ssh
```

Test [the first LAN login](remote-access.md#first-lan-login) from Windows. Keep the local console available while [moving Wi-Fi to NetworkManager](debian-networking.md#prepare-the-installed-system). A successful reboot with the USB data disk disconnected is the first recovery checkpoint.
