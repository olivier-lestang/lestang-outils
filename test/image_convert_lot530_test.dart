/* Lot 530: the plan twins and the fixed error buffer. The capacity
   of every encode answers BEFORE the pixels, the facade allocates
   once, the double walk of the capacity probe retires. The error
   road of the native core never allocates either: the message lives
   in a fixed thread_local buffer, a long message truncates instead
   of throwing. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final header = File('native/image_convert/image_convert.h')
      .readAsStringSync();
  final core = File('native/image_convert/image_convert.cpp')
      .readAsStringSync();
  final smoke = File('native/image_convert/image_convert_smoke.cpp')
      .readAsStringSync();
  final facade = File('lib/image_convert/image_convert_client.dart')
      .readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the ABI answers the plan twins', () {
    expect(header, contains('IMGC_EXPORT int imgc_convert_plan('));
    expect(header, contains('IMGC_EXPORT int imgc_encode_rgb_plan('));
    expect(core, contains('imgc_convert_plan: the bomb guards refuse the image'));
    expect(core, contains('imgc_encode_rgb_plan: the bomb guards refuse the'));
  });

  test('the native error buffer stays fixed and noexcept', () {
    expect(core, contains('thread_local char g_lastError[256]'));
    expect(core, contains('void setError(const char* message) noexcept'));
    expect(core, contains('IMGC_EXPORT const char* imgc_last_error(void) noexcept'));
  });

  test('the smoke proves the plan twins', () {
    expect(smoke, contains('static void testConvertPlan()'));
    expect(smoke, contains('static void testEncodePlan()'));
    expect(smoke, contains('run("testConvertPlan", testConvertPlan);'));
    expect(smoke, contains('run("testEncodePlan", testEncodePlan);'));
  });

  test('the facade binds the plan twins', () {
    for (final pin in <String>[
      "lib.lookupFunction<_ConvertPlanC, _ConvertPlanD>('imgc_convert_plan')",
      "lib.lookupFunction<_EncodePlanC, _EncodePlanD>('imgc_encode_rgb_plan')",
      'ImageConvertPlan convertPlan(',
      'ImageEncodePlan encodePlan(',
      'class ImageConvertPlan {',
      'class ImageEncodePlan {',
      'final plan = convertPlan(bytes, request);',
      'final plan = encodePlan(rgb, width, height, request);',
      'final plan = resizePlan(pixels.width, pixels.height, request);',
      'the native convert plan answered',
      'the native encode plan answered',
    ]) {
      expect(facade, contains(pin));
    }
  });

  test('the CI keeps the lot proven', () {
    expect(ci, contains('lot-530-image-plan-hardening'));
    expect(ci, contains('imgc_convert_plan'));
    expect(ci, contains('imgc_encode_rgb_plan'));
  });
}
