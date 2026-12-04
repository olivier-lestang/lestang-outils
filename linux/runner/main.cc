#include "my_application.h"

int main(int argc, char** argv) {
  /* lot 213, lot 214: the PDF editor is the main app ( the default
     launch of the LestangPdfEditor binary ), the tools run with
     --toolbox. The launch mode rides the application id and the
     prgname of the GtkApplication, so the desktop shell maps each
     launch to its own .desktop entry ( see the StartupWMClass of
     the two entries of linux/desktop ). */
  gboolean toolbox = FALSE;
  for (int i = 1; i < argc; ++i) {
    if (g_strcmp0(argv[i], "--toolbox") == 0) {
      toolbox = TRUE;
      break;
    }
  }
  g_autoptr(MyApplication) app = my_application_new(toolbox);
  return g_application_run(G_APPLICATION(app), argc, argv);
}
