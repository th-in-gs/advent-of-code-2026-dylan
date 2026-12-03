#define _DARWIN_C_SOURCE   // Open Dylan compiles C as strict POSIX, which hides u_int etc.
#include <stddef.h>
#include <sys/sysctl.h>

/* Preprocessor constants and struct layout, as real symbols Dylan can see. */
const int    toolbox_CTL_KERN      = CTL_KERN;
const int    toolbox_KERN_PROC     = KERN_PROC;
const int    toolbox_KERN_PROC_PID = KERN_PROC_PID;
const int    toolbox_P_TRACED      = P_TRACED;
const size_t toolbox_kinfo_proc_size = sizeof(struct kinfo_proc);
const size_t toolbox_p_flag_offset   = offsetof(struct kinfo_proc, kp_proc.p_flag);