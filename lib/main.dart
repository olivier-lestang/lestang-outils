/* Lestang Outils, cross-platform application: the card registry, light or
   dark theme, language of choice, card order of choice.
   Flutter + embedded SQLite.  */
import 'package:local_notifier/local_notifier.dart';
import 'dart:async';
import 'dart:io' show exit, Platform;
import 'dart:ui' show AppExitResponse;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lestang_outils/core/window_setup/window_setup.dart'
    show prepareAppWindow;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/legacy.dart';

import 'package:lestang_outils/core/app_scope.dart';
import 'package:lestang_outils/core/card_registry.dart';
import 'package:lestang_outils/core/desktop_shortcuts.dart';
import 'package:lestang_outils/core/favicon_smoke.dart';
import 'package:lestang_outils/core/favicon_trace.dart';
import 'package:lestang_outils/core/launch_modes.dart';
import 'package:lestang_outils/core/net_gate/net_gate.dart' show runNetWorker;
import 'package:lestang_outils/core/database.dart' as db;
import 'package:lestang_outils/core/frame_time.dart' show frameTimes;
import 'package:lestang_outils/core/memory.dart';
import 'package:lestang_outils/shared/cards_icons.dart';
import 'package:lestang_outils/shared/panel_icons.dart';
import 'package:lestang_outils/core/pdf_default.dart';
import 'package:lestang_outils/core/pdf_session.dart';
import 'package:lestang_outils/core/prefs_migration.dart';
import 'package:lestang_outils/core/prefs_union.dart';
import 'package:lestang_outils/core/security_log.dart' show securityLog;
import 'package:lestang_outils/core/design_log.dart' show designDebugLog;
import 'package:lestang_outils/core/window_spawn/window_spawn.dart'
    show WindowFadeIn, canSpawnDetachedProcess, ensureEditorLauncherBundle,
        spawnEditorWindow, spawnToolsWindow;
import 'package:lestang_outils/render_worker/pdf_worker_main.dart';
import 'package:lestang_outils/core/os_sandbox/image_worker_main.dart'
    show runImageWorker;
import 'package:lestang_outils/core/os_sandbox/image_worker_protocol.dart'
    show kImageWorkerArg;
import 'package:lestang_outils/pdf_editor/ocr/ocr_worker_main.dart'
    show runOcrWorker;
import 'package:lestang_outils/pdf_editor/ocr/ocr_probe.dart'
    show ocrProbeWanted, runOcrProbe;
import 'package:lestang_outils/pdf_editor/ocr/ocr_compare_probe.dart'
    show ocrCompareWanted, runOcrCompare;
import 'package:lestang_outils/pdf_editor/ocr/ocr_bench_probe.dart'
    show ocrBenchWanted, runOcrBench;
import 'package:lestang_outils/features/pdf_default/pdf_default.dart';
import 'package:lestang_outils/features/app_integrity/app_integrity.dart';
import 'package:lestang_outils/features/conjugation/conjugation_icons.dart';import 'package:lestang_outils/features/conjugation/conjugation_screen.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/numerals.dart' show kLatinFont, kFontFallback;
import 'package:lestang_outils/features/maps/geo_maps.dart' show MapScreen, mapsUnloadLabels;
import 'package:lestang_outils/features/maps/tile_store.dart' show tileStore;
import 'package:lestang_outils/features/taskbar/taskbar_install.dart';
import 'package:lestang_outils/features/tools/info.dart';
import 'package:lestang_outils/features/tools/password.dart';
import 'package:lestang_outils/features/tools/image_convert.dart';
import 'package:lestang_outils/features/tools/qr.dart';
import 'package:lestang_outils/features/tools/pdf.dart';
import 'package:lestang_outils/pdf_editor/screen.dart'
    show PdfEditorScreen;
import 'package:lestang_outils/shared/palette_editor.dart'
    show Palette, editorPalette, kEditorAccentSeed;
import 'package:lestang_outils/shared/palette_tools.dart'
    show toolsPalette, kToolsAccentSeed;
