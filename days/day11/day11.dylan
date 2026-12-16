Module: day11
Synopsis: Advent of Code 2026, day 11.

define class <machine> (<object>)
  slot accumulator :: <integer>;
end class;

define method run-instruction (machine :: <machine>, instruction-text :: <string>) => (accumulator :: <integer>)
  let instruction = split(instruction-text, ' ');

  block(break)
    if(instruction.size > 5)
      if(instruction[7][0] = '<')
        if(machine.accumulator >= string-to-integer(instruction[8]))
          break();
        end if
      else
        if(machine.accumulator <= string-to-integer(instruction[8]))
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
end method;

define class <reverse-machine> (<object>)
  slot accumulators :: <vector>
end class;

define method accumulator-setter (new-accumulator :: <integer>, machine :: <reverse-machine>) => (new-accumulator :: <integer>)
  machine.accumulators := vector(new-accumulator);
  new-accumulator
end method;

define method run-instruction (machine :: <reverse-machine>, instruction-text :: <string>) => (accumulators :: <vector>)
  let instruction = split(instruction-text, ' ');
  
  debug-log-line(">Instruction: %=", instruction);
  
  // Do the 'reverse of the instruction'
  let new-accumulators = if(instruction[3][0] = '+')
    map(rcurry(\-, string-to-integer(instruction[4])), machine.accumulators)
  else
    map(curry(\-, string-to-integer(instruction[2])), machine.accumulators)
  end if;
  
  debug-log-line(">New: %=", new-accumulators);

  machine.accumulators :=
    if(instruction.size > 5)
      // Filter the calculated values based on which ones would've
      // been chosen by the `if`.
      // Filter from new-accumulators based on head, filter from existing
      // accumulators based on tail.
      let operators = select(instruction[7][0])
        '<' => pair(\<, \>=);
        '>' => pair(\>, \<=);
      end select;
    
      concatenate(
        choose(rcurry(operators.head, string-to-integer(instruction[8])), new-accumulators),
        choose(rcurry(operators.tail, string-to-integer(instruction[8])), machine.accumulators)
      )
    else
      new-accumulators;
    end if;
  
  debug-log-line(">Processed: %=", machine.accumulators);

  machine.accumulators
end method;

define class <reverse-range-machine> (<object>)
  slot accumulators :: <vector>;
end class;

define method accumulator-setter (new-accumulator :: <integer>, machine :: <reverse-range-machine>) => (new-accumulator :: <integer>)
  machine.accumulators := vector(range(from: new-accumulator, to: new-accumulator));
  new-accumulator
end method;

define function consolidate-ranges (ranges :: <vector>) => (consolidated-ranges :: <vector>)
  if(ranges.size > 1)
    let sorted-ranges = sort(ranges, test: on-result-of(\<, first));
  
    collecting(as <vector>)
      let new-range = sorted-ranges[0];
      for(current-range in subsequence(sorted-ranges, start:1))
        if (new-range)
          if (current-range.first <= (new-range.last + 1))
            new-range := range(from: new-range.first, to: current-range.last);
          else
            collect(new-range);
            new-range := current-range;
          end if;
        else
          new-range := current-range;
        end if;
      end for;
      if(new-range)
        collect(new-range);
      end if;
    end collecting
  else
    ranges
  end if
end function;

// Make an 'ascending' range from two ends (inclusive).
define function range-between (a :: <integer>, b :: <integer>) => (r :: <range>)
  range(from: min(a, b), to: max(a, b))
end function;

define method run-instruction (machine :: <reverse-range-machine>, instruction-text :: <string>) => (accumulators :: <vector>)
  let instruction = split(instruction-text, ' ');
  debug-log-line(">Instruction: %=", instruction);
  
  let arithmetic = select(instruction[3][0])
    '+' => rcurry(\-, string-to-integer(instruction[4]));
    '-' => curry(\-, string-to-integer(instruction[2]));
  end select;
  let new-accumulators =
    map(combine-results-of-applying(on-result-of(range-between, arithmetic), first, last),
        machine.accumulators);
  
  debug-log-line(">New: %=", new-accumulators);

  machine.accumulators :=
    if(instruction.size > 5)
      let threshold = string-to-integer(instruction[8]);
      
      // Filter the calculated values based on which ones would've
      // been chosen by the `if`.
      // Filter from new-accumulators based on head, filter from existing
      // accumulators based on tail.
      // Ranges 'from' with no 'to' are infinite.
      // With 'by: -1' they run infinitely 'backwards'.
      let intersectors = select(instruction[7][0])
        '<' => pair(range(from: threshold - 1, by: -1), range(from: threshold));
        '>' => pair(range(from: threshold + 1), range(from: threshold, by: -1));
      end select;
    
      let filtered-accumulators = concatenate(
        choose-map(complement(empty?), rcurry(intersection, intersectors.head), new-accumulators),
        choose-map(complement(empty?), rcurry(intersection, intersectors.tail), machine.accumulators)
      );
      
      consolidate-ranges(filtered-accumulators)
    else
      new-accumulators;
    end;
  
  debug-log-line(">Processed: %=", machine.accumulators);
  machine.accumulators
end method;

define function part1 (text :: <string>) => (answer)
  let machine = make(<machine>);
  machine.accumulator := 2026;
  
  for(line in input-lines(text))
    run-instruction(machine, line);
  finally
    machine.accumulator
  end for
end function;

define function part2-non-range (text :: <string>) => (answer)
  let machine = make(<reverse-machine>);
  machine.accumulator := 2026;
  
  for(line in reverse(input-lines(text)))
    run-instruction(machine, line);
  end for;
  
  debug-log-line("%=", machine.accumulators);
  
  machine.accumulators.size
end function;
part2-non-range;

define function part2-range (text :: <string>) => (answer)
  let machine = make(<reverse-range-machine>);
  machine.accumulator := 2026;
  
  for(line in reverse(input-lines(text)))
    run-instruction(machine, line);
  end for;
  
  debug-log-line("%=", machine.accumulators);
  debug-log-line("(%d ranges)", machine.accumulators.size);
  
  reduce1(\+, map(size, machine.accumulators))
end function;

run-day(11, part1, part2-range);
