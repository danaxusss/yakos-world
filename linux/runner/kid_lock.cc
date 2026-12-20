#include "kid_lock.h"

#include <gdk/gdkkeysyms.h>

namespace {

GtkWindow* g_window = nullptr;
GdkSeat* g_seat = nullptr;
bool g_locked = false;
FlMethodChannel* g_channel = nullptr;

void grab_keyboard() {
  if (!g_locked || g_seat != nullptr) return;
  GdkWindow* gdk_window = gtk_widget_get_window(GTK_WIDGET(g_window));
  if (gdk_window == nullptr || !gdk_window_is_viewable(gdk_window)) return;
  GdkSeat* seat = gdk_display_get_default_seat(gdk_display_get_default());
  if (gdk_seat_grab(seat, gdk_window, GDK_SEAT_CAPABILITY_KEYBOARD, TRUE,
                    nullptr, nullptr, nullptr,
                    nullptr) == GDK_GRAB_SUCCESS) {
    g_seat = seat;
  }
}

void release_keyboard() {
  if (g_seat == nullptr) return;
  gdk_seat_ungrab(g_seat);
  g_seat = nullptr;
}

void set_locked(bool locked) {
  if (locked == g_locked) return;
  g_locked = locked;
  if (locked) {
    gtk_window_fullscreen(g_window);
    gtk_window_set_keep_above(g_window, TRUE);
    grab_keyboard();
  } else {
    release_keyboard();
    gtk_window_set_keep_above(g_window, FALSE);
    gtk_window_unfullscreen(g_window);
  }
}

// The grab keeps the window manager from seeing Alt+F4, so close here.
gboolean on_key_press(GtkWidget*, GdkEventKey* event, gpointer) {
  if (g_locked && event->keyval == GDK_KEY_F4 &&
      (event->state & GDK_MOD1_MASK) != 0) {
    set_locked(false);
    gtk_window_close(g_window);
    return TRUE;
  }
  return FALSE;
}

// Grabs only work on a visible window; retry when it is shown or focused.
gboolean on_shown(GtkWidget*, GdkEvent*, gpointer) {
  grab_keyboard();
  return FALSE;
}

void on_method_call(FlMethodChannel* channel, FlMethodCall* call, gpointer) {
  const gchar* method = fl_method_call_get_name(call);
  g_autoptr(FlMethodResponse) response = nullptr;
  if (g_strcmp0(method, "setLocked") == 0) {
    FlValue* args = fl_method_call_get_args(call);
    set_locked(args != nullptr && fl_value_get_type(args) == FL_VALUE_TYPE_BOOL &&
               fl_value_get_bool(args));
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else if (g_strcmp0(method, "quit") == 0) {
    set_locked(false);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
    fl_method_call_respond(call, response, nullptr);
    gtk_window_close(g_window);
    return;
  } else {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }
  fl_method_call_respond(call, response, nullptr);
}

}  // namespace

void kid_lock_attach(GtkWindow* window, FlView* view) {
  g_window = window;
  g_signal_connect(window, "key-press-event", G_CALLBACK(on_key_press),
                   nullptr);
  g_signal_connect(window, "map-event", G_CALLBACK(on_shown), nullptr);
  g_signal_connect(window, "focus-in-event", G_CALLBACK(on_shown), nullptr);

  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  FlBinaryMessenger* messenger =
      fl_engine_get_binary_messenger(fl_view_get_engine(view));
  g_channel = fl_method_channel_new(messenger, "yakos_world/kid_lock",
                                    FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(g_channel, on_method_call, nullptr,
                                            nullptr);
#ifdef NDEBUG
  // Release builds open locked; Dart turns it off if a parent chose so.
  set_locked(true);
#endif
}
