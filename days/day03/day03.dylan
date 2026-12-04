Module: day03
Synopsis: Advent of Code 2026, day 3.

define function count-squares (text :: <string>) => (answer)
  let square-count :: <integer> = 0;

  let lines = input-lines(text);
  let field-height = lines.size;

  for (line in lines, top-index from 0)
    let line-length = line.size;
    let left-index :: <integer> = 0;

    while (left-index < line-length)
      // Look for a '#' that could be the top left of a square.
      while (left-index < line-length & line[left-index] ~= '#')
        inc!(left-index);
      end while;

      // If we have found a '#'.
      if (left-index < line-length)
        // We can only have squares as wide as the remaining
        // vertical space.
        let max-right = min(left-index + (field-height - top-index), line-length);

        // Look for the next '#'.
        let right-index :: <integer> = left-index + 1;
        while (right-index < max-right)
          while (right-index < max-right & line[right-index] ~= '#')
            inc!(right-index);
          end while;

          // If we found a potential top-right '#'.
          if (right-index < max-right)
            // Is the square small enough to fit in the remaining
            // vertical space of the field?
            let square-width = right-index - left-index;
            let bottom-index = top-index + square-width;

            if (bottom-index < field-height)
              let bottom-line = lines[bottom-index];

              if (bottom-line[left-index] = '#' &
                  bottom-line[right-index] = '#')
                inc!(square-count);
              end if;
            end if;
          end if;

          inc!(right-index);
        end while;
      end if;

      inc!(left-index);
    end while;
  end for;

  square-count
end function;

define function count-squares-in-any-orientation (text :: <string>) => (answer)
  // The idea here is to look for hashes, then look at all hashes
  // in a rectangle to the right and below that might be point 2
  // of a square.
  let square-count :: <integer> = 0;

  let lines = input-lines(text);

  let height = lines.size;
  let width = lines[0].size;

  local method character-at-point (x :: <integer>, y :: <integer>) => (ch :: <character>)
    lines[y][x]
  end method;

  local method on-grid? (x :: <integer>, y :: <integer>) => (on? :: <boolean>)
    x >= 0 & x < width & y >= 0 & y < height
  end method;

  for (y-1 :: <integer> from 0 below height - 1)
    for (x-1 :: <integer> from 0 below width - 1)
      if (character-at-point(x-1, y-1) = '#')
        // Search the square to the right and below for potential
        // corner 2
        for (y-2 :: <integer> from y-1 below height)
          for (x-2 :: <integer> from x-1 + 1 below width)
            // From x-1 + 1 because if the second corner is directly below the first, we'd already have found the square.
            if (character-at-point(x-2, y-2) = '#')
              // We've found potential corner two!
              // Now, we 'just' need to check the other two corners.
              let x-3 = x-2 - (y-2 - y-1);
              let y-3 = y-2 + (x-2 - x-1);
              if (on-grid?(x-3, y-3) & character-at-point(x-3, y-3) = '#')
                let x-4 = x-1 - (y-2 - y-1);
                let y-4 = y-1 + (x-2 - x-1);
                if (on-grid?(x-4, y-4) & character-at-point(x-4, y-4) = '#')
                  debug-log("1: %d, %d\n", x-1, y-1);
                  debug-log("2: %d, %d\n", x-2, y-2);
                  debug-log("3: %d, %d\n", x-3, y-3);
                  debug-log("4: %d, %d\n", x-4, y-4);
                  debug-log("\n");
                  inc!(square-count);
                end if;
              end if;
            end if;
          end for;
        end for;
      end if;
    end for;
  end for;

  square-count
end function;

define function part1 (text :: <string>) => (answer)
  count-squares(text)
end function;

define function part2 (text :: <string>) => (answer)
  count-squares-in-any-orientation(text)
end function;

run-day(3, part1, part2);
