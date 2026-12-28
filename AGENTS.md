# AGENTS.md — OmaTop

Guide for AI coding agents working on **OmaTop** (modernized visual `btop` for Omarchy in **Blood `0.0.25`** + **BloodHeroUI `v0.2.0`**).

## Golden Commands

Always keep `BLOOD_DB` outside the git checkout:

```sh
export PATH="$HOME/.blood/bin:$PATH"
export BLOOD_DB="${TMPDIR:-/tmp}/omatop-store"

blood check --all-errors   # Full type + ownership + capability check
blood lint                 # Must report 0 lint findings
blood test --engine vm     # Pure parser/domain tests (works without Clang/GPU)
blood test                 # Full native test suite incl. hero.scene.Harness (requires Clang + wgpu-native)
blood build omatop.main -o omatop
```

Targeted slice test (Blood runs sibling `*_tests.blood` automatically):
```sh
blood test --engine vm src/battery/collector.blood
```

## Architecture: Vertical Slices

All files under `src/` share `namespace omatop` without extra `package.blood` manifests (per `blood guide style`). Keep files focused (~100–280 lines) and co-locate tests as `*_tests.blood` inside each slice.

```text
src/
├── main.blood             # Desktop entry point + host effect runner (`ui.app.Runner`)
├── app/                   # Root orchestration: state.blood, shell.blood, settings_modal.blood, collector.blood, app_tests.blood
├── cpu/                   # CPU collector (/proc/stat, loadavg, cpufreq), CPU card + area_chart, cpu_tests.blood
├── memory/                # RAM & Swap collector (/proc/meminfo), Memory card, memory_tests.blood
├── hardware/              # GPU (suspend-safe DRM), Disks, Network, HWMON fans & thermal sensors + views
├── battery/               # ALL power_supply, powercap RAPL, platform_profile, UPower + Battery hero.drawer + battery_tests.blood
├── processes/             # /proc/<pid>/*, cgroup grouper, parent->child tree, POSIX control, table view, drawers/modals, processes_tests.blood
└── shared/                # Cross-cutting helpers used by 3+ slices: format.blood, fs_helpers.blood, theme.blood, theme_tests.blood, tooltips.blood
```

## Product & UX Invariants

1. **Tooltips only on titles and technical labels:** Explain **what the concept is** in 1–2 concise Spanish sentences. Never repeat live numeric values or add "when to worry" walls.
2. **All available measurements:** Discover fans, thermal sensors, GPUs, disks, network interfaces, batteries, powercap RAPL domains, and UPower peripherals dynamically — never hardcode fixed counts, and hide only metrics the hardware does not expose.
3. **Never wake suspended discrete GPUs:** Always check `/sys/class/drm/card*/device/power/runtime_status` before reading GPU telemetry.
4. **Safe process control:** Every `Cerrar` (`SIGTERM`), `Pausar`/`Reanudar` (`SIGSTOP`/`SIGCONT`), and `Forzar` (`SIGKILL`) must pass through the confirmation `hero.alert_dialog` with a system-critical warning for `root`/compositor processes.
5. **Omarchy theme parity:** Read `~/.local/state/omarchy/current/theme/colors.toml` (4.0 Quattro) first, then `~/.config/omarchy/current/theme/colors.toml` (3.x).
6. **Pure UI state transitions:** Keep `update_model()` free of OS side effects so `hero.scene.Harness` remains hostless; enqueue host work onto `Model` and drain it in `src/main.blood`.

## Blood `0.0.25` Quick Rules

- Use `let x = ...` (never `let mut`). Use `mut` / `move` explicitly at call sites only when the callee requires it; read borrows are the default.
- Use `for ... else` instead of manual search-and-break boolean flags (`blood lint` enforces this).
- Never add `pub` helpers that no production path reaches (`blood lint[unwired_export]`).
- For 2-error stdlib calls (`parse_u64`, `read_text`, `Process.run`), bind `let x: Option<T> = try ...`.
- Do not commit `.blood/` or local build binaries; always keep `package.lock` in sync with `package.blood`.
