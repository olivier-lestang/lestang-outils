cmake_minimum_required(VERSION 3.13)
project(runner LANGUAGES CXX)

# Define the application target. To change its name, change BINARY_NAME in the
# top-level CMakeLists.txt, not the value here, or `flutter run` will no longer
# work.
#
# Any new source files that you add to the application should be added here.
add_executable(${BINARY_NAME}
  "main.cc"
  "my_application.cc"
  # lot 578: the runner launches only the packaged worker and validates the
  # portable job request before fork.
  "worker_launcher.cpp"
  "${CMAKE_SOURCE_DIR}/../native/worker/job.cpp"
  # lot 367: the native cryptography of the crypt panel ( MD5,
  # SHA-2, RC4, AES-CBC ), linked into the runner and resolved by Dart
  # on DynamicLibrary.process()
  # lot 403: the crypt line of the lot 367 pointed one folder
  # too high ( ../../native ), the linux runner never built, the
  # windows twin always carried the right ../native
  "${CMAKE_SOURCE_DIR}/../native/pdf_crypt/pdf_crypt_native.cpp"
  # lot 645: the confined Dart worker resolves the portable PDF renderer
  # on DynamicLibrary.process(). PDFium geometry and BGRA pixels stay in C++.
  "${CMAKE_SOURCE_DIR}/../native/common/pdf_render_c_api.cpp"
  # lot 403: the native OCR core, same walk as the crypt
  "${CMAKE_SOURCE_DIR}/../native/pdf_ocr/pdf_ocr_native.cpp"
  # lot 497: the capacity-checked wrappers share the checked arithmetic
  # header with the legacy core and must be linked into the same image.
  "${CMAKE_SOURCE_DIR}/../native/pdf_ocr/pdf_ocr_ex.cpp"
  # lot 502: lower-edge deskew, robust six-zone consensus and the
  # single-resampling RGB cache used by the OCR worker
  "${CMAKE_SOURCE_DIR}/../native/pdf_ocr/pdf_ocr_deskew.cpp"
  "${CMAKE_SOURCE_DIR}/../native/pdf_ocr/pdf_ocr_deskew_cache.cpp"
  "${CMAKE_SOURCE_DIR}/../native/pdf_ocr/pdf_ocr_deskew_ex.cpp"
  "${CMAKE_SOURCE_DIR}/../native/pdf_ocr/pdf_units.cpp"
  "${CMAKE_SOURCE_DIR}/../native/pdf_ocr/pdf_units_ex.cpp"
  "${CMAKE_SOURCE_DIR}/../native/pdf_ocr/pdf_realign.cpp"
  "${CMAKE_SOURCE_DIR}/../native/pdf_ocr/pdf_realign_ex.cpp"
  # lot 524: the native save policy ( the rules of the saves with a
  # security incidence live in C++, the rule of Olivier ), linked
  # into the runner and resolved by Dart on
  # DynamicLibrary.process()
  "${CMAKE_SOURCE_DIR}/../native/pdf_policy/pdf_policy.cpp"
  # lot 525: the native XMP update of the save ( the metadata flow
  # of the catalog lives in C++ like every treatment of the PDF
  # files, the rule of Olivier ), linked into the runner and
  # resolved by Dart on DynamicLibrary.process()
  "${CMAKE_SOURCE_DIR}/../native/pdf_xmp/pdf_xmp.cpp"
  "${FLUTTER_MANAGED_DIR}/generated_plugin_registrant.cc"
)

# Apply the standard set of build settings. This can be removed for applications
# that need different build settings.
apply_standard_settings(${BINARY_NAME})
target_compile_features(${BINARY_NAME} PRIVATE cxx_std_17)

# Add preprocessor definitions for the application ID.
add_definitions(-DAPPLICATION_ID="${APPLICATION_ID}")

# Add dependency libraries. Add any application-specific dependencies here.
target_link_libraries(${BINARY_NAME} PRIVATE flutter)
target_link_libraries(${BINARY_NAME} PRIVATE PkgConfig::GTK)
# lot 645: dlopen/dlsym for the bundled PDFium, no system-library fallback.
target_link_libraries(${BINARY_NAME} PRIVATE ${CMAKE_DL_LIBS})

target_include_directories(${BINARY_NAME} PRIVATE "${CMAKE_SOURCE_DIR}")

# lot 410: the exports of the core ( PDFC_EXPORT = extern "C" with the
# default visibility ) only reach the DYNAMIC symbol table of an
# executable when the link exports it. Without this line
# DynamicLibrary.process() answers null on Linux, the whole core is dead
# code and the app decrypts with the Dart twin, silently.
set_target_properties(${BINARY_NAME} PROPERTIES ENABLE_EXPORTS ON)

# lot 577: the real Linux runner project builds the production worker.
# Linking sandbox_job_backend.cpp registers kLinuxLandlockSeccomp with
# RunJob instead of leaving every valid job at sandbox_backend_unavailable.
add_executable(LestangPdfEditorWorker
  "${CMAKE_SOURCE_DIR}/../native/worker/main.cpp"
  "${CMAKE_SOURCE_DIR}/../native/worker/job.cpp"
  "${CMAKE_SOURCE_DIR}/../native/worker/job_callback.cpp"
  "${CMAKE_SOURCE_DIR}/../native/worker/job_io.cpp"
  "${CMAKE_SOURCE_DIR}/../native/worker/job_network_callback.cpp"
  "${CMAKE_SOURCE_DIR}/../native/pdf_crypt/pdf_crypt_native.cpp"
  "sandbox/sandbox.cpp"
  "sandbox/sandbox_job_backend.cpp"
)
target_compile_features(LestangPdfEditorWorker PRIVATE cxx_std_17)
find_package(Threads REQUIRED)
target_link_libraries(${BINARY_NAME} PRIVATE Threads::Threads)
target_link_libraries(LestangPdfEditorWorker PRIVATE Threads::Threads)

# Flutter builds the runner target. Build the worker with it and install the
# executable beside the runner in the Linux bundle. A POST_BUILD copy would be
# erased by the Flutter install step, which recreates the bundle directory.
add_dependencies(${BINARY_NAME} LestangPdfEditorWorker)
install(TARGETS LestangPdfEditorWorker RUNTIME DESTINATION "lib")

