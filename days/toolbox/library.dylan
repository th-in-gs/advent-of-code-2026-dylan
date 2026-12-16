Module: dylan-user

// Your own shared code, used by every day. To add a name:
//   1. define it in toolbox.dylan (or a new file listed in toolbox.lid)
//   2. add it to the `export` clause below
// If it needs another library or module, add a `use` here.

define library toolbox
  use common-dylan;
  use io;
  use strings;
  use collections;
  use aoc;
  use c-ffi;
  export toolbox;
end library toolbox;

define module toolbox
  use common-dylan;
  use format;
  use format-out;
  use streams;
  use transcendentals;
  use strings;
  use table-extensions;
  use set;
  use aoc;
  use c-ffi;
  use print;
  use collectors;
  export debug-log, debug-log-line, when-debugging;
  export flat-map, on-result-of, combine-results-of-applying;
  export <point>, point, x, y, divide-by;
  // export
  //   my-function, <my-class>;
end module toolbox;
