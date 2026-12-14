Module: aoc-impl
Synopsis: Shared helpers for Advent of Code solutions.

// Read the whole input file as a string.
define function read-input (path :: <string>) => (text :: <string>)
  with-open-file (stream = path, direction: #"input")
    read-to-end(stream)
  end
end function;

// A vector of lines. Declaring the element type lets the compiler infer
// that each line is a <byte-string>, so code using input-lines needs no
// type annotations to index lines[y][x] without generic dispatch.
define constant <line-vector> = limited(<vector>, of: <byte-string>);

// The input as a vector of lines, with any trailing empty line dropped.
define function input-lines (text :: <string>) => (lines :: <line-vector>)
  let lines = split(text, '\n');
  while (~empty?(lines) & empty?(last(lines)))
    lines := copy-sequence(lines, end: lines.size - 1);
  end;
  map-as(<line-vector>,
         method (line) strip(line, test: curry(\=, '\r')) end, lines)
end function;

// Blank-line separated groups, each a <line-vector>.
define function input-paragraphs (text :: <string>) => (groups :: <vector>)
  let groups = make(<stretchy-vector>);
  let current = make(<stretchy-vector>);
  local method finish-group ()
    unless (empty?(current))
      add!(groups, as(<line-vector>, current));
      current := make(<stretchy-vector>);
    end
  end;
  for (line in input-lines(text))
    if (empty?(line))
      finish-group()
    else
      add!(current, line)
    end
  end;
  finish-group();
  groups
end function;

define function split-whitespace (s :: <string>) => (words :: <sequence>)
  let words = make(<stretchy-vector>);
  let n = s.size;
  let i = 0;
  while (i < n)
    while (i < n & whitespace?(s[i])) i := i + 1 end;
    let start = i;
    while (i < n & ~whitespace?(s[i])) i := i + 1 end;
    if (i > start) add!(words, copy-sequence(s, start: start, end: i)) end;
  end;
  words
end function;

// Extract every (optionally negative) integer appearing in a string.
define function parse-ints (s :: <string>) => (ints :: <sequence>)
  let result = make(<stretchy-vector>);
  let n = s.size;
  let i = 0;
  while (i < n)
    let neg? = s[i] = '-' & i + 1 < n & decimal-digit?(s[i + 1]);
    if (neg? | decimal-digit?(s[i]))
      let start = if (neg?) i + 1 else i end;
      let j = start;
      while (j < n & decimal-digit?(s[j])) j := j + 1 end;
      let v = string-to-integer(s, start: start, end: j);
      add!(result, if (neg?) -v else v end);
      i := j;
    else
      i := i + 1;
    end
  end;
  result
end function;

// Numbers (including big integers) print in decimal; anything else via %=
// unless it is already a string.
define function answer-string (answer) => (s :: <string>)
  select (answer by instance?)
    <number> => number-to-string(answer);
    <string> => answer;
    otherwise => format-to-string("%=", answer);
  end
end function;

// Standard entry point: `dayNN [input-file [part]]`. Defaults to
// inputs/dayNN.txt; `part` (1 or 2) runs just that part.
//
// By default part1 and part2 each get the input text. With `parse:`, the
// parse function is called once on the text and whatever it returns is
// passed to both parts instead; multiple return values become multiple
// arguments:
//   run-day(1, part1, part2, parse: parse)   // parse returns values(a, b)
//   define function part1 (a, b) ... end;
define function run-day
    (day :: <integer>, part1 :: <function>, part2 :: <function>,
     #key parse :: <function> = identity) => ()
  let args = application-arguments();
  let path = if (args.size > 0)
               args[0]
             else
               format-to-string("inputs/day%s.txt",
                                integer-to-string(day, size: 2, fill: '0'))
             end;
  let only-part = if (args.size > 1) args[1] else "" end;
  let (#rest parsed) = parse(read-input(path));
  if (only-part ~= "2")
    format-out("Part 1: %s\n", answer-string(apply(part1, parsed)));
    force-out();
  end;
  if (only-part ~= "1")
    format-out("Part 2: %s\n", answer-string(apply(part2, parsed)));
    force-out();
  end;
end function;

//// Tables keyed by value: #[1, 2] and vector(1, 2) find the same entry.
//// (Plain <table> compares keys with ==, i.e. object identity.)

define open generic value-hash (key, state) => (id :: <integer>, state);

define method value-hash (key, state) => (id :: <integer>, state)
  object-hash(key, state)
end method;

define method value-hash (key :: <string>, state) => (id :: <integer>, state)
  string-hash(key, state)
end method;

define method value-hash (key :: <sequence>, state) => (id :: <integer>, state)
  sequence-hash(value-hash, key, state)
end method;

define class <equal-table> (<table>) end;

define method table-protocol (table :: <equal-table>)
 => (test :: <function>, hash :: <function>)
  values(\=, value-hash)
end method;

//// Sets keyed by value: like <object-set>, but members are compared with =
//// and hashed with value-hash, so two separate vector(1, 2)s are one member.
//// A class of your own needs = and value-hash methods to work here.

// A unique value that can't be a member, for telling "absent" from #f.
define constant $not-in-set = make(<pair>);

define class <equal-set> (<set>)
  constant slot equal-set-elements :: <equal-table> = make(<equal-table>);
end class;

define method size (set :: <equal-set>) => (size :: <integer>)
  set.equal-set-elements.size
end method;

define method empty? (set :: <equal-set>) => (empty? :: <boolean>)
  set.equal-set-elements.empty?
end method;

define method member? (object, set :: <equal-set>, #key test)
 => (member? :: <boolean>)
  // Like <object-set>, this ignores test: and always uses the set's own test.
  element(set.equal-set-elements, object, default: $not-in-set) ~== $not-in-set
end method;

define method add! (set :: <equal-set>, object) => (set :: <equal-set>)
  unless (member?(object, set))
    set.equal-set-elements[object] := object;
  end;
  set
end method;

define method remove! (set :: <equal-set>, object, #key test, count)
 => (set :: <equal-set>)
  remove-key!(set.equal-set-elements, object);
  set
end method;

define method remove-all-keys! (set :: <equal-set>)
  remove-all-keys!(set.equal-set-elements)
end method;

// A set's keys are its members, so element returns the member equal to key.
define method element (set :: <equal-set>, key, #key default = unsupplied())
 => (member)
  if (supplied?(default))
    element(set.equal-set-elements, key, default: default)
  else
    set.equal-set-elements[key]
  end
end method;

// Defined to match <object-set>: replaces the member key with object.
define method element-setter (object, set :: <equal-set>, key) => (object)
  remove!(set, key);
  add!(set, object);
  object
end method;

define method key-test (set :: <equal-set>) => (test :: <function>)
  \=
end method;

define method forward-iteration-protocol (set :: <equal-set>)
 => (initial-state :: <object>, limit :: <object>,
     next-state :: <function>, finished-state? :: <function>,
     current-key :: <function>, current-element :: <function>,
     current-element-setter :: <function>, copy-state :: <function>)
  let table = set.equal-set-elements;
  let (initial, limit, next, finished?, current-key, current-element,
       current-element-setter, copy-state)
    = forward-iteration-protocol(table);
  values(initial, limit,
         method (set, state) next(table, state) end,
         method (set, state, limit) finished?(table, state, limit) end,
         method (set, state) current-key(table, state) end,
         method (set, state) current-element(table, state) end,
         method (value, set, state)
           error("Can't change a member of a set while iterating over it.")
         end,
         method (set, state) copy-state(table, state) end)
end method;

// Lets `collecting (as <equal-set>) ... end` build one.
define method collector-protocol (class :: subclass(<equal-set>), #key)
 => (new-collector :: <equal-set>,
     add-first :: <function>, add-last :: <function>,
     add-sequence-first :: <function>, add-sequence-last :: <function>,
     collection :: <function>)
  let add-one = method (set, value) add!(set, value) end;
  let add-all = method (set, values) for (v in values) add!(set, v) end end;
  values(make(class), add-one, add-one, add-all, add-all,
         method (set) set end)
end method;

//// A binary min-heap priority queue (for Dijkstra and friends).

define class <priority-queue> (<object>)
  constant slot pq-items :: <stretchy-vector> = make(<stretchy-vector>);
end class;

define method empty? (q :: <priority-queue>) => (empty? :: <boolean>)
  empty?(q.pq-items)
end method;

define method size (q :: <priority-queue>) => (size :: <integer>)
  q.pq-items.size
end method;

// Add `value` with `priority` (smaller comes out first).
define function pq-push! (q :: <priority-queue>, priority, value) => ()
  let items = q.pq-items;
  add!(items, pair(priority, value));
  let i = items.size - 1;
  block (done)
    while (i > 0)
      let parent = floor/(i - 1, 2);
      if (head(items[i]) < head(items[parent]))
        let tmp = items[i]; items[i] := items[parent]; items[parent] := tmp;
        i := parent;
      else
        done()
      end
    end
  end
end function;

// Remove and return the entry with the smallest priority.
define function pq-pop! (q :: <priority-queue>) => (priority, value)
  let items = q.pq-items;
  let top = items[0];
  let last-item = items[items.size - 1];
  items.size := items.size - 1;
  unless (empty?(items))
    items[0] := last-item;
    let n = items.size;
    let i = 0;
    block (done)
      while (#t)
        let l = 2 * i + 1;
        let r = l + 1;
        let smallest = i;
        if (l < n & head(items[l]) < head(items[smallest])) smallest := l end;
        if (r < n & head(items[r]) < head(items[smallest])) smallest := r end;
        if (smallest = i) done() end;
        let tmp = items[i]; items[i] := items[smallest]; items[smallest] := tmp;
        i := smallest;
      end
    end
  end;
  values(head(top), tail(top))
end function;

//// inc!(x) / inc!(x, 5) / dec!(x): shorthand for x := x + 1 etc.
//// Works on any assignable place: variables, v[i], t[k], obj.slot.

define macro inc!
  { inc! (?place:expression, ?dx:expression) } => { ?place := ?place + ?dx }
  { inc! (?place:expression) } => { ?place := ?place + 1 }
end macro inc!;

define macro dec!
  { dec! (?place:expression, ?dx:expression) } => { ?place := ?place - ?dx }
  { dec! (?place:expression) } => { ?place := ?place - 1 }
end macro dec!;

//// Readable %= output for tables and sets (by default they print as just
//// "{<object-table> 1}"). These extend print-object, so they apply anywhere.

define sideways method print-object (t :: <table>, stream :: <stream>) => ()
  format(stream, "{table");
  for (v keyed-by k in t)
    format(stream, " %= => %=", k, v);
  end;
  format(stream, "}");
end method;

define sideways method print-object (s :: <object-set>, stream :: <stream>) => ()
  format(stream, "{set %=}", as(<vector>, s));
end method;

define method print-object (s :: <equal-set>, stream :: <stream>) => ()
  format(stream, "{equal-set %=}", as(<vector>, s));
end method;

define sideways method print-object (s :: <bit-set>, stream :: <stream>) => ()
  format(stream, "{bit-set %=}", as(<vector>, s));
end method;
