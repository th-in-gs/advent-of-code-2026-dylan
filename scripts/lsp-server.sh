#!/bin/bash
# Starts Open Dylan's language server, for an editor to use. The editor starts it
# in a folder with a workspace.json (each day's, common/ or days/toolbox/), which
# names the one library the server opens.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/env.sh"
export OPEN_DYLAN_RELEASE="$OPEN_DYLAN_RELEASE_ROOT"
mkdir -p "$OPEN_DYLAN_USER_ROOT"

library="$(sed -n 's/.*"default-library": *"\([^"]*\)".*/\1/p' workspace.json 2> /dev/null || true)"
log="$OPEN_DYLAN_USER_ROOT/lsp-${library:-server}"

# The server finds nothing in a library that has never been compiled, or was
# compiled before a shared library it uses was last compiled, so compile it then.
# (An editor reads this script's output, so the compiler's goes to a file.)
databases="$OPEN_DYLAN_USER_ROOT/databases"
stale() {
  [ -f "$databases/$library.ddb" ] || return 0
  for shared in aoc toolbox collection-extensions; do
    [ "$databases/$shared.ddb" -nt "$databases/$library.ddb" ] && return 0
  done
  return 1
}
case "$library" in
  "") ;;
  aoc|toolbox) [ -f "$databases/$library.ddb" ] || build=1 ;;
  *) ! stale || build=1 ;;
esac
if [ -n "${build:-}" ]; then
  (cd "$ROOT" && dylan-compiler -build "$library" < /dev/null > "$log-build.log" 2>&1) || true
fi

# A log for each library: servers sharing one can crash if started together.
exec dylan-lsp-server --log "$log.log" "$@"
