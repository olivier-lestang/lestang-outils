/* Job types and structures for the confined native worker.
   SPDX-License-Identifier: MIT. */
#ifndef LESTANG_WORKER_JOB_TYPES_H_
#define LESTANG_WORKER_JOB_TYPES_H_

#include <string>
#include <vector>

namespace lestang {
namespace worker {

// Render job parameters (Lots 594-599, 609)
// Page, DPI, annotations, password and crop rectangle for PDF rendering.
struct RenderJobParams {
  int page = 1;
  int dpi = 150;
  bool annotations = false;
  std::string password;
  double crop[4] = {0.0, 0.0, 0.0, 0.0};
  bool has_crop = false;
};

// Read job parameters (Lots 600-605, 611)
// Kind of read operation: outline, links, text, search, docinfo, signatures, pages.
struct ReadJobParams {
  std::string kind;
  int page = 0;
  std::string query;
  std::vector<std::string> trusted;
};

// Image job parameters (Lot 606)
// Target format (1=jpeg, 2=png), quality and max side.
struct ImageJobParams {
  int target_format = 1;
  int quality = 90;
  int max_side = 0;
};

}  // namespace worker
}  // namespace lestang

#endif  // LESTANG_WORKER_JOB_TYPES_H_
