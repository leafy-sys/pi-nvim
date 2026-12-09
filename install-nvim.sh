#!/usr/bin/env bash
# Install (or upgrade to) the latest official Neovim release from GitHub
# into ~/.local, without root. Meant for Debian-based systems such as
# Raspberry Pi OS, whose packaged Neovim is often too old for current plugins.
#
# Usage:  ~/.config/nvim/install-nvim.sh            # latest release
#         ~/.config/nvim/install-nvim.sh v0.12.7    # a specific release
#
# Installs to ~/.local/opt/nvim-linux-<arch>, links ~/.local/bin/nvim to it,
# and makes sure ~/.local/bin comes first on PATH in ~/.bashrc.
# Safe to re-run: it does nothing if that version is already installed.

set -euo pipefail

REPO="neovim/neovim"
TAG="${1:-latest}"

die() { echo "error: $*" >&2; exit 1; }

for cmd in curl tar sha256sum python3; do
  command -v "$cmd" >/dev/null || die "'$cmd' is required (sudo apt install $cmd)"
done

case "$(uname -m)" in
  aarch64 | arm64) ARCH=arm64 ;;
  x86_64 | amd64)  ARCH=x86_64 ;;
  armv7l | armv6l)
    die "32-bit ARM has no official Neovim build. Install a 64-bit OS on this Pi, or build Neovim from source." ;;
  *) die "unsupported architecture: $(uname -m)" ;;
esac

ASSET="nvim-linux-${ARCH}.tar.gz"
INSTALL_DIR="$HOME/.local/opt/nvim-linux-${ARCH}"
BIN_DIR="$HOME/.local/bin"

if [ "$TAG" = latest ]; then
  API_URL="https://api.github.com/repos/$REPO/releases/latest"
else
  API_URL="https://api.github.com/repos/$REPO/releases/tags/$TAG"
fi

# Read the release tag and the asset's download URL and sha256 digest.
read -r VERSION URL DIGEST < <(
  curl -fsSL "$API_URL" | python3 -I -c '
import json, sys
rel = json.load(sys.stdin)
asset = next((a for a in rel["assets"] if a["name"] == sys.argv[1]), None)
if asset is None:
    sys.exit("release %s has no asset %s" % (rel["tag_name"], sys.argv[1]))
print(rel["tag_name"], asset["browser_download_url"], asset.get("digest") or "-")
' "$ASSET"
) || die "could not read release info from GitHub"

if [ -x "$INSTALL_DIR/bin/nvim" ] &&
   "$INSTALL_DIR/bin/nvim" --version | head -1 | grep -qx "NVIM ${VERSION}"; then
  echo "Neovim $VERSION is already installed in $INSTALL_DIR"
else
  TMP="$(mktemp -d)"
  trap 'rm -rf "$TMP"' EXIT

  echo "Downloading Neovim $VERSION ($ASSET)..."
  curl -fSL --progress-bar -o "$TMP/$ASSET" "$URL"

  if [ "$DIGEST" = "-" ]; then
    die "GitHub listed no checksum for $ASSET, refusing to install an unverified download"
  fi
  ACTUAL="sha256:$(sha256sum "$TMP/$ASSET" | cut -d' ' -f1)"
  [ "$ACTUAL" = "$DIGEST" ] || die "checksum mismatch (expected $DIGEST, got $ACTUAL)"
  echo "Checksum OK"

  # Unpack next to the old install, then swap, so a failure leaves the old one intact.
  mkdir -p "$(dirname "$INSTALL_DIR")"
  tar -xzf "$TMP/$ASSET" -C "$TMP"
  [ -x "$TMP/nvim-linux-${ARCH}/bin/nvim" ] || die "unexpected archive layout"
  rm -rf "$INSTALL_DIR"
  mv "$TMP/nvim-linux-${ARCH}" "$INSTALL_DIR"
  echo "Installed to $INSTALL_DIR"
fi

mkdir -p "$BIN_DIR"
ln -sfn "$INSTALL_DIR/bin/nvim" "$BIN_DIR/nvim"

# Put ~/.local/bin ahead of /usr/bin so this nvim wins over the apt one.
MARKER="# Prefer user-installed binaries (e.g. newer Neovim in ~/.local/bin)"
if ! grep -qF "$MARKER" "$HOME/.bashrc" 2>/dev/null; then
  {
    echo ""
    echo "$MARKER"
    echo 'case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) PATH="$HOME/.local/bin:$PATH" ;; esac'
  } >> "$HOME/.bashrc"
  echo "Added ~/.local/bin to PATH in ~/.bashrc"
fi

echo
"$BIN_DIR/nvim" --version | head -1
case ":$PATH:" in
  *":$BIN_DIR:"*) echo "Done. If 'nvim' still runs the old version, run: hash -r" ;;
  *) echo "Done. Open a new terminal (or run: source ~/.bashrc) to use it." ;;
esac
