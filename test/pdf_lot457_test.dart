/* Lot 457: the digits of the two number boxes sit their INK on the
   middle of their frame. The recipe of the conjugations centres the
   LINE BOX of the font, the bearings of its glyphs leave the ink a
   pixel or two left of the middle ( the tail of the "7" of the page
   box, the " %" of the zoom box read the widest right gap on the
   machine of Olivier ): the field measures the horizontal ink of
   its own words the way the vertical probe of the 439 did and hands
   its whole-pixel answer to the bar, the padding of the bar moves
   the centring domain of the line, the frame never moves. And the
   wheel sits SEALED above the stage: the tile listeners answered
   nothing over the margins and the gutters of their tiles, a cran
   that fell under the cursor there reached the scrollable itself
   and the native line jump threw the stage a whole 100 px at once
   ( the log read the rebase of a full cran at every page change ),
   the rebase that followed killed the speed of the flywheel
   mid-burst while its landing target kept walking a gap no dead
   speed ever closed ( the log read settle ticks=56817 ). The
   listeners walk OPAQUE now, the rebase abandons its target: every
   cran reaches the flywheel, the decay of the speed alone carries
   the stage, the glide reads the logarithmic tail Olivier asked.
   Lot 459: the measured seat of the digits walks back out (
   Olivier asks the geometry of the 456 back, see
   pdf_lot459_test.dart ), the field never measures the ink of its
   words again. The SEALED WHEEL of this lot stays: the listeners
   walk OPAQUE above the stage, the rebase abandons its landing
   target, the flywheel keeps its glide.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/ui/viewer/pdf_viewer.dart';

PdfViewer _stage(Translator tr, {int layout = 2}) => PdfViewer(
      translator: tr,
      dark: false,
      layout: layout,
      zoomPercent: 100,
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
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the wheel listeners answer opaque over their whole seat',
      (tester) async {
    final tr = Translator('fr');
    void expectOpaque() {
      /* Lot 457: the Scrollable of the FRAMEWORK rides its own
         Listener ( onPointerSignal, its default behavior )
         ABOVE the viewport of the stage: the scrollable owns
         that one. The walk here asks the DEEPEST wheel listener
         of every seat alone: the one the resolver hears first
         answers opaque, its whole tile stays sealed, the cran
         never falls under the page to the native jump */
      final listeners = tester.elementList(find.byWidgetPredicate(
              (w) => w is Listener && w.onPointerSignal != null))
          .toList();
      expect(listeners, isNotEmpty);
      bool covers(Element above, Element el) {
        var found = false;
        above.visitChildren((child) {
          if (child == el) {
            found = true;
          } else {
            found = covers(child, el) || found;
          }
        });
        return found;
      }

      for (final el in listeners) {
        /* the listener of the FRAMEWORK Scrollable sits ABOVE
           the cran listeners of the stage: skip every wheel
           listener that covers another one, the walk asks the
           DEEPEST of every seat, the one the resolver hears
           first */
        final covered =
            listeners.any((other) => other != el && covers(el, other));
        if (covered) continue;
        expect((el.widget as Listener).behavior, HitTestBehavior.opaque,
            reason: 'a wheel listener of the stage reads transparent');
      }
    }

    /* the continuous layout: the listener of every tile carries the
       margin under its page and the gutters beside it */
    await _pump(tester, _stage(tr));
    expectOpaque();
    /* the single layout: the listener wraps the padding of the
       spread too */
    await _pump(tester, _stage(tr, layout: 0));
    expectOpaque();
  });

  test('the sources carry the wiring of the lot', () {
    String src(String p) =>
        File(p).readAsStringSync().replaceAll('\r\n', '\n');

    /* the viewer: the sealed wheel and the rebase that abandons its
       landing target, the flywheel untouched */
    final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart');
    expect(viewer.contains('behavior: HitTestBehavior.opaque'), isTrue);
    expect(viewer.split('onPointerSignal: _onWheelSignal').length, 3);
    expect(viewer.contains('_wheelVt = pos.pixels'), isTrue,
        reason: 'the vertical rebase keeps its landing target');
    expect(viewer.contains('_wheelHt = pos.pixels'), isTrue,
        reason: 'the horizontal rebase keeps its landing target');
    expect(viewer.contains('kWheelGlideTau = 0.10'), isTrue);
    expect(viewer.contains('kWheelSpringK'), isFalse);
    expect(viewer.contains('rebase'), isTrue);
    expect(viewer.contains('kReportStep = 8.0'), isTrue);
    expect(viewer.contains('kPageFrame'), isTrue);

    /* lot 459: the measured lift of the digits walks back out, the
       bar of the conjugations rides its recipe alone */
    final bar = src('lib/pdf_editor/ui/shared/search_bar.dart');
    expect(bar.contains('class SearchBarTemplate'), isTrue);
    expect(bar.contains('wordShift'), isFalse,
        reason: 'the measured lift of the 457 still rides the bar');
    expect(bar.contains('strutStyle'), isFalse);
    expect(bar.contains('Transform.translate'), isFalse);
    expect(bar.contains('inkCenterShift'), isFalse);

    /* lot 459: the number field never measures the ink of its
       words, the digits ride the natural line of their font */
    final number = src('lib/pdf_editor/ui/statusbar/number_field.dart');
    expect(number.contains('statusWordShift'), isFalse,
        reason: 'the ink probe of the 457 still sits in the field');
    expect(number.contains('wordShift:'), isFalse,
        reason: 'the field still hands its measured answer to the bar');
    expect(number.contains('SearchBarTemplate('), isTrue);
    expect(number.contains('digitsOnly'), isTrue);
    expect(File('lib/shared/ink_center.dart').existsSync(), isFalse,
        reason: 'the shared module of the measured ink walked back in');

    /* the CI answers the branch of the lot */
    final ci = src('.github/workflows/ci.yml');
    expect(ci.contains('lot-457-sealed-wheel-ink-digits'), isTrue);
  });
}
