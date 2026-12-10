Module: day08
Synopsis: Advent of Code 2026, day 8.

define function read-from-position (stream :: <string-stream>, position :: <integer>, length :: <integer>) => (text :: <string>)

  let current-position = stream.stream-position;
  stream.stream-position := position;
  
  let ret = read(stream, length);
  
  stream.stream-position := current-position;

  ret
end function;

define function generate-password (seed :: <string>, start :: <integer>, length :: <integer>) => (password :: <string>)
  let required-length = start - 1 + length;

  let stream = make(<string-stream>, direction: #"input-output");
  write(stream, seed);
  let n :: <integer> = 1;
  while (stream.stream-size < required-length)
    let suffix = reverse(read-from-position(stream, n - 1, n));
    //debug-log-line("%=", suffix);
    write(stream, suffix);
    inc!(n);
  end while;

  debug-log-line("Solved in %d iterations.", n - 1);

  read-from-position(stream, start - 1, length)
end function;             

define function part1 (text :: <string>) => (answer)
  let lines = input-lines(text);
  let seed = split(lines[0], ' ')[1];
  let start = string-to-integer(split(lines[1], ' ')[2]);
  let length = string-to-integer(split(lines[2], ' ')[2]);
  
  debug-log-line("%=, %=, %=", seed, start, length);
  
  generate-password(seed, start, length)
end function;

define function seed-offset (length :: <integer>, offset :: <integer>) => (seed-position :: <integer>)
  if(offset <= length)
    offset
  else
    // See accompanying Numbers document for more details on formulas.
    // Uses triangular numbers, and has to 'invert' the formula.
    let L = offset - length;
    let un-triangulate :: <integer> = ceiling((sqrt(as(<double-float>, 8 * L + 1)) - 1.0d0) / 2.0d0);
    let re-triangulate :: <integer> = truncate/(un-triangulate * (un-triangulate + 1), 2);

    let N :: <integer> = un-triangulate;
    let I :: <integer> = un-triangulate - re-triangulate + L;

    let smaller-offset = N + (N - I);
    
    seed-offset(length, smaller-offset)
  end if
end function;

define function generate-password-efficient (seed :: <string>, start :: <integer>, length :: <integer>) => (password :: <string>)
  with-output-to-string (stream)
    let seed-length = seed.size;
    for (i from 0 below length)
      write-element(stream, seed[seed-offset(seed-length, start + i) - 1]);
    end for;
  end with-output-to-string
end function;

define function part2 (text :: <string>) => (answer)
  let lines = input-lines(text);
  let seed = split(lines[0], ' ')[1];
  let start = string-to-integer(split(lines[1], ' ')[2]);
  let length = string-to-integer(split(lines[2], ' ')[2]);
  
  start := start + 100000000000000;
  
  generate-password-efficient(seed, start, length)
end function;

run-day(8, part1, part2);
