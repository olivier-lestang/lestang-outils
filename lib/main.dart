/* Lestang Outils, cross-platform application: the card registry, light or
   dark theme, language of choice, card order of choice.
   Flutter + embedded SQLite. SPDX-License-Identifier: MIT. */
import 'dart:async';
import 'dart:ffi' as ffi;
import 'dart:io' show exit, File, Platform;
import 'dart:ui' show AppExitResponse;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:lestang_outils/core/window_setup/window_setup.dart'
    show prepareAppWindow;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/legacy.dart';

import 'package:lestang_outils/core/app_scope.dart';
import 'package:lestang_outils/core/card_registry.dart';
import 'package:lestang_outils/core/desktop_shortcuts.dart';
import 'package:lestang_outils/core/launch_modes.dart';
import 'package:lestang_outils/core/net_gate/net_gate.dart' show runNetWorker;
import 'package:lestang_outils/core/database.dart' as db;
import 'package:lestang_outils/core/frame_time.dart' show frameTimes;
import 'package:lestang_outils/core/memory.dart';
import 'package:lestang_outils/core/cards_icons.dart';
import 'package:lestang_outils/core/panel_icons.dart';
import 'package:lestang_outils/core/pdf_default.dart';
import 'package:lestang_outils/core/pdf_session.dart';
import 'package:lestang_outils/core/window_spawn/window_spawn.dart'
    show WindowFadeIn, canSpawnDetachedProcess, spawnEditorWindow;
import 'package:lestang_outils/pdf_editor/render_worker/pdf_worker_main.dart';
import 'package:lestang_outils/features/pdf_default/pdf_default.dart';
import 'package:lestang_outils/features/app_integrity/app_integrity.dart';
import 'package:lestang_outils/features/conjugation/conjugation_icons.dart';import 'package:lestang_outils/features/conjugation/conjugation_screen.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/numerals.dart' show kLatinFont, kFontFallback;
import 'package:lestang_outils/features/maps/geo_maps.dart' show MapScreen, mapsUnloadLabels;
import 'package:lestang_outils/features/maps/tile_store.dart' show tileStore;
import 'package:lestang_outils/features/tools/info.dart';
import 'package:lestang_outils/features/tools/password.dart';
import 'package:lestang_outils/features/tools/qr.dart';
import 'package:lestang_outils/features/tools/pdf.dart';
import 'package:lestang_outils/pdf_editor/pdf_editor.dart';
import 'package:lestang_outils/features/tools/search.dart';
import 'package:lestang_outils/features/tools/settings.dart';
import 'package:lestang_outils/features/tools/shortcuts.dart';
import 'package:lestang_outils/features/tools/sources_box.dart';
import 'package:lestang_outils/features/chinese/hanzi_strokes.dart' show hanziUnloadStrokes;
import 'package:lestang_outils/features/chinese/hsk_data.dart' show hskUnload;
import 'package:lestang_outils/features/chinese/hsk_french.dart' show hskUnloadFrench;
import 'package:lestang_outils/features/tools/home.dart' show HomeScreen;
import 'package:lestang_outils/features/tools/hsk.dart';
import 'package:lestang_outils/features/tools/weather.dart';
import 'package:lestang_outils/core/workers.dart';
import 'package:lestang_outils/core/style.dart';

/* The window opens at the same logical size on every screen: a
   physical size in the runner would shrink on the dense displays (
   a 27 inch 4K panel shows the same panel twice as small as 1080p ),
   windowManager sets the window in logical pixels and scales it with
   the DPI of the monitor it opens on; the size and the minimum of
   the template ( 1280x720, physical in the runner ) become logical,
   the window stays hidden until it sits at its true size.
   A screen that offers at most 1080 logical pixels of height (
   27 inch 1080p, 4K at 200 %, the laptop of 13 inch at 125 % )
   opens the window on its whole usable height, the taskbar stays
   outside; the more generous screens open at three quarters of
   their usable size, a fixed template would show less content on
   them than the full height of a 1080p screen ( the 27 inch 1440p
   of the author asked for the correction ). */
/* the key of the navigator: the guards of the lot 184 ( leaving the
   PDF organiser, closing the window ) show their confirmations from
   the root context */
final _navigatorKey = GlobalKey<NavigatorState>();

