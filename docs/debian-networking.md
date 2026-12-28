[Homelab](../README.md) / Debian networking

# Getting a headless Debian 13 server back online

**Status** · Debian 13 is running. The host reconnected over Wi-Fi after a reboot with NetworkManager 1.52.1. The [earlier performance measurements](network-baseline.md) came from Proxmox.

## First reboot

I installed Debian 13.8.0 from the amd64 netinst image. The installed system initially used ifupdown and wpa_supplicant. SSH worked over the LAN. I saved a private copy of `/etc/network`, prepared the profiles below and handed Wi-Fi over to NetworkManager.

| Profile | Interface | Autoconnect priority | IPv4 / IPv6 metric | Evidence |
| --- | --- | ---: | ---: | --- |
| `home-5g` | `wlp3s0` | 50 | 600 | Active after reboot on channel 36 (5180 MHz), 80 MHz wide, power saving off |
| `home-auto` | `wlp3s0` | 10 | 600 | Saved with no band restriction. Automatic fallback still needs a test. |
| `home-wired` | `eno1` | −999 | 100 | Saved with automatic connection enabled. The cable was unplugged. |

The host resolved `deb.debian.org` and received three IPv6 replies with a mean round trip of 23.966 ms. This checks DNS and IPv6 reachability at that moment. A cold boot without a local login, Wi-Fi fallback, Ethernet preference and off-site SSH remain open tests.

## Settings to keep

