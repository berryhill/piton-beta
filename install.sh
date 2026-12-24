#!/bin/sh
# Piton CLI + Local CAD Workbench installer for macOS and Linux.
# Usage:
#   curl -fsSL https://github.com/berryhill/piton-beta/releases/latest/download/install.sh | sh
# Options (env):
#   PITON_VERSION=v0.1.0               Install a specific release tag (default: latest)
#   PITON_INSTALL_DIR=~/.piton         Install root directory
#   PITON_BIN_DIR=~/.local/bin         Directory for `piton` / `piton-mcp` symlinks
#   PITON_REPO=berryhill/piton-beta    GitHub repository slug
set -eu

REPO="${PITON_REPO:-berryhill/piton-beta}"
INSTALL_DIR="${PITON_INSTALL_DIR:-$HOME/.piton}"
BIN_DIR="${PITON_BIN_DIR:-$HOME/.local/bin}"
VERSION="${PITON_VERSION:-latest}"

OS_RAW=$(uname -s)
ARCH_RAW=$(uname -m)

case "$OS_RAW" in
  Darwin) OS="darwin" ;;
  Linux)  OS="linux" ;;
  *)
    printf 'Unsupported OS: %s\n' "$OS_RAW" >&2
    exit 1
    ;;
esac

case "$ARCH_RAW" in
  arm64|aarch64) ARCH="arm64" ;;
  x86_64|amd64)  ARCH="x64" ;;
  *)
    printf 'Unsupported CPU architecture: %s\n' "$ARCH_RAW" >&2
    exit 1
    ;;
esac

TARGET="${OS}-${ARCH}"

api_get() {
  if [ -n "${PITON_GITHUB_TOKEN:-}" ]; then
    curl -fsSL -H "Authorization: Bearer ${PITON_GITHUB_TOKEN}" -H "Accept: application/vnd.github+json" "$1"
  else
    curl -fsSL -H "Accept: application/vnd.github+json" "$1"
  fi
}

if [ "$VERSION" = "latest" ]; then
  API_URL="https://api.github.com/repos/${REPO}/releases/latest"
  RELEASE_JSON=$(api_get "$API_URL")
  VERSION=$(printf '%s\n' "$RELEASE_JSON" | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)
  if [ -z "$VERSION" ]; then
    printf 'Failed to resolve latest Piton release tag from %s\n' "$API_URL" >&2
    exit 1
  fi
else
  case "$VERSION" in
    v*) ;;
    *) VERSION="v${VERSION}" ;;
  esac
  RELEASE_JSON=""
fi

BUNDLE="piton-${VERSION}-${TARGET}"
ARCHIVE="${BUNDLE}.tar.gz"
BASE_URL="https://github.com/${REPO}/releases/download/${VERSION}"

TMP_DIR=$(mktemp -d)
cleanup() { rm -rf "$TMP_DIR"; }
trap cleanup EXIT

download_asset() {
  asset_name="$1"
  dest_path="$2"
  if [ -n "${PITON_GITHUB_TOKEN:-}" ]; then
    if [ -z "$RELEASE_JSON" ]; then
      RELEASE_JSON=$(api_get "https://api.github.com/repos/${REPO}/releases/tags/${VERSION}")
    fi
    asset_url=$(printf '%s\n' "$RELEASE_JSON" | tr '\n' ' ' | sed -n "s/.*\"url\"[[:space:]]*:[[:space:]]*\"\([^\"]*\/releases\/assets\/[0-9]*\)\"[^}]*\"name\"[[:space:]]*:[[:space:]]*\"${asset_name}\".*/\1/p")
    if [ -z "$asset_url" ]; then
      printf 'Asset %s not found in release %s\n' "$asset_name" "$VERSION" >&2
      exit 1
    fi
    curl -fL --progress-bar -H "Authorization: Bearer ${PITON_GITHUB_TOKEN}" -H "Accept: application/octet-stream" "$asset_url" -o "$dest_path"
  else
    curl -fL --progress-bar "${BASE_URL}/${asset_name}" -o "$dest_path"
  fi
}

