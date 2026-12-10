/* Lot 256: the contract of the view package. The ribbon and the
   backstage call these methods, the screen implements them against
   the workers, the files and the platform: the view never touches
   a file handle, a worker or a registry key itself. */
// SPDX-License-Identifier: MIT.

/// Every action the ribbon and the backstage can trigger. One
/// interface, grouped by intent: the backstage ( open, save,
/// share ), the tabs ( insert, comment, protect, organize, convert,
/// format ) and the shell ( the toolbox window ).
abstract interface class PdfEditorActions {
  /// Opens the file picker of the platform.
  Future<void> open();

  /// Opens [path] through the sandboxed worker ( a blank document
  /// travels this road too ).
  Future<void> openPath(String path);

  /// Drops [path] from the recent documents ( lot 346: a file that
  /// left the disk walks out of the list, the removal persists the
  /// same way the remember writes ).
  void forgetRecent(String path);

  /// Saves the document: the annotated copy when marks exist, the
  /// original bytes otherwise. The destination is always asked, the
  /// app never writes over the file it reads.
  Future<void> save();

  /// Same destination dialog as [save] ( the "write over the
  /// original" path stays out until the editor owns a session ).
  Future<void> saveAs();

  /// Shares the document: the share sheet on Android, the save
  /// dialog everywhere else ( the copy carries the annotations ).
  Future<void> share();

  /// Prints the pages of the current tab.
  Future<void> printDocument();

  /// Writes the compressed copy ( the optimize entry of the
  /// backstage ).
  Future<void> optimize();

  /// Asks Windows to register the app as the default PDF viewer.
  Future<void> makeDefault();

  /// Opens the toolbox ( a second window on the desktop, the home
  /// page of the app on Android ).
  Future<void> openToolbox();

  /// Closes the current tab.
  Future<void> closeDocument();

  /// Selects every page, or none when every page is selected.
  void toggleSelectAll();

  /// Toggles one tile of the page selection ( the long press of a
  /// thumbnail of the rail ).
  void togglePageSelect(int page);

  /// Lot 302: the plain tap of a thumbnail tile selects the page:
  /// the tile walks on stage and the ribbon answers it ( the copy,
  /// the cut, the delete, the rotation of a single page, the walk
  /// of Foxit and PDF-XChange ). The Ctrl tap keeps its own door,
  /// the multi-selection of lot 300.
  void selectPageTile(int page);

  /// Lot 300: moves a page after the drag of its thumbnail tile:
  /// the page [from] lands before page [to] ( or past the end ).
  void movePage(int from, int to);

  /// Inserts a blank page after the last selected tile.
  Future<void> insertBlank();

  /// Inserts the pages of another PDF.
  Future<void> insertPdf();

  /// Opens or closes the search bar.
  void toggleSearch();

  /// Opens or closes the outline panel.
  void toggleOutline();

  /// Cycles the view modes ( grid, continuous, double ).
  void cycleViewMode();

  /// Opens or closes the thumbnail rail.
  void toggleRail();

  /// Shows the detailed history of the run.
  void showHistory();

  /// Shows the trust panel of the document.
  void showDocInfo();

  /// Shows the diagnostics of the app.
  void showDiagnostics();

  /// Writes the original bytes.
  Future<void> exportOriginal();

  /// Writes the annotated copy.
  Future<void> exportAnnotated();

  /// Writes the compressed copy.
  Future<void> exportCompressed();

  /// Writes the PDF/A-2b archive.
  Future<void> exportPdfa();

  /// Writes the JPEG series.
  Future<void> exportJpeg();

  /// Walks one annotation back.
  void undoMark();

  /// Walks one annotation forward.
  void redoMark();

  /// Sets the DPI of the raster exports.
  void setDpi(int dpi);

  /// Sets the JPEG quality of the raster exports.
  void setQuality(int quality);

  /// Lot 295: the author the new annotations carry ( the /T of
  /// ISO 32000-1 ): the field of the General section reads it.
  String get authorName;

  /// Lot 295: the field of the General section sets the author,
  /// the marks of every open document wear it.
  void setAuthor(String name);

  /// Runs a ribbon command by its stable mockup id ( 'b_rotateL',
  /// 'tool:rect' ... ): the commands the editor owns answer their
  /// feature, the others are logged in design-debug.log ( debug
  /// runs alone ) so a maquette button is never a silent dead tap.
  void runCommand(String command);

  /// Minimizes the window ( desktop only, no-op on Android ).
  void minimizeWindow();

  /// Maximizes or restores the window ( desktop only ).
  void maximizeOrRestoreWindow();

  /// Closes the window ( desktop only, the close guard of the
  /// shell answers first on unsaved changes ).
  void closeWindow();

  /// Sets the zoom of the stage in percent ( 25..400 ), the slider
  /// of the status bar walks this road.
  void setZoomPercent(double percent);

  /// Walks the zoom by [deltaPercent] points ( the zoom buttons of
  /// the status bar walk this road ).
  void zoomDelta(double deltaPercent);

  /// Jumps to [page] ( 1-based ) of the current document.
  void goToPage(int page);

  /// Walks [delta] pages ( the arrows of the status bar ).
  void stepPage(int delta);

  /// Sets the layout mode: 0 single page, 1 two pages, 2
  /// continuous ( the layout switch of the status bar ).
  void setLayoutMode(int mode);

  /// Fits the page width to the stage ( status bar ).
  void fitWidth();

  /// Fits the whole page to the stage ( status bar ).
  void fitHeight();

  /// Cycles the theme of the app ( light, dark, system ): the
  /// theme button of the title bar.
  void toggleTheme();

  /// Sets the interface language ( fr, en, zh-Hans ... ): the
  /// language segment of the title bar.
  void setInterfaceLang(String lang);
}
