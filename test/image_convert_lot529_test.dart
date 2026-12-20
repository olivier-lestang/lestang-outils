/* Lot 529: the source contracts of the Windows 10 floor of the runner.
   The pins keep the build honest: the cmake of the vendored libaom
   writes its Windows flags into the global cache flag variables, the
   Windows 7 floor hides the AppContainer of the sandbox and the runner
   stops compiling, the tokens of the vendor ride out of the cache, the
   runner flags come back after the vendor and its C additions ride
   again on the targets of the aom build alone, the app never targets
   anything older than Windows 10 and the install rules of the vendors
   stage below a folder of the build tree instead of the bundle.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final runner = File('windows/runner/CMakeLists.txt').readAsStringSync();
  final root = File('windows/CMakeLists.txt').readAsStringSync();

  test('the vendor tokens ride out of the cache flags', () {
    expect(
        runner,
        contains(
            r'list(FILTER _imgc_flag_vars INCLUDE REGEX "^CMAKE_(C|CXX)_FLAGS")'));
    expect(runner, contains('the configures before this lot let the vendor'));
    // the polluting set of the aom_configure of the vendor
    for (final pin in <String>[
      r'"-D_WIN32_WINNT=0x0601"',
      r'"-D_CRT_SECURE_NO_WARNINGS"',
      r'"/std:c11"',
      r'"/std:c++17"',
      r'"/W3"',
      r'"/wd4996"',
      r'"/MP"',
    ]) {
      expect(runner, contains(pin));
    }
    expect(
        runner,
        contains(
            r'string(REPLACE "${_imgc_junk}" "" _imgc_clean "${${_imgc_flag_var}}")'));
    expect(runner,
        contains(r'set(${_imgc_flag_var} "${_imgc_clean}" CACHE STRING "" FORCE)'));
  });

  test('the runner flags come back after the vendor', () {
    expect(
        runner,
        contains(
            r'add_subdirectory("${CMAKE_SOURCE_DIR}/../native/image_convert/vendor/libaom"'));
    expect(runner,
        contains(r'set(_imgc_flag_saved_${_imgc_flag_var} "${${_imgc_flag_var}}")'));
    expect(
        runner,
        contains(
            r'set(${_imgc_flag_var} "${_imgc_flag_was}" CACHE STRING "" FORCE)'));
    expect(runner, contains(r'get_directory_property(_imgc_aom_targets'));
    // the C additions of the vendor ride on the compiling targets of the
    // aom build alone, never on the runner, never on the custom targets
    expect(
        runner,
        contains(
            r'^(STATIC_LIBRARY|OBJECT_LIBRARY|SHARED_LIBRARY|MODULE_LIBRARY|EXECUTABLE)$'));
    expect(
        runner,
        contains(
            r'target_compile_options(${_imgc_aom_target} PRIVATE ${_imgc_aom_c_flags})'));
    // the vendor remembers its flags in its own AOM_C_FLAGS cache and
    // never re-adds them, the exact list rides on the aom build alone
    expect(runner, contains(r'set(_imgc_aom_c_flags'));
    expect(runner, contains('never re-adds them on the configures that follow'));
  });

  test('the app never targets anything older than Windows 10', () {
    expect(
        runner,
        contains(
            r'target_compile_definitions(${BINARY_NAME} PRIVATE "_WIN32_WINNT=0x0A00" "WINVER=0x0A00")'));
  });

  test('the vendors stage their install rules below the build tree', () {
    // the vendors never install into the bundle: the staging pair of
    // the root points the fallback prefix of the install scripts at a
    // quarantine folder ( the builtin skip of CMake proved a no-op on a
    // subdirectory scope here, the fix rides the vendor: the docs of
    // the brotli are whole again, its unguarded man rule finds its
    // pages )
    expect(runner, contains('proved a no-op on a subdirectory scope here'));
    expect(runner, contains('the docs of the vendored brotli are whole again'));
    expect(root, contains('the vendors of the codecs under the runner'));
    expect(root,
        contains(r'set(CMAKE_INSTALL_PREFIX "${BUILD_BUNDLE_DIR}" CACHE PATH "" FORCE)'));
    expect(
        root,
        contains(r'set(CMAKE_INSTALL_PREFIX "${CMAKE_BINARY_DIR}/imgc_vendor_stage" CACHE PATH "" FORCE)'));
    // the raw bundle prefix cannot name a folder on Windows at install
    // time, the vendors never write into the bundle
    expect(root,
        contains('folder on Windows at install time ( the angle brackets )'));
    expect(root, contains('imgc_vendor_stage'));
    // the brotli cmake installs four man pages through an unguarded
    // rule, the docs ride the vendor again since this lot
    for (final page in <String>[
      'constants.h.3',
      'decode.h.3',
      'encode.h.3',
      'types.h.3',
    ]) {
      expect(
          File('native/image_convert/vendor/libjxl/third_party/brotli/docs/'
                  '$page')
              .existsSync(),
          isTrue);
    }
  });
}
