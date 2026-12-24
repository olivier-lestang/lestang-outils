#ifndef XPCCommon_Bridging_Header_h
#define XPCCommon_Bridging_Header_h

#include <libproc.h>
#include <stdint.h>
#include <sys/types.h>

static inline int LestangListChildPIDs(pid_t pid, pid_t *buffer, int bufferCount) {
  if (buffer == NULL || bufferCount <= 0) return -1;
  const int bytes = proc_listchildpids(pid, buffer, bufferCount * (int)sizeof(pid_t));
  if (bytes <= 0) return bytes;
  return bytes / (int)sizeof(pid_t);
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

#endif
