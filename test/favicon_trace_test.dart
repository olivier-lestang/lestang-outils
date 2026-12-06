/* The pure tests of the favicon trace ( lot 270 ): the handful
   of the trace answers here alone ( no network in the suite,
   the CI of the runner stays fast and green ): the sites walk
   with distinct hosts, every address https, accepted by the
   policy of the gate and sitting in the list of the smoke,
   and the argument of the trace belongs to no other mode of
   the launch ( the smoke included ).
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/favicon_smoke.dart'
    show kFaviconSmokeArg, kFaviconSmokeSites;
import 'package:lestang_outils/core/favicon_trace.dart';
import 'package:lestang_outils/core/launch_modes.dart';
import 'package:lestang_outils/core/net_gate/net_gate.dart';

void main() {
  test('the trace walks its handful of sites', () {
    expect(kFaviconTraceSites, isNotEmpty);
    expect(kFaviconTraceSites.length, lessThan(10));
  });

  test('the trace walks distinct hosts', () {
    final hosts =
        kFaviconTraceSites.map((u) => Uri.parse(u).host).toSet();
    expect(hosts.length, kFaviconTraceSites.length);
  });

  test('every site of the trace sits in the smoke and passes the gate', () {
    const policy = NetPolicy();
    for (final u in kFaviconTraceSites) {
      expect(Uri.parse(u).scheme, 'https', reason: u);
      expect(policy.checkUrl(u), NetVerdict.allowed, reason: u);
      expect(kFaviconSmokeSites.contains(u), isTrue, reason: u);
    }
  });

  test('the trace argument belongs to no other mode', () {
    expect(netWorkerModeOf([kFaviconTraceArg]), isFalse);
    expect(pdfEditorModeOf([kFaviconTraceArg]), isFalse);
    expect(newWindowModeOf([kFaviconTraceArg]), isFalse);
    expect(toolboxModeOf([kFaviconTraceArg]), isFalse);
    expect(kFaviconTraceArg == kFaviconSmokeArg, isFalse);
  });
}
