#include "desktop_platform_channel.h"

#include <cstring>

namespace {

constexpr char kChannelName[] = "ru.itwk.desks/desktop";
constexpr char kDefaultDirectoryPickerTitle[] =
    "Выбор каталога для резервных копий";
constexpr char kDefaultFilePickerTitle[] = "Выбор файла резервной копии";

struct FileChooserRequest {
  FlMethodCall* method_call;
  GtkFileChooserNative* dialog;
};

void handle_open_url(FlMethodCall* method_call, GtkWindow* window) {
  FlValue* args = fl_method_call_get_args(method_call);
  if (args == nullptr || fl_value_get_type(args) != FL_VALUE_TYPE_MAP) {
    g_autoptr(FlMethodResponse) response = FL_METHOD_RESPONSE(
        fl_method_error_response_new("INVALID_ARGS", "Expected map arguments",
                                     nullptr));
    fl_method_call_respond(method_call, response, nullptr);
    return;
  }

  FlValue* url_value = fl_value_lookup_string(args, "url");
  if (url_value == nullptr ||
      fl_value_get_type(url_value) != FL_VALUE_TYPE_STRING) {
    g_autoptr(FlMethodResponse) response = FL_METHOD_RESPONSE(
        fl_method_error_response_new("INVALID_ARGS", "Missing url string",
                                     nullptr));
    fl_method_call_respond(method_call, response, nullptr);
    return;
  }

  const gchar* url = fl_value_get_string(url_value);
  if (url == nullptr || !g_str_has_prefix(url, "https://")) {
    g_autoptr(FlMethodResponse) response = FL_METHOD_RESPONSE(
        fl_method_error_response_new("INVALID_URL",
                                     "Only https:// URLs are allowed",
                                     nullptr));
    fl_method_call_respond(method_call, response, nullptr);
    return;
  }

  g_autoptr(GError) error = nullptr;
  const gboolean launched =
      gtk_show_uri_on_window(window, url, GDK_CURRENT_TIME, &error);
  if (!launched) {
    const gchar* message =
        error != nullptr ? error->message : "Failed to launch external URI";
    g_autoptr(FlMethodResponse) response = FL_METHOD_RESPONSE(
        fl_method_error_response_new("OPEN_URL_FAILED", message, nullptr));
    fl_method_call_respond(method_call, response, nullptr);
    return;
  }

  g_autoptr(FlValue) result = fl_value_new_bool(TRUE);
  g_autoptr(FlMethodResponse) response =
      FL_METHOD_RESPONSE(fl_method_success_response_new(result));
  fl_method_call_respond(method_call, response, nullptr);
}

void on_file_chooser_response(GtkNativeDialog* native,
                              gint response_id,
                              gpointer user_data) {
  auto* request = static_cast<FileChooserRequest*>(user_data);

  g_autoptr(FlValue) result = nullptr;
  if (response_id == GTK_RESPONSE_ACCEPT) {
    g_autofree gchar* filename =
        gtk_file_chooser_get_filename(GTK_FILE_CHOOSER(native));
    result = filename != nullptr ? fl_value_new_string(filename)
                                 : fl_value_new_null();
  } else {
    result = fl_value_new_null();
  }

  g_autoptr(FlMethodResponse) response =
      FL_METHOD_RESPONSE(fl_method_success_response_new(result));
  fl_method_call_respond(request->method_call, response, nullptr);

  g_object_unref(request->method_call);
  g_object_unref(request->dialog);
  delete request;
}

void read_chooser_args(FlMethodCall* method_call,
                       const gchar** title,
                       const gchar** initial_directory) {
  FlValue* args = fl_method_call_get_args(method_call);
  if (args == nullptr || fl_value_get_type(args) != FL_VALUE_TYPE_MAP) {
    return;
  }

  FlValue* title_value = fl_value_lookup_string(args, "title");
  if (title_value != nullptr &&
      fl_value_get_type(title_value) == FL_VALUE_TYPE_STRING) {
    const gchar* custom_title = fl_value_get_string(title_value);
    if (custom_title != nullptr && custom_title[0] != '\0') {
      *title = custom_title;
    }
  }

  FlValue* initial_value = fl_value_lookup_string(args, "initialDirectory");
  if (initial_value != nullptr &&
      fl_value_get_type(initial_value) == FL_VALUE_TYPE_STRING) {
    *initial_directory = fl_value_get_string(initial_value);
  }
}

void show_file_chooser(FlMethodCall* method_call,
                       GtkFileChooserNative* dialog,
                       const gchar* initial_directory) {
  gtk_native_dialog_set_modal(GTK_NATIVE_DIALOG(dialog), TRUE);

  if (initial_directory != nullptr && initial_directory[0] != '\0' &&
      g_file_test(initial_directory, G_FILE_TEST_IS_DIR)) {
    gtk_file_chooser_set_current_folder(GTK_FILE_CHOOSER(dialog),
                                        initial_directory);
  }

  auto* request = new FileChooserRequest{
      FL_METHOD_CALL(g_object_ref(method_call)),
      dialog,
  };
  g_signal_connect(dialog, "response", G_CALLBACK(on_file_chooser_response),
                   request);
  gtk_native_dialog_show(GTK_NATIVE_DIALOG(dialog));
}

void handle_pick_directory(FlMethodCall* method_call, GtkWindow* window) {
  const gchar* title = kDefaultDirectoryPickerTitle;
  const gchar* initial_directory = nullptr;
  read_chooser_args(method_call, &title, &initial_directory);

  GtkFileChooserNative* dialog = gtk_file_chooser_native_new(
      title, window, GTK_FILE_CHOOSER_ACTION_SELECT_FOLDER, "Выбрать",
      "Отмена");
  show_file_chooser(method_call, dialog, initial_directory);
}

void handle_pick_backup_file(FlMethodCall* method_call, GtkWindow* window) {
  const gchar* title = kDefaultFilePickerTitle;
  const gchar* initial_directory = nullptr;
  read_chooser_args(method_call, &title, &initial_directory);

  GtkFileChooserNative* dialog = gtk_file_chooser_native_new(
      title, window, GTK_FILE_CHOOSER_ACTION_OPEN, "Выбрать", "Отмена");

  GtkFileFilter* backup_filter = gtk_file_filter_new();
  gtk_file_filter_set_name(backup_filter, "Резервные копии Desks (*.db)");
  gtk_file_filter_add_pattern(backup_filter, "*.db");
  gtk_file_filter_add_pattern(backup_filter, "*.sqlite");
  gtk_file_filter_add_pattern(backup_filter, "*.sqlite3");
  gtk_file_filter_add_pattern(backup_filter, "app.db.pre-*Z");
  gtk_file_filter_add_pattern(backup_filter, "app.db.pre-*[0-9]");
  gtk_file_chooser_add_filter(GTK_FILE_CHOOSER(dialog), backup_filter);

  GtkFileFilter* all_filter = gtk_file_filter_new();
  gtk_file_filter_set_name(all_filter, "Все файлы");
  gtk_file_filter_add_pattern(all_filter, "*");
  gtk_file_chooser_add_filter(GTK_FILE_CHOOSER(dialog), all_filter);

  show_file_chooser(method_call, dialog, initial_directory);
}

void on_method_call(FlMethodChannel* /*channel*/,
                    FlMethodCall* method_call,
                    gpointer user_data) {
  GtkWindow* window = GTK_WINDOW(user_data);
  const gchar* method = fl_method_call_get_name(method_call);

  if (std::strcmp(method, "openUrl") == 0) {
    handle_open_url(method_call, window);
  } else if (std::strcmp(method, "pickDirectory") == 0) {
    handle_pick_directory(method_call, window);
  } else if (std::strcmp(method, "pickBackupFile") == 0) {
    handle_pick_backup_file(method_call, window);
  } else {
    g_autoptr(FlMethodResponse) response =
        FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
    fl_method_call_respond(method_call, response, nullptr);
  }
}

}  // namespace

FlMethodChannel* desks_desktop_channel_register(FlBinaryMessenger* messenger,
                                                GtkWindow* window) {
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  FlMethodChannel* channel =
      fl_method_channel_new(messenger, kChannelName, FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(
      channel, on_method_call, g_object_ref(window), g_object_unref);
  return channel;
}
