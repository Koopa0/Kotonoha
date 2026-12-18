import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let initialSize = NSSize(width: 1024, height: 760)
    self.contentViewController = flutterViewController
    self.setContentSize(initialSize)
    self.minSize = NSSize(width: 420, height: 620)
    self.title = "言の葉 · Kotonoha"
    self.titleVisibility = .visible
    self.center()
    self.setFrameAutosaveName("KotonohaMainWindow")

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
