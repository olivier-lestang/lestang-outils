/* Home screen: the logo of the application alone, centred on the
   screen ( lot 142 ). The side panel widens while this screen shows,
   the home button of the bar returns to it from any other screen.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320, maxHeight: 320),
        child: SvgPicture.asset('assets/icon/app-icon.svg',
            fit: BoxFit.contain, semanticsLabel: 'Lestang Outils'),
      ),
    );
  }
}
