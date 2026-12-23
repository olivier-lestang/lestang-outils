#include "my_application.h"

#include <flutter_linux/flutter_linux.h>

#include <new>
#include <string>
#include <utility>

#include "flutter/generated_plugin_registrant.h"
#include "worker_launcher.h"

/* lot 213, lot 214: the PDF editor is the main app, the tools run
   with --tools. The two launches are two applications for the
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
  gboolean tools;
  FlMethodChannel* linux_worker_channel;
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

namespace {

const gchar* LinuxWorkerString(FlValue* args, const char* key) {
  if (args == nullptr || fl_value_get_type(args) != FL_VALUE_TYPE_MAP) {
    return nullptr;
  }
  FlValue* value = fl_value_lookup_string(args, key);
  if (value == nullptr || fl_value_get_type(value) != FL_VALUE_TYPE_STRING) {
    return nullptr;
  }
  return fl_value_get_string(value);
}

bool LinuxWorkerOptionalInt(FlValue* args, const char* key,
                            std::int64_t* output) {
  if (output == nullptr) return false;
  if (args == nullptr || fl_value_get_type(args) != FL_VALUE_TYPE_MAP) {
    return false;
  }
  FlValue* value = fl_value_lookup_string(args, key);
  if (value == nullptr) {
    *output = 0;
    return true;
  }
  if (fl_value_get_type(value) != FL_VALUE_TYPE_INT) return false;
  *output = fl_value_get_int(value);
  return true;
}

bool ReadLinuxWorkerRequest(FlMethodCall* method_call,
                            lestang::worker::JobRequest* request,
                            std::string* error) {
  if (request == nullptr || error == nullptr) return false;
  FlValue* args = fl_method_call_get_args(method_call);
  if (args == nullptr || fl_value_get_type(args) != FL_VALUE_TYPE_MAP) {
    *error = "linux_worker.run expects a map of job arguments";
    return false;
  }

  const gchar* job_id = LinuxWorkerString(args, "jobId");
  const gchar* role = LinuxWorkerString(args, "role");
  const gchar* input_path = LinuxWorkerString(args, "inputPath");
  const gchar* output_path = LinuxWorkerString(args, "outputPath");
  if (job_id == nullptr || role == nullptr || input_path == nullptr ||
      output_path == nullptr) {
    *error = "jobId, role, inputPath and outputPath are required strings";
    return false;
  }

  request->job_id = job_id;
  request->input_path = input_path;
  request->output_path = output_path;
  if (!lestang::worker::ParseJobRole(role, &request->role)) {
    *error = "role must be render, ocr, image or network";
    return false;
  }

  FlValue* build_mode = fl_value_lookup_string(args, "buildMode");
  if (build_mode != nullptr) {
    if (fl_value_get_type(build_mode) != FL_VALUE_TYPE_STRING ||
        !lestang::worker::ParseBuildMode(fl_value_get_string(build_mode),
                                         &request->build_mode)) {
      *error = "buildMode must be debug, profile or release";
      return false;
    }
  }

  if (!LinuxWorkerOptionalInt(args, "memoryMiB", &request->limits.memory_mib) ||
      !LinuxWorkerOptionalInt(args, "cpuSeconds", &request->limits.cpu_seconds) ||
      !LinuxWorkerOptionalInt(args, "maxInputBytes",
                              &request->limits.max_input_bytes) ||
      !LinuxWorkerOptionalInt(args, "maxOutputBytes",
                              &request->limits.max_output_bytes) ||
      !LinuxWorkerOptionalInt(args, "maxProcesses",
                              &request->limits.max_processes) ||
      !LinuxWorkerOptionalInt(args, "wallClockSeconds",
                              &request->limits.wall_clock_seconds) ||
      !LinuxWorkerOptionalInt(args, "totalRamMiB", &request->total_ram_mib)) {
    *error = "linux_worker.run numeric arguments must be integers";
    return false;
  }
  return lestang::worker::ValidateJobRequest(*request, error);
}

void RespondLinuxWorkerError(FlMethodCall* method_call, const char* code,
                             const char* message) {
  g_autoptr(GError) error = nullptr;
  if (!fl_method_call_respond_error(method_call, code, message, nullptr,
                                    &error)) {
    g_warning("Failed to send Linux worker error: %s",
              error != nullptr ? error->message : "unknown error");
  }
}

void RespondLinuxWorkerNotImplemented(FlMethodCall* method_call) {
  g_autoptr(GError) error = nullptr;
  if (!fl_method_call_respond_not_implemented(method_call, &error)) {
    g_warning("Failed to send Linux worker not-implemented response: %s",
              error != nullptr ? error->message : "unknown error");
  }
}

struct LinuxWorkerCallData {
  FlMethodCall* call = nullptr;
  lestang::worker::JobRequest request;
  lestang::runner::LinuxWorkerLaunchResult result;
};

gboolean LinuxWorkerResponseIdle(gpointer opaque) {
  auto* data = static_cast<LinuxWorkerCallData*>(opaque);
  if (data == nullptr) return G_SOURCE_REMOVE;

  g_autoptr(FlValue) result = fl_value_new_map();
  fl_value_set_string_take(result, "exitCode",
                           fl_value_new_int(data->result.exit_code));
  fl_value_set_string_take(result, "timedOut",
                           fl_value_new_bool(data->result.timed_out));
  fl_value_set_string_take(
      result, "hasResult", fl_value_new_bool(data->result.has_structured_result));
  fl_value_set_string_take(
      result, "resultJson", fl_value_new_string(data->result.result_json.c_str()));
  fl_value_set_string_take(
      result, "errorCode", fl_value_new_string(data->result.error_code.c_str()));
  fl_value_set_string_take(
      result, "message", fl_value_new_string(data->result.message.c_str()));

  g_autoptr(GError) error = nullptr;
  if (!fl_method_call_respond_success(data->call, result, &error)) {
    g_warning("Failed to send Linux worker result: %s",
              error != nullptr ? error->message : "unknown error");
  }
  g_object_unref(data->call);
  delete data;
  return G_SOURCE_REMOVE;
}

extern "C" gpointer LinuxWorkerRunThread(gpointer opaque) {
  auto* data = static_cast<LinuxWorkerCallData*>(opaque);
  if (data != nullptr) {
    data->result = lestang::runner::RunLinuxWorker(
        lestang::runner::PackagedLinuxWorkerPath(), data->request);
    g_idle_add(LinuxWorkerResponseIdle, data);
  }
  return nullptr;
}

void LinuxWorkerMethodCallHandler(FlMethodChannel* channel,
                                  FlMethodCall* method_call,
                                  gpointer user_data) {
  (void)channel;
  (void)user_data;
  if (g_strcmp0(fl_method_call_get_name(method_call), "run") != 0) {
    RespondLinuxWorkerNotImplemented(method_call);
    return;
  }

  lestang::worker::JobRequest request;
  std::string error;
  if (!ReadLinuxWorkerRequest(method_call, &request, &error)) {
    RespondLinuxWorkerError(method_call, "invalid_request", error.c_str());
    return;
  }

  auto* data = new (std::nothrow) LinuxWorkerCallData();
  if (data == nullptr) {
    RespondLinuxWorkerError(method_call, "worker_launch_failed",
                            "cannot allocate the Linux worker call");
    return;
  }
  data->call = static_cast<FlMethodCall*>(g_object_ref(method_call));
  data->request = std::move(request);

  GError* thread_error = nullptr;
  GThread* thread = g_thread_try_new(
      "lestang-linux-worker",
      reinterpret_cast<GThreadFunc>(LinuxWorkerRunThread), data, &thread_error);
  if (thread == nullptr) {
    g_warning("Failed to start the Linux worker thread: %s",
              thread_error != nullptr ? thread_error->message : "unknown error");
    if (thread_error != nullptr) g_error_free(thread_error);
    g_object_unref(data->call);
    delete data;
    RespondLinuxWorkerError(method_call, "worker_launch_failed",
                            "cannot start the Linux worker watcher");
    return;
  }
  if (thread_error != nullptr) g_error_free(thread_error);
  g_thread_unref(thread);
}

}  // namespace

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
  gtk_window_set_title(window, self->tools ? "Lestang - Outils"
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

  // lot 578: the Linux worker channel is separate from the Windows os_sandbox
  // channel. The native side derives the packaged worker path and answers on
  // the main context after the watchdog thread completes.
  g_clear_object(&self->linux_worker_channel);
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  self->linux_worker_channel = fl_method_channel_new(
      fl_engine_get_binary_messenger(fl_view_get_engine(view)), "linux_worker",
      FL_METHOD_CODEC(codec));
  if (self->linux_worker_channel != nullptr) {
    fl_method_channel_set_method_call_handler(
        self->linux_worker_channel, LinuxWorkerMethodCallHandler, nullptr,
        nullptr);
  }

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
  g_clear_object(&self->linux_worker_channel);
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

static void my_application_init(MyApplication* self) {
  self->linux_worker_channel = nullptr;
}

MyApplication* my_application_new(gboolean tools) {
  /* Set the program name and the application id to the launch mode,
     which helps various systems like GTK and desktop environments
     map this running application to its corresponding .desktop file
     ( the StartupWMClass of the entry matches this id on X11 and
     Wayland alike ). The editor is the main app since the lot 213:
     the default launch rides the editor id, --tools rides the
     tools id since the lot 214 ( the binary is LestangPdfEditor,
     the tools are the secondary role ). */
  const char* app_id = tools ? kToolsApplicationId : kEditorApplicationId;
  g_set_prgname(app_id);

  MyApplication* self = MY_APPLICATION(g_object_new(
      my_application_get_type(), "application-id", app_id, "flags",
      G_APPLICATION_NON_UNIQUE, nullptr));
  self->tools = tools;
  return self;
}
