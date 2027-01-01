/* The bundle of the app handed to a confined child as a copy
   inside the profile of its AppContainer ( lot 206quinquier ).
   The container became real with this lot: a contained child reads
   no path outside its profile, and the build tree of the
   development machine carries no ACE for the container. The DACL
   walk of the lot 204quater stays disabled ( it once emptied the
   DACL of the built exe ), so the launcher solves the same equation
   the others solve at install time: an installed app sits under
   Program Files whose inherited ACLs grant every container read
   and execute, a build tree enjoys no such inheritance. The
   launcher therefore hands each child a per build COPY of the
   whole bundle ( the exe, its dlls, the assets of the engine ),
   the copy lives inside the profile of the container and the
   shared tree keeps its descriptors untouched.
   The copy walks once per build: its folder keys on the size and
   the write time of the exe, a rebuild lands in a fresh folder and
   the stale folders leave on a best effort sweep. Two processes (
   the main window and a detached editor ) may prepare the same
   build at once: each one copies into its own partial folder then
   renames, the rename keeps a single winner and a half written
   bundle never bears the final name.
    */
import 'dart:convert' show utf8;
import 'dart:io';

import 'package:crypto/crypto.dart' show sha256;

import 'sandbox_channel.dart';

/// The last build the copy answered for, the answer itself: the
/// memo walks the whole preparation once per build, the spawns of
/// the render and the network worker share it.
String? _memoKey;
String? _memoExe;

/// The serialisation of the preparation: two clients spawning at
/// the same instant never walk the same tree twice.
Future<void> _chain = Future.value();

/// lot 206quinzecier: the last refusal of the bundle preparation:
/// the log of the run reads the file or the folder that refused the
/// copy instead of a bare null, the error of the spawn carries it.
String? containerBundleFailure;

String _nameOf(String path) => path.split(RegExp(r'[\\/]')).last;

/// lot 206dixhuitier: the stamp of the Dart image of the build: the
/// kernel blob of the debug run, the AOT snapshot of the release.
/// A change of the Dart code alone never touched the exe, the key
/// of the bundle never changed and the stale bundle kept answering:
/// the child ran the Dart of the PREVIOUS build while the parent
/// showed the new one ( the run of the 206dixseptier traced a worker
/// that never carried its own logging ).
/// lot 206dixneufier: the kernel blob of the debug build lives
/// under data/flutter_assets, the first stamp looked for
/// data/kernel_blob.bin, never found it and answered the constant
/// no-image: a change of the Dart code alone left the key flat
/// again and the next runs would have replayed the stale kernel
/// ( the run of the 206dixhuitier traced a fresh copy only
/// because the key string itself changed with the suffix ).
/// lot 206vingtier: the label of the image rides FLATTENED in the
/// key: the real path of the kernel carries a slash, the folder
/// of the bundle keys on the string and a slash in a key splits
/// the folder in NESTED directories ( the copy and the stat of the
/// Dart walk with forward slashes, CreateProcessW on the other
/// side refuses the path: the run of the 206dixneufier traced a
/// bundle nested under ...\flutter_assets\kernel_blob.bin-... and
/// a spawn that answered 0 without a word ).
/// Lot 613: the WinML backend adds native runtime DLLs beside the exe.
/// Their state joins the bundle key so a rebuild that only changes a DLL
/// cannot leave a confined child on the previous onnxruntime or DirectML
/// copy. Every top-level DLL and the dedicated PDF worker are stat'ed, never
/// read. A SHA-256 prefix keeps
/// the key bounded: concatenating every DLL name, size and timestamp can
/// exceed the Windows path limit.
String _nativeRuntimeKey(Directory exeDir) {
  try {
    final dlls = exeDir
        .listSync(followLinks: false)
        .whereType<File>()
        .where((f) =>
            f.path.toLowerCase().endsWith('.dll') ||
            _nameOf(f.path) == 'LestangPdfWorker.exe')
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    final parts = <String>[];
    for (final f in dlls) {
      final st = f.statSync();
      parts.add('${_nameOf(f.path)}-${st.size}-'
          '${st.modified.millisecondsSinceEpoch}');
    }
    if (parts.isEmpty) return 'none';
    final digest =
        sha256.convert(utf8.encode(parts.join('\n'))).toString();
    return digest.substring(0, 16);
  } catch (_) {
    return 'unavailable';
  }
}

String _dartImageKey(Directory exeDir) {
  for (final name in const ['flutter_assets/kernel_blob.bin', 'app.so']) {
    try {
      final st = File('${exeDir.path}/data/$name').statSync();
      final flat = name.replaceAll('/', '_');
      return '$flat-${st.size}-${st.modified.millisecondsSinceEpoch}';
    } catch (_) {
      /* the next image answers */
    }
  }
  return 'no-image';
}

/// True when [path] lives inside [base] ( Windows separators and
/// case on both sides ).
bool _inside(String path, String base) {
  final p = path.toLowerCase().replaceAll('\\', '/');
  var b = base.toLowerCase().replaceAll('\\', '/');
  if (!b.endsWith('/')) b = '$b/';
  return p.startsWith(b);
}

