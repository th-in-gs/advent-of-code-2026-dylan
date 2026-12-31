# Patches to Open Dylan

`setup.sh` applies these. Each patch is skipped if it's already applied, so
rerunning `setup.sh` is safe.

## The build scripts

`common/`, then the folder for the current OS (`darwin/` or `linux/`), are
applied to `.tools/opendylan/share/opendylan/build-scripts/`.

- `quote-paths-with-spaces.patch` (common, darwin, linux): the build scripts
  don't quote paths, so builds fail if the project's path contains spaces.
  `config.jam` is generated per platform, so its quoting is in the OS folders.
- `common/prebuilt-library-rpath.patch`: adds the release's `lib/` to each
  executable's rpath.
- `darwin/unify-force-load.patch`: makes `-unify`, which builds one
  self-contained executable, work. The language server is built with it.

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

## The language server

On macOS, `setup.sh` applies `json/` to `.tools/opendylan/sources/lib/json/` and
`lsp-server/` to `sources/app/lsp-dylan/`, then builds `dylan-lsp-server` again.
The release's own is kept in `bin-prebuilt/`. All but the last two patches
come from Tambourine (mr-tambourine-man).

- `json/`: a faster parser, and `\u` escapes read and written properly.
- `lsp-server/1-position-encoding.patch`: agrees with the editor on how places
  in a line are counted, so they're right after a letter that isn't ASCII.
- `lsp-server/2-completion.patch` and `4-call-completion.patch`: complete names,
  and calls with places for their arguments.
- `lsp-server/3-released-sources.patch`: finds the definitions of names from
  Open Dylan's own libraries in `sources/`. It gave files that don't exist.
- `lsp-server/5-compiler-definitions.patch`: finds the classes that the compiler
  defines itself, such as `<string>`, in `sources/dfmc/modeling/`.
- `lsp-server/6-compiler-warnings.patch`: reads compiler warnings as they
  arrive. Often none reached the editor.

`scripts/lsp-server.sh` starts the server, for an editor. Each library's
`workspace.json` tells the server which library to open.
