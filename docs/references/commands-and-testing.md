# Commands, Testing & Packaging Reference

## Golden Commands

Always keep `BLOOD_DB` outside the git checkout:

```sh
export PATH="$HOME/.blood/bin:$PATH"
export BLOOD_DB="${TMPDIR:-/tmp}/omatop-store"

blood pkg fetch              # Populate locked deps from package.lock
blood pkg lock               # Re-lock whenever package.blood changes
blood load .                 # Sync checkout into BLOOD_DB
blood check --all-errors     # Full type + ownership + capability check (must be ok)
blood lint                   # Must report 0 lint findings
blood test --engine vm       # All pure parser/domain/state tests (works without Clang/GPU)
blood test                   # Full native suite incl. hero.scene.Harness (Clang + wgpu-native)
blood build omatop.main -o omatop
./omatop --demo              # Launch desktop UI with deterministic sample telemetry fixture
```

### Targeted Slice Tests

Blood auto-discovers sibling `*_tests.blood` files:

```sh
blood test --engine vm src/battery/collector.blood
blood test --engine vm src/processes/collector.blood
blood test --engine vm src/hardware/gpu_disk_net.blood
blood test --engine vm src/services/collector.blood
```

### Offline API & Language Docs Lookup

Never guess `hero.*`, `ui.*`, or `std.*` signatures:

```sh
blood map --sig 'hero.*'
blood map --sig 'ui.*'
blood map --sig 'std.Vec.*'
blood show hero.Chart hero.Popover hero.AlertDialog hero.theme.ThemeDocument
blood guide style | head -n 80
blood guide ffi | head -n 80
```

## VM vs. Native Test Behavior

- **VM engine (`blood test --engine vm`):** Runs every pure parser, domain, and state-transition test without requiring Clang or Vulkan. Native `ui` / `hero.scene.Harness` tests in `src/app/app_tests.blood` are marked `refused: host effects require native execution` — this is expected on headless/VM hosts (`failed=0` is the pass condition).
- **Native engine (`blood test`):** Executes the full test suite including all `hero.scene.Harness` layout and rendering tests (`failed=0, refused=0`).

## Arch / Omarchy Prerequisites

### Build Dependencies
```sh
sudo pacman -S --needed clang lld wayland libxkbcommon freetype2 harfbuzz fontconfig vulkan-icd-loader vulkan-tools git
```
Install `wgpu-native` `v29.0.1.1` into `/usr/local/include/webgpu/` and `/usr/local/lib/libwgpu_native.so`.

### Runtime Utilities (Optional / Recommended)
- `wl-clipboard` (`wl-copy`) — clipboard copy for process commandlines, system specs, and service logs.
- `iproute2` (`ss`) — live per-process network telemetry and `Network → Connections`.
- `upower` (optional) — Bluetooth/HID peripheral battery discovery.
- `systemd` (`systemctl`, `journalctl`) — `Services & Startup` tab.

## Desktop Installation & Live Preview Service

Install locally:
```sh
install -Dm755 omatop ~/.local/bin/omatop
install -Dm644 packaging/omatop.desktop ~/.local/share/applications/omatop.desktop
```
Floating window rules live in `packaging/hyprland.lua` (Omarchy 4.0) and `packaging/hyprland.conf` (Omarchy 3.x).

To launch OmaTop persistently on an Omarchy Wayland session from an agent shell without being terminated when the shell scope exits, start it in its own transient systemd user unit:
```sh
systemd-run --user --unit=omatop-preview --description="OmaTop live preview" \
  --setenv=XDG_RUNTIME_DIR="/run/user/$(id -u)" \
  --setenv=WAYLAND_DISPLAY="wayland-1" \
  --setenv=DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u)/bus" \
  /path/to/omatop
```
