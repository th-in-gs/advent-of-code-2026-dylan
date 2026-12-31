Module: day12
Synopsis: Advent of Code 2026, day 12.

define class <room> (<object>)
  constant slot room-id :: <character>,
    required-init-keyword: id:;
  constant slot recursive-tiles :: <sequence>,
    required-init-keyword: recursive-tiles:;
  constant slot mundane-tiles :: <sequence>,
    required-init-keyword: mundane-tiles:;
  slot doorway-distances :: <vector>;
end class;

define method initialize (room :: <room>, #key) => ()
  next-method();
  
  // The steps between each of $doorway-pairs, in order.
  // #f if they don't connect.
  local method find-doorway-distances (room :: <room>)
   => (distances :: <vector>)
    let open? = curry(mundane-tile-is-clear-at-point?, room);

    // In the order the sides are numbered: right, bottom, left, top.
    let doorways = vector(doorway-in-column(room, room.width - 1),
                          doorway-in-row(room, room.height - 1),
                          doorway-in-column(room, 0),
                          doorway-in-row(room, 0));

    map(method (doorway-pair)
          let from = doorways[doorway-pair[0]];
          let to = doorways[doorway-pair[1]];
          let (steps, reached)
            = breadth-first-search(from,
                                   points-surrounding,
                                   visit?: method (position, depth)
                                     open?(position)
                                   end,
                                   stop-at?: method (depth, position)
                                     position = to
                                   end);
          reached = to & steps
        end method,
        $doorway-pairs)
  end method;

  room.doorway-distances := find-doorway-distances(room);
end method;

define function width (room :: <room>) => (room-width :: <integer>)
  room.mundane-tiles[0].size;
end function;

define function height (room :: <room>) => (room-height :: <integer>)
  room.mundane-tiles.size;
end function;

// 0, 1, 2, 3 = right, bottom, left, top.
define constant $doorway-names = #["right", "bottom", "left", "top"];
define constant $doorway-pairs = #[#[0, 1], #[0, 2], #[0, 3], #[1, 2], #[1, 3], #[2, 3]];
define table $doorway-pair-index :: <equal-table>
  = { $doorway-pairs[0] => 0,
      $doorway-pairs[1] => 1,
      $doorway-pairs[2] => 2,
      $doorway-pairs[3] => 3,
      $doorway-pairs[4] => 4,
      $doorway-pairs[5] => 5 };
define constant $doorway-connections = #[2, 3, 0, 1];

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

define function doorway-in-column (room :: <room>, column :: <integer>) => (doorway :: <point>)
  let open? = curry(mundane-tile-is-clear-at-point?, room);
  find-element(map(curry(point, column), range(below: room.height)), open?)
end function;

define function doorway-in-row (room :: <room>, row :: <integer>) => (doorway :: <point>)
  let open? = curry(mundane-tile-is-clear-at-point?, room);
  find-element(map(rcurry(point, row), range(below: room.width)), open?)
end function;

define function cross-distance
    (room :: <room>, from :: <integer>, to :: <integer>)
 => (distance :: false-or(<integer>))
  let index = element($doorway-pair-index, sort(vector(from, to)), default: #f);
  index & room.doorway-distances[index]
end function;

define function point-in-direction
    (coordinate :: <point>,
     direction :: <integer>)
 => (point :: <point>)
  select(direction)
    0 => point(coordinate.x + 1, coordinate.y);
    1 => point(coordinate.x, coordinate.y + 1);
    2 => point(coordinate.x - 1, coordinate.y);
    3 => point(coordinate.x, coordinate.y - 1);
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

define function parse-rooms(text :: <string>) => (rooms :: <table>)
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


define function cross-recursive-path(rooms :: <table>,
                                     room-id-to-recurse :: <character>)
 => (path-length :: false-or(<integer>))
  let upper-room :: <room> = rooms[room-id-to-recurse];
  
  local method rooms-connect? (from :: <room>,
                               to :: <room>,
                               direction :: <integer>)
         => (connect? :: <boolean>)
    select (direction)
      0 => doorway-in-column(from, from.width - 1).y = doorway-in-column(to, 0).y;
      1 => doorway-in-row(from, from.height - 1).x = doorway-in-row(to, 0).x;
      2 => doorway-in-column(from, 0).y = doorway-in-column(to, to.width - 1).y;
      3 => doorway-in-row(from, 0).x = doorway-in-row(to, to.height - 1).x;
      otherwise => #f;
    end select
  end method;
  
  local method connected-rooms-for-point(position :: <point>,
                                         entry-side :: <integer>)
         => (rooms :: <vector>)
    // Which rooms are reachable?
    let current-room-id = recursive-tile-for-point(upper-room, position);
    let current-room = rooms[current-room-id];
                           
    collecting(as <vector>)
      for (direction in #[2, 3, 1, 0])
        let new-position = point-in-direction(position, direction);
        if (new-position.x < 0 & cross-distance(current-room, direction, entry-side))
          collect(vector(new-position, $doorway-connections[direction]));
        else
          let new-room-id = recursive-tile-for-point(upper-room, new-position);
        
          unless (new-room-id = '#')
            let new-room = rooms[new-room-id];
            if (rooms-connect?(current-room,
                               new-room,
                               direction))
              let work = cross-distance(current-room, direction, entry-side);
              if(work)
                collect(vector(new-position, $doorway-connections[direction]));
              end if
            end if
          end unless
        end if
      end for
    end collecting;
  end method;
  
  let minimum-distance = $maximum-integer;
  
  for(start from 0 below upper-room.recursive-tiles.size)
    let start-point = point(upper-room.recursive-tiles[start].size - 1,
                            start);
    let start-room-id = recursive-tile-for-point(upper-room, start-point);
    let start-room = rooms[start-room-id];
    
    // Nodes are pair-vectors of [position, entry direction]
    let (distance, final-node) =
      breadth-first-search(vector(start-point, 0),
                           method (node :: <vector>)
                             connected-rooms-for-point(node[0], node[1])
                           end,
                           stop-at?: method (_, node :: <vector>)
                             // We're past the past column.
                             // (not _arriving at_ because there might
                             // be another tile with a shorter cost?)
                             node[0].x = -1
                           end,
                           work: method (from-node, to-node)
                             let (from-position, from-entry) = apply(values, from-node);
                             let (to-position, to-entry) = apply(values, to-node);
    
                             let from-room-id = recursive-tile-for-point(upper-room, from-position);
                             let from-room = rooms[from-room-id];
                             
                             cross-distance(from-room, from-entry, $doorway-connections[to-entry]) + 1
                           end);
    
    if(final-node[0].x = -1 & distance < minimum-distance)
      minimum-distance := distance
    end if;
  end for;
  
  // Don't count the step _out_ of the door!
  (minimum-distance ~= $maximum-integer) & (minimum-distance  - 1)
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
    for (doorway-pair in $doorway-pairs, distance in room.doorway-distances)
      format-out("  %s-%s\t%3s\n",
                 $doorway-names[doorway-pair[0]],
                 $doorway-names[doorway-pair[1]],
                 distance);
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
