# Vendored Third-Party Patches

Local patches applied to vendored dependencies under `native/image_convert/vendor/`.
These modifications are **not upstreamed** and must be re-applied after any vendor update.

## highway (libjxl third_party)

**File:** `native/image_convert/vendor/libjxl/third_party/highway/CMakeLists.txt`

### Removed CMP0111 OLD policy workaround

- **Date:** 2026-12-30
- **Change:** Deleted the `cmake_policy(SET CMP0111 OLD)` block (4 lines + comments).
- **Reason:** The workaround targeted `GTest::gtest_main` imported location for CMake 3.19,
  but `HWY_ENABLE_TESTS` is set `OFF` by libjxl's `third_party/CMakeLists.txt`, so no test
  targets are built. The block only triggered a CMake deprecation warning.
- **Re-apply after:** updating vendored highway (libjxl third_party).
