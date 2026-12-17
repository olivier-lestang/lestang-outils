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
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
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
    expect(ci.contains('lot-466-plain-boot-first-frame'), isTrue);
  });
}
