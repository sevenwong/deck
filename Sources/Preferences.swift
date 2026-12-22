import AppKit
import UniformTypeIdentifiers

final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

final class AccentSliderCell: NSSliderCell {
    override func drawBar(inside rect: NSRect, flipped: Bool) {
        let trackH: CGFloat = 4
        let bar = NSRect(x: rect.minX, y: rect.midY - trackH / 2, width: rect.width, height: trackH)
        NSColor(calibratedWhite: 0, alpha: 0.15).setFill()
        NSBezierPath(roundedRect: bar, xRadius: trackH / 2, yRadius: trackH / 2).fill()
        let range = max(maxValue - minValue, 0.0001)
        let frac = CGFloat(min(max((doubleValue - minValue) / range, 0), 1))
        let fillW = bar.width * frac
        guard fillW > 0.5 else { return }
        let fill = NSRect(x: bar.minX, y: bar.minY, width: fillW, height: trackH)
        NSColor.controlAccentColor.setFill()
        NSBezierPath(roundedRect: fill, xRadius: trackH / 2, yRadius: trackH / 2).fill()
    }
}

/// 键盘预览：普通模式高亮可用键，高级模式显示占用（固定/自动/空闲）
final class KeyboardStripView: NSView {
    enum Style { case pool, occupancy }
    var style: Style = .pool
    var enabledSlots: Set<Int> = []
    var pinnedSlots: Set<Int> = []
    var autoSlots: Set<Int> = []

    private let keyW: CGFloat = 30
    private let keyH: CGFloat = 30
    private let gap: CGFloat = 5

    override func draw(_ dirtyRect: NSRect) {
        let totalW = CGFloat(10) * keyW + CGFloat(9) * gap
        let startX = (bounds.width - totalW) / 2
        for (rowIndex, range) in KeyTable.rows.enumerated() {
            let y = bounds.height - CGFloat(rowIndex + 1) * (keyH + 6)
            for i in range.0..<range.1 {
                let def = KeyTable.all[i]
                let col = i - (rowIndex == 0 ? 0 : (rowIndex == 1 ? 10 : (rowIndex == 2 ? 20 : 29)))
                let x = startX + CGFloat(col) * (keyW + gap)
                let rect = NSRect(x: x, y: y, width: keyW, height: keyH)

                var fill = NSColor(calibratedWhite: 0.92, alpha: 1)
                var text = NSColor(calibratedWhite: 0.66, alpha: 1)
                if style == .pool {
                    if enabledSlots.contains(i) {
                        fill = def.isDigit
                            ? NSColor(calibratedRed: 0.20, green: 0.78, blue: 0.35, alpha: 1)
                            : NSColor(calibratedRed: 0.00, green: 0.51, blue: 1.0, alpha: 1)
                        text = .white
                    }
                } else {
                    if pinnedSlots.contains(i) {
                        fill = NSColor(calibratedWhite: 0.13, alpha: 1)
                        text = .white
                    } else if autoSlots.contains(i) {
                        fill = NSColor(calibratedRed: 0.85, green: 0.92, blue: 1.0, alpha: 1)
                        text = NSColor(calibratedRed: 0.0, green: 0.45, blue: 0.95, alpha: 1)
                    }
                }
                fill.setFill()
                NSBezierPath(roundedRect: rect, xRadius: 6, yRadius: 6).fill()
                NSColor(calibratedWhite: 0, alpha: 0.10).setStroke()
                NSBezierPath(roundedRect: rect, xRadius: 6, yRadius: 6).stroke()

                let attrs: [NSAttributedString.Key: Any] = [
                    .font: NSFont.boldSystemFont(ofSize: 12),
                    .foregroundColor: text
                ]
                let s = def.label as NSString
                let sz = s.size(withAttributes: attrs)
                s.draw(at: NSPoint(x: rect.midX - sz.width / 2, y: rect.midY - sz.height / 2),
                       withAttributes: attrs)
            }
        }
    }
}

final class PreferencesWindowController: NSWindowController {
    static let shared = PreferencesWindowController()

    private let tabView = NSTabView()

    // 通用页
    private var triggerButtons: [NSButton] = []
    private let loginCheckbox = NSButton(checkboxWithTitle: "登录时自动启动", target: nil, action: nil)
    private let delaySlider = NSSlider()
    private let delayValue = NSTextField(labelWithString: "")
    private let showClosedCheckbox = NSButton(checkboxWithTitle: "高级模式下显示未打开的已固定应用",
                                               target: nil, action: nil)
    private let permissionLabel = NSTextField(labelWithString: "")
    private let checkButton = NSButton(title: "权限自检", target: nil, action: nil)

