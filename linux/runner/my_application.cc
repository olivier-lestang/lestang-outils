#include "my_application.h"

#include <flutter_linux/flutter_linux.h>

#include "flutter/generated_plugin_registrant.h"

/* lot 213, lot 214: the PDF editor is the main app, the tools run
   with --toolbox. The two launches are two applications for the
   desktop shell: each rides its own application id and its own
   prgname, so the taskbar shows the editor apart ( its red icon,
   its own .desktop entry ) and the tools under their own id ( the
   blue icon ). The StartupWMClass of the two .desktop entries
   matches the id: X11 maps the window through the wmclass ( the
   prgname ), Wayland through the app_id ( the application id of
   the GtkApplication ). */
struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;
  gboolean toolbox;
};

/* The application id of the editor, its own group in the shell. The
   same string is the AppUserModel ID of the editor process on
   Windows ( kEditorAumid of app_identity.cpp ) and the bundle id of
   the macOS launcher ( kEditorLauncherBundleId of
   editor_launcher.dart ): one identity of the editor, three
   platforms. */
static const char kEditorApplicationId[] =
    "com.example.lestangOutils.PdfEditor";

/* The application id of the tools role ( lot 214 ): the same string
   as the AppUserModel ID of the tools process on Windows
   ( kToolsAumid of app_identity.cpp ) and the bundle id of the
   macOS tools launcher ( kToolsLauncherBundleId of
   editor_launcher.dart ): one identity of the tools, three
   platforms. */
static const char kToolsApplicationId[] = "com.example.lestangOutils.Tools";

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

// Called when first Flutter frame received.
static void first_frame_cb(MyApplication* self, FlView* view) {
  gtk_widget_show(gtk_widget_get_toplevel(GTK_WIDGET(view)));
}

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);

  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));
  gtk_window_set_default_size(window, 1280, 720);

  // If you want to use a header bar, uncomment the following lines.
  // Header bars are commonly used in GNOME based desktop environments and
  // allow additional widgets to be added to the title bar.
  // See https://docs.gtk.org/gtk3/class.HeaderBar.html
  // GtkHeaderBar* header_bar = GTK_HEADER_BAR(gtk_header_bar_new());
  // gtk_widget_show(GTK_WIDGET(header_bar));
  // gtk_header_bar_set_show_close_button(header_bar, TRUE);
  // gtk_window_set_titlebar(window, GTK_WIDGET(header_bar));

  /* lot 213, lot 214: the title follows the role of the launch */
  gtk_window_set_title(window, self->toolbox ? "Lestang - Outils"
                                             : "Lestang - Éditeur de PDF");

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_dart_entrypoint_arguments(
      project, self->dart_entrypoint_arguments);

  FlView* view = fl_view_new(project);
  GdkRGBA background_color;
  // Background defaults to black, override it here if necessary, e.g. #00000000
  // for transparent.
  gdk_rgba_parse(&background_color, "#000000");
  fl_view_set_background_color(view, &background_color);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  // Show the window when Flutter renders.
  // Requires the view to be realized so we can start rendering.
  g_signal_connect_swapped(view, "first-frame", G_CALLBACK(first_frame_cb),
                           self);
  gtk_widget_realize(GTK_WIDGET(view));

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));

  gtk_widget_grab_focus(GTK_WIDGET(view));
}

// Implements GApplication::local_command_line.
static gboolean my_application_local_command_line(GApplication* application,
                                                  gchar*** arguments,
                                                  int* exit_status) {
  MyApplication* self = MY_APPLICATION(application);
  // Strip out the first argument as it is the binary name.
  self->dart_entrypoint_arguments = g_strdupv(*arguments + 1);

  g_autoptr(GError) error = nullptr;
  if (!g_application_register(application, nullptr, &error)) {
    g_warning("Failed to register: %s", error->message);
    *exit_status = 1;
    return TRUE;
  }

  g_application_activate(application);
  *exit_status = 0;

  return TRUE;
}

// Implements GApplication::startup.
static void my_application_startup(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application startup.

  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);
}

// Implements GApplication::shutdown.
static void my_application_shutdown(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application shutdown.

  G_APPLICATION_CLASS(my_application_parent_class)->shutdown(application);
}

// Implements GObject::dispose.
static void my_application_dispose(GObject* object) {
  MyApplication* self = MY_APPLICATION(object);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass* klass) {
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->local_command_line =
      my_application_local_command_line;
  G_APPLICATION_CLASS(klass)->startup = my_application_startup;
  G_APPLICATION_CLASS(klass)->shutdown = my_application_shutdown;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication* self) {}

MyApplication* my_application_new(gboolean toolbox) {
  /* Set the program name and the application id to the launch mode,
     which helps various systems like GTK and desktop environments
     map this running application to its corresponding .desktop file
     ( the StartupWMClass of the entry matches this id on X11 and
     Wayland alike ). The editor is the main app since the lot 213:
     the default launch rides the editor id, --toolbox rides the
     tools id since the lot 214 ( the binary is LestangPdfEditor,
     the tools are the secondary role ). */
  const char* app_id = toolbox ? kToolsApplicationId : kEditorApplicationId;
  g_set_prgname(app_id);

  MyApplication* self = MY_APPLICATION(g_object_new(
      my_application_get_type(), "application-id", app_id, "flags",
      G_APPLICATION_NON_UNIQUE, nullptr));
  self->toolbox = toolbox;
  return self;
}
