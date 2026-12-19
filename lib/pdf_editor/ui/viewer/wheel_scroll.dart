/* Lot 501: one wheel controller per scroll axis. Flutter answers a
   discrete wheel notch with an instant jump; the browser contract is a
   short impulse animation whose target is retargeted by the next notch.
   This file keeps that contract in one place instead of a viewer-owned
   ticker, a velocity integrator and a second scroll activity. The mouse
   notch is expressed as a fraction of the viewport, the trackpad keeps
   its native high-frequency pan, and reduced motion keeps a direct jump.
   SPDX-License-Identifier: MIT. */

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';

/// The temporary wheel modes of the lot 501 test branch.
enum WheelScrollMode {
  /// The framework scrollable alone, with no custom wheel handler.
  native,

  /// One instant jump per event, for comparison.
  direct,

  /// One short animation per event, retargeted from the current seat.
  animated,

  /// One short animation per axis, with the pending target accumulated
  /// while a burst of notches is still moving.
  impulse,
}

/// The temporary labels of the status bar selector.
extension WheelScrollModeLabel on WheelScrollMode {
  String get label => switch (this) {
        WheelScrollMode.native => 'Natif',
        WheelScrollMode.direct => 'Direct',
        WheelScrollMode.animated => 'Animé',
        WheelScrollMode.impulse => 'Impulsion',
      };
}

/// A reference mouse notch walks this fraction of the visible axis.
const double kWheelNotchFrac = 0.10;

/// The OS delta of the reference mouse notch.
const double kWheelCranRefPx = 100.0;

/// The impulse animation of one axis. The exponential response uses
/// three time constants in this duration; a new notch changes the target
/// without restarting the curve or throwing away the current velocity.
const Duration kWheelAnimationDuration = Duration(milliseconds: 140);

/// The distance at which the last fraction of an impulse is snapped to
/// its target. This avoids an exponential tail that never quite ends.
const double kWheelSettleDistance = 0.5;

const double _kMaxFrameSeconds = 0.064;

/// The delta of one wheel event in logical pixels. A discrete mouse
/// notch reads the viewport; a trackpad delta is already continuous and
/// keeps its own scale. Shift trades the vertical travel to the horizontal
/// axis before the viewport ratio is applied.
Offset wheelScrollDelta(
  Offset delta, {
  required double viewportWidth,
  required double viewportHeight,
  bool shiftPressed = false,
  PointerDeviceKind kind = PointerDeviceKind.mouse,
}) {
  var dx = delta.dx;
  var dy = delta.dy;
  if (shiftPressed) {
    dx += dy;
    dy = 0;
  }
  if (kind != PointerDeviceKind.mouse) return Offset(dx, dy);
  dx *= viewportWidth * kWheelNotchFrac / kWheelCranRefPx;
  dy *= viewportHeight * kWheelNotchFrac / kWheelCranRefPx;
  return Offset(dx, dy);
}

/// The clamped landing target of one axis. In impulse mode a live pending
/// target accumulates the burst; in animated mode every event starts from
/// the current seat. Both modes stay inside the scroll extents.
double wheelTarget(
  double current,
  double? pending,
  double delta,
  double min,
  double max, {
  required bool accumulate,
}) {
  final base = accumulate && pending != null ? pending : current;
  final target = base + delta;
  if (target < min) return min;
  if (target > max) return max;
  return target;
}

/// One frame of the retargetable impulse. The response is frame-rate
/// independent and the target may change between frames: unlike a new
/// [ScrollController.animateTo] per notch, there is no curve restart and
/// no stop at the old target. The pure function keeps the motion contract
/// testable without a widget tree.
double wheelScrollStep(double current, double target, double dtSeconds) {
  if (dtSeconds <= 0 || current == target) return current;
  final durationSeconds = kWheelAnimationDuration.inMilliseconds / 1000;
  final response = 3 / durationSeconds;
  final next =
      current + (target - current) * (1 - math.exp(-dtSeconds * response));
  return (target - next).abs() <= kWheelSettleDistance ? target : next;
}

/// One axis of the viewer wheel. The owner creates one instance for the
/// vertical controller and one for the horizontal controller. Each axis
/// owns at most one [ScrollActivity]; a burst retargets that activity
/// instead of stacking [ScrollController.animateTo] futures.
class WheelScrollAxis {
  WheelScrollAxis(
    this.controller, {
    required this.vsync,
    this.onSettled,
  });

  final ScrollController controller;
  final TickerProvider vsync;

  /// The debug hook of the viewer, called once when the axis lands.
  final void Function()? onSettled;

  _WheelScrollActivity? _activity;
  ScrollPosition? _position;
  double? _pending;

  /// The target a new notch will extend, or the current seat when idle.
  double get pending => _pending ??
      (controller.hasClients ? controller.position.pixels : 0);

  /// Drops the pending target when the temporary mode changes. The current
  /// activity is stopped at its seat without a jumpTo: a jump would notify
  /// the page listeners while the viewer is rebuilding.
  void reset() {
    _pending = null;
    final activity = _activity;
    _activity = null;
    _position = null;
    activity?.cancel();
  }

  /// Invalidates the pending callback when the owner leaves the tree.
  /// Cancelling the activity directly avoids starting a ballistic scroll
  /// while the viewer and its controllers are being disposed.
  void dispose() {
    _pending = null;
    _activity?.cancel();
    _activity = null;
    _position = null;
  }

