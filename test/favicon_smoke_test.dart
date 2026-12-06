/* The pure tests of the favicon smoke ( lot 269 ): the list of
   the walk answers here alone ( no network in the suite, the
   CI of the runner stays fast and green ): one hundred sites,
   one hundred distinct hosts, every address https and accepted
   by the policy of the gate, and the argument of the smoke
   belongs to no other mode of the launch.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/favicon_smoke.dart';
import 'package:lestang_outils/core/launch_modes.dart';
import 'package:lestang_outils/core/net_gate/net_gate.dart';

void main() {
  test('the smoke walks one hundred sites', () {
    expect(kFaviconSmokeSites.length, 100);
  });

  test('the smoke walks one hundred distinct hosts', () {
    final hosts =
        kFaviconSmokeSites.map((u) => Uri.parse(u).host).toSet();
    expect(hosts.length, 100);
  });

  test('every site answers https and passes the gate', () {
    const policy = NetPolicy();
    for (final u in kFaviconSmokeSites) {
      expect(Uri.parse(u).scheme, 'https', reason: u);
      expect(policy.checkUrl(u), NetVerdict.allowed, reason: u);
    }
  });

  test('the smoke argument belongs to no other mode', () {
    expect(netWorkerModeOf([kFaviconSmokeArg]), isFalse);
    expect(pdfEditorModeOf([kFaviconSmokeArg]), isFalse);
    expect(newWindowModeOf([kFaviconSmokeArg]), isFalse);
    expect(toolboxModeOf([kFaviconSmokeArg]), isFalse);
  });
}
