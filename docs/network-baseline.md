[Homelab](../README.md) / Measurements

# What slowed down file uploads?

**The biggest measured gain came from Wi-Fi.** After changing the primary channel, the mini PC negotiated 80 MHz and the first upload test rose from 198 to 762 Mbit/s. A separate comparison showed that the Tailscale path also mattered. I didn’t measure the old file manager or USB disk in isolation.

These results are from **Proxmox VE 9.2.21**. For the current installation, see [Debian networking](debian-networking.md). To reproduce the measurements, jump to the [Debian test](#repeat-the-test-on-debian), [file copies](#compare-file-transfers-and-storage) or [router QoS](#router-qos-under-upload-load).

**Decision** · Use the LAN address for large media uploads at home. Keep Tailscale available for remote access. The largest difference appeared when the desktop sent data to the mini PC.

| Same-session TCP comparison | LAN | Tailscale | Tailscale relative to LAN |
| --- | --- | --- | --- |
| Desktop → mini PC (media upload) | 626 Mbit/s | 301 Mbit/s | 51.9% lower |
| Mini PC → desktop (playback direction) | 493 Mbit/s | 441 Mbit/s | 10.5% lower |

The four tests ran in sequence with Wi-Fi power saving off. I checked channel 36 and 80 MHz on the mini PC before the first transfer. These are single 15-second TCP runs. Playback from outside the home still needs a separate test.

**Latency result** · After Wi-Fi power saving was turned off, median ping time to the mini PC fell from **58 to 2 ms over the LAN** and **38 to 3 ms through Tailscale**.

**Internet result** · I [kept router QoS enabled](#router-qos-under-upload-load) for gaming. Median latency during uploads fell to 22–24 ms in two runs. Upload speed fell to about 35 Mbit/s from about 60 Mbit/s.

## Local network results

The Windows desktop reported a 1 Gbps Ethernet link and a 286.8 Mbps Wi-Fi link. Both figures came from the desktop. They tell me neither the mini PC’s Wi-Fi speed nor the actual file transfer rate.

The local path is **desktop → Ethernet → home router → Wi-Fi → mini PC**. Windows selected `Ethernet` for the mini PC’s local IPv4 address during the first attempt.

### Receiver results

| Path and direction | Receiver average | Duration | Wi-Fi frequency |
| --- | --- | --- | --- |
| Desktop → mini PC, initial | 119 Mbit/s (14.9 MB/s) | 15.08 s | Last observed at 2427 MHz before the run |
| Mini PC → desktop, initial | 164 Mbit/s (20.5 MB/s) | 15.02 s | 2427 MHz immediately before and after |
| Desktop → mini PC, 5 GHz channel 44 | 198 Mbit/s (24.75 MB/s) | 15.06 s | 5220 MHz, 20 MHz throughout sampling |
| Mini PC → desktop, 5 GHz channel 44 | 176 Mbit/s (22 MB/s) | 15.00 s | 5220 MHz, 20 MHz throughout sampling |
| Desktop → mini PC, 5 GHz channel 36 | 762 Mbit/s (95.25 MB/s) | 15.04 s | 5180 MHz, 80 MHz before testing |
| Mini PC → desktop, 5 GHz channel 36 | 596 Mbit/s (74.5 MB/s) | 15.00 s | 5180 MHz, 80 MHz before testing |
| Desktop → mini PC, LAN, power saving off | 626 Mbit/s (78.25 MB/s) | 15.05 s | 5180 MHz, 80 MHz before testing |
| Mini PC → desktop, LAN, power saving off | 493 Mbit/s (61.625 MB/s) | 15.00 s | 5180 MHz, 80 MHz before testing |
| Desktop → mini PC, Tailscale, power saving off | 301 Mbit/s (37.625 MB/s) | 15.09 s | 5180 MHz, 80 MHz before testing |
| Mini PC → desktop, Tailscale, power saving off | 441 Mbit/s (55.125 MB/s) | 15.01 s | 5180 MHz, 80 MHz before testing |

The first six tests used TCP port 5202, one stream and the receiver’s average. Relative to the channel 44 tests, throughput in the first channel 36 pair reached **3.85×** the rate to the mini PC and **3.39×** the rate to the desktop. The first upload has no in-transfer frequency sample. Channel 36 was verified before testing. Repeat each direction on a verified band before treating these gains as typical.

In the reverse tests, the mini PC reported [TCP retransmissions](https://raw.githubusercontent.com/esnet/iperf/master/src/tcp_info.c) as the sender. The count fell from 203 initially to 11 on channel 44 and 2 in the first channel 36 test. The later comparison recorded 4 over the LAN and 0 over Tailscale. These counts do not give a packet loss percentage or identify the cause.

The TCP result measures the local path. File copies also depend on storage and application behavior. A local Tailscale test does not predict the upload capacity of the home internet connection when streaming away from home.

<details>
<summary>Original hardware, router readings and wireless profile checks</summary>

## Pre-migration inventory

The mini PC was running Proxmox VE 9.2.21 during this check. See the [Debian reboot results](debian-networking.md#first-reboot) for the current host.

| Component | Observed on the mini PC | Still to check |
| --- | --- | --- |
| Wi-Fi | Intel AX210 (Typhoon Peak), PCI ID `8086:2725`, subsystem `8086:0024`, driver `iwlwifi`. The link went from 20 MHz on channel 44 to 80 MHz on channel 36. | Repeat the throughput tests on Debian. |
| Ethernet | Realtek RTL8125, PCI ID `10ec:8125`, driver `r8169`. The interface was down. | Wired operation when a cable is available |
| Remote access | All ten follow-up Tailscale probes and the post-transfer status check showed a direct LAN endpoint. | Check the route during a repeat run and test access from outside the home. |
| Storage | The Samsung NVMe was present. I had deliberately unplugged the Seagate USB disk. | Reconnect the external drive only for the storage test. |

I left the USB disk disconnected to separate network testing from disk performance. Neither `iw` nor `iperf3` was installed at the time of the check.

### Wi-Fi check before replacing the OS

The [Linux wireless driver documentation](https://wireless.docs.kernel.org/en/latest/en/users/drivers/iwlwifi.html) lists AX210 support from kernel 5.10. [Debian 13 shipped with Linux 6.12](https://www.debian.org/News/2025/20250809) and offers [Intel wireless firmware](https://packages.debian.org/trixie/firmware-iwlwifi). I used the netinst installer and tested reconnection on the installed system.

I used the running `wpa_supplicant` service to take a radio reading without changing the active connection.

```bash
wpa_cli -i wlp3s0 signal_poll
```

| Radio reading | Observed value |
| --- | --- |
| Primary frequency | 2427 MHz, [channel 4 in the 2.4 GHz band](https://www.cisco.com/en/US/docs/solutions/Enterprise/Mobility/emob30dg/RFDesign.html) |
| Channel width and center | 40 MHz, centered at 2437 MHz |
| Reported transmit link rate | 286 Mbit/s |
| RSSI | −9 dBm instantaneous, −10 dBm average, −16 dBm average beacon |
| Noise | Unavailable. The driver returned the sentinel value `9999`. |

The reported signal was unusually strong. The rate describes the mini PC’s transmit direction at one instant. Uploading a file from the desktop uses the opposite direction. Neither sustained throughput nor the effect of Tailscale can be inferred from this reading.

### Router check before changing any settings

The [Mercusys MB520-5G](https://www.mercusys.com/en/product/5g-4g-router/mb520-5g/) uses a mobile network for internet access and offers two Wi-Fi bands inside the home. A direct transfer to the mini PC’s local address stays inside the home network. A remote Jellyfin stream also depends on the mobile uplink. The mini PC’s RSSI describes only its Wi-Fi link to the router.

| Router panel | Observations at the original location |
| --- | --- |
| Basic → Network Map → Internet | NR5G. The router listed B7, n78 and n28 and showed one set of readings. |
| Mobile radio | SS-RSRP −92 dBm, SS-RSRQ −11 dB, SS-SINR 22.5 dB |
| Advanced → Network → Mobile WAN | Internal antennas, 5G/4G/3G mode, automatic band and network selection |
| Advanced → Wireless → Wireless Settings | Band steering on. Automatic channel and width on 2.4 GHz. Channel 44 at 80 MHz on 5 GHz. |

The [signal readings](https://wiki.teltonika-networks.com/view/Mobile_Signal_Strength_Recommendations) suggest moderate received power and a clean signal at that instant. I kept the original position and mobile WAN settings. The readings cannot predict evening congestion or sustained upload speed.

With [band steering](https://www.mercusys.com/ph/faq-1033/), both bands can share one name. I ran a [scan](https://w1.fi/wpa_supplicant/devel/ctrl_iface_page.html) from the mini PC without changing its connection settings. The filter keeps network names and hardware addresses out of the output.

```bash
ssid=$(wpa_cli -i wlp3s0 status | sed -n 's/^ssid=//p')
wpa_cli -i wlp3s0 scan TYPE=ONLY
sleep 6
wpa_cli -i wlp3s0 scan_results | awk -F '\t' -v s="$ssid" '
  s != "" && $5 == s {printf "%s MHz  %s dBm\n", $2, $3; n++}
  END {if (!n) print "No matching entries"}'
```

| Band | Frequency | Channel | Scan signal |
| --- | --- | --- | --- |
| 2.4 GHz | 2427 MHz | 4 | −22 dBm |
| 5 GHz | 5220 MHz | 44 | −15 dBm |

Both bands were visible under the same network name. The 5 GHz signal was 7 dB stronger in this scan. This makes 5 GHz worth testing at the current location. The follow-up check below confirmed that the mini PC was still using 2.4 GHz.

### Check the active Wi-Fi profile

Before changing the router, check which band is in use. The [supplicant profile](https://android.googlesource.com/platform/external/wpa_supplicant_8/+/refs/heads/main/wpa_supplicant/wpa_supplicant.conf) can restrict which frequencies are scanned (`scan_freq`), which are eligible for selection (`freq_list`), or which access point radio is allowed (`bssid`). The commands below read the active profile and mask any hardware address.

```bash
wpa_cli -i wlp3s0 signal_poll | grep -E '^(FREQUENCY|WIDTH|LINKSPEED|RSSI)='
net_id=$(wpa_cli -i wlp3s0 status | sed -n 's/^id=//p')
if [ -n "$net_id" ]; then
  for key in freq_list scan_freq bssid; do
    value=$(wpa_cli -i wlp3s0 get_network "$net_id" "$key")
    case "$value" in
      00:00:00:00:00:00) value=any ;;
      *:*) value=set ;;
    esac
    echo "$key=$value"
  done
fi
```

| Active link | Before scan | Follow-up |
| --- | --- | --- |
| Frequency and width | 2427 MHz, 40 MHz | 2427 MHz, 40 MHz |
| RSSI | −9 dBm | −8 dBm |
| Reported transmit link rate | 286 Mbit/s | 433 Mbit/s |

All three profile queries returned `FAIL`. The [supplicant implementation](https://android.googlesource.com/platform/external/wpa_supplicant_8/+/master/wpa_supplicant/config.c) can return no value when these optional fields are unset. I found no evidence of a frequency or access point lock in these replies. The reason for the band choice is still unknown.

The transmit link rate changed while the frequency and width stayed the same. I measured TCP throughput in both directions before changing any router settings.

</details>

<details>
<summary>Proxmox only · Reproducing the first LAN test and resolving the port conflict</summary>

Run this in PowerShell on the desktop. Use the local address of the device serving the files. If the file service runs in a VM with its own address, use that address.

```powershell
$lanAddress = Read-Host 'Local IP of the file server'
Test-NetConnection -ComputerName $lanAddress -InformationLevel Detailed |
    Select-Object InterfaceAlias, PingSucceeded
```

Look for `Ethernet` under `InterfaceAlias`. If it says `Wi-Fi`, both ends may be using the same radio channel. A failed ping can also mean the destination blocks ICMP. Check that the actual file service opens before drawing a conclusion.

### Measure TCP throughput before copying files

Use the mini PC host as the endpoint on a trusted home network. Keep the wireless connection unchanged. No router port forwarding is required. On the Windows desktop, I can use a [community build](https://github.com/ar51an/iperf3-win-builds) since [ESnet does not officially support Windows](https://software.es.net/iperf/faq.html). If needed, install it and open a fresh PowerShell window.

```powershell
winget install --id ar51an.iPerf3 --exact --source winget
```

In the Proxmox root shell, install the Debian package. Choose **No** if asked to run the server as a daemon.

```bash
apt-get install --no-install-recommends iperf3
```

**First attempt.** The mini PC reported 2427 MHz before and after the server failed to start with `Address already in use` on [the default TCP port 5201](https://manpages.debian.org/trixie/iperf3/iperf3.1.en.html). [ss](https://manpages.debian.org/trixie/iproute2/ss.8.en.html) showed an existing `iperf3` process listening on `*:5201`. I left it running and used a separate port for the test.

```bash
ss -ltnp 'sport = :5201'
```

**Retry.** Use TCP port 5202 on both devices. The server below listens only on the mini PC’s Wi-Fi IPv4 address. It stays available for both directions and [stops after three minutes](https://manpages.debian.org/trixie/coreutils/timeout.1.en.html). If the address is empty, check the interface before proceeding. Keep the address and full console output private.

```bash
LAN=$(ip -4 -o addr show dev wlp3s0 scope global | awk 'NR==1 {print $4}' | cut -d/ -f1)
echo "$LAN"
if [ -n "$LAN" ]; then
    wpa_cli -i wlp3s0 signal_poll | grep '^FREQUENCY='
    timeout 180s iperf3 -s -B "$LAN" -p 5202 -i 0
    wpa_cli -i wlp3s0 signal_poll | grep '^FREQUENCY='
fi
```

Wait for `Server listening on 5202` on the mini PC. In Windows PowerShell, enter the address printed by the host. Before starting the transfers, verify that the interface is `Ethernet`. If PowerShell still shows a `>>` continuation prompt from an earlier command, press Ctrl+C to cancel that input first.

```powershell
$mini = Read-Host 'Mini PC Wi-Fi IPv4 address'
(Test-NetConnection -ComputerName $mini -InformationLevel Detailed).InterfaceAlias
```

Run these commands one at a time. The first sends data in the media upload direction. The second uses `-R` for the playback direction. The `-i 0` option suppresses periodic reports while keeping the final results visible.

```powershell
iperf3.exe -c $mini -p 5202 -t 15 -i 0
iperf3.exe -c $mini -p 5202 -t 15 -i 0 -R
```

Record each `receiver` summary. Once both runs finish, stop the temporary server with Ctrl+C or let it time out. Check the frequency again with `wpa_cli -i wlp3s0 signal_poll | grep '^FREQUENCY='`. If the frequency changed, repeat the pair before attributing the result to one band. For a later Tailscale comparison, bind the server to the host’s Tailscale IPv4 address, target that address from the desktop and verify the Tailscale path separately. The Ethernet check above is for the local test.

</details>

<details>
<summary>Proxmox only · Roaming to 5 GHz and checking the access point on channels 44 and 36</summary>

### Try 5 GHz on the mini PC

Run this in the Proxmox shell only when local console access is available. The only active management link is Wi-Fi, so a band change can interrupt the session. The block looks for exactly one radio on channel 44 advertising the current network name. It requests a [one-time roam](https://android.googlesource.com/platform/external/wpa_supplicant_8/+/master/wpa_supplicant/wpa_cli.c) without changing the saved profile or the router.

Before attempting the move, a [temporary timer](https://manpages.debian.org/trixie/systemd/systemd-run.1.en.html) schedules one check on the host. If Wi-Fi association is incomplete after about 45 seconds, it [requests reassociation](https://w1.fi/wpa_supplicant/devel/ctrl_iface_page.html). This cannot guarantee that the host will return to 2.4 GHz or that the web console will be reachable.

```bash
(
  wifi() { wpa_cli -i wlp3s0 "$@"; }
  ssid=$(wifi status | sed -n 's/^ssid=//p')
  [ -n "$ssid" ] && [ "$(wifi scan TYPE=ONLY)" = OK ] || { echo "Scan unavailable"; exit 1; }
  sleep 6
  ap=$(wifi scan_results | awk -F '\t' -v s="$ssid" '
    $5 == s && $2 == 5220 { b=$1; n++ }
    END { if (n == 1) print b }')
  [ -n "$ap" ] || { echo "No unique 5220 MHz target"; exit 1; }
  systemd-run --quiet --on-active=45s --timer-property=AccuracySec=1s /bin/sh -c '
    wpa_cli -i wlp3s0 status | grep -qx wpa_state=COMPLETED || wpa_cli -i wlp3s0 reassociate
  ' || exit 1
  wifi roam "$ap"
  sleep 6
  wifi signal_poll | grep -E '^(FREQUENCY|WIDTH|LINKSPEED|RSSI)='
)
```

### Check the 5 GHz link under load

The roam request returned `OK`. Two consecutive readings confirmed 5220 MHz (channel 44) without a router or saved profile change. These readings were taken before the throughput test.

| Reading | Result |
| --- | --- |
| Router’s configured 5 GHz width | 80 MHz |
| Mini PC’s reported width and center frequency | 20 MHz at 5220 MHz |
| Reported transmit link rate | 58 Mbit/s |
| RSSI | −20 dBm instantaneous, −17 dBm average |

Every sample during both transfers showed 5220 MHz and a 20 MHz width. The [driver reports the mini PC’s current transmit rate](https://android.googlesource.com/platform/external/wpa_supplicant_8/+/c3b41ba025127c4a6cd2a567f9b904ea3fbaa826/src/drivers/driver.h). While the desktop sent data, the mini PC reported `LINKSPEED=58` even as it received 198 Mbit/s of TCP traffic. When the mini PC sent data, its reported link rate ranged from 206 to 270 Mbit/s.

For the next pair of tests, replace the foreground listener above with this one. In the Proxmox shell, confirm that `LAN` still contains the mini PC’s current Wi-Fi IPv4 address. Run the following lines separately, waiting for the server to report that it is listening on 5202 before starting the monitor.

```bash
timeout 180s iperf3 -s -B "${LAN:?Set LAN to the Wi-Fi IPv4 address first}" -p 5202 -i 0 &
while sleep 3; do wpa_cli -i wlp3s0 signal_poll | grep -E '^(LINKSPEED|FREQUENCY|WIDTH)=' | paste -sd ' '; done
```

With the monitor running, repeat the two 15-second Windows commands above on Ethernet. Keep a sample from the middle of each transfer alongside the two receiver summaries. If the frequency changes, record it separately. Ctrl+C stops the foreground monitor. The temporary server times out after three minutes.

### Compare the router and client channel widths

The router was configured for 80 MHz. The cause of the 20 MHz reading is still open. Install [iw](https://manpages.debian.org/trixie/iw/iw.8.en.html) if missing, then inspect the current connection without changing the radio settings.

```bash
apt-get install --no-install-recommends iw
```

```bash
iw dev wlp3s0 info | grep -E '^[[:space:]]*channel '
iw dev wlp3s0 link | grep -E 'freq:|signal:|bitrate:'
iw dev wlp3s0 get power_save
iw reg get | grep -E '^(global|phy#|country)'
iw dev wlp3s0 scan dump | awk '/^BSS /{p=($0 ~ /-- associated/)} p && $1=="*" && /channel width:|secondary channel offset:|center freq segment/'
```

| Observation | Result |
| --- | --- |
| [Client interface](https://kernel.googlesource.com/pub/scm/linux/kernel/git/jberg/iw/+/refs/tags/v6.9/interface.c) | Channel 44, 5220 MHz, 20 MHz width, center 5220 MHz |
| Wi-Fi link snapshot | −20 dBm, RX 286.7 Mbit/s, TX 270.8 Mbit/s. Both directions used HE-MCS 11 and two spatial streams. |
| Power saving and regulatory state | Power saving on. The self-managed radio reported a country-specific domain while the global domain was `00`. |
| Associated access point, cached HT operation | No secondary channel, STA channel width 20 MHz |
| Associated access point, cached VHT operation | Width code 0 (20 or 40 MHz), center frequency segments 46 and 0 |

The client and the [cached access point fields](https://kernel.googlesource.com/pub/scm/linux/kernel/git/jberg/iw/+/refs/tags/v6.9/scan.c) point to 20 MHz operation at the time of the check. The HT fields narrow down the VHT code. The discrepancy with the router’s 80 MHz setting remains unexplained. I left power saving and the [self-managed regulatory domain](https://github.com/torvalds/linux/blob/master/include/net/regulatory.h) unchanged.

### Verify the access point before changing settings

I checked the MB520-5G admin interface without saving any changes. Both the status and settings pages showed channel 44 and 80 MHz. The wireless statistics page listed client signal strength and packet counters but provided no per-client channel width.

| Router panel | Observations |
| --- | --- |
| Advanced → Status → Wireless → 5GHz | Radio on, 802.11a/n/ac/ax mixed, 80 MHz, channel 44 |
| Advanced → Wireless → Wireless Settings → Advanced | Channel 44, 80 MHz selected. Choices were Auto, 20, 40, 80 and 160 MHz. |
| Wireless Settings | Band steering on, transmit power high, OFDMA and TWT off |
| Advanced Settings → 5GHz | WMM and Short GI on. AP isolation, airtime fairness and 802.11r off. Beacon interval 100, RTS threshold 2347, DTIM interval 1. |

The two pages agree on the setting. I compared that setting with a fresh scan of the associated access point. Keep network names and addresses private.

On channel 44, request a new scan on 5220 MHz. The filter keeps only the associated access point’s channel information. A missing entry or an old result is inconclusive.

```bash
iw dev wlp3s0 info | grep -E '^[[:space:]]*channel '
iw dev wlp3s0 scan freq 5220 | awk '/^BSS /{p=($0 ~ /-- associated/)} p && ($1=="last" && $2=="seen:" || $1=="*" && /primary channel:|channel width:|secondary channel offset:|center freq segment/)'
```

**Fresh scan result.** The client was still on channel 44 at 20 MHz. The associated access point reported primary channel 44, no secondary channel, an HT station width of 20 MHz and VHT width code 0 with center segments 46 and 0. This agrees with the earlier cached result. The combined fields point to 20 MHz operation despite the 80 MHz selection in the router. The reason remains open.

### Test a different primary channel

I changed only the 5 GHz primary channel from 44 to 36 and kept the configured width at 80 MHz. Channels 36, 40, 44 and 48 share [one 80 MHz block](https://www.arubanetworks.com/assets/poster_wave2.pdf#page=1). I wanted to see whether reapplying the settings with a different primary channel would restore the full width.

After saving, **Advanced → Status → Wireless → 5GHz** showed channel 36 and 80 MHz. The router listed the mini PC on 5 GHz at its previous local address. Its link rate at that instant was 144 Mbit/s. This snapshot cannot establish the client’s channel width or sustained throughput.

I checked the client and the associated access point on 5180 MHz.

```bash
iw dev wlp3s0 info | grep -E '^[[:space:]]*channel '
iw dev wlp3s0 link | grep -E 'freq:|signal:|bitrate:'
iw dev wlp3s0 scan freq 5180 | awk '/^BSS /{p=($0 ~ /-- associated/)} p && $1=="*" && /primary channel:|channel width:|secondary channel offset:|center freq segment/'
```

**Result.** Both sides now agree on 80 MHz. The mini PC reported a center frequency of 5210 MHz. The access point advertised primary channel 36, a secondary channel above it, HT station width “any”, VHT width code 1 (80 MHz) and center segments 42 and 0.

| Mini PC reading | Channel 44 | Channel 36 |
| --- | --- | --- |
| Primary frequency | 5220 MHz | 5180 MHz |
| Operating width | 20 MHz | 80 MHz |
| Signal | −20 dBm | −21 dBm |
| Receive link rate | 286.7 Mbit/s | 1200.9 Mbit/s |
| Transmit link rate | 270.8 Mbit/s | 1020.8 Mbit/s |
| Modulation and streams | HE-MCS 11, two streams | HE-MCS 11, two streams |

These are Wi-Fi link snapshots. The desktop’s 1 Gbit/s Ethernet link limits the end-to-end test. The result does not isolate whether the primary channel choice or reapplying the radio settings restored the width.

I kept channel 36 at 80 MHz after both directions improved. The earlier roam request was temporary, so verify that the client returns to 5 GHz after a future reconnect. Check the channel again before comparing the Tailscale path.

</details>

## Latency and Tailscale

### ICMP results before and after the power change

The desktop sent ten Windows ICMP requests to each destination in each state. All 60 received replies. The means and medians below use the displayed individual times. The gateway values reflect Windows reporting times below 1 ms.

| Target | Power saving | Mean | Median | Range |
| --- | --- | --- | --- | --- |
| Wired gateway | On | <1 ms | <1 ms | All <1 ms |
| Wired gateway | Off | <1 ms | <1 ms | Nine <1 ms, one 1 ms |
| Mini PC over LAN | On | 65.6 ms | 58 ms | 17–140 ms |
| Mini PC over LAN | Off | 7.5 ms | 2 ms | 2–53 ms |
| Mini PC over Tailscale | On | 43.6 ms | 38 ms | 3–112 ms |
| Mini PC over Tailscale | Off | 3.4 ms | 3 ms | 3–4 ms |

With power saving off, nine LAN replies took 2–4 ms. One 53 ms reply raised the mean to 7.5 ms. The wired gateway stayed fast while both paths to the mini PC improved. This points to Wi-Fi power saving as a major contributor to idle latency. The two short runs cannot establish a lasting advantage for either route or explain file transfer speed.

### What the Tailscale comparison shows

The status check immediately after the final transfer showed a direct connection to the mini PC’s LAN address. I did not sample the path continuously. The test showed a larger throughput gap for uploads than for playback. It does not establish a fixed Tailscale limit, the cost of encryption alone or a persistent relay.

The earlier channel 36 pair reached 762 and 596 Mbit/s before the power change. I used the later LAN pair (626 and 493 Mbit/s) as the baseline for Tailscale. A single pair in each state cannot tell me whether power saving changed throughput. For a repeat, alternate which path runs first and compare the medians of at least three runs per direction.

<details>
<summary>Original route probes, idle latency and the temporary power saving test</summary>

**First observation.** The desktop received one direct reply in 47 ms. The endpoint matched the private mobile WAN address displayed earlier by the router. The mini PC’s local Wi-Fi address was different. The default [Tailscale ping](https://tailscale.com/docs/reference/troubleshooting/network-configuration/derp-routing) stops at the first direct reply, so this sample cannot establish steady latency or the path used by a transfer.

**Follow-up.** I used `tailscale ping --c 10 --until-direct=false $peer` with the mini PC’s Tailscale address in `$peer`. All ten subsequent Tailscale replies used its local Wi-Fi endpoint. The desktop also reported an active direct connection to that endpoint. There was no relay in these samples. The initial result alone cannot establish [NAT hairpinning](https://tailscale.com/blog/how-nat-traversal-works) or a trip through the mobile network.

| Desktop probe | Replies | Minimum | Mean | Median | Maximum |
| --- | --- | --- | --- | --- | --- |
| Windows ICMP to the LAN address | 10/10 | 21 ms | 67.3 ms | 69 ms | 101 ms |
| Tailscale DISCO to the same host | 10/10 | 3 ms | 40.3 ms | 30.5 ms | 105 ms |

The means use the individual displayed times. The 47 ms discovery reply is separate. Windows ping uses ICMP and [Tailscale ping defaults to DISCO](https://tailscale.com/docs/reference/ping-types). The difference between the two runs cannot quantify tunnel overhead. The LAN measurements already show high, variable latency without the tunnel.

### Isolate Wi-Fi power saving

The AX210 previously reported power saving enabled. [Linux dynamic power saving](https://wireless.docs.kernel.org/en/latest/en/users/documentation/dynamic-power-save.html) can put an idle radio to sleep between bursts. Test this possibility before changing the router again. Keep the desktop on Ethernet, the mini PC on the same channel and the network otherwise idle. In the Proxmox shell, check the initial state.

```bash
iw dev wlp3s0 info | grep 'channel'
iw dev wlp3s0 get power_save
```

In PowerShell, enter the addresses locally. Run the same three ICMP checks in the same order before and after the change. The wired gateway is a control for the desktop-to-router path.

```powershell
$gateway = Read-Host 'Router LAN IPv4'
$mini = Read-Host 'Mini PC LAN IPv4'
$peer = Read-Host 'Mini PC Tailscale IPv4'
ping.exe -n 10 $gateway
ping.exe -n 10 $mini
ping.exe -n 10 $peer
```

If power saving was on, change only that runtime setting in the Proxmox shell. Verify the result before repeating the three Windows pings.

```bash
iw dev wlp3s0 set power_save off
iw dev wlp3s0 get power_save
```

Keep power saving off for both throughput comparisons. The change was made at runtime. Check it after reconnecting or rebooting. For an optional reversal test, restore the original state with `iw dev wlp3s0 set power_save on`, repeat the LAN ping, then set it back to `off` for the server tests.

</details>

## Mobile internet results

I ran [Cloudflare Speed Test](https://speed.cloudflare.com/) on the Windows desktop. Its active default routes used the 1 Gbit/s Ethernet connection. The test identified the expected mobile carrier and used IPv6. This path includes the mobile uplink and the route to Cloudflare. The earlier LAN tests stayed inside the home.

| Metric | Result |
| --- | --- |
| Download | 176 Mbit/s (22 MB/s) |
| Upload | 58.5 Mbit/s (about 7.3 MB/s) |
| Packet loss | 0% over 1,000 packets |
| Cloudflare quality ratings | Streaming good, gaming average, video calls good |

| Network load | Median round trip | Increase over idle | Jitter | Highest round trip | Samples |
| --- | --- | --- | --- | --- | --- |
| Idle | 14.8 ms | — | 5.58 ms | 39 ms | 39 |
| Download | 17.5 ms | 2.7 ms | 5.61 ms | 30.4 ms | 27 |
| Upload | 85.9 ms | 71.1 ms | 61 ms | 275 ms | 27 |

**What matters for this homelab.** Uploading to the internet had the largest effect on response time. A remote Jellyfin stream uses the same home uplink as game traffic and off-site backups. I’d start with a single remote stream around 10–15 Mbit/s and schedule large off-site backups outside gaming sessions. A local copy to the mini PC’s LAN address does not consume that uplink.

<details>
<summary>Cloudflare measurement limits</summary>

**Limits of this run.** The first page load failed. The completed run had a long pause during the 1 MB downloads. Those samples ranged from 0.317 to 65.3 Mbit/s, while the six 10 MB downloads ranged from 128 to 216 Mbit/s. The four 10 MB uploads ranged from 56.3 to 62.3 Mbit/s. [Cloudflare’s method](https://blog.cloudflare.com/how-does-cloudflares-speed-test-really-work/) measures performance to its network across several transfer sizes. One run cannot establish peak capacity or locate the source of queueing.

</details>

### Router QoS under upload load

I ran three more Cloudflare tests in sequence on the same wired desktop. All three used IPv6 and the same test location as the original run. Each run reported zero loss over 1,000 packets. The latency columns show median round-trip times in milliseconds. Speeds are in Mbit/s.

| Run | QoS | Down | Up | Idle | During download | During upload | Upload jitter (ms) | Gaming |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| Original | Off | 176 | 58.5 | 14.8 | 17.5 | 85.9 | 61 | Average |
| 1 | On | 114 | 34.8 | 17.4 | 47.2 | 24.3 | 13 | Good |
| 2 | Off | 95.1 | 60.5 | 14.6 | 43.3 | 145 | 40.7 | Poor |
| 3 | On | 82.1 | 34.5 | 15.5 | 46.4 | 22.2 | 13.4 | Good |

**Decision** · I left QoS on. Uploads added 6.9 and 6.7 ms above idle in the two enabled runs, compared with 130.4 ms in the intervening control. The highest upload round trips were 70 and 94.5 ms with QoS on and 290 ms in the control. The trade-off was about 43% less upload throughput than in that control. Download speed varied throughout the sequence. Download latency stayed close to the control, with no clear improvement.

**Router settings** · In **Advanced → QoS** on the MB520-5G, I enabled QoS and entered 50 Mbps for upload and 300 Mbps for download. These are configuration values. Actual throughput appears in the table. The panel says IPv4 and IPv6 limits apply separately. I left IPTV QoS off, kept the default 60/30/10 priority shares and added no device or application rules. [Mercusys documents the bandwidth and priority controls](https://www.mercusys.com/ca/faq-1084/).

**Rollback** · In **Advanced → QoS**, clear **Enable** next to **QoS** and click **Save**. Leave the two numeric fields populated. This firmware rejected blank fields even when disabling QoS. Confirm that QoS remains unchecked after saving.

**Next check** · Repeat at a busy evening hour and test an actual game while a remote stream is active. The browser test measures the path to Cloudflare. A game server can use a different route, and the mobile connection can vary by time of day. Keep addresses, test IDs, account details and precise locations out of the public record.

## Repeat the test on Debian

I have yet to run this comparison on Debian. The results above came from Proxmox. Use a trusted home network, an Ethernet-connected desktop and an otherwise idle mini PC. No router port forwarding is needed. The test measures TCP traffic in memory, so the USB disk can stay unplugged.

**1. Check the path.** On Debian, run `nmcli device status` and `ip -br -4 addr`. Note the Wi-Fi interface and its LAN address privately. Confirm that Tailscale is connected. Install `iperf3` if needed with `sudo apt-get install --no-install-recommends iperf3`. Decline running it as a permanent daemon if asked. On Windows, install a [Windows build of iperf3](https://github.com/ar51an/iperf3-win-builds) if needed and open a fresh PowerShell window.

**2. On Debian**, run the block below from a Bash shell. It displays the channel and power setting before starting temporary listeners on the two specific IPv4 addresses. Expect channel 36 at 80 MHz and power saving off at home. If either listener reports an error, stop the test and check the port before proceeding.

```bash
(
  set -e
  read -r -p 'Wi-Fi interface: ' wifi
  sudo iw dev "$wifi" info | grep 'channel'
  sudo iw dev "$wifi" get power_save
  lan=$(ip -4 -o addr show dev "$wifi" scope global | awk 'NR==1 {print $4}' | cut -d/ -f1)
  peer=$(tailscale ip -4)
  [ -n "$lan" ] && [ -n "$peer" ] || { echo 'Missing address'; exit 1; }
  printf 'LAN %s\nTailscale %s\n' "$lan" "$peer"
  timeout 180s iperf3 -s -B "$lan" -p 5202 -i 0 &
  listener=$!
  trap 'kill "$listener" 2>/dev/null || true' EXIT
  timeout 180s iperf3 -s -B "$peer" -p 5203 -i 0
)
```

**3. In Windows PowerShell**, enter the addresses shown by Debian. Confirm the LAN route uses Ethernet and note the idle ping times. If the Ethernet adapter has a different name, check it against the physical connection.

```powershell
$mini = Read-Host 'Mini PC Wi-Fi IPv4'
$peer = Read-Host 'Mini PC Tailscale IPv4'
(Test-NetConnection -ComputerName $mini -InformationLevel Detailed).InterfaceAlias
ping.exe -n 10 $mini
ping.exe -n 10 $peer
```

Run the following while both listeners are active. A normal test sends data **to** the mini PC. The `-R` test sends data **from** the mini PC.

```powershell
iperf3.exe -c $mini -p 5202 -t 15 -i 0
iperf3.exe -c $mini -p 5202 -t 15 -i 0 -R
iperf3.exe -c $peer -p 5203 -t 15 -i 0
tailscale status | Select-String -SimpleMatch "$peer "
iperf3.exe -c $peer -p 5203 -t 15 -i 0 -R
tailscale status | Select-String -SimpleMatch "$peer "
```

**4. Record results.** Use the receiver rate. Label the Tailscale path [direct or relayed](https://tailscale.com/docs/reference/connection-types) if known. Stop the listeners with Ctrl+C or let the three-minute timers expire. Run three rounds in total, restarting the temporary listeners and checking the channel for each round. Alternate which path runs first. Compare medians. Keep raw addresses and endpoint listings private. For disk performance, use the [file copy test](#compare-file-transfers-and-storage).

## Compare file transfers and storage

Use the same non-sensitive video of at least 1 GB, the same transfer direction and the same client. Use a new destination filename for each copy. Wait for writes to finish. Run each available test three times and record the median. Divide file size in decimal MB by elapsed seconds to get MB/s.

| Test | Path | Destination | What it checks | Median MB/s |
| --- | --- | --- | --- | --- |
| A | Local IP | NVMe | Baseline with the current Wi-Fi link | Unmeasured |
| B | Tailscale address | Same NVMe folder | Effect of the Tailscale path | Unmeasured |
| C | Local IP | USB drive | Effect of changing storage | Unmeasured |

Use an existing authenticated file service for all three tests. If the current service is gone or a destination is unavailable, skip that row. Test B requires a Tailscale endpoint serving the same folder. If only a subnet router is available, a local copy to the LAN address may bypass it. Leave B unmeasured unless you can verify the route.

Keep the benchmark private. If the old web file manager and SMB are both available, repeat A with each and label the protocol.

| Result | Next check |
| --- | --- |
| A is fast, B is slow | Look for a persistent relay and repeat B after a direct connection forms. |
| A and B are similar, C is slow | Check USB disconnects, mount health and sustained disk writes. |
| All three are slow | Measure network throughput independently of disk I/O, then compare the transfer clients. |
| Copies are fast but playback stutters | Check direct play versus transcoding in Jellyfin and test the same video locally. |

These are diagnostic leads. A reinstall alone cannot establish what caused the original slowdown.

### References

- [Wireless signal fields in the supplicant driver interface](https://android.googlesource.com/platform/external/wpa_supplicant_8/+/c3b41ba025127c4a6cd2a567f9b904ea3fbaa826/src/drivers/driver.h)
- [Debian 13 iperf3 manual](https://manpages.debian.org/trixie/iperf3/iperf3.1.en.html)
- [Microsoft PowerShell connection diagnostics](https://learn.microsoft.com/en-us/powershell/module/nettcpip/test-netconnection)
- [Tailscale direct and relay connections](https://tailscale.com/docs/reference/troubleshooting/network-configuration/derp-routing)
- [Microsoft SMB transfer troubleshooting](https://learn.microsoft.com/en-us/troubleshoot/windows-server/networking/slow-smb-file-transfer)