Future<void> main(List<String> args) async {
  /* the sandbox worker ( lot 181 ): the same executable relaunched
     with --pdf-worker parses and renders the PDF files inside the
     OS sandbox, the main process never runs pdfium on an untrusted
     file itself */
  /* the mini module of the lot 185: the Run key relaunches the exe
     with --pdf-default-check at the boot of Windows, the process
     sleeps ( one minute on an SSD, two on a plain disk ), reads the
     registry and toasts when the app lost its place of default PDF
     viewer; the Flutter engine never starts, the process stays light */
  if (args.contains(kBootCheckArg)) {
    if (Platform.isWindows) {
      final ports = pdfDefaultPorts();
      await BootCheckRunner(
        check: CheckPdfDefaultUseCase(ports.registry),
        notifier: ports.notifier,
        disks: ports.disks,
      ).run(Platform.resolvedExecutable,
          toastTitle: kBootToastTitle, toastBody: kBootToastBody);
    }
    return;
  }

  /* lot 195: the confined network worker answers the HTTP calls of
     the app ( weather, favicons ) from inside the OS sandbox with
     network access */
  if (netWorkerModeOf(args)) {
    await runNetWorker(args);
    return;
  }

  if (args.contains('--pdf-worker')) {
    await runPdfWorker(args);
    return;
  }

  WidgetsFlutterBinding.ensureInitialized();

  /* The files the system hands over ( lot 178 ): Windows passes
     the path of a double clicked PDF on the command line, the
     second run leaves its file to the first one and exits, the
     first run holds the lock and watches the requests */
  /* lot 193: --pdf-editor opens the standalone PDF editor window.
     lot 197: the editor windows hold a hand over of their own, apart
     from the main app, and a window detached from a tab drag
     ( --new-window ) never joins any of them */
  final editorMode = pdfEditorModeOf(args);
  final newWindow = newWindowModeOf(args);
  final handOver = PdfHandOver();
  if (!kIsWeb && Platform.isWindows && !editorMode) {
    final arg = pdfFromArguments(args);
    if (handOver.claim()) {
      handOver.watch((path) async {
        if (path.isNotEmpty) pdfHandOver.value = path;
        /* the request brings the window back: a second run
           of the app never stays buried in the task bar */
        try {
          await windowManager.show();
          await windowManager.focus();
        } catch (_) {
          /* the window manager stays silent: the file still
             opens */
        }
      });
      if (arg != null) pdfHandOver.value = arg;
      /* lot 193: the first run writes the two desktop shortcuts ( the
         app and the standalone PDF editor ) */
      unawaited(ensureDesktopShortcuts(Platform.resolvedExecutable));
    } else {
      handOver.handOver(arg ?? '');
      exit(0);
    }
  }
  if (!kIsWeb && Platform.isWindows && editorMode) {
    final arg = pdfFromArguments(args);
    if (newWindow) {
      /* lot 197: a window detached from a tab drag is a process of
         its own: no hand over, no session restore, its file only */
      pdfSessionRestoreEnabled.value = false;
      if (arg != null) pdfHandOver.value = arg;
    } else {
      /* lot 197: a second --pdf-editor launch hands its file to the
         first editor window through the '-editor' channel and exits */
      final editorHandOver = PdfHandOver('-editor');
      if (editorHandOver.claim()) {
        editorHandOver.watch((path) async {
          if (path.isNotEmpty) pdfHandOver.value = path;
          /* the request brings the editor window back */
          try {
            await windowManager.show();
            await windowManager.focus();
          } catch (_) {
            /* the window manager stays silent: the file still
               opens */
          }
        });
        if (arg != null) pdfHandOver.value = arg;
      } else {
        editorHandOver.handOver(arg ?? '');
        exit(0);
      }
    }
  }
  /* The hand over of macOS and Android ( lot 179 ): the Apple
     events of the Finder and the ACTION_VIEW intent walk
     through the channel of the runner, the Dart side listens
     from the start, the files the system asked first follow */
  if (!kIsWeb && (Platform.isMacOS || Platform.isAndroid)) {
    attachNativeHandOver();
  }

  if (!kIsWeb &&
      (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    await windowManager.ensureInitialized();
    /* lot 184: the window asks before it closes while the organiser
       holds unsaved changes */
    await windowManager.setPreventClose(true);
    windowManager.addListener(_WindowCloseGuard(_navigatorKey));
    String bootLang = 'fr';
    try {
      bootLang =
          (await SharedPreferences.getInstance()).getString('langue') ?? 'fr';
    } catch (_) {}
    /* lot 199: the shape of the window ( the size rule, the minimum,
       the centered place ) lives in the shared window setup module,
       the main window and the standalone editor windows read the
       same rule */
    await prepareAppWindow(
        title: editorMode
            ? pdfEditorTitle(bootLang)
            : 'Lestang - Boîte à outils');
  }
  /* the logo of the home screen is preloaded into the asset cache
     before the first frame ( lot 147 ): the home screen shows it at
     once instead of waiting for the first read of the bundle */
  try {
    await rootBundle.load('assets/icon/app-icon.svg');
  } catch (_) {
    /* the asset stays cold, the home screen loads it on its own */
  }
  runApp(LestangOutilsApp(pdfEditor: editorMode));

  /* lot 192: the integrity of the binary is checked at the start,
     an alert is logged and shown when the signature or the hash no
     longer matches the pinned build */
  if (!kIsWeb) unawaited(_checkIntegrityAtStartup());
}

/* lot 192: the check of the integrity of the app at the start: the
   native side verifies the Authenticode signature of its own exe and
   hashes it ( SHA-256 ), the hash is compared to the one pinned at
   build time ( --dart-define=APP_BUILD_SHA256=... ), a disagreement
   is logged in the Windows event log and shown as a blocking dialog
   ( Quitter / Continuer ) */
Future<void> _checkIntegrityAtStartup() async {
  try {
    final ports = integrityPorts();
    final verdict = await CheckAppIntegrityUseCase(ports.selfCheck).call();
    if (verdict.trusted) return;
    await ports.logEvent('integrity alert: signature=${verdict.signatureOk} '
        'hash=${verdict.hashOk} ${verdict.detail}');
    final ctx = _navigatorKey.currentContext;
    if (ctx == null) return;
    String lang = 'fr';
    try {
      final prefs = await SharedPreferences.getInstance();
      lang = prefs.getString('langue') ?? 'fr';
    } catch (_) {}
    final translator = Translator(lang);
    await showDialog<void>(
        context: ctx,
        barrierDismissible: false,
        builder: (dialog) => AlertDialog(
              title: Text(translator('pdf-integ-titre')),
              content: Text(translator('pdf-integ-alerte')),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(dialog).pop(),
                    child: Text(translator('pdf-integ-continuer'))),
                FilledButton(
                    onPressed: () => exit(0),
                    child: Text(translator('pdf-integ-quitter'))),
              ],
            ));
  } catch (_) {
    /* a broken check never blocks the start */
  }
}

/* the background isolates the app spawned live in workers.dart: the
   decoding of the heavy layers of the base, the status bar counts the
   main isolate plus that counter */

/* the banner gradient of the web ( PATCH213 of styles.css ): the blue
   family #2563eb, #3b82f6 then #60a5fa on the diagonal, the white text
   stays readable on it like on the site */
const appGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xff2563eb), Color(0xff3b82f6), Color(0xff60a5fa)],
    stops: [0.0, 0.4, 1.0]);

/* the light blue background of the body, like the site: the surface of
   the two windows fades on the diagonal through the blue family of
   PATCH213 ( blue-50 to blue-200 in the light theme, three navy blues
   in the dark one ) */
const _bgLight = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xffeff6ff), Color(0xffdbeafe), Color(0xffbfdbfe)]);
const _bgDark = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xff101c33), Color(0xff16233f), Color(0xff1b2a4a)]);

/* the app bar of the two windows wears the gradient of the web; every
   screen shares this template, the home button it carries returns to
   the logo screen, the licences live in the side panel ( lot 163 ) */
PreferredSizeWidget gradientAppBar(String title, Translator translator,
        {VoidCallback? onHome}) =>
    AppBar(
      title: Text(title),
      flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: appGradient)),
      foregroundColor: Colors.white,
      actions: [
        /* the home button returns to the logo screen from any other
           screen ( lot 142 ), it stays away on the home screen itself */
        if (onHome != null)
          IconButton(
              tooltip: translator('accueil'),
              icon: const Icon(Icons.home_outlined),
              onPressed: onHome),
      ],
    );

class LestangOutilsApp extends StatefulWidget {
  const LestangOutilsApp({super.key, this.pdfEditor = false});

  /// True for the standalone PDF editor window ( lot 193 ): no side
  /// panel, the organiser fills the whole window.
  final bool pdfEditor;

  @override
  State<LestangOutilsApp> createState() => _LestangOutilsAppState();
}

