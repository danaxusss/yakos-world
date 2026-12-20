#ifndef RUNNER_KID_LOCK_H_
#define RUNNER_KID_LOCK_H_

#include <flutter/binary_messenger.h>
#include <windows.h>

// Kid lock: keeps the app fullscreen and on top, blocks the Windows key,
// Alt+Tab, Alt+Esc, Ctrl+Esc and Ctrl+Shift+Esc, and turns Task Manager off
// while it is on. Alt+F4 still closes the app. Dart drives it through the
// "yakos_world/kid_lock" channel (lib/parent/kid_lock.dart).
namespace kid_lock {

// Undoes a Task Manager block left behind by a crash. Call once at start.
void RecoverFromCrash();

// Connects the lock to |window| and listens on the channel.
void Attach(HWND window, flutter::BinaryMessenger* messenger);

// Turns the lock on or off.
void SetLocked(bool locked);

// Turns the lock off and restores the computer. Safe to call many times.
void Release();

}  // namespace kid_lock

#endif  // RUNNER_KID_LOCK_H_
