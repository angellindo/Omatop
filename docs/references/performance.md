# Performance & Memory Guardrails

Verified budgets on Omarchy Linux (Intel iGPU + suspended AMD dGPU hybrid laptop, 2 s refresh on `Summary`):
- **Target RSS:** ~50–60 MB (~28–40 MB PSS, 1–2 threads).
- **Target steady CPU:** ~1.0–1.5% on main thread (~0% between ticks), < 35 voluntary context switches/s.

## 1. Graphics / GPU RSS & Suspend Safety
- Blood's Linux `ui` backend hardcodes `WGPUBackendType_Vulkan` during adapter request, but calls `wgpuCreateInstance` with an empty descriptor (`WGPUInstanceBackend_All`). Without intervention, `wgpu-native v29` probes GL/EGL → `libEGL_mesa` → `libgallium` → `libLLVM.so`, adding ~42 MB RSS, 7–9 idle Mesa Gallium threads, and opening discrete GPU render nodes (`/dev/dri/renderD*`).
- `apply_igpu_first_env_hints()` (`src/main.blood`) sets:
  - `__EGL_VENDOR_LIBRARY_FILENAMES=/dev/null` **only when at least one Vulkan ICD manifest exists** (`should_suppress_egl`) and the user did not set it.
  - `MESA_VK_DEVICE_SELECT=<vendor>:<device>!` and cross-vendor `VK_DRIVER_FILES` on multi-GPU laptops so the Vulkan loader never loads a suspended discrete GPU's ICD.
- Do **not** re-introduce `DRI_PRIME=0` (Mesa rejects `0` as invalid) or `WGPU_POWER_PREFERENCE` / `WGPU_BACKEND` (ignored by `wgpu-native v29`).
- Always check `device/power/runtime_status != "suspended"` before reading GPU telemetry in BOTH `collect_gpus()` and `collect_hwmon()`.

## 2. UI Motion, Redraws & Cursor Flushes
- `lw.session.set_motion(.Reduced)` is enabled before `Model.draw` in `src/main.blood` to prevent implicit 60 fps animation bursts after periodic telemetry updates.
- Deduplicate `sync_window_cursor` against `last_cursor` so Wayland `wp_cursor_shape` + `wl_display_flush` only fire when the cursor actually changes.
- Only return `changed = true` from `drain_host_work()` when visible UI state actually changed (silent effects like `.SaveConfig` must not force a redraw).
- Rebuild off-screen `ChartData` lazily (`disk_rw`, `net_rw`, `watt_spark`, `Summary` charts) and refresh the target chart immediately on view/drawer entry so frame 0 is always up to date.
- Cache `summary_temps` on `Model` inside `apply_snapshot()` / `Model.from_snapshot()` instead of re-summarizing and sorting in `draw_sensors_card()`.

## 3. Zero-Alloc Parsing, Sorting & Lossless Polling Fast Paths
- **Sorting:** Always use zero-copy `Vec.sort_by(...)` or index sorting (`rank_top_energy_consumers`). Never write insertion sorts that `.clone()` full structs (`ProcEntry`, `NetConnEntry`, `ServiceEntry`, `TempSensor`).
- **Grouping:** Mutate `out[idx]` fields in place inside `group_processes_by_app()`.
- **`/proc` parsing:** Use `std.text.trim_view` and `parse_first_u64_after` / direct byte scans (`parse_proc_pid_stat`, `parse_proc_status_text`, `parse_proc_io_text`, `parse_meminfo`). Never call `split_ws()` on every line of 60-line `/proc/<pid>/status` or 52-field `stat`.
- **Lossless PID fast paths:** Skip `cmdline`/`cgroup` for kernel threads (`Kthread: 1`), and skip `/proc/<pid>/io` when `self_uid != 0 && (kthread || uid != self_uid)` (kernel `0400` permissions guarantee `EACCES`). Never skip `/proc/<pid>/io` for readable user processes so Disk/Energy deltas stay warm on every tab.
- **HWMON & slow SMC chips:** Cache static hwmon topology/metadata (`name`, `*_label`, `*_max`, `*_crit`) in `HwmonTracker` (rescanning every 30 polls). Keep fans and fast native sensors (`coretemp`, `k10temp`, `nvme`, active GPU) live every 2 s; refresh slow `applesmc` temperature arrays every 4 ticks (~8 s) or immediately while `SensorsDrawer` is open, retaining last measured readings in between.
- **Theme sync:** Guard `load_theme(.OmarchySync)` with `probe_omarchy_theme_stamp()` (`lstat` on `colors.toml` + `theme.name`) so TOML parsing runs only on actual theme switches or in-place color edits.
- **Services tab:** Poll on tab entry, after user actions, and every 5 ticks (~10 s) while staying on `Services` (never off `Services`).
- **Reusable `FileScratch` buffer:** `TelemetryCollector` owns one 16 KiB `FileScratch` (`src/shared/fs_helpers.blood`) for single-read `/proc/<pid>/*` & `/sys/class/hwmon/*` reads (`read_file_scratch`, `read_u64_scratch`, `read_i64_scratch`, `read_cmdline_scratch`) and `read_file_scratch_full` for multi-page procfs files, avoiding per-file 4 KiB allocations and extra EOF `read()` syscalls.
- **Memoized table index projections:** `Model` caches filtered/sorted `Vec<u64>` index lists (`cached_apps_idx`, `cached_pids_idx`, `cached_disk_idx`, `cached_net_idx`, `cached_conn_idx`, `cached_svc_idx`, `cached_startup_idx`) and `cached_tree_rows` via `rebuild_table_projections()` so hover/scroll/tooltip `draw()` frames perform zero filtering, zero sorting, and zero struct cloning.
- **Memory trimming note:** `std.mem.trim_heap()` (`malloc_trim(0)`) was empirically benchmarked at < 0.7 MB gain on this workload; avoid adding it unless future profiling demonstrates reclaimable arena pages.