class _LestangOutilsAppState extends State<LestangOutilsApp>
    with WidgetsBindingObserver {
  String _language = 'fr';
  AppThemeMode _theme = AppThemeMode.system;
  int _page = 0;
  List<String> _catOrder = categoryKeys;
  Set<String> _catHidden = {};
  /* the categories the user installed ( lot 194 ) */
  Set<String> _catInstalled = {};
  /* lot 204quater: a spawn of the standalone editor window that
     failed once stays failed for the run, the files the system
     hands over open in the organiser of the main window again (
     the web and the mobile always work this way ) */
  bool _spawnEditorBroken = false;

  /* the panel shows the cards in the fixed order of the registry: the
     order of the categories moves the groups of the panel, the
     navigation keeps the registry order */
  String _navKey() => cardKeys[_page.clamp(0, cardKeys.length - 1)];

  /* the idle trim of the caches ( lot 140 ): the physical memory of
     the machine read once at the start sets the delay, the timer
     waits for the idle of the user, every navigation reloads it and
     the hide of the window trims at once */
  Timer? _trimTimer;
  Timer? _watchTimer;
  /* the memory state lives in the controller shared through AppScope
     ( lot 147 ): the watch refreshes it, the bar and the memory panel
     listen to it, the trim goes through its door */
  final MemoryController _memoryCtl = MemoryController();
  /* the two themes are built once for the life of the app ( lot 147 ):
     the build of the root no longer recreates a ThemeData at every
     navigation or language change */
  late final ThemeData _lightTheme = _buildTheme(Brightness.light);
  late final ThemeData _darkTheme = _buildTheme(Brightness.dark);

  ThemeData _buildTheme(Brightness brightness) => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xff3b82f6), brightness: brightness),
      fontFamily: kLatinFont,
      fontFamilyFallback: kFontFallback);

  void _scheduleTrim() {
    _trimTimer?.cancel();
    _trimTimer = Timer(idleCacheDelay(_memoryCtl.memory), _trimIdleCaches);
  }

  /* the watch of the machine ( lot 141 ): every five seconds the free
     memory passes the door again, the machine that falls under one
     free gigabyte loses its idle caches at once, whatever the idle
     delay; the check stays quiet for a minute after a trim, the
     freed memory takes a moment to show in the counters. The watch
     runs on while the window hides: the desktop timers keep firing
     behind a minimized window, and the frozen process of Android
     simply never wakes */
  void _watch() {
    _watchTimer?.cancel();
    _watchTimer =
        Timer.periodic(const Duration(seconds: 5), (_) => _watchMemory());
  }

  void _watchMemory() {
    /* the controller reads the machine, fires the emergency trim
       under one free gigabyte ( at most once a minute ) and notifies
       the listeners; the idle timer restarts after an emergency */
    final trims = _memoryCtl.trims;
    _memoryCtl.refresh();
    if (_memoryCtl.trims != trims) _scheduleTrim();
  }

  /* the map key kept by the trim: the screens of the maps of France,
     of the union and of the world share the prefix of their key */
  String? _mapOf(String key) =>
      (key == 'france' || key == 'union' || key == 'monde') ? key : null;

  /* the language key kept by the trim: the conjugation screens carry
     the language after their prefix */
  String? _languageOf(String key) =>
      key.startsWith('conj-') ? key.substring(5) : null;

  /* the caches of the idle screens go back to the machine, the
     active screen alone keeps its decoded data: the revisited
     screens decode again, a fraction of a second each time */
  void _trimIdleCaches() {
    final key = _navKey();
    final keepMap = _mapOf(key);
    final keepLanguage = _languageOf(key);
    db.trimCaches(keepMap: keepMap, keepLanguage: keepLanguage);
    if (keepMap == null) mapsUnloadLabels();
    if (key != 'monde') tileStore.trim();
    if (key != 'hsk') {
      hskUnload();
      hanziUnloadStrokes();
      hskUnloadFrench();
    }
  }

  /* the walk to the organiser ( lot 178 ): the hand over of
     the system selected the card, the screen itself opened
     the file. Lot 198: on the desktop the file the system hands
     over opens in the standalone editor window, the main app
     keeps its tool on screen */
  void _takePdfHandOver() {
    final path = pdfHandOver.value;
    if (path == null) return;
    if (!widget.pdfEditor && canSpawnDetachedProcess() &&
        !_spawnEditorBroken) {
      pdfHandOver.value = null;
      unawaited(_openEditorWindow(path));
      return;
    }
    final i = cardKeys.indexOf('pdf-pages');
    if (i >= 0 && _page != i) _selectPage(i);
  }

  /* lot 198: opens the standalone editor window ( --pdf-editor ), on
     [path] when the system hands a file over, without a file when the
     icon of the panel is clicked: the window then joins the editor
     hand over, a second click focuses the window already open */
  Future<void> _openEditorWindow(String? path) async {
    final ok = await spawnEditorWindow(Platform.resolvedExecutable, path);
    if (ok) return;
    /* lot 204quater: the root state sits above the MaterialApp, its
       own context knows no ScaffoldMessenger ( the crash of the
       first live run ): the navigator key walks below it. A failed
       spawn breaks the standalone window for the run, the file of
       the hand over goes back to the notifier and the organiser of
       the main window takes it, like the web and the mobile */
    _spawnEditorBroken = true;
    if (!mounted) return;
    if (path != null) pdfHandOver.value = path;
    final ctx = _navigatorKey.currentContext;
    final messenger = ctx == null ? null : ScaffoldMessenger.maybeOf(ctx);
    messenger?.showSnackBar(SnackBar(
        content: Text(Translator(_language)('pdf-editeur-ouverture-echec'))));
  }

  /* the registry key of the page [i] */
  String _keyOf(int i) => cardKeys[i.clamp(0, cardKeys.length - 1)];

  /* lot 184: leaving the organiser with unsaved changes asks first */
  void _selectPage(int i) async {
    if (i == _page) return;
    /* lot 193: the standalone editor window stays on the editor */
    if (widget.pdfEditor) return;
    /* lot 198: in the main app the editor card opens the standalone
       editor window, the tool on screen stays ( the weather stays
       the weather ); on the web and the mobile there is no child
       process, the organiser still opens inside the app */
    if (_keyOf(i) == 'pdf-pages' && canSpawnDetachedProcess() &&
        !_spawnEditorBroken) {
      unawaited(_openEditorWindow(null));
      return;
    }
    if (_navKey() == 'pdf-pages' && pdfPagesDirty.value) {
      final ok = await _confirmLeavePdf();
      if (!ok || !mounted) return;
    }
    setState(() => _page = i);
    _scheduleTrim();
  }

  /* The confirmation of the unsaved PDF changes: save the annotated
     export through the organiser, leave without saving, or stay */
  Future<bool> _confirmLeavePdf() async {
    final ctx = _navigatorKey.currentContext;
    if (ctx == null) return true;
    final translator = Translator(_language);
    final choice = await showDialog<String>(
        context: ctx,
        builder: (dialog) => AlertDialog(
              title: Text(translator('pdf-pages-quitter-titre')),
              content: Text(translator('pdf-pages-quitter-corps')),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(dialog).pop('cancel'),
                    child: Text(translator('annuler'))),
                TextButton(
                    onPressed: () => Navigator.of(dialog).pop('discard'),
                    child: Text(translator('pdf-pages-sans-enregistrer'))),
                FilledButton(
                    onPressed: () => Navigator.of(dialog).pop('save'),
                    child: Text(translator('enregistrer'))),
              ],
            ));
    if (choice == 'save') {
      final c = Completer<bool>();
      pdfSaveCompleter = c;
      pdfPagesSaveRequest.value++;
      final ok = await c.future
          .timeout(const Duration(minutes: 2), onTimeout: () => false);
      pdfSaveCompleter = null;
      return ok;
    }
    return choice == 'discard';
  }

  /* the bar of the tool zone carries the full name of the tool */
  String _toolTitle(Translator translator, String key) {
    switch (key) {
      case 'accueil':
        return translator('app-accueil');
      case 'hsk':
        return translator('app-hsk');
      case 'france':
        return translator('app-france');
      case 'union':
        return translator('app-union');
      case 'monde':
        return translator('app-monde');
      case 'pdf':
        return translator('app-pdf');
      case 'pdf-pages':
        return translator('app-pdf-pages');
      case 'qr':
        return translator('app-qr');
      case 'réglages':
        return translator('parametres');
    }
    return translator(key);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    /* the frame times start here: the engine reports every frame,
       the automatic mode of the glass blur reads the verdict and
       the settings display the live average ( lot 159 ) */
    frameTimes.start();
    frameTimes.readMode();
    _memoryCtl.onTrimIdle = _trimIdleCaches;
    _memoryCtl.refresh();
    _scheduleTrim();
    _watch();
    _restore();
    /* lot 193: the standalone editor window opens on the organiser */
    if (widget.pdfEditor) {
      final i = cardKeys.indexOf('pdf-pages');
      if (i >= 0) _page = i;
    }
    /* the system may hand a PDF over ( lot 178 ): the root walks
           to the card of the organiser, the screen takes the path */
        pdfHandOver.addListener(_takePdfHandOver);
  }

  /* the hidden window works on nothing: the idle timer stops and
     the caches go at once, the return arms the timer again; the
     watch of the machine keeps running behind the minimized window
     of the desktop, the frozen process of Android never wakes and
     the system reclaims the memory by itself */
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final asleep = state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused;
    if (asleep) {
      _trimTimer?.cancel();
      _trimTimer = null;
      _trimIdleCaches();
    } else {
      _scheduleTrim();
    }
  }

  /* lot 184: Android asks before it exits, the unsaved PDF changes
     get their confirmation too */
  @override
  Future<AppExitResponse> didRequestAppExit() async {
    if (pdfPagesDirty.value) {
      final ok = await _confirmLeavePdf();
      if (!ok) return AppExitResponse.cancel;
    }
    return AppExitResponse.exit;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _trimTimer?.cancel();
    _watchTimer?.cancel();
    pdfHandOver.removeListener(_takePdfHandOver);
    _memoryCtl.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    final l = await readLanguage();
    final t = await readTheme();
    final catOrder = await readCategoryOrder();
    final catHidden = await readHiddenCategories();
    final catInstalled = await readInstalledCategories();
    if (mounted) {
      setState(() {
        _language = l;
        _theme = t;
        _catOrder = catOrder;
        _catHidden = catHidden;
        _catInstalled = catInstalled;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    /* the translator is injected from the root down through AppScope,
       no global language exists anymore ( lot 147 ) */
    final translator = Translator(_language);
    final light = _theme == AppThemeMode.light ||
        (_theme == AppThemeMode.system &&
            WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                Brightness.light);
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Lestang - Boîte à outils',
      /* the blue family of the web replaces the purple of the default
         Material 3 seed: every chip, slider, switch and button of the
         application derives from the light blue #3b82f6 ( PATCH213 ),
         in the light theme like in the dark one.
         The font of the site everywhere: styles.css reads
         "Segoe UI", system-ui, -apple-system, sans-serif, the theme
         sets Segoe UI for every text, digit, hour and temperature,
         whatever the display language; the fallback walks the CJK
         companions for the hanzi ( YaHei, PingFang, Noto ), the
         simplified and the traditional share the stack; on Apple
         Segoe UI does not exist and the system answers, SF Pro, the
         -apple-system of the site ( lot 136 ) */
      /* the theme is read from the two instances built once above */
      theme: light ? _lightTheme : _darkTheme,
      home: AppScope(
        translator: translator,
        memory: _memoryCtl,
        /* lot 197: a freshly spawned editor window fades its content
           in instead of popping, the main window shows at once */
        child: WindowFadeIn(
        enabled: widget.pdfEditor,
        child: Scaffold(
        bottomNavigationBar: StatusBar(translator),
        body: DecoratedBox(
          decoration: BoxDecoration(gradient: light ? _bgLight : _bgDark),
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            /* lot 193: the standalone editor window has no side panel;
               the side panel fills the height of the window and starts
               at the top left corner; the bar with the name of the
               selected tool starts on its right */
            if (!widget.pdfEditor) ...[
              SidePanel(
                selected: _page,
                onSelect: _selectPage,
                translator: translator,
                categoryOrder:
                    visibleCategoryOrder(_catOrder, _catHidden, _catInstalled),
                hiddenCategories: _catHidden,
                /* lot 206octier: the bordeaux button of the panel
                   raises the standalone editor window ( the
                   hand-over of the lot 198 ) */
                onOpenEditor: () => unawaited(_openEditorWindow(null)),
                wide: _navKey() == 'accueil',
              ),
              const VerticalDivider(width: 0),
            ],
            Expanded(
              child: Scaffold(
                backgroundColor: Colors.transparent,
                /* lot 198: the editor window shows no title bar and no
                   side panel, the editor alone fills the window */
                appBar: widget.pdfEditor
                    ? null
                    : gradientAppBar(_toolTitle(translator, _navKey()),
                        translator,
                        onHome: _page != 0 ? () => _selectPage(0) : null),
                body: Padding(
                  padding: const EdgeInsets.all(14),
                  child: _currentPage(translator),
                ),
              ),
            ),
          ]),
        ),
        ),
        ),
      ),
    );
  }

  Widget _currentPage(Translator translator) {
    if (_page >= cardKeys.length) _page = 0;
    /* lot 193: the standalone editor window shows the organiser only */
    if (widget.pdfEditor) return PdfPagesScreen(translator);
    final key = cardKeys[_page];
    /* lot 194: a card of a category that is not installed shows
       nothing ( the panel hides it too ) */
    final cat = categoryOfCard(key);
    if (cat != null &&
        categorySpecs[cat]?.installable == true &&
        !_catInstalled.contains(cat)) {
      return const SizedBox.shrink();
    }
    switch (key) {
      case 'accueil':
        return const HomeScreen();
      case 'conj-fr':
      case 'conj-en':
      case 'conj-es':
      case 'conj-de':
      case 'conj-it':
      case 'conj-pt':
      case 'conj-pl':
      case 'conj-cs':
      case 'conj-ro':
        final language = key.substring(5);
        /* one key per language : without it, Flutter reuses the state of
           the screen of another language ( conjugation set already loaded ) */
        return ConjugationScreen(language, translator,
            key: ValueKey('conj-$language'));
      case 'hsk':
        return HskScreen(translator);
      case 'france':
      case 'union':
      case 'monde':
        /* the name of the map sits in the bar of the tool zone: only
           the full-screen button stays at the top of the content; the
           Builder hands the push the context of the page, the one of
           the State sits above the MaterialApp and knows no
           Navigator ( lot 151 ) */
        return Builder(
            builder: (context) =>
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              tooltip: translator('plein-ecran'),
              icon: const Icon(Icons.fullscreen),
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => Scaffold(
                          appBar:
                              gradientAppBar(_toolTitle(translator, key), translator),
                          bottomNavigationBar: StatusBar(translator),
                          body: DecoratedBox(
                              decoration: BoxDecoration(
                                  gradient:
                                      Theme.of(context).brightness ==
                                              Brightness.light
                                          ? _bgLight
                                          : _bgDark),
                              child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: MapScreen(key, translator,
                                      key: ValueKey(key))))))),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(child: MapScreen(key, translator, key: ValueKey(key))),
                ]));
      case 'météo':
        return WeatherScreen(translator);
      case 'pdf':
        return PdfScreen(translator);
      case 'pdf-pages':
        return PdfPagesScreen(translator);
      case 'recherche':
        return SearchScreen(translator);
      case 'raccourcis':
        return ShortcutsScreen(translator);
      case 'qr':
        return QrScreen(translator);
      case 'motdepasse':
        return PasswordScreen(translator);
      case 'réglages':
        return SettingsScreen(_language, _theme, _catOrder, _catHidden,
            (l) async {
          final p = await SharedPreferences.getInstance();
          await p.setString('langue', l);
          setState(() => _language = l);
        }, (t) async {
          final p = await SharedPreferences.getInstance();
          await p.setString(
              'theme',
              t == AppThemeMode.light
                  ? 'clair'
                  : t == AppThemeMode.dark
                      ? 'sombre'
                      : 'systeme');
          setState(() => _theme = t);
        }, (catOrder) async {
          await writeCategoryOrder(catOrder);
          setState(() => _catOrder = catOrder);
        }, (catHidden) async {
          await writeHiddenCategories(catHidden);
          setState(() => _catHidden = catHidden);
        }, _catInstalled, (installed) async {
          /* lot 194: the installable categories are persisted here */
          await writeInstalledCategories(installed);
          setState(() => _catInstalled = installed);
        });
      case 'infos':
        return InfoScreen(translator);
      case 'licences':
        return LicencesScreen(translator);
    }
    return const SizedBox.shrink();
  }
}

