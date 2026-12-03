Module: day01
Synopsis: Advent of Code 2026, day 1.

define constant <count-table> = limited(<table>, of: <bit-set>);

define function parse (text :: <string>) => (ids-by-count :: <count-table>)
  let lines = input-lines(text);
  
  let counted-ids = make(<table>);
  
  for (line in lines)
    let id = string-to-integer(line);
    counted-ids[id] := element(counted-ids, id, default: 0) + 1;
  end for;

  let ids-by-count = make(<count-table>);
  for (count keyed-by id in counted-ids)
    ids-by-count[count] := set-add!(element(ids-by-count, count, default: #f) | make(<bit-set>), id);
  end for;
  
  ids-by-count
end function;

define function product-of-ids
    (ids-by-count :: <count-table>,
     number-to-multiply :: <integer>,
     #key after-sorting-with-test :: <function> = \>)
 => (product :: <integer>)  let ids-multiplied :: <integer> = 1;
  let count-of-ids-seen :: <integer> = 0;
  for (count in sort(key-sequence(ids-by-count), test: after-sorting-with-test), until: count-of-ids-seen = number-to-multiply)
    for (number in ids-by-count[count], until: count-of-ids-seen = number-to-multiply)
      inc!(count-of-ids-seen);
      ids-multiplied := ids-multiplied * number;
    end for;
  end for;
    
  ids-multiplied
end function;

define function part1 (ids-by-count :: <count-table>) => (answer)
  product-of-ids(ids-by-count, 3)
end function;

define function part2 (ids-by-count :: <count-table>) => (answer)
  product-of-ids(ids-by-count, 3, after-sorting-with-test: \<)
end function;

run-day(1, part1, part2, parse: parse);
