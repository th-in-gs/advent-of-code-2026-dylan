Module: day05
Synopsis: Advent of Code 2026, day 5.

define function digit-to-integer (digit :: <character>) => (value :: <integer>)
  as(<integer>, digit) - as(<integer>, '0')
end function;

define function press-button (display :: <integer>, label :: <string>) => (new-display :: <integer>)
  select (label.size)
    3 => // Must be just a digit (e.g. [5])
      display * 10 + digit-to-integer(label[1]);
    4 => // Operator plus digit. - only multiply and truncating divide.
      select (label[1])
        '*' => display * digit-to-integer(label[2]);
        '/' => floor/(display, digit-to-integer(label[2]));
      end select;
    5 => // [oct]
      string-to-integer(integer-to-string(display, base: 8), base: 10);
    6 => // [bksp] or [A->B]
      select (label[1])
        'b' => floor/(display, 10);
        otherwise =>
          string-to-integer(map(method (c :: <character>) if (c == label[1]) label[4] else c end end,
                                integer-to-string(display)));
      end select;
  end select
end function;

define function run-sequence (button-presses :: <list>) => (display :: <integer>)
  reduce(press-button, 0, button-presses)
end function;

define function all-orders-of (items :: <sequence>, length :: <integer>) => (sequences :: <list>)
  let item-sequences = list(#());

  for(i from 1 to length)
    item-sequences := concatenate!(item-sequences,
                                   (flat-map(method (item-sequence :: <list>)
                                               map-as(<list>, rcurry(pair, item-sequence), items)
                                             end,
                                             item-sequences)));
  end for;

  item-sequences
end function;

define function all-orders-of-under (items :: <sequence>, under :: <integer>) => (sequences :: <list>, numbers :: <object-set>)

  // Potential optimization: instead of storing outputs and sequences
  // separately, store a table of outputs -> sequence. Then we only need to
  // press-button on the existing output when we try to
  // extend a sequence.
  
  let seen-outputs = make(<object-set>);
  seen-outputs := add!(seen-outputs, 0);
  let previously-new-sequences = list(#());
  
  let item-sequences = collecting()
    while (previously-new-sequences.size > 0)
      let new-sequences = collecting()
        for (sequence in previously-new-sequences)
          for (item in items)
            let new-sequence = concatenate(sequence, list(item));
            let output = run-sequence(new-sequence);
            if (output < under & ~member?(output, seen-outputs))
              collect(new-sequence);
              seen-outputs := add!(seen-outputs, output);
            end if;
          end for;
        end for;
      end collecting;
    
      if(new-sequences.size > 0)
        do(method (x) collect(x) end, new-sequences);
      end if;
      
      previously-new-sequences := new-sequences;
    end while;
  end collecting;
  
  values(item-sequences, seen-outputs)
end function;

define function part1 (text :: <string>) => (answer :: <integer>)
  let operations = split(strip(text), ' ');

  debug-log-line("Operations: %=", operations);

  let all-orders = all-orders-of(operations, 3);
  
  debug-log-line("Orders: %=", all-orders);
  
  let outputs = make(<table>);
  
  for(sequence in all-orders)
    let answer = run-sequence(sequence);
    if(~element(outputs, answer, default: #f))
      outputs[answer] := sequence;
    end if;
  end for;

  when-debugging
    for (key in sort(key-sequence(outputs)))
      debug-log-line("%d: %=", key, outputs[key]);
    end for;
  end when-debugging;

  reduce(\+, 0, key-sequence(outputs))
end function;

define function part2 (text :: <string>) => (answer :: <integer>)
  let operations = split(strip(text), ' ');

  let (all-orders, all-outputs) = all-orders-of-under(operations, 10000);

  reduce(\+, 0, key-sequence(all-outputs))
end function;

run-day(5, part1, part2);
