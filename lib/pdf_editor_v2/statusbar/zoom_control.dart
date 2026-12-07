/* Lot 284: the zoom control of the status bar, the mockup's zoom
   cluster: minus button, slider ( 25..400 % ), plus button, and
   the editable percent value. Every part walks setZoomPercent or
   zoomDelta, the current value reads the state.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor_view/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_view/pdf_view_log.dart';
import '../ribbon/ribbon_style.dart';

/// The minimum and maximum zoom in percent ( the mockup's slider ).
const kZoomMin = 25.0;
const kZoomMax = 400.0;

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
  final RibbonPalette palette;
  final PdfEditorActions actions;
  final double zoomPercent;

  @override
  Widget build(BuildContext context) {
    final t = translator;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      _zoomBtn(Icons.zoom_out, t('pdf-nav-zoom-moins'), () {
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
      _zoomBtn(Icons.zoom_in, t('pdf-nav-zoom-plus'), () {
        pdfViewLog('zoom in');
        actions.zoomDelta(25);
      }),
      SizedBox(
        width: 46,
        height: 22,
        child: TextField(
          controller: TextEditingController(
              text: '${zoomPercent.round()} %'),
          textAlign: TextAlign.center,
          style: ts(kFsMicro, color: palette.text),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 4),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: BorderSide(color: palette.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: BorderSide(color: palette.border),
            ),
          ),
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onSubmitted: (v) {
            final p = double.tryParse(v);
            if (p != null) {
              pdfViewLog('zoom field: $p%');
              actions.setZoomPercent(p.clamp(kZoomMin, kZoomMax));
            }
          },
        ),
      ),
    ]);
  }

  Widget _zoomBtn(IconData icon, String tip, VoidCallback onTap) {
    return Tooltip(
      message: tip,
      child: SizedBox(
        width: 24,
        height: 24,
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: onTap,
          child: Icon(icon, size: 15, color: palette.text2),
        ),
      ),
    );
  }
}
