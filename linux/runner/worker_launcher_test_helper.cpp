/* Test-only sleeper for the Linux launcher watchdog smoke.
   SPDX-License-Identifier: MIT. */
#include <unistd.h>

int main() {
  // The launcher passes job options. This helper deliberately ignores them and
  // stays alive until the launcher kills its process group.
  sleep(5);
  return 0;
}