| Where | Setting | Why |
| --- | --- | --- |
| Home router | 5 GHz channel 36, 80 MHz | The AX210 previously negotiated only 20 MHz on channel 44. Verify the actual width on the host. |
| Debian | Prefer a 5 GHz profile, keep an unrestricted fallback | Both bands share an SSID. Leave the channel and access point address free to change. |
| Debian | Disable Wi-Fi power saving on both profiles | The [median LAN ping](network-baseline.md#icmp-results-before-and-after-the-power-change) fell from 58 to 2 ms in the initial test. |
| Home router | QoS on, 50 Mbps up and 300 Mbps down | [Loaded upload latency fell](network-baseline.md#router-qos-under-upload-load) at the cost of throughput. Leave these limits on the router. |

## Optional live USB check for a future reinstall

1. Keep a monitor and keyboard handy. Save the current network configuration privately and keep the backup off the mini PC. Leave the USB data disk disconnected during installation.
2. Boot a [Debian live image](https://www.debian.org/CD/live/) with NetworkManager. Stay in the live session. Check that the Intel AX210 and Realtek RTL8125 appear, join the home Wi-Fi and reconnect after a disconnect. If a cable is available, check the wired adapter too.
3. Confirm that the desktop can reach the live system over the LAN. If Wi-Fi fails, keep the current installation and check [firmware availability](https://www.debian.org/releases/trixie/amd64/ch06s04.en.html). Live-session changes are temporary.

```bash
nmcli device status
iw dev
ip -br link
```

## Prepare the installed system

Run the remaining Linux commands from **a local root Bash shell on the new Debian host**. Changing the active profile can drop SSH and Tailscale together. Run one command at a time, especially at interactive prompts. Stop on any error. Keep the installer’s working network path until all packages are available.

```bash
apt-get update
apt-get install network-manager wpasupplicant iw firmware-iwlwifi firmware-realtek
systemctl enable --now NetworkManager
nmcli device status
nmcli -f NAME,UUID,TYPE,DEVICE connection show
```

[Wi-Fi firmware](https://packages.debian.org/trixie/firmware-iwlwifi) and [Ethernet firmware](https://packages.debian.org/trixie/firmware-realtek) come from `non-free-firmware`. If a package has no candidate, check the Debian APT sources while the installer connection still works.

**If either adapter says `unmanaged`**, check `/etc/network/interfaces` and its included files locally. [Debian normally leaves interfaces listed there to ifupdown](https://wiki.debian.org/NetworkManager#Ignored_network_interfaces). On a fresh install using ifupdown, back up the files first.

```bash
backup=$(mktemp -d /root/network-before-nm.XXXXXXXX) &&
  cp -a /etc/network "$backup/" &&
  printf 'Private backup in %s\n' "$backup"
```

Record the backup path privately. Keep ifupdown in control until the new profiles are saved. The backup can contain the Wi-Fi password.

## Set up Wi-Fi once

Use the interface names shown by Debian. A new installation can assign different names. This example assumes WPA2-Personal and automatic addressing. Skip the creation steps for profiles that already exist.

```bash
nmcli device status
read -r -p 'Wi-Fi interface: ' wifi
nmcli -f NAME,UUID,TYPE,DEVICE connection show
```

While the interface still shows `unmanaged`, use [`nmtui`](https://manpages.debian.org/trixie/network-manager/nmtui.1.en.html) to prepare the profile. Choose **Edit a connection → Add → Wi-Fi**. Name it `home-auto` and select the wireless interface. Use client mode, the exact SSID, WPA2-Personal and automatic IPv4 and IPv6 settings. Enter the password in the editor. Enable automatic connection and availability to all users. Save and quit without activating the profile.

Compare the saved network name with the current one privately. This check is for the existing home network. Stop if the result is anything other than `MATCH`. The installed `iw` binary is in [`/usr/sbin`](https://packages.debian.org/trixie/amd64/iw/filelist).

```bash
current=$(/usr/sbin/iw dev "$wifi" link | sed -n 's/^[[:space:]]*SSID: //p')
saved=$(nmcli -e no -g 802-11-wireless.ssid connection show id home-auto)
if [ -n "$saved" ] && [ "$current" = "$saved" ]; then
  echo MATCH
else
  echo 'Check the interface and the saved network name'
fi
```

Keep this first profile available on either band. The [NetworkManager profile settings](https://manpages.debian.org/trixie/network-manager/nm-settings-nmcli.5.en.html) define `powersave 2` as disabled. The setting takes effect when the profile activates.

```bash
nmcli connection modify id home-auto \
  connection.autoconnect yes connection.autoconnect-priority 10 \
  802-11-wireless.powersave 2 802-11-wireless.band "" \
  802-11-wireless.channel "" 802-11-wireless.bssid "" \
  ipv4.method auto ipv4.route-metric 600 \
  ipv6.method auto ipv6.route-metric 600
```

[Clone](https://manpages.debian.org/trixie/network-manager/nmcli.1.en.html) the saved profile **once**. If `home-5g` already exists, skip the clone and confirm it belongs to the same network. The band setting `a` restricts only this profile to 5 GHz.

```bash
nmcli connection clone id home-auto home-5g
```

```bash
nmcli connection modify id home-5g \
  connection.autoconnect yes connection.autoconnect-priority 50 \
  connection.autoconnect-retries 2 802-11-wireless.band a \
  802-11-wireless.powersave 2
```

When both profiles are candidates, the higher autoconnect priority wins. A working fallback can stay active when 5 GHz returns. After the handover, use `nmcli connection up id home-5g ifname "$wifi"` from the console to switch manually. If it fails, run `nmcli --ask connection up id home-auto ifname "$wifi"`.

**Before relying on unattended boot**, inspect both saved profiles. For these WPA2-Personal profiles, expect empty user restrictions, a system-managed password (`psk-flags` equal to 0) and power saving disabled (2). If the password is stored only in a desktop keyring, use `nmtui` locally to save a system-wide connection. Verify it by booting without a login. Keep credentials out of the repository.

```bash
for profile in home-auto home-5g; do
  nmcli -f connection.id,connection.permissions,connection.autoconnect,connection.autoconnect-priority,802-11-wireless.band,802-11-wireless.powersave,802-11-wireless-security.psk-flags \
    connection show id "$profile"
done
```

## Prefer Ethernet when connected

The [lower route metric](https://manpages.debian.org/trixie/iproute2/ip-route.8.en.html) wins between comparable routes. On this host, Ethernet gets 100 and Wi-Fi gets 600 for both IP families. Autoconnect priority chooses a profile on one adapter. Route metrics choose the path across adapters.

```bash
nmcli device status
nmcli -f NAME,UUID,TYPE,DEVICE connection show
read -r -p 'Ethernet interface: ' lan
```

On this host I renamed the existing profile with `nmcli connection modify id "Wired connection 1" connection.id home-wired connection.interface-name "$lan"`. Its priority of −999 matters only when another profile competes for the same adapter. If a DHCP profile already exists, reuse it. **Only create a new profile if none exists** for this adapter.

```bash
nmcli connection add type ethernet ifname "$lan" con-name home-wired
```

```bash
nmcli connection modify id home-wired connection.autoconnect yes \
  ipv4.method auto ipv4.route-metric 100 \
  ipv6.method auto ipv6.route-metric 100
```

With a cable connected, run `nmcli connection up id home-wired ifname "$lan"` to apply the settings now. Keep Wi-Fi available. A cable with a valid default route but a failed upstream connection may still win. Test cable removal separately.

## Hand Wi-Fi over to NetworkManager

Do this **at the mini PC’s local console** with the backup path and Wi-Fi password available. I checked that `/etc/network/interfaces` was the only file defining the wireless adapter. On this host I commented out the `allow-hotplug wlp3s0` and `iface wlp3s0 inet dhcp` lines and the associated `wpa-ssid` and `wpa-psk` options. Keep the loopback configuration, includes and unrelated entries. The active lines on this particular machine appear below.

```text
source /etc/network/interfaces.d/*
auto lo
iface lo inet loopback
```

Reboot from the console and check the active profile before relying on remote access. To undo this change, restore the original `interfaces` file from the private backup’s `network` directory and reboot. The installer used ifupdown, which is still installed. A commented password is still sensitive.

## Acceptance tests

After a cold boot with no cable, check reachability from the desktop **before logging in locally**. Use the router’s client list to find the current address. Then inspect the mini PC from the local console. Re-enter the interface name after each reboot.

```bash
nmcli -f DEVICE,TYPE,STATE,CONNECTION device status
read -r -p 'Wi-Fi interface: ' wifi
iw dev "$wifi" info | grep 'channel'
iw dev "$wifi" get power_save
ip -4 route show default
ip -6 route show default
```

| Check | Expected result |
| --- | --- |
| Cold boot, no cable | Wi-Fi connects without a password prompt. At the current location, look for 5180 MHz, 80 MHz and `Power save: off`. |
| Fallback | Activate `home-auto` locally and confirm reachability and power saving off. When a 2.4 GHz-only test is possible, verify automatic fallback at boot too. |
| Cable in, then out | Route metrics favor Ethernet when both routes exist. After unplugging, a new connection succeeds via Wi-Fi. Test each available IP family. |
| Local performance | From the wired desktop, repeat the [ping checks](network-baseline.md#isolate-wi-fi-power-saving) and both [TCP directions](network-baseline.md#receiver-results). Use the new interface and address. The earlier speeds are reference measurements. |
| Remote administration | After Tailscale and SSH are set up, use a separate device on mobile data to reconnect after a reboot. Keep the local console available until this passes. |

## Remote access

**Verified at home** · Debian joined the tailnet with Tailscale 1.106.6. The daemon was active and enabled at boot. The SSH server’s ED25519 host key matched the key saved for its LAN address. From Windows, I unlocked my private key locally and reached a Debian shell over Tailscale with the client limited to public key authentication. I haven’t checked whether this connection was direct or relayed.

For a fresh installation, follow the [Tailscale instructions for Debian Trixie](https://pkgs.tailscale.com/stable/#debian-trixie), run `sudo tailscale up` and complete sign-in privately. Use `tailscale ip -4` on Debian to identify the new node. This setup uses the host’s existing OpenSSH service over Tailscale. [Tailscale SSH](https://tailscale.com/docs/features/tailscale-ssh) is a separate feature.

### Repeat the login test

1. Keep the LAN session open. On the trusted Debian console, use `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub` to read the ED25519 fingerprint.
2. Use a Windows account whose public key is already installed for the Debian user. In a second PowerShell window, enter the Tailscale address, Debian username and local private key path. Compare the fingerprint before accepting a new host key. Stop on any mismatch.

```powershell
$peer = Read-Host 'Debian Tailscale IPv4'
$account = Read-Host 'Debian username'
$key = Read-Host 'Full path to the private key on Windows'
tailscale ping $peer
ssh -i $key -o IdentitiesOnly=yes -o PreferredAuthentications=publickey -o HostKeyAlgorithms=ssh-ed25519 "$account@$peer"
```

3. Run `whoami` in the new shell and verify the account. Keep a working session open while testing any changes to SSH authentication.

### Windows shortcut

I configured a host alias in the Windows user’s private `~/.ssh/config`. I checked the resolved account, Tailscale address, identity file and strict host key checking with [`ssh -G`](https://man.openbsd.org/ssh.1#G). This check reads the configuration without connecting.

**Verified with the [Windows SSH agent](https://learn.microsoft.com/en-us/windows-server/administration/openssh/openssh_keymanagement)** · I set the service to start automatically and loaded the key with `ssh-add`. The first command below returned the expected Debian username without prompting. The second opened an interactive shell. Both tests used the same Windows account at home.

```powershell
$serverAlias = Read-Host 'Local SSH alias'
ssh -o BatchMode=yes $serverAlias whoami
ssh $serverAlias
```

### Password access from another device

I keep SSH password login enabled for my regular Debian account so I can use another trusted device without copying my private key. The Windows shortcut requests only public key authentication. On Debian, [`sshd -T`](https://manpages.debian.org/trixie/openssh-server/sshd.8.en.html) reported `pubkeyauthentication yes` and `passwordauthentication yes`. The [root login setting](https://manpages.debian.org/trixie/openssh-server/sshd_config.5.en.html#PermitRootLogin) blocks password login for root. I use my regular account and `sudo` for administration.

On another trusted device, use `ssh user@host` with the Debian username and the server’s LAN address at home or its Tailscale address from an authorized device. Verify the host fingerprint on first use. Enter the Debian account password only at the SSH prompt.

To test password access from Windows, keep the current session open. In a second PowerShell window, [override the shortcut for one connection](https://man.openbsd.org/ssh_config#DESCRIPTION). The expected result is the Debian username after entering the account password.

```powershell
$serverAlias = Read-Host 'Local SSH alias'
ssh -o PubkeyAuthentication=no -o PreferredAuthentications=password $serverAlias whoami
```

**Off-site test pending** · Connect the trusted client to a mobile hotspot and disconnect it from the home LAN. Leave the server on its home Wi-Fi. Test the login, then repeat after a reboot before anyone signs in locally. Record outcomes only. Keep login links, fingerprints, addresses and peer listings private.

## Moving house

For a known backup hotspot, save a profile while it is available and test it before moving. For a new network, use the local console or a temporary wired connection. Run `nmtui`, choose **Activate a connection**, join the network and check the profile name with `nmcli connection show --active`. In **Edit a connection**, enable automatic connection and availability to all users for unattended boot.

Use a separate profile name per network. Apply the `home-auto` settings to the new Wi-Fi profile and give a backup hotspot a lower priority, such as 0. Keep it unrestricted unless both bands have been tested. Repeat the cold boot check. Keep real network names, addresses, passwords, profile files and raw diagnostic output outside the public repository.
