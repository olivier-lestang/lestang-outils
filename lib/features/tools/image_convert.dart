/* Lot 516: the image conversion tool of the tools window, the
   second consumer of the cahier des charges of the image module.
   The screen owns no codec: the sandboxed worker converts every
   file through the native core, the source bytes never reach the
   UI process, and the honest refusal of the core ( a codec that
   lands with a later lot, a bomb, an HEIC ) answers on the row of
   its file, never a crash. The quality slider keeps the semantics
   of the setQuality of the lot 289 ( 10..100 ), the trailing
   weight the probe reported reads beside the sizes, and the
   JPEG XL target carries the lossless recompression of the scans
   the cahier des charges promises the archives.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/os_sandbox/image_worker_client.dart'
    show ImageSandboxClient;
import 'package:lestang_outils/core/os_sandbox/image_worker_protocol.dart'
    show ImageConvertAnswer, ImageSandboxOptions, imageWorkerExtOf;
import 'package:lestang_outils/core/style.dart'
    show kFsBody, kFsCaption, kFsLabel;
import 'package:lestang_outils/image_convert/image_convert_client.dart'
    show imgcFmtAvif, imgcFmtJpeg, imgcFmtJxl, imgcFmtPng, imgcFmtWebp;
import 'package:lestang_outils/shared/glass_card.dart';

/* The encode targets of the menu, the cahier des charges pins the
   five: the core answers the honest refusal while the library of a
   format still waits for its lot. */
const List<(int, String)> _targets = <(int, String)>[
  (imgcFmtJpeg, 'JPEG'),
  (imgcFmtPng, 'PNG'),
  (imgcFmtWebp, 'WebP'),
  (imgcFmtAvif, 'AVIF'),
  (imgcFmtJxl, 'JPEG XL'),
];

/* One file of the batch: its name, its weight before, and the
   answer of the conversion ( the weight after, the trailing
   weight the probe eliminated, or the refusal of the core ). */
class _ImgcRow {
  _ImgcRow(this.name, this.before);

  final String name;
  final int before;
  int after = -1;
  int trailing = -1;
  String error = '';
}

class ImageConvertScreen extends StatefulWidget {
  final Translator translator;

  const ImageConvertScreen(this.translator, {super.key});

  @override
  State<ImageConvertScreen> createState() => _ImageConvertScreenState();
}

class _ImageConvertScreenState extends State<ImageConvertScreen> {
  final List<String> _paths = <String>[];
  String? _folder;
  int _target = imgcFmtJpeg;
  int _quality = 90;
  bool _busy = false;
  final List<_ImgcRow> _rows = <_ImgcRow>[];

  Future<void> _pick() async {
    if (_busy) return;
    final picked = await openFiles(acceptedTypeGroups: const [
      XTypeGroup(label: 'Images', extensions: [
        'jpg', 'jpeg', 'png', 'webp', 'avif', 'tif', 'tiff',
        'bmp', 'gif', 'ico', 'tga', 'jxl',
      ])
    ]);
    if (picked.isEmpty) return;
    if (mounted) setState(() => _paths.addAll(picked.map((f) => f.path)));
  }

  Future<void> _chooseFolder() async {
    if (_busy) return;
    final folder = await getDirectoryPath();
    if (folder != null && mounted) setState(() => _folder = folder);
  }

  /* The first free name of the folder: a target that exists never
     overwrites, the walk numbers the copies. */
  String _firstFree(String folder, String name, String ext) {
    final dot = name.lastIndexOf('.');
    final base = dot > 0 ? name.substring(0, dot) : name;
    var candidate = '$folder${Platform.pathSeparator}$base.$ext';
    var n = 1;
    while (File(candidate).existsSync()) {
      n++;
      candidate = '$folder${Platform.pathSeparator}$base-$n.$ext';
    }
    return candidate;
  }

  String _baseOf(String path) {
    final slash = path.lastIndexOf(Platform.pathSeparator);
    return slash >= 0 ? path.substring(slash + 1) : path;
  }

