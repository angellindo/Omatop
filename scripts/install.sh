#!/usr/bin/env bash
set -euo pipefail

REPO="${OMATOP_REPO:-angellindo/Omatop}"
REF="${OMATOP_REF:-main}"
VERSION="${OMATOP_VERSION:-latest}"
BIN_PATH=""
INSTALL_BAR_ICON=1
BAR_SECTION="right"
FROM_SOURCE=0

usage() {
  cat <<'EOF'
Usage:
  curl -fsSL https://raw.githubusercontent.com/angellindo/Omatop/main/scripts/install.sh | bash
  curl -fsSL https://raw.githubusercontent.com/angellindo/Omatop/main/scripts/install.sh | bash -s -- [options]
  ./scripts/install.sh [options]

Install OmaTop locally (~/.local/bin/omatop, desktop launcher, and Omarchy 4.0 bar icon).

Options:
  --tray           Place the Omarchy 4.0 icon inside the collapsible tray drawer
  --no-bar-icon    Skip installing the Omarchy 4.0 bar/tray icon plugin
  --version <tag>  Install a specific release tag (e.g. v0.2.0; default: latest)
  --from-source    Force building from source instead of downloading a prebuilt release
  --bin <path>     Use a local precompiled omatop binary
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
    --version)
      [[ $# -ge 2 ]] || { echo "error: --version requires a tag (e.g. v0.2.0)" >&2; exit 2; }
      VERSION="$2"
      shift 2
      ;;
    --from-source)
      FROM_SOURCE=1
      shift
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

TMP_DIR=""
cleanup() {
  if [[ -n "$TMP_DIR" && -d "$TMP_DIR" ]]; then
    rm -rf "$TMP_DIR"
  fi
}
trap cleanup EXIT

detect_arch() {
  case "$(uname -m)" in
    x86_64|amd64) echo "x86_64" ;;
    aarch64|arm64) echo "aarch64" ;;
    *) uname -m ;;
  esac
}

# Detect whether we are running from a local repository checkout or piped via curl | bash
LOCAL_ROOT=""
SCRIPT_SRC="${BASH_SOURCE[0]:-}"
if [[ -n "$SCRIPT_SRC" && -f "$SCRIPT_SRC" ]]; then
  CANDIDATE_ROOT="$(cd -- "$(dirname -- "$SCRIPT_SRC")/.." && pwd)"
  if [[ -f "$CANDIDATE_ROOT/packaging/omatop.desktop" ]]; then
    LOCAL_ROOT="$CANDIDATE_ROOT"
  fi
fi

PKG_ROOT=""
LIB_BIN_PATH=""
LIB_WGPU_PATH=""

install_from_release() {
  local arch tag api_url asset_url sums_url tar_file sums_file
  arch="$(detect_arch)"
  command -v curl >/dev/null 2>&1 || return 1
  command -v tar >/dev/null 2>&1 || return 1

  if [[ "$VERSION" == "latest" ]]; then
    api_url="https://api.github.com/repos/$REPO/releases/latest"
    tag="$(curl -fsSL "$api_url" 2>/dev/null | sed -n 's/.*"tag_name":[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1 || true)"
  else
    tag="$VERSION"
  fi
  [[ -n "$tag" ]] || return 1

  asset_url="https://github.com/$REPO/releases/download/$tag/omatop-${tag}-linux-${arch}.tar.gz"
  sums_url="https://github.com/$REPO/releases/download/$tag/SHA256SUMS.txt"

  TMP_DIR="$(mktemp -d)"
  tar_file="$TMP_DIR/omatop-${tag}-linux-${arch}.tar.gz"
  sums_file="$TMP_DIR/SHA256SUMS.txt"

  echo "Downloading OmaTop $tag ($arch)..."
  curl -fsSL "$asset_url" -o "$tar_file" 2>/dev/null || return 1

  if curl -fsSL "$sums_url" -o "$sums_file" 2>/dev/null && command -v sha256sum >/dev/null 2>&1; then
    (cd "$TMP_DIR" && grep "omatop-${tag}-linux-${arch}.tar.gz" "$sums_file" | sha256sum -c - >/dev/null)
  fi

  mkdir -p "$TMP_DIR/extract"
  tar -xzf "$tar_file" -C "$TMP_DIR/extract"

  # Support both flat tarballs and single top-level directory tarballs
  if [[ -x "$TMP_DIR/extract/omatop" ]]; then
    PKG_ROOT="$TMP_DIR/extract"
    BIN_PATH="$PKG_ROOT/omatop"
  elif [[ -x "$TMP_DIR/extract/bin/omatop" ]]; then
    PKG_ROOT="$TMP_DIR/extract"
    BIN_PATH="$PKG_ROOT/bin/omatop"
  else
    local first_dir
    first_dir="$(find "$TMP_DIR/extract" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
    if [[ -n "$first_dir" && -x "$first_dir/omatop" ]]; then
      PKG_ROOT="$first_dir"
      BIN_PATH="$PKG_ROOT/omatop"
    elif [[ -n "$first_dir" && -x "$first_dir/bin/omatop" ]]; then
      PKG_ROOT="$first_dir"
      BIN_PATH="$PKG_ROOT/bin/omatop"
    else
      return 1
    fi
  fi

  if [[ -f "$PKG_ROOT/lib/omatop-bin" ]]; then
    LIB_BIN_PATH="$PKG_ROOT/lib/omatop-bin"
  fi
  if [[ -f "$PKG_ROOT/lib/libwgpu_native.so" ]]; then
    LIB_WGPU_PATH="$PKG_ROOT/lib/libwgpu_native.so"
  elif [[ -f "$PKG_ROOT/libwgpu_native.so" ]]; then
    LIB_WGPU_PATH="$PKG_ROOT/libwgpu_native.so"
  fi
  return 0
}

