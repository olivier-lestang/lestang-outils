/* Lot 465 contract, carried by lot 501: a wheel notch reads the
   viewport, the impulse target is retargetable and the viewer owns no
   velocity integrator or ticker. The pure contract tests live in
   pdf_lot501_test.dart. SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the sources carry the wiring of the lot', () {
    String src(String p) =>
        File(p).readAsStringSync().replaceAll('\r\n', '\n');

    final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart');
    final wheel = src('lib/pdf_editor/ui/viewer/wheel_scroll.dart');
    expect(wheel.contains('kWheelNotchFrac = 0.10'), isTrue);
    expect(wheel.contains('kWheelCranRefPx = 100.0'), isTrue);
    expect(wheel.contains('wheelTarget'), isTrue);
    expect(wheel.contains('kWheelAnimationDuration'), isTrue);
    expect(viewer.contains('viewportDimension'), isTrue);
    expect(viewer.contains('Ticker('), isFalse);
    expect(viewer.contains('wheelGlideStep'), isFalse);
    /* the sealed wheel of the 457 never moves */
    expect(viewer.split('onPointerSignal: _onWheelSignal').length, 3);
    expect(viewer.contains('behavior: HitTestBehavior.opaque'), isTrue);
    expect(viewer.contains('kReportStep = 8.0'), isTrue);

    /* the CI answers the branch of the lot */
    final ci = src('.github/workflows/ci.yml');
    expect(ci.contains('lot-465-chromium-flight'), isTrue);
    expect(ci.contains('lot-501-option-a-scroll'), isTrue);
  });
}
