import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController.init()
    // Shown until the first frame instead of black; matches the iOS launch screen.
    flutterViewController.backgroundColor = NSColor(
      srgbRed: 0x2D / 255, green: 0x2A / 255, blue: 0x49 / 255, alpha: 1)
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    showLaunchSplash(over: flutterViewController)

    super.awakeFromNib()
  }

  // Dart removes it after the first frame: lib/common/utils/launch_splash.dart.
  private func showLaunchSplash(over controller: FlutterViewController) {
    guard let logo = NSImage(named: "LaunchImage") else {
      return
    }
    let splash = NSImageView(image: logo)
    splash.imageScaling = .scaleNone
    splash.frame = controller.view.bounds
    splash.autoresizingMask = [.width, .height]
    controller.view.addSubview(splash)

    FlutterMethodChannel(
      name: "mysterium/launch_splash", binaryMessenger: controller.engine.binaryMessenger
    ).setMethodCallHandler { [weak splash] _, result in
      splash?.removeFromSuperview()
      result(nil)
    }
  }
}
