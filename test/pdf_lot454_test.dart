/* Lot 454: the stage wears the window itself ( the grey wash of
   the canvas walks out, the pages sit on the blue of the window
   directly ), a page narrower than the window reads at its centre
   and the vertical scrollbar rides the right edge of the window (
   it rode the right edge of the page column before ), the
   continuous list keeps its tiles warm two pages beyond the
   window ( the bitmap of the next page renders and decodes while
   it still sits off screen, the hitch of the last notches of
   every glide walks out ), the wheel spring reads its elapsed in
   microseconds and settles under looser bounds, and the shared
   BoxField lifts the ink of its words the whole pixels the real
   font of the machine left it low ( the measured probe of
   ink_center.dart, the story of the lots 436-440 ).
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/ui/viewer/pdf_viewer.dart';

PdfViewer _stage(Translator tr, {int layout = 2, double zoom = 100}) =>
    PdfViewer(
      translator: tr,
      dark: false,
      layout: layout,
      zoomPercent: zoom,
      pageCount: 3,
      currentPage: 1,
      onPage: (_) {},
      pageOf: (page) => SizedBox(key: ValueKey('page$page')),
      onOpen: () {},
    );

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a page narrower than the window reads at its centre',
      (tester) async {
    final tr = Translator('fr');
    /* the A4 page at 100 % asks 714: the page sits at the middle
       of the STAGE ( the old road pinned it to the left edge of
       the scroll ), whatever the width the test bench answers.
       Lot 455: the kGray500 frame takes its 1 px on each side,
       the content of the page answers 712 */
    await _pump(tester, _stage(tr));
    final stage = tester.getRect(find.byType(PdfViewer));
    final page = tester.getRect(find.byKey(const ValueKey('page1')));
    expect(page.width, closeTo(712, 0.5));
    expect(page.center.dx, closeTo(stage.center.dx, 0.5),
        reason: 'stage=$stage page=$page');
    /* the column answers at least the width of the stage: the
       vertical scrollbar rides its right edge, not the right
       edge of the page column */
    /* two scrollbars answer the list: the horizontal seat at the
       window and the vertical one hugging the list. The LAST of
       the ancestors walks the depth first: the vertical scrollbar,
       the one that rides the right edge of the window */
    final bar = tester.getRect(find
        .ancestor(
            of: find.byType(ListView), matching: find.byType(Scrollbar))
        .last);
    expect(bar.right, closeTo(stage.right, 0.5),
        reason: 'stage=$stage bar=$bar');
  });

  testWidgets('the single page reads at the centre of the screen too',
      (tester) async {
    final tr = Translator('fr');
    await _pump(tester, _stage(tr, layout: 0));
    final stage = tester.getRect(find.byType(PdfViewer));
    final page = tester.getRect(find.byKey(const ValueKey('page1')));
    /* the seats of the page read symmetric ( 8 on each edge ),
       the page lands on the exact middle of the stage */
    expect(page.center.dx, closeTo(stage.center.dx, 0.5),
        reason: 'stage=$stage page=$page');
  });

  testWidgets('the continuous list keeps its tiles warm ahead',
      (tester) async {
    final tr = Translator('fr');
    await _pump(tester, _stage(tr));
    /* about two pages beyond the window: the render ask and the
       decode of the next page land while it still sits off
       screen */
    expect(tester.widget<ListView>(find.byType(ListView)).cacheExtent,
        kPageCacheExtent);
  });

  test('the spring glides through the short frames of the desktop', () {
    /* lot 456: one notch of 60 px answered in ~5 ms frames ( the
       Windows desktop walks its ticker at that rate ): the
       flywheel pours its impulse once, every step is tiny, the
       travel monotonic, the exact decay never overshoots */
    var pos = 0.0;
    var vel = 60.0 / kWheelGlideTau;
    const target = 60.0;
    for (var i = 0; i < 300; i++) {
      final s = wheelGlideStep(pos, vel, 1 / 200);
      pos = s.pos;
      vel = s.vel;
      expect(pos, lessThanOrEqualTo(target + 1e-9));
    }
    expect(pos, greaterThan(target - 0.5));
  });

  test('the sources carry the wiring of the lot', () {
    String src(String p) =>
        File(p).readAsStringSync().replaceAll('\r\n', '\n');

    final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart');
    /* the grey wash of the canvas walked out, the pages sit on
       the window itself */
    expect(viewer.contains('p.canvas'), isFalse);
    /* the column answers at least the window, the page centres,
       the scrollbar rides the window edge */
    expect(viewer.contains('LayoutBuilder'), isTrue);
    expect(viewer.contains('width: contentW'), isTrue);
    /* the tiles stay warm two pages beyond the window */
    expect(viewer.contains('kPageCacheExtent'), isTrue);
    expect(viewer.contains('cacheExtent: kPageCacheExtent'), isTrue);
    /* the spring reads microseconds and settles under the
       looser bounds of the lot 454 */
    expect(viewer.contains('inMicroseconds'), isTrue);
    expect(viewer.contains('kWheelSettlePx = 0.5'), isTrue);
    expect(viewer.contains('kWheelSettleVel = 8.0'), isTrue);

    /* lot 456: the measured ink of the box walked out, the boxes
       ride the search bar of the conjugations now */
    expect(File('lib/shared/box_field.dart').existsSync(), isFalse,
        reason: 'the old framed box still sits in the tree');
    expect(File('lib/shared/ink_center.dart').existsSync(), isFalse,
        reason: 'the ink probe still sits in the tree');
    final bar = src('lib/pdf_editor/ui/shared/search_bar.dart');
    expect(bar.contains('class SearchBarTemplate'), isTrue);

    /* the CI answers the branch of the lot */
    final ci = src('.github/workflows/ci.yml');
    expect(ci.contains('lot-454-blue-centered-stage'), isTrue);
  });
}
