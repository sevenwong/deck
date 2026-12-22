import AppKit

/// 全局监听「按住修饰键」+「字母数字键」。
/// 用 CGEventTap 挂在 HID 层，不需要窗口获得焦点，HUD 是 nonactivating 也能收到按键。
/// 触发键不分左右：左右两颗同名键都能触发。
final class HotkeyMonitor {
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private(set) var isActive = false

    var trigger: TriggerKey = .control
    /// 按住触发键后延迟多少毫秒再弹面板（0 = 立即）
    var showDelay: Int = 0

    var onShow: (() -> Void)?
    var onHide: (() -> Void)?
    /// 异常兜底收起（Esc / 漏收松开事件 / 锁屏睡眠）
    var onCancel: (() -> Void)?
    /// 参数是 36 键表下标（0 起）
    var onSelect: ((Int) -> Void)?
    /// 任何键盘事件到达都会回调（权限自检用）
    var onAnyEvent: (() -> Void)?

    /// 兜底轮询真实修饰键状态；自检用合成事件模拟按住时必须关掉
    var watchdogEnabled = true
    private var watchdogTimer: Timer?
    private var showTimer: Timer?
    private var didShow = false
    private let escKeycode: Int64 = 53

    private static let modifierMask: CGEventFlags =
        [.maskCommand, .maskControl, .maskShift, .maskAlternate, .maskSecondaryFn]

    var isRunning: Bool { tap != nil }

    func start() -> Bool {
        if tap != nil { return true }
        let mask: CGEventMask =
            (CGEventMask(1) << CGEventType.flagsChanged.rawValue) |
            (CGEventMask(1) << CGEventType.keyDown.rawValue) |
            (CGEventMask(1) << CGEventType.keyUp.rawValue)

        let refcon = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: HotkeyMonitor.callback,
            userInfo: refcon
        ) else { return false }

        self.tap = tap
        let src = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        self.source = src
        CFRunLoopAddSource(CFRunLoopGetMain(), src, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    func stop() {
        endWatchdog()
        cancelShowTimer()
        if let src = source {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), src, .commonModes)
            source = nil
        }
        if let tap = tap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
            self.tap = nil
        }
        isActive = false
    }

    private static let callback: CGEventTapCallBack = { _, type, event, refcon in
        guard let refcon = refcon else { return Unmanaged.passUnretained(event) }
        let monitor = Unmanaged<HotkeyMonitor>.fromOpaque(refcon).takeUnretainedValue()

        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = monitor.tap { CGEvent.tapEnable(tap: tap, enable: true) }
            monitor.resyncFromPhysicalState(reason: type == .tapDisabledByTimeout ? "tapDisabledByTimeout" : "tapDisabledByUserInput")
            return Unmanaged.passUnretained(event)
        }
        return monitor.process(type: type, event: event)
    }

    // MARK: - 兜底

    private func beginWatchdog() {
        guard watchdogEnabled, watchdogTimer == nil else { return }
        let t = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
            guard let self = self, self.isActive, self.watchdogEnabled else { return }
            if !self.physicalFlags().contains(self.trigger.flag) {
                self.cancelActive(reason: "watchdog: 触发键已弹起（漏收松开事件）")
            }
        }
        t.tolerance = 0.05
        RunLoop.main.add(t, forMode: .common)
        watchdogTimer = t
    }

    private func endWatchdog() {
        watchdogTimer?.invalidate()
        watchdogTimer = nil
    }

    private func physicalFlags() -> CGEventFlags {
        CGEventSource.flagsState(.combinedSessionState)
    }

    func resyncFromPhysicalState(reason: String) {
        guard isActive, watchdogEnabled else { return }
        if !physicalFlags().contains(trigger.flag) {
            cancelActive(reason: "resync(\(reason)): 真实状态里触发键未按下")
        }
    }

    private func cancelShowTimer() {
        showTimer?.invalidate()
        showTimer = nil
    }

    /// 无条件复位（锁屏/睡眠/切用户/未收到松开事件）
    func cancelActive(reason: String) {
        guard isActive else { return }
        isActive = false
        didShow = false
        cancelShowTimer()
        endWatchdog()
        NSLog("HotkeyMonitor cancel: %@", reason)
        DispatchQueue.main.async { self.onCancel?() }
    }

    /// 应用侧主动丢弃当前激活状态
    func forceReset() {
        isActive = false
        didShow = false
        cancelShowTimer()
        endWatchdog()
        DispatchQueue.main.async { self.onCancel?() }
    }

    /// 仅自检用：绕过事件直接把激活态置 true
    func debugForceActive() {
        isActive = true
        didShow = true
        beginWatchdog()
    }

    // MARK: - 事件处理

    private func process(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        let pass = Unmanaged.passUnretained(event)
        if type == .flagsChanged || type == .keyDown { onAnyEvent?() }
        let mods = event.flags.intersection(HotkeyMonitor.modifierMask)
        let triggerFlag = trigger.flag

        switch type {
        case .flagsChanged:
            if mods == triggerFlag {
                // 只按了触发键（左右任意一颗）时进入激活态
                if !isActive {
                    isActive = true
                    didShow = false
                    beginWatchdog()
                    let delay = max(0, showDelay)
                    if delay == 0 {
                        didShow = true
                        DispatchQueue.main.async { self.onShow?() }
                    } else {
                        cancelShowTimer()
                        showTimer = Timer.scheduledTimer(withTimeInterval: Double(delay) / 1000.0,
                                                         repeats: false) { [weak self] _ in
                            guard let self = self, self.isActive else { return }
                            self.didShow = true
                            self.onShow?()
                        }
                    }
                }
            } else if !mods.contains(triggerFlag) {
                // 松开触发键 → 收起
                if isActive {
                    let wasShown = didShow
                    isActive = false
                    didShow = false
                    cancelShowTimer()
                    endWatchdog()
                    if wasShown {
                        DispatchQueue.main.async { self.onHide?() }
                    }
                }
            }
            return pass

        case .keyDown:
            guard isActive else { return pass }
            let keycode = event.getIntegerValueField(.keyboardEventKeycode)
            if keycode == escKeycode {
                cancelActive(reason: "Esc")
                return nil
            }
            if let slot = KeyTable.slot(forKeycode: keycode) {
                DispatchQueue.main.async { self.onSelect?(slot) }
                return nil
            }
            // 未映射键：收起并放行（⌃↑ 调度中心 / ⌃↓ 应用窗口等系统快捷键不被吞）
            cancelActive(reason: "未映射按键 keycode=\(keycode)：放行")
            return pass

        case .keyUp:
            return isActive ? nil : pass

        default:
            return pass
        }
    }
}
