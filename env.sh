# Source this (bash/zsh) to use the project-local Open Dylan: `source env.sh`
_AOC_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]:-${(%):-%x}}")" && pwd)"
export OPEN_DYLAN_RELEASE_ROOT="$_AOC_ROOT/.tools/opendylan"
export OPEN_DYLAN_USER_ROOT="$_AOC_ROOT/_build"            # build output
export OPEN_DYLAN_USER_REGISTRIES="$_AOC_ROOT/registry"    # where libraries are found
# No release registry, so the bundled libraries are used prebuilt rather than
# recompiled into _build (see tools-patches/README.md). It needn't exist.
export OPEN_DYLAN_RELEASE_REGISTRIES="$OPEN_DYLAN_RELEASE_ROOT/no-registry"
case ":$PATH:" in *":$OPEN_DYLAN_RELEASE_ROOT/bin:"*) ;; *) export PATH="$OPEN_DYLAN_RELEASE_ROOT/bin:$PATH" ;; esac
unset _AOC_ROOT
