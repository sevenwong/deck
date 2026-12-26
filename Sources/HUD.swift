import AppKit

struct HUDItem {
    let number: String        // 角标文字；kind == .none 时为空
    let name: String
    let icon: NSImage?
    let bundleID: String
    let kind: DisplayItem.Kind
    let isRunning: Bool
    init(_ d: DisplayItem) {
        self.number = d.slot.flatMap { KeyTable.label(at: $0) } ?? ""
        self.name = d.name
        self.icon = d.icon
        self.bundleID = d.bundleID
        self.kind = d.kind
        self.isRunning = d.isRunning
    }
}

final class HUDPanel: NSPanel {
    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 200, height: 120),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .screenSaver
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        ignoresMouseEvents = false
        acceptsMouseMovedEvents = true
    }
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class HUDView: NSView {
    // 基准几何（图标 76px、缩放 1.0× 时的像素值），其他尺寸按 scale 等比缩放
    static let iconUnit: CGFloat = 76
    private static let baseItemWidth: CGFloat = 108
    private static let baseIconUnit: CGFloat = 76
    private static let baseFontSize: CGFloat = 12
    private static let baseNameHeight: CGFloat = 16
    private static let baseGap: CGFloat = 4
    private static let baseTopPad: CGFloat = 10
    private static let baseBottomPad: CGFloat = 12
    private static let baseHPad: CGFloat = 20
    private static let baseRowGap: CGFloat = 10
    private static let baseHoverPad: CGFloat = 6
    private static let maxPerRow = 10

    var scale: CGFloat = 1.0 {
        didSet { if oldValue != scale { needsDisplay = true } }
    }

    var theme: HUDTheme = .dark {
        didSet { if oldValue != theme { needsDisplay = true } }
    }

    private var resolvedTheme: HUDTheme {
        guard theme == .system else { return theme }
        let dark = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        return dark ? .dark : .light
    }

    var items: [HUDItem] = [] {
        didSet { hoveredIndex = -1; needsDisplay = true }
    }

    /// 偏好设置预览用
    var demoHoverIndex: Int? { didSet { needsDisplay = true } }

    var onSelect: ((Int) -> Void)?
    var onBackgroundClick: (() -> Void)?
    var onMouseActivity: ((Bool) -> Void)?

    private var hoveredIndex = -1
    private var trackingArea: NSTrackingArea?
    private(set) var mouseInteracted = false
    private(set) var isMouseInside = false

    // MARK: 几何

    private var itemWidth: CGFloat { Self.baseItemWidth * scale }
    private var iconSize: CGFloat { Self.baseIconUnit * scale }
    private var hPad: CGFloat { Self.baseHPad * scale }
    private var topPad: CGFloat { Self.baseTopPad * scale }
    private var bottomPad: CGFloat { Self.baseBottomPad * scale }
    private var nameHeight: CGFloat { Self.baseNameHeight * scale }
    private var gap: CGFloat { Self.baseGap * scale }
    private var rowGap: CGFloat { Self.baseRowGap * scale }
    private var hoverPad: CGFloat { Self.baseHoverPad * scale }
    private var rowUnit: CGFloat { nameHeight + gap + iconSize }
    private var rowCount: Int { max(1, (items.count + Self.maxPerRow - 1) / Self.maxPerRow) }

    var preferredSize: NSSize {
        if items.isEmpty { return NSSize(width: 300, height: 64) }
        let cols = min(items.count, Self.maxPerRow)
        let w = hPad * 2 + CGFloat(cols) * itemWidth
        let h = topPad + bottomPad + CGFloat(rowCount) * rowUnit + CGFloat(rowCount - 1) * rowGap
        return NSSize(width: w, height: h)
    }

    private func cellRect(_ index: Int) -> NSRect {
        let cols = min(items.count, Self.maxPerRow)
        let totalW = hPad * 2 + CGFloat(cols) * itemWidth
        let row = index / Self.maxPerRow
        let col = index % Self.maxPerRow
        let countInRow = min(Self.maxPerRow, items.count - row * Self.maxPerRow)
        let rowWidth = CGFloat(countInRow) * itemWidth
        let rowX = (totalW - rowWidth) / 2
        let rowBottom = bottomPad + CGFloat(rowCount - 1 - row) * (rowUnit + rowGap)
        return NSRect(x: rowX + CGFloat(col) * itemWidth, y: rowBottom,
                      width: itemWidth, height: rowUnit)
    }

    func itemCenterInView(_ index: Int) -> NSPoint {
        let r = cellRect(index)
        return NSPoint(x: r.midX, y: r.minY + nameHeight + gap + iconSize / 2)
    }

    func resetInteraction() {
        mouseInteracted = false
        isMouseInside = false
        hoveredIndex = -1
        needsDisplay = true
    }

    private static let fontCandidates: [CGFloat] = [12, 11, 10]

    private func fittedName(_ name: String, maxWidth: CGFloat) -> NSAttributedString {
        let light = resolvedTheme == .light
        let color = light ? NSColor(calibratedWhite: 0.10, alpha: 0.92)
                          : NSColor(calibratedWhite: 1.0, alpha: 0.9)
        var lastAttrs: [NSAttributedString.Key: Any] = [:]
        for base in Self.fontCandidates {
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: base * scale),
                .foregroundColor: color
            ]
            lastAttrs = attrs
            let s = name as NSString
            if s.size(withAttributes: attrs).width <= maxWidth {
                return NSAttributedString(string: name, attributes: attrs)
            }
        }
        var t = name as NSString
        let ellipsis = "…"
        while t.length > 0 {
            t = t.substring(to: t.length - 1) as NSString
            let candidate = (t as String) + ellipsis
            if (candidate as NSString).size(withAttributes: lastAttrs).width <= maxWidth {
                return NSAttributedString(string: candidate, attributes: lastAttrs)
            }
        }
        return NSAttributedString(string: ellipsis, attributes: lastAttrs)
    }

    // MARK: 绘制

    override func draw(_ dirtyRect: NSRect) {
        let light = resolvedTheme == .light
        let bg = NSBezierPath(roundedRect: bounds, xRadius: 20 * scale, yRadius: 20 * scale)
        (light ? NSColor(calibratedWhite: 0.97, alpha: 0.86)
               : NSColor(calibratedWhite: 0.10, alpha: 0.86)).setFill()
        bg.fill()
        (light ? NSColor(calibratedWhite: 0.0, alpha: 0.12)
               : NSColor(calibratedWhite: 1.0, alpha: 0.14)).setStroke()
        bg.lineWidth = 1
        bg.stroke()

        if items.isEmpty {
            let text = "当前没有可显示的应用"
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 13),
                .foregroundColor: light ? NSColor(calibratedWhite: 0.2, alpha: 1) : NSColor.white
            ]
            let size = (text as NSString).size(withAttributes: attrs)
            (text as NSString).draw(
                at: NSPoint(x: (bounds.width - size.width) / 2,
                            y: (bounds.height - size.height) / 2),
                withAttributes: attrs)
            return
        }

        for (i, item) in items.enumerated() {
            let rect = cellRect(i)
            // 未打开 → 图标和名字半透明
            let alpha: CGFloat = item.isRunning ? 1.0 : 0.38

            let highlightIndex = hoveredIndex >= 0 ? hoveredIndex : (demoHoverIndex ?? -1)
            if i == highlightIndex {
                let cell = NSRect(
                    x: rect.minX + 4 * scale,
                    y: rect.minY - hoverPad,
                    width: itemWidth - 8 * scale,
                    height: rowUnit + hoverPad * 2)
                (light ? NSColor(calibratedWhite: 0.0, alpha: 0.08)
                       : NSColor(calibratedWhite: 1.0, alpha: 0.18)).setFill()
                NSBezierPath(roundedRect: cell, xRadius: 14 * scale, yRadius: 14 * scale).fill()
            }

            let iconRect = NSRect(
                x: rect.midX - iconSize / 2,
                y: rect.minY + nameHeight + gap,
                width: iconSize, height: iconSize)

            if let icon = item.icon {
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current?.cgContext.setAlpha(alpha)
                icon.draw(in: iconRect,
                          from: .zero,
                          operation: .sourceOver,
                          fraction: 1.0,
                          respectFlipped: true,
                          hints: nil)
                NSGraphicsContext.restoreGraphicsState()
            }

            // 角标：kind == .none（没分到键）不画；黑底白字（原样式），未打开整体变淡
            if item.kind != .none && !item.number.isEmpty {
                let badgeSize = 22 * scale
                let badge = NSRect(
                    x: iconRect.minX - 6 * scale,
                    y: iconRect.maxY + 6 * scale - badgeSize,
                    width: badgeSize, height: badgeSize)
                NSColor(calibratedWhite: 0.0, alpha: 0.78).setFill()
                NSBezierPath(roundedRect: badge, xRadius: 6 * scale, yRadius: 6 * scale).fill()
                NSColor(calibratedWhite: 1.0, alpha: 0.16).setStroke()
                let badgeEdge = NSBezierPath(roundedRect: badge, xRadius: 6 * scale, yRadius: 6 * scale)
                badgeEdge.lineWidth = 1
                badgeEdge.stroke()

                let keyAttrs: [NSAttributedString.Key: Any] = [
                    .font: NSFont.boldSystemFont(ofSize: 11 * scale),
                    .foregroundColor: NSColor.white
                ]
                let keySize = (item.number as NSString).size(withAttributes: keyAttrs)
                (item.number as NSString).draw(
                    at: NSPoint(x: badge.midX - keySize.width / 2,
                                y: badge.midY - keySize.height / 2),
                    withAttributes: keyAttrs)
            }

            let maxW = itemWidth - 8 * scale - 12 * scale
            let text = fittedName(item.name, maxWidth: maxW)
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current?.cgContext.setAlpha(alpha)
            let textSize = text.size()
            text.draw(at: NSPoint(
                x: rect.midX - textSize.width / 2,
                y: rect.minY + (nameHeight - textSize.height) / 2))
            NSGraphicsContext.restoreGraphicsState()
        }
    }

    // MARK: 鼠标

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let t = trackingArea { removeTrackingArea(t) }
        let t = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .mouseMoved, .activeAlways, .inVisibleRect],
            owner: self, userInfo: nil)
        addTrackingArea(t)
        trackingArea = t
    }

    private func itemIndex(at point: NSPoint) -> Int? {
        guard !items.isEmpty else { return nil }
        for i in 0..<items.count {
            let r = cellRect(i)
            if point.x >= r.minX, point.x < r.maxX,
               point.y >= r.minY, point.y < r.maxY { return i }
        }
        return nil
    }

    private func setHover(_ index: Int?) {
        let next = index ?? -1
        if next != hoveredIndex { hoveredIndex = next; needsDisplay = true }
    }

    override func mouseEntered(with event: NSEvent) {
        mouseInteracted = true
        isMouseInside = true
        onMouseActivity?(true)
        setHover(itemIndex(at: convert(event.locationInWindow, from: nil)))
    }

    override func mouseMoved(with event: NSEvent) {
        mouseInteracted = true
        isMouseInside = true
        setHover(itemIndex(at: convert(event.locationInWindow, from: nil)))
    }

    override func mouseExited(with event: NSEvent) {
        isMouseInside = false
        setHover(nil)
        onMouseActivity?(false)
    }

    override func mouseDown(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        if let idx = itemIndex(at: p) {
            onSelect?(idx)
        } else {
            onBackgroundClick?()
        }
    }
}

