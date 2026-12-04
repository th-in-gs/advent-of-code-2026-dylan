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

// Blank-line separated groups, each a sequence of lines.
define function input-paragraphs (text :: <string>) => (groups :: <sequence>)
  let groups = make(<stretchy-vector>);
  let current = make(<stretchy-vector>);
  for (line in input-lines(text))
    if (empty?(line))
      unless (empty?(current)) add!(groups, current) end;
      current := make(<stretchy-vector>);
    else
      add!(current, line)
    end
  end;
  unless (empty?(current)) add!(groups, current) end;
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

define sideways method print-object (s :: <bit-set>, stream :: <stream>) => ()
  format(stream, "{bit-set %=}", as(<vector>, s));
end method;
