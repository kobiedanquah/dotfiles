#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"

link() {
  local src="$DOTFILES_DIR/$1"
  local dst="$2"

  mkdir -p "$(dirname "$dst")"

  if [ -e "$dst" ] && [ ! -L "$dst" ]; then
    local backup="${dst}.bak.$(date +%Y%m%d%H%M%S)"
    mv "$dst" "$backup"
    echo "backed up: $dst -> $backup"
  fi

  ln -sfn "$src" "$dst"
  echo "linked: $dst -> $src"
}

link "fuzzel/fuzzel.ini"             "$CONFIG_DIR/fuzzel/fuzzel.ini"
link "ghostty/config"                "$CONFIG_DIR/ghostty/config"
link "helix/config.toml"             "$CONFIG_DIR/helix/config.toml"
link "helix/languages.toml"          "$CONFIG_DIR/helix/languages.toml"
link "helix/themes/storm_mod.toml"   "$CONFIG_DIR/helix/themes/storm_mod.toml"
link "niri/config.kdl"               "$CONFIG_DIR/niri/config.kdl"
link "quickshell/qmldir"             "$CONFIG_DIR/quickshell/qmldir"
link "quickshell/shell.qml"          "$CONFIG_DIR/quickshell/shell.qml"
link "quickshell/Theme.qml"          "$CONFIG_DIR/quickshell/Theme.qml"
link "quickshell/Niri.qml"           "$CONFIG_DIR/quickshell/Niri.qml"
link "quickshell/Notifications.qml"  "$CONFIG_DIR/quickshell/Notifications.qml"
link "quickshell/Brightness.qml"     "$CONFIG_DIR/quickshell/Brightness.qml"
link "quickshell/Wallpaper.qml"      "$CONFIG_DIR/quickshell/Wallpaper.qml"
link "quickshell/Bar.qml"            "$CONFIG_DIR/quickshell/Bar.qml"
link "quickshell/BarTooltip.qml"     "$CONFIG_DIR/quickshell/BarTooltip.qml"
link "quickshell/Osd.qml"            "$CONFIG_DIR/quickshell/Osd.qml"
link "quickshell/Workspaces.qml"     "$CONFIG_DIR/quickshell/Workspaces.qml"
link "quickshell/WindowTitle.qml"    "$CONFIG_DIR/quickshell/WindowTitle.qml"
link "quickshell/SystemTrayWidget.qml" "$CONFIG_DIR/quickshell/SystemTrayWidget.qml"
link "quickshell/NetworkWidget.qml"    "$CONFIG_DIR/quickshell/NetworkWidget.qml"
link "quickshell/BluetoothWidget.qml"  "$CONFIG_DIR/quickshell/BluetoothWidget.qml"
link "quickshell/AudioWidget.qml"      "$CONFIG_DIR/quickshell/AudioWidget.qml"
link "quickshell/BatteryWidget.qml"    "$CONFIG_DIR/quickshell/BatteryWidget.qml"
link "quickshell/NotificationWidget.qml" "$CONFIG_DIR/quickshell/NotificationWidget.qml"
link "quickshell/NotificationCard.qml"   "$CONFIG_DIR/quickshell/NotificationCard.qml"
link "quickshell/NotificationToasts.qml" "$CONFIG_DIR/quickshell/NotificationToasts.qml"
link "quickshell/AppearanceWidget.qml"   "$CONFIG_DIR/quickshell/AppearanceWidget.qml"
link "quickshell/PowerWidget.qml"        "$CONFIG_DIR/quickshell/PowerWidget.qml"
link "quickshell/ControlCenter.qml"      "$CONFIG_DIR/quickshell/ControlCenter.qml"
link "quickshell/WifiPanel.qml"          "$CONFIG_DIR/quickshell/WifiPanel.qml"
link "quickshell/BluetoothPanel.qml"     "$CONFIG_DIR/quickshell/BluetoothPanel.qml"
link "quickshell/AudioPanel.qml"         "$CONFIG_DIR/quickshell/AudioPanel.qml"
link "quickshell/PowerPanel.qml"         "$CONFIG_DIR/quickshell/PowerPanel.qml"
link "quickshell/ClockWidget.qml"      "$CONFIG_DIR/quickshell/ClockWidget.qml"
link "quickshell/MediaWidget.qml"      "$CONFIG_DIR/quickshell/MediaWidget.qml"
link "quickshell/VolumeSlider.qml"     "$CONFIG_DIR/quickshell/VolumeSlider.qml"
link "starship.toml"                 "$CONFIG_DIR/starship.toml"
link "zed/settings.json"             "$CONFIG_DIR/zed/settings.json"
link ".tmux.conf"                    "$HOME/.tmux.conf"
