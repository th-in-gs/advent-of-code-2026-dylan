Module: day07
Synopsis: Advent of Code 2026, day 7.

define function parse (text :: <string>) => (instructions :: <string-table>)
  let lines = input-lines(text);
  let instructions = make(<string-table>);
  
  for (line in lines)
    let tokens = split(line, ' ');
    
    assert(tokens[1] = "is");
    
    instructions[tokens[0]] := add!(element(instructions, tokens[0], default: #f) | make(<stretchy-vector>), copy-sequence(tokens, start:2));
    
    debug-log-line("- %=: %=", tokens[0], instructions[tokens[0]]);
    
    if(tokens[3] = "from")
      let travel = map(string-to-integer, split(tokens[2], ','));
      travel := map(method (x) x * -1 end, travel);
      travel := map(integer-to-string, travel);
      let instruction = vector(join(travel, ","), "from", tokens[0]);

      instructions[tokens[4]] := add!(element(instructions, tokens[4], default: #f) | make(<stretchy-vector>), instruction);
      
      debug-log-line("+ %=: %=", tokens[4], instructions[tokens[4]]);
    end if;
    
    if (tokens[2] = "between")
      let between-location = join(sort(copy-sequence(tokens, start: 2)), "-");
      instructions[tokens[0]] := add!(
        element(instructions, tokens[0], default: #f) | make(<stretchy-vector>),
        vector("same-as", between-location)
      );
      instructions[between-location] := add!(
        element(instructions, between-location, default: #f) | make(<stretchy-vector>),
        vector("same-as", tokens[0])
      );
      
      instructions[tokens[3]] := add!(
        element(instructions, tokens[3], default: #f) | make(<stretchy-vector>),
        vector("twice", tokens[0], "from", tokens[5])
      );
      instructions[tokens[5]] := add!(
        element(instructions, tokens[5], default: #f) | make(<stretchy-vector>),
        vector("twice", tokens[0], "from", tokens[3])
      );
    end if;
  end for;
  
  instructions
end function;

define function look-up (token :: <string>, instructions :: <table>, tried :: <object-set>) => (instruction :: false-or(<sequence>))
  debug-log-line("Looking up %=", token);

  if(key-exists?(instructions, token))
    let potential-instructions = instructions[token];
  
    debug-log-line("potential-instructions: %=", potential-instructions);

    let instruction = block (return)
      for (potential-instruction in potential-instructions)
        if(~member?(potential-instruction, tried))
          return(potential-instruction);
        end if;
      end for;
    end block;
  
    tried := add!(tried, instruction);
    
    instruction
  else
    #f
  end if
end function;

define function resolve-internal (token :: <string>, instructions :: <table>, tried :: <string-table>, cache :: <string-table>) => (coordinates :: false-or(<sequence>))
  
  let resolved :: false-or(<sequence>) = element(cache, token, default: #f);
  
  if (~resolved & ~key-exists?(tried, token))
    tried[token] := #t;
  
    block (break)
      let tried-instructions = make(<object-set>);

      while(~resolved)
        let instruction = look-up(token, instructions, tried-instructions);
  
        if(instruction)
          debug-log-line("Resolving %=; %=", token, instruction);
  
          select (instruction[0] by \=)
            "same-as" =>
              resolved := resolve-internal(instruction[1], instructions, tried, cache);
            "at" =>
              resolved := map(string-to-integer, split(instruction[1], ','));
            "between" =>
              assert(instruction[2] = "and");
              let between-1 = resolve-internal(instruction[1], instructions, tried, cache);
              if(between-1)
                let between-2 = resolve-internal(instruction[3], instructions, tried, cache);
                if(between-2)
                  resolved := vector(truncate/(between-1[0] + between-2[0], 2),
                                     truncate/(between-1[1] + between-2[1], 2));
                end if;
              end if;
            "twice" =>
              let to = resolve-internal(instruction[1], instructions, tried, cache);
              if (to)
                let from = resolve-internal(instruction[3], instructions, tried, cache);
                if(from)
                  resolved := map(\+, from, map(curry(\*, 2), map(\-, to, from)));
                end if;
              end if;
            otherwise =>
              assert(instruction[1] = "from");
              let travel = map(string-to-integer, split(instruction[0], ','));
              let from-source = resolve-internal(instruction[2], instructions, tried, cache);
              if(from-source)
                resolved := map(\+, travel, from-source);
              end if;
          end select;
        else
          break();
        end if;
      end while;
    end block;

    remove-key!(tried, token);
  end if;
  
  if(resolved)
    cache[token] := resolved;
  end if;
  
  debug-log-line("Resolved %=", resolved);

  resolved
end function;

define function resolve (token :: <string>, instructions :: <table>) => (coordinates :: false-or(<sequence>))
  resolve-internal(token, instructions, make(<string-table>), make(<string-table>))
end function;

define function part1 (instructions :: <string-table>) => (coordinates :: <sequence>)
  resolve("SHOVEL", instructions)
end function;

define function part2 (instructions :: <string-table>) => (coordinates :: <sequence>)
  resolve("X", instructions)
end function;

run-day(7, part1, part2, parse: parse);