  /// Walks one delta on this axis. Native mode is handled by the caller,
  /// which simply does not register the pointer signal.
  void scrollBy(
    double delta, {
    required WheelScrollMode mode,
    bool reducedMotion = false,
  }) {
    if (!controller.hasClients || delta == 0 ||
        mode == WheelScrollMode.native) {
      return;
    }
    final position = controller.position;
    if (mode == WheelScrollMode.direct || reducedMotion) {
      _pending = null;
      controller.jumpTo((position.pixels + delta)
          .clamp(position.minScrollExtent, position.maxScrollExtent));
      _activity = null;
      _position = null;
      onSettled?.call();
      return;
    }

    final accumulate = mode == WheelScrollMode.impulse;
    final active = _activity != null &&
        !_activity!.disposed &&
        identical(_position, position);
    if (!accumulate || !active) _pending = null;
    final target = wheelTarget(
      position.pixels,
      active ? _pending : null,
      delta,
      position.minScrollExtent,
      position.maxScrollExtent,
      accumulate: accumulate,
    );
    if (target == position.pixels && !active) {
      _pending = null;
      return;
    }
    _pending = target;
    _startOrRetarget(position, target);
  }

  void _startOrRetarget(ScrollPosition position, double target) {
    if (!identical(_position, position)) {
      final old = _activity;
      _activity = null;
      old?.cancel();
      _position = position;
    }
    var activity = _activity;
    if (activity == null || activity.disposed) {
      late _WheelScrollActivity created;
      created = _WheelScrollActivity(
        position as ScrollPositionWithSingleContext,
        vsync: vsync,
        onSettled: () => _settled(created),
        onDisposed: () {
          if (identical(_activity, created)) {
            _activity = null;
            _pending = null;
          }
        },
      );
      _activity = created;
      position.beginActivity(created);
      activity = created;
    }
    activity.retarget(target);
  }

  void _settled(_WheelScrollActivity source) {
    if (!identical(_activity, source)) return;
    _pending = null;
    onSettled?.call();
  }
}

/// The single Flutter scroll activity of one wheel axis. It follows a
/// moving target with one ticker. Retargeting only changes [_target]; the
/// current seat and the frame clock survive, so consecutive mouse notches
/// form one continuous motion. The activity deliberately leaves pointer
/// hit testing enabled: the deep wheel listener must receive the next
/// notch while this activity is running, otherwise Flutter's native
/// Scrollable can answer it with an instant line jump.
class _WheelScrollActivity extends ScrollActivity {
  _WheelScrollActivity(
    ScrollPositionWithSingleContext super.delegate, {
    required TickerProvider vsync,
    required this.onSettled,
    required this.onDisposed,
  }) {
    _ticker = vsync.createTicker(_tick);
  }

  late final Ticker _ticker;
  final void Function() onSettled;
  final void Function() onDisposed;

  double _target = 0;
  double _velocity = 0;
  double? _lastElapsed;
  bool _disposed = false;

  bool get disposed => _disposed;

  ScrollPositionWithSingleContext get _position =>
      delegate as ScrollPositionWithSingleContext;

  @override
  bool get shouldIgnorePointer => false;

  @override
  bool get isScrolling => true;

  @override
  double get velocity => _velocity;

  /// Changes the destination without restarting the ticker or the curve.
  void retarget(double to) {
    if (_disposed) return;
    _target = to;
    if (_position.pixels == _target) {
      _finish();
      return;
    }
    if (!_ticker.isActive) {
      _lastElapsed = null;
      _ticker.start();
    }
  }

  /// Keeps the destination inside the extents after a zoom, a layout
  /// change or a document resize. The next tick also clamps the pixels,
  /// which is necessary with bouncing physics that hides overscroll.
  @override
  void applyNewDimensions() {
    if (_disposed) return;
    _target =
        _target.clamp(_position.minScrollExtent, _position.maxScrollExtent);
  }

  void _tick(Duration elapsed) {
    if (_disposed) return;
    final timestamp = elapsed.inMicroseconds / 1000000;
    final rawDt = _lastElapsed == null
        ? 1 / 60
        : timestamp - _lastElapsed!;
    final dt = rawDt.clamp(0.0, _kMaxFrameSeconds).toDouble();
    _lastElapsed = timestamp;
    final previous = _position.pixels;
    final next = wheelScrollStep(previous, _target, dt);
    final clamped =
        next.clamp(_position.minScrollExtent, _position.maxScrollExtent);
    final overscroll = delegate.setPixels(clamped);
    _velocity = dt > 0 ? (_position.pixels - previous) / dt : 0;
    if (rawDt > 0.05) {
      pdfViewLog('viewer wheel frame axis=${_position.axis.name} '
          'dt=${(rawDt * 1000).toStringAsFixed(1)} '
          'previous=${previous.toStringAsFixed(1)} '
          'next=${clamped.toStringAsFixed(1)} '
          'target=${_target.toStringAsFixed(1)}');
    }
    if (clamped != next || overscroll != 0 || clamped == _target) {
      _finish();
    }
  }

  void _finish() {
    if (_disposed) return;
    _ticker.stop(canceled: true);
    _velocity = 0;
    onSettled();
    if (!_disposed) delegate.goIdle();
  }

  /// Stops an activity that is being replaced by another scroll owner.
  void cancel() {
    if (_disposed) return;
    _ticker.stop(canceled: true);
    delegate.goIdle();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _ticker.stop(canceled: true);
    _ticker.dispose();
    super.dispose();
    onDisposed();
  }
}
