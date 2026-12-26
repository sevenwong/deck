import AppKit
import UniformTypeIdentifiers

// MARK: - 模式选择卡（.seg-btn）

private final class ModeChoiceView: DeckFlippedView {
    var active: Bool = false
    var title: String = ""
    var badge: String? = nil
    var sub: String = ""
    var symbol: String = ""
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
        let r = bounds.insetBy(dx: 0.25, dy: 0.25)
        if active {
            let sh = NSShadow()
            sh.shadowColor = DeckPalette.rgb(0, 0, 0, 0.09)
            sh.shadowBlurRadius = 4
            sh.shadowOffset = NSSize(width: 0, height: -1)
            NSGraphicsContext.saveGraphicsState(); sh.set()
            drawRoundRect(r, radius: 8, fill: DeckPalette.card,
                          stroke: DeckPalette.cardBorder, lineWidth: 0.5)
            NSGraphicsContext.restoreGraphicsState()
        } else if hover {
            drawRoundRect(r, radius: 8, fill: DeckPalette.fill)
        }

        let iconBox = NSRect(x: 12, y: 12, width: 30, height: 30)
        drawRoundRect(iconBox, radius: 8,
                      fill: active ? DeckPalette.blueSoft : DeckPalette.fill)
        drawCentered(symbol, in: iconBox, font: .systemFont(ofSize: 15, weight: .semibold),
                     color: active ? DeckPalette.blue : DeckPalette.sub)

        let textX: CGFloat = 52
        let titleFont = NSFont.systemFont(ofSize: 12.5, weight: .semibold)
        let titleAttrs: [NSAttributedString.Key: Any] = [.font: titleFont, .foregroundColor: DeckPalette.text]
        let tw = (title as NSString).size(withAttributes: titleAttrs).width
        (title as NSString).draw(at: NSPoint(x: textX, y: 10), withAttributes: titleAttrs)

        if let badge = badge {
            let bw = badge.size(withAttributes: [.font: NSFont.boldSystemFont(ofSize: 9.5)]).width + 12
            let br = NSRect(x: textX + tw + 6, y: 11, width: bw, height: 15)
            drawRoundRect(br, radius: 7.5, fill: DeckPalette.blueSoft)
            drawCentered(badge, in: br, font: .boldSystemFont(ofSize: 9.5), color: DeckPalette.blue)
        }

        let subField = NSTextField(wrappingLabelWithString: sub)
        subField.font = .systemFont(ofSize: 11)
        subField.textColor = DeckPalette.sub
        subField.frame = NSRect(x: textX, y: 30, width: bounds.width - textX - 12, height: 30)
        // 直接绘制，避免反复创建子视图
        let para = NSMutableParagraphStyle()
        para.lineBreakMode = .byWordWrapping
        (sub as NSString).draw(in: NSRect(x: textX, y: 29, width: bounds.width - textX - 12, height: 30),
                               withAttributes: [.font: NSFont.systemFont(ofSize: 11),
                                                .foregroundColor: DeckPalette.sub,
                                                .paragraphStyle: para])
    }
}

// MARK: - 触发键卡（.trig-card）

private final class TriggerChoiceView: DeckFlippedView {
    var active: Bool = false
    var symbol: String = ""
    var title: String = ""
    var sub: String = ""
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
        let r = bounds.insetBy(dx: 0.25, dy: 0.25)
        let fill: NSColor = active ? DeckPalette.blueSoft
            : (hover ? DeckPalette.fill : DeckPalette.trigIdle)
        let stroke: NSColor = active ? DeckPalette.blue : DeckPalette.cardBorder
        drawRoundRect(r, radius: 10, fill: fill, stroke: stroke, lineWidth: active ? 1 : 0.5)

        let sym = NSRect(x: (bounds.width - 36) / 2, y: 12, width: 36, height: 32)
        drawRoundRect(sym, radius: 7,
                      fill: active ? DeckPalette.blue : DeckPalette.card,
                      stroke: active ? .clear : DeckPalette.cardBorder)
        if active {
            drawRoundRect(sym.insetBy(dx: 0, dy: 24), radius: 2, fill: DeckPalette.divider)
        }
        drawCentered(symbol, in: sym, font: .systemFont(ofSize: 16, weight: .medium),
                     color: active ? .white : DeckPalette.text)
        drawCentered(title, in: NSRect(x: 0, y: 48, width: bounds.width, height: 17),
                     font: .systemFont(ofSize: 12, weight: .semibold), color: DeckPalette.text)
        drawCentered(sub, in: NSRect(x: 0, y: 66, width: bounds.width, height: 15),
                     font: .systemFont(ofSize: 10), color: DeckPalette.sub)
    }
}

// MARK: - 绑定列表行（.app-row）

private final class BindingRowView: DeckFlippedView {
    struct Row {
        let bundleID: String
        let name: String
        let icon: NSImage?
        let key: String
        let tag: String         // "固定" | "临时" | "已满"
        let running: Bool
        let pinned: Bool
        let recording: Bool
    }
    var row: Row
    var onRebind: (() -> Void)?
    var onUnpin: (() -> Void)?
    var onPinCurrent: (() -> Void)?
    var onBeginPin: (() -> Void)?
    var onCancelRecord: (() -> Void)?

    private var buttons: [DeckButton] = []
    private var hover = false
    private var tracking: NSTrackingArea?

