/* Lot 537: the source contracts of the floor of the house. The
   pins keep the build honest: the apt provisioning of the band
   walks to the GitHub runners only ( the machines of the house
   answer their own floor once, four agents of one shared
   system never fight for the dpkg lock ), the combined step of
   the suite answers the brew of the MacBook and the apt of the
   GitHub runners, the floor of the house answers the same
   packages the jobs ask, and the branch answers on every push.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final floor = File('tools/ci/provision-linux-house.sh').readAsStringSync();

  test('the provisioning walks to the GitHub runners only', () {
    /* seventeen step gates now: eleven cache fallbacks of the
       lot 552, four walk the apt of the band, two silence the
       Defender of the ephemeral Windows ( the lot 540 walks
       them ), the house never runs them */
    expect('if: runner.environment == \'github-hosted\''.allMatches(ci).length, 17);
    /* the combined step of the suite: the MacBook answers its
       brew, the GitHub runners answer apt, the house walks its
       own floor */
    expect(ci, contains('brew install ccache'));
    expect(ci, contains(r'elif [ "${RUNNER_ENVIRONMENT:-}" = "github-hosted" ]; then'));
  });

  test('the floor of the house answers the packages of the band', () {
    expect(floor, contains('build-essential g++ cmake pkg-config perl xz-utils unzip jq'));
    expect(floor, contains('libgtk-3-dev libx11-dev libxi-dev ccache zlib1g-dev'));
    expect(floor, contains('g++-mingw-w64-x86-64 g++-mingw-w64-i686'));
  });

  test('the branch of the lot answers on every push', () {
    expect(ci, contains('lot-537-ci-selfhosted-floor'));
    /* the ceiling of the living comment, the pin walks with it */
    expect(ci, contains('311-552'));
  });
}

