import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private let monitor = HotkeyMonitor()
    private let hud = HUDController()
    private var retryTimer: Timer?
    private var didWarnPermission = false
    private var isPaused = false
    private var pauseMenuItem: NSMenuItem?
    private var lastFrontmostBundleID: String?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let args = CommandLine.arguments

        if args.contains("--debug-hud") {
            RunningAppsTracker.shared.start()
            hud.show()
            return
        }
        if args.contains("--debug-prefs") || args.contains("--debug-appearance") || args.contains("--debug-bindings") {
            RunningAppsTracker.shared.start()
            RunningAppsTracker.shared.refresh()
            let tab = args.contains("--debug-appearance") ? 2 : (args.contains("--debug-bindings") ? 1 : 0)
            PreferencesWindowController.shared.show(tab: tab)
            return
        }
        if let i = args.firstIndex(of: "--debug-hud-rows"), i + 1 < args.count,
           let n = Int(args[i + 1]) {
            RunningAppsTracker.shared.start()
            hud.debugSyntheticCount = n
            hud.show()
            return
        }
        if args.contains("--debug-hover") {
            RunningAppsTracker.shared.start()
            hud.show()
            // 把鼠标移到第 2 个图标上，验证悬停高亮（仅调试用）
            let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
            if let p = hud.itemScreenPoint(1) {
                let src = CGEventSource(stateID: .hidSystemState)
                let cg = CGPoint(x: p.x, y: primaryHeight - p.y)
                CGEvent(mouseEventSource: src, mouseType: .mouseMoved,
                        mouseCursorPosition: cg, mouseButton: .left)?.post(tap: .cghidEventTap)
            }
            return
        }
        if args.contains("--selftest") {
            RunningAppsTracker.shared.start()
            runSelfTest()
            return
        }
        if args.contains("--selftest-click") {
            RunningAppsTracker.shared.start()
            runClickSelfTest()
            return
        }
        if args.contains("--selftest-lostkey") {
            RunningAppsTracker.shared.start()
            runLostKeySelfTest()
            return
        }
        if args.contains("--selftest-bindings") {
            runBindingSelfTest()
            return
        }
        if args.contains("--selftest-launch") {
            RunningAppsTracker.shared.start()
            runLaunchSelfTest()
            return
        }
        if args.contains("--selftest-v2") {
            runV2SelfTest()
            return
        }

        setupStatusItem()
        applyTrigger(ConfigStore.shared.trigger)
        monitor.showDelay = ConfigStore.shared.launchDelay
        RunningAppsTracker.shared.start()

        monitor.onShow = { [weak self] in self?.hud.show() }
        monitor.onHide = { [weak self] in
            guard let self = self else { return }
            // 关闭「松开修饰键关闭面板」时保留悬浮，便于鼠标点选，按 Esc 或点击后收起
            if ConfigStore.shared.hideOnModifierRelease { self.hud.triggerReleased() }
        }
        monitor.onCancel = { [weak self] in self?.hud.hide() }
        monitor.onSelect = { [weak self] slot in self?.activate(slot: slot, via: "key") }
        monitor.onDoubleTap = { [weak self] in self?.togglePause() }
        monitor.silentGate = { _, _ in
            let front = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""
            return ConfigStore.shared.silentMode(for: front)
        }
        hud.onSelect = { [weak self] index in
            guard let self = self, index >= 0, index < self.hud.currentItems.count else { return }
            self.activate(bundleID: self.hud.currentItems[index].bundleID, via: "click")
        }

        // 锁屏 / 睡眠 / 快速用户切换：系统可能吞掉「松开触发键」，无条件复位 + 收起
        let ws = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.sessionDidResignActiveNotification,
                     NSWorkspace.screensDidSleepNotification,
                     NSWorkspace.willSleepNotification] {
            ws.addObserver(self, selector: #selector(systemWillHide(_:)), name: name, object: nil)
        }

        startMonitorWithRetry()

        // tapCreate 在没有权限时也会返回成功（静默失败），所以必须主动要权限 + 自检
        requestSystemPermissions()
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            self?.selfCheck { ok, detail in
                self?.writeDiagnostic("startup selfCheck ok=\(ok) \(detail)")
                if !ok { self?.showPermissionAlert(detail: detail) }
            }
        }
    }

    // MARK: - 权限

    /// 触发 macOS 自带的授权弹窗，把 App 加进「辅助功能」和「输入监控」列表
    private func requestSystemPermissions() {
        if !AXIsProcessTrusted() {
            let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
            _ = AXIsProcessTrustedWithOptions(opts as CFDictionary)
        }
        if !CGPreflightListenEventAccess() {
            _ = CGRequestListenEventAccess()
        }
        writeDiagnostic("permissions: AXIsProcessTrusted=\(AXIsProcessTrusted()) listenEvent=\(CGPreflightListenEventAccess())")
    }

    /// 往事件流注入一次合成的触发键，看自己的 tap 能不能收到。
    /// 收不到 = 权限没生效（这是唯一可靠的判据，AXIsProcessTrusted 会骗人）。
    private func selfCheck(_ done: @escaping (Bool, String) -> Void) {
        var received = false
        monitor.onAnyEvent = { received = true }
        let savedShow = monitor.onShow
        let savedHide = monitor.onHide
        monitor.onShow = {}
        monitor.onHide = {}

        let src = CGEventSource(stateID: .hidSystemState)
        let triggerKeycode = CGKeyCode(monitor.trigger.keycodes[0])
        func post(_ flags: CGEventFlags) {
            guard let e = CGEvent(keyboardEventSource: src, virtualKey: triggerKeycode, keyDown: true) else { return }
            e.type = .flagsChanged
            e.flags = flags
            e.post(tap: .cghidEventTap)
        }
        post(monitor.trigger.flag)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            post([])
            self.monitor.onShow = savedShow
            self.monitor.onHide = savedHide
            self.monitor.onAnyEvent = nil
            let detail = "ax=\(AXIsProcessTrusted()) listen=\(CGPreflightListenEventAccess()) tapRunning=\(self.monitor.isRunning) eventsReceived=\(received)"
            if received {
                NotificationCenter.default.post(name: NSNotification.Name("DeckPermissionReady"), object: nil)
            }
            done(received, detail)
        }
    }

    private func writeDiagnostic(_ message: String) {
        let url = ConfigStore.shared.diagnosticLogURL
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        let line = "\(formatter.string(from: Date())) \(message)\n"
        guard let data = line.data(using: .utf8) else { return }
        if let handle = try? FileHandle(forWritingTo: url) {
            handle.seekToEndOfFile()
            handle.write(data)
            try? handle.close()
        } else {
            try? data.write(to: url)
        }
    }

    // MARK: - 监听启动

    private func startMonitorWithRetry() {
        if monitor.start() { return }

        if !didWarnPermission {
            didWarnPermission = true
            showPermissionAlert()
        }

        // 授权后自动生效，不用重启 App
        let timer = Timer(timeInterval: 3, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if self.monitor.start() {
                self.retryTimer?.invalidate()
                self.retryTimer = nil
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        retryTimer = timer
    }

    private func showPermissionAlert(detail: String = "") {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Deck 还没拿到按键监听权限"
        alert.informativeText = """
        必须在两个地方都勾选 Deck（缺一个都不行）：

        1. 系统设置 → 隐私与安全性 → 辅助功能 → 勾选 Deck
        2. 系统设置 → 隐私与安全性 → 输入监控 → 勾选 Deck

        如果列表里的 Deck 点了没反应，先把它删掉（选中后按「-」），
        再点「+」重新添加 /Applications/Deck.app。

        勾选后点下面的「重新自检」。
        """
        if !detail.isEmpty {
            alert.informativeText += "\n诊断：\(detail)"
        }
        alert.addButton(withTitle: "打开辅助功能设置")
        alert.addButton(withTitle: "打开输入监控设置")
        alert.addButton(withTitle: "重新自检")
        alert.addButton(withTitle: "稍后")

        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            openSettings("Privacy_Accessibility")
        } else if response == .alertSecondButtonReturn {
            openSettings("Privacy_ListenEvent")
        } else if response == .alertThirdButtonReturn {
            selfCheck { [weak self] ok, detail in
                self?.writeDiagnostic("manual selfCheck ok=\(ok) \(detail)")
                if ok {
                    let okAlert = NSAlert()
                    okAlert.messageText = "权限正常"
                    okAlert.informativeText = "按键监听已生效，现在按住触发键试试。"
                    okAlert.runModal()
                } else {
                    self?.showPermissionAlert(detail: detail)
                }
            }
        }
    }

    private func openSettings(_ pane: String) {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func systemWillHide(_ note: Notification) {
        monitor.forceReset()
        hud.hide()
    }

    func applyTrigger(_ key: TriggerKey) {
        monitor.trigger = key
        monitor.showDelay = ConfigStore.shared.launchDelay
        monitor.forceReset()
    }

    /// 偏好设置改动后统一同步事件层
    func applyHotkeySettings() {
        monitor.trigger = ConfigStore.shared.trigger
        monitor.showDelay = ConfigStore.shared.launchDelay
        monitor.paused = isPaused
        monitor.forceReset()
        updatePauseUI()
    }

    // MARK: - 双击暂停 / 恢复

    @objc private func togglePauseFromMenu() { togglePause() }

    private func togglePause() {
        isPaused.toggle()
        monitor.paused = isPaused
        monitor.forceReset()
        hud.hide()
        updatePauseUI()
        DeckToast.shared.show(isPaused ? "Deck 已暂停" : "Deck 已恢复")
        writeDiagnostic("doubleTap pause=\(isPaused)")
    }

    private func updatePauseUI() {
        statusItem?.button?.alphaValue = isPaused ? 0.45 : 1.0
        let verb = isPaused ? "恢复" : "暂停"
        pauseMenuItem?.title = "\(verb) Deck (双击 \(ConfigStore.shared.trigger.symbol))"
    }

    // MARK: - 自检：合成按键，验证事件链路

    private func log(_ s: String) {
        FileHandle.standardError.write((s + "\n").data(using: .utf8)!)
    }

    /// 1.38 配置持久化 + 双击暂停状态机自检
    private func runV2SelfTest() {
        _ = ConfigStore.shared.trigger   // 先触发 14 项 deck.v2.* 同步
        let d = UserDefaults.standard
        let keys = ["deck.v2.triggerModifier", "deck.v2.triggerDelayMs",
                    "deck.v2.showClosedPinned", "deck.v2.hideActiveOnRetap",
                    "deck.v2.hideOnModifierRelease", "deck.v2.bindingMode",
                    "deck.v2.charScope", "deck.v2.keyboardArea", "deck.v2.pinnedApps",
                    "deck.v2.silentApps", "deck.v2.hudTheme", "deck.v2.iconSize",
                    "deck.v2.hudPosition", "deck.v2.targetScreen"]
        let missing = keys.filter { d.object(forKey: $0) == nil }
        log("v2 config keys missing=\(missing)")
        guard missing.isEmpty else { exit(2) }

        monitor.trigger = ConfigStore.shared.trigger
        monitor.watchdogEnabled = false
        monitor.paused = false
        var doubleTaps = 0
        monitor.onDoubleTap = { doubleTaps += 1 }
        guard monitor.start() else { log("v2 tap create failed"); exit(3) }

        let src = CGEventSource(stateID: .hidSystemState)
        let code = CGKeyCode(monitor.trigger.keycodes[0])
        let flag = monitor.trigger.flag
        func post(_ flags: CGEventFlags) {
            guard let e = CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: true) else { return }
            e.type = .flagsChanged
            e.flags = flags
            e.post(tap: .cghidEventTap)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { post(flag) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) { post([]) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.48) { post(flag) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.60) { post([]) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.log("v2 doubleTaps=\(doubleTaps)")
            exit(doubleTaps == 1 ? 0 : 4)
        }
    }

    private func runSelfTest() {
        let store = ConfigStore.shared
        monitor.trigger = store.trigger
        monitor.showDelay = 0   // 自检不等延迟
        let trigger = monitor.trigger
        let leftCode = trigger.keycodes[0]
        let rightCode = trigger.keycodes.count > 1 ? trigger.keycodes[1] : leftCode

        log("selftest: AXIsProcessTrusted=\(AXIsProcessTrusted()) trigger=\(trigger.rawValue) codes=\(leftCode)/\(rightCode)")

        monitor.watchdogEnabled = false

        var showCount = 0
        monitor.onShow = { [weak self] in showCount += 1; self?.log("EVENT onShow #\(showCount)"); self?.hud.show() }
        monitor.onHide = { [weak self] in self?.log("EVENT onHide"); self?.hud.hide() }
        monitor.onCancel = { [weak self] in self?.log("EVENT onCancel"); self?.hud.hide() }
        monitor.onSelect = { [weak self] slot in
            self?.log("EVENT onSelect(slot=\(slot))")
            self?.activate(slot: slot, via: "selftest")
        }

        let ok = monitor.start()
        log("tap created=\(ok)")
        guard ok else { exit(2) }

        let src = CGEventSource(stateID: .hidSystemState)
        func post(flags: CGEventFlags, code: Int64, tag: String) {
            guard let e = CGEvent(keyboardEventSource: src, virtualKey: CGKeyCode(code), keyDown: true) else {
                log("post failed: cannot create event")
                return
            }
            e.type = .flagsChanged
            e.flags = flags
            e.post(tap: .cghidEventTap)
            log("posted flagsChanged \(tag) keycode=\(code) flags=\(flags.rawValue)")
        }

        let flag = trigger.flag
        let firstKey = CGKeyCode(store.keyPool.first ?? 0)

        // 阶段一：左触发键 —— 应弹出
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { post(flags: flag, code: leftCode, tag: "leftTrigger") }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { post(flags: [], code: leftCode, tag: "leftRelease") }
        // 阶段二：右触发键 —— 同样应弹出（不分左右）
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { post(flags: flag, code: rightCode, tag: "rightTrigger") }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { post(flags: [], code: rightCode, tag: "rightRelease") }
        // 阶段三：按键切换第 1 个应用
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { [weak self] in
            guard let self = self else { return }
            if let e = CGEvent(keyboardEventSource: src, virtualKey: firstKey, keyDown: true) {
                e.flags = flag
                e.post(tap: .cghidEventTap)
                self.log("posted keyDown keycode=\(firstKey)")
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { post(flags: [], code: rightCode, tag: "release") }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) {
            let pass = showCount >= 2
            self.log("selftest finished: showCount=\(showCount) -> \(pass ? "PASS" : "FAIL")")
            exit(pass ? 0 : 2)
        }
    }

    // MARK: - 自检：漏收「松开触发键」兜底复位 + Esc 关闭

    private func runLostKeySelfTest() {
        let store = ConfigStore.shared
        monitor.trigger = store.trigger
        monitor.showDelay = 0
        let trigger = monitor.trigger
        let goodCode = trigger.keycodes[0]
        log("lostkey-selftest: trigger=\(trigger.rawValue) keycode=\(goodCode) ax=\(AXIsProcessTrusted()) listen=\(CGPreflightListenEventAccess())")

        var cancelCount = 0
        var selectLeaked = false
        monitor.onShow = { [weak self] in self?.log("EVENT onShow") }
        monitor.onHide = { [weak self] in self?.log("EVENT onHide") }
        monitor.onCancel = { [weak self] in cancelCount += 1; self?.log("EVENT onCancel #\(cancelCount)"); self?.hud.hide() }
        monitor.onSelect = { [weak self] index in selectLeaked = true; self?.log("EVENT onSelect(\(index)) [不应出现]") }

        guard monitor.start() else { log("lostkey-selftest: tap 创建失败"); exit(2) }
        monitor.watchdogEnabled = true

        let src = CGEventSource(stateID: .hidSystemState)

        var watchdogOK = false, escOK = false, passThroughOK = false
        // 阶段一：模拟「按下事件到了、松开事件丢了」——直接置激活态，真实修饰键并未按下，
        // 期望 watchdog 用 CGEventSource.flagsState 发现触发键不在按下状态并兜底复位
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            guard let self = self else { return }
            self.monitor.debugForceActive()
            self.log("phase watchdog: forced active=\(self.monitor.isActive)")
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            guard let self = self else { return }
            watchdogOK = !self.monitor.isActive && cancelCount == 1
            self.log("phase watchdog: isActive=\(self.monitor.isActive) cancelCount=\(cancelCount) -> \(watchdogOK ? "ok" : "FAIL")")
            // 阶段二：Esc 关闭（关掉 watchdog、再强制激活，专测 Esc 分支）
            self.monitor.watchdogEnabled = false
            self.monitor.debugForceActive()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                guard let e = CGEvent(keyboardEventSource: src, virtualKey: 53, keyDown: true) else { return }
                e.post(tap: .cghidEventTap)
                self.log("posted Esc keyDown")
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            guard let self = self else { return }
            escOK = !self.monitor.isActive && cancelCount == 2
            self.log("phase Esc: isActive=\(self.monitor.isActive) cancelCount=\(cancelCount) -> \(escOK ? "ok" : "FAIL")")
            // 阶段三：未映射键（Tab keycode=48，两侧键位表都没有）应放行并收起 HUD（⌃↑/⌃↓ 这类系统快捷键同理放行）
            self.monitor.debugForceActive()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                guard let self = self else { return }
                if let e = CGEvent(keyboardEventSource: src, virtualKey: 48, keyDown: true) {
                    e.post(tap: .cghidEventTap)
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    passThroughOK = !self.monitor.isActive && cancelCount == 3
                    let pass = watchdogOK && escOK && passThroughOK && !selectLeaked
                    self.log("lostkey-selftest finished: watchdogOK=\(watchdogOK) escOK=\(escOK) passThroughOK=\(passThroughOK) cancelCount=\(cancelCount) selectLeaked=\(selectLeaked) -> \(pass ? "PASS" : "FAIL")")
                    exit(pass ? 0 : 2)
                }
            }
        }
    }

    // MARK: - 自检：鼠标点击 HUD 切换

    private func runClickSelfTest() {
        hud.onSelect = { [weak self] index in
            self?.log("EVENT onSelect(\(index))")
            guard let self = self, index >= 0, index < self.hud.currentItems.count else { return }
            self.activate(bundleID: self.hud.currentItems[index].bundleID, via: "click-selftest")
        }
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        func cg(_ p: NSPoint) -> CGPoint { CGPoint(x: p.x, y: primaryHeight - p.y) }
        let src = CGEventSource(stateID: .hidSystemState)
        func mouse(_ type: CGEventType, _ p: NSPoint) {
            guard let e = CGEvent(mouseEventSource: src, mouseType: type,
                                  mouseCursorPosition: cg(p), mouseButton: .left) else { return }
            e.post(tap: .cghidEventTap)
        }

        hud.show()
        log("click-selftest: items=\(hud.currentItems.count)")
        guard let p0 = hud.itemScreenPoint(0) else {
            log("click-selftest: 没有可点击的图标，退出")
            exit(2)
        }
        log("click-selftest: item0 screen=\(p0)")

        // 阶段一：鼠标悬停在 HUD 上后松开触发键 → 应黏住；鼠标移出 → 应收起
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { mouse(.mouseMoved, p0) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            guard let self = self else { return }
            self.hud.triggerReleased()
            self.log("sticky after release: isVisible=\(self.hud.isVisible)")
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            mouse(.mouseMoved, NSPoint(x: 40, y: 40))
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { [weak self] in
            guard let self = self else { return }
            self.log("after mouse leave: isVisible=\(self.hud.isVisible)")
            // 阶段二：重新弹出 → 鼠标移上去 → 点击图标 0
            self.hud.show()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) { mouse(.mouseMoved, p0) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) { mouse(.leftMouseDown, p0) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.4) { mouse(.leftMouseUp, p0) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.4) { [weak self] in
            guard let self = self else { return }
            self.log("after click: isVisible=\(self.hud.isVisible)")
            self.log("click-selftest finished")
            exit(0)
        }
    }

    /// 纯逻辑自检：互换 / 覆盖 / 移空位 / 键池计数
    private func runBindingSelfTest() {
        let pass = RunningAppsTracker.assignLogicTest()
        log("bindings-selftest: 互换/覆盖/移空位/键池计数 -> \(pass ? "PASS" : "FAIL")")
        exit(pass ? 0 : 2)
    }

    /// 集成自检：按住触发键 + 按一个「未打开应用」绑定的键，验证能把它启动
    private func runLaunchSelfTest() {
        let store = ConfigStore.shared
        // 自检临时切到高级模式，确保有未打开的固定应用可用；结束后恢复
        let savedMode = store.mode
        store.mode = .advanced
        monitor.trigger = store.trigger
        monitor.showDelay = 0
        monitor.watchdogEnabled = false
        monitor.onShow = {}
        monitor.onHide = {}
        monitor.onCancel = {}
        monitor.onSelect = { [weak self] slot in
            self?.log("launch-selftest: onSelect(slot=\(slot))")
            self?.activate(slot: slot, via: "selftest-launch")
        }
        guard monitor.start() else { log("launch-selftest: tap 创建失败"); exit(2) }
        RunningAppsTracker.shared.refresh()
        let candidates = RunningAppsTracker.shared.displayItems
            .filter { !$0.isRunning && $0.url != nil && $0.slot != nil }
        guard let target = candidates.first(where: { $0.bundleID == "com.apple.calculator" }) ?? candidates.first else {
            log("launch-selftest: 当前没有可测试的未打开绑定应用，跳过")
            store.mode = savedMode
            exit(0)
        }
        guard let slot = target.slot else { store.mode = savedMode; exit(0) }
        log("launch-selftest: target slot=\(slot) \(target.bundleID) \(target.name)")

        let src = CGEventSource(stateID: .hidSystemState)
        let flag = monitor.trigger.flag
        let triggerCode = CGKeyCode(monitor.trigger.keycodes[0])
        let appCode = CGKeyCode(KeyTable.all[slot].keycode)

        func postFlags(_ flags: CGEventFlags) {
            guard let e = CGEvent(keyboardEventSource: src, virtualKey: triggerCode, keyDown: true) else { return }
            e.type = .flagsChanged
            e.flags = flags
            e.post(tap: .cghidEventTap)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { postFlags(flag) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            if let e = CGEvent(keyboardEventSource: src, virtualKey: appCode, keyDown: true) {
                e.flags = flag
                e.post(tap: .cghidEventTap)
            }
            if let e = CGEvent(keyboardEventSource: src, virtualKey: appCode, keyDown: false) {
                e.flags = flag
                e.post(tap: .cghidEventTap)
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { postFlags([]) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
            let launched = NSWorkspace.shared.runningApplications.contains {
                !$0.isTerminated && $0.bundleIdentifier == target.bundleID
            }
            self?.log("launch-selftest: launched=\(launched) -> \(launched ? "PASS" : "FAIL")")
            if launched {
                NSWorkspace.shared.runningApplications
                    .first(where: { $0.bundleIdentifier == target.bundleID })?.terminate()
            }
            store.mode = savedMode
            exit(launched ? 0 : 2)
        }
    }

    // MARK: - 切换应用

    /// 键盘选中槽位
    private func activate(slot: Int, via source: String = "key") {
        hud.hide()
        guard let target = RunningAppsTracker.shared.target(forSlot: slot), target.url != nil else {
            writeDiagnostic("activate \(source) slot=\(slot) -> 无对应应用")
            NSSound.beep()
            return
        }
        openApp(target, source: source, detail: "slot=\(slot)")
    }

    /// 鼠标点击（含无角标应用）
    func activate(bundleID: String, via source: String = "click") {
        hud.hide()
        guard let target = RunningAppsTracker.shared.displayItems.first(where: { $0.bundleID == bundleID }),
              target.url != nil else {
            // 面板里没有就尝试按 bundleID 直接找应用
            guard let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else {
                writeDiagnostic("activate \(source) bundle=\(bundleID) -> 找不到应用")
                NSSound.beep()
                return
            }
            let fake = DisplayItem(bundleID: bundleID, name: bundleID, url: appURL, icon: nil,
                                   slot: nil, kind: .none, isRunning: false)
            openApp(fake, source: source, detail: "bundle=\(bundleID)")
            return
        }
        openApp(target, source: source, detail: "bundle=\(bundleID)")
    }

    private func openApp(_ target: DisplayItem, source: String, detail: String) {
        guard let url = target.url else { return }
        let front = NSWorkspace.shared.frontmostApplication
        // 重复按键隐藏当前前台应用，把焦点交还上一个应用
        if ConfigStore.shared.hideActiveOnRetap,
           (source == "key" || source == "click"),
           front?.bundleIdentifier == target.bundleID,
           let prev = lastFrontmostBundleID, prev != target.bundleID,
           let prevURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: prev) {
            writeDiagnostic("retap hide \(target.name), restore \(prev)")
            let cfg = NSWorkspace.OpenConfiguration()
            cfg.activates = true
            NSWorkspace.shared.openApplication(at: prevURL, configuration: cfg)
            return
        }
        if let fid = front?.bundleIdentifier, fid != target.bundleID {
            lastFrontmostBundleID = fid
        }
        writeDiagnostic("activate \(source) \(detail) -> \(target.name) (\(target.bundleID)) running=\(target.isRunning)")
        let config = NSWorkspace.OpenConfiguration()
        config.activates = true
        let name = target.name, id = target.bundleID
        NSWorkspace.shared.openApplication(at: url, configuration: config) { [weak self] app, error in
            if let error = error {
                self?.writeDiagnostic("openApplication \(name) (\(id)) error=\(error.localizedDescription)")
            } else {
                self?.writeDiagnostic("openApplication \(name) (\(id)) pid=\(app?.processIdentifier ?? -1)")
            }
        }
    }

    /// 给偏好设置窗口调用
    func performSelfCheck(_ done: @escaping (Bool, String) -> Void) {
        selfCheck(done)
    }

    func showPermissionAlertPublic() {
        showPermissionAlert()
    }

    // MARK: - 菜单栏

    /// 菜单栏模板图标：纯矢量 PDF（胶囊 + 三格，中间格实心），isTemplate 由系统按深浅菜单栏自动反色，任意分辨率都锐利
    private func loadStatusIcon() -> NSImage? {
        guard let res = Bundle.main.resourceURL else { return nil }
        guard let img = NSImage(contentsOf: res.appendingPathComponent("StatusIcon.pdf")) else { return nil }
        img.isTemplate = true
        return img
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            if let img = loadStatusIcon() {
                button.image = img
            } else {
                button.image = NSImage(systemSymbolName: "square.grid.2x2", accessibilityDescription: "Deck")
                button.image?.isTemplate = true
            }
            button.title = button.image == nil ? "DK" : ""
        }

        let menu = NSMenu()
        let pause = NSMenuItem(title: "暂停 Deck", action: #selector(togglePauseFromMenu), keyEquivalent: "")
        pause.target = self
        menu.addItem(pause)
        pauseMenuItem = pause
        menu.addItem(.separator())

        let prefs = NSMenuItem(title: "偏好设置…", action: #selector(openPreferences), keyEquivalent: ",")
        prefs.target = self
        menu.addItem(prefs)

        let check = NSMenuItem(title: "权限自检", action: #selector(runCheckFromMenu), keyEquivalent: "")
        check.target = self
        menu.addItem(check)
        menu.addItem(.separator())

        let login = NSMenuItem(title: "开机自动启动", action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        login.state = ConfigStore.shared.launchAtLogin ? .on : .off
        menu.addItem(login)
        menu.addItem(.separator())

        let quit = NSMenuItem(title: "退出 Deck", action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        item.menu = menu
        statusItem = item
        updatePauseUI()
    }

    @objc private func openPreferences() {
        PreferencesWindowController.shared.show()
    }

    @objc private func toggleLogin(_ sender: NSMenuItem) {
        ConfigStore.shared.setLaunchAtLogin(sender.state == .off)
        sender.state = ConfigStore.shared.launchAtLogin ? .on : .off
    }

    @objc private func runCheckFromMenu() {
        selfCheck { [weak self] ok, detail in
            self?.writeDiagnostic("menu selfCheck ok=\(ok) \(detail)")
            if ok {
                let alert = NSAlert()
                alert.messageText = "权限正常"
                alert.informativeText = "按键监听已生效，按住触发键即可弹出快捷栏。"
                alert.runModal()
            } else {
                self?.showPermissionAlert(detail: detail)
            }
        }
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
