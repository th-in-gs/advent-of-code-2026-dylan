Module: day04
Synopsis: Advent of Code 2026, day 4.

define function find-repeater (potential-repeater :: <string>, rest-of-sequence :: <string>)
  => (repeater :: <string>)
  debug-log-line("Test: %=", potential-repeater);
  
  if (rest-of-sequence.size > 0)
    local method matches-at? (i :: <integer>) => (matches? :: <boolean>)
      let character-in-sequence = rest-of-sequence[i];
      character-in-sequence = potential-repeater[modulo(i, potential-repeater.size)]
      | character-in-sequence = '?'
    end method;

    if (potential-repeater.size > 0 & every?(matches-at?, range(below: rest-of-sequence.size)))
      potential-repeater
    else
      let ch = rest-of-sequence[0];
    
      select (ch)
        ('r', 'o', 'y', 'g', 'b', 'v') =>
          find-repeater(add(potential-repeater, ch),
                        copy-sequence(rest-of-sequence, start: 1));
        otherwise =>
          let repeaters = map-as(<vector>,
                                 method (ch)
                                   find-repeater(add(potential-repeater, ch),
                                                 copy-sequence(rest-of-sequence, start: 1));
                                 end method,
                                 "roygbv");
          let shortest = reduce1(
            method (a, b)
              if (b.size < a.size) b else a end
            end,
            repeaters);
          shortest; !g
          
      end select;
    end if;
  else
    potential-repeater
  end if;
end function;


define function fast-find-repeater (haystack :: <string>) => (repeater :: <string>)
  let repeater :: false-or(<string>) = #f;
  
  let haystack-size = haystack.size;
  let prefix :: <character> = haystack[0];
  
  for (potential-repeat-start :: <integer> from 1 below haystack-size, while: ~repeater)
    debug-log-line("%=", potential-repeat-start);
    
    // Search for a potential start to the repeat
    let probe-character = haystack[potential-repeat-start];
    if (prefix = '?' | probe-character = '?' | probe-character = prefix)
      
      // Test if this could be the repeat point
      let matches-so-far? :: <boolean> = #t;
      let potential-repeater :: <string> = copy-sequence(haystack, end: potential-repeat-start);
      for (test-cursor :: <integer> from potential-repeat-start below haystack-size, while: matches-so-far?)
        let repeater-index = modulo(test-cursor, potential-repeat-start);
        let to-match = potential-repeater[repeater-index];
        let potential-match = haystack[test-cursor];
        
        debug-log-line("Testing: %= = %=", to-match, potential-match);

        if (to-match = '?' | potential-match = '?')
          if (potential-match ~= '?')
            // If we matched a concrete character, we need to save
            // this in the repeat pattern - the next time we check
            // this part of the pattern, it has to match.
            potential-repeater[repeater-index] := potential-match;
          end if;
        else
          // Both 'sides' of the comparison are concrete characters.
          // They need to match.
          matches-so-far? := (to-match = potential-match);
        end if;
      end for;
      
      if (matches-so-far?)
        // We tested the entire string and the repeat works!
        repeater := potential-repeater;
      end if;
      
      // We could be a little faster by jumping to the next instance
      // of the prefix character if we encountered it during the match.
      // Or even keep track of the next instance of the repeat start?...
    end if;
  end for;
  
  repeater | haystack
end function;


define function part1 (text :: <string>) => (answer)
  let number-of-instructions :: <integer> = 0;
  
  for (line in input-lines(text))
    debug-log-line("Input: %=", line);

    //let repeater :: <string> = find-repeater("", line);
    let repeater :: <string> = fast-find-repeater(line);

    debug-log-line("Output: %=", repeater);

    number-of-instructions := number-of-instructions + repeater.size;
  end for;
  
  number-of-instructions
end function;

define function part2 (text :: <string>) => (answer)
  let input = join(input-lines(text), "");
  
  debug-log-line("Input: %=", input);
                    
  let repeater = fast-find-repeater(input);
  debug-log-line("Output: %=", repeater);
  
  repeater.size
end function;

run-day(4, part1, part2);
