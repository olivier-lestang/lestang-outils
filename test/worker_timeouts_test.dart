import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/render_worker/worker_timeouts.dart';

void main() {
  test('the render requests keep the default seventy seconds', () {
    expect(requestTimeoutOf('render'), const Duration(seconds: 70));
    expect(requestTimeoutOf('ping'), const Duration(seconds: 70));
    expect(requestTimeoutOf(''), const Duration(seconds: 70));
  });

  test('the open rides the seventy seconds floor', () {
    expect(requestTimeoutOf('open'), const Duration(seconds: 70));
    expect(requestTimeoutOf('open', fileBytes: 0), const Duration(seconds: 70));
    expect(requestTimeoutOf('open', fileBytes: -5), const Duration(seconds: 70));
  });

  test('a megabyte buys one second ( lot 464 )', () {
    expect(
      requestTimeoutOf('open', fileBytes: 1024 * 1024),
      const Duration(seconds: 71),
    );
    expect(
      requestTimeoutOf('open', fileBytes: 100 * 1024 * 1024),
      const Duration(seconds: 170),
    );
    /* the document of the 17/12: 173 MB, cleared slower than 85 s in a
       debug build, the old ceiling of 87 s killed it */
    expect(
      requestTimeoutOf('open', fileBytes: 173 * 1024 * 1024),
      const Duration(seconds: 243),
    );
  });

  test('five gigabytes stay under the cap', () {
    expect(
      requestTimeoutOf('open', fileBytes: 5 * 1024 * 1024 * 1024),
      const Duration(minutes: 10),
    );
  });

  test('the cap wins on the huge documents', () {
    expect(
      requestTimeoutOf('open', fileBytes: 6 * 1024 * 1024 * 1024),
      const Duration(minutes: 10),
    );
    expect(
      requestTimeoutOf('open', fileBytes: 100 * 1024 * 1024 * 1024),
      const Duration(minutes: 10),
    );
  });
}

