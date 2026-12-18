#!/usr/bin/env bash
# vendor-repo.sh <module-dir> <name> <key-url> <fingerprint>
#
# Adds a vendor's package repository the way the vendor's own package expects
# it, for vendors whose package writes and keeps its own repo file after
# install (1Password, VS Code, Chrome). On Ubuntu, mise's
# [bootstrap.apt.sources] would add a second entry for the same repo with a
# different Signed-By, and apt then refuses to read any source at all.
#
#   Fedora: <module-dir>/<name>.repo    -> /etc/yum.repos.d/<name>.repo (enabled if present but disabled)
#   Ubuntu: <module-dir>/<name>.sources -> /etc/apt/sources.list.d/<name>.sources,
#           key -> the keyring its Signed-By line names (as the vendor's package writes it)
#
# The key must have the given fingerprint (its primary key), on both distros.
# Called from a module's pre-packages hook:
#   bash {{config_root}}/../base/vendor-repo.sh {{config_root}} vscode https://… BC52…
set -euo pipefail

dir="$1" name="$2" key_url="$3" fpr="${4// /}"
S=; [ "$(id -u)" -eq 0 ] || S=sudo

key="$(mktemp)"
trap 'rm -f "$key"' EXIT
fetch_key() { # downloads the key to $key and checks its fingerprint
  local got
  curl -fsSL -o "$key" "$key_url"
  got="$(gpg --show-keys --with-colons "$key" 2>/dev/null | awk -F: '/^fpr/{print $10; exit}')"
  if [[ "$got" != "$fpr" ]]; then
    echo "vendor-repo: key from $key_url has fingerprint ${got:-none}, expected $fpr" >&2
    exit 1
  fi
}

if [ -f /etc/fedora-release ]; then
  target="/etc/yum.repos.d/$name.repo"
  if [ ! -f "$target" ]; then
    fetch_key
    $S rpm --import "$key"
    $S install -m 0644 "$dir/$name.repo" "$target"
    echo "vendor-repo: added $target"
  elif grep -q '^enabled *= *0' "$target"; then
    # Fedora's third-party repo files (google-chrome) ship disabled.
    $S sed -i 's/^enabled *= *0/enabled=1/' "$target"
    echo "vendor-repo: enabled $target"
  fi
else
  target="/etc/apt/sources.list.d/$name.sources"
  if [ ! -f "$target" ]; then
    keyring="$(sed -n 's/^Signed-By: *//p' "$dir/$name.sources")"
    [[ "$keyring" == /usr/share/keyrings/*.gpg ]] || { echo "vendor-repo: $dir/$name.sources needs Signed-By: /usr/share/keyrings/<x>.gpg" >&2; exit 1; }
    fetch_key
    gpg --dearmor <"$key" | $S install -m 0644 /dev/stdin "$keyring"
    $S install -m 0644 "$dir/$name.sources" "$target"
    $S apt-get update -qq
    echo "vendor-repo: added $target"
  fi
fi
