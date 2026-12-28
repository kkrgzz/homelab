[Homelab](../README.md) / Remote access

# Connecting to the server from Windows

I use Debian’s OpenSSH server on the LAN and over Tailscale. [Tailscale SSH](https://tailscale.com/docs/features/tailscale-ssh) is a separate feature. My Windows desktop uses a passphrase-protected key. I keep password login available for my regular Debian account on other trusted devices.

| I want to… | Start here |
| --- | --- |
| Connect after installing Debian | [First LAN login](#first-lan-login) |
| Connect from a different network | [Join the tailnet](#join-the-tailnet) |
| Set up my everyday Windows computer | [Add a key](#add-a-key-for-one-windows-computer), then [configure the shortcut](#windows-shortcut) |
| Use a trusted device without copying a private key | [Password access](#password-access-from-another-device) |
| Open Cockpit or Dockge in a browser | [Private HTTPS](#private-https-for-the-panels) |

## First LAN login

On the **Debian console**, read the address of the active LAN adapter and the server’s ED25519 fingerprint. Keep this trusted session available until a second session works.

```bash
ip -br -4 addr
sudo ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
```

On **Windows PowerShell**, enter the regular Debian username and the LAN address without its subnet suffix. The examples use the Windows OpenSSH client. If a command is missing, install the OpenSSH Client optional feature first.

```powershell
$account = Read-Host 'Debian username'
$lan = Read-Host 'Debian LAN address'
ssh.exe -o HostKeyAlgorithms=ssh-ed25519 "$account@$lan"
```

Compare the fingerprint before accepting a new host key. Stop on a mismatch. A reinstall can change host keys. Verify the replacement at the console before updating the matching saved entry. Enter the Debian password at the SSH prompt, then run `whoami`. Keep this session open.

## Join the tailnet

Finish the [network handover](debian-networking.md#hand-wi-fi-over-to-networkmanager) before relying on remote access. After the reboot, check the current LAN address at the console and open a fresh LAN session. Install Tailscale on Debian using the [Trixie repository instructions](https://pkgs.tailscale.com/stable/#debian-trixie). Once the package is installed, run the following in a **Debian shell** as the regular user.

```bash
sudo systemctl enable --now tailscaled
sudo tailscale up
systemctl is-active tailscaled
systemctl is-enabled tailscaled
tailscale ip -4
```

Complete the sign-in link privately. Install the [Windows client](https://tailscale.com/download/windows) and sign in to the same tailnet with an authorized account. Review the device name before enabling HTTPS. I used the server’s Tailscale IPv4 address for SSH so the shortcut can survive a change of home router.

In a **second Windows PowerShell window**, test the new address. The same Debian server must present the same ED25519 fingerprint as it did over the LAN.

```powershell
$account = Read-Host 'Debian username'
$peer = Read-Host 'Debian Tailscale IPv4'
$server = "$account@$peer"
tailscale ping $peer
ssh.exe -o HostKeyAlgorithms=ssh-ed25519 $server whoami
```

The last command should print the regular username. A successful Tailscale ping alone does not test SSH authentication. Keep this PowerShell window open for the key setup.

## Add a key for one Windows computer

Skip this section on a password-only client. For a new trusted computer, create its own key. I use a distinct filename so it cannot collide with my default Git key.

**Windows PowerShell**, using the same account that will run SSH. Choose a passphrase at the prompt. If the file exists, inspect its public key or choose another filename. Never overwrite an existing key to repeat these steps.

```powershell
$key = Join-Path $HOME '.ssh\id_ed25519_homelab'
if ((Test-Path -LiteralPath $key) -or (Test-Path -LiteralPath "$key.pub")) {
    Write-Host 'Key path already in use. Skipping generation.'
} else {
    ssh-keygen.exe -t ed25519 -f $key -C homelab
}
```

After confirming which key to use, show its fingerprint and copy the **single public line** starting with `ssh-ed25519`. The file without the `.pub` suffix stays private on Windows.

```powershell
ssh-keygen.exe -lf "$key.pub"
Get-Content -LiteralPath "$key.pub"
```

In the **existing Debian session**, run these as the target regular user, without sudo. Append the public line to [`authorized_keys`](https://manpages.debian.org/trixie/openssh-server/sshd.8.en.html) only if it is missing. Preserve existing entries, save and exit the editor.

```bash
mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
touch "$HOME/.ssh/authorized_keys"
chmod 600 "$HOME/.ssh/authorized_keys"
nano "$HOME/.ssh/authorized_keys"
ssh-keygen -lf "$HOME/.ssh/authorized_keys"
```

The list should include the Windows public key fingerprint. This is the user key, distinct from the server fingerprint checked at first login. In **Windows PowerShell**, test the key explicitly with the variables from above. Re-enter the username, address and key path if you changed windows.

```powershell
ssh.exe -i $key -o IdentitiesOnly=yes -o PreferredAuthentications=publickey -o StrictHostKeyChecking=yes $server whoami
```

Expect the Debian username. A prompt for the local key passphrase is normal. If this fails, keep the working session and check the account name, key fingerprint and file permissions.

## Windows shortcut

After a successful key login, open the per-user configuration in PowerShell. If needed, create the file with no extension.

```powershell
$config = Join-Path $HOME '.ssh\config'
if (-not (Test-Path -LiteralPath $config)) {
    New-Item -ItemType File -Path $config | Out-Null
}
notepad.exe $config
```

Add this [host block](https://man.openbsd.org/ssh_config) before broad rules such as `Host *`. Replace the two angle-bracket values with the address already verified above and the regular account. Match the filename to the key you tested. Keep other hosts intact and avoid duplicate aliases.

```sshconfig
Host homelab
    HostName <server-tailscale-ipv4>
    User <debian-username>
    IdentityFile ~/.ssh/id_ed25519_homelab
    IdentitiesOnly yes
    PreferredAuthentications publickey
    StrictHostKeyChecking yes
    ForwardAgent no
```

The first command below [prints effective settings](https://man.openbsd.org/ssh.1#G) without connecting. The second makes a new connection. The alias lives only on this Windows account. Debian’s hostname and the Tailscale DNS name can differ from it.

```powershell
ssh.exe -G homelab | Select-String '^(hostname|user|identityfile|identitiesonly|stricthostkeychecking) '
ssh.exe homelab whoami
```

### Optional Windows SSH agent

On my personal desktop I use the [Windows SSH agent](https://learn.microsoft.com/en-us/windows-server/administration/openssh/openssh_keymanagement). To start it automatically, run once in **PowerShell as Administrator**.

```powershell
Set-Service -Name ssh-agent -StartupType Automatic
Start-Service -Name ssh-agent
Get-Service -Name ssh-agent
```

Once the service is running, return to **normal PowerShell** under the account that owns the key. Unlock the key at the prompt.

```powershell
ssh-add.exe "$HOME\.ssh\id_ed25519_homelab"
ssh.exe -o BatchMode=yes homelab whoami
ssh.exe homelab
```

At home the batch test returned the username without a prompt and the last command opened a shell. Keep a working session open whenever changing authentication settings.

## Password access from another device

On a trusted client, use `ssh user@host` with the LAN address at home or the Tailscale address from an authorized client. Check the host fingerprint on first use. Enter only the regular Debian account password. I use `sudo` for administration.

On this server, [`sshd -T`](https://manpages.debian.org/trixie/openssh-server/sshd.8.en.html) reported `pubkeyauthentication yes` and `passwordauthentication yes`. The [root login setting](https://manpages.debian.org/trixie/openssh-server/sshd_config.5.en.html#PermitRootLogin) blocks root password login. The Windows shortcut uses only the key. To test password login for one connection without editing that shortcut, run in a second PowerShell window.

```powershell
ssh.exe -o PubkeyAuthentication=no -o PreferredAuthentications=password homelab whoami
```

## Private HTTPS for the panels

Both panels run behind [Tailscale Serve](https://tailscale.com/docs/features/tailscale-serve). I keep the router free of inbound port forwards for these services. Review the tailnet access rules for SSH and both panel ports. A `tailnet only` label describes the network boundary. Check separately which users and devices have access.

1. Choose a non-sensitive device name. Enable MagicDNS and HTTPS if prompted. The [public certificate log](https://tailscale.com/docs/how-to/set-up-https-certificates#machine-names-in-the-public-ledger) includes the full DNS name. Keep the approval link private and leave Funnel off.
2. Run `sudo tailscale serve status` on Debian before adding a route. Check that the intended port is free. Follow each service guide to start its local listener and add exactly one background route.
3. On an authorized client, use the full HTTPS URL printed for each panel. Stop on a certificate warning. Test the application login and a live action, such as opening Cockpit’s terminal.

| Service | Browser port | Local backend | Sign in with |
| --- | --- | --- | --- |
| [Cockpit](../services/cockpit/README.md#fresh-installation) | 8443 | `https://127.0.0.1:9090` | Regular Debian account |
| [Dockge](../services/dockge/README.md#private-https-access) | 443 | `http://127.0.0.1:5001` | Separate Dockge administrator |

[Background Serve routes](https://tailscale.com/docs/reference/tailscale-cli/serve#effects-of-rebooting-and-restarting) persist across restarts. Stop only the route you intend to change. A full reset would affect both panels.

## Checks outside the home

I verified the LAN and Tailscale SSH host keys matched and tested both panels from home. I could reach the server while away from home. The exact client path and individual off-site results still need recording.

- [ ] On a trusted client using mobile data with home Wi-Fi and Ethernet disconnected, verify `ssh user@host whoami` using the server’s Tailscale address.
- [ ] Sign in to Cockpit on 8443 and open Terminal. Check the Dockge dashboard on 443.
- [ ] When local recovery is available, repeat after a cold boot before anyone signs in locally. See the [network acceptance tests](debian-networking.md#acceptance-tests).

Keep hostnames, addresses, fingerprints, account names and raw connection output private.
