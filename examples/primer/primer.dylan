Module: primer

// ---- Basics
define constant $answer = 42;
define variable *verbose?* = #f;

define function add-ints (a :: <integer>, b :: <integer>) => (sum :: <integer>)
  a + b
end function;

define function greet (name, #key greeting = "Hello") => (s :: <string>)
  concatenate(greeting, ", ", name, "!")
end function;

define function divmod (a, b) => (q, r)
  floor/(a, b)
end;

define function first-negative (xs) => (found)
  block (return)
    for (x in xs)
      if (x < 0) return(x) end
    end;
    #f
  end
end;

// ---- Classes and generic functions
define class <shape> (<object>)
  constant slot name :: <string>, init-keyword: name:;
end class;

define class <circle> (<shape>)
  slot radius :: <double-float>, required-init-keyword: radius:;
end class;

define class <rect> (<shape>)
  slot width :: <integer> = 1, init-keyword: width:;
  slot height :: <integer> = 1, init-keyword: height:;
end class;

define generic area (s :: <shape>) => (a :: <number>);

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
  concatenate("rectangle: ", next-method())
end;

define method collide (a :: <circle>, b :: <rect>) "circle/rect" end;
define method collide (a :: <rect>, b :: <circle>) "rect/circle" end;
define method collide (a :: <shape>, b :: <shape>) "generic" end;

define method fib (n == 0) 0 end;
define method fib (n == 1) 1 end;
define method fib (n :: <integer>) fib(n - 1) + fib(n - 2) end;

define method initialize (r :: <rect>, #key) => ()
  next-method();
  if (r.width < 0) error("negative width %d", r.width) end;
end;

// ---- Macros
define macro swap!
  { swap!(?a:expression, ?b:expression) }
    => { let tmp = ?a; ?a := ?b; ?b := tmp; }
end macro;

define function main () => ()
  format-out("add: %d, greet: %s / %s\n", add-ints(1, 2), greet("world"), greet("you", greeting: "Hi"));
  let (q, r) = divmod(17, 5);
  format-out("divmod: %d %d; first-negative: %=\n", q, r, first-negative(#(3, -2, 5)));
  format-out("truthy 0? %s, empty list? %s\n", if (0) "yes" else "no" end, if (#()) "yes" else "no" end);

  // conditionals
  let n = 7;
  let kind = case
               n < 0 => "negative";
               n = 0 => "zero";
               otherwise => "positive";
             end;
  let word = select (n)
               1, 2, 3 => "small";
               7 => "lucky";
               otherwise => "other";
             end;
  let s2 = select ("b" by \=) "a" => 1; "b" => 2; otherwise => 3; end;
  format-out("case: %s, select: %s %d\n", kind, word, s2);
  unless (n = 0) format-out("unless works\n") end;

  // loops
  let total = 0;
  for (i from 0 below 5) total := total + i end;
  for (i from 10 to 0 by -5) format-out("%d ", i) end;
  for (x in #(1, 2, 3), i from 0) format-out("[%d]=%d ", i, x) end;
  format-out("total %d\n", total);
  let found = for (x in #[4, 8, 15], i from 0, until: x > 5) finally i end;
  format-out("first >5 at %d\n", found);
  let k = 0;
  while (k < 3) k := k + 1 end;
  until (k = 0) k := k - 1 end;
  for (x in "abc") format-out("%c", x) end;
  format-out("\n");

  // collections
  let v = vector(5, 3, 8);
  let lst = list(1, 2, 3);
  let sv = make(<stretchy-vector>);
  add!(sv, 10); add!(sv, 20);
  let arr = make(<vector>, size: 3, fill: 0);
  arr[0] := 9;
  format-out("v %= lst %= sv %= arr %=\n", v, lst, sv, arr);
  format-out("map %= choose %= reduce %d sort %= any? %s\n",
             map(method (x) x * 2 end, v),
             choose(even?, v),
             reduce(\+, 0, v),
             sort(v, test: \>),
             any?(method (x) x > 7 end, v));
  format-out("lambda %=, curry %=\n", map(curry(\*, 10), lst), map(\-, #(10, 20), #(1, 2)));
  format-out("head %d tail %= pair %= size %d last %d\n", head(lst), tail(lst), pair(0, lst), lst.size, last(lst));
  format-out("concat %= reverse %= copy %= member? %s find %=\n",
             concatenate(v, lst), reverse(v), copy-sequence(v, start: 1),
             member?(8, v), find-key(v, curry(\=, 8)));
  format-out("range %= max %d min %d\n", as(<vector>, range(from: 1, to: 5)), reduce1(max, v), apply(min, v));
  let counts = make(<table>);
  for (w in #(#"a", #"b", #"a"))
    counts[w] := element(counts, w, default: 0) + 1;
  end;
  for (c keyed-by key in counts) format-out("%s=%d ", key, c) end;
  format-out("size %d keys %=\n", counts.size, key-sequence(counts));
  let st = make(<string-table>);
  st["hello"] := 1;
  format-out("string-table %d %=\n", st["hello"], element(st, "nope", default: #f));
  remove-key!(st, "hello");
  let et = make(<equal-table>);
  et[vector(1, 2)] := "found";
  format-out("equal-table %s %d\n", et[#[1, 2]], et.size);
  let seen = make(<equal-table>);
  seen[#[0, 0]] := #t;
  format-out("seen? %s\n", element(seen, vector(0, 0), default: #f));

  // deque / BFS
  let dq = make(<deque>);
  push-last(dq, 1); push-last(dq, 2); push(dq, 0);
  format-out("deque pop %d pop-last %d left %=\n", pop(dq), pop-last(dq), dq);

  // priority queue
  let pq = make(<priority-queue>);
  pq-push!(pq, 5, "five"); pq-push!(pq, 1, "one"); pq-push!(pq, 3, "three");
  until (empty?(pq))
    let (p, val) = pq-pop!(pq);
    format-out("%d:%s ", p, val);
  end;
  format-out("\n");

  // strings & chars
  let line = "  move 3 from 1 to 2  ";
  format-out("strip %= split %= split-ws %=\n", strip(line), split("a,b,,c", ','), split-whitespace(line));
  format-out("join %= ints %= upper %= starts %s\n", join(#("a", "b"), "-"), parse-ints(line),
             uppercase("abc"), starts-with?("hello", "he"));
  format-out("s2i %d i2s %s pad %s find %= replace %s\n",
             string-to-integer("123"), integer-to-string(255, base: 16),
             integer-to-string(7, size: 3), find-substring("hello", "ll"),
             replace-substrings("a-b-c", "-", "+"));
  let c = 'a';
  format-out("char %c code %d back %c digit %d %s\n", c, as(<integer>, c), as(<character>, 66),
             as(<integer>, '7') - as(<integer>, '0'), alphabetic?(c));
  let s = copy-sequence("hello");
  s[0] := 'j';
  format-out("%s %s %= %s\n", s, as(<string>, list('o', 'k')), "hi" = "hi", "hi" == copy-sequence("hi"));
  let out = with-output-to-string (stream)
              for (i from 1 to 3) format(stream, "%d,", i) end
            end;
  format-out("built %s, format %s\n", out, format-to-string("%d-%s", 1, "x"));

  // grids
  let grid-lines = #["#..", ".#.", "..#"];
  let h = grid-lines.size;
  let w = grid-lines[0].size;
  let grid = make(<array>, dimensions: list(h, w), fill: #f);
  for (row in grid-lines, y from 0)
    for (ch in row, x from 0)
      grid[y, x] := (ch = '#');
    end
  end;
  format-out("grid %dx%d center %s dims %=\n", h, w, grid[1, 1], dimensions(grid));
  for (delta in #[#[0, 1], #[1, 0], #[0, -1], #[-1, 0]])
    let ny = 1 + delta[0];
    let nx = 1 + delta[1];
    if (ny >= 0 & ny < h & nx >= 0 & nx < w)
      format-out("%s", if (grid[ny, nx]) "#" else "." end)
    end
  end;
  format-out("\n");

  // classes
  let shapes = list(make(<circle>, name: "c", radius: 1.0d0), make(<rect>, name: "r", width: 2, height: 3));
  for (sh in shapes) format-out("%s\n", describe(sh)) end;
  format-out("collide %s %s fib %d instance? %s\n", collide(shapes[0], shapes[1]),
             collide(shapes[1], shapes[1]), fib(15), instance?(shapes[0], <shape>));
  let rr = shapes[1];
  rr.width := 10;
  format-out("width now %d area %d\n", rr.width, area(rr));

  // errors
  block ()
    make(<rect>, name: "bad", width: -1);
  exception (e :: <error>)
    format-out("caught: %s\n", condition-to-string(e));
  end;
  let r2 = block () string-to-integer("x") exception (e :: <error>) -1 end;
  format-out("bad parse -> %d\n", r2);

  // misc
  let a = 1; let b = 2;
  swap!(a, b);
  format-out("swap %d %d, bits %d %d %d %d, mod %d rem %d abs %d\n", a, b,
             logand(12, 10), logior(12, 10), logxor(12, 10), ash(1, 10),
             modulo(-7, 3), remainder(-7, 3), abs(-4));
  format-out("float %s round %d truncate %d sqrt %s\n", number-to-string(7 / 2.0), round(2.6), truncate/(7, 2), number-to-string(sqrt(2.0d0)));
  let memo = make(<table>);
  local method ways (n :: <integer>) => (w :: <integer>)
    if (n <= 1) 1
    else
      element(memo, n, default: #f)
        | (memo[n] := ways(n - 1) + ways(n - 2))
    end
  end;
  format-out("memo %d\n", ways(80));
  format-out("maxint %d\n", $maximum-integer);
end function;

// ---- Worked example: shortest path through a maze (BFS)

define constant $directions = #[#[0, 1], #[1, 0], #[0, -1], #[-1, 0]];

define function find-char (lines :: <sequence>, target :: <character>) => (pos)
  block (return)
    for (line in lines, y from 0)
      for (ch in line, x from 0)
        if (ch = target) return(vector(y, x)) end
      end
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
        end
      end
    end;
    #f    // unreachable
  end
end function;

main();
format-out("maze: %d\n", shortest-path("S.#.....\n.##.###.\n....#E..\n"));

define function extra-checks (#rest args, #key flag) => ()
  format-out("rest %= flag %=\n", args, flag);
end;

define function more () => ()
  extra-checks();
  let x = -3;
  format-out("%s\n", if (x > 0) "pos" elseif (x < 0) "neg" else "zero" end);
  format-out("logbit %s every %s gcd %d lcm %d even %s zero %s pos %s\n",
             logbit?(1, 2), every?(odd?, #(1, 3)), gcd(12, 18), lcm(4, 6), even?(4), zero?(0), positive?(1));
  do(method (v) format-out("<%d>", v) end, #(1, 2)); format-out("\n");
  format-out("split-str %= lines %= base %d 100%%\n", split("a::b", "::"), split-lines("a\nb"), string-to-integer("ff", base: 16));
  let (r, rem) = round(2.6);
  format-out("round %d %s\n", r, number-to-string(rem));
  block () format-out("try "); error("x") cleanup format-out("cleanup ") exception (e :: <error>) format-out("caught\n") end;
  let t = tabling(<string-table>, "a" => 1, "b" => 2);
  format-out("tabling %d\n", t["b"]);
  for (i from 0 below 10)
    block (continue)
      if (odd?(i)) continue() end;
      format-out("%d", i);
    end
  end;
  format-out("\n");
  block () select (5) 1 => 1; end; format-out("no error?!\n") exception (e :: <error>) format-out("select error: %s\n", condition-to-string(e)) end;
  block () let lit = "hello"; lit[0] := 'j'; format-out("literal mutated: %s\n", lit) exception (e :: <error>) format-out("literal error: %s\n", condition-to-string(e)) end;
end;
more();
define function cleanup-test () => ()
  block () format-out("A ") cleanup format-out("B ") end;
  block (k) format-out("C "); k() cleanup format-out("D ") end;
  block ()
    block () error("x") cleanup format-out("E ") end
  exception (e :: <error>) format-out("F")
  end;
  format-out("\n");
end;
cleanup-test();
define function inc-test () => ()
  let x = 1;
  inc!(x); inc!(x, 10); dec!(x);
  let v = vector(0, 0);
  inc!(v[1], 5);
  let t = make(<table>);
  t[#"a"] := 0;
  inc!(t[#"a"]);
  let y = 0;
  let r = inc!(y);
  format-out("inc: x=%d v=%= t=%d returns %d\n", x, v, t[#"a"], r);
end;
inc-test();
define function set-test () => ()
  let s = make(<object-set>);
  add!(s, 3); add!(s, 5); add!(s, 3);
  format-out("set size %d member3 %s member4 %s\n", s.size, member?(3, s), member?(4, s));
  remove!(s, 3);
  for (x in s) format-out("elt %d\n", x) end;
  let strs = make(<object-set>);
  add!(strs, "ab"); add!(strs, copy-sequence("ab"));
  format-out("string set size %d\n", strs.size);
  format-out("as vector %=\n", as(<vector>, s));
end;
set-test();
define function bit-set-test () => ()
  let a = make(<bit-set>);
  set-add!(a, 3); set-add!(a, 500); set-add!(a, 3);
  let b = make(<bit-set>);
  set-add!(b, 500); set-add!(b, 7);
  format-out("bitset size %d member %s %s\n", a.size, member?(500, a), member?(4, a));
  format-out("union %= inter %= diff %=\n", as(<vector>, set-union(a, b)),
             as(<vector>, set-intersection(a, b)), as(<vector>, set-difference(a, b)));
  set-remove!(a, 3);
  for (x in a) format-out("elt %d\n", x) end;
  format-out("add! works? ");
  block () add!(a, 9); format-out("%s\n", member?(9, a)) exception (e :: <error>) format-out("no: %s\n", condition-to-string(e)) end;
  block () set-add!(a, -1); format-out("negative ok\n") exception (e :: <error>) format-out("negative: %s\n", condition-to-string(e)) end;
end;
bit-set-test();
define function print-test () => ()
  let t = make(<table>);
  t[1] := "one"; t[2] := vector(1, 2);
  let s = make(<object-set>); add!(s, 4);
  let b = make(<bit-set>); set-add!(b, 7);
  let st = make(<string-table>); st["k"] := 1;
  format-out("table: %=\nset: %=\nbitset: %=\nstring-table: %=\n", t, s, b, st);
  format-out("keys %= values %=\n", key-sequence(t), as(<vector>, t));
end;
print-test();
define function print-test2 () => ()
  let t = make(<table>);
  let b = make(<bit-set>); set-add!(b, 7); set-add!(b, 9);
  t[1] := b; t[2] := "two";
  format-out("%=\n%=\n", b, t);
  let st = make(<string-table>); st["k"] := 1;
  format-out("%=\n", st);
end;
print-test2();
define function print-test3 () => ()
  let s = make(<object-set>); add!(s, 4); add!(s, 8);
  format-out("%=\n", s);
end;
print-test3();
define constant <count-table> = limited(<table>, of: <integer>);
define function limited-test () => ()
  let t :: <count-table> = make(<count-table>);
  t[#"a"] := 1;
  t["any key type"] := 2;
  format-out("limited ok: %=\n", t);
  block () t[#"b"] := "nope"; format-out("wrong value accepted!\n")
  exception (e :: <error>) format-out("wrong value: %s\n", condition-to-string(e)) end;
  block () make(limited(<table>, of: <integer>, key: <integer>)); format-out("key: accepted\n")
  exception (e :: <error>) format-out("key: rejected: %s\n", condition-to-string(e)) end;
end;
limited-test();
