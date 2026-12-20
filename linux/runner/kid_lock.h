#ifndef RUNNER_KID_LOCK_H_
#define RUNNER_KID_LOCK_H_

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>

// Kid lock: fullscreen, kept above other windows, with the keyboard grabbed
// so Super and Alt+Tab do not reach the desktop (X11; Wayland only allows
// fullscreen). Alt+F4 still closes the app. Driven from
// lib/parent/kid_lock.dart through the "yakos_world/kid_lock" channel.
void kid_lock_attach(GtkWindow* window, FlView* view);

#endif  // RUNNER_KID_LOCK_H_
