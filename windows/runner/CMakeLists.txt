cmake_minimum_required(VERSION 3.14)
project(runner LANGUAGES C CXX)

# Define the application target. To change its name, change BINARY_NAME in the
# top-level CMakeLists.txt, not the value here, or `flutter run` will no longer
# work.
#
# Any new source files that you add to the application should be added here.
# lot 637: ICU carries the CLDR data of the regional variants. The
# search answers ICU_ROOT when the caller names it, otherwise the
# vendor tree of the lot once it lands in the repository. A machine
# without the ICU development files keeps every other module of the
# runner: the i18n sources walk out of the target and the Dart
# bridge of the lot 637 answers isSupported false, never a late
# crash inside a format.
if(NOT DEFINED ICU_ROOT)
  if(EXISTS "${CMAKE_SOURCE_DIR}/../native/i18n/vendor/icu")
    set(ICU_ROOT "${CMAKE_SOURCE_DIR}/../native/i18n/vendor/icu")
  elseif(DEFINED ENV{ICU_ROOT})
    set(ICU_ROOT "$ENV{ICU_ROOT}")
  endif()
endif()
set(LESTANG_I18N_SOURCES
  "${CMAKE_SOURCE_DIR}/../native/i18n/utf_utils.cpp"
  "${CMAKE_SOURCE_DIR}/../native/i18n/icu_wrapper.cpp"
  "${CMAKE_SOURCE_DIR}/../native/i18n/font_utils.cpp"
  "${CMAKE_SOURCE_DIR}/../native/i18n/ffi_bridge.cpp"
)
find_package(ICU COMPONENTS uc i18n QUIET)
if(NOT ICU_FOUND)
  set(LESTANG_I18N_SOURCES "")
  message(STATUS "lot 637: ICU not found, the native i18n core stays out")
endif()

add_executable(${BINARY_NAME} WIN32
  "appcontainer_path.cpp"
  "app_identity.cpp"
  "editor_icon_data.cpp"
  "flutter_window.cpp"
  "main.cpp"
  "os_sandbox.cpp"
  "pdf_worker_probe.cpp"
  # lot 367: the native cryptography of the crypt panel ( MD5,
  # SHA-2, RC4, AES-CBC ), linked into the runner and resolved by Dart
  # on DynamicLibrary.process()
  "${CMAKE_SOURCE_DIR}/../native/pdf_crypt/pdf_crypt_native.cpp"
  # lot 645: the existing application client resolves the portable renderer
  # on DynamicLibrary.process(). The dedicated C++ worker loads PDFium directly.
  "${CMAKE_SOURCE_DIR}/../native/common/pdf_render_c_api.cpp"
  "pdf_shared_tile_bridge.cpp"
  "${CMAKE_SOURCE_DIR}/../native/pdf_worker/file_protocol_json.cpp"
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
  "${CMAKE_SOURCE_DIR}/../native/pdf_ocr/pdf_units.cpp"
  "${CMAKE_SOURCE_DIR}/../native/pdf_ocr/pdf_units_ex.cpp"
  "${CMAKE_SOURCE_DIR}/../native/pdf_ocr/pdf_realign.cpp"
  "${CMAKE_SOURCE_DIR}/../native/pdf_ocr/pdf_realign_ex.cpp"
  # lot 514: the image conversion core ( the probe, the guards, the
  # plan, the EXIF orientation bake, the box resample and the
  # vendored stb codecs ), linked into the runner so the confined
  # image worker resolves imgc_* on DynamicLibrary.process()
  "${CMAKE_SOURCE_DIR}/../native/image_convert/image_convert.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_codec.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_codec_stb.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_codec_webp.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_codec_avif.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_codec_jxl.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_detect.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_jpeg_scan.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_meta.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_orient.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_plan.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_resample.cpp"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/internal/imgc_miniz.c"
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
  # lot 637: the native i18n module ( UTF conversion, ICU formatting,
  # font selection ), linked into the runner and resolved by Dart on
  # DynamicLibrary.process(); the list walks empty without ICU
  ${LESTANG_I18N_SOURCES}
  # lot 281: the jump list of the taskbar, the Windows door of
  # the lestang/taskbar channel
  "taskbar_jump.cpp"
  "utils.cpp"
  "win32_window.cpp"
  "${FLUTTER_MANAGED_DIR}/generated_plugin_registrant.cc"
  "Runner.rc"
  "runner.exe.manifest"
)

