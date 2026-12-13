/* The pill switch of the web, ported to the app: the .pill of
   styles.css. The track spans 54 x 30 px under a 999 px radius, the
   white knob of 22 px slides from 4 to 28 px, the translucent grey
   rgba(128,128,128,.25) carries the switch off, the green gradient
   linear-gradient(180deg,#3ed461,#2db150) with its rgba(38,138,66,.35)
   rim carries it on, the knob drops the shadow 0 2 4 rgba(0,0,0,.4)
   with its 1 px ring of rgba(0,0,0,.15). Every toggle of the
   settings reads this template, the way every option of the web
   reads the pill of the style sheet.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

/// The pill toggle of the web ( .pill of styles.css ): one template for every switch of the settings.
class PillSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const PillSwitch({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const anim = Duration(milliseconds: 200);
    return Semantics(
      button: true,
      toggled: value,
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => onChanged(!value),
        child: SizedBox(
          width: 54,
          height: 30,
          child: Stack(children: [
            /* the track: the grey glass off, the green gradient of the
               site on, the rim follows the state */
            AnimatedContainer(
              duration: anim,
              curve: Curves.easeInOut,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                gradient: value
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xff3ed461), Color(0xff2db150)])
                    : null,
                color: value ? null : const Color(0x40808080),
                border: Border.all(
                    color: value
                        ? const Color(0x59268a42)
                        : const Color(0x66808080)),
                boxShadow: value
                    ? const [
                        BoxShadow(
                            color: Color(0x40000000),
                            offset: Offset(0, 2),
                            blurRadius: 6)
                      ]
                    : const [],
              ),
            ),
            /* the knob: a white circle of 22 px that travels 4 px to
               28 px, its shadow and its ring follow it */
            AnimatedPositionedDirectional(
              duration: anim,
              curve: Curves.easeInOut,
              start: value ? 28.0 : 4.0,
              top: 4,
              child: Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                        color: Color(0x66000000),
                        offset: Offset(0, 2),
                        blurRadius: 4),
                    BoxShadow(
                        color: Color(0x26000000),
                        offset: Offset(0, 0),
                        blurRadius: 0,
                        spreadRadius: 1),
                  ],
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
