/* Lot 582: the window family walks one file. Every original
   file keeps its header, its tests and its assertions
   verbatim below; its top-level declarations walk the
   top level of this file ( the lesson of the lot 581: a
   const demoted to a local of a closure reddens the
   analyze ), a colliding name walks the prefix of the
   original lot of its file. The ceiling pin of the
   living comment walks here too (4 sources, 311-582).
    */

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'dart:ui' show Rect, Size, Offset;
import 'package:lestang_outils/core/window_setup/window_setup.dart';
import 'package:lestang_outils/pdf_editor/ui/statusbar/window_size.dart';
import 'package:lestang_outils/core/window_spawn/window_spawn.dart';

void main() {
  group('window boot', () {
    // original file: window_boot_test.dart
    /* Lot 466: the boot of the window answers two asks of Olivier. The
       app never opens full screen: the boot never wakes the maximized
       flag of the last session, the plain shape the user left answers
       alone ( the net keeps storing the flag for the store, the plain
       base of a maximized session keeps walking ). And the white
       rectangle over the black background never flashes again: the
       reveal of the window waits for the first painted frame, the
       runner kept the window hidden since the lot 346, the old show()
       of the ready callback revealed the empty native surface before
       the engine painted anything.
        */
    test('the sources carry the wiring of the lot', () {
      String src(String p) =>
          File(p).readAsStringSync().replaceAll('\r\n', '\n');

      final window =
          src('lib/core/window_setup/application/app_window.dart');
      /* the boot never wakes a window maximized: nobody asked the app
         to open full screen, the flag of the last session keeps
         walking into the store alone */
      expect(window.contains('windowManager.maximize()'), isFalse,
          reason: 'the boot still restores the maximized flag');
      /* the net keeps the flag and the plain shape of a maximized
         session ( the store of the 394 walks on ) */
      expect(window.contains('windowPlainBase'), isTrue);
      expect(window.contains('isMaximized'), isTrue);
      /* the reveal waits for the first painted frame: the post-frame
         callback answers the first frame with a short breath, the
         guard timer keeps a silent engine from hiding the app */
      expect(window.contains('windowManager.show()'), isTrue);
      expect(window.contains('addPostFrameCallback'), isTrue);
      expect(window.contains('Duration(milliseconds: 50)'), isTrue);
      expect(window.contains('Duration(seconds: 2)'), isTrue);
      /* the net starts behind the revealed window, never before */
      expect(window.indexOf('_WindowGuard.start()'), greaterThan(
          window.indexOf('windowManager.show()')));

      /* the CI answers the branch of the lot */
      final ci = src('.github/workflows/ci.yml');
      expect(ci.contains("'lot-*'"), isTrue);
    });
  });

  group('window geometry', () {
    // original file: window_geometry_test.dart
    /* The geometry of the windows ( lot 199 ): the rule shared by the
       main window and the standalone PDF editor windows. Pure code, the
       test suite walks it.  */
    test('a silent screen keeps the template size', () {
      expect(windowSizeFor(null), kWindowDefaultSize);
      expect(kWindowDefaultSize, const Size(1280, 720));
    });

    test('a small screen takes the template, capped at its own height', () {
      /* a full hd screen keeps the template width, its full height */
      expect(windowSizeFor(const Size(1920, 1080)), const Size(1280, 1080));
      /* a screen narrower than the template shrinks to itself */
      expect(windowSizeFor(const Size(1000, 800)), const Size(1000, 800));
    });

    test('a generous screen gives three quarters of its space', () {
      expect(windowSizeFor(const Size(3840, 2160)), const Size(2880, 1620));
      expect(windowSizeFor(const Size(2560, 1440)), const Size(1920, 1080));
    });

    test('the smallest window the app accepts', () {
      expect(kWindowMinSize, const Size(720, 560));
    });

    /* lot 323: the reach guard, pure vectors on a 1920 x 1040 desk */

    const desk = <Rect>[Rect.fromLTWH(0, 0, 1920, 1040)];
    const twins = <Rect>[
      Rect.fromLTWH(0, 0, 1920, 1040),
      Rect.fromLTWH(1920, 0, 1920, 1040),
    ];

    test('a reachable window never moves', () {
      const w1 = Rect.fromLTWH(100, 100, 800, 600);
      expect(clampWindowToDisplays(w1, desk), w1);
      /* the body walks out but the title band keeps a whole square:
         the drag owns its place, the guard stays away */
      const w2 = Rect.fromLTWH(-700, 100, 800, 600);
      expect(clampWindowToDisplays(w2, desk), w2);
    });

    test('the reach reads the title band only', () {
      const w = Rect.fromLTWH(-760, 100, 800, 600);
      expect(windowReachable(w, desk), isTrue);
      expect(windowReachable(w, desk, minVisible: 41), isFalse);
      const sliver = Rect.fromLTWH(-770, 100, 800, 600);
      expect(windowReachable(sliver, desk), isFalse);
    });

    test('a lost window walks back to the nearest edge', () {
      /* left: the left edge of the desk answers */
      expect(clampWindowToDisplays(const Rect.fromLTWH(-1500, 100, 800, 600), desk),
          const Rect.fromLTWH(0, 100, 800, 600));
      /* right: the right edge answers, the size never changes */
      expect(clampWindowToDisplays(const Rect.fromLTWH(2500, 100, 800, 600), desk),
          const Rect.fromLTWH(1120, 100, 800, 600));
      /* above: the title band comes back to the top */
      expect(clampWindowToDisplays(const Rect.fromLTWH(100, -700, 800, 600), desk),
          const Rect.fromLTWH(100, 0, 800, 600));
      /* below: the bottom edge answers */
      expect(clampWindowToDisplays(const Rect.fromLTWH(100, 1200, 800, 600), desk),
          const Rect.fromLTWH(100, 440, 800, 600));
    });

    test('two desks keep their window, a lost one picks the closest', () {
      /* a window that spans the two desks is reachable, it stays */
      const span = Rect.fromLTWH(1500, 100, 800, 600);
      expect(clampWindowToDisplays(span, twins), span);
      /* beyond both: the second desk is the closest, the window hugs
         its right edge */
      expect(clampWindowToDisplays(const Rect.fromLTWH(4000, 100, 800, 600), twins),
          const Rect.fromLTWH(3040, 100, 800, 600));
      /* a monitor unplugged: the second desk walks out, the window
         of the void comes back to the edge of the first */
      const orphan = Rect.fromLTWH(2000, 100, 800, 600);
      expect(clampWindowToDisplays(orphan, desk),
          const Rect.fromLTWH(1120, 100, 800, 600));
    });

    test('an empty desk answers the window itself', () {
      const w = Rect.fromLTWH(-1500, 100, 800, 600);
      expect(clampWindowToDisplays(w, const <Rect>[]), w);
      expect(windowReachable(w, const <Rect>[]), isFalse);
    });

    test('the place of a session walks through its string', () {
      const r = Rect.fromLTWH(-100.5, 50.25, 1280, 720);
      final text = encodeWindowGeometry(r, maximized: true);
      expect(text, '-100.5,50.25,1280.0,720.0,1');
      final back = decodeWindowGeometry(text);
      expect(back, isNotNull);
      expect(back!.rect, r);
      expect(back.maximized, isTrue);
      expect(decodeWindowGeometry(encodeWindowGeometry(r, maximized: false))!
          .maximized, isFalse);
    });

    test('a wild place answers nothing', () {
      expect(decodeWindowGeometry(null), isNull);
      expect(decodeWindowGeometry(''), isNull);
      expect(decodeWindowGeometry('abc'), isNull);
      expect(decodeWindowGeometry('1,2,3'), isNull);
      expect(decodeWindowGeometry('a,b,c,d,1'), isNull);
      /* an empty shape never boots a window */
      expect(decodeWindowGeometry('1,2,0,4,0'), isNull);
      expect(decodeWindowGeometry('1,2,300,-4,0'), isNull);
      expect(decodeWindowGeometry('1,2,300,4,9'), isNotNull);
    });

    test('the base of a maximized session is the plain shape it left', () {
      const plain = Rect.fromLTWH(10, 20, 1280, 720);
      const full = Rect.fromLTWH(0, 0, 1920, 1080);
      expect(windowPlainBase(null), isNull);
      expect(windowPlainBase(const SavedWindowGeometry(full, true)), isNull);
      expect(windowPlainBase(const SavedWindowGeometry(plain, false)), plain);
    });

    test('a stored shape under the minimum never boots', () {
      expect(windowShapeUsable(const Rect.fromLTWH(0, 0, 160, 28)), isFalse);
      expect(windowShapeUsable(const Rect.fromLTWH(0, 0, 699, 1113)), isFalse);
      expect(windowShapeUsable(const Rect.fromLTWH(0, 0, 720, 560)), isTrue);
      expect(windowShapeUsable(const Rect.fromLTWH(0, 0, 1680, 1113)), isTrue);
    });
  });

  group('window size', () {
    // original file: window_size_test.dart
    /* Lot 325: the label of the window dimensions chip. Pure Dart,
       no widgets: the chip reads the MediaQuery of the window, the
       label says the logical pixels, the physical pixels when the
       device scale differs and the scale rate.
        */

    test('scale one: the logical pixels and the rate alone', () {
      expect(
          windowSizeLabel('Fenêtre', 'Échelle', 1280, 720, 1),
          'Fenêtre : 1280 × 720 · Échelle : 100 %');
    });

    test('fractional scale: the physical pixels walk between', () {
      expect(windowSizeLabel('Fenêtre', 'Échelle', 1024, 768, 1.25),
          'Fenêtre : 1024 × 768 · 1280 × 960 · Échelle : 125 %');
    });

    test('the dimensions round, the percent rounds too', () {
      expect(windowSizeLabel('Window', 'Scale', 1000.4, 500.6, 2),
          'Window : 1000 × 501 · 2001 × 1001 · Scale : 200 %');
    });

    test('a dead scale keeps the label alive', () {
      expect(
          windowSizeLabel('Window', 'Scale', 800, 600, 0),
          'Window : 800 × 600');
    });

    test('the current PDF page reads its physical dimensions in mm', () {
      expect(pageSizeMmLabel(595.28, 841.89), '210.0 × 297.0 mm');
      expect(pageSizeMmLabel(419.53, 595.28), '148.0 × 210.0 mm');
      expect(pageSizeMmLabel(0, 841.89), '');
    });
  });

  group('window spawn', () {
    // original file: window_spawn_test.dart
    /* The pure policy of the tab drag out ( lot 197 ): a tab of the PDF
       organiser strip detaches into its own editor window when the mouse
       is released outside the horizontal row of the strip, with a margin
       of forgiveness around it. Pure code, no widget is built here.
        */
    /* the strip: a horizontal row at the top of the window, its bottom
       edge sits at y = 78, its right edge at x = 824 */
    const strip = Rect.fromLTWH(24, 40, 800, 38);

    test('a release inside the strip never detaches', () {
      expect(shouldDetachFromStrip(const Offset(100, 59), strip), isFalse);
      expect(shouldDetachFromStrip(const Offset(24, 40), strip), isFalse);
      expect(shouldDetachFromStrip(const Offset(823, 77), strip), isFalse);
    });

    test('a release outside the strip detaches, even inside the window', () {
      /* under the row, still inside the window: like a browser, the
         release point does not have to leave the window */
      expect(shouldDetachFromStrip(const Offset(100, 200), strip), isTrue);
      expect(shouldDetachFromStrip(const Offset(10, 59), strip), isTrue);
      expect(shouldDetachFromStrip(const Offset(900, 59), strip), isTrue);
      expect(shouldDetachFromStrip(const Offset(100, 20), strip), isTrue);
    });

    test('the margin of forgiveness keeps the near releases inside', () {
      /* a few pixels around the row still counts as inside, the finger
         of a touch screen drifts */
      expect(shouldDetachFromStrip(const Offset(100, 79), strip), isFalse);
      expect(shouldDetachFromStrip(const Offset(100, 78 + kStripForgiveness - 0.5),
          strip), isFalse);
      expect(shouldDetachFromStrip(const Offset(18, 59), strip), isFalse);
      /* just past the margin, the tab detaches ( the edges are open ) */
      expect(
          shouldDetachFromStrip(const Offset(100, 78 + kStripForgiveness), strip),
          isTrue);
      expect(shouldDetachFromStrip(const Offset(24 - kStripForgiveness - 0.5, 59),
          strip), isTrue);
    });

    test('a strip not laid out yet never detaches', () {
      expect(shouldDetachFromStrip(const Offset(100, 500), null), isFalse);
    });
  });
}
