/* Barrel of the window spawn module ( lot 197 ): the drag of a tab
   out of the PDF organiser strip detaches it into its own editor
   window, like a browser tab. The layers: domain ( the pure detach
   policy, tested ), infrastructure ( the detached spawn ),
   widgets ( the flying ghost and the window fade in ).
   SPDX-License-Identifier: MIT. */
export 'domain/detach_policy.dart';
export 'infrastructure/detached_spawn.dart';
export 'widgets/tab_detach_ghost.dart';
export 'widgets/window_fade_in.dart';
