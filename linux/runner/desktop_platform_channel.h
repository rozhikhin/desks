#ifndef FLUTTER_DESKS_DESKTOP_PLATFORM_CHANNEL_H_
#define FLUTTER_DESKS_DESKTOP_PLATFORM_CHANNEL_H_

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>

// Registers the `ru.itwk.desks/desktop` method channel for opening HTTPS URLs
// (`gtk_show_uri_on_window`) and picking backup directories
// (`GtkFileChooserNative`).
//
// Caller owns the returned FlMethodChannel reference and must release it with
// `g_object_unref` / `g_clear_object`.
FlMethodChannel* desks_desktop_channel_register(FlBinaryMessenger* messenger,
                                                GtkWindow* window);

#endif  // FLUTTER_DESKS_DESKTOP_PLATFORM_CHANNEL_H_
