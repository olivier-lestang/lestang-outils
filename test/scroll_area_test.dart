/* The smooth wheel of lot 211: every turn of the mouse runs the
   short animation of the template instead of the line jump of the
   native scroll. */
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/shared/scroll_area.dart';

void main() {
  testWidgets('a turn of the wheel glides to its delta', _glide);
  testWidgets('the wheel never walks past the end of the content',
      _clamped);
  testWidgets('a screen that wants the native jumps keeps them',
      _native);
}

/* the area and its tall content inside a window of a fixed height */
Future<void> _pump(WidgetTester tester, ScrollController controller,
    {bool smooth = true}) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: SizedBox(
        height: 400,
        child: ScrollArea(
          controller: controller,
          smoothWheel: smooth,
          child: Column(children: [
            for (var i = 0; i < 100; i++)
              SizedBox(height: 40, child: Text('line $i')),
          ]),
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

/* the mouse turns its wheel over the area */
Future<void> _wheel(WidgetTester tester, double dy) async {
  await tester.sendEventToBinding(PointerScrollEvent(
    position: tester.getCenter(find.byType(ScrollArea)),
    scrollDelta: Offset(0, dy),
  ));
}

/* One turn of the wheel walks the content by its delta through the
   animation: the offset lands where the native wheel would have
   dropped it, the glide alone differs. */
Future<void> _glide(WidgetTester tester) async {
  final controller = ScrollController();
  addTearDown(controller.dispose);
  await _pump(tester, controller);
  await _wheel(tester, 120);
  /* the animation runs, the offset has not landed yet */
  await tester.pump();
  expect(controller.offset, lessThan(120));
  await tester.pumpAndSettle();
  expect(controller.offset, 120);
}

/* The wheel clamps to the end of the content: a fling of the wheel
   never overshoots the last line. */
Future<void> _clamped(WidgetTester tester) async {
  final controller = ScrollController();
  addTearDown(controller.dispose);
  await _pump(tester, controller);
  await _wheel(tester, 100000);
  await tester.pumpAndSettle();
  expect(controller.offset, controller.position.maxScrollExtent);
}

/* smoothWheel false hands the wheel back to the native scroll: the
   offset lands at once, without any animation to wait for. */
Future<void> _native(WidgetTester tester) async {
  final controller = ScrollController();
  addTearDown(controller.dispose);
  await _pump(tester, controller, smooth: false);
  await _wheel(tester, 120);
  await tester.pump();
  expect(controller.offset, 120);
}
