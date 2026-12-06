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
}
