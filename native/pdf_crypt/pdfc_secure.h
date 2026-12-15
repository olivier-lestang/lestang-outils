/* Lot 431: the pages of a key, out of the core dump and out of the swap.
   The session of pdf_crypt_native.cpp keeps its 32 byte file key here: a
   heap block, a page granularity, and the best a heap allocated object can
   promise without an arena of its own. Windows answers VirtualLock,
   everything else mlock, and Linux adds MADV_DONTDUMP when the kernel
   carries it. A refusal of the OS is not a failure: the key is wiped by
   the destructor whatever happened, the lock only shrinks the window in
   which the page can reach a file. Best effort, never a throw.
   SPDX-License-Identifier: MIT. */
#ifndef LESTANG_OUTILS_PDFC_SECURE_H
#define LESTANG_OUTILS_PDFC_SECURE_H

#include <stddef.h>
#include <stdint.h>

#if defined(_WIN32)
#include <windows.h>
#else
#include <sys/mman.h>
#endif

/* Locks the pages that hold [n] bytes at [p]. Answers true when the OS took
   the request, false for a null pointer, an empty range or a refusal ( a
   working set quota, a hardened kernel ): the caller keeps its key and
   loses the promise, it never loses the key. */
inline bool pdfcLockMemory(void *p, size_t n) {
  if (p == nullptr || n == 0) return false;
#if defined(_WIN32)
  return VirtualLock(p, n) != 0;
#else
  const bool locked = mlock(p, n) == 0;
#if defined(__linux__) && defined(MADV_DONTDUMP)
  /* the page leaves the dumps of the process; the answer changes nothing
     to the lock, a kernel of the lot before keeps it in the dump alone */
  (void)madvise(p, n, MADV_DONTDUMP);
#endif
  return locked;
#endif
}

/* Gives the pages back to the pager. Safe on a range that was never locked
   and on a null pointer: the destructor of a session calls it without
   knowing what the open answered. */
inline void pdfcUnlockMemory(void *p, size_t n) {
  if (p == nullptr || n == 0) return;
#if defined(_WIN32)
  (void)VirtualUnlock(p, n);
#else
  (void)munlock(p, n);
#endif
}

#endif /* LESTANG_OUTILS_PDFC_SECURE_H */
