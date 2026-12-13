/* Lot 365: the dialog helpers of the template. Every box of the
   mockup reads here: the message box with its single OK, the two
   confirmations, the text field, the single choice, the multiple
   choices with the select-all switch, the list with the live filter.
   The helpers stay dumb: the labels walk the translator, the colors,
   the sizes and the paddings walk the theme of main.dart and the
   constants of dialog_theme.dart. Lot 366: the primary action of
   every box reads lestangPrimaryButton, the flat red of the
   mockup, the ColorScheme alone would paint a brown-red M3 tone.
   The barrier wash walks every box (
   ThemeData carries no barrier color here ). The close cross of the
   mockup only sits on the boxes without a Cancel button ( the
   redundant cross went away ), these boxes read the barrier or the
   Escape key instead. The text field boxes own their controller in
   a StatefulWidget, the dispose walks the unmount of the box ( after
   the exit animation ), so no rebuild reads a dead controller.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';

import '../palette.dart';
import 'dialog_theme.dart';

/// The plain message box: a title, a text and the one OK action of
/// the mockup, no close cross ( the OK button does the same job ).
/// Lot 384: the message walks out when the title says it all ( the
/// refusal box of the open ), the content never wears an empty
/// text, the chrome keeps its paddings.
Future<void> showLestangMessage(
  BuildContext context,
  Translator t, {
  required String title,
  String? message,
}) async {
  await showDialog<void>(
    context: context,
    barrierColor: kDialogBarrier,
    builder: (dialog) => AlertDialog(
      titlePadding: kDialogTitlePadding,
      contentPadding: kDialogContentPadding,
      title: Text(title),
      /* a null message leaves the content out, the title and the
         OK read alone ( the lot 366 rule of the confirm box ) */
      content: message == null ? null : Text(message),
      actions: [
        /* lot 366: the primary action reads the template button,
           the flat red of the mockup ( lestangPrimaryButton ) */
        lestangPrimaryButton(
          onPressed: () => Navigator.of(dialog).pop(),
          child: Text(t('ok')),
        ),
      ],
    ),
  );
}

/// The confirmation box: true when the caller confirms, false when
/// the user cancels, null when the box closes without an answer (
/// the barrier or the Escape key ). Lot 366: the message walks out
/// when the title says it all ( the gone file box of the recents )
/// and the cancel label reads its own words when the caller owns a
/// better verb than the plain "Annuler" ( the "Fermer" of the
/// recents ), the default keeps the translator.
Future<bool?> showLestangConfirm(
  BuildContext context,
  Translator t, {
  required String title,
  String? message,
  required String confirm,
  String? cancel,
}) async {
  return showDialog<bool>(
    context: context,
    barrierColor: kDialogBarrier,
    builder: (dialog) => AlertDialog(
      titlePadding: kDialogTitlePadding,
      contentPadding: kDialogContentPadding,
      title: Text(title),
      /* a null message leaves the content out, the title and the
         buttons read alone ( the chrome keeps its paddings ) */
      content: message == null ? null : Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(false),
          child: Text(cancel ?? t('cancel')),
        ),
        /* lot 366: the confirm action reads the template button */
        lestangPrimaryButton(
          onPressed: () => Navigator.of(dialog).pop(true),
          child: Text(confirm),
        ),
      ],
    ),
  );
}

/// The three button confirmation of the mockup ( the save on close
/// box ): the labels read in the order of the row, the primary
/// action sits last by default and answers its index.
Future<int?> showLestangConfirm3(
  BuildContext context,
  Translator t, {
  required String title,
  required String message,
  required List<String> labels,
  int primary = 2,
}) async {
  assert(labels.length == 3, 'the mockup row walks three buttons');
  return showDialog<int>(
    context: context,
    barrierColor: kDialogBarrier,
    builder: (dialog) => AlertDialog(
      titlePadding: kDialogTitlePadding,
      contentPadding: kDialogContentPadding,
      title: Text(title),
      content: Text(message),
      actions: [
        for (var i = 0; i < labels.length; i++)
          if (i == primary)
            /* lot 366: the primary action of the three button row
               reads the template button */
            lestangPrimaryButton(
              onPressed: () => Navigator.of(dialog).pop(i),
              child: Text(labels[i]),
            )
          else
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(i),
              child: Text(labels[i]),
            ),
      ],
    ),
  );
}

/// The text field box: the OK action stays grey while the field is
/// empty ( the mockup rule ), the answer reads the text of the
/// field, null when the box closes without an answer.
Future<String?> showLestangInput(
  BuildContext context,
  Translator t, {
  required String title,
  required String label,
  String initial = '',
  String? hint,
}) =>
    showDialog<String>(
      context: context,
      barrierColor: kDialogBarrier,
      builder: (dialog) => _InputDialog(
        title: title,
        label: label,
        initial: initial,
        hint: hint,
        okLabel: t('ok'),
        cancelLabel: t('cancel'),
      ),
    );

