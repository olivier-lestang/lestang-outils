/* Lot 284: the logo of the title bar, the first cluster of the
   mockup's header ( the red rounded square with the white swoosh ).
   Lot 286: the asset is the red editor icon ( #D21339, the mockup's
   own logo ), not the blue app icon of the home screen.
   Lot 425: the words "Lestang Outils" left the bar, Olivier asked
   for the logo alone: every large editor keeps its name in the
   title of the window and in the help menu, never in the line of
   the commands, where the room belongs to the document.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The logo, left end of the title bar.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 10, right: 8),
      child: SvgPicture.asset('assets/icon/app-icon-editor.svg',
          width: 22, height: 22),
    );
  }
}
