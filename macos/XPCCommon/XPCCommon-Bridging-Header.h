#ifndef XPCCommon_Bridging_Header_h
#define XPCCommon_Bridging_Header_h

#include <libproc.h>
#include <stdint.h>
#include <sys/types.h>
#include <sys/proc_info.h>
#include <sys/sysctl.h>
#include <sys/proc.h>
#include <errno.h>
#include <stdlib.h>

static inline int LestangListChildPIDsSysctl(pid_t pid, pid_t *buffer,
                                              int bufferCount) {
  int mib[4] = { CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0 };
  size_t size = 0;
  if (sysctl(mib, 4, NULL, &size, NULL, 0) != 0) return -1;
  if (size == 0) return 0;

  // Leave headroom for processes created between the size query and the
  // actual snapshot.
  const size_t allocation = size + 16 * sizeof(struct kinfo_proc);
  struct kinfo_proc *processes =
      (struct kinfo_proc *)malloc(allocation);
  if (processes == NULL) {
    errno = ENOMEM;
    return -1;
  }
  size_t actual = allocation;
  if (sysctl(mib, 4, processes, &actual, NULL, 0) != 0) {
    const int error = errno;
    free(processes);
    errno = error;
    return -1;
  }
  if (actual > allocation || actual % sizeof(struct kinfo_proc) != 0) {
    free(processes);
    errno = actual > allocation ? ENOMEM : EIO;
    return -1;
  }

  const size_t count = actual / sizeof(struct kinfo_proc);
  int found = 0;
  for (size_t index = 0; index < count; ++index) {
    if (processes[index].kp_eproc.e_ppid != pid) continue;
    const pid_t child = processes[index].kp_proc.p_pid;
    if (child == pid) continue;
    if (found >= bufferCount) {
      free(processes);
      // Match the libproc convention: a full buffer asks the caller to
      // retry with a larger allocation.
      return bufferCount;
    }
    buffer[found++] = child;
  }
  free(processes);
  return found;
}

static inline int LestangListChildPIDs(pid_t pid, pid_t *buffer, int bufferCount) {
  if (buffer == NULL || bufferCount <= 0) return -1;
  // Unlike proc_listpids, proc_listchildpids returns a count of pid_t
  // entries, not a byte count. Return it unchanged so a single child is
  // not truncated to zero by a second division by sizeof(pid_t).
  const int count =
      proc_listchildpids(pid, buffer, bufferCount * (int)sizeof(pid_t));
  if (count > 0) return count;

  // App Sandbox can filter libproc process listings. KERN_PROC_ALL is the
  // kernel process table and remains the fail-closed fallback: if it cannot
  // be read, return an error instead of pretending there are no children.
  return LestangListChildPIDsSysctl(pid, buffer, bufferCount);
}

static inline int LestangProcessStartTime(pid_t pid, uint64_t *seconds,
                                          uint64_t *microseconds) {
  struct proc_bsdinfo info;
  const int size = proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, sizeof(info));
  if (size != (int)sizeof(info)) return -1;
  *seconds = (uint64_t)info.pbi_start_tvsec;
  *microseconds = (uint64_t)info.pbi_start_tvusec;
  return 0;
}


static inline int LestangProcessFootprint(pid_t pid, uint64_t *bytes) {
  if (bytes == NULL) return -1;
  // PROC_PIDTASKINFO walks the same libproc door as the identity checks
  // below, which App Sandbox already allows for the supervised children.
  // pti_resident_size charges every resident page of the job, so the
  // ceiling stays honest even when the kernel hides the jetsam footprint.
  struct proc_taskinfo info;
  const int size = proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &info,
                                sizeof(info));
  if (size != (int)sizeof(info)) return -1;
  *bytes = (uint64_t)info.pti_resident_size;
  return 0;
}

#endif
