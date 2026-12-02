/* The root scope of the application: the translator of the display
   language and the memory controller travel from here down to every
   screen through the widget tree, nothing is read from a global
   anymore ( lot 147 ). The screens deep in the tree ( dialogs,
   painters with no context ) call AppScope.of(context) where a
   context exists, the screens that own a translator field receive it
   as a constructor parameter.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/widgets.dart';

import 'package:lestang_outils/core/l10n.dart' show Translator;
import 'package:lestang_outils/core/memory.dart' show MemoryController;

/// The inherited scope carrying the [translator] of the display
/// language and the [memory] controller of the application.
class AppScope extends InheritedWidget {
  /// Builds the scope around [child].
  const AppScope({
    super.key,
    required this.translator,
    required this.memory,
    required super.child,
  });

  /// The translator of the current display language.
  final Translator translator;

  /// The live memory state of the machine.
  final MemoryController memory;

  /// The scope above [context], never null inside the application.
  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found above $context');
    return scope!;
  }

  /// The scope above [context], or null in a preview outside the app.
  static AppScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>();

  @override
  bool updateShouldNotify(AppScope old) =>
      translator.language != old.translator.language ||
      memory.memory != old.memory.memory;
}
