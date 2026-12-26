import AppKit

// MARK: - 色板：严格对齐 Deck 1.38 UI 规范的浅/深色 Design Tokens

enum DeckPalette {
    static func rgb(_ r: UInt8, _ g: UInt8, _ b: UInt8, _ a: CGFloat = 1) -> NSColor {
        NSColor(srgbRed: CGFloat(r) / 255, green: CGFloat(g) / 255, blue: CGFloat(b) / 255, alpha: a)
    }

    static var isDark: Bool {
        NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    }

    private static func pick(_ light: NSColor, _ dark: NSColor) -> NSColor {
        isDark ? dark : light
    }

    /// 应用列表彩色图标底（对齐设计稿的彩色色块）
    static func tile(_ name: String) -> NSColor {
        let colors = [rgb(0, 122, 255), rgb(40, 180, 76), rgb(255, 149, 0),
                      rgb(175, 82, 222), rgb(88, 86, 214), rgb(90, 200, 250),
                      rgb(255, 59, 48), rgb(52, 199, 89)]
        var h: UInt64 = 5381
        for s in name.unicodeScalars { h = h &* 33 &+ UInt64(s.value) }
        return colors[Int(h % UInt64(colors.count))]
    }

    static var canvas: NSColor      { pick(rgb(232, 233, 237), rgb(24, 24, 26)) }       // #e8e9ed / #18181a
    static var winBG: NSColor       { pick(rgb(245, 245, 247), rgb(28, 28, 30)) }       // #f5f5f7 / #1c1c1e
    static var titleTop: NSColor    { pick(rgb(240, 240, 243), rgb(44, 44, 46)) }       // #f0f0f3 / #2c2c2e
    static var titleBottom: NSColor { pick(rgb(231, 231, 235), rgb(38, 38, 40)) }       // #e7e7eb / #262628
    static var card: NSColor        { pick(.white, rgb(44, 44, 46)) }                   // #ffffff / #2c2c2e
    static var cardBorder: NSColor  { pick(rgb(0, 0, 0, 0.08), rgb(255, 255, 255, 0.10)) }
    static var divider: NSColor     { pick(rgb(0, 0, 0, 0.06), rgb(255, 255, 255, 0.08)) }
    static var text: NSColor        { pick(rgb(29, 29, 31), rgb(245, 245, 247)) }       // #1d1d1f / #f5f5f7
    static var sub: NSColor         { pick(rgb(110, 110, 115), rgb(161, 161, 166)) }    // #6e6e73 / #a1a1a6
    static var muted: NSColor       { pick(rgb(142, 142, 147), rgb(142, 142, 147)) }    // #8e8e93
    static var blue: NSColor        { rgb(0, 122, 255) }                                // #007aff
    static var blueHover: NSColor   { rgb(0, 107, 224) }                                // #006be0
    static var blueSoft: NSColor    { pick(rgb(235, 244, 255), rgb(0, 122, 255, 0.16)) }
    static var blueBorder: NSColor  { pick(rgb(0, 122, 255, 0.28), rgb(0, 122, 255, 0.40)) }
    static var green: NSColor       { rgb(40, 180, 76) }                                // #28b44c
    static var greenSoft: NSColor   { pick(rgb(234, 249, 238), rgb(40, 180, 76, 0.16)) }
    static var amber: NSColor       { rgb(217, 119, 6) }                                // #d97706
    static var amberSoft: NSColor   { pick(rgb(254, 246, 230), rgb(217, 119, 6, 0.18)) }
    static var amberBorder: NSColor { pick(rgb(217, 119, 6, 0.30), rgb(217, 119, 6, 0.40)) }
    static var amberText: NSColor   { pick(rgb(120, 53, 15), rgb(251, 191, 36)) }       // #78350f / #fbbf24
    static var red: NSColor         { rgb(255, 59, 48) }                                // #ff3b30
    static var redSoft: NSColor     { pick(rgb(255, 240, 239), rgb(255, 59, 48, 0.16)) }
    static var redBorder: NSColor   { pick(rgb(255, 59, 48, 0.25), rgb(255, 59, 48, 0.40)) }
    static var fill: NSColor        { pick(rgb(236, 236, 239), rgb(58, 58, 60)) }       // #ececef / #3a3a3c
    static var segTrack: NSColor    { pick(rgb(242, 242, 245), rgb(44, 44, 46)) }       // #f2f2f5 / #2c2c2e
    static var kbdBox: NSColor      { pick(rgb(249, 249, 251), rgb(36, 36, 40)) }       // #f9f9fb / #242428
    static var keyOff: NSColor      { pick(rgb(234, 234, 239), rgb(58, 58, 60)) }       // #eaeaef / #3a3a3c
    static var keyOffText: NSColor  { pick(rgb(169, 169, 178), rgb(142, 142, 147)) }
    static var trigIdle: NSColor    { pick(rgb(250, 250, 252), rgb(44, 44, 46)) }       // #fafafc / #2c2c2e
    static var tagAutoBG: NSColor   { pick(rgb(239, 239, 244), rgb(58, 58, 60)) }       // #efeff4 / #3a3a3c
    static var tagAutoText: NSColor { pick(rgb(99, 99, 102), rgb(161, 161, 166)) }
    static var switchOff: NSColor   { pick(rgb(209, 209, 214), rgb(72, 72, 74)) }       // #d1d1d6 / #48484a
    static var stageTop      = rgb(37, 41, 54)                                 // #252936
    static var stageBottom   = rgb(22, 24, 34)                                 // #161822
    static var hudBar        = rgb(36, 36, 40, 0.86)
    static var hudBorder     = rgb(255, 255, 255, 0.14)
    static var lightRed      = rgb(255, 95, 87)     // #ff5f57
    static var lightYellow   = rgb(254, 188, 46)    // #febc2e
    static var lightGreen    = rgb(40, 200, 64)     // #28c840