    // 键位页
    private let modeControl = NSSegmentedControl()
    private var charButtons: [NSButton] = []
    private var layoutButtons: [NSButton] = []
    private var filterButtons: [NSButton] = []
    private let basicCard = NSView()
    private let advancedCard = NSView()
    private let basicKeyboard = KeyboardStripView()
    private let advancedKeyboard = KeyboardStripView()
    private let basicCountLabel = NSTextField(labelWithString: "")
    private let capacityLabel = NSTextField(labelWithString: "")
    private let conflictBar = NSView()
    private let conflictLabel = NSTextField(wrappingLabelWithString: "")
    private let bindingScroll = NSScrollView()
    private let bindingContainer = FlippedView()
    private var boundRows: [BoundApp] = []
    private var capturingBundleID: String?
    private var captureMonitor: Any?
    private var filter: String = "all"
    private var hudPreview = HUDView()
    private var hudPreviewWidth: NSLayoutConstraint!
    private var hudPreviewHeight: NSLayoutConstraint!

    // 外观页
    private let iconSizeSlider = NSSlider()
    private let iconSizeValue = NSTextField(labelWithString: "")
    private let positionPopup = NSPopUpButton()
    private let screenPopup = NSPopUpButton()
    private let preview = AppearancePreview()

    private init() {
        let win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 700, height: 660),
                           styleMask: [.titled, .closable], backing: .buffered, defer: false)
        win.title = "Deck 偏好设置"
        win.isReleasedWhenClosed = false
        super.init(window: win)

        tabView.tabViewType = .topTabsBezelBorder
        tabView.translatesAutoresizingMaskIntoConstraints = false

        let g = NSTabViewItem(identifier: "general"); g.label = "通用"; g.view = buildGeneralPane()
        let k = NSTabViewItem(identifier: "keys"); k.label = "键位"; k.view = buildKeysPane()
        let a = NSTabViewItem(identifier: "appearance"); a.label = "外观"; a.view = buildAppearancePane()
        tabView.addTabViewItem(g); tabView.addTabViewItem(k); tabView.addTabViewItem(a)

        let container = NSView(frame: NSRect(x: 0, y: 0, width: 700, height: 660))
        container.addSubview(tabView)
        NSLayoutConstraint.activate([
            tabView.topAnchor.constraint(equalTo: container.topAnchor, constant: 10),
            tabView.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 10),
            tabView.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -10),
            tabView.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -10)
        ])
        win.contentView = container
        refresh()

        NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification,
            object: win, queue: .main) { [weak self] _ in self?.stopCapture() }
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - 通用页

    private func buildGeneralPane() -> NSView {
        let pane = NSView(frame: NSRect(x: 0, y: 0, width: 660, height: 580))
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 14
        stack.edgeInsets = NSEdgeInsets(top: 18, left: 22, bottom: 16, right: 22)
        stack.translatesAutoresizingMaskIntoConstraints = false
        pane.addSubview(stack)

        stack.addArrangedSubview(sectionTitle("全局触发键", "左右两侧同名键均可触发，所有键位模式共用。"))

        let grid = NSStackView()
        grid.orientation = .horizontal
        grid.spacing = 8
        grid.translatesAutoresizingMaskIntoConstraints = false
        grid.widthAnchor.constraint(equalToConstant: 610).isActive = true
        for (i, key) in TriggerKey.allCases.enumerated() {
            let b = NSButton(title: "\(key.symbol)  \(key.rawValue.capitalized)",
                             target: self, action: #selector(triggerClicked(_:)))
            b.bezelStyle = .rounded
            b.tag = i
            b.widthAnchor.constraint(equalToConstant: 140).isActive = true
            triggerButtons.append(b)
            grid.addArrangedSubview(b)
        }
        stack.addArrangedSubview(grid)

        stack.addArrangedSubview(sectionTitle("行为与启动", nil))
        loginCheckbox.target = self; loginCheckbox.action = #selector(loginToggled)
        stack.addArrangedSubview(loginCheckbox)

        delaySlider.cell = AccentSliderCell()
        delaySlider.minValue = 0; delaySlider.maxValue = 400
        delaySlider.isContinuous = true
        delaySlider.target = self; delaySlider.action = #selector(delayChanged)
        delaySlider.translatesAutoresizingMaskIntoConstraints = false
        delaySlider.widthAnchor.constraint(equalToConstant: 260).isActive = true
        configureValueLabel(delayValue)
        let delayRow = NSStackView(views: [label("按住触发键后延迟显示面板："), delaySlider, delayValue])
        delayRow.orientation = .horizontal
        delayRow.alignment = .centerY
        delayRow.spacing = 8
        stack.addArrangedSubview(delayRow)

        showClosedCheckbox.target = self; showClosedCheckbox.action = #selector(showClosedToggled)
        stack.addArrangedSubview(showClosedCheckbox)

        let sep = NSBox(); sep.boxType = .separator
        sep.translatesAutoresizingMaskIntoConstraints = false
        sep.widthAnchor.constraint(equalToConstant: 610).isActive = true
        stack.addArrangedSubview(sep)

        permissionLabel.font = .systemFont(ofSize: 12)
        permissionLabel.textColor = .secondaryLabelColor
        checkButton.target = self; checkButton.action = #selector(runSelfCheck)
        let permRow = NSStackView(views: [permissionLabel, checkButton])
        permRow.orientation = .horizontal
        permRow.spacing = 10
        stack.addArrangedSubview(permRow)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: pane.topAnchor),
            stack.leadingAnchor.constraint(equalTo: pane.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: pane.trailingAnchor)
        ])
        return pane
    }

    // MARK: - 键位页

    private func buildKeysPane() -> NSView {
        let pane = NSView(frame: NSRect(x: 0, y: 0, width: 660, height: 580))
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.edgeInsets = NSEdgeInsets(top: 16, left: 22, bottom: 14, right: 22)
        stack.translatesAutoresizingMaskIntoConstraints = false
        pane.addSubview(stack)

        modeControl.segmentCount = 2
        modeControl.setLabel("自动分配", forSegment: 0)
        modeControl.setLabel("自定义绑定", forSegment: 1)
        modeControl.trackingMode = .selectOne
        modeControl.target = self; modeControl.action = #selector(modeChanged)
        modeControl.translatesAutoresizingMaskIntoConstraints = false
        modeControl.widthAnchor.constraint(equalToConstant: 300).isActive = true
        stack.addArrangedSubview(modeControl)

        // 普通模式卡片
        basicCard.translatesAutoresizingMaskIntoConstraints = false
        basicCard.widthAnchor.constraint(equalToConstant: 610).isActive = true
        basicCard.heightAnchor.constraint(equalToConstant: 410).isActive = true
        buildBasicCard()
        stack.addArrangedSubview(basicCard)

        // 高级模式卡片
        advancedCard.translatesAutoresizingMaskIntoConstraints = false
        advancedCard.widthAnchor.constraint(equalToConstant: 610).isActive = true
        advancedCard.heightAnchor.constraint(equalToConstant: 410).isActive = true
        buildAdvancedCard()
        stack.addArrangedSubview(advancedCard)

        // 面板实时预览
        let previewBox = NSView()
        previewBox.wantsLayer = true
        previewBox.layer?.backgroundColor = NSColor(calibratedWhite: 0.12, alpha: 1).cgColor
        previewBox.layer?.cornerRadius = 10
        previewBox.translatesAutoresizingMaskIntoConstraints = false
        previewBox.widthAnchor.constraint(equalToConstant: 610).isActive = true
        previewBox.heightAnchor.constraint(equalToConstant: 96).isActive = true
        hudPreview.translatesAutoresizingMaskIntoConstraints = false
        previewBox.addSubview(hudPreview)
        hudPreviewWidth = hudPreview.widthAnchor.constraint(equalToConstant: 300)
        hudPreviewHeight = hudPreview.heightAnchor.constraint(equalToConstant: 60)
        NSLayoutConstraint.activate([
            hudPreview.centerXAnchor.constraint(equalTo: previewBox.centerXAnchor),
            hudPreview.centerYAnchor.constraint(equalTo: previewBox.centerYAnchor),
            hudPreviewWidth, hudPreviewHeight
        ])
        stack.addArrangedSubview(previewBox)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: pane.topAnchor),
            stack.leadingAnchor.constraint(equalTo: pane.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: pane.trailingAnchor)
        ])
        return pane
    }

    private func buildBasicCard() {
        let title = label("按字符范围与键盘区域决定可用键，应用按打开顺序占键，退出即释放。")
        title.font = .systemFont(ofSize: 11.5)
        title.textColor = .secondaryLabelColor
        title.preferredMaxLayoutWidth = 580
        basicCard.addSubview(title)
        title.frame = NSRect(x: 0, y: 380, width: 590, height: 18)

        let charTitle = label("字符范围"); charTitle.font = .systemFont(ofSize: 11, weight: .semibold)
        charTitle.frame = NSRect(x: 0, y: 350, width: 100, height: 18)
        basicCard.addSubview(charTitle)
        for (i, m) in CharMode.allCases.enumerated() {
            let b = NSButton(title: m.label, target: self, action: #selector(charClicked(_:)))
            b.bezelStyle = .rounded; b.tag = i
            b.frame = NSRect(x: CGFloat(i) * 170, y: 322, width: 160, height: 26)
            charButtons.append(b); basicCard.addSubview(b)
        }

        let layoutTitle = label("键盘区域"); layoutTitle.font = .systemFont(ofSize: 11, weight: .semibold)
        layoutTitle.frame = NSRect(x: 0, y: 292, width: 100, height: 18)
        basicCard.addSubview(layoutTitle)
        for (i, m) in KeyLayout.allCases.enumerated() {
            let b = NSButton(title: m.label, target: self, action: #selector(layoutClicked(_:)))
            b.bezelStyle = .rounded; b.tag = i
            b.frame = NSRect(x: CGFloat(i) * 190, y: 264, width: 180, height: 26)
            layoutButtons.append(b); basicCard.addSubview(b)
        }

        basicKeyboard.frame = NSRect(x: 0, y: 60, width: 380, height: 160)
        basicCard.addSubview(basicKeyboard)
        basicCountLabel.font = .systemFont(ofSize: 11.5)
        basicCountLabel.textColor = .secondaryLabelColor
        basicCountLabel.frame = NSRect(x: 400, y: 150, width: 200, height: 40)
        basicCard.addSubview(basicCountLabel)
    }

    private func buildAdvancedCard() {
        // 冲突条
        conflictBar.wantsLayer = true
        conflictBar.layer?.backgroundColor = NSColor(calibratedRed: 1, green: 0.96, blue: 0.86, alpha: 1).cgColor
        conflictBar.layer?.cornerRadius = 8
        conflictBar.frame = NSRect(x: 0, y: 380, width: 610, height: 46)
        conflictBar.isHidden = true
        conflictLabel.font = .systemFont(ofSize: 11.5)
        conflictLabel.frame = NSRect(x: 10, y: 6, width: 400, height: 34)
        conflictBar.addSubview(conflictLabel)
        let swap = NSButton(title: "互换", target: self, action: #selector(conflictSwap))
        swap.bezelStyle = .rounded; swap.frame = NSRect(x: 416, y: 10, width: 58, height: 26)
        let replace = NSButton(title: "覆盖", target: self, action: #selector(conflictReplace))
        replace.bezelStyle = .rounded; replace.frame = NSRect(x: 478, y: 10, width: 58, height: 26)
        let cancel = NSButton(title: "取消", target: self, action: #selector(conflictCancel))
        cancel.bezelStyle = .rounded; cancel.frame = NSRect(x: 540, y: 10, width: 58, height: 26)
        conflictBar.addSubview(swap); conflictBar.addSubview(replace); conflictBar.addSubview(cancel)
        advancedCard.addSubview(conflictBar)

        for i in 0..<3 {
            let b = NSButton(title: ["全部", "已固定", "自动"][i], target: self, action: #selector(filterClicked(_:)))
            b.bezelStyle = .rounded; b.tag = i
            b.frame = NSRect(x: CGFloat(i) * 92, y: 350, width: 86, height: 24)
            filterButtons.append(b); advancedCard.addSubview(b)
        }

        capacityLabel.font = .systemFont(ofSize: 11.5)
        capacityLabel.textColor = .secondaryLabelColor
        capacityLabel.frame = NSRect(x: 290, y: 352, width: 180, height: 20)
        advancedCard.addSubview(capacityLabel)

        let add = NSButton(title: "+ 固定应用", target: self, action: #selector(addAppClicked))
        add.bezelStyle = .rounded
        add.frame = NSRect(x: 490, y: 348, width: 110, height: 26)
        advancedCard.addSubview(add)

        bindingScroll.hasVerticalScroller = true
        bindingScroll.drawsBackground = false
        bindingScroll.borderType = .bezelBorder
        bindingScroll.frame = NSRect(x: 0, y: 130, width: 610, height: 210)
        bindingContainer.frame = NSRect(x: 0, y: 0, width: 590, height: 0)
        bindingScroll.documentView = bindingContainer
        advancedCard.addSubview(bindingScroll)

        let ovTitle = label("键位占用总览")
        ovTitle.font = .systemFont(ofSize: 11, weight: .semibold)
        ovTitle.frame = NSRect(x: 0, y: 108, width: 200, height: 18)
        advancedCard.addSubview(ovTitle)
        advancedKeyboard.frame = NSRect(x: 0, y: 0, width: 380, height: 100)
        advancedCard.addSubview(advancedKeyboard)
    }

    // MARK: - 外观页

    private func buildAppearancePane() -> NSView {
        let pane = NSView(frame: NSRect(x: 0, y: 0, width: 660, height: 580))
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 14
        stack.edgeInsets = NSEdgeInsets(top: 18, left: 22, bottom: 16, right: 22)
        stack.translatesAutoresizingMaskIntoConstraints = false
        pane.addSubview(stack)

        stack.addArrangedSubview(sectionTitle("面板外观", "调整下方参数可实时预览面板尺寸与位置。"))

        iconSizeSlider.cell = AccentSliderCell()
        iconSizeSlider.minValue = 32; iconSizeSlider.maxValue = 54
        iconSizeSlider.isContinuous = true
        iconSizeSlider.target = self; iconSizeSlider.action = #selector(appearanceChanged)
        iconSizeSlider.translatesAutoresizingMaskIntoConstraints = false
        iconSizeSlider.widthAnchor.constraint(equalToConstant: 260).isActive = true
        configureValueLabel(iconSizeValue)
        let sizeRow = NSStackView(views: [label("图标大小："), iconSizeSlider, iconSizeValue])
        sizeRow.orientation = .horizontal; sizeRow.alignment = .centerY; sizeRow.spacing = 8
        stack.addArrangedSubview(sizeRow)

        positionPopup.addItems(withTitles: ["屏幕居中", "靠近程序坞（底部）", "靠近菜单栏（顶部）"])
        positionPopup.target = self; positionPopup.action = #selector(appearanceChanged)
        positionPopup.translatesAutoresizingMaskIntoConstraints = false
        positionPopup.widthAnchor.constraint(equalToConstant: 220).isActive = true
        stack.addArrangedSubview(formRow("显示位置", positionPopup))

        screenPopup.addItems(withTitles: ["鼠标所在屏幕", "主显示器", "当前活跃窗口屏幕"])
        screenPopup.target = self; screenPopup.action = #selector(appearanceChanged)
        screenPopup.translatesAutoresizingMaskIntoConstraints = false
        screenPopup.widthAnchor.constraint(equalToConstant: 220).isActive = true
        stack.addArrangedSubview(formRow("目标屏幕", screenPopup))

        preview.translatesAutoresizingMaskIntoConstraints = false
        preview.widthAnchor.constraint(equalToConstant: 600).isActive = true
        preview.heightAnchor.constraint(equalToConstant: 230).isActive = true
        stack.addArrangedSubview(preview)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: pane.topAnchor),
            stack.leadingAnchor.constraint(equalTo: pane.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: pane.trailingAnchor)
        ])
        return pane
    }

    // MARK: - 工具

    private func label(_ text: String) -> NSTextField { NSTextField(labelWithString: text) }

    private func sectionTitle(_ title: String, _ sub: String?) -> NSView {
        let t = NSTextField(labelWithString: title)
        t.font = .systemFont(ofSize: 13, weight: .semibold)
        let s = NSStackView()
        s.orientation = .vertical
        s.alignment = .leading
        s.spacing = 2
        s.addArrangedSubview(t)
        if let sub = sub {
            let l = label(sub); l.font = .systemFont(ofSize: 11.5); l.textColor = .secondaryLabelColor
            s.addArrangedSubview(l)
        }
        return s
    }

    private func formRow(_ title: String, _ control: NSView) -> NSStackView {
        let t = label(title)
        t.alignment = .right
        t.translatesAutoresizingMaskIntoConstraints = false
        t.widthAnchor.constraint(equalToConstant: 80).isActive = true
        let row = NSStackView(views: [t, control])
        row.orientation = .horizontal
        row.spacing = 10
        row.alignment = .centerY
        return row
    }

    private func configureValueLabel(_ l: NSTextField) {
        l.font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        l.textColor = .secondaryLabelColor
        l.translatesAutoresizingMaskIntoConstraints = false
        l.widthAnchor.constraint(equalToConstant: 60).isActive = true
    }

    // MARK: - 刷新

    func refresh() {
        let store = ConfigStore.shared
        for (i, b) in triggerButtons.enumerated() {
            b.state = TriggerKey.allCases[i] == store.trigger ? .on : .off
        }
        loginCheckbox.state = store.launchAtLogin ? .on : .off
        delaySlider.integerValue = store.launchDelay
        delayValue.stringValue = "\(store.launchDelay) ms"
        showClosedCheckbox.state = store.showClosed ? .on : .off
        permissionLabel.stringValue = "按键监听权限：点右侧自检确认"
        permissionLabel.textColor = .secondaryLabelColor

        modeControl.selectedSegment = store.mode == .advanced ? 1 : 0
        for (i, b) in charButtons.enumerated() { b.state = CharMode.allCases[i] == store.charMode ? .on : .off }
        for (i, b) in layoutButtons.enumerated() { b.state = KeyLayout.allCases[i] == store.layout ? .on : .off }
        for (i, b) in filterButtons.enumerated() {
            let f = ["all", "pinned", "auto"][i]
            b.state = f == filter ? .on : .off
        }

        let a = store.appearance
        iconSizeSlider.doubleValue = min(max(a.iconSize, 32), 54)
        iconSizeValue.stringValue = "\(Int(a.iconSize)) px"
        let posIndex = ["center", "bottom", "top"].firstIndex(of: a.position) ?? 0
        positionPopup.selectItem(at: posIndex)
        let screenIndex = ["mouse", "main", "focus"].firstIndex(of: a.screen) ?? 0
        screenPopup.selectItem(at: screenIndex)
        preview.apply(a)
        preview.reloadItems()

        reloadBindings()
        refreshHudPreview()
    }

    private func reloadBindings() {
        let store = ConfigStore.shared
        let adv = store.mode == .advanced
        basicCard.isHidden = adv
        advancedCard.isHidden = !adv

        let pool = Set(store.keyPool)
        basicKeyboard.style = .pool
        basicKeyboard.enabledSlots = pool
        basicKeyboard.needsDisplay = true
        basicCountLabel.stringValue = "\(store.layout.label) · \(store.charMode.label)\n共 \(pool.count) 个可用键"

        let all = RunningAppsTracker.shared.boundApps()
        boundRows = all.filter { row in
            filter == "all" ? true : (filter == "pinned" ? row.pinned : !row.pinned)
        }
        let pinned = Set(all.filter { $0.pinned }.compactMap { $0.slot })
        let auto = Set(all.filter { !$0.pinned }.compactMap { $0.slot })
        advancedKeyboard.style = .occupancy
        advancedKeyboard.pinnedSlots = pinned
        advancedKeyboard.autoSlots = auto
        advancedKeyboard.needsDisplay = true
        let free = 36 - pinned.count - auto.count
        capacityLabel.stringValue = "空闲 \(free) / 36 键"

        let w = max(560, bindingScroll.contentSize.width)
        bindingContainer.subviews.forEach { $0.removeFromSuperview() }
        let rowH: CGFloat = 38
        bindingContainer.frame = NSRect(x: 0, y: 0, width: w,
                                        height: CGFloat(max(1, boundRows.count)) * rowH)
        if boundRows.isEmpty {
            let empty = label("这里还没有应用。点「+ 固定应用」给常用应用绑一个专属键。")
            empty.font = .systemFont(ofSize: 12)
            empty.textColor = .secondaryLabelColor
            empty.frame = NSRect(x: 8, y: 8, width: w - 16, height: 20)
            bindingContainer.addSubview(empty)
        }
        for (i, app) in boundRows.enumerated() {
            let y = CGFloat(i) * rowH
            let badge = NSView()
            badge.wantsLayer = true
            badge.layer?.cornerRadius = 6
            badge.layer?.backgroundColor = (app.pinned
                ? NSColor(calibratedWhite: 0.12, alpha: 1)
                : NSColor(calibratedRed: 0.87, green: 0.93, blue: 1, alpha: 1)).cgColor
            badge.frame = NSRect(x: 6, y: y + 5, width: 28, height: 26)
            let bt = label(app.slot.flatMap { KeyTable.label(at: $0) } ?? "无")
            bt.font = .boldSystemFont(ofSize: 12)
            bt.textColor = app.pinned ? .white : .controlAccentColor
            bt.alignment = .center
            bt.frame = NSRect(x: 0, y: 3, width: 28, height: 20)
            badge.addSubview(bt)
            bindingContainer.addSubview(badge)

            var x: CGFloat = 42
            if let icon = app.icon {
                let iv = NSImageView(frame: NSRect(x: x, y: y + 5, width: 26, height: 26))
                iv.image = icon
                iv.imageScaling = .scaleProportionallyUpOrDown
                bindingContainer.addSubview(iv)
                x += 32
            }
            let name = label(app.isRunning ? app.name : app.name + "（未打开）")
            name.font = .systemFont(ofSize: 12.5)
            name.lineBreakMode = .byTruncatingTail
            name.frame = NSRect(x: x, y: y + 9, width: max(80, w - x - 200), height: 18)
            if !app.isRunning { name.textColor = .secondaryLabelColor }
            bindingContainer.addSubview(name)

            let tag = label(app.pinned ? "固定" : "自动")
            tag.font = .systemFont(ofSize: 10.5)
            tag.textColor = app.pinned ? .controlAccentColor : .secondaryLabelColor
            tag.frame = NSRect(x: w - 200, y: y + 10, width: 34, height: 16)
            bindingContainer.addSubview(tag)

            if app.pinned {
                let rebind = NSButton(title: capturingBundleID == app.bundleID ? "按新键…" : "改键",
                                      target: self, action: #selector(rebindClicked(_:)))
                rebind.bezelStyle = .rounded
                rebind.controlSize = .small
                rebind.tag = i
                rebind.frame = NSRect(x: w - 158, y: y + 5, width: 72, height: 26)
                bindingContainer.addSubview(rebind)
                let unpin = NSButton(title: "解除", target: self, action: #selector(unpinClicked(_:)))
                unpin.bezelStyle = .rounded
                unpin.controlSize = .small
                unpin.tag = i
                unpin.frame = NSRect(x: w - 80, y: y + 5, width: 64, height: 26)
                bindingContainer.addSubview(unpin)
            } else {
                let pin = NSButton(title: "固定为专属键", target: self, action: #selector(pinAutoClicked(_:)))
                pin.bezelStyle = .rounded
                pin.controlSize = .small
                pin.tag = i
                pin.frame = NSRect(x: w - 128, y: y + 5, width: 112, height: 26)
                bindingContainer.addSubview(pin)
            }
        }
    }

    private func refreshHudPreview() {
        let items = Array(RunningAppsTracker.shared.displayItems.prefix(6)).map(HUDItem.init)
        hudPreview.items = items
        hudPreview.scale = 0.5
        hudPreview.needsDisplay = true
        let size = hudPreview.preferredSize
        hudPreviewWidth.constant = size.width
        hudPreviewHeight.constant = size.height
    }

    func show(tab: Int = 0) {
        stopCapture()
        refresh()
        if tab >= 0, tab < tabView.numberOfTabViewItems {
            tabView.selectTabViewItem(at: tab)
        }
        window?.center()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        window?.makeFirstResponder(nil)
        DispatchQueue.main.async { [weak self] in self?.reloadBindings() }
    }

    // MARK: - 通用动作

    @objc private func triggerClicked(_ sender: NSButton) {
        let key = TriggerKey.allCases[sender.tag]
        ConfigStore.shared.trigger = key
        (NSApp.delegate as? AppDelegate)?.applyHotkeySettings()
        refresh()
    }

    @objc private func loginToggled() {
        ConfigStore.shared.setLaunchAtLogin(loginCheckbox.state == .on)
    }

    @objc private func delayChanged() {
        let v = Int(delaySlider.integerValue)
        delayValue.stringValue = "\(v) ms"
        ConfigStore.shared.launchDelay = v
        (NSApp.delegate as? AppDelegate)?.applyHotkeySettings()
    }

    @objc private func showClosedToggled() {
        ConfigStore.shared.showClosed = showClosedCheckbox.state == .on
        reloadBindings()
        refreshHudPreview()
    }

    @objc private func runSelfCheck() {
        (NSApp.delegate as? AppDelegate)?.performSelfCheck { [weak self] ok, _ in
            self?.permissionLabel.stringValue = ok ? "按键监听权限：正常" : "按键监听权限：未生效"
            self?.permissionLabel.textColor = ok ? .systemGreen : .systemRed
            if !ok { (NSApp.delegate as? AppDelegate)?.showPermissionAlertPublic() }
        }
    }

    // MARK: - 键位动作

    @objc private func modeChanged() {
        stopCapture()
        ConfigStore.shared.mode = modeControl.selectedSegment == 1 ? .advanced : .basic
        reloadBindings()
        refreshHudPreview()
    }

    @objc private func charClicked(_ sender: NSButton) {
        ConfigStore.shared.charMode = CharMode.allCases[sender.tag]
        refresh()
    }

    @objc private func layoutClicked(_ sender: NSButton) {
        ConfigStore.shared.layout = KeyLayout.allCases[sender.tag]
        refresh()
    }

    @objc private func filterClicked(_ sender: NSButton) {
        filter = ["all", "pinned", "auto"][sender.tag]
        reloadBindings()
    }

    private func beginCapture(bundleID: String) {
        stopCapture()
        capturingBundleID = bundleID
        reloadBindings()
        captureMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self else { return event }
            if event.keyCode == 53 {
                self.stopCapture(); self.reloadBindings()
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
                let alert = NSAlert()
                alert.messageText = "键位 \(KeyTable.label(at: slot)) 已被「\(name)」占用"
                alert.informativeText = "要互换两个应用的键位，还是覆盖原绑定？"
                alert.addButton(withTitle: "互换")
                alert.addButton(withTitle: "覆盖")
                alert.addButton(withTitle: "取消")
                let r = alert.runModal()
                let resolution: RunningAppsTracker.ConflictResolution
                if r == .alertFirstButtonReturn { resolution = .swap }
                else if r == .alertSecondButtonReturn { resolution = .replace }
                else { resolution = .cancel }
                if resolution != .cancel {
                    RunningAppsTracker.shared.pin(bundleID: bundleID, toSlot: slot, resolution: resolution)
                }
            } else {
                RunningAppsTracker.shared.pin(bundleID: bundleID, toSlot: slot)
            }
            self.reloadBindings()
            self.refreshHudPreview()
            return nil
        }
    }

    private func stopCapture() {
        if let m = captureMonitor { NSEvent.removeMonitor(m) }
        captureMonitor = nil
        capturingBundleID = nil
    }

    @objc private func rebindClicked(_ sender: NSButton) {
        let i = sender.tag
        guard i >= 0, i < boundRows.count else { return }
        let id = boundRows[i].bundleID
        if capturingBundleID == id { stopCapture(); reloadBindings() }
        else { beginCapture(bundleID: id) }
    }

    @objc private func unpinClicked(_ sender: NSButton) {
        let i = sender.tag
        guard i >= 0, i < boundRows.count else { return }
        RunningAppsTracker.shared.unpin(bundleID: boundRows[i].bundleID)
        reloadBindings()
        refreshHudPreview()
    }

    @objc private func pinAutoClicked(_ sender: NSButton) {
        let i = sender.tag
        guard i >= 0, i < boundRows.count else { return }
        beginCapture(bundleID: boundRows[i].bundleID)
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
            self.reloadBindings()
            self.refreshHudPreview()
        }
        if let window = window { panel.beginSheetModal(for: window, completionHandler: finish) }
        else { finish(panel.runModal()) }
    }

    private var pendingConflict: (bundleID: String, slot: Int)?
    @objc private func conflictSwap() { resolveConflict(.swap) }
    @objc private func conflictReplace() { resolveConflict(.replace) }
    @objc private func conflictCancel() {
        pendingConflict = nil
        conflictBar.isHidden = true
    }
    private func resolveConflict(_ r: RunningAppsTracker.ConflictResolution) {
        guard let c = pendingConflict else { return }
        RunningAppsTracker.shared.pin(bundleID: c.bundleID, toSlot: c.slot, resolution: r)
        pendingConflict = nil
        conflictBar.isHidden = true
        reloadBindings()
        refreshHudPreview()
    }

    // MARK: - 外观动作

    @objc private func appearanceChanged() {
        var a = ConfigStore.shared.appearance
        a.iconSize = iconSizeSlider.doubleValue
        iconSizeValue.stringValue = "\(Int(a.iconSize)) px"
        a.position = ["center", "bottom", "top"][positionPopup.indexOfSelectedItem]
        a.screen = ["mouse", "main", "focus"][screenPopup.indexOfSelectedItem]
        ConfigStore.shared.appearance = a
        preview.apply(a)
        preview.reloadItems()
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
