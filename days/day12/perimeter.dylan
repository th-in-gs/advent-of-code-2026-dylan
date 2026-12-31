Module: day12
Synopsis: The points around the edge of a grid, as a sequence.

// This also defines $perimeter-side-names, which is indexed by side.
define enum perimeter-side ()
  $right = 0  "right";
  $bottom     "bottom";
  $left       "left";
  $top        "top";
end;
define constant <perimeter-side> = limited(<integer>, min: 0, max: 3);
define constant $sides-clockwise = vector($top, $right, $bottom, $left);

// for (p :: <point> in perimeter(width, height)) ... end
//
// Goes clockwise from the top left. By default, it's the points just inside
// the edge, each once. With outer?: #t, it's the points just outside it, like
// (-1, y): one for each outside wall, so two for each corner of the grid.
//
// To get only some of the sides, use sides:, like sides: vector($left, $top).
define class <perimeter> (<sequence>)
  constant slot width :: <integer>,
    required-init-keyword: width:;
  constant slot height :: <integer>,
    required-init-keyword: height:;
  constant slot outer? :: <boolean> = #f,
    init-keyword: outer?:;
  constant slot sides :: <sequence> = $sides-clockwise,
    init-keyword: sides:;
end class;

define function perimeter
    (width :: <integer>, height :: <integer>,
     #key outer? :: <boolean> = #f,
          sides :: <sequence> = $sides-clockwise)
 => (perimeter :: <perimeter>)
  make(<perimeter>,
       width: width, height: height, outer?: outer?, sides: sides)
end function;

// How many of the points are on this side. A point inside that's on two sides
// is only counted on one of them.
define function points-on-side
    (perimeter :: <perimeter>, side :: <perimeter-side>)
 => (count :: <integer>)
  let width = perimeter.width;
  let height = perimeter.height;
  let full-length = if (side = $top | side = $bottom) width else height end;

  local method included? (side :: <perimeter-side>) => (included? :: <boolean>)
          member?(side, perimeter.sides)
        end method;

  case
    ~included?(side) =>
      0;
    perimeter.outer? =>
      full-length;
    // One column: the right and left are the same, and contain the others.
    width = 1 & (included?($right) | included?($left)) =>
      if (side = if (included?($right)) $right else $left end) height else 0 end;
    // One row: the same for the top and bottom.
    height = 1 & (included?($top) | included?($bottom)) =>
      if (side = if (included?($top)) $top else $bottom end) width else 0 end;
    // The next side, clockwise, starts with this one's last corner.
    included?(modulo(side + 1, 4)) =>
      full-length - 1;
    otherwise =>
      full-length;
  end case
end function;

define method size (perimeter :: <perimeter>) => (size :: <integer>)
  reduce(\+, 0, map(curry(points-on-side, perimeter), $sides-clockwise))
end method;

define method element
    (perimeter :: <perimeter>, index :: <integer>,
     #key default = $unsupplied)
 => (position)
  let last-x = perimeter.width - 1;
  let last-y = perimeter.height - 1;
  let outset = if (perimeter.outer?) 1 else 0 end;

  block (return)
    if (index >= 0)
      let index-on-side = index;
      for (side in $sides-clockwise)
        let count = points-on-side(perimeter, side);
        if (index-on-side < count)
          return(select (side)
                   $top    => point(index-on-side, - outset);
                   $right  => point(last-x + outset, index-on-side);
                   $bottom => point(last-x - index-on-side, last-y + outset);
                   $left   => point(- outset, last-y - index-on-side);
                 end select);
        end if;
        index-on-side := index-on-side - count;
      end for;
    end if;

    if (supplied?(default))
      default
    else
      error("%d is outside a perimeter of size %d", index, perimeter.size)
    end if
  end block
end method;

// What map, choose and so on build their results in.
define method type-for-copy (perimeter :: <perimeter>) => (type :: <type>)
  <vector>
end method;

// How for, map and so on step through it. The state is the current index.
define method forward-iteration-protocol (perimeter :: <perimeter>)
 => (initial-state :: <integer>, limit :: <integer>,
     next-state :: <function>, finished-state? :: <function>,
     current-key :: <function>, current-element :: <function>,
     current-element-setter :: <function>, copy-state :: <function>)
  values(0,
         perimeter.size,
         method (perimeter, state) state + 1 end,
         method (perimeter, state, limit) state = limit end,
         method (perimeter, state) state end,
         method (perimeter, state) perimeter[state] end,
         method (value, perimeter, state)
           error("A <perimeter> can't be changed")
         end,
         method (perimeter, state) state end)
end method;
