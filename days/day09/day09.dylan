Module: day09
Synopsis: Advent of Code 2026, day 9.

define constant <pcb> = <line-vector>;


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
end;

define inline function with (mask :: <integer>, flags :: <integer>) => (mask :: <integer>)
  logior(mask, flags)
end;
with;

define inline method width (pcb :: <pcb>) => (pcb-width :: <integer>)
  pcb[0].size
end method;

define inline method height (pcb :: <pcb>) => (pcb-width :: <integer>)
  pcb.size
end method;

define function trace-at-point (pcb :: <pcb>, coordinate :: <point>) => (trace :: <character>)
  let pcb-width = width(pcb);
  let pcb-height = height(pcb);
  
  if(coordinate.x < 0 | coordinate.x >= pcb-width |
      coordinate.y < 0 | coordinate.y >= pcb-height)
    '#'
  else
    pcb[coordinate.y][coordinate.x]
  end if
end function;

define function trace-at-point-setter (new-trace :: <character>, pcb :: <pcb>, coordinate :: <point>) => (new-trace :: <character>)
  pcb[coordinate.y][coordinate.x] := new-trace
end function;

define function trace-appropriate-for-point (pcb :: <pcb>, coordinate :: <point>) => (trace :: <character>)
  let trace = trace-at-point(pcb, coordinate);
  
  if (trace = '.')
    let top-trace = trace-at-point(pcb, coordinate + point(0, -1));
    let top-trace-mask = $mask-for-glyph[top-trace];
    let right-trace = trace-at-point(pcb, coordinate + point(1, 0));
    let right-trace-mask = $mask-for-glyph[right-trace];
    let bottom-trace = trace-at-point(pcb, coordinate + point(0, 1));
    let bottom-trace-mask = $mask-for-glyph[bottom-trace];
    let left-trace = trace-at-point(pcb, coordinate + point(-1, 0));
    let left-trace-mask = $mask-for-glyph[left-trace];

    if (has?(top-trace-mask, $down))
      if (has?(bottom-trace-mask, $up))
        trace := '|';
      elseif (has?(left-trace-mask, $right))
        trace := 'J';
      elseif (has?(right-trace-mask, $left))
        trace := 'L';
      end if;
    elseif (has?(bottom-trace-mask, $up))
      if (has?(left-trace-mask, $right))
        trace := '7';
      elseif (has?(right-trace-mask, $left))
        trace := 'F';
      end if;
    elseif (has?(left-trace-mask, $right))
      if (has?(right-trace-mask, $left))
        trace := '-';
      end if;
    end if;
            
    if (trace = '.')
      if (has?(top-trace-mask, $down))
        if (has?(left-trace-mask, $set?) & ~has?(left-trace-mask, $right) &
          has?(right-trace-mask, $set?) & ~has?(right-trace-mask, $left))
          trace := '|';
        end if
      elseif (has?(bottom-trace-mask, $up))
        if (has?(left-trace-mask, $set?) & ~has?(left-trace-mask, $right) &
          has?(right-trace-mask, $set?) & ~has?(right-trace-mask, $left))
          trace := '|';
        end if
      elseif (has?(left-trace-mask, $right))
        if (has?(top-trace-mask, $set?) & ~has?(top-trace-mask, $down) &
          has?(bottom-trace-mask, $set?) & ~has?(bottom-trace-mask, $up))
          trace := '-';
        end if
      elseif (has?(right-trace-mask, $left))
        if (has?(top-trace-mask, $set?) & ~has?(top-trace-mask, $down) &
          has?(bottom-trace-mask, $set?) & ~has?(bottom-trace-mask, $up))
          trace := '-';
        end if
      end if
    end if;

    if (trace = '.')
      if (has?(top-trace-mask, $set?) & ~has?(top-trace-mask, $down))
        if (has?(bottom-trace-mask, $set?) & ~has?(bottom-trace-mask, $up))
          trace := '-';
        elseif (has?(left-trace-mask, $set?) & ~has?(left-trace-mask, $right))
          trace := 'F';
        elseif (has?(right-trace-mask, $set?) & ~has?(right-trace-mask, $left))
          trace := '7';
        end if
      elseif (has?(bottom-trace-mask, $set?) & ~has?(bottom-trace-mask, $up))
        if (has?(left-trace-mask, $set?) & ~has?(left-trace-mask, $right))
          trace := 'L';
        elseif (has?(right-trace-mask, $set?) & ~has?(right-trace-mask, $left))
          trace := 'J';
        end if
      elseif (has?(left-trace-mask, $set?) & ~has?(left-trace-mask, $right))
        if (has?(right-trace-mask, $set?) & ~has?(right-trace-mask, $left))
          trace := '|';
        end if
      end if
    end if;
  end if;
  
  trace
end function;

define function print-time-for-point(pcb :: <pcb>, coordinate :: <point>) => (microseconds :: <integer>)
  let y-position-factor = coordinate.y * 1;
  let x-position-factor = coordinate.x * 1000;
  
  $print-time-for-glyph[trace-at-point(pcb, coordinate)] * (1 + x-position-factor + y-position-factor)
end function;

define function debug-log-pcb (pcb :: <pcb>) => ()
  when-debugging
    for (y :: <integer> from 0 below pcb.height)
      for (x :: <integer> from 0 below pcb.width)
        let point = point(x, y);
        let was = trace-at-point(pcb, point);
        debug-log("%c", was);
      end for;
      debug-log("\n");
    end for;
  end when-debugging;
end function;

define function part1 (text :: <string>) => (answer)
  let pcb = as(<pcb>, input-lines(text));
  
  let changed = #t;
  
  debug-log-pcb(pcb);
  debug-log("\n");
  
  while (changed)
    changed := #f;
    for (y :: <integer> from 0 below pcb.height)
      for (x :: <integer> from 0 below pcb.width)
        let point = point(x, y);
        let was = trace-at-point(pcb, point);
        let now = trace-appropriate-for-point(pcb, point);
        if (was ~= now)
          trace-at-point(pcb, point) := now;
          changed := #t;
        end if;
      end for;
    end for;
  end while;
  
  debug-log-pcb(pcb);
  debug-log("\n");

  reduce(\+, 0,
         map(method (y)
               reduce(\+, 0,
                      map(method (x) print-time-for-point(pcb, point(x, y)) end,
                          key-sequence(pcb[y])))
             end,
             key-sequence(pcb)))
end function;

define function part2 (text :: <string>) => (answer)
  "TODO"
end function;

run-day(9, part1, part2);
