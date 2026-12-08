import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    // FlutterView 在第一帧之前默认黑底。垫色与 AppTheme 的 scaffold 一致，避免启动闪黑。
    let startupBackground = NSColor(name: NSColor.Name("iSubscribeStartupBackground")) { appearance in
      let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
      if isDark {
        return NSColor.black
      }
      return NSColor(srgbRed: 245.0 / 255.0, green: 245.0 / 255.0, blue: 247.0 / 255.0, alpha: 1)
    }
    self.backgroundColor = startupBackground
    flutterViewController.backgroundColor = startupBackground

    self.contentViewController = flutterViewController
    applyDefaultFrame()

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
    applyDefaultFrame()
  }

  /// 默认窗口外框 1300×900，并在当前屏幕可见区域内居中。放不下时缩小到可见区域。
  private func applyDefaultFrame() {
    let desired = NSSize(width: 1300, height: 900)
    let visible = (screen ?? NSScreen.main)?.visibleFrame
      ?? NSRect(x: 0, y: 0, width: desired.width, height: desired.height)
    let size = NSSize(
      width: min(desired.width, visible.width),
      height: min(desired.height, visible.height)
    )
    let frame = NSRect(
      x: visible.midX - size.width / 2,
      y: visible.midY - size.height / 2,
      width: size.width,
      height: size.height
    )
    setFrame(frame, display: true)
  }
}
