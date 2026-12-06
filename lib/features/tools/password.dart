/* Password: uniform cryptographic drawing, 100 % local.
   Port of the web card ( js/outils/mot-de-passe.js ): four types,
   length 4 to 64, character sets of choice, ambiguous ones excluded
   at will. The history of lot 152 keeps the twenty last draws of the
   last seven days behind the secure storage of the platform.
   Lot 260 walks the layout of the site's card ( the .pw-* rules of
   styles.css ): the output reads in the search bar gabarit ( the
   .pw-out of the site, monospace, one tap copies ), the Type and
   Length rows put their label at the left of their control, the
   select wears the skin of the site's dropdown, the four options
   sit in the two columns of .pw-opts with the wide ambiguous row
   spanning both, and the actions stay centered.
   SPDX-License-Identifier: MIT. */
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:lestang_outils/views/glass_card.dart';
import 'package:lestang_outils/views/search_bar.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/password_history.dart';
import 'package:lestang_outils/core/style.dart';

const _sets = <String, String>{
  'upper': 'ABCDEFGHIJKLMNOPQRSTUVWXYZ',
  'lower': 'abcdefghijklmnopqrstuvwxyz',
  'digits': '0123456789',
  'digits-complet': '0123456789',
  'symbols': r'!@#$%^&*()-_=+[]{}<>?,.;:',
};
const _hex = '0123456789abcdef';
const _b64 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
final _ambiguous = RegExp(r'[0O1lI|]');

final _rng = Random.secure();

String _draw(String set, int n) =>
    List.generate(n, (_) => set[_rng.nextInt(set.length)]).join();

class PasswordScreen extends StatefulWidget {
  final Translator translator;
  const PasswordScreen(this.translator, {super.key});

  @override
  State<PasswordScreen> createState() => _PasswordScreenState();
}

class _PasswordScreenState extends State<PasswordScreen> {
  String _type = 'password';
  int _length = 16;
  final _opts = {'upper': true, 'lower': true, 'digits': true, 'symbols': true};
  bool _noAmbiguous = false;
  String _output = '';

  /* lot 260: the output zone borrows the search bar gabarit, the
     controller feeds its TextField */
  final _pwCtrl = TextEditingController();

  /* the twenty last draws of the last seven days, the newest last,
     the display reads the list backwards, the storage prunes it at
     every write */
  List<PasswordRecord> _history = const [];

  @override
  void initState() {
    super.initState();
    _generate();
    passwordHistory.read().then((h) {
      if (mounted) setState(() => _history = h);
    });
  }

  @override
  void dispose() {
    _pwCtrl.dispose();
    super.dispose();
  }

  /* the button of a deliberate draw records its password: the
     automatic draw of the opening stays out, the slider and the
     options only prepare the next one */
  Future<void> _generateAndRecord() async {
    _generate();
    final fresh = await passwordHistory.add(_output);
    if (mounted) setState(() => _history = fresh);
  }

