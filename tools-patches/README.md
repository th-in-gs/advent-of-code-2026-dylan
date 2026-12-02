# Patches to Open Dylan's build scripts

`setup.sh` applies these to `.tools/opendylan/share/opendylan/build-scripts/`,
`common/` first, then the folder for the current OS (`darwin/` or `linux/`). Each
patch is skipped if it's already applied, so rerunning `setup.sh` is safe.

- `quote-paths-with-spaces.patch` (common, darwin, linux): the build scripts
  don't quote paths, so builds fail if the project's path contains spaces.
  `config.jam` is generated per platform, so its quoting is in the OS folders.
- `common/prebuilt-library-rpath.patch`: adds the release's `lib/` to each
  executable's rpath.

## Why the rpath patch

`env.sh` points `OPEN_DYLAN_RELEASE_REGISTRIES` at a directory that doesn't
exist. Without that, the compiler finds the bundled libraries (`dylan`,
`common-dylan`, `io`, ...) through the release's `sources/registry`, treats
them as your own libraries, and recompiles them into `_build/`, which makes the
first build slow. (See `find-registries-internal` in
`sources/project-manager/registry-projects/defaults.dylan`.)

With no release registry, the compiler uses the prebuilt databases and
libraries that ship in the release. But executables then need to find those
libraries at run time, and the stock scripts only give them an rpath to
`_build/lib`. Hence the patch.
