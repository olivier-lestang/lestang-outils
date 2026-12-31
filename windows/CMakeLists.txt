# Project-level configuration.
cmake_minimum_required(VERSION 3.14)
project(lestang_outils LANGUAGES CXX)

# Lot 613: opt-in native Windows ML OCR. The default build stays ORT-only.
option(LESTANG_WINML_OCR "Build the native Windows ML OCR backend" OFF)
# Lot 613 benchmark opt-in. This is a normal variable, not a forced cache
# entry: a benchmark build never turns a later default build into a WinML
# build. The explicit CMake option remains available for manual diagnostics.
if(DEFINED ENV{OCR_BENCH_WINML} AND "$ENV{OCR_BENCH_WINML}" STREQUAL "1")
  set(LESTANG_WINML_OCR ON)
  if(DEFINED ENV{OCR_BENCH_WINML_ROOT})
    list(APPEND CMAKE_PREFIX_PATH "$ENV{OCR_BENCH_WINML_ROOT}/build/cmake")
  endif()
endif()
# Production A/B has its own build opt-in. It never enables or reads the
# benchmark runtime path; it only links the same native WinML backend.
if(DEFINED ENV{OCR_PRODUCTION_AB_WINML} AND "$ENV{OCR_PRODUCTION_AB_WINML}" STREQUAL "1")
  set(LESTANG_WINML_OCR ON)
  if(DEFINED ENV{OCR_PRODUCTION_AB_WINML_ROOT})
    list(APPEND CMAKE_PREFIX_PATH "$ENV{OCR_PRODUCTION_AB_WINML_ROOT}/build/cmake")
  endif()
endif()
if(LESTANG_WINML_OCR)
  if(CMAKE_VERSION VERSION_LESS 3.21)
    message(FATAL_ERROR "Lot 613 WinML OCR requires CMake 3.21 or later")
  endif()
  find_package(microsoft.windows.ai.machinelearning CONFIG REQUIRED)
endif()

# The name of the executable created for the application. Change this to change
# the on-disk name of your application.
# lot 214: the main app is the PDF editor, the executable is
# LestangPdfEditor.exe ( the tools role runs from the same file with
# --tools, it carries its own AppUserModel ID in app_identity.cpp ).
set(BINARY_NAME "LestangPdfEditor")

# Explicitly opt in to modern CMake behaviors to avoid warnings with recent
# versions of CMake.
cmake_policy(VERSION 3.14...3.25)

# Define build configuration option.
get_property(IS_MULTICONFIG GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
if(IS_MULTICONFIG)
  set(CMAKE_CONFIGURATION_TYPES "Debug;Profile;Release"
    CACHE STRING "" FORCE)
else()
  if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE "Debug" CACHE
      STRING "Flutter build mode" FORCE)
    set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS
      "Debug" "Profile" "Release")
  endif()
endif()
# Define settings for the Profile build mode.
set(CMAKE_EXE_LINKER_FLAGS_PROFILE "${CMAKE_EXE_LINKER_FLAGS_RELEASE}")
set(CMAKE_SHARED_LINKER_FLAGS_PROFILE "${CMAKE_SHARED_LINKER_FLAGS_RELEASE}")
set(CMAKE_C_FLAGS_PROFILE "${CMAKE_C_FLAGS_RELEASE}")
set(CMAKE_CXX_FLAGS_PROFILE "${CMAKE_CXX_FLAGS_RELEASE}")

# lot 406: the C++ cores of native/ ( the crypt and the OCR ) are compiled
# by this project with /W4 /WX, and the CI compiles them with -std=c++17:
# without this line MSVC would keep its default ( C++14 ) and a C++17
# construct would go green on the CI and break the Windows build of the
# user. The two compilers now read the same standard.
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# Use Unicode for all projects.
add_definitions(-DUNICODE -D_UNICODE)

# Compilation settings that should be applied to most targets.
#
# Be cautious about adding new options here, as plugins use this function by
# default. In most cases, you should add new options to specific targets instead
# of modifying this function.
function(APPLY_STANDARD_SETTINGS TARGET)
  target_compile_features(${TARGET} PUBLIC cxx_std_17)
  target_compile_options(${TARGET} PRIVATE /W4 /WX /wd4100)
  target_compile_options(${TARGET} PRIVATE /EHsc)
  target_compile_definitions(${TARGET} PRIVATE "_HAS_EXCEPTIONS=0")
  target_compile_definitions(${TARGET} PRIVATE "$<$<CONFIG:Debug>:_DEBUG>")
endfunction()

# Flutter library and tool build rules.
set(FLUTTER_MANAGED_DIR "${CMAKE_CURRENT_SOURCE_DIR}/flutter")
add_subdirectory(${FLUTTER_MANAGED_DIR})

# Lot 645: GNUInstallDirs caches the full man path on the first
# configure, when the default prefix still names Program Files. Keep
# the vendor pages in the staging tree on every configure.
set(CMAKE_INSTALL_FULL_MANDIR
  "${CMAKE_BINARY_DIR}/imgc_vendor_stage/share/man" CACHE PATH "" FORCE)
# Application build; see runner/CMakeLists.txt.
add_subdirectory("runner")


# Generated plugin build rules, which manage building the plugins and adding
# them to the application.
include(flutter/generated_plugins.cmake)


# === Installation ===
# Support files are copied into place next to the executable, so that it can
# run in place. This is done instead of making a separate bundle (as on Linux)
# so that building and running from within Visual Studio will work.
set(BUILD_BUNDLE_DIR "$<TARGET_FILE_DIR:${BINARY_NAME}>")
# Make the "install" step default, as it's required to run.
set(CMAKE_VS_INCLUDE_INSTALL_TO_DEFAULT_BUILD 1)
if(CMAKE_INSTALL_PREFIX_INITIALIZED_TO_DEFAULT)
  set(CMAKE_INSTALL_PREFIX "${BUILD_BUNDLE_DIR}" CACHE PATH "..." FORCE)
