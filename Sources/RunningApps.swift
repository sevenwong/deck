import AppKit

/// 一个固定在 36 键表里的绑定记录
struct SlotRecord: Codable, Equatable {
    var slot: Int
    var lastUsed: Double
    var pinned: Bool

    init(slot: Int, lastUsed: Double, pinned: Bool = true) {
        self.slot = slot
        self.lastUsed = lastUsed
        self.pinned = pinned
    }

    enum CodingKeys: String, CodingKey { case slot, lastUsed, pinned }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        slot = try c.decode(Int.self, forKey: .slot)
        lastUsed = try c.decodeIfPresent(Double.self, forKey: .lastUsed) ?? 0
        pinned = try c.decodeIfPresent(Bool.self, forKey: .pinned) ?? true
    }
}

/// 面板里显示的一项
struct DisplayItem {
    enum Kind: String { case pin, auto, none }

    let bundleID: String
    let name: String
    let url: URL?
    let icon: NSImage?
    let slot: Int?          // 36 键表下标；nil = 键位已满，无角标
    let kind: Kind
    let isRunning: Bool
}

/// 绑定页里的一行
struct BoundApp {
    let bundleID: String
    let name: String
    let url: URL?
    let icon: NSImage?
    let slot: Int?
    let isRunning: Bool
    let pinned: Bool
}

/// 跟踪运行中应用，并按当前模式计算「应用 ↔ 键位」分配
final class RunningAppsTracker {
    static let shared = RunningAppsTracker()

    /// 当前面板应显示的内容（刷新后按顺序）
    private(set) var displayItems: [DisplayItem] = []
    /// 键位下标 → bundleID，按键激活用
    private(set) var slotToBundle: [Int: String] = [:]

    private var recentOrder: [String] = []
    private var started = false

    private init() {}

    func start() {
        guard !started else { return }
        started = true
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(self, selector: #selector(didActivate(_:)),
                           name: NSWorkspace.didActivateApplicationNotification, object: nil)
        center.addObserver(self, selector: #selector(didLaunch(_:)),
                           name: NSWorkspace.didLaunchApplicationNotification, object: nil)
        center.addObserver(self, selector: #selector(didTerminate(_:)),
                           name: NSWorkspace.didTerminateApplicationNotification, object: nil)
        if let front = NSWorkspace.shared.frontmostApplication?.bundleIdentifier {
            recentOrder = [front]
        }
    }

    @objc private func didActivate(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              let id = app.bundleIdentifier else { return }
        touch(id)
    }

    @objc private func didLaunch(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              let id = app.bundleIdentifier else { return }
        touch(id)
    }

    @objc private func didTerminate(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              let id = app.bundleIdentifier else { return }
        recentOrder.removeAll { $0 == id }
    }

    private func touch(_ bundleID: String) {
        recentOrder.removeAll { $0 == bundleID }
        recentOrder.insert(bundleID, at: 0)
        var map = ConfigStore.shared.bindings
        guard var rec = map[bundleID] else { return }
        rec.lastUsed = Date().timeIntervalSince1970
        map[bundleID] = rec
        ConfigStore.shared.bindings = map
    }

    // MARK: - 运行中应用

    private func runningAppsByID() -> [String: NSRunningApplication] {
        var result: [String: NSRunningApplication] = [:]
        let myID = Bundle.main.bundleIdentifier ?? ""
        for app in NSWorkspace.shared.runningApplications {
            guard !app.isTerminated,
                  app.activationPolicy == .regular,
                  let id = app.bundleIdentifier,
                  id != myID else { continue }
            if result[id] == nil { result[id] = app }
        }
        return result
    }

    private func orderedIDs(_ running: [String: NSRunningApplication]) -> [String] {
        var result: [String] = []
        for id in recentOrder where running[id] != nil { result.append(id) }
        let systemOrder = NSWorkspace.shared.runningApplications.compactMap { $0.bundleIdentifier }
        for id in systemOrder where running[id] != nil && !result.contains(id) { result.append(id) }
        return result
    }

