# AGENTS.md — OmaTop

Canonical guide for all AI coding agents working on **OmaTop** (modernized visual `btop` for **Omarchy**, built with **Blood `0.0.25`** + **BloodHeroUI `v0.2.0`**).

---

## 1. Golden Commands & Verification

Always keep `BLOOD_DB` outside the git checkout:

```sh
export PATH="$HOME/.blood/bin:$PATH"
export BLOOD_DB="${TMPDIR:-/tmp}/omatop-store"

blood pkg fetch              # Populate locked deps from package.lock
blood load .                 # Sync checkout into BLOOD_DB
blood check --all-errors     # Full type + ownership + capability check (must be ok)
blood lint                   # Must report 0 lint findings
blood test --engine vm       # Pure parser/domain tests (works without Clang/GPU)
blood test                   # Full native suite incl. hero.scene.Harness (Clang + wgpu-native)
blood build omatop.main -o omatop
./omatop --demo              # Run desktop UI with sample telemetry fixture
```

**Targeted slice tests** (Blood auto-discovers sibling `*_tests.blood`):
```sh
blood test --engine vm src/battery/collector.blood
blood test --engine vm src/processes/collector.blood
```

**Offline API & docs lookup (do not guess `hero.*` or `std.*` signatures):**
```sh
blood map --sig 'hero.*'
blood show hero.Chart hero.Popover hero.AlertDialog hero.theme.ThemeDocument
blood guide style | head -n 80
```

**VM vs Native test note:** On headless/CI/WSL hosts without Clang + `wgpu-native`, `blood test --engine vm` executes all pure tests (`8/8` pass) and marks the 2 `ui`/`hero.scene.Harness` tests in `src/app/app_tests.blood` as `refused: host effects require native execution`. That is expected on VM; run `blood test` natively on Arch/Omarchy (requires `clang` 19+, `lld`, Wayland, `xkbcommon`, FreeType, HarfBuzz, Fontconfig, Vulkan ICD, and `wgpu-native v29.0.1.1` in `/usr/local/{include/webgpu,lib/libwgpu_native.so}`).

---

## 2. Architecture: Vertical Slices

All `.blood` files under `src/` share `namespace omatop` without child `package.blood` manifests (per `blood guide style`). Keep files focused (~80–280 lines) and co-locate tests as `*_tests.blood` inside each slice.

```text
├── AGENTS.md / CLAUDE.md  # Agent instructions (CLAUDE.md points to @AGENTS.md)
├── package.blood          # Blood 0.0.25 manifest + BloodHeroUI v0.2.0 + toml
├── package.lock           # Always keep in sync via `blood pkg lock`
├── docs/
│   └── design-prototype.html   # Approved interactive visual specification
├── packaging/                  # Omarchy .desktop + Hyprland 4.0 (.lua) / 3.x (.conf)
└── src/
    ├── main.blood              # Desktop entry point (`ui.app.Runner`) + host effect drainer
    ├── app/                    # Root orchestration: collector, state, demo_fixture, shell, settings_modal, app_tests
    ├── cpu/                    # /proc/stat, loadavg, cpufreq + CPU card (`hero.area_chart`) + cpu_tests
    ├── memory/                 # /proc/meminfo + Memory/Swap card + memory_tests
    ├── hardware/               # Suspend-safe DRM GPUs, Disks, Network, HWMON fans & thermal sensors + views
    ├── battery/                # ALL power_supply, powercap RAPL, platform_profile, UPower + Battery `hero.drawer` + battery_tests
    ├── processes/              # /proc/<pid>/*, net_io (`ss`), cgroup grouper, tree, control, table, disk_view, net_view, overlays + processes_tests
    └── shared/                 # Used by 3+ slices only: format, fs_helpers, reading (+ reading_tests), table_config (+ config_tests), theme (+ theme_tests), tooltips, widgets
```

---

## 3. Common Change Recipes

* **Add a new hardware metric or sensor:**
  1. Add fields and pure parser in the owning slice's `collector.blood` (e.g., `src/battery/collector.blood` or `src/hardware/hwmon.blood`).
  2. Add unit test in that slice's `*_tests.blood` and populate sample data in `src/app/demo_fixture.blood` (`--demo`).
  3. Render it in the slice's `view.blood` / `drawer.blood`, omitting it automatically when absent (`Option.None`).
  4. If introducing a new technical label, add a `TipId` variant and 1–2 sentence English explanation in `src/shared/tooltips.blood`.
