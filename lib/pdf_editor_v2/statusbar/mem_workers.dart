/* Lot 293: the memory and workers chip of the editor status bar,
   right of the protection badge: the resident memory of the process,
   the free RAM of the machine and the worker count ( the main
   isolate, the background isolates and the pool of render
   processes ), refreshed every second while a document is open.
   SPDX-License-Identifier: MIT. */

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/memory.dart';
import 'package:lestang_outils/core/workers.dart';
import '../ribbon/ribbon_style.dart';

/// The RAM and workers chip of the editor status bar.
class MemWorkersChip extends StatefulWidget {
  const MemWorkersChip({
    super.key,
    required this.translator,
    required this.palette,
  });

  final Translator translator;
  final RibbonPalette palette;

  @override
  State<MemWorkersChip> createState() => _MemWorkersChipState();
}

class _MemWorkersChipState extends State<MemWorkersChip> {
  Timer? _timer;
  int _rss = 0;
  int _free = -1;
  int _total = 0;
  int _workers = 1;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _refresh() {
    final memory = systemMemory();
    final rss = processRssBytes();
    final workers = 1 + AppWorkers.spawned + AppWorkers.processes;
    if (!mounted) return;
    if (rss == _rss &&
        workers == _workers &&
        memory?.availableBytes == _free &&
        memory?.totalBytes == _total) {
      return;
    }
    setState(() {
      _rss = rss;
      _workers = workers;
      _free = memory?.availableBytes ?? -1;
      _total = memory?.totalBytes ?? 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    final p = widget.palette;
    final free = _free >= 0
        ? ' · ${t('stat-ram-libre')} : ${memoryLabel(_free)}'
            ' / ${memoryLabel(_total)}'
        : '';
    return Text(
      '${t('stat-ram')} : ${(_rss / 1048576).toStringAsFixed(0)} Mo'
      '$free · ${t('stat-workers')} : $_workers',
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 11, color: p.muted),
    );
  }
}
