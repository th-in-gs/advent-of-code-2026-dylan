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

define constant being-debugged? =
  begin
    let cached = #"unknown";
  
    method () => (debugging? :: <boolean>)
      if (cached == #"unknown")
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
        
        cached := ~zero?(%logand(flags, C-P-TRACED()))
      end if;
      
      cached
    
    end method;
  end begin;

define function debug-log (format-string :: <string>, #rest args) => ()
  if (being-debugged?())
    apply(format-err, format-string, args);
    force-err();
  end if;
end function;

define function debug-log-line (format-string :: <string>, #rest args) => ()
  if (being-debugged?())
    apply(format-err, format-string, args);
    format-err("\n");
    force-err();
  end if;
end function;

