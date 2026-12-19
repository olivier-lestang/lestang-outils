/* Lot 452: the debug runs tell what the viewer does, one timestamped
   line in design-debug.log next to the executable ( the house design
   log of the lot 244, the release never writes ): every notch of the
   wheel with the moving target of the spring, the landing of the
   glide, every zoom change, the render asks of the worker with their
   bytes, the evictions of the image cache with the budget left. The
   tests walk the wiring of the logs in the sources.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the sources carry the debug logs of the lot', () {
    String src(String p) =>
        File(p).readAsStringSync().replaceAll('\r\n', '\n');

    /* the viewer: the notch lines, the settle line, the zoom changes
       and the ctrl + wheel all ride the design log */
    final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart');
    expect(viewer.contains('pdf_view_log.dart'), isTrue);
    expect(viewer.contains('viewer wheel notch'), isTrue);
    expect(viewer.contains('viewer wheel settle'), isTrue);
    expect(viewer.contains('viewer wheel ctrl+zoom'), isTrue);
    expect(viewer.contains('viewer wheel jump'), isTrue);
    expect(viewer.contains('viewer zoom '), isTrue);
    expect(viewer.contains('WheelScrollAxis'), isTrue);

    /* the rendered page: the render asks, the bytes of the answers,
       the evictions with the budget of the image cache */
    final page = src('lib/pdf_editor/ui/viewer/rendered_page.dart');
    expect(page.contains('render ask '), isTrue);
    expect(page.contains('render done '), isTrue);
    expect(page.contains('render evict '), isTrue);
    expect(page.contains('currentSizeBytes'), isTrue);

    /* the app logs its image cache cap at startup */
    final main = src('lib/main.dart');
    expect(main.contains('design_log.dart'), isTrue);
    expect(main.contains('image cache capped at'), isTrue);

    /* the CI answers the branch of the lot */
    final ci = src('.github/workflows/ci.yml');
    expect(ci.contains('lot-452-debug-logs'), isTrue);
  });
}