# Lot 645: the confined PDF worker is its own C++ executable. It deliberately
# has no Flutter, Dart or ICU dependency. The app depends on this target only
# to place the worker beside pdfium.dll in the bundle; the production Dart
# client is not switched to this executable until the confined C++ probe passes.
add_executable(LestangPdfWorker
  "${CMAKE_SOURCE_DIR}/../native/pdf_worker/worker_main.cpp"
  "${CMAKE_SOURCE_DIR}/../native/pdf_worker/persistent_pdf_worker.cpp"
  "${CMAKE_SOURCE_DIR}/../native/pdf_worker/file_protocol_json.cpp"
  "${CMAKE_SOURCE_DIR}/../native/pdf_worker/document_open.cpp"
  "${CMAKE_SOURCE_DIR}/../native/pdf_worker/document_reads.cpp"
  "${CMAKE_SOURCE_DIR}/../native/pdf_worker/pdf_jpeg_encoder.cpp"
  "${CMAKE_SOURCE_DIR}/../native/pdf_crypt/pdf_crypt_native.cpp"
  "${CMAKE_SOURCE_DIR}/../native/common/pdf_render_c_api.cpp"
)
target_include_directories(LestangPdfWorker PRIVATE
  "${CMAKE_SOURCE_DIR}/../native/common"
  "${CMAKE_SOURCE_DIR}/../native/pdf_worker")
target_compile_definitions(LestangPdfWorker PRIVATE
  "NOMINMAX" "_WIN32_WINNT=0x0A00" "WINVER=0x0A00")
target_compile_options(LestangPdfWorker PRIVATE /W4 /WX /wd4100 /EHsc)
include("${CMAKE_SOURCE_DIR}/cmake/pdf_worker_runtime.cmake")
lestang_pdf_worker_find_crt(
  LESTANG_PDF_WORKER_CRT_DEBUG LESTANG_PDF_WORKER_CRT_RELEASE)
add_dependencies(${BINARY_NAME} LestangPdfWorker)
add_custom_command(TARGET ${BINARY_NAME} POST_BUILD
  COMMAND ${CMAKE_COMMAND} -E copy_if_different
    $<TARGET_FILE:LestangPdfWorker> $<TARGET_FILE_DIR:${BINARY_NAME}>
  COMMAND ${CMAKE_COMMAND} -E copy_if_different
    "$<$<CONFIG:Debug>:${LESTANG_PDF_WORKER_CRT_DEBUG}>"
    "$<$<NOT:$<CONFIG:Debug>>:${LESTANG_PDF_WORKER_CRT_RELEASE}>"
    $<TARGET_FILE_DIR:${BINARY_NAME}>
  COMMAND_EXPAND_LISTS VERBATIM)

# lot 527: the vendored libwebp answers the WebP encode and decode of
#the image core. The third party C sources compile in their own
#static library: the /W4 /WX of apply_standard_settings never ride
#the vendor, and the GLOB keeps the tree the CI copies untouched
#( the scalar build, no WEBP_HAVE_* define ).
enable_language(C)
file(GLOB_RECURSE IMGC_WEBP_VENDOR_SOURCES
  "${CMAKE_SOURCE_DIR}/../native/image_convert/vendor/libwebp/*.c")
