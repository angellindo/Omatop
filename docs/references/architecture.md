# Architecture Reference — OmaTop

All `.blood` files under `src/` belong to `namespace omatop` without child `package.blood` manifests. Unit tests are co-located as `*_tests.blood` inside each slice.

## Vertical Slices & Repository Map

```text
├── AGENTS.md / CLAUDE.md          # Behavioral rules + on-demand reference routing
├── package.blood / package.lock   # Blood 0.0.25 + BloodHeroUI v0.2.0 + toml (+ libc `setenv` FFI)
├── docs/
│   ├── references/                # On-demand agent reference docs (this directory)
│   ├── tmog-optimization-plan.html# 4-phase precision instrumentation & optimization roadmap
│   ├── phase-2/                   # Segmented prototypes: Energy, P/E-Cores, Self-Monitor (HU-2.4 skipped)
│   ├── phase-3/                   # Segmented prototypes: Storage & Mounts, System Info, Services
│   ├── phase-4/                   # Segmented prototypes: Lazy polling, iGPU-first (HU-4.3 skipped)
│   └── design-prototype.html      # Legacy v1 visual spec (superseded by phase-2..4 prototypes)
├── packaging/
│   ├── omatop.desktop             # Omarchy desktop launcher
│   ├── hyprland.lua               # Floating window rule (Omarchy 4.0 Quattro / Hyprland 0.57+)
│   └── hyprland.conf              # Floating window rule (Omarchy 3.x)
└── src/
    ├── main.blood                 # Native Vulkan/Wayland entry point (`ui.app.Runner`), iGPU/EGL hints, host effect drainer
    ├── app/
    │   ├── collector.blood        # `TelemetryCollector`, `PollScope`, `SystemSnapshot`, `SelfMetrics`
    │   ├── state.blood            # Elm-style `Model`, `Msg`, pure `update_model()`, `apply_snapshot()`, gap-aware charts
    │   ├── shell.blood            # Responsive layout (`>= 1400pt` split), centered-tabs Topbar, bottom status bar, overlay stack
    │   ├── settings_modal.blood   # `Settings` modal (`General` + `Tables` tabs)
    │   ├── demo_fixture.blood     # Complete deterministic `--demo` telemetry fixture
    │   └── app_tests.blood        # Pure state tests + native `hero.scene.Harness` UI tests
    ├── cpu/
    │   ├── collector.blood        # `/proc/stat`, `/proc/loadavg`, `cpufreq`, one-time hybrid P/E-core topology
    │   ├── view.blood             # CPU stacked area chart (`hero.area_chart`), 10m history rewind, per-core bars
    │   └── cpu_tests.blood
    ├── memory/
    │   ├── collector.blood        # `/proc/meminfo` zero-alloc prefix parser
    │   ├── view.blood             # Human-friendly Available RAM + Swap/zram card
    │   └── memory_tests.blood
    ├── hardware/
    │   ├── gpu_disk_net.blood     # Passive DRM probe, iGPU/EGL selectors, suspend-safe GPUs, `/proc/diskstats`, `df -kPT` mounts, `/proc/net/dev`
    │   ├── hwmon.blood            # Cached hwmon topology, suspend-safe GPU hwmon check, lossless SMC cadence, zone summarizer
    │   ├── sys_info.blood         # One-time startup OS/Kernel/Hyprland/Hardware/DMI inventory + `System Info` drawer
    │   ├── view.blood             # Independent GPU, Disk, Network, Fans & Temperatures cards + `SensorsDrawer`
    │   ├── hardware_tests.blood
    │   └── sys_info_tests.blood
    ├── battery/
    │   ├── collector.blood        # `/sys/class/power_supply/*`, `powercap` RAPL, `platform_profile`, cached `upower -d`
    │   ├── drawer.blood           # `Battery & Power` drawer incl. Top Energy Consumers
    │   └── battery_tests.blood
    ├── processes/
    │   ├── collector.blood        # `/proc/<pid>/*` zero-alloc parsers, cgroup grouper, energy attribution, zero-copy sort
    │   ├── net_io.blood           # Lazy `ss -tuwMSinpaH` parser + `/proc/<pid>/io` parser
    │   ├── net_addr.blood         # Zero-DNS local friendly IPv4/IPv6/provider/scope formatter (`/etc/hosts` + static prefixes)
    │   ├── control.blood          # `(pid, start_time)` verified `kill`/`renice` + critical-process detector
    │   ├── tree_model.blood       # Collapsible parent→child process tree projection
    │   ├── table_view.blood       # Virtualized `Apps` / `PIDs` table, Excel-style column resize, Origin & Columns popovers
    │   ├── tree_view.blood        # Virtualized `Tree` tab view
    │   ├── disk_view.blood        # `Disk` tab: R/W chart, `Storage & Mounts` (Btrfs dedup), per-process Disk I/O table
    │   ├── net_view.blood         # `Network` tab: R/W chart, NICs disclosure, per-process `Apps`/`PIDs` + `Connections` router
    │   ├── net_conns_view.blood   # Live outbound connections table (TCP/UDP/RAW/MPTCP/SCTP, 4-tier scope)
    │   ├── overlays.blood         # Row menu, `ProcDrawer`, `PriorityModal`, `ConfirmDialog`
    │   └── processes_tests.blood
    ├── services/
    │   ├── collector.blood        # Lazy `systemctl` user/system units, Hyprland/XDG/systemd startup discovery, `journalctl -n 40`
    │   ├── view.blood             # `Services` 5th tab (`Systemd Services` + `Startup Apps`), `ServiceDrawer`, `ServiceConfirmDialog`
    │   └── services_tests.blood
    └── shared/
        ├── format.blood           # Zero-copy number parsers (`trim_view`, `parse_first_u64_after`) & adaptive unit formatters
        ├── fs_helpers.blood       # Safe procfs/sysfs file readers
        ├── reading.blood          # `Reading<T>` (`Measured | Unavailable | Denied | Suspended`), boottime timestamps, gap detection
        ├── reading_tests.blood
        ├── table_config.blood     # Persistent TOML config (`~/.config/omatop/config.toml`) for all 6 tables + app settings
        ├── config_tests.blood
        ├── theme.blood            # Omarchy 4.0/3.x theme sync (`lstat`-stamped) + 5 built-in presets
        ├── theme_tests.blood
        ├── tooltips.blood         # Concise English conceptual tooltips (`TipId`)
        └── widgets.blood          # Shared UI primitives (bars, floating popovers, headers, tooltips)
```

## Navigation & Overlay Architecture

- **Top-level tabs:** `Summary`, `Processes`, `Disk`, `Network`, `Services` (in wide split layout `>= 1400pt`, `Processes` stays docked beside `Summary`, so the Topbar shows `Summary | Disk | Network | Services`).
- **Bottom status bar:** Clickable `hostname · uptime · compositor` trigger (opens `System Info` drawer) + optional `Self-Monitor` overhead pill (`CPU · RSS · poll_ms`).
- **Overlay stack:** Mounted last in root `v.stack` inside `draw_overlay_stack()` (`src/app/shell.blood`). Covers `Settings`, `BatteryDrawer`, `ProcDrawer`, `SensorsDrawer`, `SystemInfoDrawer`, `ServiceDrawer`, `ServiceConfirmDialog`, `PriorityModal`, `ConfirmDialog`, `RowMenu`, `OriginFilterMenu`, and `ColumnsMenu`.

## Linux Telemetry Sources (100% Local)

| Domain | Sources | Cadence |
| :--- | :--- | :--- |
| CPU & Memory | `/proc/stat`, `/proc/loadavg`, `/proc/meminfo`, `cpufreq`, `cpu_core`/`cpu_atom` (once) | Every tick (topology once) |
| GPU & HWMON | `/sys/class/drm/card*` (suspend-safe), `/sys/class/hwmon/*` (cached metadata) | Every tick (SMC temps every 4 ticks or live in drawer) |
| Disk & Mounts | `/proc/diskstats`, `df -kPT` | Diskstats every tick; `df` every 15 ticks |
| Network | `/proc/net/dev`, `ss -tuwMSinpaH`, `/etc/hosts` (once) | NICs every tick; `ss` ONLY on Network / `ProcDrawer` |
| Battery & Power | `/sys/class/power_supply/*`, `powercap` RAPL, `platform_profile`, `upower -d` | Sysfs/RAPL every tick; `upower` every 8 ticks or on drawer open |
| Processes | `/proc/<pid>/{stat,status,cmdline,cgroup,io}` (`kthread`/`uid` fast paths) | Every tick |
| Services & Startup | `systemctl` (user/system), `journalctl -n 40`, Hyprland `autostart.lua`/`.conf`, XDG `.desktop` | ONLY on `Services` tab (on entry, after actions, or every 5 ticks) |
| System Info | `/etc/os-release`, `/proc/version`, `hyprctl`, `/sys/class/dmi/id/*` | Once at startup |