/* The side panel: the tools grouped in fixed categories, from the top
   of the window down, with a horizontal line between the groups. The
   buttons carry a 52 px touch target, the full name of the tool shows
   as a tooltip. */
class SidePanel extends StatelessWidget {
  const SidePanel(
      {super.key,
      required this.selected,
      required this.onSelect,
      required this.translator,
      required this.categoryOrder,
      required this.hiddenCategories,
      required this.onOpenEditor,
      this.wide = false});

  final int selected;
  final ValueChanged<int> onSelect;
  final Translator translator;
  final List<String> categoryOrder;
  final Set<String> hiddenCategories;
  /* lot 206octier: the bordeaux button of the head of the panel
     raises the standalone editor window, a second click hands
     the window that already runs over the shoulder of the one
     that asks ( the hand-over of the lot 198 ) */
  final VoidCallback onOpenEditor;
  /* the panel widens while the home screen shows ( lot 142 ) */
  final bool wide;

  Widget _category(String key, bool light) => Padding(
        /* the panel keeps 16 px between its buttons and the edge of
           the window: on a tablet the fingers drift near the border,
           a tap that misses lands on the margin, not on a tool */
        padding: const EdgeInsets.fromLTRB(16, 10, 14, 2),
        child: Text(translator(key).toUpperCase(),
            style: TextStyle(
                fontSize: kFsCaption,
                fontWeight: FontWeight.w600,
                letterSpacing: .6,
                color: light ? const Color(0xff64748b) : Colors.white54)),
      );

