/* The fade in of a freshly opened window ( lot 197 ): the content of
   a standalone editor window that just spawned fades in over a
   quarter of a second, so the new window does not pop. With
   [enabled] false the child passes through untouched ( the main
   window needs no animation ). SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

class WindowFadeIn extends StatefulWidget {
  const WindowFadeIn({
    super.key,
    required this.child,
    this.enabled = true,
    this.duration = const Duration(milliseconds: 260),
  });

  final Widget child;

  /// False to pass the child through without animation.
  final bool enabled;

  final Duration duration;

  @override
  State<WindowFadeIn> createState() => _WindowFadeInState();
}

class _WindowFadeInState extends State<WindowFadeIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: widget.duration);

  @override
  void initState() {
    super.initState();
    if (widget.enabled) {
      _c.forward(from: 0);
    } else {
      _c.value = 1;
    }
  }

  @override
  void didUpdateWidget(WindowFadeIn old) {
    super.didUpdateWidget(old);
    if (widget.enabled && !old.enabled) _c.forward(from: 0);
    if (!widget.enabled) _c.value = 1;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: CurvedAnimation(parent: _c, curve: Curves.easeOut),
        child: widget.child,
      );
}