final class HUDController {
    private let panel = HUDPanel()
    private let view = HUDView()
    private var stickyHide = false
    private var previewTimer: Timer?

    /// 点击某个图标（下标）；由外部换算成 bundleID
    var onSelect: ((Int) -> Void)?
    /// 预览用的假数据（外观页）
    var previewItems: [HUDItem]?
    var debugSyntheticCount = 0

    private static let debugNames = [
        "Finder", "Google Chrome", "Visual Studio Code", "TickTick", "iTerm",
        "Safari", "System Settings", "Activity Monitor", "WeChat", "Notes",
        "Music", "Calendar", "Mail", "Photos", "Maps", "Reminders", "Preview",
        "Terminal", "Calculator", "Dictionary"
    ]

    init() {
        panel.contentView = view
        view.onSelect = { [weak self] index in
            guard let self = self, index >= 0, index < self.view.items.count else { return }
            self.hide()
            self.onSelect?(index)
        }
        view.onBackgroundClick = { [weak self] in self?.hide() }
        view.onMouseActivity = { [weak self] inside in
            guard let self = self else { return }
            if !inside && self.stickyHide { self.hide() }
        }
    }

    func show(usePreview: Bool = false) {
        let store = ConfigStore.shared
        let items: [HUDItem]
        if usePreview, let p = previewItems {
            items = p
        } else if debugSyntheticCount > 0 {
            let pool = store.keyPool
            items = (0..<debugSyntheticCount).map { i in
                let d = DisplayItem(bundleID: "__debug_\(i)__",
                                    name: Self.debugNames[i % Self.debugNames.count],
                                    url: nil, icon: nil,
                                    slot: i < pool.count ? pool[i] : nil,
                                    kind: i < pool.count ? .auto : .none, isRunning: true)
                return HUDItem(d)
            }
        } else {
            items = RunningAppsTracker.shared.refresh().map(HUDItem.init)
        }
        view.resetInteraction()
        stickyHide = false
        view.items = items
        view.theme = store.hudTheme
        let resolved = store.hudTheme == .system
            ? (NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? HUDTheme.dark : .light)
            : store.hudTheme
        panel.appearance = NSAppearance(named: resolved == .dark ? .darkAqua : .aqua)

        let appearance = store.appearance
        let mouse = NSEvent.mouseLocation
        let mouseScreen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) }
        let screen: NSScreen?
        switch appearance.screen {
        case "main":  screen = NSScreen.screens.first ?? NSScreen.main
        case "focus":
            // 用鼠标所在屏幕作为「当前活跃窗口」的近似（CGWindow 取窗口屏幕较复杂，够用）
            screen = mouseScreen ?? NSScreen.main
        default:      screen = mouseScreen ?? NSScreen.main ?? NSScreen.screens.first
        }
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        let s = CGFloat(min(max(appearance.iconSize, 32), 96)) / HUDView.iconUnit
        view.scale = s
        var size = view.preferredSize
        let maxW = visible.width * 0.96
        let maxH = visible.height * 0.92
        if size.width > maxW || size.height > maxH {
            let k = min(maxW / size.width, maxH / size.height)
            view.scale = s * k
            size = view.preferredSize
        }

        view.frame = NSRect(origin: .zero, size: size)
        panel.setContentSize(size)

        let x = visible.midX - size.width / 2
        let y: CGFloat
        switch appearance.position {
        case "bottom": y = visible.minY + 24
        case "top":    y = visible.maxY - size.height - 24
        default:       y = visible.midY - size.height / 2
        }
        panel.setFrameOrigin(NSPoint(x: x, y: y))

        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.08
            panel.animator().alphaValue = 1
        }
    }

    func preview(duration: TimeInterval = 1.8) {
        show()
        previewTimer?.invalidate()
        previewTimer = Timer.scheduledTimer(withTimeInterval: duration, repeats: false) { [weak self] _ in
            self?.hide()
        }
    }

    func triggerReleased() {
        previewTimer?.invalidate()
        previewTimer = nil
        if view.mouseInteracted && view.isMouseInside {
            stickyHide = true
        } else {
            hide()
        }
    }

    func hide() {
        previewTimer?.invalidate()
        previewTimer = nil
        stickyHide = false
        panel.orderOut(nil)
    }

    var isVisible: Bool { panel.isVisible }

    func itemScreenPoint(_ index: Int) -> NSPoint? {
        guard index >= 0, index < view.items.count else { return nil }
        let p = view.convert(view.itemCenterInView(index), to: nil)
        return panel.convertToScreen(NSRect(origin: p, size: .zero)).origin
    }

    var currentItems: [HUDItem] { view.items }
    var currentScale: CGFloat { view.scale }
}
