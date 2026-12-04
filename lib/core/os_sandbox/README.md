# os_sandbox ( lot 181 )

Lancement de processus enfants confines au niveau de l OS, pas au
niveau Dart : un isolate partage la memoire du process, un vrai
sandbox OS confine le process entier ( droits reduits, pas de reseau,
pas d UI, memoire limitee ).

## Reutiliser dans un autre projet

Copier tout le dossier `lib/core/os_sandbox/` dans le nouveau projet
( il ne depend que du SDK Flutter ), plus le bout natif Windows :

- `windows/runner/os_sandbox.cpp` et `os_sandbox.h`
- dans `flutter_window.cpp` : `#include "os_sandbox.h"` et
  `RegisterOsSandboxChannel(flutter_controller_->engine());` apres
  `RegisterPlugins(...)`
- ajouter `"os_sandbox.cpp"` dans le `add_executable` de
  `windows/runner/CMakeLists.txt`

## Usage

```dart
final workDir = await Directory.systemTemp.createTemp('sandbox');
final profile = SandboxProfile.forCurrent(workDir: workDir.path);
final proc = await SandboxedProcess.start(
    profile, Platform.resolvedExecutable, ['--worker', workDir.path]);
// ... echanger avec le child ...
await proc.kill();
```

| Plateforme | Confinement |
| --- | --- |
| Windows | Job Object ( UI desactivee, kill on close, 1 process, 512 Mo ) + token low integrity quand le privilège le permet, spawn natif via le canal `os_sandbox`. Attention : le Job Object ne connait aucune limite reseau, le child garde internet sur Windows ; l AppContainer ( sans capability = reseau coupe, avec `internetClient` = autorise ) est le prochain chantier |
| macOS | `sandbox-exec -p` : deny default, lecture du bundle et des dossiers d entree, ecriture uniquement dans workDir, `deny network*` |
| Linux | `bwrap` : `--unshare-net --unshare-pid`, systeme en lecture seule, workDir en tmpfs |
| Android / iOS | le sandbox de l app ( uid dedie, stockage scope ) couvre deja tout process enfant |

SPDX-License-Identifier: MIT
