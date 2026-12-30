#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
root="$(mktemp -d)"
trap 'rm -rf "$root"' EXIT
sed '/^# ---- main ----/,$d' "$repo/install.sh" > "$root/functions.sh"
source "$root/functions.sh"
SCRIPT_DIR="$repo"
HOME="$root/test home"
BACKUP_ROOT="$HOME/backups"
dir="$HOME/.config/htop"
htop_file="$dir/htoprc"
mkdir -p "$dir"
sudo() { echo "unexpected sudo" >&2; exit 1; }

# Repair an inaccessible user-owned directory before checking for a backup.
echo original > "$htop_file"
chmod 000 "$dir"
install_htop
grep -Fxq original "$BACKUP_ROOT/.config/htop/htoprc"
cmp "$repo/htoprc" "$htop_file"
test -n "$(find "$htop_file" -perm 0644)"
if [ "$(id -u)" != 0 ]; then
    test -n "$(find "$dir" -perm 0755)"
fi
chmod 700 "$dir"

# Exercise the shared install without network or plugin setup.
install_neovim() { :; }
install_tpm() { :; }
kube="$HOME/.local/share/kube-ps1/kube-ps1.sh"
echo keep > "$htop_file"
check_skip() {
    rm -f "$kube"
    install_shared > "$root/log" 2>&1
    grep -q 'Skipping htop config' "$root/log"
    grep -Fxq keep "$htop_file"
    cmp "$repo/kube-ps1.sh" "$kube"
}

if [ "$(id -u)" != 0 ]; then
    chmod 500 "$dir"
    # SSH setup also uses chmod, so only reject the htop repair.
    chmod() { [ "$2" != "$dir" ] && command chmod "$@"; }
    check_skip
    unset -f chmod
    chmod 700 "$dir"
fi

cp() { [ "$2" != "$htop_file" ] && command cp "$@"; }
check_skip
unset -f cp
mv() { [ "$2" != "$htop_file" ] && command mv "$@"; }
check_skip
unset -f mv
echo 'htop installation checks passed'
