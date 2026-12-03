Module: day02
Synopsis: Advent of Code 2026, day 2.

define function distance-travelled (waypoints :: <string>) => (distance :: <integer>)
  let distance :: <integer> = 0;
  
  let waypoint-order = "roygbv";
  let waypoint-kind-count = waypoint-order.size;
  
  let waypoint-cursor :: <integer> = 0;
  for (ch in waypoints, until: ch = '\n')
    debug-log("%c", ch);
      
    while (begin
        waypoint-cursor := modulo(waypoint-cursor + 1, waypoint-kind-count);
        inc!(distance);
          
        ch ~= waypoint-order[waypoint-cursor]
      end)
    end while;
  end for;

  debug-log("\n");

  distance
end function;

define function part1 (text :: <string>) => (answer)
  distance-travelled(text)
end function;

define function part2 (text :: <string>) => (answer)
  // Just sort the letters into this order?...
  // "rvbgyo"
  // Do we need to then check that the end -> start move isn't more than any
  // others if not all the letters re available?
  // No, because we always start on 'r'.
  
  let order = tabling('r' => 1, 'v' => 2, 'b' => 3, 'g' => 4, 'y' => 5, 'o' => 6);
  
  let sortedPath = sort(strip(text), test: method (lhs, rhs) order[lhs] < order[rhs] end);
  
  debug-log("sortedPath: %=", sortedPath);
  
  distance-travelled(sortedPath)
end function;

debug-log-line("%=", part2("vrvbvg"));
debug-log-line("%=", part2("groovyyoyo"));
debug-log-line("%=", part2("roygbvroygbvroygbv"));

run-day(2, part1, part2);
