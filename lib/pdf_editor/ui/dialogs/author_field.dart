/* Lot 295: the author field of the General section: the name the
   annotations of the user carry ( the /T of ISO 32000-1 ), the
   hover of a mark shows it on the stage and the readers read it
   on the file. The field types, the screen debounces its write
   to the preferences.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';

/// The author name of the annotations, one line of the General
/// section of the backstage.
class AuthorField extends StatefulWidget {
  const AuthorField({
    super.key,
    required this.translator,
    required this.author,
    required this.onAuthor,
  });

  final Translator translator;

  /// The author of today, the machine account when the user never
  /// set one.
  final String author;

  /// The listener of every keystroke, the screen owns the stores
  /// and the debounced preference.
  final ValueChanged<String> onAuthor;

  @override
  State<AuthorField> createState() => _AuthorFieldState();
}

class _AuthorFieldState extends State<AuthorField> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.author);

  @override
  void didUpdateWidget(covariant AuthorField old) {
    super.didUpdateWidget(old);
    /* the store walked under the field ( another window set the
       name ): the words follow when the user does not type */
    if (old.author != widget.author && _controller.text != widget.author) {
      _controller.text = widget.author;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        SizedBox(
          width: 220,
          child: Text(t('pdf-bs-author'),
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        Expanded(
          child: SizedBox(
            height: 34,
            child: TextField(
              controller: _controller,
              onChanged: widget.onAuthor,
              style: ts(kFsBody),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
