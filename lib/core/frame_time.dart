/* Frame times: the app watches its own rendering the way the
   performance minded engines do — no device database, no model
   list, the only referee is the real pace of the machine running
   this very app. The engine reports every rendered frame ( the
   FrameTiming of dart:ui ), the store keeps a sliding window of
   the last ones and answers the average frame time of the window.
   The verdict comes slow and stays: the window must hold enough
   frames, then three evaluations in a row must find the average
   above the slow line ( a loading screen or a heavy draw now and
   then never condemns a machine ), and once the app calls a
   machine slow the word holds for the whole session — the blur
   stepping away lightens the frames, the frames would clear the
   verdict, the blur would come back and choke them again, the
   yo-yo serves nobody. The visitor that wants the blur whatever
   the pace picks the Enabled mode of the settings, the Automatic
   mode alone follows the verdict.
   The glass blur reads the verdict through blurEnabled ( a
   ValueNotifier, the GlassCards listen to it and repaint only when
   it flips ), the settings screen reads the store itself for the
   live frame time of its display.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';

/* the blur of the glass cards: automatic ( the verdict of the
   frames ), always on, always off */
/// The mode of the glass blur of the GlassCards.
enum BlurMode { auto, on, off }

class FrameTimes extends ChangeNotifier {
  /* the numbers of the verdict: a window of 240 frames ( four
     seconds at 60 fps ), the average counted once enough frames
     arrived, the slow line at 24 ms ( under 42 fps ), the streak
     of three slow evaluations before the word slow is said */
  static const _windowMax = 240;
  static const _measuredMin = 30;
  static const _slowMs = 24.0;
  static const _slowStreak = 3;

  final List<int> _spans = [];
  int _slow = 0;
  bool _lagging = false;
  BlurMode _mode = BlurMode.auto;

  /* the door the glass cards listen to: true while the blur paints,
     false once the automatic mode retires it ( the Enabled mode
     keeps it whatever the pace, the Off mode never paints it ) */
  final blurEnabled = ValueNotifier<bool>(true);

  BlurMode get mode => _mode;
  bool get lagging => _lagging;
  bool get measured => _spans.length >= _measuredMin;

  /* the average frame time of the window, in milliseconds, 0
     while nothing arrived */
  double get averageMs {
    if (_spans.isEmpty) return 0;
    var sum = 0;
    for (final s in _spans) {
      sum += s;
    }
    return sum / _spans.length / 1000;
  }

  /* the pace the window walks at, 0 while nothing arrived */
  double get fps {
    final ms = averageMs;
    return ms > 0 ? 1000 / ms : 0;
  }

  /* the engine starts reporting here; the tests feed observe
     directly, the real timings only ever walk through the
     binding */
  void start() {
    SchedulerBinding.instance.addTimingsCallback(observe);
  }

  /* the public door of the timings: the binding hands its batches
     here, a test hands its own frames */
  void observe(List<FrameTiming> timings) {
    for (final t in timings) {
      _spans.add(t.totalSpan.inMicroseconds);
    }
    if (_spans.length > _windowMax) {
      _spans.removeRange(0, _spans.length - _windowMax);
    }
    /* the verdict: once said, it stays — the hysteresis keeps the
       blur away from the machine that just dropped it, the frames
       would clear the average, the blur would choke it again */
    if (!_lagging) {
      _slow = averageMs > _slowMs ? _slow + 1 : 0;
      if (measured && _slow >= _slowStreak) _lagging = true;
    }
    _applyBlur();
    notifyListeners();
  }

  /* the mode of the blur travels to the disk ( 'auto', 'actif',
     'desactive' ); the first read of the app comes through
     readMode, the settings write through setMode */
  Future<void> readMode() async {
    final p = await SharedPreferences.getInstance();
    final v = p.getString('flou');
    _mode = v == 'actif'
        ? BlurMode.on
        : v == 'desactive'
            ? BlurMode.off
            : BlurMode.auto;
    _applyBlur();
    notifyListeners();
  }

  Future<void> setMode(BlurMode m) async {
    _mode = m;
    _applyBlur();
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('flou',
        m == BlurMode.on ? 'actif' : m == BlurMode.off ? 'desactive' : 'auto');
  }

  void _applyBlur() {
    blurEnabled.value =
        _mode == BlurMode.on || (_mode == BlurMode.auto && !_lagging);
  }
}

/* the shared store of the app: the binding feeds it once the main
   widget stands, the glass cards and the settings read it */
final frameTimes = FrameTimes();