    // 36 键左右手分区（左手蓝 / 右手绿）
    static var leftKeySoft: NSColor  { pick(rgb(235, 244, 255), rgb(0, 122, 255, 0.18)) }
    static var leftKeyText: NSColor  { pick(rgb(0, 81, 179), rgb(108, 180, 255)) }    // #0051b3
    static var rightKeySoft: NSColor { pick(rgb(240, 253, 244), rgb(40, 180, 76, 0.18)) }
    static var rightKeyText: NSColor { pick(rgb(22, 101, 52), rgb(110, 231, 160)) }   // #166534
    static var leftKeyTop    = rgb(0, 122, 255)
    static var leftKeyBot    = rgb(0, 107, 224)
    static var rightKeyTop   = rgb(40, 180, 76)
    static var rightKeyBot   = rgb(32, 155, 64)

    // 键帽渐变端点（占用总览）
    static let alphaKeyTop   = rgb(26, 136, 255)    // #1a88ff
    static let alphaKeyBot   = rgb(0, 112, 236)     // #0070ec
    static let numKeyTop     = rgb(50, 199, 89)     // #32c759
    static let numKeyBot     = rgb(36, 173, 73)     // #24ad49
    static let pinKeyTop     = rgb(45, 45, 48)      // #2d2d30
    static let pinKeyBot     = rgb(29, 29, 31)      // #1d1d1f
}

func drawVerticalGradient(_ top: NSColor, _ bottom: NSColor, in rect: NSRect, radius: CGFloat = 0) {
    let path = radius > 0
        ? NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
        : NSBezierPath(rect: rect)
    NSGraphicsContext.saveGraphicsState()
    path.addClip()
    NSGradient(starting: top, ending: bottom)?.draw(in: rect, angle: -90)
    NSGraphicsContext.restoreGraphicsState()
}

func drawRoundRect(_ rect: NSRect, radius: CGFloat, fill: NSColor?, stroke: NSColor? = nil, lineWidth: CGFloat = 0.5) {
    let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    if let fill = fill { fill.setFill(); path.fill() }
    if let stroke = stroke {
        stroke.setStroke(); path.lineWidth = lineWidth; path.stroke()
    }
}

func drawCentered(_ text: String, in rect: NSRect, font: NSFont, color: NSColor) {
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
    let s = text as NSString
    let sz = s.size(withAttributes: attrs)
    s.draw(at: NSPoint(x: rect.midX - sz.width / 2, y: rect.midY - sz.height / 2), withAttributes: attrs)
}

func drawLeft(_ text: String, in rect: NSRect, font: NSFont, color: NSColor) {
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
    (text as NSString).draw(at: NSPoint(x: rect.minX, y: rect.midY - font.pointSize * 0.62), withAttributes: attrs)
}

class DeckFlippedView: NSView {
    override var isFlipped: Bool { true }
    var drawCallback: (() -> Void)?
    override func draw(_ dirtyRect: NSRect) { drawCallback?() }
}

final class DeckClickableView: DeckFlippedView {
    var onClick: (() -> Void)?
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
    override func mouseUp(with event: NSEvent) { onClick?() }
}

// MARK: - 自绘按钮

final class DeckButton: NSControl {
    enum Style {
        case normal, primary, ghost, danger, recording
        case pill(active: Bool)
        case fpill(active: Bool)
        case pinAction
        case keepTemp
    }

    var style: Style = .normal {
        didSet { needsDisplay = true }
    }
    var titleText: String = "" {
        didSet { needsDisplay = true }
    }
    var fontSize: CGFloat = 11.5
    var onClick: (() -> Void)?
    private var hover = false
    private var tracking: NSTrackingArea?

