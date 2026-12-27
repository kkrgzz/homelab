[Homelab](../README.md) / Debian networking

# Getting a headless Debian 13 server back online

**Status** · Plan for a fresh installation. The [measurements](network-baseline.md) came from Proxmox. I still need to test these profiles on the mini PC.

I need the server to boot on Wi-Fi with nobody logged in, prefer Ethernet when a cable is available and reconnect at a new home without editing static addresses. I’ll use NetworkManager for both physical adapters.

| Where | Setting | Why |
| --- | --- | --- |
| Home router | 5 GHz channel 36, 80 MHz | The AX210 previously negotiated only 20 MHz on channel 44. Verify the actual width on the host. |
| Debian | Prefer a 5 GHz profile, keep an unrestricted fallback | Both bands share an SSID. Leave the channel and access point address free to change. |
| Debian | Disable Wi-Fi power saving on both profiles | The [median LAN ping](network-baseline.md#icmp-results-before-and-after-the-power-change) fell from 58 to 2 ms in the initial test. |
| Home router | QoS on, 50 Mbps up and 300 Mbps down | [Loaded upload latency fell](network-baseline.md#router-qos-under-upload-load) at the cost of throughput. Leave these limits on the router. |

## Before replacing Proxmox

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

Record the backup path privately. With console access, comment out only the two physical adapters’ `auto`, `allow-hotplug` and `iface` entries and their associated options where present. Preserve loopback, includes and unrelated interfaces. Reboot locally to release the old configuration. Check `nmcli device status` again. If another manager still owns an adapter, resolve that before continuing. To undo the handover, restore the edited files from the private backup and reboot.

## Set up Wi-Fi once

Use the interface names shown by Debian. A new installation can assign different names. Check the Wi-Fi network in the local scan and use the exact SSID. This example assumes the current home network uses WPA2-Personal and automatic addressing.

```bash
nmcli radio wifi on
nmcli device status
read -r -p 'Wi-Fi interface: ' wifi
nmcli -f SSID,CHAN,SIGNAL,SECURITY device wifi list ifname "$wifi"
nmcli -f NAME,UUID,TYPE,DEVICE connection show
```

Start with a working, system-wide profile named `home-auto`. If a system-wide DHCP profile already exists for this SSID, use its unique name in place of `home-auto` below and skip creation. Quote names containing spaces. With a fresh profile, `--ask` prompts for the password without putting it in the command line.

```bash
read -r -p 'Home SSID: ' ssid
nmcli --ask device wifi connect "$ssid" ifname "$wifi" name home-auto private no
nmcli -f NAME,TYPE,DEVICE connection show --active
```

Verify the active name before continuing. Keep this first profile available on either band. The [NetworkManager profile settings](https://manpages.debian.org/trixie/network-manager/nm-settings-nmcli.5.en.html) define `powersave 2` as disabled. Reconnecting applies the saved setting.

```bash
nmcli connection modify id home-auto \
  connection.autoconnect yes connection.autoconnect-priority 10 \
  802-11-wireless.powersave 2 802-11-wireless.band "" \
  802-11-wireless.channel "" 802-11-wireless.bssid "" \
  ipv4.method auto ipv4.route-metric 600 \
  ipv6.method auto ipv6.route-metric 600
nmcli --ask connection up id home-auto ifname "$wifi"
iw dev "$wifi" get power_save
```

Confirm that the fallback works before creating the preferred profile. [Clone](https://manpages.debian.org/trixie/network-manager/nmcli.1.en.html) it **once**. If `home-5g` already exists, skip the clone and confirm it belongs to the same network. The band setting `a` restricts only this profile to 5 GHz.

```bash
nmcli connection clone id home-auto home-5g
```

```bash
nmcli connection modify id home-5g \
  connection.autoconnect yes connection.autoconnect-priority 50 \
  connection.autoconnect-retries 2 802-11-wireless.band a \
  802-11-wireless.powersave 2
nmcli --ask connection up id home-5g ifname "$wifi"
iw dev "$wifi" info | grep 'channel'
iw dev "$wifi" get power_save
```

When both profiles are candidates, the higher autoconnect priority wins. A working fallback can stay active when 5 GHz returns. To switch immediately, activate `home-5g` again from the console. If it fails, run `nmcli --ask connection up id home-auto ifname "$wifi"`. To keep using just the fallback, set `nmcli connection modify id home-5g connection.autoconnect no`.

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

If a DHCP profile for the physical Ethernet adapter already exists, skip creation and substitute its unique name for `home-wired`. Otherwise create it once, even if the cable is unplugged.

```bash
nmcli connection add type ethernet ifname "$lan" con-name home-wired
```

```bash
nmcli connection modify id home-wired connection.autoconnect yes \
  ipv4.method auto ipv4.route-metric 100 \
  ipv6.method auto ipv6.route-metric 100
```

With a cable connected, run `nmcli connection up id home-wired ifname "$lan"` to apply the settings now. Keep Wi-Fi available. A cable with a valid default route but a failed upstream connection may still win. Test cable removal separately.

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

## Moving house

For a known backup hotspot, save a profile while it is available and test it before moving. For a new network, use the local console or a temporary wired connection. Run `nmtui`, choose **Activate a connection**, join the network and check the profile name with `nmcli connection show --active`. In **Edit a connection**, enable automatic connection and availability to all users for unattended boot.

Use a separate profile name per network. Apply the `home-auto` settings to the new Wi-Fi profile and give a backup hotspot a lower priority, such as 0. Keep it unrestricted unless both bands have been tested. Repeat the cold boot check. Keep real network names, addresses, passwords, profile files and raw diagnostic output outside the public repository.
