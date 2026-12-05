# Performance of Lestang Outils

How the app keeps its memory and its frames light, and how to check it.

## The heavy work already runs off the main isolate ( lot 2f )

- `core/database.dart` decodes the heavy map layers in a background
  isolate (`AppWorkers`, counted in the status bar) and caches the
  decoded layers with a bound.
- `core/workers.dart` counts the spawned isolates; the PDF compressor
  (`features/tools/pdf.dart`) builds its document in the same way.
- The screens are destroyed on navigation ( no `IndexedStack` ): the
  per-screen caches ( projected geometry, text painters ) leave with
  the `State`.

## The caches and the RAM ( lots 140-141, 147 )

- The status bar and the memory panel of the information screen read
  the free RAM through `core/memory.dart` ( `GlobalMemoryStatusEx` on
  Windows, `/proc/meminfo` on Linux, silent elsewhere ). The state is
  held by `MemoryController`, shared from the root by the `AppScope`
  inherited widget, never by a global.
- After an idle delay ( 30 min, 20 min under 4 GiB free, 10 min under
  1 GiB free ) the trim keeps only the active screen: `trimCaches`
  of the database, the map labels, the tiles, the HSK tables. Every
  navigation restarts the timer, hiding the window trims at once, and
  the machine under one free gigabyte loses its idle caches at once
  ( the watch runs every 5 s, also behind a minimized window on
  desktop; the frozen process of Android simply never wakes and the
  system reclaims by itself ).
- The PDF compressor keeps no blob after the compression: its inputs
  are local variables, the GC takes them.

## Profiling with DevTools ( lot 2d )

```
flutter run --profile -d <device>
# then open DevTools ( the URL printed by flutter ):
#   Performance tab  : frames, raster time, the RepaintBoundary of the
#                      status bar isolates its repaints ( lot 147 )
#   Memory tab       : heap snapshots, the caches above, the trim
#   Performance > "Rebuild" : the root build no longer recreates a
#                      ThemeData at every navigation ( cached once,
#                      lot 147 )
```

## Build and tests

- `flutter analyze --no-fatal-infos` ( style hints of the legacy files
  do not fail ), `flutter test`, and the GitHub Actions workflow
  `.github/workflows/ci.yml` runs both on every push and pull request
  on `main` ( lot 147 ).

## The PDF scanner campaign on real files

- The server campaign ( Xeon, 213 000 files x 3 passes ) measured the
  DocInfo scanner at p50 18 us and a peak RAM of 10-12x the file size;
  the follow-up campaign on ~100 000 real PDFs across two machines
  ( desktop + fanless laptop ) is planned in
  `docs/PROTOCOLE-PERF-SCANNER.md`.
