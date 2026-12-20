cmake_minimum_required(VERSION 3.14)
project(runner LANGUAGES CXX)

# Define the application target. To change its name, change BINARY_NAME in the
# top-level CMakeLists.txt, not the value here, or `flutter run` will no longer
# work.
#
# Any new source files that you add to the application should be added here.
add_executable(${BINARY_NAME} WIN32
  "app_identity.cpp"
  "editor_icon_data.cpp"
  "flutter_window.cpp"
  "main.cpp"
  "os_sandbox.cpp"
  # lot 367: the native cryptography of the crypt panel ( MD5,
  # SHA-2, RC4, AES-CBC ), linked into the runner and resolved by Dart
  # on DynamicLibrary.process()
  "${CMAKE_SOURCE_DIR}/../native/pdf_crypt/pdf_crypt_native.cpp"
  # lot 403: the native OCR core ( the det prep, the det post, the
  # band splitter, the rec prep, the argmax, the CTC decode ),
  # linked into the runner and resolved by Dart on
  # DynamicLibrary.process(), the onnxruntime rides the two
  # callbacks the core calls mid-pipeline
  "${CMAKE_SOURCE_DIR}/../native/pdf_ocr/pdf_ocr_native.cpp"
  # lot 497: the checked entry points live in their own translation unit
  # so no connector has to truncate the documented legacy core.
  "${CMAKE_SOURCE_DIR}/../native/pdf_ocr/pdf_ocr_ex.cpp"
  # lot 502: lower-edge deskew, robust six-zone consensus and the
  # single-resampling RGB cache used by the OCR worker
  "${CMAKE_SOURCE_DIR}/../native/pdf_ocr/pdf_ocr_deskew.cpp"
  "${CMAKE_SOURCE_DIR}/../native/pdf_ocr/pdf_ocr_deskew_cache.cpp"
  "${CMAKE_SOURCE_DIR}/../native/pdf_ocr/pdf_ocr_deskew_ex.cpp"
  # lot 514: the image conversion core ( the probe, the guards, the
  # plan, the EXIF orientation bake, the box resample and the
  # vendored stb codecs ), linked into the runner so the confined
  # image worker resolves imgc_* on DynamicLibrary.process()
  "${CMAKE_SOURCE_DIR}/../native/image_convert/image_convert.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_codec.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_codec_stb.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_codec_webp.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_detect.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_jpeg_scan.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_meta.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_orient.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_plan.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_resample.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_stb.cpp"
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
  # lot 281: the jump list of the taskbar, the Windows door of
  # the lestang/taskbar channel
  "taskbar_jump.cpp"
  "utils.cpp"
  "win32_window.cpp"
  "${FLUTTER_MANAGED_DIR}/generated_plugin_registrant.cc"
  "Runner.rc"
  "runner.exe.manifest"
)

# lot 526: the vendored libwebp answers the WebP encode and decode of
# the image core. The third party C sources compile in their own
# static library: the /W4 /WX of apply_standard_settings never ride
# the vendor, and the GLOB keeps the tree the CI copies untouched
# ( the scalar build, no WEBP_HAVE_* define ).
enable_language(C)
file(GLOB_RECURSE IMGC_WEBP_VENDOR_SOURCES
  "${CMAKE_SOURCE_DIR}/../native/image_convert/vendor/libwebp/*.c")
add_library(imgc_webp_vendor STATIC ${IMGC_WEBP_VENDOR_SOURCES})
target_include_directories(imgc_webp_vendor PUBLIC
  "${CMAKE_SOURCE_DIR}/../native/image_convert/vendor/libwebp")

# Apply the standard set of build settings. This can be removed for applications
# that need different build settings.
apply_standard_settings(${BINARY_NAME})

# Add preprocessor definitions for the build version.
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION=\"${FLUTTER_VERSION}\"")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_MAJOR=${FLUTTER_VERSION_MAJOR}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_MINOR=${FLUTTER_VERSION_MINOR}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_PATCH=${FLUTTER_VERSION_PATCH}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_BUILD=${FLUTTER_VERSION_BUILD}")

# Disable Windows macros that collide with C++ standard library functions.
target_compile_definitions(${BINARY_NAME} PRIVATE "NOMINMAX")

# Add dependency libraries and include directories. Add any application-specific
# dependencies here.
target_link_libraries(${BINARY_NAME} PRIVATE flutter flutter_wrapper_app)
target_link_libraries(${BINARY_NAME} PRIVATE "dwmapi.lib")
# lot 191/192: the hardened spawn, the DACL of the working folder,
# the Authenticode check, the SHA-256 and the event log
target_link_libraries(${BINARY_NAME} PRIVATE "wintrust.lib" "bcrypt.lib" "advapi32.lib" "crypt32.lib")
# lot 204: the AppContainer profile ( userenv ) and the capability
# derivation ( onecoreuap, the import library the sample of
# Microsoft uses )
target_link_libraries(${BINARY_NAME} PRIVATE "userenv.lib" "onecoreuap.lib")
# lot 212: the identity of the standalone editor window, its
# property store and its relaunch ride the propsys of the shell
target_link_libraries(${BINARY_NAME} PRIVATE "propsys.lib")
# lot 526: the vendored libwebp answers the WebP route of the image
# conversion core ( the treatment of the files of the tool stays in
# C++ and C, the rule of Olivier )
target_link_libraries(${BINARY_NAME} PRIVATE imgc_webp_vendor)
# lot 410: the exports of the core reach the export table of this
# executable through __declspec(dllexport) ( the PDFC_EXPORT of the
# header ), which is what DynamicLibrary.process() reads on Windows: the
# Linux twin of this file needs ENABLE_EXPORTS, the MSVC link does not.
target_include_directories(${BINARY_NAME} PRIVATE "${CMAKE_SOURCE_DIR}")

# Run the Flutter tool portions of the build. This must not be removed.
add_dependencies(${BINARY_NAME} flutter_assemble)

