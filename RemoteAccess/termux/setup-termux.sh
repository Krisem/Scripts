#!/data/data/com.termux/files/usr/bin/bash
# First-stage Termux setup. Installs proot Ubuntu, then chains to setup-ubuntu.sh inside it.
#
# Usage (in Termux):
#   bash setup-termux.sh

set -euo pipefail

pkg update -y
pkg upgrade -y
pkg install -y proot-distro

if ! proot-distro list --installed 2>/dev/null | grep -q ubuntu; then
    proot-distro install ubuntu
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cp "$SCRIPT_DIR/setup-ubuntu.sh" "$PREFIX/var/lib/proot-distro/installed-rootfs/ubuntu/root/setup-ubuntu.sh"

echo
echo "Termux side ready. Now run:"
echo "  proot-distro login ubuntu -- bash /root/setup-ubuntu.sh <windows-tailscale-ip> <windows-username>"
