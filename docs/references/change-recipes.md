# Common Change Recipes

## 1. Add a New Hardware Metric or Sensor
1. Add fields (prefer `Reading<T>` or `Option<T>` for absence-aware metrics) and a pure zero-alloc parser in the owning slice's `collector.blood` (e.g. `src/battery/collector.blood`, `src/hardware/hwmon.blood`, `src/hardware/gpu_disk_net.blood`).
2. Add pure unit tests in that slice's `*_tests.blood`.
3. Populate realistic sample values in `src/app/demo_fixture.blood` (`--demo`).
4. Render in the slice's `view.blood` / `drawer.blood`, omitting cleanly when absent (`Option.None` / `.Unavailable`).
5. If introducing a new technical label, add a `TipId` variant and a 1–2 sentence conceptual English explanation in `src/shared/tooltips.blood`.

## 2. Add a New Overlay, Drawer, or Modal
1. Add a variant to `OverlayKind` in `src/app/state.blood`.
2. Wire initial focus target in `open_overlay()` (`src/app/state.blood`) and restore focus via `s.overlay_state.dismiss(mut cmds)` on close.
3. Mount the overlay inside `draw_overlay_stack()` in `src/app/shell.blood` (overlays must stay last in the root `v.stack`).
4. Cover open/render/close transitions in `src/app/app_tests.blood` (both state test and native `hero.scene.Harness`).

## 3. Add a New OS Side Effect (Signal, Renice, Clipboard, File Write, Service Action)
1. Keep `update_model()` 100% pure (zero OS capabilities).
2. Add a variant to `PendingHostEffect` in `src/app/state.blood` and enqueue it only when `s.host_mode == true` (provide a deterministic demo fallback when `s.host_mode == false`).
3. Execute the host operation inside `drain_host_work()` in `src/main.blood`, setting `changed = true` only when visible UI state changes.
4. For destructive process or user-service actions, require confirmation through `hero.alert_dialog` and verify `(pid, start_time)` before signaling.

## 4. Add or Modify a Table Column
1. Add the `ColSpec` entry in `table_col_specs()` inside `src/shared/table_config.blood` (setting `default_visible`, `compact_visible`, width bounds, and flex).
2. Wire cell rendering and sorting in the owning table view (`table_view.blood`, `disk_view.blood`, `net_view.blood`, `net_conns_view.blood`), keeping unreadable (`—`) rows sorted last in both ascending and descending order.
3. Ensure `src/shared/config_tests.blood` verifies round-trip TOML persistence and legacy config defaults.

## 5. Update UI Prototypes
- Keep the segmented interactive HTML prototypes under `docs/phase-2/`, `docs/phase-3/`, and `docs/phase-4/` aligned when making material visual or flow changes (do not rely on the legacy v1 `docs/design-prototype.html`).
