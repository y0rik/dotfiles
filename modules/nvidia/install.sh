#!/usr/bin/env bash
# modules/nvidia/install.sh: NVIDIA driver, only with an NVIDIA GPU.
# Exit 3 = skipped (no GPU). Safe to re-run: installs only what's missing.
set -euo pipefail
S=; [ "$(id -u)" -eq 0 ] || S=sudo

gpu=""
for dev in /sys/bus/pci/devices/*; do
  # vendor 0x10de = NVIDIA; class 0x03xxxx = display controller
  if [[ "$(cat "$dev/vendor")" == 0x10de && "$(cat "$dev/class")" == 0x03* ]]; then gpu="${dev##*/}"; fi
done
if [[ -z "$gpu" ]]; then
  echo "SKIP: no NVIDIA GPU"
  exit 3
fi
echo "NVIDIA GPU at $gpu"

if [ -f /etc/fedora-release ]; then
  if ! rpm -q rpmfusion-free-release rpmfusion-nonfree-release >/dev/null; then
    v="$(rpm -E %fedora)"
    $S dnf install -y \
      "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$v.noarch.rpm" \
      "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$v.noarch.rpm"
  fi
  if ! rpm -q akmod-nvidia >/dev/null; then
    $S dnf install -y akmod-nvidia xorg-x11-drv-nvidia-cuda
  fi
  # Build the module for the running kernel now, if its kernel-devel is there
  # (does nothing if it's built). A fresh install often runs an older kernel
  # than the kernel-devel akmod-nvidia pulled in; akmods then builds at boot.
  if [ -d "/usr/src/kernels/$(uname -r)" ]; then $S akmods --kernels "$(uname -r)"; fi
else
  if ! dpkg-query -W -f '${Status}\n' 'nvidia-driver-*' 2>/dev/null | grep -q 'install ok installed'; then
    command -v ubuntu-drivers >/dev/null || $S apt-get install -y ubuntu-drivers-common
    $S ubuntu-drivers install
  fi
  # ubuntu-drivers exits 0 when it finds nothing to install.
  dpkg-query -W -f '${Status}\n' 'nvidia-driver-*' 2>/dev/null | grep -q 'install ok installed' \
    || { echo "ubuntu-drivers installed no nvidia-driver package"; exit 1; }
fi

# The kernel module may only exist for a newer kernel than the running one
# (built at the next boot), so its absence here is a note, not a failure;
# the package checks above are the install check.
if [ -r /proc/driver/nvidia/version ]; then
  sed -n 1p /proc/driver/nvidia/version
else
  echo "driver installed but not loaded: reboot (with Secure Boot on, Fedora first needs the akmods key enrolled: see README)"
fi
