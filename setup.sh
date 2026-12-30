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

# Apply patches (in order) to a directory, skipping those already applied.
# A later patch may change lines an earlier one did, so whether each is
# applied is found by undoing them, last first, on a copy.
apply_patches () {  # apply_patches <directory> <patch>...
  dir="$1"; shift
  copy="$(mktemp -d "$ROOT/.tools/patch-check.XXXX")"

  # Only the files the patches change.
  for f in $(sed -n 's|^+++ b/\([^[:space:]]*\).*|\1|p' "$@" | sort -u); do
    mkdir -p "$copy/$(dirname "$f")"
    [ ! -e "$dir/$f" ] || cp "$dir/$f" "$copy/$f"
  done
  last_first=
  for p in "$@"; do last_first="$p
$last_first"; done
  applied="
"   # (a line each)
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    if patch -R --dry-run -s -f -d "$copy" -p1 < "$p" >/dev/null 2>&1; then
      patch -R -s -f -d "$copy" -p1 < "$p" >/dev/null
      applied="$applied$p
"
    fi
  done <<END
$last_first
END
  rm -rf "$copy"
  for p in "$@"; do
    case "$applied" in *"
$p
"*) continue ;; esac
    if patch --dry-run -s -f -d "$dir" -p1 < "$p" >/dev/null 2>&1; then
      patch -s -f -d "$dir" -p1 < "$p"
      echo "Applied ${p#"$ROOT/"}"
      patches_applied=1
    else
      echo "Error: ${p#"$ROOT/"} doesn't apply to $dir." >&2
      echo "Reinstalling the toolchain may fix it: rm -rf .tools/opendylan && ./setup.sh" >&2
      exit 1
    fi
  done
}

# Patch Open Dylan's build scripts (see tools-patches/README.md):
#  - quote-paths-with-spaces: the scripts don't quote paths, so builds fail if
#    this folder's path contains spaces.
#  - prebuilt-library-rpath: lets executables find the release's prebuilt
#    libraries, so they don't have to be rebuilt into _build/.
#  - unify-force-load (macOS): makes -unify (one self-contained executable) work.
apply_patches "$DEST/share/opendylan/build-scripts" \
  "$ROOT"/tools-patches/common/*.patch "$ROOT/tools-patches/$OS"/*.patch

# Patch Open Dylan's language server, and the json library that's compiled into
# it, and build the server again. The release's own is kept in bin-prebuilt/.
# (Only tried on macOS, so elsewhere the release's server is used as it is.)
rebuild_tool () {  # rebuild_tool <executable> <patches> <folder> <.lid file>...
  tool="$1" patches="$2" folder="$DEST/sources/app/$3"; shift 3
  patches_applied=
  apply_patches "$folder" "$ROOT/tools-patches/$patches"/*.patch
  marker="$DEST/bin/.$patches-rebuilt"
  [ -z "$patches_applied" ] || rm -f "$marker"    # (if interrupted, it's done next time)
  [ ! -e "$marker" ] || return 0
  echo "Rebuilding $tool..."
  work="$(mktemp -d "$ROOT/.tools/rebuild.XXXX")"
  mkdir -p "$work/registry/generic"

  # Compiled from source: the tool, and what it uses that the release has no
  # .mkf for, which linking needs.
  for lib in columnist command-line-parser deft json logging meta regular-expressions uncommon-dylan; do
    sed "s|abstract://dylan/|$DEST/sources/|" "$DEST/sources/registry/generic/$lib" \
      > "$work/registry/generic/$lib"
  done
  for lid in "$@"; do
    lib="$(sed -n 's/^[Ll]ibrary: *//p' "$folder/sources/$lid")"
    echo "$folder/sources/$lid" > "$work/registry/generic/$lib"
  done
  OPEN_DYLAN_RELEASE_ROOT="$DEST" OPEN_DYLAN_RELEASE_REGISTRIES="$DEST/no-registry" \
    OPEN_DYLAN_USER_ROOT="$work/build" OPEN_DYLAN_USER_REGISTRIES="$work/registry" \
    "$DEST/bin/dylan-compiler" -build -unify "$tool" < /dev/null > "$work/$tool.log" 2>&1 \
    || { echo "Error: building $tool failed; see $work/$tool.log" >&2; exit 1; }
  mkdir -p "$DEST/bin-prebuilt"
  [ -e "$DEST/bin-prebuilt/$tool" ] || cp -p "$DEST/bin/$tool" "$DEST/bin-prebuilt/"

  # (Moved into place, as a new file: macOS kills a signed program changed in place.)
  cp "$work/build/sbin/$tool" "$DEST/bin/$tool.new"
  mv "$DEST/bin/$tool.new" "$DEST/bin/$tool"
  rm -rf "$work"
  touch "$marker"
}

if [ "$OS" = darwin ]; then
  patches_applied=
  apply_patches "$DEST/sources/lib/json" "$ROOT"/tools-patches/json/*.patch
  [ -z "$patches_applied" ] || rm -f "$DEST/bin/.lsp-server-rebuilt"
  rebuild_tool dylan-lsp-server lsp-server lsp-dylan lsp-dylan.lid server.lid
fi
