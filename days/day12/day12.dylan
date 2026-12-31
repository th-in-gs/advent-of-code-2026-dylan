Module: day12
Synopsis: Advent of Code 2026, day 12.

define class <room> (<object>)
  constant slot room-id :: <character>,
    required-init-keyword: id:;
  constant slot recursive-tiles :: <sequence>,
    required-init-keyword: recursive-tiles:;
  constant slot mundane-tiles :: <sequence>,
    required-init-keyword: mundane-tiles:;
  slot doorway-distances :: <equal-table>;
end class;

define function is-edge-position(room :: <room>, position :: <point>)
  position.x == 0 | position.y = 0 |
  position.x = room.width - 1 | position.y = room.height - 1
end function;
  
define method initialize (room :: <room>, #key) => ()
  next-method();
  
  
  local method add-distance(from-point :: <point>, to-point :: <point>, distance :: <integer>)
    // We actually don't need to store in both directions
    // unless we optimize the search more...
    for (pair in vector(pair(from-point, to-point),
                        pair(to-point, from-point)))
      let distances =
        element(room.doorway-distances, pair.head, default: #f) |
      (room.doorway-distances[pair.head] := make(<equal-table>));
    
      distances[pair.tail] := distance;
    end for
  end method;
  
  room.doorway-distances := make(<equal-table>);
  
  let open? = curry(mundane-tile-is-clear-at-point?, room);
    
  for (from-coordinate in perimeter(room.width, room.height))
    if (open?(from-coordinate))
      breadth-first-search(from-coordinate,
                           points-surrounding,
                           visit?: method (position, depth)
                             open?(position)
                           end,
                           stop-at?: method (depth, position)
                             if (is-edge-position(room, position) & position ~= from-coordinate)
                               add-distance(from-coordinate, position, depth);
                             end if;
                             #f
                           end);
    end if;
  end for;
end method;

define method width (room :: <room>) => (room-width :: <integer>)
  room.mundane-tiles[0].size;
end method;

define method height (room :: <room>) => (room-height :: <integer>)
  room.mundane-tiles.size;
end method;

define function mundane-tile-for-point (room :: <room>, coordinate :: <point>) => (tile :: <character>)
  if (coordinate.x < 0 | coordinate.x >= room.width |
      coordinate.y < 0 | coordinate.y >= room.height)
    '#'
  else
    room.mundane-tiles[coordinate.y][coordinate.x]
  end if
end function;

define function recursive-tile-for-point (room :: <room>, coordinate :: <point>) => (tile :: <character>)
  if (coordinate.x < 0 | coordinate.x >= room.width |
      coordinate.y < 0 | coordinate.y >= room.height)
    '#'
  else
    room.recursive-tiles[coordinate.y][coordinate.x]
  end if
end function;

define function mundane-tile-is-clear-at-point? (room :: <room>, position :: <point>) => (clear? :: <boolean>)
  mundane-tile-for-point(room, position) = '.'
end function;

define function cross-distance
    (room :: <room>, from :: <point>, to :: <point>)
 => (distance :: false-or(<integer>))
  let distances = element(room.doorway-distances, from, default: #f);
  distances & element(distances, to, default: #f)
end function;

define function point-in-direction
    (coordinate :: <point>,
     direction :: <integer>)
 => (point :: <point>)
  select (direction)
    $right  => point(coordinate.x + 1, coordinate.y);
    $bottom => point(coordinate.x, coordinate.y + 1);
    $left   => point(coordinate.x - 1, coordinate.y);
    $top    => point(coordinate.x, coordinate.y - 1);
  end select
end function;

define function points-surrounding (coordinate :: <point>) => (points :: <sequence>)
  vector(point(coordinate.x - 1, coordinate.y),
         point(coordinate.x, coordinate.y - 1),
         point(coordinate.x + 1, coordinate.y),
         point(coordinate.x, coordinate.y + 1))
end function;

define function breadth-first-search
    (start-node,
     node-children :: <function>, #key
     visit? :: <function> = always(#t),
     stop-at? :: <function> = always(#f),
     cost :: <function> = always(0),
     work :: <function> = always(1))
 => (depth :: <integer>, node)
  // node-children(node) => (children :: <collection>)
  // visit?(next-node, depth :: <integer>) => (visit? :: <boolean>)
  // stop-at?(depth :: <integer>, node) => (stop? :: <boolean>)
  // cost(node) => (estimated-remaining-depth :: <integer>)
  //   Only affects the search order. Must never be an overestimate.
  // work(from-node, to-node) => (depth-between-nodes :: <integer>)
  //   Added to the depth when moving from node to a child.
  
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
          
          for (next-node in node-children(node))
            let new-depth = path-depth + work(node, next-node);
            pq-push!(agenda, new-depth + cost(next-node), pair(next-node, new-depth));
          end for;
        end if;
      end unless;
    end while;
  end block;

  values(path-depth, node)
end function;

define function parse-rooms (text :: <string>) => (rooms :: <table>)
  let rooms = make(<table>);

  let paragraphs = input-paragraphs(text);
  for (i from 0 below paragraphs.size by 3)
    let room-id = paragraphs[i][0][6];
    rooms[room-id] := make(<room>,
                           id: room-id,
                           recursive-tiles: paragraphs[i + 1],
                           mundane-tiles: paragraphs[i + 2]);
  end for;
  
  rooms
end function;


define function cross-recursive-path (rooms :: <table>,
                                      room-id-to-recurse :: <character>)
 => (path-length :: false-or(<integer>))
  let upper-room :: <room> = rooms[room-id-to-recurse];
  let upper-distances  = make(<equal-table>);
  
  local method add-distance(from-point, to-point, distance :: <integer>)
    // We actually don't need to store in both directions
    // unless we optimize the search more...
    for (pair in vector(pair(from-point, to-point),
                        pair(to-point, from-point)))
      let distances =
        element(upper-distances, pair.head, default: #f) |
      (upper-distances[pair.head] := make(<equal-table>));
    
      distances[pair.tail] := distance;
    end for
  end method;
  
  local method sides-of-point(room :: <room>, coordinate :: <point>)
         => (side :: limited(<vector>, of: <perimeter-side>))
    collecting(as limited(<vector>, of: <perimeter-side>))
      if (coordinate.x <= 0)
        collect($left);
      end if;
      if (coordinate.y <= 0)
        collect($top);
      end if;
      if (coordinate.x >= room.width - 1)
        collect($right);
      end if;
      if (coordinate.y >= room.height - 1)
        collect($bottom);
      end if;
    end collecting
  end method;
  
  local method wrapped-into-room (room :: <room>, position :: <point>)
         => (position :: <point>)
    point(modulo(position.x, room.width), modulo(position.y, room.height))
  end method;

  local method exit-before-step (from-position :: <point>,
                                 to-position :: <point>,
                                 to-entry :: <point>)
         => (from-exit :: <point>)
    let step = to-position - from-position;
    wrapped-into-room(upper-room, to-entry - step)
  end method;
  
  // A position one step outside the grid, moved back onto its edge.
  local method pulled-inside (position :: <point>) => (position :: <point>)
    point(max(0, min(position.x, upper-room.width - 1)),
          max(0, min(position.y, upper-room.height - 1)))
  end method;
  
  local method nodes-surrounding(from-node :: <vector>)
         => (nodes :: <vector>)
    let upper-coordinate :: <point> = from-node[0];
    let lower-room-id = recursive-tile-for-point(upper-room, upper-coordinate);
    
    if (lower-room-id = '#')
      #[]
    else
      let lower-entry-coordinate = from-node[1];
      let lower-room = rooms[lower-room-id];
    
      let possible-exits = key-sequence(element(lower-room.doorway-distances,
                                                lower-entry-coordinate,
                                                default: make(<equal-table>)));
      collecting (as <vector>)
        for(lower-exit-coordinate in possible-exits)
          for (side in sides-of-point(lower-room, lower-exit-coordinate))
            let new-upper-coordinate =
              point-in-direction(upper-coordinate, side);
            let new-lower-room-id =
              recursive-tile-for-point(upper-room, new-upper-coordinate);
            let stepped-coordinate =
              point-in-direction(lower-exit-coordinate, side);

            if (new-lower-room-id = '#')
              // Leaving the building. There's no next room to wrap into, so
              // both points stay one step outside.
              collect(vector(new-upper-coordinate, stepped-coordinate));
            else
              let new-lower-room-coordinate =
                wrapped-into-room(lower-room, stepped-coordinate);
              if (key-exists?(rooms[new-lower-room-id].doorway-distances,
                              new-lower-room-coordinate))
                collect(vector(new-upper-coordinate,
                               new-lower-room-coordinate));
              end if;
            end if;
          end for;
        end for;
      end collecting
    end if
  end method;
  
  for (side in $perimiter-side-values)
    for (from-upper-coordinate in
         perimeter(upper-room.width, upper-room.height, sides: vector(side)))

      let lower-room-id =
        recursive-tile-for-point(upper-room, from-upper-coordinate);
      let lower-room =
        rooms[lower-room-id];
      
      for (from-lower-coordinate in key-sequence(lower-room.doorway-distances))
        if (member?(side, sides-of-point(lower-room, from-lower-coordinate)))
          let start-node = vector(from-upper-coordinate, from-lower-coordinate);
          breadth-first-search(
            start-node,
            nodes-surrounding,
            work: method (from-node, to-node)
              let (from-position, from-entry) = apply(values, from-node);
              let (to-position, to-entry) = apply(values, to-node);
              let from-room-id =
                recursive-tile-for-point(upper-room, from-position);
              let from-room = rooms[from-room-id];
              let from-exit =
                exit-before-step(from-position, to-position, to-entry);
              
              cross-distance(from-room, from-entry, from-exit) + 1
            end,
            stop-at?: method (depth, node)
              if (recursive-tile-for-point(upper-room, node[0]) == '#')
                let end-node = map(pulled-inside, node);
                if (end-node ~= start-node)
                  // Remember to subtract the 1 -
                  // we don't step _out_.
                  add-distance(start-node, end-node, depth - 1);
                end if;
              end if;
              #f
            end);
        end if
      end for;
    end for;
  end for;
  
  let minimum-distance = $maximum-integer;
  
  for (distances keyed-by from-node in upper-distances)
    for (distance keyed-by to-node in distances)
      let (from-position, from-doorway) = apply(values, from-node);
      let (to-position, to-doorway) = apply(values, to-node);

      if (from-position.x = 0 & from-doorway.x = 0 &
          to-position.x = upper-room.width - 1 &
          to-doorway.x = upper-room.width - 1)
        minimum-distance := min(minimum-distance, distance);
      end if;
    end for;
  end for;
  
  minimum-distance
end function;

// Each room's recursive and mundane tiles, side by side, then its doorway distances.
define function print-rooms (rooms :: <table>) => ()
  for (id in sort(key-sequence(rooms)))
    let room = rooms[id];

    format-out("Room %c:\n", room.room-id);
    for (recursive-row in room.recursive-tiles, mundane-row in room.mundane-tiles)
      format-out("  %s   %s\n", recursive-row, mundane-row);
    end for;
    format-out("\n");
    
    for (distances keyed-by from-point in room.doorway-distances)
      for (distance keyed-by to-point in distances)
        format-out("  %= <-> %=\t%3d\n", from-point, to-point, distance);
      end for;
    end for;
    
    format-out("\n\n");
  end for;
  force-out();
end function;
ignorable(print-rooms);

define function part1 (rooms :: <table>) => (answer)
  print-rooms(rooms);
  
  cross-recursive-path(rooms, 'T')
end function;

define function part2 (rooms :: <table>) => (answer)
  #f
end function;

run-day(12, part1, part2, parse: parse-rooms);