  /* one row of the panel: two or three buttons side by side */
  Widget _row(List<Widget> items) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: items[i]),
              ]
            ]),
      );

  Widget _sep() => const Divider(height: 1, indent: 16, endIndent: 12);

  /* lot 206octier: the dedicated button of the PDF editor, the
     bordeaux of the house ( the palette of the app keeps its
     blues, the editor stands out of the crowd of the tools ):
     the icon centred over its short name, the same 52 px touch
     target and the same margins as the buttons under it, the
     tooltip tells the window it raises. The button lives outside
     the categories: the editor is a window of its own, not a tool
     of the page; the organiser card keeps its own shortcut under
     its category ( the habits of the lot 198 stay ) */
  Widget _editorButton() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
        child: Tooltip(
          message: translator('pdf-editeur-bouton-aide'),
          child: Material(
            color: const Color(0xff800020),
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
                onTap: onOpenEditor,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                    constraints: const BoxConstraints(minHeight: 52),
                    alignment: Alignment.center,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.picture_as_pdf,
                          color: Colors.white),
                      const SizedBox(height: 4),
                      Text(translator('pdf-editeur-bouton'),
                          style: const TextStyle(
                              fontSize: kFsMicro,
                              fontWeight: FontWeight.w600,
                              color: Colors.white)),
                    ]))),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    Widget button(int index, Widget icon, String labelKey, String tooltipKey) =>
        SideButton(
          selected: selected == index,
          icon: icon,
          label: translator(labelKey),
          tooltip: translator(tooltipKey),
          onTap: () => onSelect(index),
        );
    Widget conj(String language, int index) =>
        button(index, plainFlag(language), 'court-$language', 'conj-$language');
    /* the icon of one card of the registry */
    Widget iconOf(String key) => switch (key) {
          'accueil' => const Icon(Icons.home_outlined),
          'hsk' => chinaFlag(),
          'france' => const CardIcon('france'),
          'union' => const CardIcon('europe'),
          'europe' => const CardIcon('europe'),
          'monde' => const CardIcon('monde'),
          'météo' => const Icon(Icons.wb_sunny),
          'pdf' => pdfIcon(),
          'pdf-pages' => const Icon(Icons.pages),
          'qr' => const Icon(Icons.qr_code_2),
          'recherche' => const Icon(Icons.search),
          'raccourcis' => const Icon(Icons.bookmarks),
          'motdepasse' => const Icon(Icons.key),
          'réglages' => settingsIcon(),
          'infos' => infoIcon(),
          'licences' => const Icon(Icons.copyright_outlined),
          _ => const SizedBox.shrink(),
        };
    /* the short name and the tooltip of one card: the label of the
       panel and the full name of the tool differ for many cards */
    (String, String) labelsOf(String key) => switch (key) {
          'france' => ('france', 'app-france'),
          'union' => ('europe', 'app-union'),
          'monde' => ('monde', 'app-monde'),
          'raccourcis' => ('signets', 'raccourcis'),
          'pdf' => ('compresseur', 'app-pdf'),
          'pdf-pages' => ('organiseur', 'app-pdf-pages'),
          'qr' => ('qr', 'app-qr'),
          'réglages' => ('parametres', 'parametres'),
          'licences' => ('licences', 'app-licences'),
          _ => (key, key),
        };
    /* the rows of one category: the conjugations walk two by two,
       the tools go three by three */
    List<List<String>> rowsOf(String cat) {
      final cards = categoryCards[cat] ?? const <String>[];
      if (cat == 'conjugaison') {
        return [
          for (var i = 0; i < cards.length; i += 2)
            cards.sublist(i, i + 2 > cards.length ? cards.length : i + 2)
        ];
      }
      /* the settings card keeps its row to itself, the licences line
         up to the right of the information card ( lot 163 ) */
      if (cat == 'réglages') {
        final rest = cards.skip(1).toList();
        return [
          [cards.first],
          for (var i = 0; i < rest.length; i += 2)
            rest.sublist(i, i + 2 > rest.length ? rest.length : i + 2)
        ];
      }
      final per = cat == 'cat-hsk' || cat == 'accueil' ? 1 : 3;
      return [
        for (var i = 0; i < cards.length; i += per)
          cards.sublist(i, i + per > cards.length ? cards.length : i + per)
      ];
    }

    /* the visible categories in the order of the settings: a hidden
       one leaves the panel, its buttons never leave the registry */
    final visible =
        categoryOrder.where((c) => !hiddenCategories.contains(c)).toList();
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      width: wide ? 320 : 232,
      decoration: BoxDecoration(
          gradient: light
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xffdbeafe), Color(0xffbfdbfe)])
              : const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xff0b1220), Color(0xff101c33)]),
          border: Border(
              right: BorderSide(
                  color: light ? const Color(0xff93c5fd) : Colors.white12))),
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            /* lot 206octier: the bordeaux button of the editor sits
               at the head of the panel, above every category: the
               editor window owns its own door, a click raises the
               single window of the hand-over */
            _editorButton(),
            _sep(),
            /* one category per group of the panel: the header, then
               the rows of its cards; a separator between the groups */
            for (var g = 0; g < visible.length; g++) ...[
              if (g > 0) _sep(),
              _category(visible[g], light),
              for (final row in rowsOf(visible[g]))
                _row([
                  for (final key in row)
                    key.startsWith('conj-')
                        ? conj(key.substring(5), cardKeys.indexOf(key))
                        : button(cardKeys.indexOf(key), iconOf(key),
                            labelsOf(key).$1, labelsOf(key).$2)
                ]),
            ],
          ],
        ),
      ),
    );
  }
}

