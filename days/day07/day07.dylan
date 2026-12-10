Module: day07
Synopsis: Advent of Code 2026, day 7.

define function string-to-instruction-table (text :: <string>) => (instructions :: <string-table>)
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

define function old-part1 (text :: <string>) => (coordinates :: false-or(<sequence>))
  resolve("SHOVEL", string-to-instruction-table(text))
end function;


// The above method (even the significant complexified version with the
// extra 'generated' instructions) doesn't work for part 2.

define class <point> (<object>)
  constant slot x :: <integer> = 0, init-keyword: x:;
  constant slot y :: <integer> = 0, init-keyword: y:;
end class;

define function point(x :: <integer>, y :: <integer>) => (point :: <point>)
  make(<point>, x: x, y: y)
end function;

define method as (class == <point>, v :: <sequence>) => (point :: <point>)
  make(<point>, x: v[0], y: v[1])
end method;

define method \= (a :: <point>, b :: <point>) => (equal? :: <boolean>)
  a.x = b.x & a.y = b.y
end method;

define method value-hash (p :: <point>, state) => (id :: <integer>, state)
  value-hash(vector(p.x, p.y), state)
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

define function string-to-equations (text :: <string>) => (equations :: <object-set>)
  let lines = input-lines(text);
  
  let equations = collecting (as <object-set>)
    for (line in lines)
      let tokens = split(line, ' ');
    
      select (tokens[2] by \=)
        "at" =>
          // 0 1  2  3
          // A is at VECTOR
          // A = VECTOR
          collect(
            tabling(<equal-table>,
                    tokens[0] => 1,
                    '=' => as(<point>, map(string-to-integer, split(tokens[3], ','))))
          );
        "between" =>
          // 0 1  2       3 4   5
          // A is between B and C
          // A = (B + C) / 2
          // 2A = B + C;
          // 2A - B - C = 0 (Origin).
          collect(
            tabling(<equal-table>,
                    tokens[0] => 2,
                    tokens[3] => -1,
                    tokens[5] => -1,
                    '=' => point(0, 0))
          );
        otherwise =>
          assert(tokens[3] = "from");
          // 0 1  2      3    4
          // A is VECTOR from B
          // A = B + VECTOR
          // A - B = VECTOR
          collect(
            tabling(<equal-table>,
                    tokens[0] => 1,
                    tokens[4] => -1,
                    '=' => as(<point>, map(string-to-integer, split(tokens[2], ','))))
          );
      end select;

    end for;
  end collecting;

  equations
end function;

define function eliminate(equation :: <equal-table>, pivot :: <equal-table>, name :: <string>) => (eliminated :: <equal-table>)
  let pivot-name-coefficient = pivot[name];
  let equation-name-coefficient = equation[name];

  let scaled-equation = map(curry(\*, pivot-name-coefficient), equation);

  for (coefficient keyed-by key in pivot)
    let scaled-equation-coefficient = element(scaled-equation, key, default: 0);
    scaled-equation[key] := scaled-equation-coefficient - (equation-name-coefficient * coefficient);
    if(scaled-equation[key] = 0)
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
  
  map(rcurry(divide-by, equation-gcd), scaled-equation)
end function;

define function solve (equations :: <object-set>, token :: <string>) => (coordinates :: false-or(<point>))
  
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
      
      debug-log-line("%=", pivots);
    end if;
  end for;
  
  debug-log-line("%=", pivots);
  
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

define function part1 (text :: <string>) => (coordinates :: false-or(<point>))
  solve(string-to-equations(text), "SHOVEL")
end function;


define function part2 (text :: <string>) => (coordinates :: false-or(<point>))
  solve(string-to-equations(text), "X")
end function;

run-day(7, part1, part2);
