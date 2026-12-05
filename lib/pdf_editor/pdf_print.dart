/* PdfPrintSelectionDialog ( lot 227 ): the pages of the paper.
   The print of the editor hands a true vector PDF to the system
   dialog of the platform, the driver of the printer owns its
   raster: no DPI of ours guesses for the engine of the hardware.
   What the user owns is the choice of the pages: the dialog
   shows the thumbnails of the run ( the sandbox renders them,
   the marks baked by the stamper ride along ), a tap picks and
   unpicks, the range field answers the long runs of the
   scanners ( "1-3, 5" walks two hundred pages without one
   hundred taps ). The widget stays dumb: the caller owns the
   thumbnails, the dialog owns the selection alone, the pure
   parser of the ranges walks the test suite.
   SPDX-License-Identifier: MIT. */
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:lestang_outils/core/style.dart' show kFsLabel;

/// The pages the range string selects, 0-based, always inside
/// [0, pageCount): every entry of the comma list walks its
/// numbers ("7") and its bounds ("1-3", "2-", "-9"), the
/// out-of-range answers die silently, a reversed bound refuses
/// itself ( a typo never prints the whole run ), the empty
/// pieces never speak.
Set<int> parsePrintPageRanges(String input, int pageCount) {
  final out = <int>{};
  for (final piece in input.split(',')) {
    final text = piece.trim();
    if (text.isEmpty) continue;
    final dash = text.indexOf('-');
    int? from;
    int? to;
    if (dash < 0) {
      from = to = int.tryParse(text);
    } else {
      final head = text.substring(0, dash).trim();
      final tail = text.substring(dash + 1).trim();
      from = head.isEmpty ? 1 : int.tryParse(head);
      to = tail.isEmpty ? pageCount : int.tryParse(tail);
    }
    if (from == null || to == null || from > to) continue;
    for (var n = math.max(from, 1); n <= math.min(to, pageCount); n++) {
      out.add(n - 1);
    }
  }
  return out;
}

/// The print dialog: [translator] labels the rows in the display
/// language, [pageCount] counts the pages of the run, the
/// [thumbnail] callback answers the JPEG of one page ( its index
/// walks the print order, null draws the number alone ). The
/// dialog answers the selected indices, null answers the cancel.
class PdfPrintSelectionDialog extends StatefulWidget {
  const PdfPrintSelectionDialog({
    super.key,
    required this.translator,
    required this.pageCount,
    required this.thumbnail,
  });

  final String Function(String key) translator;
  final int pageCount;
  final Future<Uint8List?> Function(int pageIndex) thumbnail;

  @override
  State<PdfPrintSelectionDialog> createState() =>
      _PdfPrintSelectionDialogState();
}

class _PdfPrintSelectionDialogState extends State<PdfPrintSelectionDialog> {
  final TextEditingController _range = TextEditingController();
  /* every page lives on the paper unless the user says no: the
     common print wants the whole run */
  late final Set<int> _picked = {
    for (var i = 0; i < widget.pageCount; i++) i,
  };
  final Map<int, Future<Uint8List?>> _thumbs = {};

  @override
  void dispose() {
    _range.dispose();
    super.dispose();
  }

  /* one ask per page: the futures cache their answers, a grid
     that scrolls back never re-renders a thumbnail */
  Future<Uint8List?> _thumbOf(int i) =>
      _thumbs[i] ??= widget.thumbnail(i);

  void _toggle(int i) => setState(() {
        if (_picked.contains(i)) {
          _picked.remove(i);
        } else {
          _picked.add(i);
        }
      });

  void _applyRange() {
    final picked =
        parsePrintPageRanges(_range.text, widget.pageCount);
    if (picked.isEmpty) return;
    setState(() => _picked..clear()..addAll(picked));
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    return AlertDialog(
      title: Text(t('pdf-imprimer')),
      content: SizedBox(
        width: 560,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(t('pdf-print-selection')),
            ),
            const SizedBox(height: 8),
            /* the grid owns a bounded window: the preview stays
               lazy, a run of two hundred pages never lays its
               thumbnails out at once */
            SizedBox(
              height: 340,
              child: GridView.builder(
                gridDelegate:
                    const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 150,
                  childAspectRatio: 0.85,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                ),
                itemCount: widget.pageCount,
                itemBuilder: (grid, i) => _cell(grid, i),
              ),
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _range,
                  onSubmitted: (_) => _applyRange(),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: t('pdf-print-plage'),
                  ),
                ),
              ),
              TextButton(
                onPressed: () => setState(() {
                  _picked
                    ..clear()
                    ..addAll({
                      for (var i = 0; i < widget.pageCount; i++) i,
                    });
                }),
                child: Text(t('pdf-print-tout')),
              ),
              TextButton(
                onPressed: () => setState(() => _picked.clear()),
                child: Text(t('pdf-print-aucun')),
              ),
            ]),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t('pdf-defaut-fermer')),
        ),
        FilledButton(
          onPressed: _picked.isEmpty
              ? null
              : () => Navigator.of(context).pop(Set<int>.of(_picked)),
          child: Text(t('pdf-imprimer')),
        ),
      ],
    );
  }

  Widget _cell(BuildContext context, int i) {
    final picked = _picked.contains(i);
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => _toggle(i),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(
            color: picked ? scheme.primary : Colors.grey.shade300,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Stack(children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(4),
              /* the placeholder answers the pages without a
                 worker: the number alone tells the page, the
                 preview never blocks the choice */
              child: FutureBuilder<Uint8List?>(
                future: _thumbOf(i),
                builder: (context, snap) => snap.hasData
                    ? Image.memory(snap.data!,
                        fit: BoxFit.contain,
                        gaplessPlayback: true)
                    : Center(
                        child: Text('${i + 1}',
                            style: const TextStyle(
                                fontSize: kFsLabel,
                                color: Colors.grey)),
                      ),
              ),
            ),
          ),
          Positioned(
            left: 4,
            bottom: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              color: Colors.black54,
              child: Text('${i + 1}',
                  style: const TextStyle(
                      fontSize: kFsLabel, color: Colors.white)),
            ),
          ),
          if (picked)
            Positioned(
              right: 4,
              top: 4,
              child: Icon(Icons.check_circle,
                  color: scheme.primary, size: 20),
            ),
        ]),
      ),
    );
  }
}
