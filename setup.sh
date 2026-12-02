#!/bin/bash
# Install the project-local Open Dylan toolchain into .tools/opendylan and
# patch its build scripts. Safe to rerun: it skips the download if the
# toolchain is there, and skips patches that are already applied.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VERSION=2026.2
DEST="$ROOT/.tools/opendylan"

case "$(uname -s)-$(uname -m)" in
  Darwin-arm64)   PLATFORM=aarch64-darwin OS=darwin ;;
  Darwin-x86_64)  PLATFORM=x86_64-darwin  OS=darwin ;;
  Linux-x86_64)   PLATFORM=x86_64-linux   OS=linux ;;
  Linux-aarch64)  PLATFORM=aarch64-linux  OS=linux ;;
  *) echo "No Open Dylan $VERSION build for $(uname -s) $(uname -m)" >&2; exit 1 ;;
esac
URL="https://github.com/dylan-lang/opendylan/releases/download/v$VERSION.0/opendylan-$VERSION-$PLATFORM.tar.bz2"

if [ -x "$DEST/bin/dylan-compiler" ]; then
  echo "Already installed: $("$DEST/bin/dylan-compiler" -version)"
else
  tmp="$(mktemp -d "$ROOT/.tools-dl.XXXX")"; trap 'rm -rf "$tmp"' EXIT
  echo "Downloading Open Dylan $VERSION ($PLATFORM)..."
  curl -fL# -o "$tmp/od.tar.bz2" "$URL"
  tar -xjf "$tmp/od.tar.bz2" -C "$tmp"
  mkdir -p "$ROOT/.tools"
  mv "$tmp/opendylan-$VERSION" "$DEST"
  echo "Installed: $("$DEST/bin/dylan-compiler" -version)"
fi

# Patch Open Dylan's build scripts (see tools-patches/README.md):
#  - quote-paths-with-spaces: the scripts don't quote paths, so builds fail if
#    this folder's path contains spaces.
#  - prebuilt-library-rpath: lets executables find the release's prebuilt
#    libraries, so they don't have to be rebuilt into _build/.
scripts="$DEST/share/opendylan/build-scripts"
for p in "$ROOT"/tools-patches/common/*.patch "$ROOT/tools-patches/$OS"/*.patch; do
  name="${p#"$ROOT/"}"
  if patch -R --dry-run -s -f -d "$scripts" -p1 < "$p" >/dev/null 2>&1; then
    continue  # already applied
  elif patch --dry-run -s -f -d "$scripts" -p1 < "$p" >/dev/null 2>&1; then
    patch -s -f -d "$scripts" -p1 < "$p"
    echo "Applied $name"
  else
    echo "Error: $name doesn't apply to the build scripts in $scripts." >&2
    echo "Reinstalling the toolchain may fix it: rm -rf .tools && ./setup.sh" >&2
    exit 1
  fi
done
