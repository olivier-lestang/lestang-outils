/* Lot 283: the ribbon of the editor, the HTML mockup converted:
   the underline tab strip above ( File opens the backstage ), the
   strip below with its labeled categories. The strip compacts
   itself with the window width, the pure model decides the level
   of every category, and the level changes are logged in
   design-debug.log ( debug runs alone ). The strip is a
   StatefulWidget only to remember the last levels for the log.
   Lot 423: the strip folds on a double click of a tab or on the
   Deplier button, 180 ms in both walks. Lot 424: a strip that a
   SINGLE click of a tab opened folds at the next click of its
   body, the gesture of Word.
   Lot 633: Alt shows the key tips of the tabs and of the enabled
   command buttons. The pure model owns the letters; this state
   owns only the temporary session (letters, arrows, Enter, Escape).
    */

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';
import 'ribbon_category_widget.dart';
import 'ribbon_dispatch.dart';
import 'ribbon_layout.dart';
import 'ribbon_model.dart';
import 'ribbon_keytips.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'ribbon_style.dart';
import 'ribbon_tab_strip.dart';

/// The tab row and the compacting strip of the selected tab.
class PdfRibbon extends StatefulWidget {
  const PdfRibbon({
    super.key,
    required this.translator,
    required this.dark,
    required this.state,
    required this.actions,
    required this.tab,
    required this.onSelectTab,
    required this.onOpenFile,
    required this.fileOpen,
    this.open = true,
    this.onToggle,
    this.transient = false,
    this.onFold,
    this.keyTipsEnabled = true,
  });

  final Translator translator;
  final bool dark;
  final PdfEditorViewState state;
  final PdfEditorActions actions;
  final PdfRibbonTab tab;

  /// The tab the user picked.
  final ValueChanged<PdfRibbonTab> onSelectTab;

  /// File pressed: the backstage opens.
  final VoidCallback onOpenFile;

  /// True while the backstage covers the stage.
  final bool fileOpen;

  /// Lot 423: true while the strip under the tabs shows, false when
  /// the ribbon is folded.
  final bool open;

  /// Lot 423: the walk of the fold ( the double click of a tab, the
  /// Deplier button of the strip ). Null leaves the strip always
  /// open, the previews and the tests read it that way.
  final VoidCallback? onToggle;

  /// Lot 424: the strip showed on a SINGLE click of a tab, so it
  /// folds at the next click of its body: the gesture of Word, the
  /// ribbon comes for one visit.
  final bool transient;

  /// Lot 424: folds the strip once the click that just answered has
  /// done its work. Null leaves the strip alone ( the tests, the
  /// previews ).
  final VoidCallback? onFold;

  /// Lot 633: false while a text field owns the keyboard, while the
  /// backstage is open, or while the find field has the focus.
  final bool keyTipsEnabled;

  @override
  State<PdfRibbon> createState() => _PdfRibbonState();
}

