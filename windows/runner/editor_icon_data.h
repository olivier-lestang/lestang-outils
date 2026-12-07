/* The ico bytes of the editor icon ( lots 212 and 282 ): generated from
   assets/icon/app-icon-editor.svg by the icon pipeline of the
   repository ( rasterize, ico ), never edited by hand. The runner
   writes them once into the roaming folder of the user, the
   window, the pin and the jump list of the taskbar read the same
   file ( app_identity.cpp ). */
#ifndef RUNNER_EDITOR_ICON_DATA_H_
#define RUNNER_EDITOR_ICON_DATA_H_

namespace app_identity {

/* The whole .ico file: the directory ( 16, 24, 32, 48 bmp, 64,
   128, 256 png ) followed by its images. */
extern const unsigned char kEditorIconIco[];
extern const unsigned long kEditorIconIcoSize;

}  // namespace app_identity

#endif  // RUNNER_EDITOR_ICON_DATA_H_
