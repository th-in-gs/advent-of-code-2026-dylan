Module: day106
Synopsis: Day 6, part 2 again: solved as a system of linear equations,
          using day 7's solver, instead of geometrically.

// Written by Claude (Claude Code), on request, as an experiment: could
// day 6's grid be solved with day 7's equation solver? Not my own work.

//// The grid, as a table: light id => <stretchy-vector> of neighbour ids.

define function add-neighbor!
    (neighbors :: <table>, id :: <integer>, neighbor-id :: <integer>) => ()
  let ids = element(neighbors, id, default: #f)
              | (neighbors[id] := make(<stretchy-vector>));
  add-new!(ids, neighbor-id);
end function;

define function parse (text :: <string>) => (neighbors :: <table>)
  let neighbors = make(<table>);
  for (line in input-lines(text))
    let id-and-edges = split(line, '-');
    let id = string-to-integer(id-and-edges[0]);
    for (neighbor-id in map(string-to-integer, split(id-and-edges[1], ',')))
      add-neighbor!(neighbors, id, neighbor-id);
      add-neighbor!(neighbors, neighbor-id, id);
    end for;
  end for;
  neighbors
end function;

// The lights wired to both first-id and second-id, apart from except-id.
define function shared-neighbors
    (neighbors :: <table>, first-id :: <integer>, second-id :: <integer>,
     except-id :: <integer>)
 => (ids :: <sequence>)
  choose(method (id)
           id ~= except-id & member?(id, neighbors[second-id])
         end,
         neighbors[first-id])
end function;

// Every light id, in breadth-first order outward from start-id.
define function breadth-first-order
    (neighbors :: <table>, start-id :: <integer>) => (order :: <stretchy-vector>)
  let order = make(<stretchy-vector>);
  let seen = make(<object-set>);
  add!(order, start-id);
  add!(seen, start-id);
  let index = 0;
  while (index < order.size)
    for (neighbor-id in neighbors[order[index]])
      unless (member?(neighbor-id, seen))
        add!(order, neighbor-id);
        add!(seen, neighbor-id);
      end unless;
    end for;
    index := index + 1;
  end while;
  order
end function;

//// Points (from day 7).

define class <point> (<object>)
  constant slot x :: <integer> = 0, init-keyword: x:;
  constant slot y :: <integer> = 0, init-keyword: y:;
end class;

define function point (x :: <integer>, y :: <integer>) => (point :: <point>)
  make(<point>, x: x, y: y)
end function;

define method as (class == <point>, v :: <sequence>) => (point :: <point>)
  make(<point>, x: v[0], y: v[1])
end method;

define method \* (coefficient :: <integer>, p :: <point>) => (result :: <point>)
  point(p.x * coefficient, p.y * coefficient)
end method;

define method \* (p :: <point>, coefficient :: <integer>) => (result :: <point>)
  point(p.x * coefficient, p.y * coefficient)
end method;

define method \- (point1 :: <point>, point2 :: <point>) => (result :: <point>)
  point(point1.x - point2.x, point1.y - point2.y)
end method;

define method divide-by (value :: <integer>, divisor :: <integer>) => (result :: <integer>)
  truncate/(value, divisor)
end method;

define method divide-by (value :: <point>, divisor :: <integer>) => (result :: <point>)
  point(truncate/(value.x, divisor), truncate/(value.y, divisor))
end method;

define method print-object (p :: <point>, stream :: <stream>) => ()
  format(stream, "(%d, %d)", p.x, p.y);
end method;

//// The solver (from day 7). Variables are light ids instead of names.

define function eliminate
    (equation :: <equal-table>, pivot :: <equal-table>, name)
 => (eliminated :: <equal-table>)
  let pivot-name-coefficient = pivot[name];
  let equation-name-coefficient = equation[name];

  let scaled-equation = map(curry(\*, pivot-name-coefficient), equation);

  for (coefficient keyed-by key in pivot)
    let scaled-equation-coefficient = element(scaled-equation, key, default: 0);
    scaled-equation[key] := scaled-equation-coefficient - (equation-name-coefficient * coefficient);
    if (scaled-equation[key] = 0)
      remove-key!(scaled-equation, key);
    end if;
  end for;

  let numbers = collecting (as <object-set>)
    for (value in scaled-equation)
      select (value by instance?)
        <integer> =>
          collect(value);
        <point> =>
          collect(value.x);
          collect(value.y);
      end select;
    end for;
  end collecting;

  let equation-gcd = reduce(gcd, 0, numbers);

  // New compared to day 7: there are more equations than unknowns here,
  // so some reduce to "0 = (0, 0)", and dividing by a gcd of 0 would fail.
  if (equation-gcd = 0)
    scaled-equation
  else
    map(rcurry(divide-by, equation-gcd), scaled-equation)
  end if
end function;

define function solve (equations :: <sequence>, token) => (coordinates :: false-or(<point>))
  let pivots = make(<equal-table>);

  for (equation in equations)
    for (name in key-sequence(equation))
      if (key-exists?(pivots, name) & key-exists?(equation, name))
        let pivot = pivots[name];

        equation := eliminate(equation, pivot, name);
      end if;
    end for;

    if (equation.size > 1)
      let new-pivot-name = find-element(key-sequence(equation),
                                        method (key) key ~= '=' end);

      let new-pivots = make(<equal-table>);

      for (pivot keyed-by pivot-key in pivots)
        if (key-exists?(pivot, new-pivot-name))
          pivot := eliminate(pivot, equation, new-pivot-name);
        end if;
        new-pivots[pivot-key] := pivot;
      end for;

      new-pivots[new-pivot-name] := equation;

      pivots := new-pivots;
    end if;
  end for;

  if (key-exists?(pivots, token))
    let result = pivots[token];
    if (result.size = 2)
      let coefficient = result[token];
      result['='] * coefficient
    else
      #f
    end if
  else
    #f
  end if
end function;

//// Turning the grid into equations.

// The coordinates for lights 1, 2 and 3, and the light to find, are given on
// the puzzle page, not in the input, and the example uses different ones.
// Element i of the anchors is #[x, y] for light i + 1.
define constant $example-anchors = #[#[11, 20], #[10, 22], #[12, 20]];
define constant $example-target-id = 7;     // expected answer: 12,22
define constant $puzzle-anchors  = #[#[47, 30], #[29, 59], #[56, 35]];
define constant $puzzle-target-id = 2026;

// The example grid has 9 lights; the real one is much bigger.
define function part2-parameters (neighbors :: <table>)
 => (anchors :: <simple-object-vector>, target-id :: <integer>)
  if (neighbors.size = 9)
    values($example-anchors, $example-target-id)
  else
    values($puzzle-anchors, $puzzle-target-id)
  end if
end function;

define function grid-equations
    (neighbors :: <table>, anchors :: <sequence>) => (equations :: <stretchy-vector>)
  let equations = make(<stretchy-vector>);

  // The known lights: LIGHT = POINT.
  for (anchor in anchors, id from 1)
    add!(equations, tabling(<equal-table>, id => 1, '=' => as(<point>, anchor)));
  end for;

  // Breadth-first order keeps the equations near what's already been
  // solved, so the pivot equations stay short.
  let order = breadth-first-order(neighbors, 1);
  let rank = make(<table>);
  for (id in order, index from 0)
    rank[id] := index;
  end for;

  for (middle in order)
    let around = neighbors[middle];
    for (i from 0 below around.size)
      for (j from i + 1 below around.size)
        let first-neighbor = around[i];
        let second-neighbor = around[j];
        let corners = shared-neighbors(neighbors, first-neighbor, second-neighbor, middle);
        if (empty?(corners))
          // Opposite neighbours: the middle light is halfway between them.
          // 2·MIDDLE − FIRST − SECOND = (0, 0)
          add!(equations,
               tabling(<equal-table>,
                       middle => 2,
                       first-neighbor => -1,
                       second-neighbor => -1,
                       '=' => point(0, 0)));
        else
          // Perpendicular neighbours: with the corner they share, they make
          // a square, which must be a parallelogram.
          // MIDDLE + CORNER − FIRST − SECOND = (0, 0)
          // Each square is found from all four of its corners; only keep
          // it from the corner that comes first in the order.
          let corner = corners[0];
          if (rank[middle] < rank[first-neighbor]
                & rank[middle] < rank[second-neighbor]
                & rank[middle] < rank[corner])
            add!(equations,
                 tabling(<equal-table>,
                         middle => 1,
                         corner => 1,
                         first-neighbor => -1,
                         second-neighbor => -1,
                         '=' => point(0, 0)));
          end if;
        end if;
      end for;
    end for;
  end for;

  equations
end function;

define function part1 (neighbors :: <table>) => (answer)
  "(see day 6)"
end function;

define function part2 (neighbors :: <table>) => (answer)
  let (anchors, target-id) = part2-parameters(neighbors);
  let equations = grid-equations(neighbors, anchors);
  debug-log-line("%d lights, %d equations", neighbors.size, equations.size);
  let coordinates = solve(equations, target-id);
  coordinates & vector(coordinates.x, coordinates.y)
end function;

run-day(106, part1, part2, parse: parse);
