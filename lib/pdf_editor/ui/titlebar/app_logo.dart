/* Lot 284: the logo and the app name of the title bar, the first
   cluster of the mockup's header ( the red rounded square with the
   white swoosh, then the name ). Lot 286: the asset is the red
   editor icon ( #D21339, the mockup's own logo ), not the blue app
   icon of the home screen.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// The logo plus the app name, left end of the title bar.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    required this.translator,
    required this.palette,
  });

  final Translator translator;
  final Palette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 10, right: 8),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        SvgPicture.asset('assets/icon/app-icon-editor.svg',
            width: 22, height: 22),
        const SizedBox(width: 8),
        Text(translator('pdf-tb-app'),
            style: ts(kFsBody,
                weight: FontWeight.w600, color: palette.text)),
      ]),
    );
  }
}
