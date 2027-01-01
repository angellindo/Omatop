# OmaTop

> A fast, visual system monitor for **Omarchy** (Arch Linux + Hyprland) — 100% local, GPU-rendered natively with **[Blood](https://blood-lang.org/)** (`0.0.25`) + **[BloodHeroUI](https://github.com/Porabuild/BloodHeroUI)** (`v0.2.0`), and approachable for Linux beginners.

![OmaTop Summary view running natively on Omarchy](docs/assets/omatop-summary.png)

## Key Features

### Highlights

- **Fast & Native** — GPU-rendered Wayland app with a lean footprint (no Electron, WebView, or browser overhead).
- **100% Local & Private** — Zero telemetry, zero update checks, and zero outbound network connections.
- **Omarchy Theme Sync** — Follows your active Omarchy theme automatically (4.0 & 3.x), plus 5 built-in dark & light presets.
- **Beginner-Friendly Tooltips** — Hover any section title or technical term for a short, plain-English explanation.
- **Laptop & Battery Friendly** — Keeps idle discrete GPUs asleep and only polls heavy probes when you open their views.
- **Responsive & Customizable** — Wide split-screen layout on large monitors, resizable/toggleable table columns, and saved preferences.

### Views & Panels

| View / Panel | What you can do |
| :--- | :--- |
| **Summary** | Monitor live CPU usage (with **10-minute history rewind**), hybrid P/E cores, available RAM & Swap, Disk, GPU, Network, Fans & Temperatures, and top processes at a glance. |
| **Processes** | Switch between grouped **Apps**, collapsible **Tree**, and raw **PIDs**. Search, filter by origin, inspect details, adjust priority (`Nice`), or safely **Pause**, **Close**, and **Force kill** with confirmation guards. |
| **Disk** | Track live Read/Write speeds, check disk space & mounts (cleanly deduplicated for Btrfs), and spot which apps are reading or writing right now. |
| **Network** | Watch live Download/Upload traffic, view physical & virtual interfaces, check per-app usage, and audit live **Connections** locally (zero DNS lookups). |
| **Services & Startup** | Browse systemd User & System services, read & copy recent logs, Start/Stop/Restart User services safely, and inspect Hyprland & XDG **Startup Apps**. |
| **Battery & Power** | View battery health, power draw, active power profile, wireless peripheral batteries, and **Top Energy Consumers**. |
| **System Info & Self-Monitor** | Click the bottom status bar for a hardware & OS overview with one-click copy, or enable the opt-in **Self-Monitor** HUD to track OmaTop's own CPU and memory usage. |

## Keyboard Shortcuts

Single-key shortcuts automatically pause while typing in any search field. Press `?` anywhere in the app to open the shortcuts cheatsheet.

| Key | Action |
| :--- | :--- |
| `1` – `5` | Switch views: **Summary**, **Processes**, **Disk**, **Network**, **Services** |
| `/` or `Ctrl+F` | Focus the search bar (jumps to **Processes** from Summary) |
| `t` | Toggle Processes **Tree** view |
| `c` | Jump to **Network → Connections** |
| `u` | Jump to **Services → Startup Apps** |
| `h` | Toggle CPU **10m History** |
| `r` | Refresh telemetry immediately |
| `b` | Open **Battery & Power** drawer |
| `s` | Open **Fans & Temperatures** (All Sensors) drawer |
| `i` | Open **System Info** drawer |
| `,` | Open **Settings** |
| `?` | Open **Keyboard Shortcuts** cheatsheet |
| `Esc` | Close active drawer/modal, or clear active search & filters |

## Requirements & Building on Arch / Omarchy

### 1. Install Blood (`0.0.25`)
```sh
curl -fsSL https://blood-lang.org/install.sh | sh
export PATH="$HOME/.blood/bin:$PATH"
blood --version
```

### 2. Native Build & Runtime Dependencies
```sh
sudo pacman -S --needed clang lld wayland libxkbcommon freetype2 harfbuzz fontconfig vulkan-icd-loader vulkan-tools git wl-clipboard iproute2
```
Install **`wgpu-native` v29.0.1.1** ([releases](https://github.com/gfx-rs/wgpu-native/releases/tag/v29.0.1.1)) into `/usr/local/include/webgpu/` and `/usr/local/lib/libwgpu_native.so` (see [BloodHeroUI Linux setup](https://github.com/Porabuild/BloodHeroUI/blob/v0.2.0/docs/platforms.md)). `upower` is optional for Bluetooth/wireless peripheral batteries.

### 3. Verify, Test & Build
Keep `BLOOD_DB` outside the git checkout:
```sh
export BLOOD_DB="${TMPDIR:-/tmp}/omatop-store"
blood pkg fetch
blood load .
blood check --all-errors
blood lint
blood test                   # Full native suite (use `blood test --engine vm` on headless hosts)
blood build omatop.main -o omatop
./omatop                     # Live system telemetry (`./omatop --demo` for sample fixture)
```

### 4. Install & Uninstall (Omarchy / Hyprland)

**Install locally** (adds `omatop` to your `PATH` and app launcher):
```sh
install -Dm755 omatop ~/.local/bin/omatop
install -Dm644 packaging/omatop.desktop ~/.local/share/applications/omatop.desktop
update-desktop-database ~/.local/share/applications 2>/dev/null || true
```
Optionally copy the floating window rule from [packaging/hyprland.lua](packaging/hyprland.lua) (Omarchy 4.0) or [packaging/hyprland.conf](packaging/hyprland.conf) (Omarchy 3.x).

**Optional — Omarchy 4.0 Bar / Tray Icon (0% CPU & zero polling when closed):**
Runs inside `omarchy-shell` with no timers or background processes; closing OmaTop exits the app completely:
```sh
cp -r packaging/omarchy-plugin/omatop.launcher ~/.config/omarchy/plugins/omatop.launcher
omarchy plugin enable omatop.launcher
omarchy bar put omatop.launcher --after omarchy.tray
# Optional: tuck inside the collapsible tray drawer instead:
# omarchy bar move omatop.launcher --section tray
```

**Uninstall:**
```sh
omarchy plugin disable omatop.launcher 2>/dev/null || true
rm -rf ~/.config/omarchy/plugins/omatop.launcher
rm -f ~/.local/bin/omatop ~/.local/share/applications/omatop.desktop
update-desktop-database ~/.local/share/applications 2>/dev/null || true
```
To also remove saved settings (theme, refresh interval, and custom table columns):
```sh
rm -rf "${XDG_CONFIG_HOME:-$HOME/.config}/omatop"
```

## Architecture & Documentation

- Detailed vertical-slice architecture, data sources, and contributor references live in [docs/references/architecture.md](docs/references/architecture.md) and [docs/references/commands-and-testing.md](docs/references/commands-and-testing.md).
