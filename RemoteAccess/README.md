# Remote Windows Access via Claude Code

Setup that lets Claude Code (running in proot Ubuntu inside Termux on Android)
control a Windows desktop over Tailscale via SSH.

## Architecture

```
Android Pixel
  └── Termux
       └── proot Ubuntu
            ├── Claude Code CLI
            └── ssh client ──► Tailscale ──► Windows OpenSSH server (PowerShell)
```

Tailscale on Android routes all traffic from Termux (and the proot environment
on top of it) through the tailnet automatically.

## Prerequisites

- Tailscale account with the Windows PC, Android phone, and any other clients
  connected to the same tailnet.
- Admin access to the Windows PC.
- Termux installed from F-Droid or the GitHub releases page (the Play Store
  build is too old). See https://github.com/termux/termux-app/releases/latest
  and download the `arm64-v8a` APK for Pixel.

## Windows side

Run as Administrator in PowerShell:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\windows\setup-remote-access.ps1 -PublicKey "<paste public key from Termux setup>"
```

The script installs OpenSSH Server, sets PowerShell as the default shell,
writes the supplied public key to `administrators_authorized_keys` with the
right ACLs, and ensures the firewall rule exists.

Note the Tailscale IP of the Windows PC (`tailscale ip -4`) — you need it for
the Termux setup.

## Android / Termux side

In Termux (after first run finishes initializing):

```bash
bash termux/setup-termux.sh
```

Then drop into the Ubuntu environment and finish setup:

```bash
proot-distro login ubuntu -- bash /root/setup-ubuntu.sh <windows-tailscale-ip> <windows-username>
```

Copy the public key it prints into the Windows step above.

## Daily use

In Termux:

```bash
proot-distro login ubuntu
claude
```

From inside Claude Code, run PowerShell commands on the Windows PC with:

```bash
ssh kspc 'Get-Process | Sort-Object CPU -Descending | Select-Object -First 5'
```

## Adding another device

Any Mac, Linux, or other machine can be added the same way. Each device gets
its own SSH key; all keys are appended to `administrators_authorized_keys` on
Windows. Removing a device later means deleting its line from that file.

### macOS

```bash
brew install --cask tailscale            # then sign in to the same tailnet
mkdir -p ~/.ssh && chmod 700 ~/.ssh
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -N "" -C "macbook-to-kspc"
cat ~/.ssh/id_ed25519.pub                # copy this line

cat >> ~/.ssh/config <<'EOF'
Host kspc
    HostName <windows-tailscale-ip>
    User <windows-username>
    IdentityFile ~/.ssh/id_ed25519
    IdentitiesOnly yes
EOF
chmod 600 ~/.ssh/config
```

Optionally install Claude Code:

```bash
brew install node                        # if Node.js isn't already installed
npm install -g @anthropic-ai/claude-code
```

### Linux

Same as macOS but install Tailscale via `curl -fsSL https://tailscale.com/install.sh | sh`
and OpenSSH client via the distro package manager (typically already present).

### Append the new key on Windows

In admin PowerShell — note `Add-Content`, **not** `Set-Content`, so existing
keys are preserved:

```powershell
$key = '<paste public key from the new device>'
$path = 'C:\ProgramData\ssh\administrators_authorized_keys'
Add-Content -Path $path -Value $key -Encoding UTF8
icacls $path /inheritance:r /grant "Administrators:F" /grant "SYSTEM:F"
Get-Content $path                        # should now show one line per device
```

Test from the new device:

```bash
ssh kspc whoami                          # expect: <hostname>\<username>
```

## Troubleshooting

- **`Permission denied (publickey)`**: confirm the public key in
  `C:\ProgramData\ssh\administrators_authorized_keys` matches
  `~/.ssh/id_ed25519.pub` inside Ubuntu, and that the file ACLs only grant
  Administrators and SYSTEM (the script handles this).
- **`Connection timed out`**: Tailscale on Android may have been killed by
  battery optimization. Open the Tailscale app and confirm the VPN is active.
- **`sethostname: Use the Network Control Panel Applet`**: SSH is hitting
  `cmd.exe` instead of PowerShell. Re-run the `DefaultShell` registry
  configuration from `setup-remote-access.ps1`.
- **`Unsupported platform: android-arm64` when installing Claude Code**:
  Claude Code is being installed in Termux directly instead of inside proot
  Ubuntu. Run `proot-distro login ubuntu` first.
