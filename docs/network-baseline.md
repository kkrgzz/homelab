[Homelab](../README.md) / Networking

# What slowed down file uploads?

**Open question** · I don’t have a reliable measurement from the original Jellyfin setup. I’ll compare paths on the same machine before making changes.

## What I know

The Windows desktop reported a 1 Gbps Ethernet link and a 286.8 Mbps Wi-Fi link. Both figures came from the desktop. They tell me neither the mini PC’s Wi-Fi speed nor the actual file transfer rate.

The intended local path is **desktop → Ethernet → home router → Wi-Fi → mini PC**. The first check is which interface Windows actually picks.

## 1. Check the local path

Run this in PowerShell on the desktop. Use the local address of the device serving the files. If the file service runs in a VM with its own address, use that address.

```powershell
$lanAddress = Read-Host 'Local IP of the file server'
Test-NetConnection -ComputerName $lanAddress -InformationLevel Detailed |
    Select-Object InterfaceAlias, PingSucceeded
```

Look for `Ethernet` under `InterfaceAlias`. If it says `Wi-Fi`, both ends may be using the same radio channel. A failed ping can also mean the destination blocks ICMP. Check that the actual file service opens before drawing a conclusion.

## 2. Check the Tailscale path

On the same desktop, with Tailscale connected, run the following against the Tailscale device that carries the file traffic. For a routed subnet, use the subnet router.

```powershell
$peer = Read-Host 'Tailscale device name or address'
tailscale ping $peer
```

A connection may start on a relay and switch to a direct path. Check the final replies and run `tailscale status` during the transfer. Record only the path type. Keep addresses, device names and raw output private.

## 3. Change one variable at a time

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

- [Microsoft PowerShell connection diagnostics](https://learn.microsoft.com/en-us/powershell/module/nettcpip/test-netconnection)
- [Tailscale direct and relay connections](https://tailscale.com/docs/reference/troubleshooting/network-configuration/derp-routing)
- [Microsoft SMB transfer troubleshooting](https://learn.microsoft.com/en-us/troubleshoot/windows-server/networking/slow-smb-file-transfer)
