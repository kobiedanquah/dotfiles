# dotfiles

Personal Linux desktop and developer dotfiles built around **Niri** and a custom **Quickshell** bar/shell, unified with the **Ayu Mirage** color palette and **Cascadia Mono** typography.

## Screenshots

![Desktop](screenshots/desktop.jpg)
![Niri Overview & Control Center](screenshots/control-center.jpg)

## Stack Overview

| Component | Tool | Config Path | Notes |
| --- | --- | --- | --- |
| Wayland Compositor | [Niri](https://github.com/YaLTeR/niri) | [`niri/config.kdl`](niri/config.kdl) | Scrollable-tiling layout, gradient focus ring, shadows, frosted launcher blur |
| Desktop Shell & Bar | [Quickshell](https://quickshell.outfoxxed.me/) | [`quickshell/`](quickshell/) | Three floating top-bar islands, Control Center, Calendar, Media (MPRIS), Notifications, OSD, and Wallpaper renderer |
| App Launcher | [Fuzzel](https://codeberg.org/dnkl/fuzzel) | [`fuzzel/fuzzel.ini`](fuzzel/fuzzel.ini) | Frosted overlay launcher |
| Screen Locker | [swaylock](https://github.com/swaywm/swaylock) | [`swaylock/config`](swaylock/config) | Minimal lock ring |
| Terminal | [Ghostty](https://ghostty.org/) | [`ghostty/config`](ghostty/config) | Ayu Mirage, Cascadia Mono, hidden titlebar when maximized |
| Multiplexer | [tmux](https://github.com/tmux/tmux) | [`.tmux.conf`](.tmux.conf) | `Ctrl-a` prefix, vim pane navigation, status bar |
| Prompt | [Starship](https://starship.rs/) | [`starship.toml`](starship.toml) | Compact single-line prompt with `λ` indicator |
| Editors | [Helix](https://helix-editor.com/) / [Zed](https://zed.dev/) | [`helix/`](helix/), [`zed/settings.json`](zed/settings.json) | Helix modal editing, LSP & auto-format configs |


## Prerequisites

### Desktop & Shell
- [niri](https://github.com/YaLTeR/niri) — Wayland compositor
- [Quickshell](https://quickshell.outfoxxed.me/) (with Qt 6 `QtQuick.Effects`) — bar, Control Center, OSD, notifications, and wallpaper
- [Fuzzel](https://codeberg.org/dnkl/fuzzel) — application launcher
- [swaylock](https://github.com/swaywm/swaylock) — screen locker
- [PipeWire](https://pipewire.org/) & [WirePlumber](https://pipewire.pages.freedesktop.org/wireplumber/) (`wpctl`) — audio routing and volume keys
- [NetworkManager](https://networkmanager.dev/) (`nmcli`) — Wi-Fi & Ethernet controls
- [BlueZ](https://www.bluez.org/) — Bluetooth device management
- [UPower](https://upower.freedesktop.org/) & [power-profiles-daemon](https://gitlab.freedesktop.org/upower/power-profiles-daemon) — battery telemetry and power profiles
- `systemd-logind` (`busctl`) — screen brightness control without root or `brightnessctl`
- `libnotify` (`notify-send`) — low-battery notifications

### Terminal & Editors
- [Ghostty](https://ghostty.org/), [tmux](https://github.com/tmux/tmux), [Starship](https://starship.rs/)
- [Helix](https://helix-editor.com/) and/or [Zed](https://zed.dev/) (plus language servers listed in [`helix/languages.toml`](helix/languages.toml): `gopls`, `goimports`, `basedpyright`, `ruff`, `dart`, `tombi`, `typescript-language-server`, `vscode-html-language-server`, `vscode-css-language-server`, `emmet-ls`, `prettier`)

### Fonts
- [Cascadia Mono](https://github.com/microsoft/cascadia-code) — primary monospace font across the bar, launcher, locker, terminal, and editors
- [Nerd Fonts Symbols Only](https://www.nerdfonts.com/) (`Symbols Nerd Font`) — fallback icons used throughout the Quickshell bar and popups

## Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/kobiedanquah/dotfiles.git ~/dotfiles
   cd ~/dotfiles
   ```

2. Run the symlink installer:
   ```bash
   ./install.sh
   ```
   - Respects `$XDG_CONFIG_HOME` (defaults to `~/.config`) and creates missing parent directories.
   - Backs up any existing non-symlink files to `<file>.bak.<timestamp>` before linking.
   - Links individual files rather than entire app directories so local files (such as extra themes or editor extensions) remain intact.

3. Start (or restart) Quickshell if already inside a Niri session:
   ```bash
   qs kill; qs -d -n
   ```
   *(Niri automatically launches `qs -n` at startup; stop any other notification daemon such as `mako`, `dunst`, or `swaync` so Quickshell can claim `org.freedesktop.Notifications`.)*

## Machine-Specific Tweaks

If setting this up on a different machine, check these two places first:

- **Monitor layout** — [`niri/config.kdl`](niri/config.kdl) defines `output "HDMI-A-1"` (`3840x2160@60`, scale `1.5`) and `output "eDP-1"` (`1920x1080@60`, scale `1.2`). Run `niri msg outputs` to list your display names and adjust modes/scales accordingly.
- **Wallpapers** — [`quickshell/Theme.qml`](quickshell/Theme.qml) scans `~/Pictures/Wallpapers` (falling back to top-level images in `~/Pictures`) and defaults to `~/Pictures/wallpaper.png` on first run. Drop your wallpapers into `~/Pictures/Wallpapers` and pick one from the bar's wallpaper button (persisted in `~/.local/state/quickshell/appearance.json`).
