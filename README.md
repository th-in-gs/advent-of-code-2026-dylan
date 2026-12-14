# Advent of Code 2026 — in Dylan

A small harness for solving [Advent of Code](https://adventofcode.com) 2026 in
[Dylan](https://opendylan.org), using a project-local copy of Open Dylan 2026.2
in `.tools/`. Nothing is installed outside the project folder.

New to Dylan? Read **[PRIMER.md](PRIMER.md)**.

## Getting started

Click **Use this template** on GitHub to make your own repo from this one (you
get just the harness, no solutions), then clone that. Or clone directly:

```sh
git clone --branch harness https://github.com/th-in-gs/advent-of-code-2026-dylan.git my-aoc && cd my-aoc
./setup.sh           # downloads Open Dylan (~120 MB) into .tools/
./aoc new 1          # scaffold day 1
```

Requirements: macOS (Apple Silicon or Intel) with Xcode installed (Open Dylan's
build scripts use Xcode's macOS SDK, and `./aoc debug` uses `lldb`), or Linux
(x86_64 or aarch64).

Open Dylan brings its own clang, but on Linux it links against the system's C
library and startup files, so install those and the tools the scripts use first.
On Debian/Ubuntu:

```sh
sudo apt install curl bzip2 patch build-essential lldb   # lldb: for ./aoc debug
```

The harness has been tested on Debian 12 on a Raspberry Pi (aarch64). There,
`./aoc debug` prints a few extra lldb lines around the backtrace (including a
harmless `ModuleNotFoundError` from Debian's lldb package).

## Daily workflow

```sh
./aoc new 3          # scaffold days/day03/ (+ empty inputs/day03-example1.txt)
./aoc fetch 3        # download your input (needs .session, see below)
./aoc ex 3           # build + run on each inputs/day03-example*.txt in turn
./aoc ex 3 2         # build + run on just inputs/day03-example2.txt
./aoc ex 3 p2        # run part 2 only, on each example in turn
./aoc ex 3 p2 2      # run part 2 only, on just example 2
./aoc run 3          # build + run on inputs/day03.txt, timed
./aoc build 3        # just compile; warnings shown with source context
./aoc debug 3        # run under lldb; on a crash, show a file:line backtrace
./aoc debug ex 3 2   # the same, on an example: 'debug' before any ex command
./aoc clean          # remove _build/
```

If part 2 comes with its own examples, save them as
`inputs/day03-part2-example1.txt`, `...-example2.txt` and so on. Once those
exist, `./aoc ex 3` runs part 1 only on the `day03-example*.txt` files and
part 2 only on the `part2` ones, and `./aoc ex 3 2` runs just part 1.
`p2` uses the `part2` examples when there are any, and the plain ones
otherwise.

Each day is its own Dylan library: `days/dayNN/{dayNN.lid,library.dylan,dayNN.dylan}`.
Write `part1` / `part2` taking the raw input text and returning an answer
(number, string, anything printable).

## Shared helpers (`common/aoc.dylan`, module `aoc`)

- `input-lines(text)` — a vector of lines, trailing blank dropped. Its declared
  type tells the compiler each line is a `<byte-string>`, so `lines[y][x]` is
  fast without type annotations. That type is exported as `<line-vector>`
  (`limited(<vector>, of: <byte-string>)`), for annotating your own functions
- `input-paragraphs(text)` — blank-line separated groups of lines, each a
  `<line-vector>`
- `split-whitespace(s)` — the whitespace-separated words of a string
- `parse-ints(s)` — every (signed) integer in a string
- `run-day(n, part1, part2)` — the entry point; answers print in decimal
- `run-day(n, part1, part2, parse: f)` — call `f(text)` once and pass its
  result to both parts instead of the text; if `f` returns `values(a, b)`,
  the parts take `(a, b)`
- `<equal-table>` — hash table keyed by value, e.g. `t[vector(x, y)]`
- `<equal-set>` — set whose members are compared by value, e.g. `add!(s, vector(x, y))`
- `<priority-queue>` — min-heap: `pq-push!(q, priority, value)`, `pq-pop!(q)`
- `inc!(x)`, `inc!(x, n)`, `dec!(x)` — `x := x + 1` shorthand for any place
- `%=` shows the contents of tables, `<object-set>`, `<equal-set>` and `<bit-set>`

Add more helpers to `common/` and list them in the `create` clause in
`common/library.dylan`.

## Your own shared code (`days/toolbox/`, module `toolbox`)

For functions and classes of your own that you want to use on more than
one day. It starts out empty, and new days already `use toolbox;`.

1. Define things in `days/toolbox/toolbox.dylan` (or a new file, listed in
   `days/toolbox/toolbox.lid`).
2. Add each name to the `export` clause in `days/toolbox/library.dylan`.
   For a class, export its slot getters too, plus `name-setter` for any
   slot that days should be able to assign to.

`./aoc run` rebuilds the toolbox when it changes. Days created before the
toolbox existed need `use toolbox;` added to both the library and the
module in their `library.dylan`.

## Big numbers

`<integer>` is a 62-bit fixnum and overflow signals an error. If a puzzle needs
more, change `use common-dylan;` to `use generic-arithmetic-common-dylan;` in that
day's module (128-bit integers, somewhat slower).

## Using the tools directly

`source env.sh` (bash/zsh) or `source env.fish` puts `dylan-compiler`,
`dylan-lsp-server` etc. on PATH and points the build output and library registry
at the project folder. `registry/generic/<lib>` files tell the compiler where each
library's `.lid` is; `./aoc new` writes them for you. A few point into the
release's sources for libraries that aren't prebuilt (see the PRIMER's
section on libraries and modules).

## Input fetching

Copy the `session` cookie from adventofcode.com (browser dev tools) into a file
named `.session`. It's in `.gitignore`, as are `inputs/` (AoC asks that puzzle
inputs, including the examples, not be shared), `.tools/` and `_build/`.

AoC asks scripts that fetch inputs to identify themselves in the User-Agent
header, with a repo URL or contact address. If a script misbehaves (say, by
hammering the server), the AoC team can then contact its owner instead of
blocking it. Set `AOC_USER_AGENT` and `./aoc fetch` will send it:

```sh
# bash/zsh: add to ~/.zshrc or ~/.bashrc
export AOC_USER_AGENT="github.com/you/your-aoc-repo"
```

```fish
# fish: run once (remembered across sessions)
set -Ux AOC_USER_AGENT "github.com/you/your-aoc-repo"
```

`./aoc fetch` also downloads each input only once; it's saved in `inputs/` and
reused from there.

## Reinstalling the toolchain

`rm -rf .tools && ./setup.sh`.

`setup.sh` patches Open Dylan's build scripts after unpacking: they don't quote
paths, which breaks builds if the project's path contains spaces, and they don't
let executables find the release's prebuilt libraries. See
[tools-patches/README.md](tools-patches/README.md). Rerunning `setup.sh` is safe;
it applies whatever patches are missing. (Deft, the Dylan package manager, also breaks on spaces, so it isn't
used. The libraries you're likely to need come with Open Dylan anyway.)

## References

- Language: https://opendylan.org/books/drm/
- Library reference: https://opendylan.org/library-reference/
- Bundled sources (handy to grep): `.tools/opendylan/sources/`

## Branches

This repo keeps the harness separate from solutions:

- `harness`: the toolchain setup, scripts, shared library, templates and docs; no
  solutions. Start your own from this branch.
- `solutions`: `harness` plus solutions in `days/`.

Commit harness changes on `harness`, then bring them into `solutions`:

```sh
git switch harness      # untracked/uncommitted day files may need committing or stashing first
# ...edit, test, commit...
git switch solutions
git merge harness
```

Solutions are committed only on `solutions`.