  /* lot 260: one tap on the bar ( and the Copier button ) writes
     the draw to the clipboard, the snackbar confirms */
  void _copyOutput() {
    Clipboard.setData(ClipboardData(text: _output));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(widget.translator('copie-ok')),
        duration: const Duration(seconds: 1)));
  }

  /* the stamp of a record reads like a clock: the hour alone today,
     the day and the hour before */
  String _stamp(int at) {
    final d = DateTime.fromMillisecondsSinceEpoch(at);
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final hm = '${two(d.hour)}:${two(d.minute)}';
    final sameDay = d.year == now.year &&
        d.month == now.month &&
        d.day == now.day;
    return sameDay ? hm : '${d.day}/${d.month} $hm';
  }

  void _generate() {
    String out;
    if (_type == 'password') {
      var set = '';
      for (final e in _opts.entries) {
        if (e.value) set += _sets[e.key] ?? '';
      }
      if (_noAmbiguous) set = set.replaceAll(_ambiguous, '');
      if (set.isEmpty) set = _sets['lower']!;
      out = _draw(set, _length);
    } else if (_type == 'pin') {
      out = _draw(_sets['digits-complet']!, _length.clamp(4, 12));
    } else if (_type == 'hex') {
      out = _draw(_hex, _length);
    } else {
      out = _draw(_b64, _length);
    }
    setState(() {
      _output = out;
      _pwCtrl.text = out;
    });
  }

  /* lot 260: the select of the type keeps the skin of the site's
     dropdown ( .pw-row .dd-btn of styles.css ): the border of the
     theme, the translucent white of the theme ( rgba(255,255,255,.07)
     dark, rgba(255,255,255,.8) light ), the radius of 11 */
  Widget _typeSelect(bool dark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: dark ? const Color(0x12ffffff) : const Color(0xccffffff),
        border: Border.all(color: glassBorder(dark)),
        borderRadius: BorderRadius.circular(11),
      ),
      child: DropdownButton<String>(
        value: _type,
        isExpanded: true,
        underline: const SizedBox(),
        style: TextStyle(
            fontSize: kFsBody,
            color: Theme.of(context).colorScheme.onSurface),
        items: const [
          DropdownMenuItem(
              value: 'password', child: Text('Mot de passe classique')),
          DropdownMenuItem(value: 'pin', child: Text('Code PIN')),
          DropdownMenuItem(value: 'hex', child: Text('Clé hexadécimale')),
          DropdownMenuItem(value: 'base64', child: Text('Clé Base64')),
        ],
        onChanged: (v) {
          if (v != null) {
            _type = v;
            _generate();
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    final dark = Theme.of(context).brightness == Brightness.dark;
    /* the card of the site caps its content at 760 ( #pw-section ) */
    return GlassCard(
        maxWidth: 760,
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
      /* lot 260: the output zone of the site ( .pw-bar reading its
         .pw-out ) becomes the search bar gabarit: the draw reads in
         the monospace of the site, one tap anywhere on the bar
         copies it, the snackbar answers */
      SearchBarTemplate(
        controller: _pwCtrl,
        hint: '',
        readOnly: true,
        onTap: _copyOutput,
        glow: false,
        mono: true,
        prefixIcon: const Icon(Icons.password, size: 22),
      ),
      const SizedBox(height: 12),
      /* the type row of the site ( .pw-type-row ): the label sits at
         the left of the select, vertically centered */
      Row(children: [
        const Text('Type', style: TextStyle(fontSize: kFsBody)),
        const SizedBox(width: 10),
        Expanded(child: _typeSelect(dark)),
      ]),
      const SizedBox(height: 8),
      /* the length row of the site ( .pw-len-row ): the label at the
         left, the slider stretches, the value answers at the right */
      Row(children: [
        const Text('Longueur', style: TextStyle(fontSize: kFsBody)),
        const SizedBox(width: 12),
        Expanded(
          child: Semantics(
              label: 'Longueur du mot de passe',
              child: Slider(
                value: _length.toDouble(),
                min: 4,
                max: 64,
                divisions: 60,
                label: '$_length',
                onChanged: (v) {
                  _length = v.round();
                  _generate();
                },
              )),
        ),
        const SizedBox(width: 12),
        SizedBox(
            width: 40,
            child: Text('$_length', textAlign: TextAlign.center)),
      ]),
      /* the four options of the web card in the two columns of the
         site ( .pw-opts ), the checkboxes of the glass template,
         then the wide ambiguous row spanning both columns */
      if (_type == 'password')
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(children: [
            Row(children: [
              Expanded(
                  child: OptionCheckbox(
                      label: 'Majuscules (A-Z)',
                      value: _opts['upper']!,
                      onChanged: (b) {
                        _opts['upper'] = b;
                        _generate();
                      })),
              const SizedBox(width: 4),
              Expanded(
                  child: OptionCheckbox(
                      label: 'Minuscules (a-z)',
                      value: _opts['lower']!,
                      onChanged: (b) {
                        _opts['lower'] = b;
                        _generate();
                      })),
            ]),
            const SizedBox(height: 2),
            Row(children: [
              Expanded(
                  child: OptionCheckbox(
                      label: 'Chiffres (0-9)',
                      value: _opts['digits']!,
                      onChanged: (b) {
                        _opts['digits'] = b;
                        _generate();
                      })),
              const SizedBox(width: 4),
              Expanded(
                  child: OptionCheckbox(
                      label: 'Symboles (!@#…)',
                      value: _opts['symbols']!,
                      onChanged: (b) {
                        _opts['symbols'] = b;
                        _generate();
                      })),
            ]),
            OptionCheckbox(
              label: 'Exclure les caractères ambigus (0 O 1 l I |)',
              value: _noAmbiguous,
              onChanged: (b) {
                _noAmbiguous = b;
                _generate();
              },
            ),
          ]),
        ),
      const SizedBox(height: 12),
      /* the centered actions of the site ( .pw-actions ): the Center
         carries the row, the Wrap only watches the width */
      Center(
        child: Wrap(
          spacing: 10,
          children: [
          FilledButton.icon(
            onPressed: _generateAndRecord,
            icon: const Icon(Icons.refresh),
            label:
                Text(t('aleatoire').contains('hasard') ? 'Générer' : 'Generate'),
          ),
          OutlinedButton.icon(
            onPressed: _copyOutput,
            icon: const Icon(Icons.copy),
            label: Text(t('copier')),
          ),
          ],
        ),
      ),
      /* the history of lot 152: the twenty last draws of the last
         seven days, the newest first, one copy button each; the
         section stays hidden until the first deliberate draw */
      if (_history.isNotEmpty) ...[
        const SizedBox(height: 14),
        Row(children: [
          Text(t('historique'),
              style: const TextStyle(
                  fontSize: kFsSubhead, fontWeight: FontWeight.w600)),
          const Spacer(),
          TextButton.icon(
            onPressed: () async {
              await passwordHistory.clear();
              if (mounted) {
                setState(() => _history = const []);
              }
            },
            icon: const Icon(Icons.delete_outline, size: 16),
            label: Text(t('effacer-historique')),
          ),
        ]),
        Text(t('historique-note'),
            style: TextStyle(
                fontSize: kFsCaption,
                color: Theme.of(context).hintColor)),
        const SizedBox(height: 6),
        for (var i = _history.length - 1; i >= 0; i--)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(children: [
              Expanded(
                child: SelectableText(_history[i].password,
                    style: const TextStyle(
                        fontSize: kFsLabel, letterSpacing: .4)),
              ),
              Text(_stamp(_history[i].at),
                  style: TextStyle(
                      fontSize: kFsCaption,
                      color: Theme.of(context).hintColor)),
              IconButton(
                tooltip: t('copier'),
                icon: const Icon(Icons.copy, size: 14),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                    minWidth: 28, minHeight: 28),
                onPressed: () {
                  Clipboard.setData(
                      ClipboardData(text: _history[i].password));
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(t('copie-ok')),
                      duration: const Duration(seconds: 1)));
                },
              ),
            ]),
          ),
      ],
    ]));
  }
}