    override var isFlipped: Bool { true }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let t = tracking { removeTrackingArea(t) }
        let t = NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeInKeyWindow], owner: self, userInfo: nil)
        addTrackingArea(t); tracking = t
    }
    override func mouseEntered(with event: NSEvent) { hover = true; needsDisplay = true }
    override func mouseExited(with event: NSEvent) { hover = false; needsDisplay = true }
    override func mouseUp(with event: NSEvent) {
        guard bounds.contains(convert(event.locationInWindow, from: nil)) else { return }
        onClick?()
        if let a = action { NSApp.sendAction(a, to: target, from: self) }
    }

    private var isActivePill: Bool {
        if case .pill(true) = style { return true }
        if case .fpill(true) = style { return true }
        return false
    }

    override func draw(_ dirtyRect: NSRect) {
        let r = bounds.insetBy(dx: 0.25, dy: 0.25)
        var fill: NSColor? = nil
        var stroke: NSColor? = nil
        var text: NSColor = DeckPalette.text
        var radius: CGFloat = 7
        var weight: NSFont.Weight = .medium

        switch style {
        case .normal:
            fill = hover ? DeckPalette.fill : DeckPalette.card
            stroke = DeckPalette.cardBorder
            radius = 7
        case .primary:
            fill = hover ? DeckPalette.blueHover : DeckPalette.blue
            text = .white
            radius = 7
            weight = .medium
        case .ghost:
            fill = hover ? DeckPalette.fill : .clear
            text = hover ? DeckPalette.text : DeckPalette.sub
            radius = 6
        case .danger:
            fill = DeckPalette.redSoft
            stroke = DeckPalette.redBorder
            text = DeckPalette.red
        case .recording:
            fill = DeckPalette.blueSoft
            stroke = DeckPalette.blue
            text = DeckPalette.blue
            radius = 7
        case .pill(let active):
            fill = active ? DeckPalette.blueSoft : (hover ? DeckPalette.fill : DeckPalette.card)
            stroke = active ? DeckPalette.blue : DeckPalette.cardBorder
            text = active ? DeckPalette.blue : DeckPalette.text
            radius = 8
            weight = active ? .semibold : .medium
        case .fpill(let active):
            fill = active ? DeckPalette.card : (hover ? DeckPalette.fill : .clear)
            text = active ? DeckPalette.text : DeckPalette.sub
            radius = 6
            weight = active ? .semibold : .medium
        case .pinAction:
            fill = DeckPalette.blueSoft
            stroke = DeckPalette.blueBorder
            text = DeckPalette.blue
        case .keepTemp:
            fill = DeckPalette.card
            stroke = DeckPalette.blueBorder
            text = DeckPalette.blue
            radius = 7
        }
        var isRecording = false
        if case .recording = style { isRecording = true }
        drawRoundRect(r, radius: radius, fill: fill, stroke: stroke,
                      lineWidth: isActivePill ? 1.0 : (isRecording ? 1.5 : 0.5))
        let font = NSFont.systemFont(ofSize: fontSize, weight: weight)
        drawCentered(titleText, in: r, font: font, color: text)
    }
}

// MARK: - 自绘开关

final class DeckSwitch: NSControl {
    var isOn: Bool = false { didSet { needsDisplay = true } }
    override var isFlipped: Bool { true }

    override func mouseUp(with event: NSEvent) {
        isOn.toggle()
        if let a = action { NSApp.sendAction(a, to: target, from: self) }
    }

    override func draw(_ dirtyRect: NSRect) {
        let track = bounds.insetBy(dx: 0.5, dy: 0.5)
        drawRoundRect(track, radius: track.height / 2,
                      fill: isOn ? DeckPalette.blue : DeckPalette.switchOff)
        let knobSize: CGFloat = 17
        let knobX: CGFloat = isOn ? track.maxX - knobSize - 2 : track.minX + 2
        let knob = NSRect(x: knobX, y: track.midY - knobSize / 2, width: knobSize, height: knobSize)
        let shadow = NSShadow()
        shadow.shadowColor = DeckPalette.rgb(0, 0, 0, 0.22)
        shadow.shadowBlurRadius = 2
        shadow.shadowOffset = NSSize(width: 0, height: -1)
        NSGraphicsContext.saveGraphicsState()
        shadow.set()
        NSColor.white.setFill()
        NSBezierPath(ovalIn: knob).fill()
        NSGraphicsContext.restoreGraphicsState()
    }
}

// MARK: - 白卡片

final class DeckCard: DeckFlippedView {
    var cornerRadius: CGFloat = 11
    override func draw(_ dirtyRect: NSRect) {
        let r = bounds.insetBy(dx: 0.25, dy: 0.25)
        drawRoundRect(r, radius: cornerRadius, fill: DeckPalette.card,
                      stroke: DeckPalette.cardBorder, lineWidth: 0.5)
    }
}

// MARK: - 键盘预览（严格对齐 .key-cap 各状态颜色）

final class DeckKeyboardStrip: DeckFlippedView {
    enum Style { case pool, occupancy }
    var style: Style = .pool
    var enabledSlots: Set<Int> = []
    var pinnedSlots: Set<Int> = []
    var autoSlots: Set<Int> = []