add_library(imgc_webp_vendor STATIC ${IMGC_WEBP_VENDOR_SOURCES})
target_include_directories(imgc_webp_vendor PUBLIC
  "${CMAKE_SOURCE_DIR}/../native/image_convert/vendor/libwebp")

# lot 528: the vendored libavif and libaom answer the AVIF route of
#the image core. libaom reads its own cmake ( the rtcd and the
#config headers are generated by its build, the perl of Git for
#Windows answers the generation when perl never rides the PATH ),
#the files of libavif compile as the plain C of its src, the
#/W4 /WX of apply_standard_settings never ride the vendors.
find_program(IMGC_AOM_PERL perl)
if(NOT IMGC_AOM_PERL AND EXISTS "C:/Program Files/Git/usr/bin/perl.exe")
  set(IMGC_AOM_PERL "C:/Program Files/Git/usr/bin/perl.exe")
endif()
if(NOT IMGC_AOM_PERL)
  message(FATAL_ERROR "the vendored libaom needs perl for its generated headers, Git for Windows or Strawberry Perl answer it")
endif()
set(PERL_EXECUTABLE "${IMGC_AOM_PERL}" CACHE FILEPATH "" FORCE)
set(ENABLE_APPS OFF CACHE BOOL "" FORCE)
set(ENABLE_EXAMPLES OFF CACHE BOOL "" FORCE)
set(ENABLE_TOOLS OFF CACHE BOOL "" FORCE)
set(ENABLE_TESTS OFF CACHE BOOL "" FORCE)
set(ENABLE_DOCS OFF CACHE BOOL "" FORCE)
set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
# lot 528: the generic target cpu answers the scalar build, no yasm
#and no nasm ever rides a machine, the third party libyuv stays out
#of the vendor ( its scaling never rides the codec ).
set(AOM_TARGET_CPU "generic" CACHE STRING "" FORCE)
set(CONFIG_LIBYUV "0" CACHE STRING "" FORCE)
# lot 529: the cmake of libaom writes its Windows flags ( the _WIN32_WINNT
#0x0601 floor of Windows 7, _CRT_SECURE_NO_WARNINGS, /std:c11, /W3, /wd4996
#and /MP ) into the GLOBAL cache flag variables, CMAKE_C_FLAGS_DEBUG and
#its friends, with CACHE FORCE. Every target of the runner build reads them
#back at generation time, the runner itself included, and the Windows 7
#floor hides the AppContainer and the mitigation policies of the sandbox
#from the Windows headers: main.cpp and os_sandbox.cpp stop compiling. The
#app never targets anything older than Windows 10. The runner flags come
#back after the vendor, the C additions ride again on the targets of the
#aom build alone.
# lot 529: the vendors never install into the bundle: the staging pair
#of the root CMakeLists points the fallback prefix of the install
#scripts at a quarantine folder of the build tree, the vendors drop
#their libs, their headers and their man pages there. The builtin
#CMAKE_SKIP_INSTALL_RULES proved a no-op on a subdirectory scope here
#( the vendor scripts kept their rules, the vendored libavif honours
#the builtin by remapping it to its own SKIP_INSTALL_ALL ), the fix
#rides the vendor: the docs of the vendored brotli are whole again,
#its unguarded man rule finds the four pages it installs and the
#INSTALL step of the build walks.
get_cmake_property(_imgc_flag_vars VARIABLES)
list(FILTER _imgc_flag_vars INCLUDE REGEX "^CMAKE_(C|CXX)_FLAGS")
# lot 529: the configures before this lot let the vendor tokens pile up in
#the cache ( the polluting set of the aom_configure of the vendor: the
#Windows 7 floor, the CRT guard, its two std switches, its W3, its wd4996
#and its MP ), they ride out here once, the fresh checkouts never carry
#them, the runner keeps the switches of the project ( its stdcpp20, not
#the c++17 of the vendor ).
foreach(_imgc_flag_var ${_imgc_flag_vars})
  foreach(_imgc_junk
      "-D_WIN32_WINNT=0x0601"
      "-D_CRT_SECURE_NO_WARNINGS"
      "/std:c11"
      "/std:c++17"
      "/W3"
      "/wd4996"
      "/MP")
    string(REPLACE "${_imgc_junk}" "" _imgc_clean "${${_imgc_flag_var}}")
    set(${_imgc_flag_var} "${_imgc_clean}")
  endforeach()
  string(STRIP "${${_imgc_flag_var}}" _imgc_clean)
  set(${_imgc_flag_var} "${_imgc_clean}" CACHE STRING "" FORCE)
