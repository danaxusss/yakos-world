import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  /// Kid lock: fullscreen, no Dock or menu bar, no Cmd+Tab and no force
  /// quit. Cmd+Q still closes the app. Driven from lib/parent/kid_lock.dart.
  private var locked = false
  private var savedFrame = NSRect.zero
  private var savedStyle: NSWindow.StyleMask = []
  private var kidLockChannel: FlutterMethodChannel?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    let channel = FlutterMethodChannel(
      name: "yakos_world/kid_lock",
      binaryMessenger: flutterViewController.engine.binaryMessenger)
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "setLocked":
        self?.setLocked((call.arguments as? Bool) ?? false)
        result(nil)
      case "quit":
        result(nil)
        self?.setLocked(false)
        NSApp.terminate(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    kidLockChannel = channel

    super.awakeFromNib()

    #if !DEBUG
      // Release builds open locked; Dart turns it off if a parent chose so.
      DispatchQueue.main.async { [weak self] in self?.setLocked(true) }
    #endif
  }

  // A borderless window must say it can take the keyboard.
  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { true }

  func setLocked(_ on: Bool) {
    if on == locked { return }
    locked = on
    if on {
      savedFrame = frame
      savedStyle = styleMask
      NSApp.presentationOptions = [
        .hideDock, .hideMenuBar, .disableProcessSwitching, .disableForceQuit,
        .disableHideApplication, .disableAppleMenu,
      ]
      styleMask = [.borderless]
      if let screen = screen ?? NSScreen.main {
        setFrame(screen.frame, display: true)
      }
      level = .floating
      NSApp.activate(ignoringOtherApps: true)
      makeKeyAndOrderFront(nil)
    } else {
      level = .normal
      styleMask = savedStyle
      setFrame(savedFrame, display: true)
      NSApp.presentationOptions = []
    }
  }
}