    private let keyW: CGFloat = 30
    private let keyH: CGFloat = 30
    private let gap: CGFloat = 5
    private let rowGap: CGFloat = 5

    override func draw(_ dirtyRect: NSRect) {
        let totalW = CGFloat(10) * keyW + CGFloat(9) * gap
        let startX = (bounds.width - totalW) / 2
        for (rowIndex, range) in KeyTable.rows.enumerated() {
            let y = CGFloat(rowIndex) * (keyH + rowGap) + 2
            for i in range.0..<range.1 {
                let def = KeyTable.all[i]
                let col = i - (rowIndex == 0 ? 0 : (rowIndex == 1 ? 10 : (rowIndex == 2 ? 20 : 29)))
                let x = startX + CGFloat(col) * (keyW + gap)
                let rect = NSRect(x: x, y: y, width: keyW, height: keyH)
                let r: CGFloat = 6

                let stroke = DeckPalette.cardBorder
                var text = DeckPalette.keyOffText
                var isGradient = false
                var gradTop = DeckPalette.leftKeyTop
                var gradBot = DeckPalette.leftKeyBot
                var softFill: NSColor? = nil
                var softStroke: NSColor? = nil

                if style == .pool {
                    // 规范图 2：左手区蓝 / 右手区绿；数字实色，字母浅底描边
                    if enabledSlots.contains(i) {
                        if def.isDigit {
                            isGradient = true
                            gradTop = def.isLeft ? DeckPalette.leftKeyTop : DeckPalette.rightKeyTop
                            gradBot = def.isLeft ? DeckPalette.leftKeyBot : DeckPalette.rightKeyBot
                            text = .white
                        } else {
                            softFill = def.isLeft ? DeckPalette.leftKeySoft : DeckPalette.rightKeySoft
                            softStroke = def.isLeft ? DeckPalette.blue : DeckPalette.green
                            text = def.isLeft ? DeckPalette.leftKeyText : DeckPalette.rightKeyText
                        }
                    } else {
                        drawRoundRect(rect, radius: r, fill: DeckPalette.keyOff, stroke: stroke)
                    }
                } else {
                    if pinnedSlots.contains(i) {
                        isGradient = true
                        gradTop = DeckPalette.pinKeyTop; gradBot = DeckPalette.pinKeyBot
                        text = .white
                    } else if autoSlots.contains(i) {
                        drawRoundRect(rect, radius: r, fill: DeckPalette.blueSoft,
                                      stroke: DeckPalette.blueBorder, lineWidth: 0.5)
                        text = DeckPalette.blue
                    } else {
                        drawRoundRect(rect, radius: r, fill: DeckPalette.card,
                                      stroke: DeckPalette.cardBorder, lineWidth: 0.5)
                        text = DeckPalette.sub
                    }
                }
                if isGradient {
                    drawVerticalGradient(gradTop, gradBot, in: rect, radius: r)
                    drawRoundRect(rect, radius: r, fill: nil, stroke: stroke, lineWidth: 0.5)
                } else if let sf = softFill {
                    drawRoundRect(rect, radius: r, fill: sf, stroke: softStroke, lineWidth: 1.2)
                }
                drawCentered(def.label, in: rect, font: .boldSystemFont(ofSize: 11.5), color: text)
            }
        }
    }

    static var idealHeight: CGFloat { 4 * 30 + 3 * 5 + 4 }
}

// MARK: - 顶部工具栏（标题栏 + 统一 tabs + 状态胶囊）

final class DeckTopBar: DeckFlippedView {
    var selectedTab: Int = 0 { didSet { needsDisplay = true } }
    var statusText: String = "⌃ 自动分配" { didSet { needsDisplay = true } }
    var onTabSelected: ((Int) -> Void)?
    var onWindowAction: ((String) -> Void)?   // "close" | "minimize" | "zoom"

