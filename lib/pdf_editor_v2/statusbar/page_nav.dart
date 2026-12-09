/* Lot 284: the page navigation of the status bar, the mockup's
   pnav cluster: previous arrow, "Page n sur t" with the editable
   page number, next arrow. The arrows and the field walk goToPage
   and stepPage.
   Lot 295: the field centers its words in its box, keeps its
   controller between the builds ( the value never resets under
   the fingers ), and the typed number applies on Enter AND on the
   blur, the way the zoom field does.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor_v2/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_v2/pdf_view_log.dart';
import '../editor_style.dart';

/// The page navigation of the status bar.
class PageNav extends StatelessWidget {
  const PageNav({
    super.key,
    required this.translator,
    required this.palette,
    required this.actions,
    required this.currentPage,
    required this.pageCount,
  });

  final Translator translator;
  final EditorPalette palette;
  final PdfEditorActions actions;
  final int currentPage;
  final int pageCount;

  @override
  Widget build(BuildContext context) {
    if (pageCount <= 0) return const SizedBox.shrink();
    final t = translator;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      _navBtn(Icons.chevron_left, t('pdf-nav-prev'), currentPage > 1,
          () {
        pdfViewLog('page prev');
        actions.stepPage(-1);
      }),
      const SizedBox(width: 2),
      Text(t('pdf-sb-page'), style: statusText(palette)),
      const SizedBox(width: 3),
      _PageField(
          palette: palette,
          actions: actions,
          currentPage: currentPage,
          pageCount: pageCount),
      const SizedBox(width: 3),
      Text(t('pdf-nav-of-total').replaceFirst('{t}', '$pageCount'),
          style: statusText(palette)),
      const SizedBox(width: 2),
      _navBtn(Icons.chevron_right, t('pdf-nav-next'),
          currentPage < pageCount, () {
        pdfViewLog('page next');
        actions.stepPage(1);
      }),
    ]);
  }

  Widget _navBtn(
      IconData icon, String tip, bool enabled, VoidCallback onTap) {
    return Tooltip(
      message: tip,
      child: SizedBox(
        width: 24,
        height: 38,
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: enabled ? onTap : null,
          child: Icon(icon,
              size: kStatusIcon,
              color: enabled ? palette.text2 : palette.muted),
        ),
      ),
    );
  }
}

/// The editable page number, centered and applied on Enter and on
/// the blur.
class _PageField extends StatefulWidget {
  const _PageField({
    required this.palette,
    required this.actions,
    required this.currentPage,
    required this.pageCount,
  });

  final EditorPalette palette;
  final PdfEditorActions actions;
  final int currentPage;
  final int pageCount;

  @override
  State<_PageField> createState() => _PageFieldState();
}

class _PageFieldState extends State<_PageField> {
  final FocusNode _focus = FocusNode();
  late final TextEditingController _controller =
      TextEditingController(text: '${widget.currentPage}');

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(covariant _PageField old) {
    super.didUpdateWidget(old);
    /* the stage walked under the field ( an arrow, a thumbnail ):
       the words follow when the user does not type */
    if (!_focus.hasFocus && old.currentPage != widget.currentPage) {
      _controller.text = '${widget.currentPage}';
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  /* the blur applies the typed number the way Enter does: the
     field never swallows a value the user believed in */
  void _onFocus() {
    if (_focus.hasFocus) return;
    _apply();
  }

  void _apply() {
    final p = int.tryParse(_controller.text);
    if (p == null) {
      _controller.text = '${widget.currentPage}';
      return;
    }
    pdfViewLog('page field: $p');
    widget.actions.goToPage(p);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return SizedBox(
      width: 34,
      height: 38,
      child: TextField(
        controller: _controller,
        focusNode: _focus,
        textAlign: TextAlign.center,
        textAlignVertical: TextAlignVertical.center,
        style: statusText(p),
        decoration: InputDecoration(
          isDense: true,
          /* lot 325: zero padding: the box is 38 px tall, the 12 px
             of the old padding ate the room and sat the glyphs low,
             the center needs the free height to work */
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: BorderSide(color: p.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: BorderSide(color: p.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: BorderSide(color: p.accent),
          ),
        ),
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onSubmitted: (_) => _focus.unfocus(),
      ),
    );
  }
}
