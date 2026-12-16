/* Lot 284: the zoom control of the status bar, the mockup's zoom
   cluster: minus button, slider ( 25..400 % ), plus button, and
   the editable percent value. Every part walks setZoomPercent or
   zoomDelta, the current value reads the state.
   Lot 295: the field centers its words and keeps its controller
   between the builds; a click opens the panel of the preset zooms,
   a pick applies at once; a typed number applies on Enter, on the
   blur and on the click outside the field and its panel.
   Lot 327: the panel reads the mockup again, one column with the
   check of the current zoom and the two fits, and it is a plain
   Positioned entry of the overlay measured against the frame of
   the field: the follower layer that lost its way is gone. The
   field itself walks the shared gabarit of the bar ( the
   number_field.dart of the lot ), Escape leaves with the zoom of
   the state.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';
import 'package:lestang_outils/shared/mock_slider.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'number_field.dart';

/// The minimum and maximum zoom in percent ( the mockup's slider ).
const kZoomMin = 25.0;
const kZoomMax = 400.0;

/// The preset zooms of the dropdown panel, one column, the way
/// the mockup lists them.
const List<int> kZoomPresets = [25, 50, 75, 100, 125, 150, 200, 300, 400];

/// The width of the preset panel of the zoom field ( the mockup's
/// zoompop reads 172 px ).
const double kZoomPanelW = 172.0;

/// The zoom control of the status bar.
class ZoomControl extends StatelessWidget {
  const ZoomControl({
    super.key,
    required this.translator,
    required this.palette,
    required this.actions,
    required this.zoomPercent,
    this.dark = false,
  });

  final Translator translator;
  final Palette palette;
  final PdfEditorActions actions;
  final double zoomPercent;

  /// Lot 423: the dark chrome, the slider reads its own track.
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final t = translator;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      _zoomBtn(Icons.zoom_out, t('pdf-nav-zoom-out'), () {
        pdfViewLog('zoom out');
        actions.zoomDelta(-25);
      }),
      /* lot 423: the slider of the mockup ( 104 px, a 4 px track,
         a 16 px thumb, steps of five ) instead of the Material
         one, one gabarit for the whole app */
      MockSlider(
        value: zoomPercent,
        min: kZoomMin,
        max: kZoomMax,
        divisions: 75,
        dark: dark,
        accent: palette.accent,
        onChanged: (v) => actions.setZoomPercent(v),
        onChangeEnd: (v) {
          pdfViewLog('zoom slider: ${v.round()}%');
          actions.setZoomPercent(v);
        },
      ),
      _zoomBtn(Icons.zoom_in, t('pdf-nav-zoom-in'), () {
        pdfViewLog('zoom in');
        actions.zoomDelta(25);
      }),
      _ZoomField(
          translator: translator,
          palette: palette,
          actions: actions,
          zoomPercent: zoomPercent),
    ]);
  }

  Widget _zoomBtn(IconData icon, String tip, VoidCallback onTap) {
    return Tooltip(
      message: tip,
      child: SizedBox(
        width: 24,
        height: 38,
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: onTap,
          /* lot 366: the same feedback language as the buttons of
             the bar, the hover wash, the accent holds the press */
          hoverColor: palette.hover,
          highlightColor: palette.accent,
          splashColor: Colors.transparent,
          child: Icon(icon, size: kStatusIcon, color: palette.text2),
        ),
      ),
    );
  }
}

/// The editable zoom value with its preset dropdown panel.
class _ZoomField extends StatefulWidget {
  const _ZoomField({
    required this.translator,
    required this.palette,
    required this.actions,
    required this.zoomPercent,
    this.dark = false,
  });

  final Translator translator;
  final Palette palette;
  final PdfEditorActions actions;
  final double zoomPercent;

  /// Lot 423: the dark chrome, the slider reads its own track.
  final bool dark;

  @override
  State<_ZoomField> createState() => _ZoomFieldState();
}

class _ZoomFieldState extends State<_ZoomField> {
  final FocusNode _focus = FocusNode();
  late final TextEditingController _controller =
      TextEditingController(text: _label);
  OverlayEntry? _panel;

  String get _label => '${widget.zoomPercent.round()} %';

