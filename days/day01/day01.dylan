Module: day01
Synopsis: Advent of Code 2026, day 1.

define constant <count-table> = limited(<table>, of: <bit-set>);

define function parse (text :: <string>) => (ids-by-count :: <count-table>)
  let lines = input-lines(text);
  
  let counted-ids = make(<table>);
  
  for (line in lines)
    let id = string-to-integer(line);
    counted-ids[id] := element(counted-ids, id, default: 0) + 1
  end for;

  
  let ids-by-count = make(<count-table>);
  for (count keyed-by id in counted-ids)
    ids-by-count[count] := set-add!(element(ids-by-count, count, default: make(<bit-set>)), id);
  end for;
  
  ids-by-count
end function;

define function part1 (ids-by-count :: <count-table>) => (answer)
  let first-three-ids-multiplied = 1;
  let count-of-ids-seen = 0;
  for (count in sort(key-sequence(ids-by-count), test: \>), until: count-of-ids-seen = 3)
    for (number in ids-by-count[count], until: count-of-ids-seen = 3)
      inc!(count-of-ids-seen);
      first-three-ids-multiplied := first-three-ids-multiplied * number;
    end for;
  end for;
    
  first-three-ids-multiplied
end function;

define function part2 (ids-by-count :: <count-table>) => (answer)
  let first-three-ids-multiplied = 1;
  let count-of-ids-seen = 0;
  for (count in sort(key-sequence(ids-by-count), test: \<), until: count-of-ids-seen = 3)
    for (number in ids-by-count[count], until: count-of-ids-seen = 3)
      inc!(count-of-ids-seen);
      first-three-ids-multiplied := first-three-ids-multiplied * number;
    end for;
  end for;
    
  first-three-ids-multiplied
end function;

run-day(1, part1, part2, parse: parse);