    private let tabTitles = ["通用", "键位", "外观"]
    private var tabFrames: [NSRect] = []
    private var lightFrames: [NSRect] = []
    private var hoverTab: Int = -1
    private var tracking: NSTrackingArea?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let t = tracking { removeTrackingArea(t) }
        let t = NSTrackingArea(rect: bounds, options: [.mouseMoved, .mouseEnteredAndExited, .activeInKeyWindow], owner: self, userInfo: nil)
        addTrackingArea(t); tracking = t
    }
    override func mouseMoved(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        hoverTab = tabFrames.firstIndex { $0.contains(p) } ?? -1
        needsDisplay = true
    }
    override func mouseExited(with event: NSEvent) { hoverTab = -1; needsDisplay = true }
    override func mouseUp(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        if let i = lightFrames.firstIndex(where: { $0.contains(p) }) {
            onWindowAction?(["close", "minimize", "zoom"][i])
            return
        }
        if let i = tabFrames.firstIndex(where: { $0.contains(p) }), i != selectedTab {
            onTabSelected?(i)
        }
    }
    override func resetCursorRects() {
        for f in tabFrames { addCursorRect(f, cursor: .pointingHand) }
        for f in lightFrames { addCursorRect(f, cursor: .pointingHand) }
    }

    override func draw(_ dirtyRect: NSRect) {
        drawVerticalGradient(DeckPalette.titleTop, DeckPalette.titleBottom, in: bounds)
        DeckPalette.rgb(0, 0, 0, 0.12).setStroke()
        let line = NSBezierPath()
        line.lineWidth = 0.5
        line.move(to: NSPoint(x: 0, y: bounds.height - 0.25))
        line.line(to: NSPoint(x: bounds.width, y: bounds.height - 0.25))
        line.stroke()

        // 红黄绿交通灯（对齐 #ff5f57 / #febc2e / #28c840）
        let lights: [NSColor] = [
            DeckPalette.rgb(255, 95, 87),
            DeckPalette.rgb(254, 188, 46),
            DeckPalette.rgb(40, 200, 64)
        ]
        lightFrames = []
        for (i, c) in lights.enumerated() {
            let dot = NSRect(x: 16 + CGFloat(i) * 20, y: 20, width: 12, height: 12)
            lightFrames.append(dot.insetBy(dx: -4, dy: -4))
            drawRoundRect(dot, radius: 6, fill: c, stroke: DeckPalette.rgb(0, 0, 0, 0.15))
        }

        // 中间 tabs 容器
        let tabW: CGFloat = 68
        let tabH: CGFloat = 26
        let tabsW = CGFloat(tabTitles.count) * tabW + 4 * 2 + 6
        let tabsX = (bounds.width - tabsW) / 2
        let tabsY: CGFloat = 13
        drawRoundRect(NSRect(x: tabsX, y: tabsY, width: tabsW, height: tabH),
                      radius: 9, fill: DeckPalette.fill)

        tabFrames = []
        for (i, title) in tabTitles.enumerated() {
            let x = tabsX + 3 + CGFloat(i) * (tabW + 4)
            let r = NSRect(x: x, y: tabsY + 3, width: tabW, height: tabH - 6)
            tabFrames.append(r)
            let active = i == selectedTab
            if active {
                let sh = NSShadow()
                sh.shadowColor = DeckPalette.rgb(0, 0, 0, 0.10)
                sh.shadowBlurRadius = 3
                sh.shadowOffset = NSSize(width: 0, height: -1)
                NSGraphicsContext.saveGraphicsState(); sh.set()
                drawRoundRect(r, radius: 7, fill: DeckPalette.card,
                              stroke: DeckPalette.cardBorder, lineWidth: 0.5)
                NSGraphicsContext.restoreGraphicsState()
            }
            drawCentered(title, in: r,
                         font: .systemFont(ofSize: 12.5, weight: active ? .semibold : .medium),
                         color: active || hoverTab == i ? DeckPalette.text : DeckPalette.sub)
        }

        // 右侧状态胶囊（绿色圆点 = 权限就绪，授权后仅保留此圆点传递状态）
        let pillW: CGFloat = 104, pillH: CGFloat = 20
        let pill = NSRect(x: bounds.width - pillW - 16, y: (bounds.height - pillH) / 2,
                          width: pillW, height: pillH)
        drawRoundRect(pill, radius: 10, fill: DeckPalette.fill)
        let dot = NSRect(x: pill.minX + 9, y: pill.midY - 3, width: 6, height: 6)
        NSColor.white.setFill(); NSBezierPath(ovalIn: dot).fill()
        DeckPalette.green.setFill(); NSBezierPath(ovalIn: dot.insetBy(dx: 0.5, dy: 0.5)).fill()
        drawLeft(statusText, in: NSRect(x: pill.minX + 20, y: pill.minY, width: pillW - 25, height: pillH),
                 font: .systemFont(ofSize: 11, weight: .medium), color: DeckPalette.sub)
    }
}

// MARK: - 深色 HUD 预览舞台

final class DeckStageCell: DeckFlippedView {
    struct Item {
        let key: String
        let name: String
        let icon: NSImage?
        let kind: String   // "pin" | "auto" | "nobk"
        let closed: Bool
    }
    var item: Item = Item(key: "", name: "", icon: nil, kind: "auto", closed: false)
    var iconSize: CGFloat = 40
    var onClick: (() -> Void)?

