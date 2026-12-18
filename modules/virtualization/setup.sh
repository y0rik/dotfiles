#!/usr/bin/env bash
# modules/virtualization/setup.sh: libvirt group, service, and a virsh check.
set -euo pipefail
S=; [ "$(id -u)" -eq 0 ] || S=sudo
u="$(id -un)"

if ! id -nG "$u" | tr ' ' '\n' | grep -qx libvirt; then
  $S usermod -aG libvirt "$u"
  echo "added $u to the libvirt group: log out and back in to use virsh/virt-manager without sudo"
fi

if [ -d /run/systemd/system ]; then
  # Fedora runs libvirt as one daemon per driver (virtqemud, …), Ubuntu as libvirtd.
  if [ -f /etc/fedora-release ]; then units=(virtqemud.socket virtnetworkd.socket virtstoraged.socket); else units=(libvirtd.service); fi
  for unit in "${units[@]}"; do
    systemctl is-enabled --quiet "$unit" || $S systemctl enable --now "$unit"
  done
  # As you, through the new group (before you log in again).
  sg libvirt -c 'virsh -c qemu:///system list --all' >/dev/null
  echo "virsh: system connection ok"
else
  echo "no systemd running (container?): libvirt not started"
fi
