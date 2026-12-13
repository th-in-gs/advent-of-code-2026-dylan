Module: day09
Synopsis: Advent of Code 2026, day 9.

define class <pcb> (<object>)
  constant slot pcb-lines :: <line-vector>, required-init-keyword: lines:;
  slot full-loop-length :: <integer> = 0;
end class;

define method initialize (pcb :: <pcb>, #key) => ()
  next-method();
  pcb.full-loop-length := pcb.width * pcb.height - trace-count(pcb, '#');
end method;

define constant $up = 1;
define constant $right = 2;
define constant $down = 4;
define constant $left = 8;
define constant $set? = 16;
define constant $block = 32;

define constant $mask-for-glyph = tabling(
  '|' => logior($up, $down, $set?),
  '-' => logior($left, $right, $set?),
  'L' => logior($up, $right, $set?),
  'J' => logior($up, $left, $set?),
  '7' => logior($down, $left, $set?),
  'F' => logior($down, $right, $set?),
  '#' => logior($block, $set?),
  '.' => 0,
);

define constant $print-time-for-glyph = tabling(
  '|' => 2,
  '-' => 3,
  'F' => 5,
  '7' => 7,
  'L' => 11,
  'J' => 13,
  '.' => 0,
  '#' => 0
);

define inline function has? (mask :: <integer>, flags :: <integer>) => (has? :: <boolean>)
  logand(mask, flags) = flags
end function;

define inline function blocked? (mask :: <integer>, direction :: <integer>) => (blocked? :: <boolean>)
  has?(mask, $set?) & ~has?(mask, direction)
end function;

define inline method width (pcb :: <pcb>) => (pcb-width :: <integer>)
  pcb.pcb-lines[0].size
end method;

define inline method height (pcb :: <pcb>) => (pcb-height :: <integer>)
  pcb.pcb-lines.size
end method;

define inline method trace-count (pcb :: <pcb>, trace :: <character>) => (count :: <integer>)
  reduce(method (total, line) total + size(choose(curry(\=, trace), line)) end, 0, pcb.pcb-lines)
end method;

define function trace-at-point (pcb :: <pcb>, coordinate :: <point>) => (trace :: <character>)
  if (coordinate.x < 0 | coordinate.x >= pcb.width |
      coordinate.y < 0 | coordinate.y >= pcb.height)
    '#'
  else
    pcb.pcb-lines[coordinate.y][coordinate.x]
  end if
end function;

define function trace-at-point-setter (new-trace :: <character>, pcb :: <pcb>, coordinate :: <point>) => (new-trace :: <character>)
  pcb.pcb-lines[coordinate.y][coordinate.x] := new-trace
end function;

define function debug-log-pcb (pcb :: <pcb>) => ()
  when-debugging
    for (y :: <integer> from 0 below pcb.height)
      for (x :: <integer> from 0 below pcb.width)
        debug-log("%c", trace-at-point(pcb, point(x, y)));
      end for;
      debug-log("\n");
    end for;
  end when-debugging;
end function;

define function print-time-for-point (pcb :: <pcb>, coordinate :: <point>) => (microseconds :: <integer>)
  let y-position-factor = coordinate.y * 1;
  let x-position-factor = coordinate.x * 1000;

  $print-time-for-glyph[trace-at-point(pcb, coordinate)] * (1 + x-position-factor + y-position-factor)
end function;

define function print-time (pcb :: <pcb>) => (microseconds :: <integer>)
  reduce(\+, 0,
         map(method (y)
               reduce(\+, 0,
                      map(method (x) print-time-for-point(pcb, point(x, y)) end,
                          key-sequence(pcb.pcb-lines[y])))
             end,
             key-sequence(pcb.pcb-lines)))
end function;

define function trace-potentially-appropriate-for-point (pcb :: <pcb>, coordinate :: <point>) => (traces :: <set>)
  local method fits?
            (potential-trace-mask :: <integer>, direction :: <integer>,
             neighbour-mask :: <integer>, toward-this-point :: <integer>)
         => (fits? :: <boolean>)
    if (has?(potential-trace-mask, direction))
      ~blocked?(neighbour-mask, toward-this-point)
    else
      ~has?(neighbour-mask, toward-this-point)
    end if
  end method;

  let top-trace-mask = $mask-for-glyph[trace-at-point(pcb, coordinate + point(0, -1))];
  let right-trace-mask = $mask-for-glyph[trace-at-point(pcb, coordinate + point(1, 0))];
  let bottom-trace-mask = $mask-for-glyph[trace-at-point(pcb, coordinate + point(0, 1))];
  let left-trace-mask = $mask-for-glyph[trace-at-point(pcb, coordinate + point(-1, 0))];

  collecting (as <equal-set>)
    for (potential-trace in #['|', '-', 'F', '7', 'L', 'J'])
      let potential-trace-mask = $mask-for-glyph[potential-trace];
      if (fits?(potential-trace-mask, $up, top-trace-mask, $down) &
          fits?(potential-trace-mask, $right, right-trace-mask, $left) &
          fits?(potential-trace-mask, $down, bottom-trace-mask, $up) &
          fits?(potential-trace-mask, $left, left-trace-mask, $right))
        collect(potential-trace);
      end if;
    end for;
  end collecting
end function;

define function traces-possible-at-point (pcb :: <pcb>, coordinate :: <point>)
 => (traces :: <set>)
  collecting (as <equal-set>)
    for (trace in trace-potentially-appropriate-for-point(pcb, coordinate))
      trace-at-point(pcb, coordinate) := trace;
      let closed-length = loop-length(pcb, coordinate);
      trace-at-point(pcb, coordinate) := '.';

      unless (closed-length & closed-length < pcb.full-loop-length)
        collect(trace);
      end unless;
    end for;
  end collecting
end function;

define function fill-unambiguous-trace-at-point! (pcb :: <pcb>, coordinate :: <point>)
 => (filled :: <boolean>, contradiction :: <boolean>)
  if (trace-at-point(pcb, coordinate) ~= '.')
    values(#f, #f)
  else
    let possible-traces = traces-possible-at-point(pcb, coordinate);
    if (possible-traces.size = 1)
      trace-at-point(pcb, coordinate) := any?(identity, possible-traces);
      values(#t, #f)
    elseif (possible-traces.empty?)
      values(#f, #t)
    else
      values(#f, #f)
    end if
  end if
end function;

define function fill-unambiguous-traces-from-point! (pcb :: <pcb>, coordinate :: <point>)
 => (changed-points :: <equal-set>, contradiction :: <boolean>)
  let changed-points = make(<equal-set>);

  local method add-surrounding-points! (to-fill :: <equal-set>, coordinate :: <point>)
         => (to-fill :: <equal-set>)
    local method add-if-empty! (new-point :: <point>) => ()
      if (trace-at-point(pcb, new-point) = '.')
        add!(to-fill, new-point);
      end if;
    end method;

    // trace-at-point reads off-board points as '#', so they're never added.
    add-if-empty!(point(coordinate.x - 1, coordinate.y));
    add-if-empty!(point(coordinate.x, coordinate.y - 1));
    add-if-empty!(point(coordinate.x + 1, coordinate.y));
    add-if-empty!(point(coordinate.x, coordinate.y + 1));
    to-fill
  end method;

  local method fill-step! (to-fill :: <equal-set>)
         => (filled :: <boolean>, contradiction :: <boolean>)
    if (to-fill.empty?)
      values(#t, #f)
    else
      let coordinate :: <point> = any?(identity, to-fill);
      remove!(to-fill, coordinate);

      let (filled, contradiction) = fill-unambiguous-trace-at-point!(pcb, coordinate);
      if (~contradiction)
        if (filled)
          add!(changed-points, coordinate);
          add-surrounding-points!(to-fill, coordinate);
        end if;
        let (rest-filled, rest-contradiction) = fill-step!(to-fill);
        filled := rest-filled;
        contradiction := rest-contradiction;
      end if;

      values(filled, contradiction)
    end if
  end method;

  let (filled, contradiction) = fill-step!(add-surrounding-points!(make(<equal-set>), coordinate));
  values(changed-points, contradiction)
end function;

define function fill-unambiguous-traces! (pcb :: <pcb>)
 => (points-changed :: <set>, contradiction :: <boolean>)
  let contradiction = #f;

  let changed-points = collecting (as <equal-set>)
    block (break)
      let changed = #t;
      while (changed)
        changed := #f;
        for (y :: <integer> from 0 below pcb.height)
          for (x :: <integer> from 0 below pcb.width)
            let coordinate = point(x, y);
            let (filled?, contradiction?) = fill-unambiguous-trace-at-point!(pcb, coordinate);
            if (filled?)
              collect(coordinate);
              changed := #t;
            end if;
            if (contradiction?)
              contradiction := #t;
              break();
            end if;
          end for;
        end for;
      end while;
    end block;
  end collecting;

  values(changed-points, contradiction)
end function;

define function fill-by-trying-traces! (pcb :: <pcb>)
 => (no-contradiction :: <boolean>)

  // Would this trace, placed at this coordinate, lead to a contradiction
  // later?
  local method leads-to-contradiction?
            (coordinate :: <point>, trace :: <character>)
         => (contradiction? :: <boolean>)
    trace-at-point(pcb, coordinate) := trace;
    
    // Check for a contradiction.
    let (changed-points, contradiction) =
      fill-unambiguous-traces-from-point!(pcb, coordinate);
    
    // Put the board back the way it was when we got it.
    for (changed-point in changed-points)
      trace-at-point(pcb, changed-point) := '.';
    end for;
    trace-at-point(pcb, coordinate) := '.';
    
    contradiction
  end method;

  let filled? = #t;
  let contradiction? = #f;
  while (filled? & ~contradiction?)
    filled? := #f;
    for (y :: <integer> from 0 below pcb.height, until: contradiction?)
      for (x :: <integer> from 0 below pcb.width, until: contradiction?)
        let coordinate = point(x, y);
        if (trace-at-point(pcb, coordinate) = '.')
          
          let potential-traces = collecting (as <equal-set>)
            for (trace in traces-possible-at-point(pcb, coordinate))
              unless (leads-to-contradiction?(coordinate, trace))
                collect(trace);
              end unless;
            end for;
          end collecting;

          select (potential-traces.size)
            0 =>
              contradiction? := #t;
            1 =>
              // We know this doesn't lead to contradiction because
              // we already tested it.
              trace-at-point(pcb, coordinate) := any?(identity, potential-traces);
              fill-unambiguous-traces-from-point!(pcb, coordinate);
              filled? := #t;
            otherwise =>
          end select;
        end if;
      end for;
    end for;
  end while;
  
  ~contradiction?
end function;

define function loop-length (pcb :: <pcb>, start-coordinate :: <point>)
 => (loop-length :: false-or(<integer>))
  local method point-towards
            (coordinate :: <point>, direction :: <integer>)
         => (next-coordinate :: <point>)
    select (direction)
      $up => point(coordinate.x, coordinate.y - 1);
      $down => point(coordinate.x, coordinate.y + 1);
      $left => point(coordinate.x - 1, coordinate.y);
      $right => point(coordinate.x + 1, coordinate.y);
    end select
  end method;

  // Leave through any one of the start trace's openings.
  let start-mask = $mask-for-glyph[trace-at-point(pcb, start-coordinate)];
  // (#f for '.' and '#', which have no openings.)
  let direction
    = any?(method (direction) has?(start-mask, direction) & direction end,
           vector($up, $right, $down, $left));

  // Walk round with a loop rather than recursion: a loop can be thousands of
  // cells long, and this is often called from deep inside a search.
  block (return)
    unless (direction)
      return(#f);
    end unless;
    let coordinate = point-towards(start-coordinate, direction);
    let visited-count = 1;      // The start cell counts as visited.
    while (coordinate ~= start-coordinate)
      direction
        := select (trace-at-point(pcb, coordinate))
             '|' => if (direction == $down) $down else $up end if;
             '-' => if (direction == $left) $left else $right end if;
             'F' => if (direction == $left) $down else $right end if;
             '7' => if (direction == $right) $down else $left end if;
             'L' => if (direction == $down) $right else $up end if;
             'J' => if (direction == $down) $left else $up end if;
             otherwise => return(#f);
           end select;
      coordinate := point-towards(coordinate, direction);
      visited-count := visited-count + 1;
    end while;
    visited-count
  end block
end function;

define function loop-test (pcb :: <pcb>) => (one-loop :: <boolean>)
  local method start-point () => (start-point :: false-or(<point>))
    block (return)
      for (y :: <integer> from 0 below pcb.height)
        for (x :: <integer> from 0 below pcb.width)
          let potential-point = point(x, y);
          if (trace-at-point(pcb, potential-point) = 'F')
            return(potential-point);
          end if;
        end for;
      end for;
      #f
    end block
  end method;

  let start = start-point();
  if (start)
    loop-length(pcb, start) = pcb.full-loop-length
  else
    #f
  end if
end function;

define function part1 (text :: <string>) => (answer)
  let pcb = make(<pcb>, lines: input-lines(text));
  debug-log-pcb(pcb);
  debug-log("\n");

  fill-unambiguous-traces!(pcb);

  debug-log-pcb(pcb);
  debug-log("\n");
  print-time(pcb)
end function;

define function part2 (text :: <string>) => (answer)
  let pcb = make(<pcb>, lines: input-lines(text));
  debug-log-pcb(pcb);
  debug-log("\n");

  unless (fill-by-trying-traces!(pcb) & loop-test(pcb))
    debug-log("Unsolved!");
  end unless;

  debug-log-pcb(pcb);
  debug-log("\n");
  
  print-time(pcb)
end function;

run-day(9, part1, part2);