endif()

# Lot 529: the vendors of the codecs under the runner ( the aom, the jxl,
# the brotli and the highway ) write their install rules below the plain
# CMAKE_INSTALL_PREFIX. Every rule of the bundle below bakes its
# DESTINATION at generate time from the prefix of this line, the raw
# $<TARGET_FILE_DIR:...> of the bundle left in the prefix cannot name a
# folder on Windows at install time ( the angle brackets ), the INSTALL
# step of the build dies on the first vendor entry. Every configure starts
# over from the bundle, the end of this file leaves a staging folder of
# the build tree in the cache for the vendors.
set(CMAKE_INSTALL_PREFIX "${BUILD_BUNDLE_DIR}" CACHE PATH "" FORCE)

set(INSTALL_BUNDLE_DATA_DIR "${CMAKE_INSTALL_PREFIX}/data")
set(INSTALL_BUNDLE_LIB_DIR "${CMAKE_INSTALL_PREFIX}")

install(TARGETS ${BINARY_NAME} RUNTIME DESTINATION "${CMAKE_INSTALL_PREFIX}"
  COMPONENT Runtime)

install(FILES "${FLUTTER_ICU_DATA_FILE}" DESTINATION "${INSTALL_BUNDLE_DATA_DIR}"
  COMPONENT Runtime)

install(FILES "${FLUTTER_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
  COMPONENT Runtime)

if(PLUGIN_BUNDLED_LIBRARIES)
  install(FILES "${PLUGIN_BUNDLED_LIBRARIES}"
    DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
    COMPONENT Runtime)
endif()
# Lot 393: the child of the OCR runs inside the AppContainer of the
# runner, it reads the folder of the executable and nothing of the
# repository above. The onnxruntime.dll of the project root rides
# beside the exe, the loader of the child finds it there.
# Lot 613: a WinML build deploys its own onnxruntime.dll from the pinned
# Microsoft.Windows.AI.MachineLearning package. Installing the repository
# copy as well would overwrite it beside the exe and the loader would then
# bind to a runtime without the DML provider. The benchmark worker does not
# open the legacy ORT library, so the WinML build keeps a single runtime.
if(NOT LESTANG_WINML_OCR)
  if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/../onnxruntime.dll")
    install(FILES "${CMAKE_CURRENT_SOURCE_DIR}/../onnxruntime.dll"
      DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
      COMPONENT Runtime)
  endif()
endif()

# Lot 637: the i18n core formats through ICU. The two libraries it
# links and the data it reads ride beside the exe, the loader of the
# runner finds them there like the onnxruntime.dll above. The data
# is icudt79.dll, the data DLL that icuuc79.dll imports at load
# time, built from the filtered tree of native/i18n/icu-data-filter.json
# once by tools/build_icu_vendor.ps1; a clone without the vendor
# folder skips these rules and lib/core/native_i18n.dart then
# answers isSupported false instead of formatting on the defaults
# of the root bundle.
set(LESTANG_ICU_BIN_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../native/i18n/vendor/icu/bin")
if(EXISTS "${LESTANG_ICU_BIN_DIR}")
  file(GLOB LESTANG_ICU_LIBS
    "${LESTANG_ICU_BIN_DIR}/icuuc??.dll"
    "${LESTANG_ICU_BIN_DIR}/icuin??.dll")
  if(LESTANG_ICU_LIBS)
    install(FILES ${LESTANG_ICU_LIBS}
      DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
      COMPONENT Runtime)
  endif()
  file(GLOB LESTANG_ICU_DATA
    "${LESTANG_ICU_BIN_DIR}/icudt??.dll"
    "${LESTANG_ICU_BIN_DIR}/icudt??l.dat")
  if(LESTANG_ICU_DATA)
    install(FILES ${LESTANG_ICU_DATA}
      DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
      COMPONENT Runtime)
  endif()
endif()
# Copy the native assets provided by the hook/build.dart from all packages.
set(NATIVE_ASSETS_DIR "${PROJECT_BUILD_DIR}native_assets/windows/")
install(DIRECTORY "${NATIVE_ASSETS_DIR}"
   DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
   COMPONENT Runtime)

# Fully re-copy the assets directory on each build to avoid having stale files
# from a previous install.
set(FLUTTER_ASSET_DIR_NAME "flutter_assets")
install(CODE "
  file(REMOVE_RECURSE \"${INSTALL_BUNDLE_DATA_DIR}/${FLUTTER_ASSET_DIR_NAME}\")
  " COMPONENT Runtime)
install(DIRECTORY "${PROJECT_BUILD_DIR}/${FLUTTER_ASSET_DIR_NAME}"
  DESTINATION "${INSTALL_BUNDLE_DATA_DIR}" COMPONENT Runtime)

# Install the AOT library on non-Debug builds only.
install(FILES "${AOT_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_DATA_DIR}"
  CONFIGURATIONS Profile;Release
  COMPONENT Runtime)

# Lot 529: the second half of the pair above. Every rule of the bundle
# above has baked its DESTINATION already, the cache now holds the folder
# where the install rules of the vendors stage at install time, the
# bundle never consumes them and the folder rides inside the build tree.
set(CMAKE_INSTALL_PREFIX "${CMAKE_BINARY_DIR}/imgc_vendor_stage" CACHE PATH "" FORCE)
