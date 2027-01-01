Module: day12
Synopsis: Advent of Code 2026, day 12.

define class <room> (<object>)
  constant slot room-id :: <character>,
    required-init-keyword: id:;
  constant slot recursive-tiles :: <sequence>,
    required-init-keyword: recursive-tiles:;
  constant slot mundane-tiles :: <sequence>,
    required-init-keyword: mundane-tiles:;
    
  constant slot doorway-distances-per-level :: <stretchy-vector> =
    make(<stretchy-vector>);
end class;

define function edge-position? (room :: <room>, position :: <point>)
 => (edge? :: <boolean>)
  position.x = 0 | position.y = 0
  | position.x = room.width - 1 | position.y = room.height - 1
end function;

define method doorway-distances-at-level (room :: <room>, level :: <integer>)
 => (doorway-distances :: <equal-table>)
  element(room.doorway-distances-per-level, level, default: #f)
  | (room.doorway-distances-per-level[level] := make(<equal-table>))
end method;

define function add-doorway-distance
    (room :: <room>,
     level :: <integer>,
     from-point :: <list>,
     to-point :: <list>,
     distance :: <integer>)
 => ()
  let doorway-distances = doorway-distances-at-level(room, level);

  // We actually don't need to store in both directions
  // unless we optimize the search more...
  for (pair in vector(pair(from-point, to-point),
                      pair(to-point, from-point)))
    let distances =
      element(doorway-distances, pair.head, default: #f)
      | (doorway-distances[pair.head] := make(<equal-table>));
    
    distances[pair.tail] := distance;
  end for;
end function;

define method initialize (room :: <room>, #key) => ()
  next-method();
  
  local method add-distance (from-point :: <point>,
                             to-point :: <point>,
                             distance :: <integer>)
         => ()
    add-doorway-distance(room, 0, list(from-point), list(to-point), distance);
  end method;

  for (from-coordinate in perimeter(room.width, room.height))
    if (mundane-tile-is-clear-at-point?(room, from-coordinate))
      breadth-first-search(
        from-coordinate,
        points-surrounding,
        visit?: method (position, depth)
          mundane-tile-is-clear-at-point?(room, position)
        end,
        stop-at?: method (depth, position)
          if (edge-position?(room, position) & position ~= from-coordinate)
            add-distance(from-coordinate, position, depth);
          end if;
          #f
        end);
    end if;
  end for;
end method;
  
define method width (room :: <room>) => (room-width :: <integer>)
  room.mundane-tiles[0].size
end method;

define method height (room :: <room>) => (room-height :: <integer>)
  room.mundane-tiles.size
end method;

define function mundane-tile-for-point (room :: <room>, coordinate :: <point>)
 => (tile :: <character>)
  if (coordinate.x < 0 | coordinate.x >= room.width
      | coordinate.y < 0 | coordinate.y >= room.height)
    '#'
  else
    room.mundane-tiles[coordinate.y][coordinate.x]
  end if
end function;

define function recursive-tile-for-point (room :: <room>, coordinate :: <point>)
 => (tile :: <character>)
  if (coordinate.x < 0 | coordinate.x >= room.width
      | coordinate.y < 0 | coordinate.y >= room.height)
    '#'
  else
    room.recursive-tiles[coordinate.y][coordinate.x]
  end if
end function;

define function mundane-tile-is-clear-at-point?
    (room :: <room>,
     position :: <point>)
 => (clear? :: <boolean>)
  mundane-tile-for-point(room, position) = '.'
end function;

define function cross-distance
    (room :: <room>, level :: <integer>, from :: <list>, to :: <list>)
 => (distance :: false-or(<integer>))
  let distances = element(doorway-distances-at-level(room, level), from, default: #f);
  distances & element(distances, to, default: #f)
end function;

define method point-in-direction
    (coordinate :: <point>,
     direction :: <integer>)
 => (new-coordinate :: <point>)
  select (direction)
    $right  => point(coordinate.x + 1, coordinate.y);
    $bottom => point(coordinate.x, coordinate.y + 1);
    $left   => point(coordinate.x - 1, coordinate.y);
    $top    => point(coordinate.x, coordinate.y - 1);
  end select
end method;

define method point-in-direction
    (coordinate :: <list>,
     direction :: <integer>)
 => (new-coordinate :: <list>)
  map(rcurry(point-in-direction, direction), coordinate)
end method;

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
            pq-push!(agenda, new-depth + cost(next-node),
                     pair(next-node, new-depth));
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

  
define method wrapped-into-room (room :: <room>, position :: <point>)
 => (position :: <point>)
  point(modulo(position.x, room.width), modulo(position.y, room.height))
end method;

define method wrapped-into-room (room :: <room>, position :: <list>)
 => (position :: <list>)
  map(curry(wrapped-into-room, room), position)
end method;

define method pulled-into-room (room :: <room>, position :: <point>)
 => (position :: <point>)
  point(max(0, min(position.x, room.width - 1)),
        max(0, min(position.y, room.height - 1)))
end method;

define method pulled-into-room (room :: <room>, position :: <list>)
 => (position :: <list>)
  map(curry(pulled-into-room, room), position)
end method;

define method sides-adjacent-to-point (room :: <room>, coordinate :: <point>)
 => (sides :: limited(<vector>, of: <perimeter-side>))
  collecting (as limited(<vector>, of: <perimeter-side>))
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
  
define method sides-adjacent-to-point (room :: <room>, coordinate :: <list>)
 => (sides :: <sequence>)
  let top-point = coordinate.head;
  let sides = sides-adjacent-to-point(room, top-point);
    
  let rest = coordinate.tail;
  unless (empty?(rest))
    sides := intersection(sides, sides-adjacent-to-point(room, rest));
  end unless;
    
  sides
end method;

define function exits-reachable-from-entry
    (room :: <room>, level :: <integer>, entry :: <list>)
 => (exits :: <sequence>)
  let distances-from-entry =
    element(doorway-distances-at-level(room, level), entry, default: #f);

  // `distances-from-entry` maps exits to distances.
  // We just want the list of exits.
  if (distances-from-entry)
    key-sequence(distances-from-entry)
  else
    #[]
  end if
end function;

define function build-recursive-paths (rooms :: <table>,
                                       room-id-to-recurse :: <character>,
                                       level :: <integer>)
 => ()
  let lower-level = level - 1;
  let upper-room :: <room> = rooms[room-id-to-recurse];

  local method add-distance (from-point :: <list>,
                             to-point :: <list>,
                             distance :: <integer>)
         => ()
    add-doorway-distance(upper-room,
                         level,
                         from-point,
                         to-point,
                         distance);
  end method;
  
  local method exit-before-step (from-position :: <point>,
                                 to-position :: <point>,
                                 lower-entry :: <list>)
         => (from-exit :: <list>)
    // The direction we moved in the _upper_ coordinate system.
    let step = to-position - from-position;
    
    // But! That direction is the same in the _lower_ coordinate
    // system, so we can use it to step one space back.
    
    map(method (entry-point :: <point>)
          wrapped-into-room(upper-room, entry-point - step)
        end,
        lower-entry)
  end method;
  
  // A 'node' in this search is a <list>,
  // Element 0 is a point (a room-coordinate) in the upper-level
  // coordinate space (the room we're searching now).
  // The rest is a list-coordinate in the lower-level coordinate space
  // (inside the doorway we entered this recursive room from)
  // This also means they're valid list-coordinates in the upper
  // room's recursive list-coordinate space.
  local method nodes-surrounding (from-node :: <list>)
         => (nodes :: <vector>)
    let upper-coordinate :: <point> = from-node.head;
    let lower-room-id = recursive-tile-for-point(upper-room, upper-coordinate);
    
    if (lower-room-id = '#')
      // We're off the edge - no new lower room to enter.
      #[]
    else
      let lower-entry-coordinate = from-node.tail;
      let lower-room = rooms[lower-room-id];
    
      // We have a lower room, and the coordinate we stepped into it in
      // (the 'entry').
      // We're collecting the other lower rooms connected by a path from
      // the entry to any possible exit (and the entry we would step into).
      collecting (as <vector>)
        // First, which exits can we reach from this entrance?
        let possible-lower-exits =
          exits-reachable-from-entry(lower-room,
                                     lower-level,
                                     lower-entry-coordinate);
      
        for (lower-exit-coordinate in possible-lower-exits)
          for (side in sides-adjacent-to-point(lower-room,
                                               lower-exit-coordinate))
            let new-upper-coordinate =
              point-in-direction(upper-coordinate, side);
            let new-lower-room-id =
              recursive-tile-for-point(upper-room, new-upper-coordinate);
            let stepped-coordinate =
              point-in-direction(lower-exit-coordinate, side);

            if (new-lower-room-id = '#')
              // Leaving the building. There's no next room to wrap into, so
              // both points stay one step outside.
              collect(pair(new-upper-coordinate, stepped-coordinate));
            else
              let new-lower-room-coordinate =
                wrapped-into-room(lower-room, stepped-coordinate);
              let lower-room = rooms[new-lower-room-id];
              if (key-exists?(doorway-distances-at-level(lower-room,
                                                         lower-level),
                              new-lower-room-coordinate))
                collect(pair(new-upper-coordinate,
                             new-lower-room-coordinate));
              end if;
            end if;
          end for;
        end for;
      end collecting
    end if
  end method;
  
  for (side in $perimeter-side-values)
    for (from-upper-coordinate in
         perimeter(upper-room.width, upper-room.height, sides: vector(side)))

      let lower-room-id =
        recursive-tile-for-point(upper-room, from-upper-coordinate);
      let lower-room =
        rooms[lower-room-id];
      
      for (from-lower-coordinate in
           key-sequence(doorway-distances-at-level(lower-room, lower-level)))
        if (member?(side,
                    sides-adjacent-to-point(lower-room, from-lower-coordinate)))
          let start-node = pair(from-upper-coordinate, from-lower-coordinate);
          breadth-first-search(
            start-node,
            nodes-surrounding,
            work: method (from-node, to-node)
              // Unpack from-position and to-position from the head of the
              // coordinate lists - they're just points.
              // The tails stay as lists, in the lower room's system.
              let (from-position, from-entry) =
                values(from-node.head, from-node.tail);
              let (to-position, to-entry) =
                values(to-node.head, to-node.tail);
              
              let from-room-id =
                recursive-tile-for-point(upper-room, from-position);
              let from-room =
                rooms[from-room-id];
              
              // Work out the _exit_ - the last space in the
              // from-room, next to the to-room.
              let from-exit =
                exit-before-step(from-position, to-position, to-entry);
              
              cross-distance(from-room, lower-level, from-entry, from-exit) + 1
            end,
            stop-at?: method (depth, node)
              if (recursive-tile-for-point(upper-room, node.head) = '#')
                let end-node = pulled-into-room(upper-room, node);
                if (end-node ~= start-node)
                  // Remember to subtract the 1 -
                  // we don't step _out_.
                  add-distance(start-node, end-node, depth - 1);
                end if;
              end if;
              #f
            end);
        end if;
      end for;
    end for;
  end for;
end function;

// Each room's recursive and mundane tiles, side by side,
// then its doorway distances.
define function print-rooms (rooms :: <table>) => ()
  for (id in sort(key-sequence(rooms)))
    let room = rooms[id];

    format-out("Room %c:\n", room.room-id);
    for (recursive-row in room.recursive-tiles, mundane-row in room.mundane-tiles)
      format-out("  %s   %s\n", recursive-row, mundane-row);
    end for;
    format-out("\n");
    
    for (distances keyed-by from-point in doorway-distances-at-level(room, 0))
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
  // print-rooms(rooms);
  
  // 8 'recursive' expansions = 9 levels.
  // By the puzzle's text, the first one is not 'recursive'.
  let top-level :: <integer> = 9;
  let room = rooms['T'];
  
  for (level from 1 to top-level)
    for (room-id in key-sequence(rooms))
      build-recursive-paths(rooms, room-id, level);
    end for;
  end for;
  
  let minimum-distance = $maximum-integer;

  let upper-distances = doorway-distances-at-level(room, top-level);
  for (distances keyed-by from-node in upper-distances)
    for (distance keyed-by to-node in distances)
      if (member?($left, sides-adjacent-to-point(room, from-node))
          & member?($right, sides-adjacent-to-point(room, to-node)))
        minimum-distance := min(minimum-distance, distance);
      end if;
    end for;
  end for;
  
  minimum-distance
end function;

define function part2 (rooms :: <table>) => (answer)
  // There's no part2? There's no part 2!
  #f
end function;

run-day(12, part1, part2, parse: parse-rooms);
