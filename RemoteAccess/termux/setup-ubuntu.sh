#!/usr/bin/env bash
# Second-stage setup, run inside proot Ubuntu.
# Installs Node.js, Claude Code, OpenSSH client, generates an SSH key,
# and configures ~/.ssh/config for the Windows host.
#
# Usage (inside proot Ubuntu, as root):
#   bash setup-ubuntu.sh <windows-tailscale-ip> <windows-username>

set -euo pipefail

if [ "$#" -ne 2 ]; then
    echo "Usage: $0 <windows-tailscale-ip> <windows-username>"
    exit 1
fi

WIN_IP="$1"
WIN_USER="$2"

apt update
apt install -y curl nodejs npm openssh-client

if ! command -v claude >/dev/null 2>&1; then
    npm install -g @anthropic-ai/claude-code
fi

mkdir -p ~/.ssh
chmod 700 ~/.ssh

if [ ! -f ~/.ssh/id_ed25519 ]; then
    ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -N "" -C "termux-ubuntu-to-${WIN_USER}"
fi

cat > ~/.ssh/config <<EOF
Host kspc
    HostName ${WIN_IP}
    User ${WIN_USER}
    IdentityFile ~/.ssh/id_ed25519
    IdentitiesOnly yes
EOF
chmod 600 ~/.ssh/config

echo
echo "=== Setup complete ==="
echo
echo "Public key (add to Windows C:\\ProgramData\\ssh\\administrators_authorized_keys):"
echo
cat ~/.ssh/id_ed25519.pub
echo
echo "After adding the key on Windows, test with:"
echo "  ssh kspc whoami"
