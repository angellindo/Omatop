# AGENTS.md — OmaTop

OmaTop is a 100%-local, GPU-native Linux/Omarchy system monitor built with Blood `0.0.25` + BloodHeroUI `v0.2.0`.

## Non-Negotiable Behavior

- **Pure UI model:** `update_model()` must stay 100% pure (zero OS capabilities) so `hero.scene.Harness` remains hostless. Enqueue `PendingHostEffect` variants and execute all OS side effects only inside `drain_host_work()` (`src/main.blood`).
- **Module layout:** All `src/**/*.blood` files share `namespace omatop` without child `package.blood` manifests; co-locate unit tests as `*_tests.blood` inside each slice.
- **Never wake suspended discrete GPUs:** Check `power/runtime_status` before reading GPU or GPU-backed `hwmon` telemetry. Before `ui.app.Runner.open()`, prefer the active iGPU (`MESA_VK_DEVICE_SELECT`, cross-vendor `VK_DRIVER_FILES`) and suppress unused EGL/Gallium/LLVM probing (`__EGL_VENDOR_LIBRARY_FILENAMES=/dev/null` only when a Vulkan ICD exists) without ever overwriting explicit user environment overrides.
- **Zero outbound traffic (100% local):** Never open outbound sockets, emit telemetry, perform DNS lookups, or check for updates. Endpoint labeling must stay strictly local (`ss`, `/etc/hosts`, static prefixes).
- **Truthful, dynamic telemetry:** Discover fans, thermal sensors, GPUs, disks, mounts, NICs, batteries, RAPL domains, and UPower peripherals dynamically; never hardcode counts; omit unavailable metrics. Preserve `Reading<T>` states (`Measured` vs `Unavailable`/`Denied`/`Suspended`) and insert `std.f64.NAN` chart gaps across suspend/stall.
- **Safe process control:** Verify `(pid, start_time)` against `/proc/<pid>/stat` immediately before every signal or renice. `Close` (`SIGTERM`), `Pause`/`Resume` (`SIGSTOP`/`SIGCONT`), and `Force kill` (`SIGKILL`) live in the row menu (`⋯`) + process drawer and must pass through `hero.alert_dialog` (with critical-process warning for `root`, PID `<= 2`, `Hyprland`, `systemd`, `omarchy-shell`, `quickshell`, `Xwayland`, `dbus-daemon`). Priority (`Nice`) uses `hero.modal`.
- **Safe service control:** System units (`systemd` system scope) are strictly read-only. User unit actions (`systemctl --user` start/stop/restart) must pass through `hero.alert_dialog`.
- **Strict lazy polling:** Never fork `systemctl`/`journalctl` off the `Services` tab, never fork `ss` off the `Network` tab or `ProcDrawer`, and cache slow external probes (`df`, `upower`, slow LPC/SMC sensors) while keeping active views fresh.
- **UI & theme invariants:** English UI and 1–2 sentence English tooltips on titles/technical labels only (explain what the concept is; never repeat live values or add advice). Sync Omarchy themes (`~/.local/state/omarchy/current/theme/colors.toml` 4.0 first, then `~/.config/omarchy/...` 3.x fallback) via stat-stamp checks without heavy blur backdrops. Keep zero permanent vertical clutter above process tables; details belong in the right slide-over `hero.drawer`. `Self-Monitor` is opt-in and off by default. Persist settings atomically to `$XDG_CONFIG_HOME/omatop/config.toml` (fallback `~/.config/omatop/config.toml`).

## Performance & Blood Guardrails

- **No cloning sorts or per-frame heavy work:** Use zero-copy `Vec.sort_by` (never cloning insertion sorts), mutate aggregates in place, parse `/proc` by prefix/view without per-line `split_ws`, avoid unconditional redraws/cursor flushes, and measure on live hardware before claiming performance gains.
- **Never guess APIs:** Check local `blood map`, `blood show`, and `blood guide` instead of guessing `hero.*` or `std.*` signatures.
- **Critical Blood `0.0.25` syntax:** Write `let x = ...` (never `let mut`); never name a parameter `self`; single-line `match` arms require a comma (`match x { .Some(v) => a, .None => b }`).

## Definition of Done & Git Rules

- Keep `BLOOD_DB` outside the git checkout (`export BLOOD_DB="${TMPDIR:-/tmp}/omatop-store"`).
- Never commit `.blood/`, compiled `omatop` binaries, or credentials/tokens.
- Sync `package.lock` via `blood pkg lock` whenever `package.blood` changes, and use conventional commits (`feat:`, `fix:`, `perf:`, `refactor:`, `docs:`, `test:`).
- Before committing, pass: `blood check --all-errors` (`ok: check`), `blood lint` (`0 lint findings`), and tests (`0 failed` on `blood test --engine vm`, where native `hero.scene.Harness` tests report `refused`, and full `blood test` + `blood build` on native Clang + Vulkan hosts).

## On-Demand References

Do not preload reference files. Open only the file matching your current task:

| When working on... | Read |
| :--- | :--- |
| Repo map, vertical slices, tabs/overlays, data sources, prototypes | `docs/references/architecture.md` |
| Toolchain setup, build/test/demo commands, API lookup, packaging | `docs/references/commands-and-testing.md` |
| Adding metrics, sensors, overlays, OS effects, table columns, services | `docs/references/change-recipes.md` |
| Blood `0.0.25` ownership, error handling, and stdlib gotchas | `docs/references/blood-0.0.25-gotchas.md` |
| Memory/CPU budgets, EGL suppression, hwmon/SMC caching, zero-alloc parsing | `docs/references/performance.md` |