endforeach()
foreach(_imgc_flag_var ${_imgc_flag_vars})
  set(_imgc_flag_saved_${_imgc_flag_var} "${${_imgc_flag_var}}")
endforeach()
add_subdirectory("${CMAKE_SOURCE_DIR}/../native/image_convert/vendor/libaom"
  "${CMAKE_BINARY_DIR}/aom_build")
foreach(_imgc_flag_var ${_imgc_flag_vars})
  set(_imgc_flag_now "${${_imgc_flag_var}}")
  set(_imgc_flag_was "${_imgc_flag_saved_${_imgc_flag_var}}")
  if(NOT "${_imgc_flag_now}" STREQUAL "${_imgc_flag_was}")
    set(${_imgc_flag_var} "${_imgc_flag_was}" CACHE STRING "" FORCE)
  endif()
endforeach()
# lot 529: the vendor remembers the flags it added in its own AOM_C_FLAGS
#cache and never re-adds them on the configures that follow, the delta of
#the flags is not observable either way: the exact list of the
#aom_configure of the vendor ( its Windows 7 floor inside the aom build,
#its CRT guard, its C11, its W3, its wd4996 and its MP ) rides on the
#compiling targets of the aom build alone at every configure, the runner
#never sees it and the vendor keeps the settings its own cmake chose.
set(_imgc_aom_c_flags
    "-D_WIN32_WINNT=0x0601"
    "-D_CRT_SECURE_NO_WARNINGS"
    "/std:c11"
    "/W3"
    "/wd4996"
    "/MP")
list(REMOVE_DUPLICATES _imgc_aom_c_flags)
get_directory_property(_imgc_aom_targets
  DIRECTORY "${CMAKE_BINARY_DIR}/aom_build" BUILDSYSTEM_TARGETS)
foreach(_imgc_aom_target ${_imgc_aom_targets})
  get_target_property(_imgc_aom_type ${_imgc_aom_target} TYPE)
  if(_imgc_aom_type MATCHES "^(STATIC_LIBRARY|OBJECT_LIBRARY|SHARED_LIBRARY|MODULE_LIBRARY|EXECUTABLE)$")
    target_compile_options(${_imgc_aom_target} PRIVATE ${_imgc_aom_c_flags})
  endif()
endforeach()
file(GLOB IMGC_AVIF_VENDOR_SOURCES
  "${CMAKE_SOURCE_DIR}/../native/image_convert/vendor/libavif/src/*.c")
list(FILTER IMGC_AVIF_VENDOR_SOURCES EXCLUDE REGEX "codec_(avm|dav1d|libgav1|rav1e|svt)\\.c$")
add_library(imgc_avif_vendor STATIC ${IMGC_AVIF_VENDOR_SOURCES})
target_compile_definitions(imgc_avif_vendor PRIVATE
  AVIF_CODEC_AOM=1 AVIF_CODEC_AOM_ENCODE=1 AVIF_CODEC_AOM_DECODE=1)
target_include_directories(imgc_avif_vendor PUBLIC
  "${CMAKE_SOURCE_DIR}/../native/image_convert/vendor/libavif/include"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/vendor/libaom"
  "${CMAKE_SOURCE_DIR}/../native/image_convert/vendor/libyuv/include")

