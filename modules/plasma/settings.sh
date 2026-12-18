#!/usr/bin/env bash
# modules/plasma/settings.sh: Plasma 6 settings. Each line is checked first and
# written only when the value differs, printing "changed: …"; a second run
# prints nothing. Most settings apply after logging out and back in.
#
# Add a setting: kset <file in ~/.config> <group> <key> <value>
# Find the file/group/key: change it in System Settings, then
#   git diff --no-index  (or compare ~/.config/<file> before and after).
set -euo pipefail

kset() { # kset <file> <group> <key> <value>
  local current
  current="$(kreadconfig6 --file "$1" --group "$2" --key "$3")"
  if [[ "$current" != "$4" ]]; then
    kwriteconfig6 --file "$1" --group "$2" --key "$3" "$4"
    echo "changed: $1 [$2] $3=$4"
  fi
}

colorscheme() { # the scheme's colours are copied into kdeglobals, so use Plasma's tool
  local current
  current="$(kreadconfig6 --file kdeglobals --group General --key ColorScheme)"
  if [[ "$current" != "$1" ]]; then
    if [[ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]]; then
      plasma-apply-colorscheme "$1"
    else # no desktop session (a VM over ssh): Qt needs a platform anyway
      QT_QPA_PLATFORM=offscreen plasma-apply-colorscheme "$1"
    fi
    echo "changed: colour scheme $1"
  fi
}

# Keyboard: US, Polish, Russian; Meta+Space switches between them.
kset kxkbrc Layout Use true
kset kxkbrc Layout LayoutList us,pl,ru
kset kxkbrc Layout ResetOldOptions true
kset kxkbrc Layout Options grp:win_space_toggle

# Dark colours (the built-in scheme closest to the Nord theme you use now).
colorscheme BreezeDark

# Links open in Chrome (module chrome).
kset kdeglobals General BrowserApplication google-chrome.desktop

# Gap between tiled windows.
kset kwinrc Tiling padding 2