    private func displayName(id: String, running: [String: NSRunningApplication]) -> (String, URL?, NSImage?) {
        let url: URL? = running[id]?.bundleURL ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)
        let name: String
        if let url = url {
            name = FileManager.default.displayName(atPath: url.path)
                .replacingOccurrences(of: ".app", with: "")
        } else {
            name = id
        }
        var icon: NSImage?
        if let url = url {
            icon = NSWorkspace.shared.icon(forFile: url.path)
            icon?.size = NSSize(width: 128, height: 128)
        }
        return (name, url, icon)
    }

    // MARK: - 分配（面板显示）

    /// 重建当前分配。basic：仅运行中应用按顺序填当前键池；advanced：固定优先 + 自动填剩余。
    @discardableResult
    func refresh() -> [DisplayItem] {
        let store = ConfigStore.shared
        let running = runningAppsByID()
        let candidates = orderedIDs(running)
        let bindings = store.bindings
        let now = Date().timeIntervalSince1970

        var items: [DisplayItem] = []
        var usedSlots: Set<Int> = []
        var didChange = false

        if store.mode == .advanced {
            // 固定绑定：键位不动；未打开的可按设置隐藏
            for (id, rec) in bindings where rec.pinned && rec.slot >= 0 && rec.slot < KeyTable.all.count {
                let isRunning = running[id] != nil
                if !isRunning && !store.showClosed { continue }
                let (name, url, icon) = displayName(id: id, running: running)
                items.append(DisplayItem(bundleID: id, name: name, url: url, icon: icon,
                                         slot: rec.slot, kind: .pin, isRunning: isRunning))
                usedSlots.insert(rec.slot)
            }
            // 自动分配：运行中的非固定应用拿剩余空键（全部 36 键）
            let freePool = KeyTable.all.indices.filter { !usedSlots.contains($0) }
            var pool = freePool.makeIterator()
            for id in candidates where bindings[id]?.pinned != true {
                let (name, url, icon) = displayName(id: id, running: running)
                let slot = pool.next()
                items.append(DisplayItem(bundleID: id, name: name, url: url, icon: icon,
                                         slot: slot, kind: slot == nil ? .none : .auto, isRunning: true))
            }
            // 顺带更新最近使用时间
            for id in candidates {
                guard var rec = bindings[id] else { continue }
                rec.lastUsed = now
                ConfigStore.shared.bindings[id] = rec
                didChange = true
            }
        } else {
            // 自动分配模式：只显示运行中应用，按当前键池顺序占键，不持久化
            let pool = store.keyPool
            for (i, id) in candidates.enumerated() {
                let (name, url, icon) = displayName(id: id, running: running)
                let slot = i < pool.count ? pool[i] : nil
                items.append(DisplayItem(bundleID: id, name: name, url: url, icon: icon,
                                         slot: slot, kind: slot == nil ? .none : .auto, isRunning: true))
            }
        }

        _ = didChange
        var map: [Int: String] = [:]
        for item in items {
            guard let slot = item.slot else { continue }
            map[slot] = item.bundleID
        }
        displayItems = items
        slotToBundle = map
        return items
    }

    func item(forSlot slot: Int) -> DisplayItem? {
        displayItems.first { $0.slot == slot }
    }

    /// 按键/点击激活目标：从当前分配里查；运行中切换，未打开启动
    func target(forSlot slot: Int) -> DisplayItem? {
        guard let id = slotToBundle[slot] else { return nil }
        return displayItems.first { $0.bundleID == id }
    }

    // MARK: - 绑定页

    /// 绑定页列表：固定项 + 运行中自动项
    func boundApps() -> [BoundApp] {
        let store = ConfigStore.shared
        let running = runningAppsByID()
        let bindings = store.bindings
        let candidates = orderedIDs(running)
        var result: [BoundApp] = []

        for (id, rec) in bindings where rec.pinned && rec.slot >= 0 && rec.slot < KeyTable.all.count {
            let (name, url, icon) = displayName(id: id, running: running)
            result.append(BoundApp(bundleID: id, name: name, url: url, icon: icon,
                                   slot: rec.slot, isRunning: running[id] != nil, pinned: true))
        }
        let used = Set(result.compactMap { $0.slot })
        var pool = KeyTable.all.indices.filter { !used.contains($0) }.makeIterator()
        for id in candidates where bindings[id]?.pinned != true {
            let (name, url, icon) = displayName(id: id, running: running)
            result.append(BoundApp(bundleID: id, name: name, url: url, icon: icon,
                                   slot: pool.next(), isRunning: true, pinned: false))
        }
        return result
    }

    /// 冲突处理：把 bundleID 固定到 slot
    static func assignMap(_ map: [String: SlotRecord], bundleID: String, toSlot slot: Int,
                          resolution: ConflictResolution, now: Double) -> [String: SlotRecord] {
        var m = map
        let occupant = m.first(where: { $0.key != bundleID && $0.value.pinned && $0.value.slot == slot })?.key
        if let other = occupant {
            switch resolution {
            case .swap:
                let oldSlot = m[bundleID]?.slot
                if let old = oldSlot, (0..<KeyTable.all.count).contains(old) {
                    var r = m[other]!
                    r.slot = old
                    m[other] = r
                } else {
                    var r = m[other]!
                    r.pinned = false
                    m[other] = r
                }
            case .replace:
                m.removeValue(forKey: other)
            case .cancel:
                return m
            }
        }
        var rec = m[bundleID] ?? SlotRecord(slot: slot, lastUsed: now, pinned: true)
        rec.slot = slot
        rec.pinned = true
        rec.lastUsed = now
        m[bundleID] = rec
        return m
    }

    enum ConflictResolution { case swap, replace, cancel }

    /// 固定/改键；返回冲突的应用 bundleID（nil = 直接成功）
    @discardableResult
    func pin(bundleID: String, toSlot slot: Int, resolution: ConflictResolution = .swap) -> String? {
        let map = ConfigStore.shared.bindings
        let occupant = map.first(where: { $0.key != bundleID && $0.value.pinned && $0.value.slot == slot })?.key
        if occupant != nil && resolution == .cancel { return occupant }
        let newMap = Self.assignMap(map, bundleID: bundleID, toSlot: slot,
                                    resolution: resolution, now: Date().timeIntervalSince1970)
        ConfigStore.shared.bindings = newMap
        return occupant
    }

    /// 解除固定：清掉记录（未打开则消失，运行中下次刷新会重新自动分配）
    func unpin(bundleID: String) {
        var map = ConfigStore.shared.bindings
        map.removeValue(forKey: bundleID)
        ConfigStore.shared.bindings = map
    }

    /// 手动添加应用到第一个空位并固定；满了返回 false
    @discardableResult
    func addApp(bundleID: String) -> Bool {
        var map = ConfigStore.shared.bindings
        if var rec = map[bundleID] {
            rec.pinned = true
            map[bundleID] = rec
            ConfigStore.shared.bindings = map
            return true
        }
        let used = Set(map.values.filter { $0.pinned }.map { $0.slot })
        guard let free = KeyTable.all.indices.first(where: { !used.contains($0) }) else { return false }
        map[bundleID] = SlotRecord(slot: free, lastUsed: Date().timeIntervalSince1970, pinned: true)
        ConfigStore.shared.bindings = map
        return true
    }

    // MARK: - 纯逻辑自检

    static func assignLogicTest() -> Bool {
        let a = "__a__", b = "__b__"
        var map: [String: SlotRecord] = [
            a: SlotRecord(slot: 0, lastUsed: 1),
            b: SlotRecord(slot: 1, lastUsed: 2),
        ]
        let swapped = assignMap(map, bundleID: a, toSlot: 1, resolution: .swap, now: 3)
        let swapOK = swapped[a]?.slot == 1 && swapped[b]?.slot == 0
        let replaced = assignMap(map, bundleID: a, toSlot: 1, resolution: .replace, now: 3)
        let replaceOK = replaced[a]?.slot == 1 && replaced[b] == nil
        map = replaced
        let moved = assignMap(map, bundleID: a, toSlot: 5, resolution: .swap, now: 4)
        let moveOK = moved[a]?.slot == 5 && !moved.values.contains { $0.slot == 1 }
        let poolLeft = KeyTable.keyPool(char: .both, layout: .left).count == 20
        let poolRight = KeyTable.keyPool(char: .both, layout: .right).count == 16
        let poolFull = KeyTable.keyPool(char: .both, layout: .full).count == 36
        let poolDigitLeft = KeyTable.keyPool(char: .digit, layout: .left).count == 5
        return swapOK && replaceOK && moveOK && poolLeft && poolRight && poolFull && poolDigitLeft
    }
}
