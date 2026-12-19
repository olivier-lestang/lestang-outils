/* Internal checked arithmetic and error storage shared by the OCR core
   and its capacity-checked _ex translation unit. C++17 inline variables
   keep one thread-local error buffer across both translation units.
   SPDX-License-Identifier: MIT. */
#ifndef PDF_OCR_CHECKED_H
#define PDF_OCR_CHECKED_H

#include <climits>
#include <cstddef>
#include <cstdio>

namespace pdfo_checked {



/* lot 492: no exception crosses the C boundary. Every export wraps
   its body in try / catch, and the reason lands here, in a fixed
   buffer: a std::string would allocate during the unwind, and a
   second failure inside the handler would terminate the process
   anyway. thread_local, because two workers are two threads of one
   process. -7 is the internal exception, -1 stays the short buffer,
   -2 the bad argument, -5 the dictionary and -6 the inference. */
inline thread_local char gPdfoLastError[160] = {0};

inline void pdfoClearError() { gPdfoLastError[0] = '\0'; }

inline void pdfoFail(const char* where, const char* what) {
  std::snprintf(gPdfoLastError, sizeof(gPdfoLastError), "%s: %s", where,
                what != nullptr ? what : "unknown exception");
}


/* Lot 497: every product that sizes or indexes a native buffer is
   computed in size_t and checked by division BEFORE the multiplication.
   The public lengths stay int for ABI compatibility, so a tensor whose
   element count cannot be represented by the callback is refused too. */
inline bool pdfoSizeMul(size_t a, size_t b, size_t* out) {
  if (!out || (a != 0 && b > ((size_t)-1) / a)) return false;
  *out = a * b;
  return true;
}

inline bool pdfoNarrowInt(size_t value, int* out) {
  if (!out || value > (size_t)INT_MAX) return false;
  *out = (int)value;
  return true;
}

/* d0, d1 and d2 are dimensions in ELEMENTS, never bytes. Keeping the
   product under INT_MAX also keeps the legacy int indexes representable. */
inline bool pdfoTensorLength(int d0, int d1, int d2, size_t* out) {
  if (d0 <= 0 || d1 <= 0 || d2 <= 0) return false;
  size_t n = 0;
  size_t plane = 0;
  int narrowed = 0;
  if (!pdfoSizeMul((size_t)d0, (size_t)d1, &plane) ||
      !pdfoSizeMul(plane, (size_t)d2, &n) ||
      !pdfoNarrowInt(n, &narrowed) || !out) {
    return false;
  }
  *out = n;
  return true;
}

inline bool pdfoRgbLength(int w, int h, size_t* out) {
  return pdfoTensorLength(w, h, 3, out);
}

inline bool pdfoCapCovers(int cap, size_t needed) {
  return cap >= 0 && (size_t)cap >= needed;
}

/* The _ex YAML capacity includes the trailing NUL. The bounded walk is
   the only read performed before the legacy parser receives the string. */
inline bool pdfoCStringWithin(const char* text, int cap) {
  if (!text || cap <= 0) return false;
  for (int i = 0; i < cap; i++) {
    if (text[i] == 0) return true;
  }
  return false;
}


}  // namespace pdfo_checked

#endif  // PDF_OCR_CHECKED_H