    private var hover = false
    private var tracking: NSTrackingArea?
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let t = tracking { removeTrackingArea(t) }
        let t = NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeInKeyWindow], owner: self, userInfo: nil)
        addTrackingArea(t); tracking = t
    }
    override func mouseEntered(with event: NSEvent) { hover = true; needsDisplay = true }
    override func mouseExited(with event: NSEvent) { hover = false; needsDisplay = true }
    override func mouseUp(with event: NSEvent) { onClick?() }

    override func draw(_ dirtyRect: NSRect) {
        if hover {
            drawRoundRect(bounds, radius: 10, fill: DeckPalette.rgb(255, 255, 255, 0.08))
        }
        let icon = NSRect(x: (bounds.width - iconSize) / 2, y: 5, width: iconSize, height: iconSize)
        NSGraphicsContext.saveGraphicsState()
        if item.closed { NSGraphicsContext.current?.cgContext.setAlpha(0.38) }
        drawRoundRect(icon, radius: 10, fill: DeckPalette.rgb(60, 64, 78))
        if let img = item.icon {
            let side: CGFloat = min(icon.width, icon.height) * 0.62
            let ir = NSRect(x: icon.midX - side / 2, y: icon.midY - side / 2, width: side, height: side)
            img.draw(in: ir)
        } else {
            drawCentered(String(item.name.prefix(1)), in: icon,
                         font: .boldSystemFont(ofSize: 16), color: .white)
        }
        NSGraphicsContext.restoreGraphicsState()

        let nameRect = NSRect(x: 0, y: icon.maxY + 4, width: bounds.width, height: 15)
        drawCentered(item.name, in: nameRect, font: .systemFont(ofSize: 10.5, weight: .medium),
                     color: item.closed ? DeckPalette.rgb(255, 255, 255, 0.48) : DeckPalette.rgb(255, 255, 255, 0.90))

        if item.kind != "nobk" && !item.key.isEmpty {
            let badge = NSRect(x: 6, y: 2, width: 20, height: 18)
            switch item.kind {
            case "pin":
                if item.closed {
                    drawRoundRect(badge, radius: 5, fill: DeckPalette.rgb(0, 0, 0, 0.45),
                                  stroke: DeckPalette.rgb(255, 255, 255, 0.55), lineWidth: 1)
                    drawCentered(item.key, in: badge, font: .boldSystemFont(ofSize: 10), color: DeckPalette.rgb(221, 221, 221))
                } else {
                    drawRoundRect(badge, radius: 5, fill: DeckPalette.rgb(17, 17, 17),
                                  stroke: DeckPalette.rgb(255, 255, 255, 0.30), lineWidth: 1)
                    drawCentered(item.key, in: badge, font: .boldSystemFont(ofSize: 10), color: .white)
                }
            case "auto":
                drawRoundRect(badge, radius: 5, fill: DeckPalette.rgb(0, 122, 255, 0.92),
                              stroke: DeckPalette.rgb(255, 255, 255, 0.35), lineWidth: 1)
                drawCentered(item.key, in: badge, font: .boldSystemFont(ofSize: 10), color: .white)
            default: break
            }
        }
    }
}

final class DeckHUDStage: DeckFlippedView {
    var items: [DeckStageCell.Item] = []
    var iconSize: CGFloat = 40
    var position: String = "center"
    var modeLabel: String = "自动分配效果（仅显示已打开应用）"
    var legendItems: [(String, NSColor?, NSColor?, Bool)] = []
    var onCellClick: ((DeckStageCell.Item) -> Void)?
    private var cells: [DeckStageCell] = []

    override func draw(_ dirtyRect: NSRect) {
        drawVerticalGradient(DeckPalette.stageTop, DeckPalette.stageBottom, in: bounds, radius: 12)
    }

