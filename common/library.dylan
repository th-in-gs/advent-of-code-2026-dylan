Module: dylan-user

define library aoc
  use common-dylan;
  use io;
  use system;
  use strings;
  use collections;
  use big-integers;
  export aoc;
end library aoc;

define module aoc
  // Everything days can use from this library.
  create
    read-input, input-lines, <line-vector>, input-paragraphs,
    split-whitespace, parse-ints,
    run-day,
    <equal-table>, value-hash,
    <equal-set>,
    <priority-queue>, pq-push!, pq-pop!,
    \inc!, \dec!;
end module aoc;

define module aoc-impl
  use common-dylan;
  use table-extensions;
  use set;
  use collectors;
  use bit-set;
  use print;
  use format;
  use format-out;
  use streams;
  use file-system;
  use strings;
  use aoc;
end module aoc-impl;
