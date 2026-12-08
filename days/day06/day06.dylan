Module: day06
Synopsis: Advent of Code 2026, day 6.


define class <node> (<object>)
  constant slot node-id :: <integer>, required-init-keyword: id:;
  constant slot node-neighbors :: limited(<stretchy-vector>, of: <node>)  = make(limited(<stretchy-vector>, of: <node>));
end class;

define method print-object (node :: <node>, stream :: <stream>) => ()
  format(stream, "{<node> id: %d}", node.node-id);
end method;

define class <graph> (<object-with-elements>)
  constant slot nodes :: limited(<table>, of: <node>) =
    make(limited(<table>, of: <node>));
end class;

define method element (graph :: <graph>, id :: <integer>, #key default = $unsupplied) => (node :: <node>)
  if (supplied?(default))
    element(graph.nodes, id, default: default)
  else
    graph.nodes[id]
  end
end method;

define function add-directional-edge! (graph :: <graph>, id :: <integer>, to-id :: <integer>) => (graph :: <graph>)
  
  let node = element(graph.nodes, id, default: #f)
    | (graph.nodes[id] := make(<node>, id: id));
    
  let neighbor = element(graph.nodes, to-id, default: #f)
    | (graph.nodes[to-id] := make(<node>, id: to-id));
  
  add!(node.node-neighbors, neighbor);
  
  graph
end function;

define function add-edge! (graph :: <graph>, id :: <integer>, to-id :: <integer>) => (graph :: <graph>)
  graph := add-directional-edge!(graph, id, to-id);
  graph := add-directional-edge!(graph, to-id, id)
end function;

define function add-edges! (graph :: <graph>, id :: <integer>, neighbor-ids :: <sequence>) => (graph :: <graph>)
  
  for(neighbor-id in neighbor-ids)
    graph := add-edge!(graph, id, neighbor-id);
  end for;

  graph
end;

define method size (graph :: <graph>) => (n :: <integer>)
  graph.nodes.size
end method;

define method grid-corners (graph :: <graph>) => (corner-nodes :: limited(<stretchy-vector>, of: <node>))
  let corners = make(limited(<stretchy-vector>, of: <node>));

  for (node in graph.nodes)
    if (node.node-neighbors.size = 2)
      corners := add!(corners, node);
    end if;
  end for;

  corners;
end method;

define function parse (text :: <string>) => (graph :: <graph>)
  let graph = make(<graph>);
  
  for (line in input-lines(text))
    let node-id-and-edges = split(line, '-');
    let node-id = string-to-integer(node-id-and-edges[0]);
    let edges = map(string-to-integer, split(node-id-and-edges[1], ','));
    
    graph := add-edges!(graph, node-id, edges);
  end for;
  
  graph
end function;

define function breadth-first-search
  (graph :: <graph>, start-node :: <node>, #key
   visit? :: <function> = always(#t),
   stop-at? :: <function> = always(#f))
  => (depth :: <integer>, node :: <node>)
  // visit?(next-node :: <node>, depth :: <integer>) => (visit? :: <boolean>)
  // stop-at?(depth :: <integer>, node :: <node>) => (stop? :: <boolean>)
  
  let node = start-node;
  let path-depth = 0;
  if(visit?(start-node, path-depth))
    block (break)
      let seen-node-ids = make(<object-set>);
      let agenda = make(<deque>);
    
      push-last(agenda, pair(node, path-depth));
      add!(seen-node-ids, node.node-id);
    
      while(~empty?(agenda))
        let entry = pop(agenda);
      
        node := head(entry);
        path-depth := tail(entry);
        
        if (stop-at?(path-depth, node))
          break();
        end if;

        let new-depth = path-depth + 1;
        let neighbors-to-visit = choose(
          conjoin(compose(complement(rcurry(member?, seen-node-ids)), node-id),
                  rcurry(visit?, new-depth)),
          node.node-neighbors
        );
      
        if(neighbors-to-visit.size > 0)
          for(next-node in neighbors-to-visit)
            add!(seen-node-ids, next-node.node-id);
            push-last(agenda, pair(next-node, new-depth));
          end for;
        end if;
      end while;
    end block;
  end if;

  values(path-depth, node)
end function;


define function part1 (graph :: <graph>) => (answer)
  let smallest-eccentricity :: <integer> = $maximum-integer;
  let smallest-eccentricity-node-id :: <integer> = 0;
  
  for(start-node in graph.nodes)
    let searched-depth = breadth-first-search(
      graph,
      start-node,
      stop-at?: method (depth :: <integer>, node :: <node>)
        depth >= smallest-eccentricity
      end
    );
    
    if(searched-depth < smallest-eccentricity)
      smallest-eccentricity := searched-depth;
      smallest-eccentricity-node-id := start-node.node-id;
    end if;
  end for;
  
  smallest-eccentricity-node-id
end function;

// The coordinates for lights 1, 2 and 3, and the light to find, are given on
// the puzzle page, not in the input, and the example uses different ones.
// Element i of the anchors is #[x, y] for light i + 1.
define constant $example-anchors = #[#[11, 20], #[10, 22], #[12, 20]];
define constant $example-target-id = 7;     // expected answer: 12,22
define constant $puzzle-anchors  = #[#[47, 30], #[29, 59], #[56, 35]];
define constant $puzzle-target-id = 2026;

// The example grid has 9 lights; the real one is much bigger.
define function part2-parameters (graph :: <graph>)
 => (anchors :: <simple-object-vector>, target-id :: <integer>)
  if (graph.size = 9)
    values($example-anchors, $example-target-id)
  else
    values($puzzle-anchors, $puzzle-target-id)
  end
end function;

define method manhattan-distance (graph :: <graph>, from :: <node>, to :: <node>)
  breadth-first-search (graph,
                        from,
                        stop-at?: method (depth, node)
                          node = to
                        end);
end;

// This doesn't work because more than one point can be at the
// same manhattan-distance to three other points :-(
define function manhattan-based-part2 (graph :: <graph>) => (coordinates :: false-or(<vector>))
  let (anchors, target-id) = part2-parameters(graph);
  
  // ...large, *square* grid of lights...
  // ...connected lights are all the same distance apart, and the wires neatly form squares with lights at the corners...
  
  let corners = graph.grid-corners;
  
  // We know three of the corners.
  
  // We can work out Manhattan distance to each of the three points
  // from the three corners...
  
  // Could work out distance per link of mahnatten distance by
  // taking the coordinate-manhattan distance of two points
  // and dividing it by the search-manhattan-distance.
  
  // Can get the Manhattan distance to any point from the known nodes.

  // Point M(p1, p), M(p2, p), M(p3, p)
  // Only one point can satisfy _all_ of these distances.
  
  let p1 :: <node> = graph[1];
  let p2 :: <node> = graph[2];
  let p3 :: <node> = graph[3];
  
  let target :: <node> = graph[target-id];

  let m1 = manhattan-distance(graph, p1, target);
  let m2 = manhattan-distance(graph, p2, target);
  let m3 = manhattan-distance(graph, p3, target);
  
  let xs = map(first, anchors);
  let ys = map(last, anchors);
  
  let x1 = anchors[0][0];
  let y1 = anchors[0][1];
      
      
  let x2 = anchors[1][0];
  let y2 = anchors[1][1];

      
  let x3 = anchors[2][0];
  let y3 = anchors[2][1];
  
  let coordinates = block (return)
    
    // I don't think it's actually necessarily true that the
    // coordinate lies within the rect bounded by the three
    // points, but in this puzzle it is, so this works.
    for (x from reduce1(min, xs) to reduce1(max, xs))
      for (y from reduce1(min, ys) to reduce1(max, ys))
        let test_m1 = abs(x - x1) + abs(y - y1);
        let test_m2 = abs(x - x2) + abs(y - y2);
        let test_m3 = abs(x - x3) + abs(y - y3);
      
        if(test_m1 = m1 & test_m2 = m2 & test_m3 = m3)
          
          debug-log-line("(%d, %d)", x, y)
          //return(vector(x, y))
        end if;
      end for;
    end for;
    #f
  end block;
  
  coordinates
end function;

ignore(manhattan-based-part2);   // kept for reference

define class <coordinate-table> (<table>) end;

define method table-protocol (table :: <coordinate-table>)
 => (test :: <function>, hash :: <function>)
  values(\=,
         method (key, state) sequence-hash(object-hash, key, state) end)
end method;

define function grid-based-part-2 (graph :: <graph>) => (coordinates :: false-or(<vector>))
  let (anchors, target-id) = part2-parameters(graph);
  
  let corners = reverse(graph.grid-corners);

  debug-log-line("corners: %=", corners);
  
  let node-to-manhattan-coordinate = make(limited(<table>, of: <vector>));
  let (manhattan-depth, last-node) = breadth-first-search(
    graph,
    corners[0],
    visit?: method (node :: <node>, depth :: <integer>)
      node-to-manhattan-coordinate[node] := vector(depth, 0);
      #t
    end
  );
  
  debug-log-line("Last node 1: %=, %=", last-node, node-to-manhattan-coordinate[last-node]);

  let (manhattan-depth-2, last-node-2) = breadth-first-search(
    graph,
    corners[1],
    visit?: method (node :: <node>, depth :: <integer>)
      node-to-manhattan-coordinate[node][1] := depth;
      #t
    end
  );
  
  debug-log-line("Last node 2: %=, %=", last-node-2, node-to-manhattan-coordinate[last-node-2]);
  
  // Coordinates are only valid if the corners are adjacent.
  // If the coordinates are not valid (corner[1] is opposite corner[2]),
  // try again with another corner.
  let last-coordinate = node-to-manhattan-coordinate[last-node-2];
  if(last-coordinate[0] ~= truncate/(last-coordinate[1], 2) &
      last-coordinate[1] ~= truncate/(last-coordinate[0], 2))
    let (manhattan-depth-3, last-node-3) = breadth-first-search(
      graph,
      corners[2],
      visit?: method (node :: <node>, depth :: <integer>)
        node-to-manhattan-coordinate[node][1] := depth;
        #t
      end
    );
    
    debug-log-line("Last node 3: %=, %=", last-node-3, node-to-manhattan-coordinate[last-node-3]);
  end if;

  /*
    Coordinates are now like this:
  
    *-*-*-*-*    (0,4), (1,3), (2,2), (3,1), (4,0)
    | | | | |
    *-*-*-*-*    (1,5), (2,4), (3,3), (4,2), (5,1)
    | | | | |
    *-*-*-*-*    (2,6), (3,5), (4,4), (5,3), (6,2)
    | | | | |
    *-*-*-*-*    (3,7), (4,6), (5,5), (6,4), (7,3)
    | | | | |
    *-*-*-*-*    (4,8), (5,7), (6,6), (7,5), (8,4)

  
     x = x + y
     y = x - y
  
    gives:
  
     (4, -4), (4, -2), (4, 0), (4, 2), (4, 4)
     (6, -4), (6, -2), (6, 0), (6, 2), (6, 4)
     ...
  
  */
  
  let cartesian-width = truncate/(manhattan-depth, 2);

  let node-to-coordinate = make(limited(<table>, of: <vector>));
  let coordinate-to-node = make(<coordinate-table>);
  for (manhattan-coordinate keyed-by node in node-to-manhattan-coordinate)
    let x = manhattan-coordinate[0];
    let y = manhattan-coordinate[1];
    
    //debug-log-line("Manhattan Coordinate:\t%=", manhattan-coordinate);

    let n-x = x - y;
    let n-y = x + y;
    
    //debug-log-line("Uncorrected Cartesian:\t\t%=", vector(n-x, n-y));

    n-x := floor/(n-x + cartesian-width, 2);
    n-y := floor/(n-y - cartesian-width, 2);
      
    let coordinate = vector(n-x, n-y);
    
    //debug-log-line("Produced Coordinate:\t\t\t%=", coordinate);

    node-to-coordinate[node] := coordinate;
    coordinate-to-node[coordinate] := node;
  end for;
  
  debug-log-line("Manhattan-depth: %=", manhattan-depth);
  debug-log-line("Cartesian-width: %=", cartesian-width);

  /*for (row from 0 to cartesian-width)
    let ids = make(<stretchy-vector>);
    for (col from 0 to cartesian-width)
      let node = coordinate-to-node[vector(col, row)];
      add!(ids, integer-to-string(node.node-id, size: 5, fill: ' '));
    end for;
    debug-log-line("%s", join(ids, ""));
  end for;*/
  
  // Okay! We have a cartesian coordinate graph! But it might not be in
  // the same orientation, and could be mirrored.
  
  debug-log-line("Light    1: %=, %=", anchors[0], node-to-coordinate[graph[1]]);
  debug-log-line("Light    2: %=, %=", anchors[1], node-to-coordinate[graph[2]]);
  debug-log-line("Light    3: %=, %=", anchors[2], node-to-coordinate[graph[3]]);
  debug-log-line("Light %d: #[??, ??], %=", target-id, node-to-coordinate[graph[target-id]]);
  
  local method test-rotation() => (rotated? :: <boolean>)
    let test-anchor-1-id = 1;
    let test-anchor-2-id = 2;
    let test-anchor-1-x = anchors[0][0];
    let test-anchor-2-x = anchors[1][0];
    let test-anchor-1-y = anchors[0][1];
    let test-anchor-2-y = anchors[1][1];
    
    let x-step = test-anchor-1-x - test-anchor-2-x;
    let y-step = test-anchor-1-y - test-anchor-2-y;
    
    if(x-step = 0 | y-step = 0 | x-step = y-step)
      test-anchor-2-id := 3;
      test-anchor-2-x := anchors[2][0];
      test-anchor-2-y := anchors[2][1];
      
      x-step := test-anchor-1-x - test-anchor-2-x;
      y-step := test-anchor-1-y - test-anchor-2-y;
    end if;
    
    let graph-point-1 = node-to-coordinate[graph[test-anchor-1-id]];
    let graph-point-2 = node-to-coordinate[graph[test-anchor-2-id]];
    
    let graph-x-step = graph-point-1[0] - graph-point-2[0];
    let graph-y-step = graph-point-1[1] - graph-point-2[1];
    
    (abs(x-step) < abs(y-step)) ~= (abs(graph-x-step) < abs(graph-y-step))
  end method;
  
  let rotated? = test-rotation();
  
  
  local method rotated(p :: <vector>)
    if (rotated?)
      vector(p[1], p[0])
    else
      p
    end if;
  end method;
  
  local method test-orientation(x-or-y :: <integer>) => (flipped :: <boolean>)
    let test-anchor-1-id = 1;
    let test-anchor-2-id = 2;
    let test-anchor-1-x-or-y = anchors[0][x-or-y];
    let test-anchor-2-x-or-y = anchors[1][x-or-y];
    if(abs(test-anchor-1-x-or-y) = abs(test-anchor-2-x-or-y))
      test-anchor-2-id := 3;
      test-anchor-2-x-or-y := anchors[2][x-or-y];
    end if;
    
    let test-node-1-x-or-y = rotated(node-to-coordinate[graph[test-anchor-1-id]])[x-or-y];
    let test-node-2-x-or-y = rotated(node-to-coordinate[graph[test-anchor-2-id]])[x-or-y];
    
    (test-anchor-1-x-or-y - test-anchor-2-x-or-y > 0) ~=
      (test-node-1-x-or-y - test-node-2-x-or-y > 0)
  end method;
  
  let flip-x :: <boolean> = test-orientation(0);
  let flip-y :: <boolean> = test-orientation(1);
  
  debug-log-line("X-flipped: %=", flip-x);
  debug-log-line("Y-flipped: %=", flip-y);
  
  let x-multiplier = if (flip-x) -1 else 1 end;
  let y-multiplier = if (flip-y) -1 else 1 end;
  
  let x-offset = anchors[0][0] - x-multiplier * rotated(node-to-coordinate[graph[1]])[0];
  let y-offset = anchors[0][1] - y-multiplier * rotated(node-to-coordinate[graph[1]])[1];
  
  local method convert-to-anchor-space(node-coordinate :: <vector>) => (grid-coordinate :: <vector>)
    vector(floor/(node-coordinate[0], x-multiplier) + x-offset,
           floor/(node-coordinate[1], y-multiplier) + y-offset)
  end method;
    
  debug-log-line("Converted light    1: %=", convert-to-anchor-space(rotated(node-to-coordinate[graph[1]])));
  debug-log-line("Converted light    2: %=", convert-to-anchor-space(rotated(node-to-coordinate[graph[2]])));
  debug-log-line("Converted light    3: %=", convert-to-anchor-space(rotated(node-to-coordinate[graph[3]])));
  debug-log-line("Converted light %d: %=", target-id, convert-to-anchor-space(rotated(node-to-coordinate[graph[target-id]])));

  convert-to-anchor-space(rotated(node-to-coordinate[graph[target-id]]))
end function;

define function part2 (graph :: <graph>) => (answer)
  grid-based-part-2(graph)
end function;

run-day(6, part1, part2, parse: parse);