    func relayout() {
        cells.forEach { $0.removeFromSuperview() }
        cells.removeAll()
        subviews.forEach { $0.removeFromSuperview() }

        let head = NSTextField(labelWithString: "面板实时预览 · \(modeLabel)")
        head.font = .systemFont(ofSize: 11, weight: .medium)
        head.textColor = DeckPalette.rgb(255, 255, 255, 0.62)
        head.frame = NSRect(x: 16, y: 12, width: bounds.width - 190, height: 16)
        addSubview(head)

        let hint = DeckFlippedView()
        hint.frame = NSRect(x: bounds.width - 224, y: 9, width: 208, height: 22)
        let hintText = "点击图标或直接按对应键体验切换" as NSString
        let hintFont = NSFont.systemFont(ofSize: 10.5, weight: .medium)
        let hintW = hintText.size(withAttributes: [.font: hintFont]).width + 16
        hint.drawCallback = {
            let r = NSRect(x: 208 - hintW, y: 0, width: hintW, height: 20)
            drawRoundRect(r, radius: 6, fill: DeckPalette.rgb(255, 255, 255, 0.1))
            hintText.draw(at: NSPoint(x: r.minX + 8, y: 3),
                          withAttributes: [.font: hintFont, .foregroundColor: NSColor.white])
        }
        addSubview(hint)

        let cellW: CGFloat = 62, cellH: CGFloat = iconSize + 30, gap: CGFloat = 10
        let perRow = max(1, Int((bounds.width - 40) / (cellW + gap)))
        let rows = max(1, Int(ceil(CGFloat(max(1, items.count)) / CGFloat(perRow))))
        let rowGaps = CGFloat(max(0, rows - 1)) * gap
        let barH = CGFloat(rows) * cellH + rowGaps + 26
        let shown = CGFloat(min(items.count, perRow))
        let barW = items.isEmpty ? min(bounds.width - 32, 520)
                                 : min(bounds.width - 32, shown * (cellW + gap) - gap + 32)
        var barY: CGFloat = 38
        let avail = bounds.height - 38 - 34
        if position == "bottom" { barY = 38 + max(0, avail - barH) }
        else if position == "center" { barY = 38 + max(0, (avail - barH) / 2) }
        let bar = DeckFlippedView()
        bar.wantsLayer = true
        bar.layer?.backgroundColor = DeckPalette.hudBar.cgColor
        bar.layer?.cornerRadius = 18
        bar.layer?.borderWidth = 0.5
        bar.layer?.borderColor = DeckPalette.hudBorder.cgColor
        bar.frame = NSRect(x: (bounds.width - barW) / 2, y: barY, width: barW, height: max(barH, cellH + 26))
        addSubview(bar)
        if items.isEmpty {
            let empty = NSTextField(labelWithString: "暂无可显示的应用")
            empty.font = .systemFont(ofSize: 11.5)
            empty.textColor = DeckPalette.rgb(255, 255, 255, 0.5)
            empty.alignment = .center
            empty.frame = NSRect(x: 0, y: (bar.frame.height - 16) / 2, width: barW, height: 16)
            bar.addSubview(empty)
        }

        for (i, item) in items.enumerated() {
            let row = i / perRow, col = i % perRow
            let c = DeckStageCell()
            c.item = item
            c.iconSize = iconSize
            c.frame = NSRect(x: 16 + CGFloat(col) * (cellW + gap), y: 13 + CGFloat(row) * (cellH + gap),
                             width: cellW, height: cellH)
            c.onClick = { [weak self] in self?.onCellClick?(item) }
            bar.addSubview(c)
            cells.append(c)
        }

        if !legendItems.isEmpty {
            let lg = DeckFlippedView()
            lg.frame = NSRect(x: 16, y: bounds.height - 26, width: bounds.width - 32, height: 22)
            let font = NSFont.systemFont(ofSize: 11)
            let color = DeckPalette.rgb(255, 255, 255, 0.65)
            lg.drawCallback = { [self] in
                let widths = legendItems.map { 13 + ($0.0 as NSString).size(withAttributes: [.font: font]).width }
                let total = widths.reduce(0, +) + CGFloat(max(0, legendItems.count - 1)) * 14
                var x = max(0, (lg.bounds.width - total) / 2)
                for (i, item) in legendItems.enumerated() {
                    let dot = NSRect(x: x, y: 7, width: 8, height: 8)
                    if item.3 {
                        let p = NSBezierPath(roundedRect: dot, xRadius: 3, yRadius: 3)
                        p.setLineDash([2, 1.5], count: 2, phase: 0)
                        item.2?.setStroke(); p.lineWidth = 1; p.stroke()
                    } else {
                        drawRoundRect(dot, radius: 3, fill: item.1, stroke: item.2, lineWidth: 1)
                    }
                    (item.0 as NSString).draw(at: NSPoint(x: x + 13, y: 4),
                                              withAttributes: [.font: font, .foregroundColor: color])
                    x += widths[i] + 14
                }
            }
            addSubview(lg)
        }
    }
}

// MARK: - 分区标题 / 卡片行 / 图例

func deckSectionHeader(_ title: String, _ sub: String?, width: CGFloat, extra: NSView? = nil) -> NSView {
    let v = DeckFlippedView()
    v.frame = NSRect(x: 0, y: 0, width: width, height: sub == nil ? 20 : 38)
    let t = NSTextField(labelWithString: title)
    t.font = .systemFont(ofSize: 13, weight: .semibold)
    t.textColor = DeckPalette.text
    t.frame = NSRect(x: 0, y: 0, width: width - (extra?.frame.width ?? 0) - 10, height: 18)
    v.addSubview(t)
    if let sub = sub {
        let s = NSTextField(wrappingLabelWithString: sub)
        s.font = .systemFont(ofSize: 11.5)
        s.textColor = DeckPalette.sub
        s.frame = NSRect(x: 0, y: 19, width: width - (extra?.frame.width ?? 0) - 10, height: 18)
        v.addSubview(s)
    }
    if let extra = extra {
        extra.frame = NSRect(x: width - extra.frame.width, y: 0, width: extra.frame.width, height: extra.frame.height)
        v.addSubview(extra)
    }
    return v
}

