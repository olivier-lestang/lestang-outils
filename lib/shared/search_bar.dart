/* The search bar template, one gabarit for every field of the
   application: the glass bar of the web search ( 56 px, the radius
   of 22, the magnifier at the left, the hint in grey ), the blue
   glow of the focus when the caller asks for it and the buttons
   the caller adds beside it. The arguments of the constructor
   answer the three wishes of the screens:
     - glow ( bool, true ) : the border lights up when the field
       takes the focus, the stronger glass and the blue shadow of
       the site; the fields of a dense header pass false and keep
       the quiet border;
     - actions ( the list of widgets ) : the buttons at the right
       of the bar, built by the caller, the dice of a random verb
       for the conjugations like any glass pill of the app; the
       bar grows a spacing of 10 before the first one;
     - the usual controller, hint, onSubmitted and onChanged, the
       prefix icon of the magnifier unless the caller replaces it.
   The submit button of the old web search never comes back: the
   Enter key carries it, the bar alone stays on the screen.
   Lot 260 grows the display zone of the password generator: a
   readOnly bar never opens the keyboard nor the selection toolbar
   ( the field ignores the pointer, the tap of the whole bar goes
   to onTap ), mono swaps the font for the monospace of the site's
   code snippets ( the .pw-out of the generator ), the four old
   callers keep their behaviour untouched ( both flags default to
   false ).
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

import 'package:lestang_outils/shared/glass_card.dart' show glassFill, glassFillStrong, glassBorder;
import 'package:lestang_outils/core/style.dart';

/// The search field shared by the screens, with its clear button.
class SearchBarTemplate extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final bool glow;
  final List<Widget> actions;
  final Icon? prefixIcon;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;

  /* lot 260: the display-zone flags of the password bar, false at
     the default keeps the four old callers byte-identical */
  final bool readOnly;
  final VoidCallback? onTap;
  final bool mono;

  const SearchBarTemplate(
      {super.key,
      required this.controller,
      required this.hint,
      this.glow = true,
      this.actions = const <Widget>[],
      this.prefixIcon,
      this.onSubmitted,
      this.onChanged,
      this.focusNode,
      this.readOnly = false,
      this.onTap,
      this.mono = false});

  @override
  State<SearchBarTemplate> createState() => _SearchBarTemplateState();
}

class _SearchBarTemplateState extends State<SearchBarTemplate> {
  final FocusNode _own = FocusNode();
  bool _focused = false;

  FocusNode get _focus => widget.focusNode ?? _own;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_listen);
  }

  @override
  void dispose() {
    _focus.removeListener(_listen);
    _own.dispose();
    super.dispose();
  }

  void _listen() {
    if (mounted) setState(() => _focused = _focus.hasFocus);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    /* lot 260: a readOnly field ignores the pointer, the tap of the
       whole bar walks to onTap ( the copy of the password ); the
       monospace of the site's code snippets (.pw-out of styles.css :
       ui-monospace, Cascadia Mono, Consolas ) follows the mono flag */
    final field = TextField(
      controller: widget.controller,
      focusNode: _focus,
      readOnly: widget.readOnly,
      decoration: InputDecoration(
        isCollapsed: true,
        border: InputBorder.none,
        hintStyle: const TextStyle(color: Color(0xff9ca3af)),
        hintText: widget.hint,
      ),
      style: widget.mono
          ? const TextStyle(
              fontSize: kFsSubhead,
              fontFamily: 'Consolas',
              fontFamilyFallback: ['Cascadia Mono', 'monospace'],
              letterSpacing: .5)
          : const TextStyle(fontSize: kFsSubhead),
      onSubmitted: widget.onSubmitted,
      onChanged: widget.onChanged,
    );
    /* lot 260: the tap target covers the whole bar only when a
       caller asks for it, the four old bars keep their field */
    final bar = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: (widget.glow && _focused)
            ? glassFillStrong(dark)
            : glassFill(dark),
        border: Border.all(color: glassBorder(dark)),
        borderRadius: BorderRadius.circular(22),
        boxShadow: (widget.glow && _focused)
            ? const [
                BoxShadow(
                    color: Color(0x4038bdf8),
                    offset: Offset(0, 8),
                    blurRadius: 40)
              ]
            : const <BoxShadow>[],
      ),
      child: Row(children: [
        widget.prefixIcon ?? const Icon(Icons.search, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: widget.readOnly
              ? IgnorePointer(child: field)
              : field,
        ),
      ]),
    );
    return Row(children: [
      Expanded(
        child: widget.onTap == null
            ? bar
            : GestureDetector(
                onTap: widget.onTap,
                behavior: HitTestBehavior.opaque,
                child: bar),
      ),
      for (final a in widget.actions) ...[const SizedBox(width: 10), a],
    ]);
  }
}
