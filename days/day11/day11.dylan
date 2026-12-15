Module: day11
Synopsis: Advent of Code 2026, day 11.

define class <machine> (<object>)
  slot accumulator :: <integer>;
end class;

define function run-instruction(machine :: <machine>, instruction-text :: <string>) => (accumulator :: <integer>)
  let instruction = split(instruction-text, ' ');

  block(break)
    if(instruction.size > 5)
      if(instruction[7][0] = '<')
        if(machine.accumulator > string-to-integer(instruction[8]))
          break();
        end if
      else
        if(machine.accumulator < string-to-integer(instruction[8]))
          break();
        end if;
      end if;
    end if;
    
    if(instruction[3][0] = '+')
      machine.accumulator := machine.accumulator + string-to-integer(instruction[4]);
    else
      machine.accumulator := string-to-integer(instruction[2]) - machine.accumulator;
    end if;
  end block;
  
  machine.accumulator
end function;


define function part1 (text :: <string>) => (answer)
  let machine = make(<machine>);
  machine.accumulator := 2026;
  for(line in input-lines(text))
    run-instruction(machine, line);
  finally
    machine.accumulator
  end for
end function;

define function part2 (text :: <string>) => (answer)
  "TODO"
end function;

run-day(11, part1, part2);
