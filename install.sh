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

link "ghostty/config"                "$CONFIG_DIR/ghostty/config"
link "helix/config.toml"             "$CONFIG_DIR/helix/config.toml"
link "helix/languages.toml"          "$CONFIG_DIR/helix/languages.toml"
link "helix/themes/storm_mod.toml"   "$CONFIG_DIR/helix/themes/storm_mod.toml"
link "niri/config.kdl"               "$CONFIG_DIR/niri/config.kdl"
link "starship.toml"                 "$CONFIG_DIR/starship.toml"
link "zed/settings.json"             "$CONFIG_DIR/zed/settings.json"
link ".tmux.conf"                    "$HOME/.tmux.conf"