import 'package:lestang_outils/shared/dialogs/dialog_theme.dart';
import 'package:lestang_outils/shared/dialogs/dialogs.dart' show showSharedConfirm, showSharedConfirm3;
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
import 'package:lestang_outils/shared/side_panel.dart';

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

  /* lot 338b: the confined OCR worker, the same executable
     relaunched with --ocr-worker, the pinned PP-OCRv6 models and
     the onnxruntime run inside the OS sandbox and the UI process
     keeps its memory flat */
  if (args.contains(kImageWorkerArg)) {
    await runImageWorker(args);
    return;
  }

  if (args.contains('--ocr-worker')) {
    await runOcrWorker(args);
    return;
  }

  if (args.contains('--pdf-worker')) {
    await runPdfWorker(args);
    return;
  }

  /* Lot 613: real-page CPU FP32/GPU FP16 measurement, still a
     boot-time diagnostic and never a production model selection. */
  if (ocrBenchWanted(args, Platform.environment)) {
    await runOcrBench();
    return;
  }

  /* The colour/gray comparison is a boot-time diagnostic too: it
     renders without opening the window and ends after its JSONL and
     the new PDF variants are written. */
  if (ocrCompareWanted(args, Platform.environment)) {
    await runOcrCompare();
    return;
  }

  /* lot 476: the probe of the OCR, the harness of the measures: it
     renders the pages of its environment, asks the real models of a
     confined worker, reads the text layer of the same pages, appends
     its JSONL and ends the process. The window never opens, no click
     ever decides of a measure */
  if (ocrProbeWanted(args, Platform.environment)) {
    await runOcrProbe();
    return;
  }

  WidgetsFlutterBinding.ensureInitialized();

  /* lot 270: the favicon trace of the debug runs, the smoke of
     the lot 269 says which icons fail, the trace says where the
     walk dies, the release ignores the argument */
  if (kDebugMode && args.contains(kFaviconTraceArg)) {
    exit(await runFaviconTrace());
  }

  /* lot 269: the favicon smoke of the debug runs, the exe walks
     the hundred most visited sites and design-debug.log says
     which icons answered, the release ignores the argument */
  if (kDebugMode && args.contains(kFaviconSmokeArg)) {
    exit(await runFaviconSmoke());
  }

  /* lot 267: the two windows of the app share one file, each
     process kept its own snapshot and every write rewrote the
     WHOLE file from it ( the lot 213 ): a shortcut posed by the
     tools died at the next flush of the editor. The union store
     replaces the windows file store before the first read: every
     write reads the disk again and carries the keys of the other
     process, the file is the single truth */
  installUnionPrefsStore();

  /* lot 264: the lot 214 dressed the exe with its own name, the
     folder of the preferences moved with the identity and the
     data of the old folder stayed behind. The keys the new
     folder misses walk over here, before the first card reads
     the store ( the tools process finds nothing left to
     move, the walk only carries what the new store lacks ) */
  await migrateLegacyPrefs(await SharedPreferences.getInstance());

  /* The files the system hands over ( lot 178 ): Windows passes
     the path of a double clicked PDF on the command line, the
     second run leaves its file to the first one and exits, the
     first run holds the lock and watches the requests */
  /* lot 193: --pdf-editor still names the editor window.
     lot 213: the roles flip, the PDF editor is the main app on
     Windows, macOS, Linux and Android ( the default launch ), the
     tools runs with --tools; the web keeps its own rule and
     iOS shows the editor alone.
     lot 214: the binary is LestangPdfEditor on the desktop, the
     editor shows "Lestang - Éditeur de PDF" / "Lestang - PDF
     Editor", the tools becomes the tools ("Lestang - Outils" /
     "Lestang - Tools").
     lot 197: a window detached from a tab drag ( --new-window )
     never joins any hand over */
  final editorMode = editorModeOf(args,
      isWeb: kIsWeb, isIOS: !kIsWeb && Platform.isIOS);
  final toolsMode = !kIsWeb && toolsModeOf(args);
  final newWindow = newWindowModeOf(args);
  final handOver = PdfHandOver();
  if (!kIsWeb && Platform.isWindows) {
    final arg = pdfFromArguments(args);
    if (newWindow) {
      /* lot 197: a window detached from a tab drag is a process of
         its own: no hand over, no session restore, its file only */
      pdfSessionRestoreEnabled.value = false;
      if (arg != null) pdfHandOver.value = arg;
    } else if (!toolsMode) {
      /* lot 213: the editor is the main app, it owns the default
         channel: a second launch hands its file over and exits */
      if (handOver.claim()) {
        handOver.watch((path) async {
          if (path.isNotEmpty) pdfHandOver.value = path;
          /* the request brings the window back: a second run
             never stays buried in the task bar */
          try {
            await windowManager.show();
            await windowManager.focus();
          } catch (_) {
            /* the window manager stays silent: the file still
               opens */
          }
        });
        if (arg != null) pdfHandOver.value = arg;
        /* lot 193: the first run writes the two desktop shortcuts
           ( the editor and the tools, lot 213 ) */
        unawaited(ensureDesktopShortcuts(Platform.resolvedExecutable));
        /* lot 262: the menu of the taskbar hangs on the icon of
           the editor ( the runner answers the channel, lot 263 ),
           the recent files of the reader and the labels of the
           display language build it, the call never blocks */
        unawaited(installTaskbarMenuFromPrefs());
      } else {
        handOver.handOver(arg ?? '');
        exit(0);
      }
    } else {
      /* lot 213: the tools window ( --tools ) owns a channel of
         its own, a second --tools launch focuses it and exits */
      final toolsHandOver = PdfHandOver('-tools');
      if (toolsHandOver.claim()) {
        toolsHandOver.watch((path) async {
          /* lot 281: the payload of the tools channel carries the
             card request of a taskbar entry or nothing at all */
          final card = cardOfHandOverPayload(path);
          if (card != null) {
            cardRequest.value = card;
          } else if (path.isNotEmpty) {
            pdfHandOver.value = path;
          }
          try {
            await windowManager.show();
            await windowManager.focus();
          } catch (_) {
            /* the window manager stays silent: the window still
               comes back */
          }
        });
        if (arg != null) pdfHandOver.value = arg;
        /* lot 262: the tools window hangs the same menu under
           its own AppUserModel ID, the entries that carry the
           --tools line already sit inside this role */
        unawaited(installTaskbarMenuFromPrefs());
        /* lot 281: the taskbar menu asks for a card at the launch
           ( --card <id> ), the shell walks to it once up */
        final card = toolsCardOf(args);
        if (card != null) cardRequest.value = card;
      } else {
        /* lot 281: a taskbar entry while the tools runs hands
           its card over, the running window walks to it */
        final card = toolsCardOf(args);
        toolsHandOver.handOver(
            arg ?? (card != null ? cardHandOverPayload(card) : ''));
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

  /* lot 213: on macOS the editor is the main app, its launcher
     bundle is provisioned at the first start ( the Dock groups by
     bundle, the red editor icon needs its own bundle from the
     boot, not only at the first editor spawn ); lot 214 renames
     the bundle and provisions the tools one at the first spawn
     of the tools role */
  if (!kIsWeb && Platform.isMacOS && editorMode) {
    unawaited(ensureEditorLauncherBundle(Platform.resolvedExecutable));
  }

  if (!kIsWeb &&
      (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    await windowManager.ensureInitialized();
    /* lot 184: the window asks before it closes while the organiser
       holds unsaved changes */
    await windowManager.setPreventClose(true);
    windowManager.addListener(_WindowCloseGuard(_navigatorKey));
    /* lot 284: the editor window is frameless, the title bar of the
       editor ( logo, quick access row, window controls ) draws the
       frame itself and steers the window; the tools keeps the
       native frame */
    if (editorMode) {
      await windowManager.setTitleBarStyle(TitleBarStyle.hidden);
    }
    /* lot 215: the title of the window follows the language of the
       interface: the explicit choice of the settings wins, a system
       without a choice reads its own locale ( systemLanguage, the
       same rule the screens read, the title never disagrees with
       the interface ) */
    String bootLang = systemLanguage();
    try {
      bootLang =
          (await SharedPreferences.getInstance()).getString('langue') ??
              systemLanguage();
    } catch (_) {}
    /* lot 199: the shape of the window ( the size rule, the minimum,
       the centered place ) lives in the shared window setup module,
       the main window and the standalone editor windows read the
       same rule */
    await prepareAppWindow(
        title: editorMode ? pdfEditorTitle(bootLang) : toolsTitle(bootLang));
  }
  /* lot 364: the native toast of the server come back asks its
     notifier once at the start, the unpackaged app of Windows
     needs its shortcut for the identity ( shortcutPolicy ), a
     platform that refuses answers the log alone, the app walks
     on */
  try {
    await localNotifier.setup(
        appName: 'Lestang Outils',
        shortcutPolicy: ShortcutPolicy.requireCreate);
  } catch (_) {}
  /* the logo of the home screen is preloaded into the asset cache
     before the first frame ( lot 147 ): the home screen shows it at
     once instead of waiting for the first read of the bundle */
  try {
    await rootBundle.load('assets/icon/app-icon.svg');
  } catch (_) {
    /* the asset stays cold, the home screen loads it on its own */
  }
  /* lot 451: the image cache keeps 64 MB of decoded bitmaps ( the
     framework default is 100 MB ): at 370 % one page of the viewer
     decodes to ~40 MB in the UI isolate, the bitmaps of the old
     zooms must not pile beside the new one in a debug window */
  if (!kIsWeb) {
    PaintingBinding.instance.imageCache.maximumSizeBytes =
        64 * 1024 * 1024;
    /* lot 452: the design log reads the cap at startup */
    designDebugLog('image cache capped at '
        '${PaintingBinding.instance.imageCache.maximumSizeBytes} bytes');
  }
  runApp(LestangOutilsApp(pdfEditor: editorMode));

  /* lot 192: the integrity of the binary is checked at the start,
     an alert is logged and shown when the signature or the hash no
     longer matches the pinned build. Lot 346: a debug run carries
     no Authenticode signature and no pinned hash, the check can
     only fail there, the red band never walks into a debug window */
  if (!kIsWeb && !kDebugMode) unawaited(_checkIntegrityAtStartup());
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
    /* lot 218: the security log keeps the readable twin of the
       event log, the release writes it too */
    securityLog('integrity alert: signature=${verdict.signatureOk} '
        'hash=${verdict.hashOk} ${verdict.detail}');
    final ctx = _navigatorKey.currentContext;
    if (ctx == null) return;
    /* lot 215: the dialog reads the language rule of the boot, the
       explicit choice of the settings, else the system language,
       whose unknown locales answer English */
    String lang = systemLanguage();
    try {
      final prefs = await SharedPreferences.getInstance();
      lang = prefs.getString('langue') ?? systemLanguage();
    } catch (_) {}
    final translator = Translator(lang);
    final quit = await showSharedConfirm(
      ctx,
      translator,
      title: translator('pdf-integrity-title'),
      message: translator('pdf-integrity-alert'),
      confirm: translator('pdf-integrity-quit'),
      cancel: translator('pdf-integrity-continue'),
      barrierDismissible: false,
    );
    if (quit == true) exit(0);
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

/* the default background the site paints behind the cards ( lot 260,
   the body::after layer of styles.css ): the site keeps one
   background only, the deep gradient #0b1026 -> #1a1442 -> #07222b
   the dark theme takes back verbatim; the light theme keeps its pale
   register, the neutral blue the light glass of the site renders
   over a light wallpaper ( white at 62 % over ≈ #cdddec gives the
   #ecf2f8 eyedropped on the site's generator ) */
const _bgLight = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xffdde7f3), Color(0xffcdddec), Color(0xffb9cbe2)]);
const _bgDark = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xff0b1026), Color(0xff1a1442), Color(0xff07222b)]);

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
              tooltip: translator('home'),
              icon: const Icon(Icons.home_outlined),
              onPressed: onHome),
      ],
    );