/// The box of the text field, the state owns the controller so the
/// dispose walks the unmount of the box.
class _InputDialog extends StatefulWidget {
  const _InputDialog({
    required this.title,
    required this.label,
    required this.initial,
    required this.hint,
    required this.okLabel,
    required this.cancelLabel,
  });

  final String title;
  final String label;
  final String initial;
  final String? hint;
  final String okLabel;
  final String cancelLabel;

  @override
  State<_InputDialog> createState() => _InputDialogState();
}

class _InputDialogState extends State<_InputDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        titlePadding: kDialogTitlePadding,
        contentPadding: kDialogContentPadding,
        title: Text(widget.title),
        content: TextField(
          controller: _controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
          ),
          onChanged: (_) => setState(() {}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(widget.cancelLabel),
          ),
          /* lot 366: the OK action reads the template button, the
             grey of the disabled state stays the Material default */
          lestangPrimaryButton(
            onPressed: _controller.text.trim().isEmpty
                ? null
                : () => Navigator.of(context).pop(_controller.text),
            child: Text(widget.okLabel),
          ),
        ],
      );
}

/// The password box of the mockup: an obscured field with its error
/// line of the retry and its privacy note, the OK action answers the
/// word, null when the box closes without an answer ( the barrier
/// never dismisses, the Escape key answers the cancel ). Lot 383:
/// like every text field box of the template the STATE owns the
/// controller, the dispose walks the unmount of the box AFTER its
/// exit animation; a controller disposed right after the pop future
/// still lived inside the animating route and crashed the tree (
/// the red screen of the protected open, the lot 291 box ).
Future<String?> showLestangPassword(
  BuildContext context,
  Translator t, {
  required String title,
  String? error,
  String? note,
}) =>
    showDialog<String>(
      context: context,
      barrierDismissible: false,
      barrierColor: kDialogBarrier,
      builder: (dialog) => _PasswordDialog(
        title: title,
        error: error,
        note: note,
        okLabel: t('ok'),
        cancelLabel: t('cancel'),
      ),
    );

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({
    required this.title,
    required this.error,
    required this.note,
    required this.okLabel,
    required this.cancelLabel,
  });

  final String title;
  final String? error;
  final String? note;
  final String okLabel;
  final String cancelLabel;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        titlePadding: kDialogTitlePadding,
        contentPadding: kDialogContentPadding,
        title: Text(widget.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              obscureText: true,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => Navigator.of(context).pop(_controller.text),
            ),
            if (widget.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(widget.error!,
                    style: const TextStyle(
                        color: Colors.red, fontSize: 11)),
              ),
            if (widget.note != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(widget.note!,
                    style: const TextStyle(
                        fontSize: 10, color: Colors.grey)),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(widget.cancelLabel),
          ),
          /* lot 366: the OK action reads the template button, an
             empty word never answers */
          lestangPrimaryButton(
            onPressed: _controller.text.isEmpty
                ? null
                : () => Navigator.of(context).pop(_controller.text),
            child: Text(widget.okLabel),
          ),
        ],
      );
}

/// The comment box of the mockup: the pointer line of the object (
/// the author, the dates ) reads above the words, the field grows to
/// three rows, the OK action answers the trimmed words ( an empty
/// answer drops the comment ), null when the box closes without an
/// answer. Lot 384: like every text field box of the template the
/// STATE owns the controller, the dispose walks the unmount of the
/// box AFTER its exit animation ( the lot 383 rule of the password
/// box, the lot 291 comment box leaked its controller for ever ).
Future<String?> showLestangComment(
  BuildContext context,
  Translator t, {
  required String title,
  String? info,
  String initial = '',
  String? hint,
}) =>
    showDialog<String>(
      context: context,
      barrierColor: kDialogBarrier,
      builder: (dialog) => _CommentDialog(
        title: title,
        info: info,
        initial: initial,
        hint: hint,
        okLabel: t('ok'),
        cancelLabel: t('cancel'),
      ),
    );

class _CommentDialog extends StatefulWidget {
  const _CommentDialog({
    required this.title,
    required this.info,
    required this.initial,
    required this.hint,
    required this.okLabel,
    required this.cancelLabel,
  });

  final String title;
  final String? info;
  final String initial;
  final String? hint;
  final String okLabel;
  final String cancelLabel;

  @override
  State<_CommentDialog> createState() => _CommentDialogState();
}

class _CommentDialogState extends State<_CommentDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        titlePadding: kDialogTitlePadding,
        contentPadding: kDialogContentPadding,
        title: Text(widget.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.info != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(widget.info!,
                    style: const TextStyle(
                        fontSize: 11, color: Colors.grey)),
              ),
            TextField(
              controller: _controller,
              autofocus: true,
              maxLines: 3,
              decoration: InputDecoration(hintText: widget.hint),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(widget.cancelLabel),
          ),
          /* lot 366: the OK action reads the template button, the
             empty answer drops the comment of the object */
          lestangPrimaryButton(
            onPressed: () =>
                Navigator.of(context).pop(_controller.text.trim()),
            child: Text(widget.okLabel),
          ),
        ],
      );
}

