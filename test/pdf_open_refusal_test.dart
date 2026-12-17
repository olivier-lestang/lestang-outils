/* Lot 471: the words of a refused open, pure. A scheme of the
   standard handler the core does not implement used to answer
   'password': the box asked for a password no word could ever
   satisfy. The worker answers 'unsupported', the box names the
   scheme, and a certificate keeps its own cause ( lot 414 ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/screen.dart';

void main() {
  test('an unsupported scheme is not a password ( lot 471 )', () {
    expect(openRefusalTitleKey('unsupported'), 'pdf-open-refused');
    expect(openRefusalMessageKey('unsupported'), 'pdf-crypt-unknown');
  });

  test('the certificate keeps its own cause ( lot 414 )', () {
    expect(openRefusalTitleKey('certificate'), 'pdf-open-refused');
    expect(openRefusalMessageKey('certificate'), 'pdf-crypt-pubsec');
  });

  test('a reason without a cause keeps its single statement', () {
    expect(openRefusalMessageKey('locked'), isNull);
    expect(openRefusalMessageKey('denied'), isNull);
    expect(openRefusalMessageKey('timeout'), isNull);
    expect(openRefusalMessageKey('broken'), isNull);
  });

  test('the reasons of the engine keep their word ( lot 462 )', () {
    expect(openRefusalTitleKey('timeout'), 'pdf-open-slow');
    expect(openRefusalTitleKey('dead'), 'pdf-open-slow');
    expect(openRefusalTitleKey('locked'), 'pdf-open-locked');
    expect(openRefusalTitleKey('denied'), 'pdf-open-denied');
    expect(openRefusalTitleKey('unreachable'), 'pdf-open-unreachable');
  });
}
