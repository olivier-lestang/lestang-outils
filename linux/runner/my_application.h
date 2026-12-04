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
 * id and its red desktop entry ), the toolbox runs with --toolbox
 * ( [toolbox] TRUE, the plain application id and its blue entry ).
 *
 * Returns: a new #MyApplication.
 */
MyApplication* my_application_new(gboolean toolbox);

#endif  // FLUTTER_MY_APPLICATION_H_
