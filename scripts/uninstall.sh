#!/usr/bin/env bash
set -euo pipefail

PURGE=0

usage() {
  cat <<'EOF'
Usage:
  curl -fsSL https://raw.githubusercontent.com/angellindo/Omatop/main/scripts/uninstall.sh | bash
  curl -fsSL https://raw.githubusercontent.com/angellindo/Omatop/main/scripts/uninstall.sh | bash -s -- --purge
  ./scripts/uninstall.sh [options]

Remove OmaTop (~/.local/bin/omatop, bundled libs, desktop launcher, and Omarchy 4.0 bar icon).

Options:
  --purge          Also delete saved settings (~/.config/omatop)
  -h, --help       Show this help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --purge)
      PURGE=1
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

PLUGIN_DEST="$HOME/.config/omarchy/plugins/omatop.launcher"
if command -v omarchy >/dev/null 2>&1; then
  omarchy plugin disable omatop.launcher >/dev/null 2>&1 || true
fi
if [[ -e "$PLUGIN_DEST" || -L "$PLUGIN_DEST" ]]; then
  echo "Removing Omarchy bar/tray plugin -> $PLUGIN_DEST"
  rm -rf "$PLUGIN_DEST"
  if command -v omarchy-shell >/dev/null 2>&1; then
    omarchy-shell shell reloadPlugins >/dev/null 2>&1 || true
  fi
fi

echo "Removing binary, bundled libs, and desktop launcher..."
rm -f "$HOME/.local/bin/omatop" "$HOME/.local/share/applications/omatop.desktop"
rm -rf "$HOME/.local/lib/omatop"
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
fi

CFG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/omatop"
if [[ "$PURGE" -eq 1 ]]; then
  echo "Removing saved config -> $CFG_DIR"
  rm -rf "$CFG_DIR"
elif [[ -d "$CFG_DIR" ]]; then
  echo "Kept saved settings at $CFG_DIR (run with --purge to remove them)."
fi

echo "OmaTop uninstalled."