/* lot 281: the card a taskbar entry or a second run asks for: the
   tools shell listens and walks the panel to the card, the
   request carries the key of the card registry */
final ValueNotifier<String?> cardRequest = ValueNotifier<String?>(null);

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
  /* lot 284: the title bar of the editor steers the language and
     the theme from the window itself: the choice is persisted here
     and the whole app rebuilds in it ( same road as the settings ) */
  Future<void> _changeLanguage(String l) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('langue', l);
    if (mounted) setState(() => _language = l);
  }

  /* Lot 425: the two vocabularies of the theme meet here. The
     settings screen speaks the words of the preferences ( clair,
     sombre, systeme ), the editor speaks the words of the theme (
     light, dark, system ) and used to write them in the file: the
     reader looked for clair and sombre, found neither, and the
     window stayed on the theme of the system whatever the button
     said. One mode now reads BOTH, the file keeps the words of the
     preferences, and the whole app rebuilds in it. */
  Future<void> _changeThemeMode(String mode) async {
    final saved = mode == 'light' || mode == 'clair'
        ? 'clair'
        : mode == 'dark' || mode == 'sombre'
            ? 'sombre'
            : 'systeme';
    final theme = saved == 'clair'
        ? AppThemeMode.light
        : saved == 'sombre'
            ? AppThemeMode.dark
            : AppThemeMode.system;
    final p = await SharedPreferences.getInstance();
    await p.setString('theme', saved);
    if (!mounted) return;
    setState(() => _theme = theme);
  }

  /* Lot 425: the mode the editor window was built with, its theme
     button walks to the next one. */
  String _modeOf(AppThemeMode t) => t == AppThemeMode.light
      ? 'light'
      : t == AppThemeMode.dark
          ? 'dark'
          : 'system';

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
  /* lot 213: this window is the editor ( the main app ) or the
     tools; on Android the shortcut of the editor swaps between
     the two inside this window */
  bool _editor = false;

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
  late final ThemeData _lightTheme =
      _buildTheme(Brightness.light, palette: toolsPalette(false));
  late final ThemeData _darkTheme =
      _buildTheme(Brightness.dark, palette: toolsPalette(true));
  /* lot 366: the Material theme of the editor window sits beside its
     two sisters, built once too. The State lives above the
     MaterialApp, the Theme.of the old road answered the fallback
     brightness ( always light ): the editor read its Material
     colors in light even when the app walked dark. The build now
     hands the truth of the mode down and the seat picks its theme. */
  late final ThemeData _editorLightTheme = _buildTheme(Brightness.light,
      seed: kEditorAccentSeed, palette: editorPalette(false));
  late final ThemeData _editorDarkTheme = _buildTheme(Brightness.dark,
      seed: kEditorAccentSeed, palette: editorPalette(true));

  /* Lot 367: each window walks its own palette ( the tools blue,
     the editor red ), the seed of the ColorScheme walks the role too. */
  ThemeData _buildTheme(Brightness brightness,
      {int seed = kToolsAccentSeed, required Palette palette}) {
    /* Lot 365: the dialog template of the mockup, the boxes of the
       two windows read these slots. The accent of the buttons walks
       the seed of the window ( the red of the editor role, the blue
       of the tools ), the chrome, the text and the corners walk the
       palette of the window. */
    final dark = brightness == Brightness.dark;
    return ThemeData(
        useMaterial3: true,
        colorScheme:
            ColorScheme.fromSeed(seedColor: Color(seed), brightness: brightness),
        fontFamily: kLatinFont,
        fontFamilyFallback: kFontFallback,
        dialogTheme: sharedDialogTheme(dark, palette),
        snackBarTheme: sharedSnackTheme(),
        bottomSheetTheme: sharedSheetTheme(palette),
        textButtonTheme: sharedTextButtonTheme(dark, palette),
        filledButtonTheme: sharedFilledButtonTheme());
  }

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
      (key == 'france' || key == 'european-union' || key == 'world') ? key : null;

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
    if (key != 'world') tileStore.trim();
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
    if (!_editor && canSpawnDetachedProcess() && !_spawnEditorBroken) {
      pdfHandOver.value = null;
      unawaited(_openEditorWindow(path));
      return;
    }
    final i = cardKeys.indexOf('pdf-pages');
    if (i >= 0 && _page != i) _selectPage(i);
  }

  /* lot 281: a taskbar entry or a second run asks for a card: the
     request carries the key of the registry, the panel walks to
     it. The editor window ignores it: its menu entries launch the
     editor alone. */
  void _takeCardRequest() {
    final card = cardRequest.value;
    if (card == null || _editor) return;
    final i = cardKeys.indexOf(card);
    if (i >= 0) _selectPage(i);
  }

  /* lot 198: opens the standalone editor window ( --pdf-editor ), on
     [path] when the system hands a file over, without a file when the
     icon of the panel is clicked: the window then joins the editor
     hand over, a second click focuses the window already open */
  Future<void> _openEditorWindow(String? path) async {
    /* lot 213: on the mobile no child process exists, the editor
       opens inside this window ( the web keeps its in-app card ) */
    if (!kIsWeb && !canSpawnDetachedProcess()) {
      if (path != null) pdfHandOver.value = path;
      _setEditor(true);
      return;
    }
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
        content: Text(Translator(_language)('pdf-editor-open-failed'))));
  }

  /* lot 213, lot 214: the shortcut of the editor that opens the
     tools: on the desktop a detached tools window ( --tools, the
     blue identity of its own on macOS and Windows ), on Android
     the tools inside this window. The web and iOS never see it
     ( no tools window there ) */
  void _openTools() {
    if (!kIsWeb && canSpawnDetachedProcess()) {
      unawaited(spawnToolsWindow(Platform.resolvedExecutable));
    } else if (!kIsWeb) {
      _setEditor(false);
    }
  }

  /* lot 285: the editor draws its own frame ( lot 284 ), also when
     it opens inside this window ( the mobile, a spawn that failed ):
     the native title bar follows the role of the window, the
     tools keeps it */
  void _setEditor(bool editor) {
    setState(() => _editor = editor);
    if (kIsWeb ||
        !(Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      return;
    }
    unawaited(windowManager.setTitleBarStyle(
        editor ? TitleBarStyle.hidden : TitleBarStyle.normal));
  }

  /* the registry key of the page [i] */
  String _keyOf(int i) => cardKeys[i.clamp(0, cardKeys.length - 1)];

  /* lot 184: leaving the organiser with unsaved changes asks first */
  void _selectPage(int i) async {
    if (i == _page) return;
    /* lot 193: the editor window stays on the editor */
    if (_editor) return;
    /* lot 198: in the main app the editor card opens the standalone
       editor window, the tool on screen stays ( the weather stays
       the weather ); on the web and the mobile there is no child
       process, the organiser still opens inside the app */
    if (_keyOf(i) == 'pdf-pages' && canSpawnDetachedProcess() &&
        !_spawnEditorBroken) {
      unawaited(_openEditorWindow(null));
      return;
    }
    /* lot 213: on the mobile no child process exists, the editor
       card of the tools switches this window to the editor */
    if (!kIsWeb && !canSpawnDetachedProcess() && _keyOf(i) == 'pdf-pages') {
      _setEditor(true);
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
    final picked = await showSharedConfirm3(
      ctx,
      translator,
      title: translator('pdf-pages-quit-title'),
      message: translator('pdf-pages-quit-body'),
      labels: [
        translator('cancel'),
        translator('pdf-pages-without-saving'),
        translator('save'),
      ],
    );
    final choice = picked == 2
        ? 'save'
        : picked == 1
            ? 'discard'
            : picked == 0
                ? 'cancel'
                : null;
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
      case 'home':
        return translator('app-home');
      case 'hsk':
        return translator('app-hsk');
      case 'france':
        return translator('app-france');
      case 'european-union':
        return translator('app-union');
      case 'world':
        return translator('app-world');
      case 'pdf':
        return translator('app-pdf');
      case 'pdf-pages':
        return translator('app-pdf-pages');
      case 'qr':
        return translator('app-qr');
      case 'settings':
        return translator('parameters');
    }
    return translator(key == 'world' ? 'world' : key);
  }

  @override
  void initState() {
    super.initState();
    _editor = widget.pdfEditor;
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
    /* lot 193: the editor window opens on the organiser */
    if (_editor) {
      final i = cardKeys.indexOf('pdf-pages');
      if (i >= 0) _page = i;
    }
    /* the system may hand a PDF over ( lot 178 ): the root walks
           to the card of the organiser, the screen takes the path */
        pdfHandOver.addListener(_takePdfHandOver);
    /* lot 281: the taskbar menu ( or the hand over of a second
       run ) asks for a card, the panel walks to it */
    cardRequest.addListener(_takeCardRequest);
    _takeCardRequest();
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
    cardRequest.removeListener(_takeCardRequest);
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
      /* lot 213: the title follows the role of the window, the
         editor is the main app on the desktop and the mobile */
      title: _editor ? pdfEditorTitle(_language) : toolsTitle(_language),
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
      /* lot 294: the system text zoom applies to every text of the
         app by default ( Flutter scales all Text through the
         MediaQuery ); the builder only clamps it so a runaway
         accessibility zoom never breaks the chrome */
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
            textScaler: MediaQuery.textScalerOf(context)
                .clamp(maxScaleFactor: kMaxTextScale)),
        child: child!,
      ),
      home: AppScope(
        translator: translator,
        memory: _memoryCtl,
        /* lot 197: a freshly spawned editor window fades its content
           in instead of popping, the main window shows at once */
        child: WindowFadeIn(
        enabled: _editor,
        child: Scaffold(
        /* the editor window carries its own status bar with the RAM
           and the workers ( lot 293 ), the common one stays on the
           tools window */
        bottomNavigationBar: _editor ? null : StatusBar(translator),
        body: DecoratedBox(
          decoration: BoxDecoration(gradient: light ? _bgLight : _bgDark),
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            /* lot 193: the standalone editor window has no side panel;
               the side panel fills the height of the window and starts
               at the top left corner; the bar with the name of the
               selected tool starts on its right */
            if (!_editor) ...[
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
                wide: _navKey() == 'home',
              ),
              const VerticalDivider(width: 0),
            ],
            Expanded(
              child: Scaffold(
                backgroundColor: Colors.transparent,
                /* lot 198: the editor window shows no side panel.
                   lot 285: the v2 editor draws its own title bar
                   ( lot 284 ), the root app bar stays to the
                   tools, no double frame in the editor window;
                   the shortcut that opens the tools moved to the
                   title bar of the v2 editor ( hidden on the web
                   and on iOS, the two platforms without a tools
                   window ) */
                appBar: _editor
                    ? null
                    : gradientAppBar(_toolTitle(translator, _navKey()),
                        translator,
                        onHome: _page != 0 ? () => _selectPage(0) : null),
                body: Padding(
                  padding:
                      _editor ? EdgeInsets.zero : const EdgeInsets.all(14),
                  child: _currentPage(translator, light),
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

  Widget _currentPage(Translator translator, bool light) {
    if (_page >= cardKeys.length) _page = 0;
    /* lot 193: the editor window shows the organiser only */
    if (_editor) {
      /* lot 294: the editor window wears its own Material theme
         seeded with the accent red #D21339 of the mockup, the
         tools window keeps the blue of the site; lot 366: the
         mode walks in from the build, the seat answers the right
         brightness ( the Theme.of above the MaterialApp never
         knew it ) */
      return Theme(
        data: light ? _editorLightTheme : _editorDarkTheme,
        child: PdfEditorScreen(translator,
            onOpenTools:
                (!kIsWeb && !Platform.isIOS) ? _openTools : null,
            onLanguageChanged: _changeLanguage,
            onThemeModeChanged: _changeThemeMode,
            initialThemeMode: _modeOf(_theme)));
    }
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
      case 'home':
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
      case 'european-union':
      case 'world':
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
              tooltip: translator('fullscreen'),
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
      case 'weather':
        return WeatherScreen(translator);
      case 'pdf':
        return PdfScreen(translator);
      case 'pdf-pages':
        return PdfEditorScreen(translator,
            onOpenTools: _openTools,
            onLanguageChanged: _changeLanguage,
            onThemeModeChanged: _changeThemeMode,
            initialThemeMode: _modeOf(_theme));
      case 'search':
        return SearchScreen(translator);
      case 'shortcuts':
        return ShortcutsScreen(translator);
      case 'qr':
        return QrScreen(translator);
      case 'password':
        return PasswordScreen(translator);
      case 'image-convert':
        return ImageConvertScreen(translator);
      case 'settings':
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
      case 'info':
        return InfoScreen(translator);
      case 'licenses':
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
  /* lot 206vingtsixier: this callback raised the bordeaux button
     of the head of the panel ( the lot 206octier ), the button
     is gone with the ask of the run, the field stays wired so
     the door of the editor comes back with one line the day it
     is asked again */
  final VoidCallback onOpenEditor;
  /* the panel widens while the home screen shows ( lot 142 ) */
  final bool wide;

  Widget _sep() => const Divider(height: 1, indent: 16, endIndent: 12);

  /* lot 206vingtsixier: the dedicated button of the PDF editor (
     the lot 206octier ) is gone with the ask of the run: the
     panel keeps its categories alone, the editor stays reachable
     through the organiser card and through the pdf hand over of
     the system, the keys of the l10n stay for the organiser */
  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    Widget button(int index, Widget icon, String labelKey, String tooltipKey) =>
        SideButtonTemplate(
          selected: selected == index,
          icon: icon,
          label: translator(labelKey),
          tooltip: translator(tooltipKey),
          onTap: () => onSelect(index),
        );
    Widget conj(String language, int index) =>
        button(index, plainFlag(language), 'short-$language', 'conj-$language');
    /* the icon of one card of the registry */
    Widget iconOf(String key) => switch (key) {
          /* lot 171: the home button carries the logo of the
             application instead of the house of the first runs */
          'home' => SvgPicture.asset('assets/icon/app-icon.svg',
              height: 30, fit: BoxFit.contain),
          'hsk' => chinaFlag(),
          'france' => const CardIcon('france'),
          'european-union' => const CardIcon('europe'),
          'europe' => const CardIcon('europe'),
          'world' => const CardIcon('world'),
          'weather' => const Icon(Icons.wb_sunny),
          'pdf' => pdfIcon(),
          'pdf-pages' => const Icon(Icons.pages),
          'qr' => const Icon(Icons.qr_code_2),
          'search' => const Icon(Icons.search),
          'shortcuts' => const Icon(Icons.bookmarks),
          'password' => const Icon(Icons.key),
          'image-convert' => const Icon(Icons.image),
          'settings' => settingsIcon(),
          'info' => infoIcon(),
          'licenses' => const Icon(Icons.copyright_outlined),
          _ => const SizedBox.shrink(),
        };
    /* the short name and the tooltip of one card: the label of the
       panel and the full name of the tool differ for many cards */
    (String, String) labelsOf(String key) => switch (key) {
          /* lot 171: the home button carries the logo alone, its
             label stays empty; the short names of the tools read on
             the court-* keys of the glossary */
          'home' => ('', 'home'),
          'france' => ('france', 'app-france'),
          'european-union' => ('europe', 'app-union'),
          'world' => ('world', 'app-world'),
          'shortcuts' => ('bookmarks', 'shortcuts'),
          'pdf' => ('short-pdf', 'app-pdf'),
          'pdf-pages' => ('short-organizer', 'app-pdf-pages'),
          'qr' => ('short-qr', 'app-qr'),
          'settings' => ('parameters', 'parameters'),
          'info' => ('short-info', 'info'),
          'licenses' => ('licenses', 'app-licenses'),
          _ => (key, key),
        };
    /* lot 171: the layout of one category walks the template: the
       logo sits centred on its own row, the HSK lines up with the
       Roumaine of the conjugation ( a table of two columns ), the
       tools read Compres. de PDF then Organiseur on their two
       columns, the cards and the internet walk three by three */
    SideLayout layoutOf(String cat) => switch (cat) {
          'home' => SideLayout.one,
          'cat-hsk' || 'conjugation' || 'cat-tools' => SideLayout.two,
          _ => SideLayout.three,
        };

    /* the cards of one category, the membership of the registry */
    List<String> cardsOf(String cat) =>
        categoryCards[cat] ?? const <String>[];

    /* the visible categories in the order of the settings: a hidden
       one leaves the panel, a group without cards never shows, its
       buttons never leave the registry */
    final visible = categoryOrder
        .where((c) => !hiddenCategories.contains(c))
        .where((c) => cardsOf(c).isNotEmpty)
        .toList();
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
            /* lot 206vingtsixier: the bordeaux editor button of
               the lot 206octier is gone from the head of the
               panel ( the ask of the run ), the editor stays
               reachable through the organiser card and through
               the pdf hand over of the system */
            /* one category per group of the panel ( lot 171 ): the
               template draws the header, then the rows of its cards
               in the layout of the category; a separator between
               the groups, the home group goes without its header */
            for (var g = 0; g < visible.length; g++) ...[
              if (g > 0) _sep(),
              SideGroupTemplate(
                title: translator(visible[g]),
                showTitle: visible[g] != 'home',
                layout: layoutOf(visible[g]),
                children: [
                  for (final key in cardsOf(visible[g]))
                    key.startsWith('conj-')
                        ? conj(key.substring(5), cardKeys.indexOf(key))
                        : button(cardKeys.indexOf(key), iconOf(key),
                            labelsOf(key).$1, labelsOf(key).$2)
                ],
              ),
            ],
          ],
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

/* The resident memory of this process moved to core/memory.dart
   ( processRssBytes ), the editor status bar reads it too. */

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
    var workers = 1 + AppWorkers.spawned + AppWorkers.processes;
    rss = processRssBytes();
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
        ? '${t('stat-ram')} : ${(_rss / 1048576).toStringAsFixed(0)} Mo${_free >= 0 ? ' · ${t('stat-ram-free')} : ${memoryLabel(_free)} / ${memoryLabel(total)}' : ''} · ${t('stat-workers')} : $_workers'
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
        /* lot 215: the guard reads the language rule of the boot,
           the explicit choice of the settings, else the system
           language, whose unknown locales answer English */
        String lang = systemLanguage();
        try {
          final prefs = await SharedPreferences.getInstance();
          lang = prefs.getString('langue') ?? systemLanguage();
        } catch (_) {}
        final translator = Translator(lang);
        final picked = await showSharedConfirm3(
          ctx,
          translator,
          title: translator('pdf-pages-quit-title'),
          message: translator('pdf-pages-quit-body'),
          labels: [
            translator('cancel'),
            translator('pdf-pages-without-saving'),
            translator('save'),
          ],
        );
        final choice = picked == 2
            ? 'save'
            : picked == 1
                ? 'discard'
                : picked == 0
                    ? 'cancel'
                    : null;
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