# lot 528: the vendored libyuv answers the scaling the decode of
#libavif reads through its scale.c, the C++ files of the vendor
#compile with the plain settings of the vendors, no /W4 ever rides
#them.
file(GLOB IMGC_YUV_VENDOR_SOURCES
  "${CMAKE_SOURCE_DIR}/../native/image_convert/vendor/libyuv/source/*.cc")
add_library(imgc_yuv_vendor STATIC ${IMGC_YUV_VENDOR_SOURCES})
target_include_directories(imgc_yuv_vendor PUBLIC
  "${CMAKE_SOURCE_DIR}/../native/image_convert/vendor/libyuv/include")

# lot 528: the vendored libjxl answers the JPEG XL route of the
#image core. libjxl reads its own cmake ( the highway, brotli and
#skcms of its third_party ride the build, the tools, the examples
#and the tests never build, the vendored root CMakeLists carries
#the EXISTS guard of the missing tools folder ), the runner links
#the jxl archive and the vendors behind it, the /W4 /WX of
#apply_standard_settings never ride the vendor.
set(BUILD_TESTING OFF CACHE BOOL "" FORCE)
set(JPEGXL_ENABLE_TOOLS OFF CACHE BOOL "" FORCE)
set(JPEGXL_ENABLE_EXAMPLES OFF CACHE BOOL "" FORCE)
set(JPEGXL_ENABLE_BENCHMARK OFF CACHE BOOL "" FORCE)
set(JPEGXL_ENABLE_FUZZERS OFF CACHE BOOL "" FORCE)
set(JPEGXL_ENABLE_JNI OFF CACHE BOOL "" FORCE)
set(JPEGXL_ENABLE_SJPEG OFF CACHE BOOL "" FORCE)
set(JPEGXL_ENABLE_OPENEXR OFF CACHE BOOL "" FORCE)
set(JPEGXL_ENABLE_VIEWERS OFF CACHE BOOL "" FORCE)
set(JPEGXL_ENABLE_PLUGINS OFF CACHE BOOL "" FORCE)
set(JPEGXL_ENABLE_DOXYGEN OFF CACHE BOOL "" FORCE)
set(JPEGXL_ENABLE_MANPAGES OFF CACHE BOOL "" FORCE)
set(JPEGXL_ENABLE_DEVTOOLS OFF CACHE BOOL "" FORCE)
set(JPEGXL_ENABLE_TCMALLOC OFF CACHE BOOL "" FORCE)
set(JPEGXL_WARNINGS_AS_ERRORS OFF CACHE BOOL "" FORCE)
set(JPEGXL_ENABLE_SKCMS ON CACHE BOOL "" FORCE)
add_subdirectory("${CMAKE_SOURCE_DIR}/../native/image_convert/vendor/libjxl"
  "${CMAKE_BINARY_DIR}/jxl_build")

# Apply the standard set of build settings. This can be removed for applications
# that need different build settings.
apply_standard_settings(${BINARY_NAME})

