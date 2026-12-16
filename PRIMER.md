# Dylan for C / C++ / Obj-C / Swift / Python programmers

A fast orientation for Advent of Code. Every snippet here was compiled and run
with this project's setup; most come from `examples/primer/primer.dylan`, which
you can build and poke at:

```sh
source env.sh            # or: source env.fish
dylan-compiler -build primer && _build/bin/primer
```

## The 30-second version

Dylan was designed at Apple in the early 90s, starting out as a Lisp with
Obj-C-style dynamism, then given an ALGOL-ish syntax. Think of it as **Python's
dynamism + Obj-C's runtime + C++-ish performance when you add type annotations**,
with a few Lisp habits:

| You know                         | Dylan                                                       |
| -------------------------------- | ----------------------------------------------------------- |
| `x = 1` (declare)                | `let x = 1;`                                                |
| `x = 2` (assign)                 | `x := 2;`                                                   |
| `x += 1`, `x++`, `x -= n`        | `x := x + 1`, or `inc!(x)`, `dec!(x, n)` (this project)     |
| `==` (C, Swift, Python)          | `=`                                                         |
| `===` / `is` / pointer equality  | `==`                                                        |
| `!=`, `!`, `&&`, `\|\|`          | `~=`, `~`, `&`, `\|`                                        |
| `nil` / `None` / `NULL`          | `#f` (also false)                                           |
| `true` / `false`                 | `#t` / `#f`                                                 |
| `obj.method(arg)`                | `method(obj, arg)`                                          |
| `obj.property`                   | `obj.property` (that's just `property(obj)`)                |
| `return x;`                      | last expression is the result                               |
| `{ ... }`                        | `... end`                                                   |
| `Int?` / `std::optional<int>`    | `false-or(<integer>)`                                       |
| `[NSArray arrayWithObjects:...]` | `vector(1, 2, 3)` or `#[1, 2, 3]`                           |
| `dict[k] ?? 0`                   | `element(dict, k, default: 0)`                              |
| `x % y`                          | `modulo(x, y)` (sign of y) or `remainder(x, y)` (sign of x) |
| `x / y` on ints                  | `floor/(x, y)` or `truncate/(x, y)`; there's no int `/`     |
| `x << n`, `&`, `\|`, `^`         | `ash(x, n)`, `logand`, `logior`, `logxor`                   |
| `lambda x: x * 2` / `{ $0 * 2 }` | `method (x) x * 2 end`                                      |
| `// comment`, `/* */`            | same                                                        |

## Gotchas that will bite you on day 1

### Syntax

1. **Hyphens are part of identifiers.** `a-b` is one name. Write `a - b`.
   Same for most operators: put spaces around them. `!` can be part of a
   name too, so `!empty?(xs)` isn't "not empty" but a call to an undefined
   function called `!empty?`. Dylan's "not" is `~`: `~empty?(xs)`.
2. **Semicolons separate, they don't terminate.** They're required between
   statements and between top-level definitions, *including after an `end`*:
   `if (x) foo() end; bar()`. A trailing one before `end`, `else` or
   `exception` is optional. `let` always needs one, because everything after
   it in the body is its scope. `;;` is an error. Simple habit: `;` after
   every statement and every `end`, except on a body's final expression
   when it's the value being returned (`a + b` at the end of a function).
3. **Source files start with a header ended by a blank line.** The header is
   one or more `Keyword: value` lines (`Module:` is required; `Synopsis:`,
   `Author:` etc. are optional), like email headers. Forget the blank line
   and your first line of code is read as a header: "Badly formed file
   header", and nothing compiles.
4. **Dot syntax is only for one-argument calls.** `x.f` means `f(x)`, so
   `v.size` and `p.head` are fine, but `s.add!(0)` means `add!(s)(0)`, which
   calls `add!` with one argument and then calls the result with `0`. Write
   `add!(s, 0)`.

### Values

5. **Only `#f` is false.** `0`, `""`, `#()` and empty vectors are all *true*.
   Write `if (empty?(xs))`, `if (n = 0)`, never `if (n)`.
6. **No integer `/`.** `7 / 2` is a compile-time warning and a runtime error.
   Use `floor/(7, 2)` → `3, 1` (two values!), `truncate/`, or `7 / 2.0`.
7. **Integers are 62-bit** and overflow is an *error*, not wraparound. For
   bigger numbers see "Big numbers" in the README.
8. **Don't mutate literals.** `"hello"` and `#[1, 2]` are constants. The
   language says modifying one is undefined, and Open Dylan lets you do it
   silently, like writing to a C string literal. Copy first
   (`copy-sequence("hello")`) or build with `make`/`vector`.

### The library

9. **Lots of short names are already taken.** `add`, `remove`, `size`, `first`,
   `last`, `head`, `tail`, `max`, `min`, `reverse`, `sort`, `element`, `range`...
   Defining `define function add (...)` fails with *"Attempt to define
   variable {add in dylan} owned by another library"*.
10. **Plain `<table>` compares keys by identity (`==`).** Fine for integers,
    characters and symbols (`#"foo"`), wrong for strings and vectors. Use
    `<string-table>` for string keys and this project's `<equal-table>` for
    `vector(x, y)` keys. The same goes for `<object-set>` (use this project's
    `<equal-set>` instead), and for `member?` unless you pass `test: \=`.
11. **Use the result of a `!` function.** The `!` means the function *may*
    modify its argument, not that the argument ends up holding the result.
    `add!` on a list returns a new pair and leaves your variable unchanged.
    Always write `x := add!(x, item)`, and the same for `sort!`, `reverse!`
    and `concatenate!`. The deque operations are the exception: `push`,
    `pop`, `push-last` and `pop-last` always change the deque in place and
    return the *element*, so `q := push-last(q, x)` replaces your queue
    with `x`. Just write `push-last(q, x);`.
12. **`limited` vectors are strictly typed; `limited` tables aren't checked.**
    `make(limited(<stretchy-vector>, of: <integer>))` makes a different class
    from a plain `<stretchy-vector>`: adding a string to it is an error, and a
    plain stretchy vector (including what `map` or `choose` returns) can't be
    stored in a variable or slot declared with the limited type. Make the
    limited one from the start. `limited(<table>, of: <integer>)`, by contrast,
    makes an ordinary `<object-table>` that accepts any value. Naming the type
    saves typing: `define constant <int-vector> = limited(<stretchy-vector>, of: <integer>);`
    And the limited types don't nest the way the classes do:
    `limited(<vector>, of: <node>)` means a *fixed-size* vector
    (Open Dylan turns it into `limited(<simple-vector>, of: <node>)`), so a
    `limited(<stretchy-vector>, of: <node>)` is not one. Declaring a function
    as returning the `<vector>` version and then returning a stretchy one
    gives a "Result type check can fail" warning and a type error at run
    time. Declare the stretchy type you actually return, or plain `<vector>`
    or `<sequence>`.

### The compiler

13. **"Serious warning" still produces an executable.** An undefined name becomes
    a runtime error when that line runs. Read the warnings before running.
14. **"Invalid syntax for fbody in for macro call" points at the whole body.**
    `for`, `block`, `if` and friends are macros, and when their body doesn't
    parse the compiler can only say the whole call failed to match (`fbody`,
    `abody` and so on name the macro's body). The cause is almost always a
    missing `;` at the end of a line inside the reported range, otherwise a
    missing `end` or an unbalanced bracket. If you can't spot it, comment out
    half the body with `/* */` and rebuild.
15. **Return values need names too.** `=> (n :: <integer>)`, not
    `=> (<integer>)` or `=> (false-or(<vector>))`. The return-value list is a
    parameter list, not a type annotation. Leave the name out and you get
    *"Unexpected token"* or *"Invalid syntax for key-etc in macro-case macro
    call"*, pointing at the return type.
16. **`use` a module in `define module`, not in `define library`.** A library's
    `use` lines name libraries (`io`); a module's name modules (`print`,
    `format`, `streams`). Put `use print;` in `define library` and the build
    stops with *"Project file for missing 'print'"* and an internal error,
    because it went looking for a library called `print`.
17. **"Defined but not referenced" on a `define method` means a missing
    `use`.** A method only joins an existing generic function if your module
    imports that function. Otherwise `define method` quietly creates a new,
    unrelated generic function with the same name, and nothing ever calls it.
    `print-object` needs `use print;`, and `collector-protocol` needs
    `use collectors;`. If two modules you use then both export the name, you
    get *"The origin of the name ... is ambiguous"* instead. (See "Extending
    generic functions" below.)
18. **"Not congruent with generic function" means the method doesn't fit the
    generic function's declaration.** Every method must take the same number
    of required arguments, with types inside the declared ones. So you can't
    have `point(x, y)` and `point(v)` as two methods. Use two names, or
    extend `as` for the conversion. A congruence error found at load time
    stops the program before `main` runs.
19. **Some standard generic functions are sealed.** *"This method ... cannot
    be added because the generic was defined sealed"* means you can't extend
    it at all (`truncate/`, for example, so the compiler can make number
    division fast). Write your own function or generic function instead.
20. **`generic-arithmetic-common-dylan` replaces `common-dylan`; don't add it
    alongside.** With both, every arithmetic name is ambiguous. It also gives
    you 128-bit integers, not unlimited ones (Open Dylan's `big-integers`
    library is two machine words). If those overflow too, the numbers are
    growing without bound, and you need to keep them small (for example,
    divide by a GCD) rather than use a bigger type.

## Naming conventions

```dylan
<point>          // a class (the brackets are just part of the name)
empty?           // predicate, returns a boolean
sort!            // may mutate its argument; use the result (gotcha 11)
$max-size        // constant
*verbose?*       // module-level variable
width-setter     // what `p.width := 3` calls
#"north"         // a symbol (interned; like an Obj-C selector or a Ruby :sym)
north:           // a keyword, e.g. for keyword arguments; same as #"north"
```

## Functions

```dylan
define function add-ints (a :: <integer>, b :: <integer>) => (sum :: <integer>)
  a + b                                 // no `return`: last value wins
end function;                           // `end` alone is also fine

// Types are optional: leave them off for Python-style duck typing.
define function greet (name, #key greeting = "Hello") => (s :: <string>)
  concatenate(greeting, ", ", name, "!")
end;

greet("world")                          // "Hello, world!"
greet("you", greeting: "Hi")            // keyword args, like Swift labels

// Multiple return values (like a Swift tuple, without the tuple)
define function divmod (a, b) => (q, r)
  floor/(a, b)
end;
let (q, r) = divmod(17, 5);             // 3, 2

// Early return: `block` gives you an exit function. Name it whatever you like.
define function first-negative (xs) => (found)
  block (return)
    for (x in xs)
      if (x < 0) return(x) end;
    end;
    #f
  end
end;
```

Other parameter kinds: `#rest args` (varargs, a sequence) and `#key`
with no default (it'll be `#f`). Functions are first-class values; see
"Functions as values" below.

Inner helper functions, which can see the enclosing variables:

```dylan
let memo = make(<table>);
local method ways (n :: <integer>) => (w :: <integer>)
  if (n <= 1) 1
  else
    element(memo, n, default: #f)
      | (memo[n] := ways(n - 1) + ways(n - 2))
  end
end;
ways(80)                                // 37889062373143906
```

(`a | b` returns `a` if it isn't `#f`, otherwise `b`. Like Python's `or`,
and handy for memoisation, as above.)

Incrementing: this project's `inc!(x)`, `inc!(x, 5)` and `dec!(x)` work on
any assignable place: `inc!(v[i])`, `inc!(t[k])`, `inc!(p.count)`. Two
caveats: the place is evaluated twice, so `inc!(v[next-index()])` calls
`next-index` twice; and `inc!(t[k])` fails if `k` isn't in the table yet.
For counting, use `t[k] := element(t, k, default: 0) + 1`.

## Control flow

Everything is an expression; `if`, `case`, `select` and `block` all return values.

```dylan
if (x > 0) "pos" elseif (x < 0) "neg" else "zero" end
unless (done?) keep-going() end

let kind = case                         // like a chain of else-ifs
             n < 0 => "negative";
             n = 0 => "zero";
             otherwise => "positive";
           end;

let word = select (n)                   // like switch, but no fallthrough
             1, 2, 3 => "small";
             7 => "lucky";
             otherwise => "other";
           end;

select (s by \=)                        // `by` picks the comparison
  "a" => 1;
  "b" => 2;
  otherwise => 3;
end
```

A `select` with no matching case and no `otherwise` is an error, which is
usually what you want.

### Loops

The for loop is the workhorse. It can step several things in parallel, and
stops when the first one runs out:

```dylan
for (i from 0 below 5) ... end          // 0..4      (C: for (i=0; i<5; i++))
for (i from 1 to 5) ... end             // 1..5 inclusive
for (i from 10 to 0 by -5) ... end      // 10, 5, 0
for (x in collection) ... end           // any collection, including strings
for (x in xs, i from 0) ... end         // like Python's enumerate
for (v keyed-by k in table) ... end     // iterate a table's values and keys

// `until:` / `while:` clauses, and a `finally` result
let idx = for (x in #[4, 8, 15], i from 0, until: x > 5) finally i end;  // 1

while (k < 3) k := k + 1 end
until (queue-empty?) ... end
```

To break out early, use `block (break) ... break() ... end` around the loop.
To skip to the next iteration, put `block (continue) ... end` inside it.

## Numbers

```dylan
modulo(-7, 3)      // 2  (Python's %)
remainder(-7, 3)   // -1 (C's %)
abs(-4)  max(a, b)  min(a, b)
logand(12, 10)  logior(12, 10)  logxor(12, 10)  ash(1, 10)  // & | ^ <<
logbit?(3, x)                         // is bit 3 set?
round(2.6)  floor(x)  ceiling(x)  truncate(x)   // each also returns a remainder
7 / 2.0                               // 3.5 (single float); 2.0d0 is a double
sqrt(2.0d0)  sin(x)  log(x)           // from the `transcendentals` module
gcd(a, b)  lcm(a, b)
$maximum-integer                      // 2305843009213693951 (2^61 - 1)
even?(n)  odd?(n)  zero?(n)  positive?(n)  negative?(n)
```

## Collections

```dylan
#[1, 2, 3]                        // literal vector (immutable)
vector(1, 2, 3)                   // fresh mutable vector, like a C array
make(<vector>, size: 10, fill: 0)
#(1, 2, 3), list(1, 2, 3)         // linked list: head, tail, pair(x, lst)
make(<stretchy-vector>)           // growable: std::vector / NSMutableArray / list
make(<deque>)                     // push, pop, push-last, pop-last
make(<table>)                     // hash map with identity keys (see gotcha 10)
make(<string-table>)              // string keys
make(<equal-table>)               // value keys, e.g. vector(x, y)  [this project]
make(<priority-queue>)            // min-heap  [this project]
make(<array>, dimensions: list(h, w), fill: #f)   // 2D: a[y, x]
range(from: 1, to: 5)             // lazy 1..5
```

Common operations, which mostly work on every kind of sequence:

```dylan
v[0]                 v[0] := 9            v.size            empty?(v)
sv := add!(sv, x)    // append to stretchy-vector
first(v)  last(v)    member?(8, v)        find-key(v, curry(\=, 8))   // index or #f
map(method (x) x * 2 end, v)              // returns same kind of collection
map(\-, #(10, 20), #(1, 2))               // multiple sequences: #(9, 18)
choose(even?, v)                          // filter
reduce(\+, 0, v)    reduce1(max, v)       // fold
any?(pred, v)       every?(pred, v)       do(f, v)    // do = for side effects
sort(v)  sort(v, test: \>)  v := sort!(v)
reverse(v)  concatenate(a, b)  copy-sequence(v, start: 1, end: 3)
as(<vector>, some-list)                   // convert between collection types
apply(min, v)                             // spread a sequence as arguments
```

`split` returns a **list**, so `split(line, ' ')[3]` walks the list. That's
fine for a few tokens. `subsequence(v, start: 2)` (module `subseq` in
`collection-extensions`) is a view that doesn't copy, but only views of vectors
and strings can be indexed. A view of a list fails with *"No applicable method
... element"*, so use `as(<vector>, split(...))` first, or `copy-sequence`.

Argument order: the collection usually comes first, as in `add!(c, x)`,
`remove!(c, x)`, `element(c, key)`, `position(c, x)` and `find-key(c, pred)`.
There are two exceptions, both inherited from Lisp. Functions that take a
function put it first (`map`, `do`, `choose`, `reduce`, `any?`, `every?`), and
`member?(x, c)` puts the item first. If you get it wrong, the compiler warns
"Invalid type for argument" and shows the expected signature.

Tables:

```dylan
let counts = make(<table>);
for (w in words)
  counts[w] := element(counts, w, default: 0) + 1;
end;
counts[#"a"]                     // error if missing; use element(..., default:)
remove-key!(counts, #"a");
key-sequence(counts)
for (n keyed-by word in counts) format-out("%s=%d\n", word, n) end;
```

`tabling` (from `table-extensions`) builds a table inline. Give it the class,
because without one you get a plain `<table>`, which compares keys by identity:

```dylan
tabling(<string-table>, "a" => 1, "b" => 2)
```

There's no filter for tables (`choose` only takes sequences). To remove
entries, loop over a copy of the keys:
`for (k in key-sequence(t)) if (t[k] = 0) remove-key!(t, k) end end`.

Sets: `make(<object-set>)` with `add!`, `member?`, `remove!`, `size` and
`for (x in s)`. It needs `use set;` in your module (new days have it). It
compares by identity (gotcha 10), so for strings or `vector(x, y)` members use
this project's `<equal-set>`, which compares with `=`. It works the same way,
and `collecting (as <equal-set>)` builds one:

```dylan
let seen = make(<equal-set>);
add!(seen, vector(0, 0));
member?(vector(0, 0), seen)                  // #t
```

Members of your own classes also need `=` and `value-hash` methods (see
"Extending generic functions" below).

## Functions as values

`method (args) ... end` is an inline function (a closure), and `\op` turns
an operator into a function value:

```dylan
// sort's test: is a strict "comes before" function. There's no key:, so
// compare the keys in the test. Add stable: #t to keep ties in order.
sort(words, test: method (a, b) a.size < b.size end)   // shortest first
sort(pairs, test: method (a, b) a[1] > b[1] end)       // by 2nd element, descending

map(curry(\+, 10), #(1, 2))            // #(11, 12): curry fixes the first args
map(rcurry(\-, 1), #(1, 2))            // #(0, 1): rcurry fixes the last args
compose(abs, \-)(3, 10)                // 7: abs(3 - 10)
choose(complement(even?), xs)          // the odd ones
choose(conjoin(positive?, even?), xs)  // both tests; disjoin = either
always(0)                              // ignores its arguments, returns 0
reduce(method (total, w) total + w.size end, 0, words)

define function adder (n) => (f :: <function>)
  method (x) x + n end                 // returns a closure over n
end;
let add3 = adder(3);
add3(4)                                // 7: call it like any function
```

## Strings and characters

A string is a mutable sequence of characters, so all the collection functions
work on it.

```dylan
'a'                                   // a <character>; "a" is a string
as(<integer>, 'a')   as(<character>, 66)   // 97, 'B'
as(<integer>, c) - as(<integer>, '0')      // digit value
alphabetic?(c)  decimal-digit?(c)  whitespace?(c)
uppercase("abc")  lowercase(s)

strip("  hi  ")                       // "hi"
split("a,b,,c", ',')                  // #("a", "b", "", "c"); separator can be a string
split-lines(text)                     // [this project's input-lines is usually nicer]
join(#("a", "b"), "-")                // "a-b"
concatenate("ab", "cd")
starts-with?(s, "he")  ends-with?(s, "lo")
find-substring("hello", "ll")         // 2, or #f
replace-substrings("a-b-c", "-", "+") // "a+b+c"
string-to-integer("123")              // also "-42", " 42", "42abc" (stops at non-digit)
string-to-integer("abc", default: -1) // no digits at all is an error unless default:
string-to-integer("ff", base: 16)     // 255
let (n, next) = string-to-integer("x=17,y=3", start: 2)   // 17, 4: index where it stopped
integer-to-string(255, base: 16)      // "FF"
integer-to-string(7, size: 3)         // "007"
number-to-string(3.5)

"hi" = "hi"                           // #t: value comparison
```

Building strings:

```dylan
format-to-string("%d-%s", 1, "x")     // like sprintf
with-output-to-string (stream)        // like NSMutableString / io.StringIO
  for (i from 1 to 3) format(stream, "%d,", i) end;
end
```

`format` directives: `%d` integer, `%s` string or anything printable, `%c` character,
`%=` debug representation (like Python's `repr` or Swift's `debugPrint`),
`%%` a literal percent sign.

## Printing and debugging

```dylan
format-out("Part 1: %d\n", n);       // printf to stdout
format-out("%=\n", any-value);       // debug-print anything: #[1, 2], {deque of 1}...
force-out();                         // flush
```

Out of the box, tables and sets print as an opaque `{<object-table> 1}`.
The `aoc` library adds `print-object` methods so they show their contents,
e.g. `{table 1 => {bit-set #[7, 9]} 2 => "two"}`. To do the same for your
own classes, define `print-object (x :: <your-class>, stream :: <stream>)`
and write to `stream` with `format` (needs `use print;`, which the day
template already has).

`format-err` is `format-out` for stderr, and it's already imported, so you
can log without touching the answer lines on stdout:

```dylan
format-err("step %d: pos=%= queue=%=\n", i, pos, queue);
```

`./aoc run 3 2>/dev/null` then hides the logging (along with the timing).

**Both streams are buffered**, even in a terminal, and an unhandled error
throws away whatever hasn't been written yet. Output from `run-day` is
flushed for you, but if you're logging to find a crash, call `force-err()`
(or `force-out()` for stdout) after each message, or you'll see the error
and none of the logging that led up to it. Because the two streams are
buffered separately, stdout and stderr lines can also come out in a
different order from the one they were written in.

To switch logging on and off without deleting it, guard it with a flag:

```dylan
define variable *debug?* = #f;
...
if (*debug?*) format-err("visiting %=\n", state); force-err() end;
```

`assert(x > 0, "x was %d", x)` stops with your message if the condition is
false. For a file:line backtrace of where an error happened, use
`./aoc debug <day>`. (`debug-message` from `common-dylan` sounds useful, but
it printed nothing at all when I tried it in a normal run.)

## Errors

```dylan
error("bad thing: %d", n);                  // throw (format-style message)

block ()
  risky();
exception (e :: <error>)                    // catch
  format-out("caught: %s\n", condition-to-string(e));
end;

let n = block () string-to-integer(s) exception (e :: <error>) -1 end;
```

`block` also takes a `cleanup` clause, which works like `finally` and goes
*before* any `exception` clauses. (In my tests, `cleanup` didn't run in a block
that also had an `exception` clause, so put them in separate nested blocks.)

## Libraries and modules

The two-level system is the main extra ceremony compared with Python or Swift:

- A **library** is the unit of compilation, like a framework or package. It's
  described by a `.lid` file and declared in `library.dylan` with `use other-library;`.
- A **module** is a namespace inside a library. `use some-module;` imports its
  names, like `import` or `using namespace`.

So you need *both* the library and the module. That's why `library.dylan` in
each day lists `use io;` (the library) *and* `use format-out;` (a module
inside it). "Reference to undefined binding" for something that exists
usually means a missing module `use`. To find where a name comes from, grep
`.tools/opendylan/sources/`.

What the day template imports for you:

| Module                 | Gives you                                                                  |
| ---------------------- | -------------------------------------------------------------------------- |
| `common-dylan`         | the language, collections, numbers and functional tools                    |
| `format`, `format-out` | `format-to-string`, `format-out`                                           |
| `streams`              | `with-output-to-string`, `read-line`, ...                                  |
| `transcendentals`      | `sqrt`, `sin`, `exp`, `log`, ...                                           |
| `strings`              | `strip`, `starts-with?`, `find-substring`, `uppercase`, ...                |
| `table-extensions`     | `<string-table>`, `tabling(...)` literal macro, hashing helpers            |
| `set`                  | `<object-set>`                                                             |
| `collectors`           | `collecting`, `collect` (see below)                                        |
| `collection-utilities` | `key-exists?`, ...                                                         |
| `print`                | `print-object`, so you can define it for your own classes                  |
| `aoc`                  | this project's helpers (`input-lines`, `parse-ints`, `<equal-table>`, ...) |

`collecting () ... collect(x) ... end` builds a list (or, with
`collecting (as <vector>)`, another collection type) as you loop. `collect`
takes just the value, and it can collect into lists, stretchy vectors and
deques, but not sets (see "Extending generic functions" for how to add that).

Days created before these last three were added to the template need the
`use` lines added by hand (and `use collection-extensions;` in the library
for `collection-utilities`).

Others that are worth knowing about:

- `regular-expressions`: `compile-regex`, `regex-search`, `match-group`, ...
  Add `use regular-expressions;` to both library and module.
- `collection-extensions`: the template already uses this library for
  `collection-utilities`. Its other modules: `sequence-utilities` has
  `foldl`/`foldr`, `take`/`drop`, `partition`, `find`, `index`, `push!`/`pop!`
  and other list helpers, and `heap` has `<heap>`. Add the modules you want
  (e.g. `use sequence-utilities;`) to your module.
- `big-integers` / `generic-arithmetic`: see README.

`regular-expressions` and `collection-extensions` don't come prebuilt, so
the first build that uses one compiles it from the release's source (and
again after `./aoc clean`). To make another library from
`.tools/opendylan/sources/` available the same way, add a file
`registry/generic/<library>` holding one line,
`abstract://dylan/.tools/opendylan/sources/<path>/<library>.lid`. The release's
own `sources/registry/generic/<library>` shows the path. The project ignores
the release registry on purpose (see `tools-patches/README.md`), so a library
that is neither prebuilt nor listed in `registry/` gives errors like "Project
file for missing 'foo'" or "File foo.mkf does not exist".

## Classes and generic functions (the bit that's actually different)

Classes have **slots** (fields) and no methods inside them.

```dylan
define class <shape> (<object>)                  // superclass list
  constant slot name :: <string>, init-keyword: name:;
end class;

define class <circle> (<shape>)
  slot radius :: <double-float>, required-init-keyword: radius:;
end class;

define class <rect> (<shape>)
  slot width :: <integer> = 1, init-keyword: width:;    // default value
  slot height :: <integer> = 1, init-keyword: height:;
end class;

let c = make(<circle>, name: "c", radius: 1.0d0);     // like [[X alloc] initWith...]
c.radius                     // getter: radius(c)
c.radius := 2.0d0;           // setter: radius-setter(2.0d0, c)
instance?(c, <shape>)        // isKindOfClass: / isinstance / `is`
```

Behaviour lives in **generic functions**, sets of methods that the runtime
chooses between by the classes of the arguments:

```dylan
define generic area (s :: <shape>) => (a :: <number>);   // optional declaration

define method area (c :: <circle>) => (a :: <number>)
  3.14159d0 * c.radius * c.radius
end;

define method area (r :: <rect>) => (a :: <number>)
  r.width * r.height
end;

define method describe (s :: <shape>) => (d :: <string>)
  format-to-string("%s with area %s", s.name, number-to-string(area(s)))
end;

define method describe (r :: <rect>) => (d :: <string>)
  concatenate("rectangle: ", next-method())     // next-method() = [super ...]
end;
```

Compared with what you know:

- It's like C++ virtual functions or Obj-C messages, except that **every
  argument's class counts**, not just the receiver's (multiple dispatch):

  ```dylan
  define method collide (a :: <circle>, b :: <rect>) "circle/rect" end;
  define method collide (a :: <rect>, b :: <circle>) "rect/circle" end;
  define method collide (a :: <shape>, b :: <shape>) "generic" end;
  ```

- Methods aren't tied to the class's file or library, so you can add methods for
  `<integer>` or `<string>` to most generic functions. It works much like a
  Swift extension or an Obj-C category. The exceptions are sealed generic
  functions (see below).
- You can dispatch on a specific *value* with `==` (a singleton), which
  makes recurrences read like the maths:

  ```dylan
  define method fib (n == 0) 0 end;
  define method fib (n == 1) 1 end;
  define method fib (n :: <integer>) fib(n - 1) + fib(n - 2) end;
  ```

- Constructors: `make` allocates and fills slots from keywords, then calls
  `initialize`, which you can extend (the equivalent of `init`/`__init__`):

  ```dylan
  define method initialize (r :: <rect>, #key) => ()
    next-method();
    if (r.width < 0) error("negative width %d", r.width) end;
  end;
  ```

For AoC you often don't need classes at all. Vectors and tables go a long way.

### Function or method?

- **`define function`**: one implementation, no dispatch. Use it for
  ordinary helpers (`parse`, `solve`, `point(x, y)`).
- **`define method`**: one case of a generic function, chosen by argument
  types. Use it when there will be a version per type, or when you're adding to
  an operation that already exists (`print-object`, `=`, `*`, `as`). If no
  generic function by that name is visible, `define method` creates one.

A quick test: "will there be a second version for another type, or am I
adding to an existing operation?" If so, use a method. Otherwise, use a
function.

### Extending generic functions

Many standard operations are open generic functions that are meant to be
extended for your own classes:

```dylan
define class <point> (<object>)
  constant slot x :: <integer>, required-init-keyword: x:;
  constant slot y :: <integer>, required-init-keyword: y:;
end class;

define method print-object (p :: <point>, stream :: <stream>) => ()   // needs `use print;`
  format(stream, "(%d, %d)", p.x, p.y)
end method;

define method \= (a :: <point>, b :: <point>) => (equal? :: <boolean>)
  a.x = b.x & a.y = b.y
end method;

define method \+ (a :: <point>, b :: <point>) => (sum :: <point>)
  make(<point>, x: a.x + b.x, y: a.y + b.y)
end method;

define method as (class == <point>, v :: <sequence>) => (p :: <point>)
  make(<point>, x: v[0], y: v[1])                // as(<point>, #[1, 2])
end method;
```

Things to know:

- **For your own classes, `=` means `==` until you define it.** Two
  separately made points with the same coordinates aren't `=`, and don't
  match as `<equal-table>` keys or `<equal-set>` members. To use them there,
  also add a `value-hash` method that hashes the same fields `=` compares. It
  takes and returns a `state` argument; just pass it through.
- **The module must import the generic function** (gotcha 17), and the method
  must fit its declaration (gotcha 18).
- **Watch for parameter names hiding functions.** A parameter called `point`
  hides your `point` function inside the method body, so `point(...)` tries
  to call the parameter. Short names like `p`, `a` and `b` avoid this.
- **Methods are global within a program.** Modules control which *names* you
  can see, not which methods run. Extending someone else's generic function
  on someone else's class (say, `*` for `<integer>` and `<sequence>`) gets
  the warning *"visible to sibling libraries because its argument types are
  all based on imported classes"*. It's harmless in a single-day program, and
  putting such methods in `days/toolbox/` means you only see the warning when
  toolbox is rebuilt. A method on your own class doesn't trigger it. Don't
  `export` a method on an existing generic function; it's already visible
  wherever the generic function is.
- **Protocols can be extended too.** For example, `collecting (as T)` calls
  the open generic function `collector-protocol(T)`, so a method on
  `subclass(<set>)` that returns a new set and `add!` lets you collect into
  sets.

## Macros (briefly)

Dylan has hygienic, pattern-based macros. Most of the language (`for`,
`if`, `define class`...) is built from them. You won't need them for AoC,
but a small one can save some typing:

```dylan
define macro swap!
  { swap!(?a:expression, ?b:expression) }
    => { let tmp = ?a; ?a := ?b; ?b := tmp; }
end macro;
```

## A complete worked example: BFS on a grid

```dylan
define constant $directions = #[#[0, 1], #[1, 0], #[0, -1], #[-1, 0]];

define function find-char (lines :: <sequence>, target :: <character>) => (pos)
  block (return)
    for (line in lines, y from 0)
      for (ch in line, x from 0)
        if (ch = target) return(vector(y, x)) end;
      end;
    end;
    error("no %c in grid", target)
  end
end function;

define function shortest-path (text :: <string>) => (steps :: false-or(<integer>))
  let lines = input-lines(text);
  let start = find-char(lines, 'S');
  let goal = find-char(lines, 'E');
  let dist = make(<equal-table>);
  let queue = make(<deque>);
  dist[start] := 0;
  push-last(queue, start);
  block (return)
    until (empty?(queue))
      let pos = pop(queue);
      if (pos = goal) return(dist[pos]) end;
      for (d in $directions)
        let y = pos[0] + d[0];
        let x = pos[1] + d[1];
        let next = vector(y, x);
        if (y >= 0 & y < lines.size & x >= 0 & x < lines[y].size
              & lines[y][x] ~= '#'
              & ~element(dist, next, default: #f))
          dist[next] := dist[pos] + 1;
          push-last(queue, next);
        end;
      end;
    end;
    #f    // unreachable
  end
end function;
```

For Dijkstra, swap the deque for `<priority-queue>`:
`pq-push!(q, cost, state)` and `let (cost, state) = pq-pop!(q);`.

## Further reading

The opendylan.org certificate had expired when this was written; the sources
are on GitHub.

- Cheat sheets: <https://github.com/dylan-lang/website/tree/master/source/documentation/cheatsheets>
- *An Introduction to Dylan* (aimed at C++ programmers):
  <https://github.com/dylan-lang/opendylan/tree/master/documentation/intro-dylan>
- *Dylan Programming* (book): <https://github.com/dylan-lang/dylan-programming-book>
- Dylan Reference Manual: <https://opendylan.org/books/drm/>
- Library sources, the ultimate reference: `.tools/opendylan/sources/`