/* One button of the side panel: the icon centred over its short name,
   a 52 px touch target, the full name of the tool as a tooltip. */
class SideButton extends StatelessWidget {
  const SideButton(
      {super.key,
      required this.selected,
      required this.icon,
      required this.label,
      required this.tooltip,
      required this.onTap});

  final bool selected;
  final Widget icon;
  final String label;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    /* the icons of the panel wear the blue of the web ( light ) or its
       clear shade ( dark ), except the selected button which keeps the
       tint of its container; the flags keep their own colours */
    final iconColor = selected
        ? scheme.onPrimaryContainer
        : (light ? const Color(0xff2563eb) : const Color(0xff60a5fa));
    return Tooltip(
      message: tooltip,
      child: Material(
        color: selected ? scheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconTheme(data: IconThemeData(color: iconColor), child: icon),
                const SizedBox(height: 4),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: kFsMicro,
                        fontWeight: selected ? FontWeight.w600 : null,
                        color: selected
                            ? scheme.onPrimaryContainer
                            : scheme.onSurface)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/* the status bar of the foot of the window: the resident memory of the
   process ( currentRss, refreshed every two seconds ) and the number
   of workers, the main isolate plus every background isolate the app
   spawned; on the web target the VM does not expose the memory, the
   bar shows the workers alone */
class StatusBar extends StatefulWidget {
  /* the labels of the bar follow the display language injected from
     the root ( lot 147 ) */
  final Translator translator;
  const StatusBar(this.translator, {super.key});

  @override
  State<StatusBar> createState() => _StatusBarState();
}

/* PROCESS_MEMORY_COUNTERS of the Win32 API: cb, page faults, then sizes. */
final class _ProcessMemoryCounters extends ffi.Struct {
  @ffi.Uint32()
  external int cb;
  @ffi.Uint32()
  external int pageFaultCount;
  @ffi.IntPtr()
  external int peakWorkingSetSize;
  @ffi.IntPtr()
  external int workingSetSize;
  @ffi.IntPtr()
  external int quotaPeakPagedPoolUsage;
  @ffi.IntPtr()
  external int quotaPagedPoolUsage;
  @ffi.IntPtr()
  external int quotaPeakNonPagedPoolUsage;
  @ffi.IntPtr()
  external int quotaNonPagedPoolUsage;
  @ffi.IntPtr()
  external int pagefileUsage;
  @ffi.IntPtr()
  external int peakPagefileUsage;
}

/* Working set of this process on Windows: the Windows front end of Flutter
   does not expose dart:developer's ProcessInfo, so psapi is called. */
int _windowsRss() {
  final p = ffi.DynamicLibrary.open('msvcrt.dll')
      .lookupFunction<
          ffi.Pointer<ffi.Void> Function(ffi.IntPtr),
          ffi.Pointer<ffi.Void> Function(int)>('malloc')(
          ffi.sizeOf<_ProcessMemoryCounters>())
      .cast<_ProcessMemoryCounters>();
  final free = ffi.DynamicLibrary.open('msvcrt.dll').lookupFunction<
      ffi.Void Function(ffi.Pointer<ffi.Void>),
      void Function(ffi.Pointer<ffi.Void>)>('free');
  final getCurrentProcess = ffi.DynamicLibrary.open('Kernel32.dll')
      .lookupFunction<ffi.Pointer<ffi.Void> Function(),
          ffi.Pointer<ffi.Void> Function()>('GetCurrentProcess');
  var getInfo = ffi.DynamicLibrary.open('Psapi.dll').lookupFunction<
      ffi.Int32 Function(ffi.Pointer<ffi.Void>,
          ffi.Pointer<_ProcessMemoryCounters>, ffi.Uint32),
      int Function(ffi.Pointer<ffi.Void>, ffi.Pointer<_ProcessMemoryCounters>,
          int)>('GetProcessMemoryInfo');
  p.ref.cb = ffi.sizeOf<_ProcessMemoryCounters>();
  var rss = 0;
  if (getInfo(getCurrentProcess(), p, p.ref.cb) != 0) {
    rss = p.ref.workingSetSize;
  }
  free(p.cast());
  return rss;
}

/* Resident memory of this process, in bytes, 0 when unknown. */
int _processRss() {
  try {
    if (Platform.isWindows) {
      return _windowsRss();
    }
    if (Platform.isLinux || Platform.isAndroid) {
      final statm = File('/proc/self/statm').readAsStringSync().split(' ');
      if (statm.length > 1) return int.parse(statm[1]) * 4096;
    }
  } catch (_) {
    /* this platform does not expose its memory */
  }
  return 0;
}

class _StatusBarState extends State<StatusBar> with WidgetsBindingObserver {
  Timer? _timer;
  int _rss = 0;
  int _free = -1;
  int _workers = 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
    _arm();
  }

  /* the bar reads the memory every 5 seconds: the measurement stays
     light and a window unfocused but visible keeps its count, the
     observer reports the same states on Windows, macOS, Linux and
     Android */
  void _arm() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _refresh());
  }

  /* minimized stops everything, the return refreshes at once: the
     numbers jump back to life instead of waiting the next tick */
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final asleep = state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused;
    if (asleep) {
      _timer?.cancel();
      _timer = null;
    } else {
      _refresh();
      _arm();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  void _refresh() {
    var rss = 0;
    var workers = 1 + AppWorkers.spawned;
    rss = _processRss();
    final memory = systemMemory();
    final free = memory == null ? -1 : memory.availableBytes;
    if (!mounted) return;
    if (rss == _rss && workers == _workers && free == _free) return;
    setState(() {
      _rss = rss;
      _free = free;
      _workers = workers;
    });
  }

  @override
  Widget build(BuildContext context) {
    final small =
        Theme.of(context).textTheme.bodySmall?.color ?? const Color(0xff495057);
    /* the labels of the bar live in the glossary, like the screens;
       the free memory of the machine joins the resident memory of
       the process ( lot 140 ): the user reads at a glance how much
       the machine still breathes; the total comes from the shared
       memory controller when the scope is there */
    final t = widget.translator;
    final total = AppScope.maybeOf(context)?.memory.memory?.totalBytes ??
        systemMemory()?.totalBytes ??
        0;
    final text = _rss > 0
        ? '${t('stat-ram')} : ${(_rss / 1048576).toStringAsFixed(0)} Mo${_free >= 0 ? ' · ${t('stat-ram-libre')} : ${memoryLabel(_free)} / ${memoryLabel(total)}' : ''} · ${t('stat-workers')} : $_workers'
        : '${t('stat-workers')} : $_workers';
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
          border: Border(
              top: BorderSide(color: Theme.of(context).dividerColor))),
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
      /* the text repaints alone when the counters move ( lot 147 ):
         the rest of the window keeps its own layer */
      child: RepaintBoundary(
          child: Text(text,
              style: TextStyle(fontSize: kFsCaption, color: small),
              textAlign: TextAlign.left)),
    );
  }
}
/* The guard of the window ( lot 184 ): the close button asks while
   the PDF organiser holds unsaved changes ( save the annotated
   export, close without saving, or stay ), a clean close drops the
   session file */
