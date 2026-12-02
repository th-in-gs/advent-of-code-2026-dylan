Module: day01
Synopsis: Advent of Code 2026, day 1.

define constant <count-table> = limited(<table>, of: <bit-set>);

define function parse (text :: <string>) => (idsByCount :: <count-table>)
  let lines = input-lines(text);
  
  let countedIds = make(<table>);
  
  for (line in lines)
    let id = string-to-integer(line);
    countedIds[id] := element(countedIds, id, default: 0) + 1
  end for;

  
  let idsByCount = make(<count-table>);
  for (count keyed-by id in countedIds)
    idsByCount[count] := set-add!(element(idsByCount, count, default: make(<bit-set>)), id);
  end for;
  
  idsByCount
end function;

define function part1 (idsByCount :: <count-table>) => (answer)
  let firstThreeIdsMultiplied = 1;
  let countOfIdsSeen = 0;
  for (count in sort(key-sequence(idsByCount), test: \>), until: countOfIdsSeen = 3)
    for (number in idsByCount[count], until: countOfIdsSeen = 3)
      inc!(countOfIdsSeen);
      firstThreeIdsMultiplied := firstThreeIdsMultiplied * number;
    end for;
  end for;
    
  firstThreeIdsMultiplied
end function;

define function part2 (idsByCount :: <count-table>) => (answer)
  let firstThreeIdsMultiplied = 1;
  let countOfIdsSeen = 0;
  for (count in sort(key-sequence(idsByCount), test: \<), until: countOfIdsSeen = 3)
    for (number in idsByCount[count], until: countOfIdsSeen = 3)
      inc!(countOfIdsSeen);
      firstThreeIdsMultiplied := firstThreeIdsMultiplied * number;
    end for;
  end for;
    
  firstThreeIdsMultiplied
end function;

run-day(1, part1, part2, parse: parse);