func deckCardRow(title: String, sub: String?, control: NSView, width: CGFloat, height: CGFloat = 58, last: Bool = false) -> NSView {
    let row = DeckFlippedView()
    row.frame = NSRect(x: 0, y: 0, width: width, height: height)
    let t = NSTextField(labelWithString: title)
    t.font = .systemFont(ofSize: 12.5, weight: .medium)
    t.textColor = DeckPalette.text
    let labelX: CGFloat = 16
    let controlW = control.frame.width
    let labelW = width - 32 - controlW - 14
    t.frame = NSRect(x: labelX, y: sub == nil ? (height - 17) / 2 : 12, width: labelW, height: 17)
    row.addSubview(t)
    if let sub = sub {
        let s = NSTextField(wrappingLabelWithString: sub)
        s.font = .systemFont(ofSize: 11)
        s.textColor = DeckPalette.sub
        s.frame = NSRect(x: labelX, y: 31, width: labelW, height: 26)
        row.addSubview(s)
    }
    control.frame = NSRect(x: width - 16 - controlW, y: (height - control.frame.height) / 2,
                           width: controlW, height: control.frame.height)
    row.addSubview(control)
    if !last {
        let sep = DeckFlippedView()
        sep.wantsLayer = true
        sep.layer?.backgroundColor = DeckPalette.divider.cgColor
        sep.frame = NSRect(x: 16, y: height - 0.5, width: width - 32, height: 0.5)
        row.addSubview(sep)
    }
    return row
}

func deckLegend(_ items: [(String, NSColor, Bool)], width: CGFloat) -> NSView {
    let v = DeckFlippedView()
    v.frame = NSRect(x: 0, y: 0, width: width, height: 16)
    var x: CGFloat = 0
    for (title, color, dashed) in items {
        let dot = NSRect(x: x, y: 3, width: 9, height: 9)
        let dv = DeckFlippedView(); dv.frame = dot
        let local = NSRect(x: 0, y: 0, width: 9, height: 9)
        dv.drawCallback = {
            if dashed {
                drawRoundRect(local, radius: 2, fill: DeckPalette.card, stroke: color, lineWidth: 1)
            } else {
                drawRoundRect(local, radius: 3, fill: color)
            }
        }
        v.addSubview(dv)
        x += 13
        let t = NSTextField(labelWithString: title)
        t.font = .systemFont(ofSize: 11)
        t.textColor = DeckPalette.sub
        let sz = title.size(withAttributes: [.font: t.font!])
        t.frame = NSRect(x: x, y: 1, width: sz.width + 4, height: 14)
        v.addSubview(t)
        x += sz.width + 16
    }
    return v
}

// MARK: - 滑块（蓝色填充，对齐 accent-color:#007aff）

final class DeckSliderCell: NSSliderCell {
    override func drawBar(inside rect: NSRect, flipped: Bool) {
        let trackH: CGFloat = 4
        let bar = NSRect(x: rect.minX, y: rect.midY - trackH / 2, width: rect.width, height: trackH)
        drawRoundRect(bar, radius: 2, fill: DeckPalette.switchOff)
        let range = max(maxValue - minValue, 0.0001)
        let frac = CGFloat(min(max((doubleValue - minValue) / range, 0), 1))
        let fillW = bar.width * frac
        guard fillW > 0.5 else { return }
        drawRoundRect(NSRect(x: bar.minX, y: bar.minY, width: fillW, height: trackH),
                      radius: 2, fill: DeckPalette.blue)
    }
    override func drawKnob(_ knobRect: NSRect) {
        let r = NSRect(x: knobRect.minX + 1, y: knobRect.minY + 1,
                       width: knobRect.width - 2, height: knobRect.height - 2)
        let sh = NSShadow()
        sh.shadowColor = DeckPalette.rgb(0, 0, 0, 0.16)
        sh.shadowBlurRadius = 2
        sh.shadowOffset = NSSize(width: 0, height: -1)
        NSGraphicsContext.saveGraphicsState(); sh.set()
        NSColor.white.setFill(); NSBezierPath(ovalIn: r).fill()
        NSGraphicsContext.restoreGraphicsState()
        DeckPalette.rgb(0, 0, 0, 0.12).setStroke()
        NSBezierPath(ovalIn: r).stroke()
    }
}

// MARK: - 下拉框（mac-sel）

final class DeckPopUpButton: NSPopUpButton {
    override func draw(_ dirtyRect: NSRect) {
        let r = bounds.insetBy(dx: 0.25, dy: 0.25)
        drawRoundRect(r, radius: 7, fill: DeckPalette.card, stroke: DeckPalette.cardBorder)
        let title = self.titleOfSelectedItem ?? ""
        drawLeft(title, in: NSRect(x: 10, y: 0, width: r.width - 28, height: r.height),
                 font: .systemFont(ofSize: 12), color: DeckPalette.text)
        // 下拉箭头
        let p = NSBezierPath()
        p.move(to: NSPoint(x: r.maxX - 16, y: r.midY + 2))
        p.line(to: NSPoint(x: r.maxX - 12, y: r.midY - 2))
        p.line(to: NSPoint(x: r.maxX - 8, y: r.midY + 2))
        p.lineWidth = 1.4; p.lineCapStyle = .round; p.lineJoinStyle = .round
        DeckPalette.sub.setStroke(); p.stroke()
    }
}

