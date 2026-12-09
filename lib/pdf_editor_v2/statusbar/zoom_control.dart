/* Lot 284: the zoom control of the status bar, the mockup's zoom
   cluster: minus button, slider ( 25..400 % ), plus button, and
   the editable percent value. Every part walks setZoomPercent or
   zoomDelta, the current value reads the state.
   Lot 295: the field centers its words and keeps its controller
   between the builds; a click opens the panel of the preset zooms
   ( two columns, the mockup's dropdown ), a pick applies at once;
   a typed number applies on Enter, on the blur and on the click
   outside the field and its panel.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor_v2/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_v2/pdf_view_log.dart';
import '../editor_style.dart';

/// The minimum and maximum zoom in percent ( the mockup's slider ).
const kZoomMin = 25.0;
const kZoomMax = 400.0;

/// The preset zooms of the dropdown panel, two columns, the first
/// five on the left, the rest on the right.
const List<int> kZoomPresets = [25, 50, 75, 100, 125, 150, 200, 300, 400];

/// The width of one preset cell of the panel.
const double kZoomPresetW = 92.0;

/// The height of one preset cell of the panel.
const double kZoomPresetH = 30.0;

/// The zoom control of the status bar.
class ZoomControl extends StatelessWidget {
  const ZoomControl({
    super.key,
    required this.translator,
    required this.palette,
    required this.actions,
    required this.zoomPercent,
  });

  final Translator translator;
  final EditorPalette palette;
  final PdfEditorActions actions;
  final double zoomPercent;

  @override
  Widget build(BuildContext context) {
    final t = translator;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      _zoomBtn(Icons.zoom_out, t('pdf-nav-zoom-out'), () {
        pdfViewLog('zoom out');
        actions.zoomDelta(-25);
      }),
      SizedBox(
        width: 110,
        child: Slider(
          value: zoomPercent.clamp(kZoomMin, kZoomMax),
          min: kZoomMin,
          max: kZoomMax,
          divisions: 15,
          onChanged: (v) => actions.setZoomPercent(v),
          onChangeEnd: (v) {
            pdfViewLog('zoom slider: ${v.round()}%');
            actions.setZoomPercent(v);
          },
        ),
      ),
      _zoomBtn(Icons.zoom_in, t('pdf-nav-zoom-in'), () {
        pdfViewLog('zoom in');
        actions.zoomDelta(25);
      }),
      _ZoomField(
          palette: palette, actions: actions, zoomPercent: zoomPercent),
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
          child: Icon(icon, size: kStatusIcon, color: palette.text2),
        ),
      ),
    );
  }
}

/// The editable zoom value with its preset dropdown panel.
class _ZoomField extends StatefulWidget {
  const _ZoomField({
    required this.palette,
    required this.actions,
    required this.zoomPercent,
  });

  final EditorPalette palette;
  final PdfEditorActions actions;
  final double zoomPercent;

  @override
  State<_ZoomField> createState() => _ZoomFieldState();
}

class _ZoomFieldState extends State<_ZoomField> {
  final LayerLink _link = LayerLink();
  final FocusNode _focus = FocusNode();
  late final TextEditingController _controller =
      TextEditingController(text: _label);
  OverlayEntry? _panel;

  String get _label => '${widget.zoomPercent.round()} %';

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(covariant _ZoomField old) {
    super.didUpdateWidget(old);
    /* the slider walked under the field: the words follow when
       the user does not type */
    if (!_focus.hasFocus && old.zoomPercent != widget.zoomPercent) {
      _controller.text = _label;
    }
  }

  @override
  void dispose() {
    _closePanel();
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  /* the focus opens the panel, the blur applies the typed number
     and closes it: every road out of the field validates */
  void _onFocus() {
    if (_focus.hasFocus) {
      _openPanel();
    } else {
      _applyTyped();
      _closePanel();
    }
  }

  /* the typed digits of the field, the " %" tail never counts */
  void _applyTyped() {
    final m = RegExp(r'\d+').firstMatch(_controller.text);
    if (m == null) {
      _controller.text = _label;
      return;
    }
    final v = double.parse(m.group(0)!);
    pdfViewLog('zoom field: ${v.round()}%');
    widget.actions.setZoomPercent(v.clamp(kZoomMin, kZoomMax));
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

  void _openPanel() {
    if (_panel != null || !mounted) return;
    _panel = OverlayEntry(builder: (context) => _panelBody());
    Overlay.of(context).insert(_panel!);
  }

  void _closePanel() {
    _panel?.remove();
    _panel = null;
  }

  /* the panel rides above the field, right edges aligned and
     growing up ( the bar sits at the bottom of the window ); the
     TextFieldTapRegion keeps its taps inside the field, the blur
     never fires on a pick */
  Widget _panelBody() {
    final p = widget.palette;
    return CompositedTransformFollower(
      link: _link,
      targetAnchor: Alignment.topRight,
      followerAnchor: Alignment.bottomRight,
      offset: const Offset(0, -4),
      showWhenUnlinked: false,
      child: TextFieldTapRegion(
        child: Material(
          type: MaterialType.transparency,
          child: Container(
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
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Column(mainAxisSize: MainAxisSize.min, children: [
                for (var i = 0; i < 5; i++) _preset(p, kZoomPresets[i]),
              ]),
              Column(mainAxisSize: MainAxisSize.min, children: [
                for (var i = 5; i < kZoomPresets.length; i++)
                  _preset(p, kZoomPresets[i]),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _preset(EditorPalette p, int v) {
    final on = v == widget.zoomPercent.round();
    return InkWell(
      onTap: () => _pick(v),
      child: Container(
        width: kZoomPresetW,
        height: kZoomPresetH,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? p.accentSoft : null,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text('$v %', style: statusText(p)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return CompositedTransformTarget(
      link: _link,
      child: SizedBox(
        width: 46,
        height: 38,
        child: TextField(
          controller: _controller,
          focusNode: _focus,
          textAlign: TextAlign.center,
          textAlignVertical: TextAlignVertical.center,
          style: statusText(p),
          decoration: InputDecoration(
            isDense: true,
            /* lot 325: zero padding: the box is 38 px tall, the 12
               px of the old padding ate the room and sat the glyphs
               low, the center needs the free height to work */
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
      ),
    );
  }
}
