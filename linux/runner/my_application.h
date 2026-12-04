#ifndef FLUTTER_MY_APPLICATION_H_
#define FLUTTER_MY_APPLICATION_H_

#include <gtk/gtk.h>

G_DECLARE_FINAL_TYPE(MyApplication,
                     my_application,
                     MY,
                     APPLICATION,
                     GtkApplication)

/**
 * my_application_new:
 *
 * Creates a new Flutter-based application. Since the lot 213 the
 * PDF editor is the main app ( [toolbox] FALSE, its own application
 * id com.example.lestangOutils.PdfEditor and its red desktop entry ),
 * the tools run with --toolbox ( [toolbox] TRUE, their own id
 * com.example.lestangOutils.Tools since the lot 214 and their blue
 * entry ).
 *
 * Returns: a new #MyApplication.
 */
MyApplication* my_application_new(gboolean toolbox);

#endif  // FLUTTER_MY_APPLICATION_H_