  @override
  void dispose() {
    _closePanel();
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _pick(int v) {
    _controller.text = '$v %';
    pdfViewLog('zoom preset: $v%');
    widget.actions.setZoomPercent(v.toDouble());
    /* the unfocus walks the same road as the blur: the picked
       value applies again ( the same number, harmless ) and the
       panel closes */
    _focus.unfocus();
  }

  void _fitWidth() {
    pdfViewLog('zoom fit width');
    widget.actions.fitWidth();
    _focus.unfocus();
  }

  void _fitHeight() {
    pdfViewLog('zoom fit height');
    widget.actions.fitHeight();
    _focus.unfocus();
  }

  /* Lot 327: the panel is a plain Positioned entry of the root
     overlay: the frame of the field is measured against the
     overlay itself ( localToGlobal ), the panel follows the field
     whatever the window does, the follower layer of the lot 295
     never found its leader here */
  void _openPanel() {
    if (_panel != null || !mounted) return;
    _panel = OverlayEntry(builder: (context) => _panelEntry());
    Overlay.of(context).insert(_panel!);
  }

  void _closePanel() {
    _panel?.remove();
    _panel = null;
  }

  Widget _panelEntry() {
    /* the right edge of the panel reads the right edge of the
       field, the bottom of the panel rides 7 px above the field
       ( the mockup's zoompop ), so the height of the panel never
       matters */
    final box = context.findRenderObject() as RenderBox?;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null) return const SizedBox.shrink();
    final corner = overlay
        .globalToLocal(box.localToGlobal(Offset(box.size.width, 0)));
    final size = overlay.size;
    return Positioned(
      right: size.width - corner.dx,
      bottom: size.height - corner.dy + 7,
      child: _panelBody(widget.palette, widget.translator),
    );
  }

  /* the TextFieldTapRegion keeps the taps of the panel inside the
     field: the blur never fires on a pick, every road out of the
     field still validates */
  Widget _panelBody(Palette p, Translator t) {
    return TextFieldTapRegion(
      child: Container(
        width: kZoomPanelW,
        decoration: BoxDecoration(
          color: p.chrome,
          border: Border.all(color: p.borderStrong),
          borderRadius: BorderRadius.circular(6),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 10),
          ],
        ),
        /* lot 366: the Material sits INSIDE the decorated
           container: the ink of the rows painted on a Material
           UNDER the white chrome never showed, the hover and the
           press of the choices read now */
        child: Material(
          type: MaterialType.transparency,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            /* the mockup's header: the label of the zoom */
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(t('pdf-nav-zoom-rate'),
                    style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: p.muted)),
              ),
            ),
            for (final v in kZoomPresets)
              _row(p, '$v %',
                  on: v == widget.zoomPercent.round(),
                  onTap: () => _pick(v)),
            Container(
                height: 1,
                color: p.border,
                margin:
                    const EdgeInsets.symmetric(vertical: 4, horizontal: 10)),
            _row(p, t('pdf-sb-fit-width'), onTap: _fitWidth),
            _row(p, t('pdf-sb-fit-height'), onTap: _fitHeight),
          ]),
        ),
      ),
    );
  }

  Widget _row(Palette p, String label,
      {bool on = false, VoidCallback? onTap}) {
    return SizedBox(
      width: double.infinity,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        hoverColor: p.hover,
        /* lot 366: the press holds one step stronger than the
           hover, the way the menus of the app read */
        highlightColor: p.borderStrong,
        splashColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(children: [
            SizedBox(
              width: 14,
              child: on ? Icon(Icons.check, size: 12, color: p.accent) : null,
            ),
            const SizedBox(width: 8),
            /* the label yields when it cannot fit: the words of a
               language never overflow the panel */
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12,
                      color: on ? p.accent : p.text2,
                      fontWeight:
                          on ? FontWeight.w600 : FontWeight.normal)),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return StatusNumberField(
      palette: p,
      width: 46,
      value: _label,
      min: kZoomMin.round(),
      max: kZoomMax.round(),
      format: (v) => '$v %',
      focusNode: _focus,
      controller: _controller,
      onFocusGained: _openPanel,
      onFocusLost: _closePanel,
      onApply: (v) {
        pdfViewLog('zoom field: $v%');
        widget.actions.setZoomPercent(v.toDouble());
      },
    );
  }
}