build_from_remote_source() {
  command -v curl >/dev/null 2>&1 || { echo "error: curl is required" >&2; exit 1; }
  command -v tar >/dev/null 2>&1 || { echo "error: tar is required" >&2; exit 1; }

  export PATH="$HOME/.blood/bin:$PATH"
  if ! command -v blood >/dev/null 2>&1; then
    echo "error: no prebuilt release found for $(detect_arch), and 'blood' compiler is not installed." >&2
    echo "Install Blood 0.0.25 first: curl -fsSL https://blood-lang.org/install.sh | sh" >&2
    echo "See README.md for full build prerequisites (clang, lld, wgpu-native)." >&2
    exit 1
  fi

  [[ -n "$TMP_DIR" ]] || TMP_DIR="$(mktemp -d)"
  local src_tar="$TMP_DIR/src.tar.gz"
  local src_url="https://github.com/$REPO/archive/refs/heads/$REF.tar.gz"
  if [[ "$VERSION" != "latest" ]]; then
    src_url="https://github.com/$REPO/archive/refs/tags/$VERSION.tar.gz"
  fi

  echo "No prebuilt release tarball found — downloading source ($src_url) and compiling with Blood..."
  curl -fsSL "$src_url" -o "$src_tar"
  mkdir -p "$TMP_DIR/src"
  tar -xzf "$src_tar" -C "$TMP_DIR/src"
  PKG_ROOT="$(find "$TMP_DIR/src" -mindepth 1 -maxdepth 1 -type d | head -n 1)"

  (
    cd "$PKG_ROOT"
    export BLOOD_DB="$TMP_DIR/omatop-store"
    blood pkg fetch
    blood load .
    blood build omatop.main -o omatop
  )
  BIN_PATH="$PKG_ROOT/omatop"
}

if [[ -n "$LOCAL_ROOT" && "$FROM_SOURCE" -eq 0 ]]; then
  PKG_ROOT="$LOCAL_ROOT"
  [[ -n "$BIN_PATH" ]] || BIN_PATH="$LOCAL_ROOT/omatop"
  if [[ ! -x "$BIN_PATH" ]]; then
    echo "error: compiled binary not found at $BIN_PATH" >&2
    echo "Build it first with:" >&2
    echo "  export BLOOD_DB=\"\${TMPDIR:-/tmp}/omatop-store\"" >&2
    echo "  blood load . && blood build omatop.main -o omatop" >&2
    exit 1
  fi
elif [[ -n "$LOCAL_ROOT" && "$FROM_SOURCE" -eq 1 ]]; then
  PKG_ROOT="$LOCAL_ROOT"
  export PATH="$HOME/.blood/bin:$PATH"
  TMP_DIR="$(mktemp -d)"
  (
    cd "$PKG_ROOT"
    export BLOOD_DB="${BLOOD_DB:-$TMP_DIR/omatop-store}"
    blood pkg fetch
    blood load .
    blood build omatop.main -o omatop
  )
  BIN_PATH="$PKG_ROOT/omatop"
else
  if [[ "$FROM_SOURCE" -eq 0 ]] && install_from_release; then
    :
  else
    build_from_remote_source
  fi
fi

BIN_DEST="$HOME/.local/bin/omatop"
LIB_BIN_DEST="$HOME/.local/lib/omatop/omatop-bin"
LIB_DEST="$HOME/.local/lib/omatop/libwgpu_native.so"
DESKTOP_DEST="$HOME/.local/share/applications/omatop.desktop"

echo "Installing binary -> $BIN_DEST"
install -Dm755 "$BIN_PATH" "$BIN_DEST"

if [[ -n "$LIB_BIN_PATH" && -f "$LIB_BIN_PATH" ]]; then
  echo "Installing runtime executable -> $LIB_BIN_DEST"
  install -Dm755 "$LIB_BIN_PATH" "$LIB_BIN_DEST"
fi

if [[ -n "$LIB_WGPU_PATH" && -f "$LIB_WGPU_PATH" ]]; then
  echo "Installing bundled wgpu-native -> $LIB_DEST"
  install -Dm755 "$LIB_WGPU_PATH" "$LIB_DEST"
fi

if [[ -f "$PKG_ROOT/packaging/omatop.desktop" ]]; then
  echo "Installing desktop launcher -> $DESKTOP_DEST"
  install -Dm644 "$PKG_ROOT/packaging/omatop.desktop" "$DESKTOP_DEST"
  if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
  fi
fi

if [[ "$INSTALL_BAR_ICON" -eq 1 ]]; then
  PLUGIN_SRC="$PKG_ROOT/packaging/omarchy-plugin/omatop.launcher"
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
