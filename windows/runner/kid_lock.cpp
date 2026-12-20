#include "kid_lock.h"

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include <memory>
#include <variant>

namespace kid_lock {
namespace {

constexpr wchar_t kPolicyKey[] =
    L"Software\\Microsoft\\Windows\\CurrentVersion\\Policies\\System";
constexpr wchar_t kPolicyValue[] = L"DisableTaskMgr";
// Remembers that we, not an administrator, turned Task Manager off.
constexpr wchar_t kMarkerKey[] = L"Software\\YakosWorld";
constexpr wchar_t kMarkerValue[] = L"KidLockDisabledTaskMgr";

HWND g_window = nullptr;
HHOOK g_hook = nullptr;
bool g_locked = false;
LONG_PTR g_saved_style = 0;
WINDOWPLACEMENT g_saved_placement{sizeof(WINDOWPLACEMENT)};
std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> g_channel;

bool KeyDown(int vk) { return (GetAsyncKeyState(vk) & 0x8000) != 0; }

LRESULT CALLBACK KeyboardProc(int code, WPARAM wparam, LPARAM lparam) {
  if (code == HC_ACTION && g_locked) {
    const auto* key = reinterpret_cast<const KBDLLHOOKSTRUCT*>(lparam);
    const bool alt = (key->flags & LLKHF_ALTDOWN) != 0;
    bool block = false;
    switch (key->vkCode) {
      case VK_LWIN:
      case VK_RWIN:
        block = true;  // Start menu and every Win+key shortcut.
        break;
      case VK_TAB:
        block = alt;  // Alt+Tab
        break;
      case VK_ESCAPE:
        // Alt+Esc, Ctrl+Esc (Start) and Ctrl+Shift+Esc (Task Manager).
        block = alt || KeyDown(VK_CONTROL);
        break;
    }
    if (block) return 1;
  }
  return CallNextHookEx(g_hook, code, wparam, lparam);
}

DWORD ReadDword(HKEY root, const wchar_t* key, const wchar_t* value) {
  DWORD data = 0;
  DWORD size = sizeof(data);
  if (RegGetValueW(root, key, value, RRF_RT_REG_DWORD, nullptr, &data,
                   &size) != ERROR_SUCCESS) {
    return 0;
  }
  return data;
}

void WriteDword(const wchar_t* key, const wchar_t* value, DWORD data) {
  HKEY handle;
  if (RegCreateKeyExW(HKEY_CURRENT_USER, key, 0, nullptr, 0, KEY_SET_VALUE,
                      nullptr, &handle, nullptr) != ERROR_SUCCESS) {
    return;
  }
  RegSetValueExW(handle, value, 0, REG_DWORD,
                 reinterpret_cast<const BYTE*>(&data), sizeof(data));
  RegCloseKey(handle);
}

void DeleteValue(const wchar_t* key, const wchar_t* value) {
  RegDeleteKeyValueW(HKEY_CURRENT_USER, key, value);
}

void BlockTaskManager() {
  // Leave an administrator's own setting alone.
  if (ReadDword(HKEY_CURRENT_USER, kPolicyKey, kPolicyValue) == 1) return;
  WriteDword(kMarkerKey, kMarkerValue, 1);
  WriteDword(kPolicyKey, kPolicyValue, 1);
}

void UnblockTaskManager() {
  if (ReadDword(HKEY_CURRENT_USER, kMarkerKey, kMarkerValue) != 1) return;
  DeleteValue(kPolicyKey, kPolicyValue);
  DeleteValue(kMarkerKey, kMarkerValue);
}

void Lock() {
  if (g_locked || g_window == nullptr) return;
  g_locked = true;

  g_saved_style = GetWindowLongPtr(g_window, GWL_STYLE);
  GetWindowPlacement(g_window, &g_saved_placement);

  MONITORINFO monitor{sizeof(MONITORINFO)};
  GetMonitorInfo(MonitorFromWindow(g_window, MONITOR_DEFAULTTONEAREST),
                 &monitor);
  const RECT& r = monitor.rcMonitor;
  const bool visible = IsWindowVisible(g_window) != FALSE;
  SetWindowLongPtr(g_window, GWL_STYLE,
                   (g_saved_style & ~WS_OVERLAPPEDWINDOW) | WS_POPUP);
  SetWindowPos(g_window, HWND_TOPMOST, r.left, r.top, r.right - r.left,
               r.bottom - r.top,
               SWP_FRAMECHANGED | (visible ? SWP_SHOWWINDOW : SWP_NOACTIVATE));
  if (visible) SetForegroundWindow(g_window);

  if (g_hook == nullptr) {
    g_hook = SetWindowsHookEx(WH_KEYBOARD_LL, KeyboardProc,
                              GetModuleHandle(nullptr), 0);
  }
  BlockTaskManager();
}

void Unlock() {
  if (!g_locked) return;
  g_locked = false;
  if (g_hook != nullptr) {
    UnhookWindowsHookEx(g_hook);
    g_hook = nullptr;
  }
  UnblockTaskManager();
  if (g_window != nullptr && IsWindow(g_window)) {
    SetWindowLongPtr(g_window, GWL_STYLE, g_saved_style);
    SetWindowPos(g_window, HWND_NOTOPMOST, 0, 0, 0, 0,
                 SWP_NOMOVE | SWP_NOSIZE | SWP_FRAMECHANGED);
    SetWindowPlacement(g_window, &g_saved_placement);
  }
}

}  // namespace

void RecoverFromCrash() { UnblockTaskManager(); }

void Attach(HWND window, flutter::BinaryMessenger* messenger) {
  g_window = window;
  g_channel = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "yakos_world/kid_lock",
      &flutter::StandardMethodCodec::GetInstance());
  g_channel->SetMethodCallHandler(
      [](const flutter::MethodCall<flutter::EncodableValue>& call,
         std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
             result) {
        if (call.method_name() == "setLocked") {
          const auto* on = std::get_if<bool>(call.arguments());
          SetLocked(on != nullptr && *on);
          result->Success();
        } else if (call.method_name() == "quit") {
          result->Success();
          Release();
          PostMessage(g_window, WM_CLOSE, 0, 0);
        } else {
          result->NotImplemented();
        }
      });
}

void SetLocked(bool locked) {
  if (locked) {
    Lock();
  } else {
    Unlock();
  }
}

void Release() {
  Unlock();
  UnblockTaskManager();
}

}  // namespace kid_lock
