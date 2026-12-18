import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let initialSize = NSSize(width: 1024, height: 760)
    let origin = self.frame.origin
    self.contentViewController = flutterViewController
    self.setFrame(NSRect(origin: origin, size: initialSize), display: true)
    self.minSize = NSSize(width: 420, height: 620)
    self.title = "言の葉 · Kotonoha"
    self.titleVisibility = .visible

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
