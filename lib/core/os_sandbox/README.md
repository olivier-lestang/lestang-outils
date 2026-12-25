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
| Windows | AppContainer ( lot 204, sans capability = aucun reseau, avec `internetClient` = sorties seules vers internet, integrite basse par nature du conteneur ) + Job Object ( UI desactivee, kill on close, 1 process, 512 Mo ), spawn natif via le canal `os_sandbox` ; le dossier de travail vit dans le dossier du conteneur ( `containerTemp` ), les fichiers remis au worker y sont copies par le parent, le child ne lit aucun autre chemin utilisateur. **LOT 204QUATER : la marche des ACE sur l arbre de l exe a vide le DACL de l exe compile ( zero ACE, deny all ), elle est DESACTIVEE ( `kGrantExeTreeEnabled = false` ) : sans le grant le conteneur ne peut pas lire l exe, le spawn echoue ferme, les callers replient en in-process ( rendu dans le parent, transport direct ). Le confinement Windows est donc TEMPORAIREMENT inactif jusqu au grant safe ( copie du bundle par build dans le profil du conteneur ), macOS et Linux ne changent pas |
| macOS | `sandbox-exec -p` : deny default, lecture du bundle et des dossiers d entree, ecriture uniquement dans workDir, `deny network*` ( le lot 611 retire le pool Dart du PDF : aucun `sandbox-exec` ne sert un ask PDF sur macOS, les workers image, OCR et reseau le gardent ) |
| Linux | `bwrap` : `--unshare-net --unshare-pid`, systeme en lecture seule, workDir en tmpfs |
| Android / iOS | le sandbox de l app ( uid dedie, stockage scope ) couvre deja tout process enfant |


