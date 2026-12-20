/* Lot 523: the quality choice of the realign. The JPEG that answers a
   corrected page wore the fixed 90 of the road since the lot 502; the
   fold-out menu of this box seats the choice of the user before the
   walk starts and the screen keeps it for the next one.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';

import 'package:lestang_outils/pdf_editor/ocr/ocr_realign_plan.dart'
    show kRealignJpegQuality;
import 'package:lestang_outils/shared/dialogs/dialog_theme.dart';

/// The quality seats the fold-out menu offers, the 90 of the road
/// keeps the default.
const List<int> kRealignQualityChoices = <int>[60, 70, 80, 90, 95];

/// The fold-out menu of the JPEG quality of the realign ( lot 523 ):
/// the box pops the chosen quality, a cancel answers null and the
/// walk never starts.
class RealignOptionsDialog extends StatefulWidget {
  const RealignOptionsDialog(
      {super.key, required this.t, this.initialQuality = kRealignJpegQuality});

  /// The translator of the display language.
  final String Function(String key) t;

  /// The quality the last walk read.
  final int initialQuality;

  @override
  State<RealignOptionsDialog> createState() => _RealignOptionsDialogState();
}

class _RealignOptionsDialogState extends State<RealignOptionsDialog> {
  late int _quality;

  @override
  void initState() {
    super.initState();
    _quality = kRealignQualityChoices.contains(widget.initialQuality)
        ? widget.initialQuality
        : kRealignJpegQuality;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      titlePadding: kDialogTitlePadding,
      contentPadding: kDialogContentPadding,
      title: Text(widget.t('pdf-ribbon-realign')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.t('pdf-quality')),
          const SizedBox(height: 8),
          DropdownButton<int>(
            isExpanded: true,
            value: _quality,
            items: [
              for (final q in kRealignQualityChoices)
                DropdownMenuItem<int>(value: q, child: Text('$q')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _quality = value);
            },
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.t('cancel')),
        ),
        sharedPrimaryButton(
          onPressed: () => Navigator.of(context).pop(_quality),
          child: Text(widget.t('yes')),
        ),
      ],
    );
  }
}
