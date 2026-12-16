Module: dylan-user

define library day11
  use common-dylan;
  use io;                  // format, format-out, streams
  use strings;             // split, strip, join, starts-with?, ...
  use collections;         // table-extensions, bit-vector, ...
  use generic-arithmetic;
  use big-integers;
  use collection-extensions; // collection-utilities, sequence-utilities, heap
  use aoc;                 // shared helpers in common/
  use toolbox;             // your own shared code in days/toolbox/
end library day11;

define module day11
  // Fast 62-bit fixnum arithmetic (overflow signals an error).
  // For 128-bit integers, swap this line for: use generic-arithmetic-common-dylan;
  use common-dylan;
  use format;
  use format-out;
  use streams;             // with-output-to-string, read-line, ...
  use transcendentals;     // sqrt, sin, log, ...
  use strings;
  use table-extensions;
  use set;                 // <object-set>
  use collectors;          // collecting, collect, ...
  use collection-utilities; // key-exists?, ...
  use print;               // print-object, to define for your own classes
  use aoc;
  use toolbox;
  use sequence-utilities, import: { choose-map };
  use subseq;
end module day11;