    init(row: Row, width: CGFloat) {
        self.row = row
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: 48))
    }
    required init?(coder: NSCoder) { fatalError() }

    override func resetCursorRects() { addCursorRect(bounds, cursor: .arrow) }
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let t = tracking { removeTrackingArea(t) }
        let t = NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeInKeyWindow], owner: self, userInfo: nil)
        addTrackingArea(t); tracking = t
    }
    override func mouseEntered(with event: NSEvent) { hover = true; needsDisplay = true }
    override func mouseExited(with event: NSEvent) { hover = false; needsDisplay = true }

    func rebuild() {
        subviews.forEach { $0.removeFromSuperview() }
        buttons.removeAll()
        let w = bounds.width
        let rowRect = NSRect(x: 0, y: 0, width: w, height: 48)
        let bg = DeckFlippedView(); bg.frame = rowRect
        bg.drawCallback = { [weak self] in
            guard let self = self else { return }
            if self.row.recording {
                drawRoundRect(rowRect, radius: 7, fill: DeckPalette.blueSoft,
                              stroke: DeckPalette.blue, lineWidth: 1.5)
            } else if self.hover {
                drawRoundRect(rowRect, radius: 7, fill: DeckPalette.kbdBox)
            }
            DeckPalette.divider.setStroke()
            let line = NSBezierPath()
            line.lineWidth = 0.5
            line.move(to: NSPoint(x: 6, y: rowRect.maxY - 0.25))
            line.line(to: NSPoint(x: w - 6, y: rowRect.maxY - 0.25))
            line.stroke()
        }
        addSubview(bg)

        // 角标（必须捕获角标视图自身的 bounds；闭包里的 self 是 BindingRowView）
        let badgeRect = NSRect(x: 6, y: 9, width: 32, height: 30)
        let badge = DeckClickableView(); badge.frame = badgeRect
        let badgeBounds = badge.bounds
        badge.drawCallback = { [weak self] in
            guard let self = self else { return }
            let badgeRect = badgeBounds
            var fill = DeckPalette.fill
            var stroke: NSColor? = DeckPalette.cardBorder
            var text = DeckPalette.muted
            var textSize: CGFloat = 10
            if self.row.recording {
                fill = DeckPalette.blueSoft; stroke = DeckPalette.blue; text = DeckPalette.blue; textSize = 14
            } else if self.row.tag == "固定" {
                fill = DeckPalette.text; stroke = nil
                text = DeckPalette.isDark ? DeckPalette.winBG : .white; textSize = 12.5
            } else if self.row.tag == "临时" {
                fill = DeckPalette.blueSoft; stroke = DeckPalette.blueBorder; text = DeckPalette.blue; textSize = 12.5
            }
            if self.row.tag == "固定" || self.row.tag == "临时" || self.row.recording {
                drawRoundRect(badgeRect, radius: 7, fill: fill, stroke: stroke,
                              lineWidth: self.row.recording ? 1.5 : 0.5)
            } else {
                // 虚线边框
                let p = NSBezierPath(roundedRect: badgeRect, xRadius: 7, yRadius: 7)
                p.setLineDash([2, 2], count: 2, phase: 0)
                fill.setFill(); p.fill()
                DeckPalette.cardBorder.setStroke(); p.lineWidth = 0.5; p.stroke()
            }
            let t = self.row.recording ? "⌨" : (self.row.key.isEmpty ? "无" : self.row.key)
            drawCentered(t, in: badgeRect, font: .boldSystemFont(ofSize: textSize), color: text)
        }
        badge.resetCursorRects()
        if row.pinned { badge.onClick = { [weak self] in self?.onRebind?() } }
        addSubview(badge)

        // 图标
        let icRect = NSRect(x: 52, y: 9, width: 30, height: 30)
        let ic = DeckFlippedView(); ic.frame = icRect
        let icBounds = ic.bounds
        ic.drawCallback = { [weak self] in
            guard let self = self else { return }
            let b = icBounds
            if !self.row.running { NSGraphicsContext.current?.cgContext.setAlpha(0.52) }
            drawRoundRect(b, radius: 7, fill: DeckPalette.tile(self.row.name),
                          stroke: DeckPalette.rgb(255, 255, 255, 0.25), lineWidth: 0.5)
            if let img = self.row.icon {
                let side: CGFloat = 17
                img.draw(in: NSRect(x: b.midX - side / 2, y: b.midY - side / 2, width: side, height: side))
            } else {
                drawCentered(String(self.row.name.prefix(1)), in: b,
                             font: .boldSystemFont(ofSize: 13), color: .white)
            }
        }
        addSubview(ic)

        // 名称与状态
        let infoX: CGFloat = 92
        let name = NSTextField(labelWithString: row.name)
        name.font = .systemFont(ofSize: 12.5, weight: .medium)
        name.textColor = DeckPalette.text
        name.lineBreakMode = .byTruncatingTail
        name.frame = NSRect(x: infoX, y: 8, width: w - infoX - 210, height: 17)
        if !row.running { name.alphaValue = 0.52 }
        addSubview(name)

        let stateText = row.recording
            ? "请直接按下 A–Z 或 0–9（Esc 取消）"
            : (row.running
                ? (row.pinned ? "运行中" : (row.key.isEmpty ? "运行中 · 暂无空键" : "运行中 · 临时占用 \(row.key)"))
                : "未打开（按键可直接启动）")
        let state = NSTextField(labelWithString: stateText)
        state.font = .systemFont(ofSize: 10.5)
        state.textColor = row.recording ? DeckPalette.blue : DeckPalette.muted
        state.frame = NSRect(x: row.recording ? infoX : infoX + 10, y: 27,
                             width: w - infoX - 210, height: 14)
        if !row.running && !row.recording { state.alphaValue = 0.52 }
        addSubview(state)

        if !row.recording {
            let runDot = DeckFlippedView(); runDot.frame = NSRect(x: infoX, y: 32, width: 5, height: 5)
            runDot.drawCallback = { [weak self] in
                (self?.row.running == true ? DeckPalette.green : DeckPalette.rgb(184, 184, 190)).setFill()
                NSBezierPath(ovalIn: NSRect(x: 0, y: 0, width: 5, height: 5)).fill()
            }
            addSubview(runDot)

            // 类型标签（固定 / 临时 / 已满 pill，紧贴操作按钮左侧）
            let tagText = row.tag == "临时" ? "临时" : (row.tag == "已满" ? "已满" : "固定")
            let tagW: CGFloat = 36
            let tagRect = NSRect(x: w - 120 - tagW, y: 15, width: tagW, height: 18)
            let tag = DeckFlippedView(); tag.frame = tagRect
            let tagBounds = tag.bounds
            tag.drawCallback = {
                let bg: NSColor = tagText == "固定" ? DeckPalette.text
                    : (tagText == "临时" ? DeckPalette.tagAutoBG : DeckPalette.amberSoft)
                let fg: NSColor = tagText == "固定"
                    ? (DeckPalette.isDark ? DeckPalette.winBG : .white)
                    : (tagText == "临时" ? DeckPalette.tagAutoText : DeckPalette.amberText)
                drawRoundRect(tagBounds, radius: 9, fill: bg)
                drawCentered(tagText, in: tagBounds, font: .boldSystemFont(ofSize: 10), color: fg)
            }
            addSubview(tag)
        }

        // 操作按钮（右对齐）
        func addBtn(_ title: String, _ style: DeckButton.Style, _ width: CGFloat,
                    _ x: CGFloat, _ action: (() -> Void)?) -> CGFloat {
            let b = DeckButton()
            b.style = style; b.titleText = title
            b.frame = NSRect(x: x - width, y: 11, width: width, height: 26)
            b.onClick = action
            addSubview(b); buttons.append(b)
            return x - width - 5
        }
        var right: CGFloat = w - 6
        if row.recording {
            right = addBtn("取消", .ghost, 48, right, onCancelRecord)
            if !row.key.isEmpty {
                right = addBtn("保留 \(row.key)", .keepTemp, 64, right, onPinCurrent)
            }
        } else if row.pinned {
            right = addBtn("解除", .ghost, 44, right, onUnpin)
            right = addBtn("改键", .normal, 50, right, onRebind)
        } else {
            right = addBtn("固定为专属键", .pinAction, 96, right, onBeginPin)
        }
    }
}

// MARK: - 偏好设置窗口控制器

final class PreferencesWindowController: NSWindowController {
    static let shared = PreferencesWindowController()

    private let topBar = DeckTopBar()
    private let scroller = NSScrollView()
    private let generalPane = DeckFlippedView()
    private let keysPane = DeckFlippedView()
    private let lookPane = DeckFlippedView()
    private var currentTab = 0

    // 通用页控件
    private let loginSwitch = DeckSwitch()
    private let showClosedSwitch = DeckSwitch()
    private let hideOnReleaseSwitch = DeckSwitch()
    private let retapHideSwitch = DeckSwitch()
    private let delaySlider = NSSlider()
    private let delayValue = NSTextField(labelWithString: "")

