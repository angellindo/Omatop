#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"

BIN_PATH="$ROOT_DIR/omatop"
INSTALL_BAR_ICON=1
BAR_SECTION="right"

usage() {
  cat <<'EOF'
Usage: ./scripts/install.sh [options]

Install OmaTop locally (~/.local/bin/omatop, desktop launcher, and Omarchy 4.0 bar icon).

Options:
  --bin <path>     Path to compiled omatop binary (default: ./omatop)
  --tray           Place the Omarchy 4.0 icon inside the collapsible tray drawer
  --no-bar-icon    Skip installing the Omarchy 4.0 bar/tray icon plugin
  -h, --help       Show this help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --bin)
      [[ $# -ge 2 ]] || { echo "error: --bin requires a path" >&2; exit 2; }
      BIN_PATH="$2"
      shift 2
      ;;
    --tray)
      BAR_SECTION="tray"
      shift
      ;;
    --no-bar-icon)
      INSTALL_BAR_ICON=0
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "error: unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ ! -x "$BIN_PATH" ]]; then
  echo "error: compiled binary not found at $BIN_PATH" >&2
  echo "Build it first with:" >&2
  echo "  export BLOOD_DB=\"\${TMPDIR:-/tmp}/omatop-store\"" >&2
  echo "  blood load . && blood build omatop.main -o omatop" >&2
  exit 1
fi

BIN_DEST="$HOME/.local/bin/omatop"
DESKTOP_DEST="$HOME/.local/share/applications/omatop.desktop"

echo "Installing binary -> $BIN_DEST"
install -Dm755 "$BIN_PATH" "$BIN_DEST"

echo "Installing desktop launcher -> $DESKTOP_DEST"
install -Dm644 "$ROOT_DIR/packaging/omatop.desktop" "$DESKTOP_DEST"
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
fi

if [[ "$INSTALL_BAR_ICON" -eq 1 ]]; then
  PLUGIN_SRC="$ROOT_DIR/packaging/omarchy-plugin/omatop.launcher"
  PLUGIN_DEST="$HOME/.config/omarchy/plugins/omatop.launcher"
  if command -v omarchy >/dev/null 2>&1 && [[ -d "$PLUGIN_SRC" ]]; then
    echo "Installing Omarchy 4.0 bar/tray plugin -> $PLUGIN_DEST"
    mkdir -p "$HOME/.config/omarchy/plugins"
    rm -rf "$PLUGIN_DEST"
    cp -r "$PLUGIN_SRC" "$PLUGIN_DEST"
    omarchy plugin validate "$PLUGIN_DEST"
    omarchy plugin enable omatop.launcher
    if [[ "$BAR_SECTION" == "tray" ]]; then
      omarchy bar put omatop.launcher --section tray
      omarchy bar move omatop.launcher --section tray >/dev/null 2>&1 || true
    else
      omarchy bar put omatop.launcher --after omarchy.tray
    fi
    if command -v omarchy-shell >/dev/null 2>&1; then
      omarchy-shell shell reloadPlugins >/dev/null 2>&1 || true
    fi
  else
    echo "Skipping Omarchy 4.0 bar icon (omarchy CLI not detected)."
  fi
fi

echo ""
echo "OmaTop installed successfully."
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *)
    echo "Note: add ~/.local/bin to your PATH to run 'omatop' from any terminal."
    ;;
esac
echo "Optional floating window rule: packaging/hyprland.lua (Omarchy 4.0) or packaging/hyprland.conf (Omarchy 3.x)."