# Lot 613: the WinML backend is isolated from the C++17 runner sources.
if(LESTANG_WINML_OCR)
  # Dart resolves these exports dynamically. A STATIC archive can be
  # discarded by MSVC when no native symbol references it, leaving the
  # benchmark without pdfo_winml_* exports. OBJECT includes the objects
  # in the runner while keeping the WinML sources isolated.
  add_library(pdf_ocr_winml OBJECT
    "${CMAKE_SOURCE_DIR}/../native/pdf_ocr/pdf_ocr_winml.cpp")
  target_compile_features(pdf_ocr_winml PRIVATE cxx_std_20)
  target_compile_options(pdf_ocr_winml PRIVATE /W4 /WX /EHsc)
  target_compile_definitions(pdf_ocr_winml PRIVATE _HAS_EXCEPTIONS=1 NOMINMAX)
  target_link_libraries(pdf_ocr_winml PRIVATE
    WindowsML::Api WindowsML::OnnxRuntime)
  target_sources(${BINARY_NAME} PRIVATE $<TARGET_OBJECTS:pdf_ocr_winml>)
  target_link_libraries(${BINARY_NAME} PRIVATE
    WindowsML::Api WindowsML::OnnxRuntime dxgi.lib)
  add_custom_command(TARGET ${BINARY_NAME} POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
      $<TARGET_RUNTIME_DLLS:${BINARY_NAME}>
      $<TARGET_FILE_DIR:${BINARY_NAME}>
    COMMAND_EXPAND_LISTS
    VERBATIM)
  # The DML execution provider loads DirectML.dll dynamically. It has no
  # import library, so TARGET_RUNTIME_DLLS does not carry it. The WinML
  # package publishes WINML_RUNTIME_FILES for exactly this deployment.
  if(WINML_RUNTIME_FILES)
    add_custom_command(TARGET ${BINARY_NAME} POST_BUILD
      COMMAND ${CMAKE_COMMAND} -E copy_if_different
        ${WINML_RUNTIME_FILES}
        $<TARGET_FILE_DIR:${BINARY_NAME}>
      COMMAND_EXPAND_LISTS
      VERBATIM)
  endif()
endif()

# Add preprocessor definitions for the build version.
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION=\"${FLUTTER_VERSION}\"")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_MAJOR=${FLUTTER_VERSION_MAJOR}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_MINOR=${FLUTTER_VERSION_MINOR}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_PATCH=${FLUTTER_VERSION_PATCH}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_BUILD=${FLUTTER_VERSION_BUILD}")

# Disable Windows macros that collide with C++ standard library functions.
target_compile_definitions(${BINARY_NAME} PRIVATE "NOMINMAX")

# lot 529: the app never targets anything older than Windows 10, the floor
# rides on the runner alone, the vendors keep their own.
target_compile_definitions(${BINARY_NAME} PRIVATE "_WIN32_WINNT=0x0A00" "WINVER=0x0A00")

# Add dependency libraries and include directories. Add any application-specific
# dependencies here.
target_link_libraries(${BINARY_NAME} PRIVATE flutter flutter_wrapper_app)
# lot 637: ICU for localized number, date, time, and currency
# formatting ( the CLDR data of the regional variants ). The search
# above answered ICU_ROOT; without ICU the block stays out and the
# rest of the runner links as before.
if(ICU_FOUND)
  target_include_directories(${BINARY_NAME} PRIVATE ${ICU_INCLUDE_DIRS})
  target_link_libraries(${BINARY_NAME} PRIVATE ${ICU_LIBRARIES})
endif()
# lot 645: the private PDF worker desktop and window station live in USER32.
target_link_libraries(${BINARY_NAME} PRIVATE "dwmapi.lib" "user32.lib")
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
# lot 527: the vendored libwebp answers the WebP route of the image
# conversion core ( the treatment of the files of the tool stays in
# C++ and C, the rule of Olivier )
target_link_libraries(${BINARY_NAME} PRIVATE imgc_webp_vendor)
# lot 528: the vendored libavif and libaom answer the AVIF route of
# the image conversion core ( the treatment of the files stays in
# C++ and C, the rule of Olivier )
target_link_libraries(${BINARY_NAME} PRIVATE imgc_avif_vendor imgc_yuv_vendor aom jxl jxl_cms hwy brotlienc brotlidec brotlicommon)
# lot 410: the exports of the core reach the export table of this
# executable through __declspec(dllexport) ( the PDFC_EXPORT of the
# header ), which is what DynamicLibrary.process() reads on Windows: the
# Linux twin of this file needs ENABLE_EXPORTS, the MSVC link does not.
target_include_directories(${BINARY_NAME} PRIVATE "${CMAKE_SOURCE_DIR}")

# Run the Flutter tool portions of the build. This must not be removed.
add_dependencies(${BINARY_NAME} flutter_assemble)