    // 键位页控件
    private let modeButtons: [ModeChoiceView] = [ModeChoiceView(), ModeChoiceView()]
    private var charButtons: [DeckButton] = []
    private var layoutButtons: [DeckButton] = []
    private var filterButtons: [DeckButton] = []
    private let basicKeyboard = DeckKeyboardStrip()
    private let advancedKeyboard = DeckKeyboardStrip()
    private let basicCountLabel = NSTextField(labelWithString: "")
    private let capacityLabel = NSTextField(labelWithString: "")
    private let conflictBar = DeckFlippedView()
    private let conflictLabel = NSTextField(wrappingLabelWithString: "")
    private let bindingScroll = NSScrollView()
    private let bindingContainer = DeckFlippedView()
    private var boundRows: [BoundApp] = []
    private var capturingBundleID: String?
    private var captureMonitor: Any?
    private var filter: String = "all"
    private var keysStage = DeckHUDStage()
    private var lookStage = DeckHUDStage()

    // 外观页控件
    private let themePopup = DeckPopUpButton()
    private let iconSizeSlider = NSSlider()
    private let iconSizeValue = NSTextField(labelWithString: "")
    private let positionPopup = DeckPopUpButton()
    private let screenPopup = DeckPopUpButton()

    private let contentWidth: CGFloat = 740