* **Add a new overlay, drawer, or modal:**
  1. Add a variant to `OverlayKind` in `src/app/state.blood`.
  2. Mount it in `draw_overlay_stack()` in `src/app/shell.blood` (overlays must stay last in the root `v.stack`) and restore focus via `s.overlay_state.dismiss(mut cmds)`.
* **Add a new OS side effect (signal, renice, file write):**
  1. Keep `update_model()` 100% pure (zero OS capabilities) so `hero.scene.Harness` remains hostless.
  2. Enqueue a `PendingHostEffect` variant onto `s.pending_effects` and execute it inside `drain_host_work()` in `src/main.blood`.
* **UI / UX design changes:** Keep `docs/design-prototype.html` aligned when layout or interaction flows change materially.

---

## 4. Product & UX Invariants

1. **Tooltips ONLY on titles and technical labels:** Explain **what the concept is** in 1–2 concise English sentences. Never repeat live numeric values or add "when to worry" blocks; numeric values stay self-explanatory.
2. **All available measurements:** Discover fans, thermal sensors, GPUs, disks, network interfaces, batteries, RAPL domains, and UPower peripherals dynamically — never hardcode fixed counts; hide only metrics the hardware does not expose.
3. **Never wake suspended discrete GPUs:** Always inspect `/sys/class/drm/card*/device/power/runtime_status` before reading GPU telemetry.
4. **Safe process control:** `Close` (`SIGTERM`), `Pause`/`Resume` (`SIGSTOP`/`SIGCONT`), and `Force kill` (`SIGKILL`) live inside each row's action menu (`⋯`) + process drawer and MUST pass through `hero.alert_dialog` confirmation (with a critical-process warning for `root`, PID `<= 2`, `Hyprland`, `systemd`, `omarchy-shell`). Priority (`Nice`) opens its dedicated `hero.modal`. Every signal/renice MUST verify `(pid, start_time)` against `/proc/<pid>/stat` immediately before acting so recycled PIDs are never affected.
5. **Omarchy theme parity:** Read `~/.local/state/omarchy/current/theme/colors.toml` (4.0 Quattro) first, then `~/.config/omarchy/current/theme/colors.toml` (3.x). Keep UI clean and avoid heavy blur backdrops.
6. **Zero permanent vertical clutter above the process table:** Process details belong exclusively in the right slide-over `hero.drawer`.
7. **Zero outbound traffic (100% local):** OmaTop must never open outbound network sockets, emit telemetry, perform DNS lookups, or check for updates. All hardware/process telemetry and endpoint labeling stay strictly local (verifiable live in `Network → Connections`).

---

## 5. Blood `0.0.25` Language Gotchas

* Write `let x = ...` (never `let mut`). Never name a parameter `self` (reserved keyword; use `s`, `tc`, `tr`, `m`).
* Single-line `match` arms require a comma: `match x { .Some(v) => a, .None => b }`.
* Do not write `if try expr is .Ok(v)`; bind `let res = try expr` first.
* For 2-error stdlib calls (`parse_u64`, `parse_i64`, `read_text`, `Process.run`), bind `let x: Option<T> = try ...`.
* `std.sys.Process.run(cmd)` and `std.text.from_utf8(bytes)` borrow their argument — do not pass `move`.
* Do not store capturing closures in local `let` bindings — use a `priv fn` helper instead.
* Avoid aliasing a `mut` borrow with a field read from the same struct in one call (bind `let owner = s.overlay_state.trigger` first).
* `for item in vec` borrows `item`; call `item.clone()` when storing it in an owned collection.
* Use `std.f64.pow` (not `std.math.pow`), `for ... else` (not manual flag+break loops), and never leave unreachable `pub` functions (`blood lint[unwired_export]`).

---

## 6. Definition of Done & Git Rules

* Never commit `.blood/`, compiled `omatop` binaries, or credentials/tokens.
* Keep `package.lock` updated (`blood pkg lock`) whenever `package.blood` changes.
* Use conventional commits (`feat:`, `fix:`, `refactor:`, `docs:`, `test:`).
* Before committing, always pass:
  1. `blood check --all-errors` → `ok: check`
  2. `blood lint` → `ok: 0 lint findings`
  3. `blood test --engine vm` → `0 failed` (and `blood test` + `blood build omatop.main -o omatop` on native Clang+Vulkan hosts).
