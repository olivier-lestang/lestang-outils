/* The password and comment boxes of the PDF editor. Lot 385:
   they left the shared dialog template ( shared/dialogs/dialogs.dart )
   for the editor module, their names walk the editor scope
   ( showPdfEditorPassword, showPdfEditorComment ). Like every text
   field box of the template the STATE owns the controller, the
   dispose walks the unmount of the box AFTER its exit animation
   ( the lot 383 rule of the password box, the lot 291 comment box
   leaked its controller for ever ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/shared/dialogs/dialog_theme.dart';
import 'package:lestang_outils/shared/palette.dart';

/// The password box of the mockup: an obscured field with its error
/// line of the retry and its privacy note, the OK action answers the
/// word, null when the box closes without an answer ( the barrier
/// never dismisses, the Escape key answers the cancel ). Lot 383:
/// like every text field box of the template the STATE owns the
/// controller, the dispose walks the unmount of the box AFTER its
/// exit animation; a controller disposed right after the pop future
/// still lived inside the animating route and crashed the tree (
/// the red screen of the protected open, the lot 291 box ).
Future<String?> showPdfEditorPassword(
  BuildContext context,
  Translator t, {
  required String title,
  String? message,
  String? error,
  String? note,
}) =>
    showDialog<String>(
      context: context,
      barrierDismissible: false,
      barrierColor: kDialogBarrier,
      builder: (dialog) => _PasswordDialog(
        title: title,
        message: message,
        error: error,
        note: note,
        okLabel: t('pdf-pass-ok'),
        cancelLabel: t('cancel'),
      ),
    );

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({
    required this.title,
    required this.message,
    required this.error,
    required this.note,
    required this.okLabel,
    required this.cancelLabel,
  });

  final String title;

  /// Lot 386: the protected line under the title ( the croquis of
  /// the 12/14 ), the box asks the word of the protected document.
  final String? message;
  final String? error;
  final String? note;
  final String okLabel;
  final String cancelLabel;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  late final TextEditingController _controller;

  /* lot 386: the eye of the croquis walks the mask of the word
     away and back, the field keeps its seat and its words */
  bool _show = false;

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
            /* lot 386: the protected line of the croquis answers
               under the title */
            if (widget.message != null) Text(widget.message!),
            if (widget.message != null)
              const SizedBox(height: kDialogGapTitle),
            TextField(
              controller: _controller,
              autofocus: true,
              obscureText: !_show,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) {
                /* an empty word never answers ( the lot 366 rule
                   of the OK action ) */
                if (_controller.text.isEmpty) return;
                Navigator.of(context).pop(_controller.text);
              },
              decoration: InputDecoration(
                suffixIcon: IconButton(
                  visualDensity: VisualDensity.compact,
                  iconSize: 18,
                  icon: Icon(_show
                      ? Icons.visibility_off
                      : Icons.visibility),
                  onPressed: () => setState(() => _show = !_show),
                ),
              ),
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
          sharedPrimaryButton(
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
Future<String?> showPdfEditorComment(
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
          sharedPrimaryButton(
            onPressed: () =>
                Navigator.of(context).pop(_controller.text.trim()),
            child: Text(widget.okLabel),
          ),
        ],
      );
}

