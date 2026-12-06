/* The machine panel of the settings ( lot 248 ): the live profile
   of the machine ( ram, cores, tier ), the power source and the
   battery level, the energy saver switch, the counters of the
   render pool ( pool size, tile cache, sandbox folders ), the free
   disk space, and the viewer of the security log. The snapshot
   loads once and on the refresh button, the render counters
   listen to renderStats.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter/material.dart';

import 'package:lestang_outils/core/disk.dart' show freeSpaceBytes;
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/machine_profile.dart';
import 'package:lestang_outils/core/memory.dart' show memoryLabel;
import 'package:lestang_outils/core/os_sandbox/os_sandbox.dart'
    show machineRamMb;
import 'package:lestang_outils/core/power.dart';
import 'package:lestang_outils/core/security_log.dart'
    show securityLogPath;
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/render_worker/render_stats.dart';

/// The machine panel of the settings screen.
class MachinePanel extends StatefulWidget {
  const MachinePanel({super.key, required this.language});

  /// The display language of the app.
  final String language;

  @override
  State<MachinePanel> createState() => _MachinePanelState();
}

class _MachinePanelState extends State<MachinePanel> {
  int? _ramMb;
  PowerSource _source = PowerSource.unknown;
  BatteryInfo? _battery;
  bool _eco = false;
  int? _freeBytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ram = await machineRamMb();
    final source = await powerSource();
    final batt = await batteryInfo();
    final eco = await energySaverOn();
    final free = await freeSpaceBytes(Directory.current.path);
    if (!mounted) return;
    setState(() {
      _ramMb = ram;
      _source = source;
      _battery = batt;
      _eco = eco;
      _freeBytes = free;
    });
  }

  String _t(String key) => Translator(widget.language)(key);

  String _sourceKey() {
    if (_source == PowerSource.mains) return 'machine-alim-secteur';
    if (_source == PowerSource.battery) {
      return 'machine-alim-batterie';
    }
    return 'machine-alim-inconnu';
  }

  Future<void> _showJournal() async {
    final path = securityLogPath();
    var text = '';
    if (path != null) {
      try {
        final f = File(path);
        if (f.existsSync()) {
          final lines = f.readAsLinesSync();
          text = lines.length > 200
              ? lines.sublist(lines.length - 200).join('\n')
              : lines.join('\n');
        }
      } catch (_) {
        /* an unreadable log shows the empty note */
      }
    }
    if (!mounted) return;
    await showDialog(
        context: context,
        builder: (_) => AlertDialog(
                title: Text(_t('machine-journal')),
                content: ConstrainedBox(
                    constraints: const BoxConstraints(
                        maxHeight: 320, minWidth: 280),
                    child: SingleChildScrollView(
                        child: SelectableText(
                            text.isEmpty
                                ? _t('machine-journal-vide')
                                : text,
                            style: const TextStyle(
                                fontSize: kFsLabel)))),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(_t('pdf-defaut-fermer'))),
                ]));
  }

  Widget _row(String label, String value) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(children: [
        Text(label,
            style: const TextStyle(
                fontSize: kFsLabel, color: Colors.grey)),
        const SizedBox(width: 8),
        Expanded(
            child: Text(value,
                style: const TextStyle(fontSize: kFsLabel))),
      ]));

  @override
  Widget build(BuildContext context) {
    final cores = Platform.numberOfProcessors;
    final tier = machineTierOf(_ramMb, cores);
    var alim = _t(_sourceKey());
    if (_source == PowerSource.battery && _battery != null) {
      alim = '$alim (${_battery!.level} %)';
    }
    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(_t('machine'),
                style:
                    const TextStyle(fontWeight: FontWeight.w600)),
            const Spacer(),
            IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _load),
          ]),
          _row(_t('machine-profil'), _t('machine-tier-${tier.name}')),
          _row(_t('machine-ram'),
              _ramMb == null ? '?' : '${_ramMb} Mo'),
          _row(_t('machine-coeurs'), '$cores'),
          _row(_t('machine-alim'), alim),
          _row(_t('perf-eco'),
              _t(_eco ? 'machine-eco-on' : 'machine-eco-off')),
          ListenableBuilder(
              listenable: renderStats,
              builder: (_, _) => Column(children: [
                    _row(_t('machine-pool'),
                        '${renderStats.poolSize}'),
                    _row(_t('machine-cache'),
                        '${memoryLabel(renderStats.tilesBytes)} / '
                        '${memoryLabel(renderStats.tileBudgetBytes)}'),
                    _row(_t('machine-sandbox'),
                        memoryLabel(renderStats.sandboxBytes)),
                  ])),
          _row(_t('machine-disque'),
              _freeBytes == null ? '?' : memoryLabel(_freeBytes!)),
          const SizedBox(height: 6),
          OutlinedButton.icon(
              onPressed: _showJournal,
              icon: const Icon(Icons.receipt_long),
              label: Text(_t('machine-journal-voir'))),
        ]);
  }
}