/// The single choice box of the mockup: a list of radio rows, the OK
/// action answers the index, null when the box closes without an
/// answer.
Future<int?> showLestangChoices(
  BuildContext context,
  Translator t, {
  required String title,
  String? message,
  required List<String> options,
  int selected = 0,
}) async {
  return showDialog<int>(
    context: context,
    barrierColor: kDialogBarrier,
    builder: (dialog) => StatefulBuilder(
      builder: (dialog, setDialogState) => AlertDialog(
        titlePadding: kDialogTitlePadding,
        contentPadding: kDialogContentPadding,
        title: Text(title),
        content: SizedBox(
          width: kDialogWidth,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (message != null) ...[
                  Text(message),
                  const SizedBox(height: kDialogGapTitle),
                ],
                for (var i = 0; i < options.length; i++)
                  RadioListTile<int>(
                    value: i,
                    groupValue: selected,
                    onChanged: (v) =>
                        setDialogState(() => selected = v ?? selected),
                    title: Text(options[i]),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(),
            child: Text(t('cancel')),
          ),
          /* lot 366: the OK action reads the template button */
          lestangPrimaryButton(
            onPressed: () => Navigator.of(dialog).pop(selected),
            child: Text(t('ok')),
          ),
        ],
      ),
    ),
  );
}

/// The multiple choice box: the switch of the mockup selects every
/// row at once ( or clears them when every row already reads on ),
/// the counter reads n / total, the OK action answers the flags,
/// null when the box closes without an answer. The flags of the
/// caller mutate in place, the answer copies them.
Future<List<bool>?> showLestangChecks(
  BuildContext context,
  Translator t, {
  required String title,
  required List<String> options,
  required List<bool> checked,
}) async {
  assert(options.length == checked.length,
      'every row of the box walks one flag');
  return showDialog<List<bool>>(
    context: context,
    barrierColor: kDialogBarrier,
    builder: (dialog) => StatefulBuilder(
      builder: (dialog, setDialogState) {
        final on = checked.where((c) => c).length;
        final all = on == checked.length;
        return AlertDialog(
          titlePadding: kDialogTitlePadding,
          contentPadding: kDialogContentPadding,
          title: Text(title),
          content: SizedBox(
            width: kDialogWidth,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$on / ${checked.length}',
                      style: ts(kFsCaption, color: Colors.grey)),
                  const SizedBox(height: 6),
                  for (var i = 0; i < options.length; i++)
                    CheckboxListTile(
                      value: checked[i],
                      onChanged: (v) =>
                          setDialogState(() => checked[i] = v ?? false),
                      title: Text(options[i]),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => setDialogState(() {
                for (var i = 0; i < checked.length; i++) {
                  checked[i] = !all;
                }
              }),
              child: Text(t('select-all')),
            ),
            /* lot 366: the OK action reads the template button */
            lestangPrimaryButton(
              onPressed: () =>
                  Navigator.of(dialog).pop(List<bool>.of(checked)),
              child: Text(t('ok')),
            ),
          ],
        );
      },
    ),
  );
}

/// The list with the live filter of the mockup: the field filters
/// the entries as the user types, the tap on a row answers the
/// entry, null when the box closes without an answer.
Future<String?> showLestangSearch(
  BuildContext context,
  Translator t, {
  required String title,
  required List<String> entries,
}) =>
    showDialog<String>(
      context: context,
      barrierColor: kDialogBarrier,
      builder: (dialog) => _SearchDialog(
        title: title,
        entries: entries,
        searchHint: t('search'),
        closeLabel: t('close'),
      ),
    );

/// The box of the live list, the state owns the controller so the
/// dispose walks the unmount of the box.
class _SearchDialog extends StatefulWidget {
  const _SearchDialog({
    required this.title,
    required this.entries,
    required this.searchHint,
    required this.closeLabel,
  });

  final String title;
  final List<String> entries;
  final String searchHint;
  final String closeLabel;

  @override
  State<_SearchDialog> createState() => _SearchDialogState();
}

class _SearchDialogState extends State<_SearchDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _controller.text.trim().toLowerCase();
    final hits = query.isEmpty
        ? widget.entries
        : widget.entries
            .where((e) => e.toLowerCase().contains(query))
            .toList();
    return AlertDialog(
      titlePadding: kDialogTitlePadding,
      contentPadding: kDialogContentPadding,
      title: Text(widget.title),
      content: SizedBox(
        width: kDialogWidth,
        height: 360,
        child: Column(
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              decoration: InputDecoration(
                hintText: widget.searchHint,
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: [
                  for (final e in hits)
                    ListTile(
                      title: Text(e),
                      onTap: () => Navigator.of(context).pop(e),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.closeLabel),
        ),
      ],
    );
  }
}