    private init() {
        let win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 780, height: 680),
                           styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                           backing: .buffered, defer: false)
        win.title = "Deck 偏好设置"
        win.titleVisibility = .hidden
        win.titlebarAppearsTransparent = true
        win.appearance = nil   // 跟随系统浅/深色外观
        win.backgroundColor = DeckPalette.winBG
        win.minSize = NSSize(width: 780, height: 680)
        win.maxSize = NSSize(width: 780, height: 680)
        win.isReleasedWhenClosed = false
        for b in [.closeButton, .miniaturizeButton, .zoomButton] as [NSWindow.ButtonType] {
            win.standardWindowButton(b)?.isHidden = true
        }
        super.init(window: win)
        win.contentView?.wantsLayer = true
        win.contentView?.layer?.cornerRadius = 14
        win.contentView?.layer?.masksToBounds = true

        topBar.onTabSelected = { [weak self] i in self?.switchTab(i) }
        topBar.onWindowAction = { [weak self] action in
            guard let w = self?.window else { return }
            switch action {
            case "close": w.close()
            case "minimize": w.miniaturize(nil)
            case "zoom": w.zoom(nil)
            default: break
            }
        }
        scroller.drawsBackground = false
        scroller.hasVerticalScroller = true
        scroller.autohidesScrollers = true
        scroller.borderType = .noBorder

        setupGeneralControls()
        setupKeysControls()
        setupLookControls()

        let root = DeckFlippedView()
        root.frame = NSRect(x: 0, y: 0, width: 780, height: 680)
        root.autoresizingMask = [.width, .height]
        root.wantsLayer = true
        root.layer?.backgroundColor = DeckPalette.winBG.cgColor
        topBar.frame = NSRect(x: 0, y: 0, width: 780, height: 52)
        topBar.autoresizingMask = [.width]
        root.addSubview(topBar)
        scroller.frame = NSRect(x: 0, y: 52, width: 780, height: 628)
        scroller.autoresizingMask = [.width, .height]
        root.addSubview(scroller)
        win.contentView = root

        switchTab(0)
        NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification,
            object: win, queue: .main) { [weak self] _ in self?.stopCapture() }
        NSApp.addObserver(self, forKeyPath: #keyPath(NSApplication.effectiveAppearance),
                          options: [.new], context: nil)
        NotificationCenter.default.addObserver(forName: NSNotification.Name("DeckPermissionReady"),
            object: nil, queue: .main) { [weak self] _ in
            guard let self = self, self.window?.isVisible == true else { return }
            self.refresh()
        }
    }

    override func observeValue(forKeyPath keyPath: String?, of object: Any?,
                               change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        if keyPath == #keyPath(NSApplication.effectiveAppearance) {
            refresh()
        } else {
            super.observeValue(forKeyPath: keyPath, of: object, change: change, context: context)
        }
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - 控件初始化

    private func setupGeneralControls() {
        loginSwitch.frame = NSRect(x: 0, y: 0, width: 36, height: 21)
        loginSwitch.target = self; loginSwitch.action = #selector(loginToggled)
        showClosedSwitch.frame = NSRect(x: 0, y: 0, width: 36, height: 21)
        showClosedSwitch.target = self; showClosedSwitch.action = #selector(showClosedToggled)
        hideOnReleaseSwitch.frame = NSRect(x: 0, y: 0, width: 36, height: 21)
        hideOnReleaseSwitch.target = self; hideOnReleaseSwitch.action = #selector(hideOnReleaseToggled)
        retapHideSwitch.frame = NSRect(x: 0, y: 0, width: 36, height: 21)
        retapHideSwitch.target = self; retapHideSwitch.action = #selector(retapHideToggled)
        delaySlider.cell = DeckSliderCell()
        delaySlider.minValue = 0; delaySlider.maxValue = 400
        delaySlider.isContinuous = true
        delaySlider.target = self; delaySlider.action = #selector(delayChanged)
        delaySlider.frame = NSRect(x: 0, y: 0, width: 150, height: 20)
        delayValue.font = .monospacedDigitSystemFont(ofSize: 11.5, weight: .regular)
        delayValue.textColor = DeckPalette.sub
        delayValue.alignment = .right
        delayValue.frame = NSRect(x: 0, y: 0, width: 46, height: 20)
    }

    private func setupKeysControls() {
        modeButtons[0].symbol = "≡"; modeButtons[0].title = "自动分配"
        modeButtons[0].badge = "省心"; modeButtons[0].sub = "按字符与键盘区域自动分配，随打开顺序占键"
        modeButtons[0].onClick = { [weak self] in self?.setMode(.basic) }
        modeButtons[1].symbol = "⚿"; modeButtons[1].title = "自定义绑定"
        modeButtons[1].badge = nil; modeButtons[1].sub = "为常用应用固定专属快捷键，退出后仍保留"
        modeButtons[1].onClick = { [weak self] in self?.setMode(.advanced) }

        for (i, m) in CharMode.allCases.enumerated() {
            let b = DeckButton(); b.style = .pill(active: false)
            b.titleText = m.label; b.fontSize = 12; b.tag = i
            b.onClick = { [weak self] in self?.charClicked(i) }
            charButtons.append(b)
        }
        for (i, m) in KeyLayout.allCases.enumerated() {
            let b = DeckButton(); b.style = .pill(active: false)
            b.titleText = m.label; b.fontSize = 12; b.tag = i
            b.onClick = { [weak self] in self?.layoutClicked(i) }
            layoutButtons.append(b)
        }
        for (i, t) in ["全部", "已固定", "自动"].enumerated() {
            let b = DeckButton(); b.style = .fpill(active: false)
            b.titleText = t; b.fontSize = 11.5
            b.onClick = { [weak self] in self?.filterClicked(["all", "pinned", "auto"][i]) }
            filterButtons.append(b)
        }

        bindingScroll.drawsBackground = false
        bindingScroll.hasVerticalScroller = true
        bindingScroll.autohidesScrollers = true
        bindingScroll.borderType = .noBorder
        bindingScroll.documentView = bindingContainer

        conflictLabel.font = .systemFont(ofSize: 12)
        conflictLabel.textColor = DeckPalette.amberText
    }

    private func setupLookControls() {
        themePopup.addItems(withTitles: HUDTheme.allCases.map { $0.label })
        themePopup.target = self; themePopup.action = #selector(appearanceChanged)
        themePopup.frame = NSRect(x: 0, y: 0, width: 184, height: 26)
        iconSizeSlider.cell = DeckSliderCell()
        iconSizeSlider.minValue = 32; iconSizeSlider.maxValue = 120
        iconSizeSlider.isContinuous = true
        iconSizeSlider.target = self; iconSizeSlider.action = #selector(appearanceChanged)
        iconSizeSlider.frame = NSRect(x: 0, y: 0, width: 132, height: 20)
        iconSizeValue.font = .monospacedDigitSystemFont(ofSize: 11.5, weight: .regular)
        iconSizeValue.textColor = DeckPalette.sub
        iconSizeValue.alignment = .right
        iconSizeValue.frame = NSRect(x: 142, y: 0, width: 42, height: 20)
        positionPopup.addItems(withTitles: ["屏幕居中", "靠近程序坞（底部）", "靠近菜单栏（顶部）"])
        positionPopup.target = self; positionPopup.action = #selector(appearanceChanged)
        positionPopup.frame = NSRect(x: 0, y: 0, width: 184, height: 26)
        screenPopup.addItems(withTitles: ["鼠标所在屏幕", "主显示器", "当前活跃窗口屏幕"])
        screenPopup.target = self; screenPopup.action = #selector(appearanceChanged)
        screenPopup.frame = NSRect(x: 0, y: 0, width: 184, height: 26)
    }

    // MARK: - Tab 切换

    private func switchTab(_ index: Int) {
        stopCapture()
        currentTab = max(0, min(2, index))
        topBar.selectedTab = currentTab
        updateStatusBar()
        switch currentTab {
        case 0: rebuildGeneral()
        case 1: rebuildKeys()
        default: rebuildLook()
        }
        scroller.documentView = [generalPane, keysPane, lookPane][currentTab]
        scroller.contentView.scroll(to: .zero)
        scroller.reflectScrolledClipView(scroller.contentView)
    }

    private func updateStatusBar() {
        let store = ConfigStore.shared
        topBar.statusText = "\(store.trigger.symbol) \(store.mode == .advanced ? "自定义绑定" : "自动分配")"
    }

    func refresh() {
        window?.backgroundColor = DeckPalette.winBG
        window?.contentView?.layer?.backgroundColor = DeckPalette.winBG.cgColor
        let store = ConfigStore.shared
        loginSwitch.isOn = store.launchAtLogin
        showClosedSwitch.isOn = store.showClosed
        hideOnReleaseSwitch.isOn = store.hideOnModifierRelease
        retapHideSwitch.isOn = store.hideActiveOnRetap
        delaySlider.integerValue = store.launchDelay
        delayValue.stringValue = "\(store.launchDelay) ms"
        themePopup.selectItem(at: HUDTheme.allCases.firstIndex(of: store.hudTheme) ?? 1)
        let a = store.appearance
        iconSizeSlider.doubleValue = min(max(a.iconSize, 32), 120)
        iconSizeValue.stringValue = "\(Int(a.iconSize)) px"
        positionPopup.selectItem(at: ["center", "bottom", "top"].firstIndex(of: a.position) ?? 0)
        screenPopup.selectItem(at: ["mouse", "main", "focus"].firstIndex(of: a.screen) ?? 0)
        updateStatusBar()
        switchTab(currentTab)
    }

    func show(tab: Int = 0) {
        stopCapture()
        refresh()
        switchTab(tab)
        window?.center()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        window?.makeFirstResponder(nil)
    }

    // MARK: - 通用页

    private func rebuildGeneral() {
        let w = contentWidth
        var y: CGFloat = 18
        generalPane.subviews.forEach { $0.removeFromSuperview() }

        // 规范：未授权置顶醒目，已授权彻底退场（仅留工具栏状态胶囊绿点）
        if !AXIsProcessTrusted() {
            let bannerH: CGFloat = 68
            let banner = DeckFlippedView()
            banner.frame = NSRect(x: 0, y: y, width: w, height: bannerH)
            let bBounds = banner.bounds
            banner.drawCallback = {
                drawRoundRect(bBounds, radius: 10, fill: DeckPalette.amberSoft,
                              stroke: DeckPalette.amberBorder, lineWidth: 1)
            }
            let title = NSTextField(labelWithString: "辅助功能权限未授予")
            title.font = .systemFont(ofSize: 12.5, weight: .semibold)
            title.textColor = DeckPalette.amberText
            title.frame = NSRect(x: 14, y: 13, width: w - 180, height: 18)
            let sub = NSTextField(labelWithString: "Deck 需要辅助功能权限才能监听触发键，请在系统设置中勾选 Deck。")
            sub.font = .systemFont(ofSize: 11)
            sub.textColor = DeckPalette.amberText
            sub.frame = NSRect(x: 14, y: 36, width: w - 180, height: 18)
            let open = DeckButton(); open.style = .normal; open.titleText = "打开系统设置"
            open.frame = NSRect(x: w - 134, y: 20, width: 120, height: 28)
            open.onClick = {
                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
            }
            banner.addSubview(title); banner.addSubview(sub); banner.addSubview(open)
            generalPane.addSubview(banner)
            y += bannerH + 16
        }

        generalPane.addSubview(deckSectionHeader("全局触发键",
            "左右两侧同名键均可触发，所有键位模式共用。", width: w))
        y += 46

        let triggerCard = DeckCard()
        triggerCard.frame = NSRect(x: 0, y: y, width: w, height: 114)
        let triggerSubs = ["推荐 · 少冲突", "单手顺手", "留意系统快捷键", "易与大写输入重叠"]
        let cardInner = w - 32
        let gap: CGFloat = 8
        let cw = (cardInner - 3 * gap) / 4
        for (i, key) in TriggerKey.allCases.enumerated() {
            let c = TriggerChoiceView()
            c.symbol = key.symbol
            c.title = key.rawValue.capitalized
            c.sub = triggerSubs[i]
            c.active = ConfigStore.shared.trigger == key
            c.frame = NSRect(x: 16 + CGFloat(i) * (cw + gap), y: 14, width: cw, height: 86)
            c.onClick = { [weak self] in self?.triggerClicked(i) }
            triggerCard.addSubview(c)
        }
        generalPane.addSubview(triggerCard)
        y += 114 + 14

        generalPane.addSubview(deckSectionHeader("行为与启动", nil, width: w))
        y += 28

        let behaviorH: CGFloat = 62 * 5 + 16
        let behaviorCard = DeckCard()
        behaviorCard.frame = NSRect(x: 0, y: y, width: w, height: behaviorH)
        let sliderWrap = DeckFlippedView()
        sliderWrap.frame = NSRect(x: 0, y: 0, width: 150 + 8 + 46, height: 22)
        sliderWrap.addSubview(delaySlider)
        delaySlider.frame = NSRect(x: 0, y: 1, width: 150, height: 20)
        delayValue.frame = NSRect(x: 158, y: 1, width: 46, height: 20)
        sliderWrap.addSubview(delayValue)

        let rows = [
            deckCardRow(title: "登录时自动启动", sub: "保持后台常驻，随时响应触发键",
                        control: loginSwitch, width: w, height: 62),
            deckCardRow(title: "按住触发键后延迟显示面板", sub: "0–400 ms 步长 50 ms，避免快速组合键时闪烁",
                        control: sliderWrap, width: w, height: 62),
            deckCardRow(title: "高级模式下显示未打开的已固定应用",
                        sub: "以半透明角标显示，按下对应键可直接启动",
                        control: showClosedSwitch, width: w, height: 62),
            deckCardRow(title: "松开修饰键关闭面板",
                        sub: "关闭后面板保持悬浮，便于鼠标点选，按 Esc 收起",
                        control: hideOnReleaseSwitch, width: w, height: 62),
            deckCardRow(title: "重复按键隐藏当前应用",
                        sub: "目标应用已在前台时再次按键，将其隐藏并交还上一应用",
                        control: retapHideSwitch, width: w, height: 62, last: true)
        ]
        for (i, r) in rows.enumerated() {
            r.frame.origin.y = 8 + CGFloat(i) * 62
            behaviorCard.addSubview(r)
        }
        generalPane.addSubview(behaviorCard)
        y += behaviorH + 20

        // 静默应用两级模式
        generalPane.addSubview(deckSectionHeader("静默应用",
            "按应用决定按下触发键时是否避让，双击触发键可全局暂停 / 恢复。", width: w))
        y += 46

        let silents = ConfigStore.shared.silentApps.sorted { $0.key < $1.key }
        let silentH: CGFloat = 48 + max(48, CGFloat(silents.count) * 42) + 12
        let silentCard = DeckCard()
        silentCard.frame = NSRect(x: 0, y: y, width: w, height: silentH)
        let addSilent = DeckButton(); addSilent.style = .primary
        addSilent.titleText = "+ 添加静默应用"
        addSilent.frame = NSRect(x: w - 136, y: 12, width: 120, height: 28)
        addSilent.onClick = { [weak self] in self?.addSilentAppClicked() }
        silentCard.addSubview(addSilent)
        let hint = NSTextField(labelWithString: "仅隐藏面板：不弹 HUD 仍静默切换  ·  完全禁用：事件直接放行")
        hint.font = .systemFont(ofSize: 11)
        hint.textColor = DeckPalette.sub
        hint.frame = NSRect(x: 16, y: 20, width: w - 164, height: 16)
        silentCard.addSubview(hint)

        if silents.isEmpty {
            let empty = NSTextField(labelWithString: "暂无静默应用")
            empty.font = .systemFont(ofSize: 12)
            empty.textColor = DeckPalette.muted
            empty.alignment = .center
            empty.frame = NSRect(x: 16, y: 60, width: w - 32, height: 22)
            silentCard.addSubview(empty)
        } else {
            for (i, entry) in silents.enumerated() {
                let ry = 50 + CGFloat(i) * 42
                let name = RunningAppsTracker.shared.boundRowsName(entry.key)
                let label = NSTextField(labelWithString: name)
                label.font = .systemFont(ofSize: 12, weight: .medium)
                label.textColor = DeckPalette.text
                label.lineBreakMode = .byTruncatingTail
                label.frame = NSRect(x: 16, y: ry + 10, width: w - 430, height: 18)
                silentCard.addSubview(label)

                let b1 = DeckButton(); b1.style = .pill(active: entry.value == .hidePanel)
                b1.titleText = "仅隐藏面板"; b1.fontSize = 11
                b1.frame = NSRect(x: w - 408, y: ry + 6, width: 112, height: 28)
                b1.onClick = { [weak self] in
                    ConfigStore.shared.setSilentMode(.hidePanel, for: entry.key)
                    self?.rebuildGeneral()
                }
                let b2 = DeckButton(); b2.style = .pill(active: entry.value == .disable)
                b2.titleText = "完全禁用"; b2.fontSize = 11
                b2.frame = NSRect(x: w - 288, y: ry + 6, width: 96, height: 28)
                b2.onClick = { [weak self] in
                    ConfigStore.shared.setSilentMode(.disable, for: entry.key)
                    self?.rebuildGeneral()
                }
                let remove = DeckButton(); remove.style = .danger
                remove.titleText = "移除"; remove.fontSize = 11
                remove.frame = NSRect(x: w - 184, y: ry + 6, width: 68, height: 28)
                remove.onClick = { [weak self] in
                    ConfigStore.shared.setSilentMode(nil, for: entry.key)
                    self?.rebuildGeneral()
                }
                silentCard.addSubview(b1); silentCard.addSubview(b2); silentCard.addSubview(remove)
            }
        }
        generalPane.addSubview(silentCard)
        y += silentH + 20

        generalPane.frame = NSRect(x: 20, y: 0, width: w, height: y)
    }

    // MARK: - 键位页

    private func rebuildKeys() {
        let w = contentWidth
        let store = ConfigStore.shared
        let adv = store.mode == .advanced
        keysPane.subviews.forEach { $0.removeFromSuperview() }

        var y: CGFloat = 18
        let jump = DeckButton(); jump.style = .ghost; jump.titleText = "更改触发键 →"; jump.fontSize = 11.5
        jump.frame = NSRect(x: 0, y: 0, width: 104, height: 22)
        jump.onClick = { [weak self] in self?.switchTab(0) }
        keysPane.addSubview(deckSectionHeader("键位分配模式",
            "切换不会丢失各自的配置；按住 \(store.trigger.label) 即可触发面板。",
            width: w, extra: jump))
        y += 46

        let modeCard = DeckCard()
        modeCard.frame = NSRect(x: 0, y: y, width: w, height: 84)
        let gap: CGFloat = 8
        let cw = (w - 20 - gap) / 2
        for (i, b) in modeButtons.enumerated() {
            b.active = (i == 0 && !adv) || (i == 1 && adv)
            b.frame = NSRect(x: 10 + CGFloat(i) * (cw + gap), y: 10, width: cw, height: 64)
            modeCard.addSubview(b)
        }
        keysPane.addSubview(modeCard)
        y += 84 + 12

        if !adv {
            let card = DeckCard()
            card.frame = NSRect(x: 0, y: y, width: w, height: 286)

            let ctrlLabel = { (text: String, x: CGFloat, width: CGFloat) -> NSTextField in
                let l = NSTextField(labelWithString: text)
                l.font = .systemFont(ofSize: 11, weight: .semibold)
                l.textColor = DeckPalette.sub
                l.frame = NSRect(x: x, y: 14, width: width, height: 16)
                return l
            }
            card.addSubview(ctrlLabel("字符范围", 16, 280))
            card.addSubview(ctrlLabel("键盘区域", 328, 390))

            let pillW: CGFloat = 90, pgap: CGFloat = 6
            for (i, b) in charButtons.enumerated() {
                b.style = .pill(active: CharMode.allCases[i] == store.charMode)
                b.frame = NSRect(x: 16 + CGFloat(i) * (pillW + pgap), y: 36, width: pillW, height: 29)
                card.addSubview(b)
            }
            let layoutW: CGFloat = 114
            for (i, b) in layoutButtons.enumerated() {
                b.style = .pill(active: KeyLayout.allCases[i] == store.layout)
                b.frame = NSRect(x: 328 + CGFloat(i) * (layoutW + pgap), y: 36, width: layoutW, height: 29)
                card.addSubview(b)
            }

            let kbdBox = DeckFlippedView(); kbdBox.frame = NSRect(x: 16, y: 82, width: w - 32, height: 190)
            kbdBox.drawCallback = {
                drawRoundRect(NSRect(x: 0, y: 0, width: w - 32, height: 190), radius: 10,
                              fill: DeckPalette.kbdBox, stroke: DeckPalette.cardBorder)
            }
            basicKeyboard.style = .pool
            basicKeyboard.enabledSlots = Set(store.keyPool)
            basicKeyboard.frame = NSRect(x: 0, y: 10, width: w - 32, height: DeckKeyboardStrip.idealHeight)
            kbdBox.addSubview(basicKeyboard)

            let legend = deckLegend([("字母", DeckPalette.blue, false),
                                     ("数字", DeckPalette.green, false),
                                     ("停用", DeckPalette.keyOff, false)], width: 220)
            legend.frame.origin = NSPoint(x: 10, y: 166)
            kbdBox.addSubview(legend)
            let pool = store.keyPool
            basicCountLabel.stringValue = "\(store.layout.label) · \(store.charMode.label) · 可用 \(pool.count) 键"
            basicCountLabel.font = .systemFont(ofSize: 11)
            basicCountLabel.textColor = DeckPalette.sub
            basicCountLabel.alignment = .right
            basicCountLabel.frame = NSRect(x: w - 260, y: 163, width: 230, height: 18)
            kbdBox.addSubview(basicCountLabel)
            card.addSubview(kbdBox)
            keysPane.addSubview(card)
            y += 286 + 12
        } else {
            // 冲突条
            let showConflict = pendingConflict != nil
            conflictBar.isHidden = !showConflict
            conflictBar.frame = NSRect(x: 0, y: y, width: w, height: 44)
            conflictBar.drawCallback = {
                drawRoundRect(NSRect(x: 0, y: 0, width: w, height: 44), radius: 9,
                              fill: DeckPalette.amberSoft, stroke: DeckPalette.amberBorder)
            }
            if showConflict {
                for v in conflictBar.subviews where !(v is NSTextField) { v.removeFromSuperview() }
                conflictLabel.removeFromSuperview()
                conflictBar.addSubview(conflictLabel)
                conflictLabel.frame = NSRect(x: 12, y: 12, width: w - 330, height: 20)
                let swap = DeckButton(); swap.style = .primary; swap.titleText = "互换键位"
                swap.frame = NSRect(x: w - 312, y: 9, width: 78, height: 26)
                swap.onClick = { [weak self] in self?.conflictSwap() }
                let replace = DeckButton(); replace.style = .normal; replace.titleText = "覆盖原绑定"
                replace.frame = NSRect(x: w - 228, y: 9, width: 84, height: 26)
                replace.onClick = { [weak self] in self?.conflictReplace() }
                let cancel = DeckButton(); cancel.style = .ghost; cancel.titleText = "取消"
                cancel.frame = NSRect(x: w - 138, y: 9, width: 52, height: 26)
                cancel.onClick = { [weak self] in self?.conflictCancel() }
                conflictBar.addSubview(swap); conflictBar.addSubview(replace); conflictBar.addSubview(cancel)
            }
            keysPane.addSubview(conflictBar)
            y += showConflict ? 44 + 10 : 0

            let all = RunningAppsTracker.shared.boundApps()
            // 与设计稿一致：列表完整展开，不套内层滚动条，由外层窗口滚动
            let listRowsH = max(276, CGFloat(all.count) * 48 + 44)
            let listH = 52 + listRowsH + 12
            let listCard = DeckCard()
            listCard.frame = NSRect(x: 0, y: y, width: w, height: listH)
            let pinCount = all.filter { $0.pinned }.count
            let autoCount = all.count - pinCount
            let countTexts = ["全部 \(all.count)", "已固定 \(pinCount)", "自动 \(autoCount)"]

            let filterBg = DeckFlippedView(); filterBg.frame = NSRect(x: 16, y: 14, width: 258, height: 28)
            filterBg.drawCallback = {
                drawRoundRect(NSRect(x: 0, y: 0, width: 258, height: 28), radius: 8, fill: DeckPalette.segTrack)
            }
            listCard.addSubview(filterBg)
            for (i, b) in filterButtons.enumerated() {
                b.style = .fpill(active: ["all", "pinned", "auto"][i] == filter)
                b.titleText = countTexts[i]
                b.fontSize = 11
                b.frame = NSRect(x: 19 + CGFloat(i) * 84, y: 17, width: 82, height: 22)
                listCard.addSubview(b)
            }
            let free = 36 - Set(all.compactMap { $0.slot }).count
            capacityLabel.stringValue = "空闲 \(free) / 36 键"
            capacityLabel.font = .systemFont(ofSize: 11.5)
            capacityLabel.textColor = DeckPalette.sub
            capacityLabel.frame = NSRect(x: w - 240, y: 20, width: 116, height: 18)
            capacityLabel.alignment = .right
            listCard.addSubview(capacityLabel)
            let add = DeckButton(); add.style = .primary; add.titleText = "+ 固定应用"
            add.frame = NSRect(x: w - 116, y: 14, width: 100, height: 28)
            add.onClick = { [weak self] in self?.addAppClicked() }
            listCard.addSubview(add)

            bindingScroll.hasVerticalScroller = false
            bindingScroll.frame = NSRect(x: 12, y: 52, width: w - 24, height: listRowsH)
            listCard.addSubview(bindingScroll)
            rebuildBindingRows()
            keysPane.addSubview(listCard)
            y += listH + 12

            let ovCard = DeckCard()
            ovCard.frame = NSRect(x: 0, y: y, width: w, height: 206)
            let ovTitle = NSTextField(labelWithString: "键位占用总览（悬停查看对应应用）")
            ovTitle.font = .systemFont(ofSize: 11, weight: .semibold)
            ovTitle.textColor = DeckPalette.sub
            ovTitle.frame = NSRect(x: 16, y: 12, width: 280, height: 16)
            ovCard.addSubview(ovTitle)
            let ovLegend = deckLegend([("固定", DeckPalette.text, false),
                                       ("自动", DeckPalette.blueSoft, false),
                                       ("空闲", DeckPalette.cardBorder, true)], width: 220)
            ovLegend.frame.origin = NSPoint(x: w - 236, y: 12)
            ovCard.addSubview(ovLegend)
            let ovBox = DeckFlippedView(); ovBox.frame = NSRect(x: 16, y: 36, width: w - 32, height: 158)
            ovBox.drawCallback = {
                drawRoundRect(NSRect(x: 0, y: 0, width: w - 32, height: 158), radius: 10,
                              fill: DeckPalette.kbdBox, stroke: DeckPalette.cardBorder)
            }
            advancedKeyboard.style = .occupancy
            advancedKeyboard.pinnedSlots = Set(all.filter { $0.pinned }.compactMap { $0.slot })
            advancedKeyboard.autoSlots = Set(all.filter { !$0.pinned }.compactMap { $0.slot })
            advancedKeyboard.frame = NSRect(x: 0, y: 9, width: w - 32, height: DeckKeyboardStrip.idealHeight)
            ovBox.addSubview(advancedKeyboard)
            ovCard.addSubview(ovBox)
            keysPane.addSubview(ovCard)
            y += 206 + 12
        }

        keysStage.frame = NSRect(x: (w - 704) / 2, y: y, width: 704, height: 240)
        configureStage(keysStage, iconSize: 40, limit: 12)
        keysStage.relayout()
        keysPane.addSubview(keysStage)
        y += 240 + 20

        keysPane.frame = NSRect(x: 20, y: 0, width: w, height: y)
    }

    private func rebuildBindingRows() {
        let all = RunningAppsTracker.shared.boundApps()
        boundRows = all.filter { row in
            filter == "all" ? true : (filter == "pinned" ? row.pinned : !row.pinned)
        }
        let w = max(560, bindingScroll.contentSize.width)
        bindingContainer.subviews.forEach { $0.removeFromSuperview() }
        var y: CGFloat = 6
        let pinnedApps = all.filter { $0.pinned }
        let autoApps = all.filter { !$0.pinned }
        var groups: [(String, String, [BoundApp], String)] = []
        if filter == "all" || filter == "pinned" {
            groups.append(("已固定", "退出仍保留键位 · 按键可启动", pinnedApps, "暂无已固定的应用"))
        }
        if filter == "all" || filter == "auto" {
            groups.append(("当前运行 · 自动分配", "临时占键 · 退出即释放", autoApps, "当前没有自动分配的运行中应用"))
        }
        for (title, meta, items, empty) in groups {
        let head = NSTextField(labelWithString: "\(title) \(items.count)")
        head.font = .systemFont(ofSize: 11, weight: .semibold)
        head.textColor = DeckPalette.sub
        head.frame = NSRect(x: 6, y: y, width: 300, height: 16)
        bindingContainer.addSubview(head)
        let metaField = NSTextField(labelWithString: meta)
        metaField.font = .systemFont(ofSize: 10.5)
        metaField.textColor = DeckPalette.muted
        metaField.alignment = .right
        metaField.frame = NSRect(x: w - 300, y: y, width: 290, height: 16)
        bindingContainer.addSubview(metaField)
        y += 24
        if items.isEmpty {
            let e = NSTextField(labelWithString: empty)
            e.font = .systemFont(ofSize: 12)
            e.textColor = DeckPalette.muted
            e.alignment = .center
            e.frame = NSRect(x: 8, y: y, width: w - 16, height: 28)
            bindingContainer.addSubview(e)
            y += 34
        } else {
            for app in items {
                let rec = capturingBundleID == app.bundleID
                let keyStr = app.slot.flatMap { KeyTable.label(at: $0) } ?? ""
                let tag = rec ? "按键" : (app.pinned ? "固定" : (app.slot != nil ? "临时" : "已满"))
                let row = BindingRowView(row: .init(bundleID: app.bundleID, name: app.name,
                                                    icon: app.icon, key: keyStr, tag: tag,
                                                    running: app.isRunning, pinned: app.pinned,
                                                    recording: rec), width: w - 12)
                row.frame.origin = NSPoint(x: 6, y: y)
                row.onRebind = { [weak self] in self?.toggleCapture(app.bundleID) }
                row.onUnpin = { [weak self] in self?.unpinClicked(app.bundleID) }
                row.onPinCurrent = { [weak self] in
                    if let s = app.slot { self?.pinCurrentKey(app.bundleID, slot: s) }
                }
                row.onBeginPin = { [weak self] in self?.beginCapture(bundleID: app.bundleID) }
                row.onCancelRecord = { [weak self] in self?.stopCapture(); self?.rebuildKeys() }
                row.rebuild()
                bindingContainer.addSubview(row)
                y += 48
            }
        }
        }
        y += 8
        bindingContainer.frame = NSRect(x: 0, y: 0, width: w, height: max(276, y))
    }

    private func configureStage(_ stage: DeckHUDStage, iconSize: CGFloat, limit: Int = 12) {
        let store = ConfigStore.shared
        let pool = store.keyPool
        let all = RunningAppsTracker.shared.displayItems
        var items: [DeckStageCell.Item] = []
        if store.mode == .basic {
            stage.modeLabel = "自动分配效果（仅显示已打开应用）"
            stage.legendItems = [
                ("按打开顺序自动分配", DeckPalette.blue, nil, false),
                ("无角标表示超出当前键池（可鼠标点击）", nil, DeckPalette.rgb(136, 136, 136), false)
            ]
            for (i, app) in all.filter({ $0.isRunning }).enumerated() {
                let key = i < pool.count ? KeyTable.label(at: pool[i]) : ""
                items.append(.init(key: key, name: app.name, icon: app.icon,
                                   kind: key.isEmpty ? "nobk" : "auto", closed: false))
            }
        } else {
            stage.modeLabel = "自定义绑定效果"
            stage.legendItems = [
                ("固定键位", DeckPalette.rgb(17, 17, 17), DeckPalette.rgb(255, 255, 255, 0.35), false),
                ("自动分配", DeckPalette.blue, nil, false),
                ("未打开（按键可直接启动）", nil, DeckPalette.rgb(170, 170, 170), true)
            ]
            for app in all {
                if !app.isRunning && !store.showClosed { continue }
                let key = app.slot.flatMap { KeyTable.label(at: $0) } ?? ""
                let kind = app.kind == .pin ? "pin" : (app.kind == .auto ? "auto" : "nobk")
                items.append(.init(key: key, name: app.name, icon: app.icon,
                                   kind: kind, closed: !app.isRunning))
            }
        }
        stage.items = Array(items.prefix(limit))
        stage.iconSize = iconSize
        stage.position = store.appearance.position
        stage.onCellClick = { item in
            let app = RunningAppsTracker.shared.displayItems.first { $0.name == item.name }
            (NSApp.delegate as? AppDelegate)?.activate(bundleID: app?.bundleID ?? "", via: "preview")
        }
    }

    // MARK: - 外观页

    private func rebuildLook() {
        let w = contentWidth
        var y: CGFloat = 18
        lookPane.subviews.forEach { $0.removeFromSuperview() }
        lookPane.addSubview(deckSectionHeader("面板外观",
            "调整下方参数可实时预览面板尺寸与位置。", width: w))
        y += 46

        let cardH: CGFloat = 62 * 4 + 16
        let card = DeckCard()
        card.frame = NSRect(x: 0, y: y, width: w, height: cardH)
        let sliderWrap = DeckFlippedView()
        sliderWrap.frame = NSRect(x: 0, y: 0, width: 184, height: 22)
        iconSizeSlider.frame = NSRect(x: 0, y: 1, width: 132, height: 20)
        iconSizeValue.frame = NSRect(x: 142, y: 1, width: 42, height: 20)
        sliderWrap.addSubview(iconSizeSlider); sliderWrap.addSubview(iconSizeValue)
        let rows = [
            deckCardRow(title: "外观主题", sub: "跟随系统或指定面板明暗毛玻璃",
                        control: themePopup, width: w, height: 62),
            deckCardRow(title: "图标大小", sub: "32–120 px，步长 4 px（76 px 为默认基准）",
                        control: sliderWrap, width: w, height: 62),
            deckCardRow(title: "显示位置", sub: "面板呼出时在屏幕上的默认锚点",
                        control: positionPopup, width: w, height: 62),
            deckCardRow(title: "目标屏幕", sub: "多显示器环境下的显示策略",
                        control: screenPopup, width: w, height: 62, last: true)
        ]
        for (i, r) in rows.enumerated() {
            r.frame.origin.y = 8 + CGFloat(i) * 62
            card.addSubview(r)
        }
        lookPane.addSubview(card)
        y += cardH + 12

        lookStage.frame = NSRect(x: (w - 704) / 2, y: y, width: 704, height: 240)
        configureStage(lookStage, iconSize: min(max(ConfigStore.shared.appearance.iconSize, 32), 96), limit: 6)
        lookStage.relayout()
        lookPane.addSubview(lookStage)
        y += 240 + 20

        lookPane.frame = NSRect(x: 20, y: 0, width: w, height: y)
    }

    // MARK: - 动作

    @objc private func triggerClicked(_ i: Int) {
        ConfigStore.shared.trigger = TriggerKey.allCases[i]
        (NSApp.delegate as? AppDelegate)?.applyHotkeySettings()
        rebuildGeneral(); updateStatusBar()
    }
    @objc private func loginToggled() {
        ConfigStore.shared.setLaunchAtLogin(loginSwitch.isOn)
    }
    @objc private func delayChanged() {
        let v = Int(round(Double(delaySlider.integerValue) / 50.0)) * 50
        delaySlider.integerValue = v
        delayValue.stringValue = "\(v) ms"
        ConfigStore.shared.launchDelay = v
        (NSApp.delegate as? AppDelegate)?.applyHotkeySettings()
    }
    @objc private func showClosedToggled() {
        ConfigStore.shared.showClosed = showClosedSwitch.isOn
        rebuildKeys()
    }
    @objc private func hideOnReleaseToggled() {
        ConfigStore.shared.hideOnModifierRelease = hideOnReleaseSwitch.isOn
    }
    @objc private func retapHideToggled() {
        ConfigStore.shared.hideActiveOnRetap = retapHideSwitch.isOn
    }

    @objc private func addSilentAppClicked() {
        stopCapture()
        let panel = NSOpenPanel()
        panel.title = "选择要静默的应用（可多选）"
        panel.prompt = "添加"
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.application]
        let finish: (NSApplication.ModalResponse) -> Void = { [weak self] response in
            guard let self = self, response == .OK else { return }
            for url in panel.urls {
                guard let id = Bundle(url: url)?.bundleIdentifier else { continue }
                ConfigStore.shared.setSilentMode(.hidePanel, for: id)
            }
            self.rebuildGeneral()
        }
        if let window = window { panel.beginSheetModal(for: window, completionHandler: finish) }
        else { finish(panel.runModal()) }
    }
    @objc private func runSelfCheck() {
        (NSApp.delegate as? AppDelegate)?.performSelfCheck { ok, _ in
            if !ok { (NSApp.delegate as? AppDelegate)?.showPermissionAlertPublic() }
        }
    }

    private func setMode(_ mode: KeyMode) {
        stopCapture()
        ConfigStore.shared.mode = mode
        pendingConflict = nil
        rebuildKeys(); updateStatusBar()
    }
    private func charClicked(_ i: Int) {
        ConfigStore.shared.charMode = CharMode.allCases[i]
        rebuildKeys()
    }
    private func layoutClicked(_ i: Int) {
        ConfigStore.shared.layout = KeyLayout.allCases[i]
        rebuildKeys()
    }
    private func filterClicked(_ f: String) {
        filter = f
        rebuildKeys()
    }

    private func toggleCapture(_ bundleID: String) {
        if capturingBundleID == bundleID { stopCapture(); rebuildKeys() }
        else { beginCapture(bundleID: bundleID) }
    }

    private func beginCapture(bundleID: String) {
        stopCapture()
        capturingBundleID = bundleID
        rebuildKeys()
        captureMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self else { return event }
            if event.keyCode == 53 {
                self.stopCapture(); self.rebuildKeys()
                return nil
            }
            guard let slot = KeyTable.slot(forKeycode: Int64(event.keyCode)) else {
                NSSound.beep(); return nil
            }
            let map = ConfigStore.shared.bindings
            let occupant = map.first(where: { $0.key != bundleID && $0.value.pinned && $0.value.slot == slot })?.key
            self.stopCapture()
            if let other = occupant {
                let name = RunningAppsTracker.shared.boundRowsName(other)
                self.pendingConflict = (bundleID, slot)
                self.conflictLabel.stringValue = "键位 \(KeyTable.label(at: slot)) 已被「\(name)」固定占用，要如何处理？"
                self.rebuildKeys()
            } else {
                RunningAppsTracker.shared.pin(bundleID: bundleID, toSlot: slot)
                self.rebuildKeys()
            }
            return nil
        }
    }

    private func stopCapture() {
        if let m = captureMonitor { NSEvent.removeMonitor(m) }
        captureMonitor = nil
        capturingBundleID = nil
    }

    private func unpinClicked(_ bundleID: String) {
        RunningAppsTracker.shared.unpin(bundleID: bundleID)
        rebuildKeys()
    }
    private func pinCurrentKey(_ bundleID: String, slot: Int) {
        stopCapture()
        RunningAppsTracker.shared.pin(bundleID: bundleID, toSlot: slot)
        rebuildKeys()
    }

    private var pendingConflict: (bundleID: String, slot: Int)?
    @objc private func conflictSwap() { resolveConflict(.swap) }
    @objc private func conflictReplace() { resolveConflict(.replace) }
    @objc private func conflictCancel() { pendingConflict = nil; rebuildKeys() }
    private func resolveConflict(_ r: RunningAppsTracker.ConflictResolution) {
        guard let c = pendingConflict else { return }
        RunningAppsTracker.shared.pin(bundleID: c.bundleID, toSlot: c.slot, resolution: r)
        pendingConflict = nil
        rebuildKeys()
    }

    @objc private func addAppClicked() {
        stopCapture()
        let panel = NSOpenPanel()
        panel.title = "选择要固定键位的应用"
        panel.prompt = "添加"
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.application]
        let finish: (NSApplication.ModalResponse) -> Void = { [weak self] response in
            guard let self = self, response == .OK, let url = panel.url else { return }
            guard let id = Bundle(url: url)?.bundleIdentifier else {
                let alert = NSAlert()
                alert.messageText = "无法识别这个应用"
                alert.informativeText = "它没有可用的应用标识（bundle identifier）。"
                alert.runModal()
                return
            }
            if !RunningAppsTracker.shared.addApp(bundleID: id) {
                let alert = NSAlert()
                alert.messageText = "键位已满"
                alert.informativeText = "36 个键位都已绑定。先解除不常用的应用。"
                alert.runModal()
                return
            }
            self.rebuildKeys()
        }
        if let window = window { panel.beginSheetModal(for: window, completionHandler: finish) }
        else { finish(panel.runModal()) }
    }

    @objc private func appearanceChanged() {
        var a = ConfigStore.shared.appearance
        let stepped = round((iconSizeSlider.doubleValue - 32) / 4) * 4 + 32
        a.iconSize = min(120, max(32, stepped))
        iconSizeSlider.doubleValue = a.iconSize
        iconSizeValue.stringValue = "\(Int(a.iconSize)) px"
        a.position = ["center", "bottom", "top"][positionPopup.indexOfSelectedItem]
        a.screen = ["mouse", "main", "focus"][screenPopup.indexOfSelectedItem]
        ConfigStore.shared.appearance = a
        ConfigStore.shared.hudTheme = HUDTheme.allCases[themePopup.indexOfSelectedItem]
        rebuildLook()
    }
}

extension RunningAppsTracker {
    /// 冲突提示里显示对方应用名
    func boundRowsName(_ bundleID: String) -> String {
        displayItems.first { $0.bundleID == bundleID }?.name
            ?? boundApps().first { $0.bundleID == bundleID }?.name
            ?? bundleID
    }
}