class _WindowCloseGuard extends WindowListener {
  _WindowCloseGuard(this._navigatorKey);
  final GlobalKey<NavigatorState> _navigatorKey;

  @override
  Future<void> onWindowClose() async {
    if (pdfPagesDirty.value) {
      final ctx = _navigatorKey.currentContext;
      if (ctx != null) {
        String lang = 'fr';
        try {
          final prefs = await SharedPreferences.getInstance();
          lang = prefs.getString('langue') ?? 'fr';
        } catch (_) {}
        final translator = Translator(lang);
        final choice = await showDialog<String>(
            context: ctx,
            builder: (dialog) => AlertDialog(
                  title: Text(translator('pdf-pages-quitter-titre')),
                  content: Text(translator('pdf-pages-quitter-corps')),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.of(dialog).pop('cancel'),
                        child: Text(translator('annuler'))),
                    TextButton(
                        onPressed: () => Navigator.of(dialog).pop('discard'),
                        child:
                            Text(translator('pdf-pages-sans-enregistrer'))),
                    FilledButton(
                        onPressed: () => Navigator.of(dialog).pop('save'),
                        child: Text(translator('enregistrer'))),
                  ],
                ));
        if (choice == 'save') {
          final c = Completer<bool>();
          pdfSaveCompleter = c;
          pdfPagesSaveRequest.value++;
          final ok = await c.future
              .timeout(const Duration(minutes: 2), onTimeout: () => false);
          pdfSaveCompleter = null;
          /* the export failed or was cancelled: the window stays */
          if (!ok) return;
          await clearPdfSession();
        } else if (choice == 'discard') {
          /* the session file stays: the unsaved work comes back at
             the next start, nothing is lost */
        } else {
          return;
        }
      }
    } else {
      /* nothing unsaved: the session file has no reason to stay */
      await clearPdfSession();
    }
    await windowManager.destroy();
  }
}
