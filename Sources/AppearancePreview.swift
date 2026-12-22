import AppKit

/// 外观页里的实时预览：一块迷你「屏幕」，HUD 按大小 / 位置画在里面。
final class AppearancePreview: NSView {
    private let hudView = HUDView()
    private var items: [HUDItem] = []
    private var currentAppearance = Appearance()

    private static let bgColors = [
        NSColor(calibratedRed: 0.11, green: 0.13, blue: 0.20, alpha: 1),
        NSColor(calibratedRed: 0.17, green: 0.15, blue: 0.26, alpha: 1),
        NSColor(calibratedRed: 0.08, green: 0.10, blue: 0.15, alpha: 1)
    ]

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        hudView.demoHoverIndex = 1
        addSubview(hudView)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layout() {
        super.layout()
        apply(currentAppearance)
    }

    /// 取当前分配的前 6 项作为预览内容
    func reloadItems() {
        let entries = Array(RunningAppsTracker.shared.refresh().prefix(6))
        items = entries.map(HUDItem.init)
        hudView.demoHoverIndex = items.count > 1 ? 1 : nil
        apply(currentAppearance)
    }

    func apply(_ a: Appearance) {
        currentAppearance = a
        needsDisplay = true

        let W = bounds.width
        let H = bounds.height
        guard W > 10, H > 10 else { return }

        let menuH: CGFloat = 18
        let inset: CGFloat = 8
        let availW = W - inset * 2
        let availH = H - menuH - inset * 2

        hudView.items = items

        let userScale = CGFloat(min(max(a.iconSize, 32), 96)) / HUDView.iconUnit
        hudView.scale = 96.0 / HUDView.iconUnit
        let maxNatural = hudView.preferredSize
        var zoom = min(1, availW / max(maxNatural.width, 1))
        hudView.scale = userScale * zoom
        var size = hudView.preferredSize
        if size.width > availW || size.height > availH {
            let k = min(availW / size.width, availH / size.height)
            zoom *= k
            hudView.scale = userScale * zoom
            size = hudView.preferredSize
        }

        let x = inset + (availW - size.width) / 2
        let y: CGFloat
        switch a.position {
        case "bottom": y = inset + 4
        case "top":    y = inset + availH - size.height - 4
        default:       y = inset + (availH - size.height) / 2
        }
        hudView.frame = NSRect(origin: NSPoint(x: x, y: y), size: size)
        hudView.needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        let clip = NSBezierPath(roundedRect: bounds, xRadius: 9, yRadius: 9)
        clip.addClip()
        NSGradient(colors: Self.bgColors)?.draw(in: bounds, angle: 140)

        let menuH: CGFloat = 18
        let menu = NSRect(x: 0, y: bounds.height - menuH, width: bounds.width, height: menuH)
        NSColor(calibratedWhite: 0, alpha: 0.28).setFill()
        menu.fill()
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 8.5, weight: .medium),
            .foregroundColor: NSColor(calibratedWhite: 1, alpha: 0.82)
        ]
        let left = "Deck    访达    文件    编辑    显示" as NSString
        left.draw(at: NSPoint(x: 8, y: menu.midY - 5), withAttributes: attrs)

        NSColor(calibratedWhite: 0, alpha: 0.25).setStroke()
        let border = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 9, yRadius: 9)
        border.lineWidth = 1
        border.stroke()
    }
}