  Future<void> _convert() async {
    if (_busy || _paths.isEmpty) return;
    var folder = _folder;
    if (folder == null) {
      await _chooseFolder();
      folder = _folder;
      if (folder == null) return;
    }
    setState(() {
      _busy = true;
      _rows.clear();
    });
    final ext = imageWorkerExtOf(_target);
    for (final path in List<String>.of(_paths)) {
      final row = _ImgcRow(_baseOf(path), 0);
      try {
        row.before = await File(path).length();
        final answer = await ImageSandboxClient.convertFile(path,
            options: ImageSandboxOptions(
                jpegQuality: _quality, targetFormat: _target));
        final out = _firstFree(folder, row.name, ext);
        await File(out).writeAsBytes(answer.bytes, flush: true);
        row.after = answer.bytes.length;
        row.trailing = answer.trailingBytes;
      } catch (e) {
        row.error = e.toString();
      }
      if (mounted) setState(() => _rows.add(row));
    }
    if (mounted) setState(() => _busy = false);
  }

  String _sizeOf(int bytes) {
    if (bytes < 1024) return '$bytes o';
    if (bytes < 1048576) return '${(bytes / 1024).toStringAsFixed(1)} Ko';
    return '${(bytes / 1048576).toStringAsFixed(1)} Mo';
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    final hint = Theme.of(context).hintColor;
    return GlassCard(
        maxWidth: 760,
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(spacing: 10, runSpacing: 8, children: [
                FilledButton.icon(
                  onPressed: _busy ? null : _pick,
                  icon: const Icon(Icons.photo_library, size: 18),
                  label: Text(t('imgc-pick')),
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _chooseFolder,
                  icon: const Icon(Icons.folder_open, size: 18),
                  label: Text(t('imgc-folder')),
                ),
                if (_folder != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(_folder!,
                        style:
                            TextStyle(fontSize: kFsCaption, color: hint)),
                  ),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Text(t('imgc-format'),
                    style: const TextStyle(fontSize: kFsBody)),
                const SizedBox(width: 12),
                DropdownButton<int>(
                  value: _target,
                  items: [
                    for (final (fmt, label) in _targets)
                      DropdownMenuItem(value: fmt, child: Text(label)),
                  ],
                  onChanged: _busy
                      ? null
                      : (v) {
                          if (v != null) setState(() => _target = v);
                        },
                ),
                const SizedBox(width: 24),
                Text(t('imgc-quality'),
                    style: const TextStyle(fontSize: kFsBody)),
                const SizedBox(width: 12),
                Expanded(
                  child: Slider(
                    value: _quality.toDouble(),
                    min: 10,
                    max: 100,
                    divisions: 18,
                    label: '$_quality',
                    onChanged: _busy
                        ? null
                        : (v) => setState(() => _quality = v.round()),
                  ),
                ),
                SizedBox(
                    width: 40,
                    child: Text('$_quality',
                        textAlign: TextAlign.center)),
              ]),
              const SizedBox(height: 10),
              Center(
                child: FilledButton.icon(
                  onPressed: (_busy || _paths.isEmpty) ? null : _convert,
                  icon: const Icon(Icons.auto_fix_high, size: 18),
                  label: Text(t('imgc-convert')),
                ),
              ),
              if (_busy) ...[
                const SizedBox(height: 10),
                const LinearProgressIndicator(),
                const SizedBox(height: 4),
                Text(t('imgc-running'),
                    style: TextStyle(fontSize: kFsCaption, color: hint)),
              ],
              if (!_busy && _paths.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(t('imgc-none'),
                      style: TextStyle(fontSize: kFsCaption, color: hint)),
                ),
              if (_rows.isNotEmpty) ...[
                const SizedBox(height: 10),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _rows.length,
                    itemBuilder: (context, i) {
                      final r = _rows[i];
                      final ok = r.error.isEmpty;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  ok
                                      ? '${r.name}  ${_sizeOf(r.before)}'
                                          ' → ${_sizeOf(r.after)}'
                                          '  (${t('imgc-done')})'
                                      : '${r.name}  ${r.error}',
                                  style: const TextStyle(fontSize: kFsLabel)),
                              if (ok && r.trailing > 0)
                                Text(
                                    t('imgc-trailing')
                                        .replaceFirst('{n}', '${r.trailing}'),
                                    style: TextStyle(
                                        fontSize: kFsCaption, color: hint)),
                            ]),
                      );
                    },
                  ),
                ),
              ],
            ]));
  }
}