/// Copies a whole tree, false when one file refuses to be read: a
/// broken bundle never wears the final name ( fail closed, the
/// caller spawns no child at all ).
Future<bool> _copyTree(Directory src, Directory dst) async {
  try {
    await dst.create(recursive: true);
    await for (final e in src.list(followLinks: false)) {
      final name = _nameOf(e.path);
      if (e is Directory) {
        if (!await _copyTree(e, Directory('${dst.path}/$name'))) {
          return false;
        }
      } else if (e is File) {
        await e.copy('${dst.path}/$name');
      }
    }
    return true;
  } catch (e) {
    /* lot 206quinzecier: the refusal of the copy tells its source
       and its reason, a broken bundle never wears the final name */
    containerBundleFailure =
        'copy of ${src.path} into ${dst.path}: $e';
    return false;
  }
}

/// The preparation itself, called once the chain holds the turn.
Future<String?> _prepare(String base, String exe, String key) async {
  final dst = Directory('$base/$key');
  final exeName = _nameOf(exe);
  if (!dst.existsSync()) {
    /* the copy lands in a partial folder of this process, the
       rename alone gives it the final name: a concurrent process
       that finished first keeps its folder, the loser drops its
       partial without a cry */
    final partial = Directory('$base/$key-partial-$pid');
    try {
      partial.deleteSync(recursive: true);
    } catch (_) {}
    final ok = await _copyTree(File(exe).parent, partial);
    if (ok) {
      try {
        partial.renameSync(dst.path);
      } catch (_) {
        /* the folder of the winner is already there */
      }
    }
    try {
      partial.deleteSync(recursive: true);
    } catch (_) {}
  }
  if (!File('${dst.path}/$exeName').existsSync()) {
    /* lot 206quinzecier: a copy that never landed tells its
       missing file */
    containerBundleFailure =
        'the copy never landed: $exeName missing in ${dst.path}';
    return null;
  }
  /* the folders of the older builds leave on a best effort sweep:
     the locked files of a live worker stay, no copy of this build
     ever walks into them */
  try {
    for (final e in Directory(base).listSync(followLinks: false)) {
      final n = _nameOf(e.path);
      if (n.startsWith('bundle-') && !n.startsWith(key)) {
        try {
          e.deleteSync(recursive: true);
        } catch (_) {}
      }
    }
  } catch (_) {}
  return '${dst.path}/$exeName';
}

/// The exe a confined child spawns from ( lot 206quinquier ): the
/// copy of the bundle inside the profile of the container, null
/// when the channel is absent or the copy failed ( the caller
/// spawns no child at all, its in-process path answers ).
Future<String?> _containerBundleAppExe() async {
  containerBundleFailure = null;
  final base = await containerWorkDir();
  if (base == null) {
    /* lot 206quinzecier: the refusal of the folder rides the story
       of the bundle */
    containerBundleFailure =
        'no container folder: '
        '${containerWorkDirFailure ?? 'unknown refusal'}';
    return null;
  }
  final exe = Platform.resolvedExecutable;
  /* the exe already lives inside the profile: the copy exists */
  if (_inside(exe, base)) return exe;
  FileStat st;
  try {
    st = File(exe).statSync();
  } catch (e) {
    /* lot 206quinzecier: the stat of the exe tells its refusal */
    containerBundleFailure = 'stat of $exe failed: $e';
    return null;
  }
  final exeDir = File(exe).parent;
  final key = 'bundle-${st.size}-${st.modified.millisecondsSinceEpoch}'
      '-${_dartImageKey(exeDir)}'
      '-native-${_nativeRuntimeKey(exeDir)}';
  if (_memoKey == key && _memoExe != null) return _memoExe;
  final task = _chain.then((_) => _prepare(base, exe, key));
  _chain = task.then((_) => null, onError: (_) => null);
  final res = await task;
  if (res != null) {
    _memoKey = key;
    _memoExe = res;
  }
  return res;
}

/// The application executable copied into the AppContainer profile.
Future<String?> containerBundleExe() => _containerBundleAppExe();

/// A dedicated native executable beside the copied application. The whole
/// bundle key includes this worker, so a worker-only rebuild cannot leave a
/// stale executable in the container profile.
Future<String?> containerBundleSiblingExe(String name) async {
  if (name.isEmpty || name == '.' || name == '..' ||
      name.contains('/') || name.contains('\\')) {
    containerBundleFailure = 'the bundle sibling name is invalid';
    return null;
  }
  final app = await _containerBundleAppExe();
  if (app == null) return null;
  final sibling = '${File(app).parent.path}/$name';
  try {
    if (!File(sibling).existsSync()) {
      containerBundleFailure = 'the bundle sibling is missing: $name';
      return null;
    }
    return sibling;
  } catch (e) {
    containerBundleFailure = 'the bundle sibling cannot be read: $e';
    return null;
  }
}
