Module: toolbox
Synopsis: My shared code for Advent of Code 2026.

define C-variable C-CTL-KERN :: <C-int>
  c-name: "toolbox_CTL_KERN", setter: #f;
end C-variable;

define C-variable C-KERN-PROC :: <C-int>
  c-name: "toolbox_KERN_PROC", setter: #f;
end C-variable;

define C-variable C-KERN-PROC-PID :: <C-int>
  c-name: "toolbox_KERN_PROC_PID", setter: #f;
end C-variable;

define C-variable C-P-TRACED :: <C-int>
  c-name: "toolbox_P_TRACED", setter: #f;
end C-variable;

define C-variable C-kinfo-proc-size :: <C-size-t>
  c-name: "toolbox_kinfo_proc_size", setter: #f;
end C-variable;

define C-variable C-p-flag-offset :: <C-size-t>
  c-name: "toolbox_p_flag_offset", setter: #f;
end C-variable;

define C-function C-getpid
  result pid :: <C-int>;
  C-name: "getpid"
end C-function;

define C-function C-sysctl
  parameter name :: <C-int*>;
  parameter namelen :: <C-unsigned-int>;
  parameter oldp :: <C-void*>;
  parameter oldlenp :: <C-size-t*>;
  parameter newp :: <C-void*>;
  parameter newlen :: <C-size-t>;
  result ret :: <C-int>;
  C-name: "sysctl"
end C-function;

/*
static bool being_debugged(void) {
    int mib[4] = { CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid() };
    struct kinfo_proc info;
    size_t size = sizeof(info);

    info.kp_proc.p_flag = 0;   // in case sysctl fails
    if (sysctl(mib, 4, &info, &size, NULL, 0) != 0) {
        return false;
   }
    return (info.kp_proc.p_flag & P_TRACED) != 0;
}
*/

define variable *cached-being-debugged?* = #"unknown";
define function cache-being-debugged () => ()
  let flags :: <machine-word> = as(<machine-word>, 0);
  with-stack-structure (mib :: <C-int*>, element-count: 4)
    mib[0] := C-CTL-KERN();
    mib[1] := C-KERN-PROC();
    mib[2] := C-KERN-PROC-PID();
    mib[3] := C-getpid();
          
    with-stack-structure (info :: <C-unsigned-char*>, element-count: C-kinfo-proc-size())
      with-stack-structure (size :: <C-size-t*>, element-count: 1)
        size[0] := C-kinfo-proc-size();
        let status = C-sysctl(mib, 4, info, size, null-pointer(<C-void*>), 0);
        if (zero?(status))
          flags := c-int-at(info, byte-index: C-p-flag-offset());
        end if;
      end with-stack-structure;
    end with-stack-structure;
  end with-stack-structure;
        
  *cached-being-debugged?* := ~zero?(%logand(flags, C-P-TRACED()));
end function;

define inline function being-debugged? () => (debugging? :: <boolean>)
  if (*cached-being-debugged?* == #"unknown")
    cache-being-debugged();
  end if;
      
  *cached-being-debugged?*
end function;

define function do-debug-log (format-string :: <string>, #rest args) => ()
  apply(format-err, format-string, args);
  force-err();
end function;

define function do-debug-log-line (format-string :: <string>, #rest args) => ()
  apply(format-err, format-string, args);
  format-err("\n");
  force-err();
end function;

define macro when-debugging
  { when-debugging ?:body end } => { if (being-debugged?()) ?body end if }
end macro;

define macro debug-log
  { debug-log(?args:*) } => { when-debugging do-debug-log(?args) end when-debugging }
end macro;

define macro debug-log-line
  { debug-log-line(?args:*) } => { when-debugging do-debug-log-line(?args) end when-debugging }
end macro;

define function flat-map (f :: <function>, sequence :: <sequence>) => (result :: <sequence>)
  apply(concatenate-as, type-for-copy(sequence), #(), map-as(<list>, f, sequence))
end function;

// Let `collecting (as <object-set>)` build a set.
define sideways method collector-protocol (class :: subclass(<set>), #key)
  => (new-collector :: <set>,
      add-first :: <function>,
      add-last :: <function>,
      add-sequence-first :: <function>,
      add-sequence-last :: <function>,
      collection :: <function>)
  let add-one = method (set, value) add!(set, value) end;
  let add-all = method (set, values) for (v in values) add!(set, v) end end;
  values(make(class), add-one, add-one, add-all, add-all,
         method (set) set end)
end method;

// A 2D integer point (from day 7).

define class <point> (<object>)
  constant slot x :: <integer> = 0, init-keyword: x:;
  constant slot y :: <integer> = 0, init-keyword: y:;
end class;

define function point(x :: <integer>, y :: <integer>) => (point :: <point>)
  make(<point>, x: x, y: y)
end function;

define method as (class == <point>, v :: <sequence>) => (point :: <point>)
  make(<point>, x: v[0], y: v[1])
end method;

define method \= (a :: <point>, b :: <point>) => (equal? :: <boolean>)
  a.x = b.x & a.y = b.y
end method;

// Reading order: left to right along each row, from the top row down.
define method \< (a :: <point>, b :: <point>) => (less? :: <boolean>)
  a.y < b.y | (a.y = b.y & a.x < b.x)
end method;

define method value-hash (p :: <point>, state) => (id :: <integer>, state)
  values(p.x * 1000003 + p.y, state)
end method;

define method \* (coefficient :: <integer>, p :: <point>) => (result :: <point>)
  point(p.x * coefficient, p.y * coefficient)
end method;

define method \* (p :: <point>, coefficient :: <integer>) => (result :: <point>)
  point(p.x * coefficient, p.y * coefficient)
end method;

define method \- (point1 :: <point>, point2 :: <point>) => (result :: <point>)
  point(point1.x - point2.x, point1.y - point2.y)
end method;

define method \+ (point1 :: <point>, point2 :: <point>) => (result :: <point>)
  point(point1.x + point2.x, point1.y + point2.y)
end method;

define method divide-by (value :: <integer>, divisor :: <integer>) => (result :: <integer>)
  truncate/(value, divisor)
end method;

define method divide-by (value :: <point>, divisor :: <integer>) => (result :: <point>)
  point(truncate/(value.x, divisor), truncate/(value.y, divisor))
end method;

define method print-object (p :: <point>, stream :: <stream>) => ()
  format(stream, "(%d, %d)", p.x, p.y);
end method;

// on-result-of(operator, function-to-apply)(left, right)
//   => operator(function-to-apply(left), function-to-apply(right))
define function on-result-of
    (operator :: <function>, function-to-apply :: <function>)
 => (operator-on-results :: <function>)
  method (left, right)
    operator(function-to-apply(left), function-to-apply(right))
  end
end function;

// combine-results-of-applying(combiner, first-function, second-function)(argument)
//   => combiner(first-function(argument), second-function(argument))
define function combine-results-of-applying
    (combiner :: <function>, first-function :: <function>,
     second-function :: <function>)
 => (combiner-of-results :: <function>)
  method (argument)
    combiner(first-function(argument), second-function(argument))
  end
end function;