class _PdfRibbonState extends State<PdfRibbon> {
  List<RibbonCategoryMode>? _lastModes;
  bool _keyTipsVisible = false;
  String? _selectedKeyTipTarget;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKeyTipKey);
  }

  @override
  void didUpdateWidget(covariant PdfRibbon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.keyTipsEnabled && _keyTipsVisible) _hideKeyTips();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKeyTipKey);
    super.dispose();
  }

  static bool _isAltKey(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.alt ||
      key == LogicalKeyboardKey.altLeft ||
      key == LogicalKeyboardKey.altRight;

  static String? _letterOf(LogicalKeyboardKey key) {
    final label = key.keyLabel.toLowerCase();
    if (label.length == 1 && label.codeUnitAt(0) >= 97 &&
        label.codeUnitAt(0) <= 122) {
      return label;
    }
    return null;
  }

  List<KeyTipTarget> _keyTipTargets() {
    final translator = widget.translator;
    final targets = <KeyTipTarget>[
      KeyTipTarget('tab:file', translator('pdf-tab-file')),
    ];
    final ids = <String>{'tab:file'};
    for (final entry in PdfRibbonTab.values) {
      if (entry == PdfRibbonTab.format && !widget.state.formatVisible) {
        continue;
      }
      final id = 'tab:${entry.name}';
      if (ids.add(id)) {
        targets.add(KeyTipTarget(id, translator(entry.labelKey)));
      }
    }
    final spec = tabSpecOf(widget.tab, widget.state.formatSelKind);
    for (final category in spec.categories) {
      for (final button in category.buttons) {
        if (!ids.add(button.id)) continue;
        if (!ribbonEnabled(button.id, widget.state)) continue;
        targets.add(KeyTipTarget(
          button.id,
          translator(button.labelKey),
          kind: KeyTipTargetKind.command,
        ));
      }
    }
    return targets;
  }

  List<TargetKeyTip> _keyTips() => assignTargetKeyTips(_keyTipTargets());

  Map<String, String> get _visibleKeyTipLetters {
    if (!_keyTipsVisible) return const <String, String>{};
    return {
      for (final tip in _keyTips())
        if (tip.letter != null) tip.target.id: tip.letter!,
    };
  }

  void _showKeyTips() {
    final tips = _keyTips();
    if (tips.isEmpty) return;
    setState(() {
      _keyTipsVisible = true;
      _selectedKeyTipTarget ??= tips.first.target.id;
    });
    pdfViewLog('ribbon key tips shown: ${tips.length} targets');
  }

  void _hideKeyTips() {
    if (!mounted) return;
    setState(() {
      _keyTipsVisible = false;
      _selectedKeyTipTarget = null;
    });
    pdfViewLog('ribbon key tips hidden');
  }

  void _activateTarget(KeyTipTarget target) {
    _hideKeyTips();
    if (target.kind == KeyTipTargetKind.tab) {
      if (target.id == 'tab:file') {
        widget.onOpenFile();
        return;
      }
      for (final entry in PdfRibbonTab.values) {
        if (target.id == 'tab:${entry.name}') {
          widget.onSelectTab(entry);
          return;
        }
      }
      return;
    }
    ribbonHandler(target.id, widget.actions, widget.state)?.call();
  }

  void _activateLetter(String letter) {
    final target = targetForKeyTip(_keyTips(), letter);
    if (target == null) return;
    _activateTarget(target.target);
  }

  bool _onKeyTipKey(KeyEvent e) {
    if (!widget.keyTipsEnabled) {
      if (_keyTipsVisible) _hideKeyTips();
      return false;
    }
    final hw = HardwareKeyboard.instance;
    final altKey = _isAltKey(e.logicalKey);
    final altGr = hw.isControlPressed && hw.isAltPressed;
    if (e is KeyUpEvent && altKey) {
      /* Alt alone leaves the badges visible. AltGr never enters the
         session: Ctrl+Alt is the French character layer. */
      return _keyTipsVisible;
    }
    if (e is! KeyDownEvent) return false;
    if (altKey) {
      if (altGr) return false;
      _showKeyTips();
      return true;
    }
    if (e.logicalKey == LogicalKeyboardKey.tab && hw.isAltPressed) {
      return false; // reserved by the window manager
    }
    if (!_keyTipsVisible) {
      if (hw.isAltPressed && !altGr && !hw.isMetaPressed) {
        final letter = _letterOf(e.logicalKey);
        if (letter != null) {
          _showKeyTips();
          _activateLetter(letter);
          return true;
        }
      }
      return false;
    }
    if (altGr || hw.isMetaPressed) return false;
    if (e.logicalKey == LogicalKeyboardKey.escape) {
      _hideKeyTips();
      return true;
    }
    var delta = 0;
    if (e.logicalKey == LogicalKeyboardKey.arrowLeft ||
        e.logicalKey == LogicalKeyboardKey.arrowUp) {
      delta = -1;
    } else if (e.logicalKey == LogicalKeyboardKey.arrowRight ||
        e.logicalKey == LogicalKeyboardKey.arrowDown) {
      delta = 1;
    }
    if (delta != 0) {
      setState(() {
        _selectedKeyTipTarget = moveKeyTipSelection(
            _keyTips(), _selectedKeyTipTarget, delta);
      });
      return true;
    }
    if (e.logicalKey == LogicalKeyboardKey.enter ||
        e.logicalKey == LogicalKeyboardKey.numpadEnter) {
      final id = _selectedKeyTipTarget;
      if (id != null) {
        for (final tip in _keyTips()) {
          if (tip.target.id == id) {
            _activateTarget(tip.target);
            break;
          }
        }
      }
      return true;
    }
    if (!hw.isControlPressed) {
      final letter = _letterOf(e.logicalKey);
      if (letter != null) {
        _activateLetter(letter);
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(widget.dark);
    /* lot 347: the Format categories follow the kind of the
       selected mark, the state of the zone stays fresh with the
       marks digest */
    final spec = tabSpecOf(widget.tab, widget.state.formatSelKind);
    final keyTipLetters = _visibleKeyTipLetters;
    final selectedKeyTip = _keyTipsVisible ? _selectedKeyTipTarget : null;
    /* lot 294: no fixed height, the categories wrap on the next row
       when the window narrows, like the mockup */
    final strip = Container(
      constraints: const BoxConstraints(minHeight: kRibbonHeight),
      decoration: BoxDecoration(
        color: p.chrome,
        border: Border(bottom: BorderSide(color: p.borderStrong)),
      ),
      padding: const EdgeInsets.fromLTRB(6, 3, 6, 0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final modes =
              computeCategoryModes(constraints.maxWidth, spec.categories);
          _logModes(modes);
          return Wrap(
            children: [
              for (var i = 0; i < spec.categories.length; i++)
                RibbonCategoryWidget(
                  category: spec.categories[i],
                  mode: modes[i],
                  last: i == spec.categories.length - 1,
                  translator: widget.translator,
                  palette: p,
                  state: widget.state,
                  actions: widget.actions,
                  keyTips: keyTipLetters,
                  selectedKeyTipTarget: selectedKeyTip,
                ),
            ],
          );
        },
      ),
    );
    final body = widget.transient
        ? Listener(
            onPointerUp: (_) {
              final fold = widget.onFold;
              if (fold == null) return;
              pdfViewLog('ribbon folds after its click');
              scheduleMicrotask(fold);
            },
            child: strip,
          )
        : strip;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RibbonTabStrip(
          translator: widget.translator,
          palette: p,
          tab: widget.tab,
          formatVisible: widget.state.formatVisible,
          fileOpen: widget.fileOpen,
          onSelectTab: widget.onSelectTab,
          onOpenFile: widget.onOpenFile,
          collapsed: !widget.open,
          onToggle: widget.onToggle,
          keyTips: keyTipLetters,
          selectedKeyTipTarget: selectedKeyTip,
        ),
        /* lot 423: the fold of the strip, 180 ms in both walks, the
           tabs never jump: the strip slides under its own row. Lot
           424: a strip that a single click opened folds at the next
           click of its body, the microtask lets the command of the
           button answer first. */
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: widget.open ? body : const SizedBox(height: 0),
        ),
      ],
    );
  }

  /// One design line per compaction change, debug runs alone.
  void _logModes(List<RibbonCategoryMode> modes) {
    final last = _lastModes;
    _lastModes = modes;
    if (last == null || last.length != modes.length) {
      pdfViewLog('${widget.tab.name} modes: ${modes.map((m) => m.name)}');
      return;
    }
    for (var i = 0; i < modes.length; i++) {
      if (last[i] != modes[i]) {
        pdfViewLog(
            '${widget.tab.name} modes: ${modes.map((m) => m.name)}');
        return;
      }
    }
  }
}
