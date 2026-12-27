part of 'main.dart';

/* Module: The root application widget, its state and the card router.
   This part shares the application library so its private state and
   startup globals remain encapsulated. */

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

  /* the caches of the idle screens go back to the machine, the
     active screen alone keeps its decoded data: the revisited
     screens decode again, a fraction of a second each time */
  void _trimIdleCaches() {
    db.trimCaches();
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
      case 'pdf':
        return translator('app-pdf');
      case 'pdf-pages':
        return translator('app-pdf-pages');
      case 'settings':
        return translator('parameters');
    }
    return translator(key);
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
