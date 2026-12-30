Module: day10
Synopsis: Advent of Code 2026, day 10.

define class <region> (<object>)
  constant slot region-lines :: <line-vector>, required-init-keyword: lines:;
end class;

define method initialize (region :: <region>, #key) => ()
  next-method();
end method;

define inline method width (region :: <region>) => (region-width :: <integer>)
  region.region-lines[0].size
end method;

define inline method height (region :: <region>) => (region-height :: <integer>)
  region.region-lines.size
end method;

define inline method symbol-count (region :: <region>, symbol :: <character>) => (count :: <integer>)
  reduce(method (total, line) total + size(choose(curry(\=, symbol), line)) end, 0, region.region-lines)
end method;
ignorable(symbol-count);

define function symbol-at-point (region :: <region>, coordinate :: <point>) => (symbol :: <character>)
  if (coordinate.x < 0 | coordinate.x >= region.width |
      coordinate.y < 0 | coordinate.y >= region.height)
    '#'
  else
    region.region-lines[coordinate.y][coordinate.x]
  end if
end function;

define function symbol-at-point-setter (new-symbol :: <character>, region :: <region>, coordinate :: <point>) => (new-symbol :: <character>)
  region.region-lines[coordinate.y][coordinate.x] := new-symbol
end function;
ignorable(symbol-at-point-setter);

define function find-symbols (region :: <region>, symbol :: <character>) => (coordinates :: limited(<stretchy-vector>, of: <point>))
  collecting (as limited(<stretchy-vector>, of: <point>))
    for (y :: <integer> from 0 below region.height)
      for (x :: <integer> from 0 below region.width)
        if (region.region-lines[y][x] = symbol)
          collect(point(x, y));
        end if;
      end for;
    end for;
  end collecting
end function;

define function points-surrounding (coordinate :: <point>) => (points :: <collection>)
  vector(point(coordinate.x - 1, coordinate.y),
         point(coordinate.x, coordinate.y - 1),
         point(coordinate.x + 1, coordinate.y),
         point(coordinate.x, coordinate.y + 1))
end function;

define function debug-log-region (region :: <region>) => ()
  when-debugging
    for (y :: <integer> from 0 below region.height)
      for (x :: <integer> from 0 below region.width)
        debug-log("%c", symbol-at-point(region, point(x, y)));
      end for;
      debug-log("\n");
    end for;
  end when-debugging;
end function;
ignorable(debug-log-region);

define function breadth-first-search
    (start-node,
     node-children :: <function>, #key
     visit? :: <function> = always(#t),
     stop-at? :: <function> = always(#f),
     cost :: <function> = always(0))
 => (depth :: <integer>, node)
  // node-children(node) => (children :: <collection>)
  // visit?(next-node, depth :: <integer>) => (visit? :: <boolean>)
  // stop-at?(depth :: <integer>, node) => (stop? :: <boolean>)
  
  let node = start-node;
  let path-depth = 0;

  block (break)
    let seen-nodes = make(<equal-set>);
    let agenda = make(<priority-queue>);
    
    pq-push!(agenda, path-depth + cost(node), pair(node, path-depth));
      
    while (~empty?(agenda))
      let (_, entry) = pq-pop!(agenda);
      let potential-node = head(entry);

      unless (member?(potential-node, seen-nodes))
        node := potential-node;
        path-depth := tail(entry);

        if (visit?(node, path-depth))
          add!(seen-nodes, node);

          if (stop-at?(path-depth, node))
            break();
          end if;

          let new-depth = path-depth + 1;
          
          for (next-node in node-children(node))
            pq-push!(agenda, new-depth + cost(next-node), pair(next-node, new-depth));
          end for;
        end if;
      end unless;
    end while;
  end block;

  values(path-depth, node)
end function;

define function part1 (text :: <string>) => (answer)
  let regions = make(<stretchy-vector>);
  
  for (region-lines in input-paragraphs(text))
    add!(regions, make(<region>, lines: region-lines));
  end for;
  
  let costs = make(<stretchy-vector>);
  
  for (region :: <region> in regions)
    let in-region-costs = make(<stretchy-vector>);

    for (coordinate in find-symbols(region, '@'))
      let (path-depth, node) =
        breadth-first-search(coordinate,
                             method (coordinate) => (vector :: <vector>)
                               choose(compose(rcurry(member?, ".S@"), curry(symbol-at-point, region)),
                                      points-surrounding(coordinate))
                             end method,
                             stop-at?: method (path-depth, coordinate) => (stop :: <boolean>)
                               symbol-at-point(region, coordinate) = 'S'
                             end method);
      add!(in-region-costs, path-depth);
    end for;
    
    add!(costs, reduce(\+, 0, in-region-costs));
  end for;
  
  reduce(\*, 1, costs)
end function;

define function new-position-after-move (region :: <region>, old-position :: <point>, move :: <character>) => (new-position :: <point>)
  let new-position =
    select (move)
      'U' => point(old-position.x, old-position.y - 1);
      'D' => point(old-position.x, old-position.y + 1);
      'L' => point(old-position.x - 1, old-position.y);
      'R' => point(old-position.x + 1, old-position.y);
      otherwise => old-position;
    end select;
  if (symbol-at-point(region, new-position) = '#')
    new-position := old-position;
  end if;
  
  new-position
end function;

define function part2 (text :: <string>) => (answer)
  let regions = make(<stretchy-vector>);
  
  for (region-lines in input-paragraphs(text))
    add!(regions, make(<region>, lines: region-lines));
  end for;
  
  // Search through _instruction sequences_ that move
  // all robots. Instruction sequence is only invalid if
  // _no_ robot would move.
  
  // Nodes to search are vectors of robot positions.
  // Valid instructions are "UDLR", pruned of
  // instructions that don't do anything.

  let costs = make(<stretchy-vector>);
  
  for (region :: <region> in regions)
    // Make a map of the distance from every point on the map to
    // its nearest shelter. We will use this as a cost input
    // for A* search, below.
    debug-log-line("Projecting for region...");
    
    let distance-grid = make(<array>, dimensions: list(region.height, region.width), fill: region.width * region.height);

    for (y :: <integer> from 0 below region.height)
      for (x :: <integer> from 0 below region.width)
        let coordinate = point(x, y);
        if (member?(symbol-at-point(region, coordinate), ".@S"))
          let (path-depth, node) =
            breadth-first-search(coordinate,
                                 method (coordinate) => (vector :: <vector>)
                                   choose(compose(rcurry(member?, ".S@"), curry(symbol-at-point, region)),
                                          points-surrounding(coordinate))
                                 end method,
                                 stop-at?: method (path-depth, coordinate) => (stop :: <boolean>)
                                   symbol-at-point(region, coordinate) = 'S'
                                 end method);
          distance-grid[y, x] := path-depth;
        end if;
      end for;
    end for;
    
    let starting-positions = find-symbols(region, '@');
    let shelter-positions = find-symbols(region, 'S');
                   
    debug-log-line("Finding for region...");

    let (path-depth, final-positions) =
      breadth-first-search(starting-positions,
                           method (positions) => (vector :: <vector>)
                             collecting (as <stretchy-vector>)
                               for (move in "DRLU")
                                 let new-positions = map(rcurry(curry(new-position-after-move, region), move), positions);
                                 if (new-positions ~= positions)
                                   collect(new-positions);
                                 end if;
                               end for;
                             end collecting
                           end method,
                           stop-at?: method (path-depth, positions) => (stop :: <boolean>)
                             every?(compose(curry(\=, 'S'), curry(symbol-at-point, region)), positions)
                           end method,
                           cost: method (positions) => (cost :: <integer>)
                             reduce1(max, map-as(<vector>,
                                                 method (coordinate :: <point>)
                                                   distance-grid[coordinate.y, coordinate.x]
                                                 end method, positions))
                           end method);
    
    add!(costs, path-depth);
  end for;
  
  reduce(\*, 1, costs)
end function;

run-day(10, part1, part2);
