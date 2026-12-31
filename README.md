# OmaTop

> Modernized visual `btop` for **Omarchy** (Arch Linux + Hyprland), built natively in **[Blood](https://blood-lang.org/)** (`0.0.25`) + **[BloodHeroUI](https://github.com/Porabuild/BloodHeroUI)** (`v0.2.0`). 100% local, zero outbound network traffic, GPU-rendered on Wayland/Vulkan, and readable for Linux beginners through concise conceptual tooltips.

![OmaTop Summary view running natively on Omarchy](docs/assets/omatop-summary.png)

## Key Features

- **Native GPU UI (Vulkan / Wayland):** No Electron, no WebView, and no GTK — rendered natively with Blood `pkg/ui` + BloodHeroUI `v0.2.0` (`hero.area_chart`, `hero.sparkline`, `hero.drawer`, `hero.modal`, `hero.alert_dialog`, `hero.tabs`, `hero.popover`, `hero.tooltip`, and custom virtualized tables).
- **100% Local / Zero Outbound Traffic:** OmaTop never opens outbound network sockets, emits telemetry, performs DNS lookups, or checks for updates. All connection labeling uses strictly local data (`ss`, `/etc/hosts`, static prefixes) — verifiable live in **Network → Connections**.
- **Educational English Tooltips on Every Title & Technical Label:** Concise 1–2 sentence conceptual explanations (`Load Average`, `iowait`, `Cache & Buffers`, `Swap/zram`, `VRAM/GTT`, `IOPS`, `RX/TX`, `Energy`, `P-Cores / E-Cores`, `Scope`, `Nice`, process & service states) without repeating live numbers.
- **Native Omarchy Theme Sync + 5 Built-in Presets:** Automatically watches `~/.local/state/omarchy/current/theme/colors.toml` (**Omarchy 4.0 Quattro**) with fallback to `~/.config/omarchy/current/theme/colors.toml` (**Omarchy 3.x**), plus `Tokyo Night`, `Catppuccin Mocha`, `Gruvbox Dark`, `BloodRed`, and `Flexoki Light` in **Settings → General**.
- **5 Dedicated Views (plus Wide Split Layout `>= 1400pt`):**
  - **Summary:** CPU stacked area chart (`Apps (user)`, `System (sys)`, `Disk (iowait)`, optional `Background (nice)`) with **Live / 10m History** rewind slider, gap-aware `Reading<T>` metrics, hybrid **P-Cores / E-Cores** topology, human-first **Available RAM** + Swap/zram, independent **Disk**, **GPU** (suspend-safe), and **Network** cards, **Fans & Temperatures** (dynamic `/sys/class/hwmon` discovery + `View all` drawer), and **Top processes**.
  - **Processes (`Apps` / `Tree` / `PIDs`):** Virtualized cgroup app grouping, collapsible parent → child tree, origin filter popover, instant search, optional `Energy` column, customizable & Excel-style drag-resizable columns with synchronized horizontal scrolling (persisted in `~/.config/omatop/config.toml`), slide-over **Process Details** drawer (CPU sparkline, clickable parent PID, sockets, copy command), **Change priority (`Nice` `-20..+19`)** modal, and `hero.alert_dialog`-confirmed **Pause/Resume**, **Close (`SIGTERM`)**, and **Force kill (`SIGKILL`)** guarded by immutable `(pid, start_time)` verification.
  - **Disk:** Live Read/Write chart, **Storage & Mounts** (`df -kPT` with Omarchy Btrfs subvolume deduplication), and per-process physical disk I/O (`By App` / `By PID`).
  - **Network:** Live RX/TX chart, physical + secondary/virtual NIC disclosure, per-process `By App` / `By PID` traffic, and live **Connections** table (`TCP`, `UDP`, `RAW`, `MPTCP`, `SCTP`, 4-tier scope badges, `Outbound only`, zero DNS).
  - **Services:** Lazy-polled **Systemd Services** (User & System) and **Startup Apps** (Hyprland `autostart.lua`/`.conf`, XDG autostart, enabled user units), `journalctl -n 40` log drawer with Copy logs, strictly read-only System units, and confirmation-guarded `--user` Start/Stop/Restart actions.
- **Battery & Power Drawer + Top Energy Consumers:** Dynamic discovery across `/sys/class/power_supply/*`, RAPL `powercap`, ACPI `platform_profile`, hwmon, and cached `upower -d` peripherals, plus estimated **Top Energy Consumers**.
- **System Info Drawer & Opt-in Self-Monitor:** Clickable bottom status bar (`hostname · uptime · compositor`) opens a one-time **System Info** inventory with `Copy specs` (`wl-copy`), alongside an opt-in **Self-Monitor** HUD (`Settings → General`, off by default) showing OmaTop's own CPU %, RSS, and poll time.
- **Laptop-First Performance:** Suspend-safe `iGPU-first` Vulkan startup (suppresses unused EGL/Gallium/LLVM probing on Vulkan hosts so discrete GPUs stay asleep and RSS stays lean) and strict lazy polling for `ss`, `systemctl`, `df`, and `upower`.

## Keyboard Shortcuts

- `/` — Jump to `Processes`
- `t` — Toggle `Tree` view
- `h` — Toggle CPU `10m History`
- `b` — Open `Battery & Power` drawer
- `,` — Open `Settings`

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

### 4. Omarchy / Hyprland Integration
```sh
install -Dm755 omatop ~/.local/bin/omatop
install -Dm644 packaging/omatop.desktop ~/.local/share/applications/omatop.desktop
```
Copy the floating window rule from [packaging/hyprland.lua](packaging/hyprland.lua) (Omarchy 4.0) or [packaging/hyprland.conf](packaging/hyprland.conf) (Omarchy 3.x).

## Architecture & Interactive Prototypes

- Detailed vertical-slice architecture, data sources, and contributor references live in [docs/references/architecture.md](docs/references/architecture.md) and [docs/references/commands-and-testing.md](docs/references/commands-and-testing.md).
- Interactive HTML design prototypes (open directly in any browser):
  - [docs/phase-2/index.html](docs/phase-2/index.html) — Energy Attribution, P/E-Cores & Self-Monitor
  - [docs/phase-3/index.html](docs/phase-3/index.html) — Storage & Mounts, System Info & Services
  - [docs/phase-4/index.html](docs/phase-4/index.html) — Lazy Polling & iGPU-First Vulkan Startup