printf 'Installing Piton %s (%s)...\n' "$VERSION" "$TARGET"
download_asset "${ARCHIVE}" "${TMP_DIR}/${ARCHIVE}"
download_asset "SHA256SUMS.txt" "${TMP_DIR}/SHA256SUMS.txt"

EXPECTED_SHA=$(grep "  ${ARCHIVE}\$" "${TMP_DIR}/SHA256SUMS.txt" | awk '{print $1}' | head -n 1)
if [ -z "$EXPECTED_SHA" ]; then
  printf 'Checksum entry for %s missing in SHA256SUMS.txt\n' "$ARCHIVE" >&2
  exit 1
fi

if command -v sha256sum >/dev/null 2>&1; then
  ACTUAL_SHA=$(sha256sum "${TMP_DIR}/${ARCHIVE}" | awk '{print $1}')
elif command -v shasum >/dev/null 2>&1; then
  ACTUAL_SHA=$(shasum -a 256 "${TMP_DIR}/${ARCHIVE}" | awk '{print $1}')
else
  printf 'Neither sha256sum nor shasum found to verify download integrity.\n' >&2
  exit 1
fi

if [ "$EXPECTED_SHA" != "$ACTUAL_SHA" ]; then
  printf 'SHA-256 mismatch for %s (expected %s, got %s)\n' "$ARCHIVE" "$EXPECTED_SHA" "$ACTUAL_SHA" >&2
  exit 1
fi

RELEASES_DIR="${INSTALL_DIR}/releases"
DEST_DIR="${RELEASES_DIR}/${VERSION}"
mkdir -p "$RELEASES_DIR" "$BIN_DIR"
rm -rf "$DEST_DIR"

tar -xzf "${TMP_DIR}/${ARCHIVE}" -C "${TMP_DIR}"
mv "${TMP_DIR}/${BUNDLE}" "$DEST_DIR"

ln -sfn "$DEST_DIR" "${INSTALL_DIR}/current"
ln -sfn "${INSTALL_DIR}/current/bin/piton" "${BIN_DIR}/piton"
ln -sfn "${INSTALL_DIR}/current/bin/piton-mcp" "${BIN_DIR}/piton-mcp"

# Prune older releases beyond the active version + 2 rollback backups
if [ -d "$RELEASES_DIR" ]; then
  KEPT=0
  for old_dir in $(ls -1dt "${RELEASES_DIR}"/v* 2>/dev/null || true); do
    [ "$old_dir" = "$DEST_DIR" ] && continue
    KEPT=$((KEPT + 1))
    if [ "$KEPT" -gt 2 ]; then
      rm -rf "$old_dir" 2>/dev/null || true
    fi
  done
fi

if [ "${PITON_SKIP_SKILL_SYNC:-0}" != "1" ] && [ -d "${INSTALL_DIR}/current/skills/piton" ]; then
  sync_skill_link() {
    target_dir="$1"
    parent_dir=$(dirname "$target_dir")
    if [ -e "$target_dir" ] && [ ! -L "$target_dir" ]; then
      return 0
    fi
    mkdir -p "$parent_dir"
    ln -sfn "${INSTALL_DIR}/current/skills/piton" "$target_dir"
  }
  sync_skill_link "${HOME}/.agents/skills/piton"
  for harness_root in "${HOME}/.claude" "${HOME}/.codex" "${HOME}/.config/opencode" "${HOME}/.openclaw"; do
    if [ -d "$harness_root" ]; then
      sync_skill_link "${harness_root}/skills/piton"
    fi
  done
fi

printf '\nInstalled Piton %s to %s\n' "$VERSION" "$DEST_DIR"
"${BIN_DIR}/piton" doctor || true

case ":${PATH}:" in
  *":${BIN_DIR}:"*) ;;
  *)
    printf '\nAdd %s to your PATH (for example in ~/.zshrc or ~/.bashrc):\n' "$BIN_DIR"
    printf '  export PATH="%s:$PATH"\n' "$BIN_DIR"
    ;;
esac

printf '\nGet started:\n'
printf '  piton start --open\n'
