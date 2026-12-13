/* Lot 290: the search panel of the v2 editor: a slim bar overlaid
   on the stage while the search is open. The query walks the search
   of the sandbox worker through the screen, the hits list their
   page, a tap walks the stage to it.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/features/pdf_reading/pdf_reading.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// The search bar overlaid on the stage when the search is open.
class SearchPanel extends StatefulWidget {
  const SearchPanel({
    super.key,
    required this.dark,
    required this.translator,
    required this.onSearch,
    required this.onGo,
    required this.onClose,
  });

  final bool dark;
  final Translator translator;
  final Future<List<SearchHit>> Function(String query) onSearch;
  final ValueChanged<int> onGo;
  final VoidCallback onClose;

  @override
  State<SearchPanel> createState() => _SearchPanelState();
}

class _SearchPanelState extends State<SearchPanel> {
  final _ctrl = TextEditingController();
  List<SearchHit> _hits = const [];
  bool _busy = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final q = _ctrl.text.trim();
    if (q.length < 2) {
      setState(() => _hits = const []);
      return;
    }
    setState(() => _busy = true);
    final hits = await widget.onSearch(q);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _hits = hits;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(widget.dark);
    final t = widget.translator;
    return Material(
      color: p.chrome,
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: t('pdf-tb-search'),
                    isDense: true,
                    prefixIcon:
                        Icon(Icons.search, size: 15, color: p.muted),
                  ),
                  onChanged: (_) => _run(),
                  onSubmitted: (_) => _run(),
                ),
              ),
              if (_busy)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: p.accent)),
                ),
              IconButton(
                icon: Icon(Icons.close, size: 16, color: p.muted),
                onPressed: widget.onClose,
              ),
            ]),
            if (_hits.isNotEmpty)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 180),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _hits.length,
                  itemBuilder: (context, i) {
                    final h = _hits[i];
                    return ListTile(
                      dense: true,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 8),
                      leading: Icon(Icons.arrow_forward,
                          size: 14, color: p.accent),
                      title: Text('p. ${h.page}',
                          style:
                              TextStyle(fontSize: 12, color: p.text)),
                      onTap: () => widget.onGo(h.page),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
