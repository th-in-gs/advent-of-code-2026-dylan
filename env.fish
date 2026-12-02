# Source this in fish to use the project-local Open Dylan: `source env.fish`
set -l root (dirname (realpath (status filename)))
set -gx OPEN_DYLAN_RELEASE_ROOT $root/.tools/opendylan
set -gx OPEN_DYLAN_USER_ROOT $root/_build
set -gx OPEN_DYLAN_USER_REGISTRIES $root/registry
# No release registry, so the bundled libraries are used prebuilt rather than
# recompiled into _build (see tools-patches/README.md). It needn't exist.
set -gx OPEN_DYLAN_RELEASE_REGISTRIES $OPEN_DYLAN_RELEASE_ROOT/no-registry
fish_add_path --global --move --path $OPEN_DYLAN_RELEASE_ROOT/bin
