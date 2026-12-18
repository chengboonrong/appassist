import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)
    self.setContentSize(NSSize(width: 412, height: 915)) // phone-like logical size for the spike

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
