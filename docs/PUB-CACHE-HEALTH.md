# The pub-cache health walk

Lot 588 versions the local health walk of the Dart/Flutter pub caches.
Signature of a corrupted cache: flutter test dies at LOADING with
compilation errors INSIDE third-party packages ( Type X not found, a
part without part of ), while the CI stays green on the same tree and
the cache holds files at 0 bytes from an interrupted mass write ( a
sleep, a reboot or a full disk during a pub get or a Flutter upgrade ).

## Usage

- bash tools/ci/pub_cache_health.sh : check only, the default. It counts
  the empty files of the hosted cache and lists the first twenty.
- bash tools/ci/pub_cache_health.sh --repair : targeted repair.

The cache root is $PUB_CACHE when the variable is set, otherwise
$HOME/.pub-cache ( hosted/pub.dev below it ).

## Guards, in order

- the disk: the repair refuses when the cache filesystem holds less
  than 1 GiB free or less than 5 % free ( a full disk is the cause,
  the repair would re-corrupt the cache );
- the sleep: on macOS the repair refuses on battery ( pmset ), the lid
  closing is the classic interrupter, plug the Mac on AC;
- the running pub: the repair refuses while a pub get, a pub upgrade,
  a flutter upgrade or a dart pub walks, two writers never share the
  cache.

## The targeted repair

Only the packages that hold an empty file are dropped, then a pub get
re-downloads them alone. A global pub cache repair is never walked: it
re-downloads every hosted package and costs minutes for a handful of
corrupted files. A pub get alone repairs NOTHING ( the packages are
present, so they are not re-downloaded ); the empty files at 0 bytes
are the signature, the targeted removal is the repair.

## Prevention

After each Flutter upgrade ( a mass write of the SDK ), walk the check
mode once. Keep the Mac plugged and awake during the upgrade. The CI
agents keep their own isolated pub caches named after the runner, this
walk never touches them.
