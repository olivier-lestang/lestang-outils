part of 'main.dart';

/* Module: The process status bar and the unsaved-change window close guard.
   This part shares the application library so its private state and
   startup globals remain encapsulated. */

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
