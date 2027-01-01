/* Lestang Outils, cross-platform application: the card registry, light or
   dark theme, language of choice, card order of choice.
   Flutter + embedded SQLite.
   The root widget, side panel and status bar live in part files that
   share this library: their private state uses the startup globals of this
   entry point. The Flutter main stays here and every internal type remains
   encapsulated.
   */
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
import 'package:lestang_outils/core/favicon_smoke.dart';
import 'package:lestang_outils/core/favicon_trace.dart';
import 'package:lestang_outils/core/launch_modes.dart';
import 'package:lestang_outils/core/net_gate/net_gate.dart' show runNetWorker;
import 'package:lestang_outils/core/database.dart' as db;
import 'package:lestang_outils/core/frame_time.dart' show frameTimes;
import 'package:lestang_outils/core/memory.dart';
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
import 'package:lestang_outils/render_worker/pdf_render_client.dart'
    show runPdfNativeRawProductionProbe;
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
import 'package:lestang_outils/pdf_editor/ocr/ocr_production_ab_probe.dart'
    show ocrProductionAbWanted, ocrProductionAbWordsWanted,
        runOcrProductionAb, runOcrProductionAbWords;
import 'package:lestang_outils/features/pdf_default/pdf_default.dart';
import 'package:lestang_outils/features/app_integrity/app_integrity.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/numerals.dart' show kLatinFont, kFontFallback;
import 'package:lestang_outils/features/taskbar/taskbar_install.dart';
import 'package:lestang_outils/features/tools/info.dart';
import 'package:lestang_outils/features/tools/image_convert.dart';
import 'package:lestang_outils/features/tools/pdf.dart';
import 'package:lestang_outils/pdf_editor/screen.dart'
    show PdfEditorScreen;
import 'package:lestang_outils/shared/palette_editor.dart'
    show Palette, editorPalette, kEditorAccentSeed;
import 'package:lestang_outils/shared/palette_tools.dart'
    show toolsPalette, kToolsAccentSeed;
import 'package:lestang_outils/shared/dialogs/dialog_theme.dart';
import 'package:lestang_outils/shared/dialogs/dialogs.dart' show showSharedConfirm, showSharedConfirm3;
import 'package:lestang_outils/features/tools/settings.dart';
import 'package:lestang_outils/features/tools/sources_box.dart';
import 'package:lestang_outils/features/tools/home.dart' show HomeScreen;
import 'package:lestang_outils/core/workers.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/shared/side_panel.dart';

part 'main_app.dart';
part 'main_side_panel.dart';
part 'main_status_bar.dart';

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

  /* Lot 613: production A/B is a separate boot-time diagnostic. The words
     route is checked first so it can never be confused with the benchmark. */
  if (ocrProductionAbWordsWanted(args, Platform.environment)) {
    await runOcrProductionAbWords();
    return;
  }
  if (ocrProductionAbWanted(args, Platform.environment)) {
    await runOcrProductionAb();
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

  /* Lot 645: exercise the real production raw client, its confined
     native worker and its shared tiles without opening a window. */
  if (Platform.isWindows &&
      args.contains('--portable-pdf-production-probe')) {
    exit(await runPdfNativeRawProductionProbe());
  }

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

