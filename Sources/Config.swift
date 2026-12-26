import AppKit

// MARK: - 触发键（不分左右，左右两颗同名键都能触发）

enum TriggerKey: String, CaseIterable {
    case control, option, command, shift

    var flag: CGEventFlags {
        switch self {
        case .control: return .maskControl
        case .option:  return .maskAlternate
        case .command: return .maskCommand
        case .shift:   return .maskShift
        }
    }

    var label: String {
        switch self {
        case .control: return "Control (⌃)"
        case .option:  return "Option (⌥)"
        case .command: return "Command (⌘)"
        case .shift:   return "Shift (⇧)"
        }
    }

    var symbol: String {
        switch self {
        case .control: return "⌃"
        case .option:  return "⌥"
        case .command: return "⌘"
        case .shift:   return "⇧"
        }
    }

    /// 左右两颗同名键的虚拟键码（任一按下都能触发）
    var keycodes: [Int64] {
        switch self {
        case .option:  return [58, 61]
        case .control: return [59, 62]
        case .command: return [55, 54]
        case .shift:   return [56, 60]
        }
    }
}

// MARK: - 键位模式 / 字符范围 / 键盘区域

enum KeyMode: String, CaseIterable {
    case basic      // 自动分配：按字符+布局自动分配，随打开顺序占键
    case advanced   // 自定义绑定：手动固定，退出仍保留

    var label: String {
        switch self {
        case .basic:    return "自动分配"
        case .advanced: return "自定义绑定"
        }
    }
}

enum CharMode: String, CaseIterable {
    case both, digit, letter

    var label: String {
        switch self {
        case .both:   return "数字 + 字母"
        case .digit:  return "仅数字"
        case .letter: return "仅字母"
        }
    }
}

enum KeyLayout: String, CaseIterable {
    case left, full, right

    var label: String {
        switch self {
        case .left:  return "左手区"
        case .full:  return "全尺寸"
        case .right: return "右手区"
        }
    }
}

// MARK: - 统一键表（36 键）

struct KeyDef {
    let label: String
    let keycode: Int64
    let isDigit: Bool
    let isLeft: Bool
}

enum KeyTable {
    /// 物理顺序：数字行 → 上排字母 → 中排 → 下排
    static let all: [KeyDef] = [
        KeyDef(label: "1", keycode: 18, isDigit: true,  isLeft: true),
        KeyDef(label: "2", keycode: 19, isDigit: true,  isLeft: true),
        KeyDef(label: "3", keycode: 20, isDigit: true,  isLeft: true),
        KeyDef(label: "4", keycode: 21, isDigit: true,  isLeft: true),
        KeyDef(label: "5", keycode: 23, isDigit: true,  isLeft: true),
        KeyDef(label: "6", keycode: 22, isDigit: true,  isLeft: false),
        KeyDef(label: "7", keycode: 26, isDigit: true,  isLeft: false),
        KeyDef(label: "8", keycode: 28, isDigit: true,  isLeft: false),
        KeyDef(label: "9", keycode: 25, isDigit: true,  isLeft: false),
        KeyDef(label: "0", keycode: 29, isDigit: true,  isLeft: false),
        KeyDef(label: "Q", keycode: 12, isDigit: false, isLeft: true),
        KeyDef(label: "W", keycode: 13, isDigit: false, isLeft: true),
        KeyDef(label: "E", keycode: 14, isDigit: false, isLeft: true),
        KeyDef(label: "R", keycode: 15, isDigit: false, isLeft: true),
        KeyDef(label: "T", keycode: 17, isDigit: false, isLeft: true),
        KeyDef(label: "Y", keycode: 16, isDigit: false, isLeft: false),
        KeyDef(label: "U", keycode: 32, isDigit: false, isLeft: false),
        KeyDef(label: "I", keycode: 34, isDigit: false, isLeft: false),
        KeyDef(label: "O", keycode: 31, isDigit: false, isLeft: false),
        KeyDef(label: "P", keycode: 35, isDigit: false, isLeft: false),
        KeyDef(label: "A", keycode: 0,  isDigit: false, isLeft: true),
        KeyDef(label: "S", keycode: 1,  isDigit: false, isLeft: true),
        KeyDef(label: "D", keycode: 2,  isDigit: false, isLeft: true),
        KeyDef(label: "F", keycode: 3,  isDigit: false, isLeft: true),
        KeyDef(label: "G", keycode: 5,  isDigit: false, isLeft: true),
        KeyDef(label: "H", keycode: 4,  isDigit: false, isLeft: false),
        KeyDef(label: "J", keycode: 38, isDigit: false, isLeft: false),
        KeyDef(label: "K", keycode: 40, isDigit: false, isLeft: false),
        KeyDef(label: "L", keycode: 37, isDigit: false, isLeft: false),
        KeyDef(label: "Z", keycode: 6,  isDigit: false, isLeft: true),
        KeyDef(label: "X", keycode: 7,  isDigit: false, isLeft: true),
        KeyDef(label: "C", keycode: 8,  isDigit: false, isLeft: true),
        KeyDef(label: "V", keycode: 9,  isDigit: false, isLeft: true),
        KeyDef(label: "B", keycode: 11, isDigit: false, isLeft: true),
        KeyDef(label: "N", keycode: 45, isDigit: false, isLeft: false),
        KeyDef(label: "M", keycode: 46, isDigit: false, isLeft: false),
    ]

    /// 键盘图的四行下标范围
    static let rows: [(Int, Int)] = [(0, 10), (10, 20), (20, 29), (29, 36)]

    static func label(at slot: Int) -> String {
        slot >= 0 && slot < all.count ? all[slot].label : ""
    }

    static func slot(forKeycode code: Int64) -> Int? {
        all.firstIndex { $0.keycode == code }
    }

    static func slot(forLabel label: String) -> Int? {
        all.firstIndex { $0.label == label.uppercased() }
    }

    /// 按 字符范围 + 键盘布局 过滤出可用键的下标
    static func keyPool(char: CharMode, layout: KeyLayout) -> [Int] {
        all.enumerated().compactMap { idx, def -> Int? in
            let areaOK = layout == .full || (layout == .left ? def.isLeft : !def.isLeft)
            let kindOK = char == .both || (char == .digit ? def.isDigit : !def.isDigit)
            return areaOK && kindOK ? idx : nil
        }
    }
}

// MARK: - 静默应用与外观主题

enum SilentMode: String, Codable, CaseIterable {
    case hidePanel  // 仅隐藏面板（不弹 HUD，但修饰键 + 字符键仍静默切换）
    case disable    // 完全禁用（完全放行键盘事件给前景应用）

    var label: String {
        switch self {
        case .hidePanel: return "仅隐藏面板"
        case .disable:   return "完全禁用"
        }
    }
}

struct SilentApp: Codable, Equatable {
    var bundleId: String
    var mode: SilentMode
}

enum HUDTheme: String, CaseIterable {
    case system, dark, light

    var label: String {
        switch self {
        case .system: return "跟随系统"
        case .dark:   return "深色毛玻璃"
        case .light:  return "浅色毛玻璃"
        }
    }
}

// MARK: - 外观

struct Appearance: Codable, Equatable {
    var iconSize: Double = 76      // 32 ~ 120 px，步长 4（76 = 已定稿的原视觉基准）
    var position: String = "center" // center / bottom / top
    var screen: String = "mouse"    // mouse / main / focus

    enum CodingKeys: String, CodingKey { case iconSize, position, screen, scale, posX, posY }

    static let `default` = Appearance()

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let v = try c.decodeIfPresent(Double.self, forKey: .iconSize) {
            iconSize = v
        } else if let old = try c.decodeIfPresent(Double.self, forKey: .scale) {
            // 旧版 scale → iconSize（基准 76px）
            iconSize = min(96, max(32, old * 76))
        }
        if let v = try c.decodeIfPresent(String.self, forKey: .position) {
            position = v
        } else if let oldY = try c.decodeIfPresent(Double.self, forKey: .posY) {
            position = oldY < 25 ? "bottom" : (oldY > 75 ? "top" : "center")
        }
        screen = try c.decodeIfPresent(String.self, forKey: .screen) ?? "mouse"
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(iconSize, forKey: .iconSize)
        try c.encode(position, forKey: .position)
        try c.encode(screen, forKey: .screen)
    }
}

// MARK: - 配置

struct DeckConfig: Codable {
    var trigger: String = TriggerKey.control.rawValue
    var mode: String = KeyMode.basic.rawValue
    var charMode: String = CharMode.both.rawValue
    var layout: String = KeyLayout.left.rawValue
    var showClosed: Bool = true
    var launchDelay: Int = 150
    var hideActiveOnRetap: Bool = true
    var hideOnModifierRelease: Bool = true
    var hudTheme: String = HUDTheme.dark.rawValue
    var silentApps: [String: String] = [:]
    var appearance: Appearance = Appearance()
    /// bundleID -> 槽位记录（一套统一 36 键表）
    var bindings: [String: SlotRecord]?

    enum CodingKeys: String, CodingKey {
        case trigger, mode, charMode, layout, showClosed, launchDelay, appearance, bindings
        case hideActiveOnRetap, hideOnModifierRelease, hudTheme, silentApps
        case side, leftSlots, rightSlots   // 旧版字段，仅迁移用
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        trigger = try c.decodeIfPresent(String.self, forKey: .trigger) ?? TriggerKey.control.rawValue
        mode = try c.decodeIfPresent(String.self, forKey: .mode) ?? KeyMode.basic.rawValue
        charMode = try c.decodeIfPresent(String.self, forKey: .charMode) ?? CharMode.both.rawValue
        layout = try c.decodeIfPresent(String.self, forKey: .layout) ?? KeyLayout.left.rawValue
        showClosed = try c.decodeIfPresent(Bool.self, forKey: .showClosed) ?? true
        launchDelay = try c.decodeIfPresent(Int.self, forKey: .launchDelay) ?? 150
        hideActiveOnRetap = try c.decodeIfPresent(Bool.self, forKey: .hideActiveOnRetap) ?? true
        hideOnModifierRelease = try c.decodeIfPresent(Bool.self, forKey: .hideOnModifierRelease) ?? true
        hudTheme = try c.decodeIfPresent(String.self, forKey: .hudTheme) ?? HUDTheme.dark.rawValue
        silentApps = try c.decodeIfPresent([String: String].self, forKey: .silentApps) ?? [:]
        appearance = try c.decodeIfPresent(Appearance.self, forKey: .appearance) ?? Appearance()

        if let unified = try c.decodeIfPresent([String: SlotRecord].self, forKey: .bindings) {
            bindings = unified
        } else {
            // 旧版左右两套 → 按角标标签合并成一套
            var merged: [String: SlotRecord] = [:]
            let legacyLeft = try c.decodeIfPresent([String: SlotRecord].self, forKey: .leftSlots) ?? [:]
            let legacyRight = try c.decodeIfPresent([String: SlotRecord].self, forKey: .rightSlots) ?? [:]
            let leftLabels = ["1", "2", "3", "4", "5", "Q", "W", "E", "R", "T",
                              "A", "S", "D", "F", "G", "Z", "X", "C", "V", "B"]
            let rightLabels = ["6", "7", "8", "9", "0", "Y", "U", "I", "O", "P",
                               "H", "J", "K", "L", "N", "M"]
            for (bundleID, rec) in legacyLeft {
                guard rec.slot >= 0, rec.slot < leftLabels.count,
                      let slot = KeyTable.slot(forLabel: leftLabels[rec.slot]) else { continue }
                var r = rec
                r.slot = slot
                merged[bundleID] = r
            }
            for (bundleID, rec) in legacyRight {
                guard merged[bundleID] == nil,
                      rec.slot >= 0, rec.slot < rightLabels.count,
                      let slot = KeyTable.slot(forLabel: rightLabels[rec.slot]) else { continue }
                var r = rec
                r.slot = slot
                merged[bundleID] = r
            }
            bindings = merged.isEmpty ? nil : merged
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(trigger, forKey: .trigger)
        try c.encode(mode, forKey: .mode)
        try c.encode(charMode, forKey: .charMode)
        try c.encode(layout, forKey: .layout)
        try c.encode(showClosed, forKey: .showClosed)
        try c.encode(launchDelay, forKey: .launchDelay)
        try c.encode(hideActiveOnRetap, forKey: .hideActiveOnRetap)
        try c.encode(hideOnModifierRelease, forKey: .hideOnModifierRelease)
        try c.encode(hudTheme, forKey: .hudTheme)
        try c.encode(silentApps, forKey: .silentApps)
        try c.encode(appearance, forKey: .appearance)
        try c.encodeIfPresent(bindings, forKey: .bindings)
    }
}

final class ConfigStore {
    static let shared = ConfigStore()

    private let dir: URL
    private let file: URL
    private(set) var config: DeckConfig

    private init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        dir = base.appendingPathComponent("Deck", isDirectory: true)
        file = dir.appendingPathComponent("config.json")

        let legacy = base.appendingPathComponent("QuickSwitch/config.json")
        if let data = try? Data(contentsOf: file),
           let decoded = try? JSONDecoder().decode(DeckConfig.self, from: data) {
            config = decoded
            syncUserDefaults()
        } else if let data = try? Data(contentsOf: legacy),
                  let decoded = try? JSONDecoder().decode(DeckConfig.self, from: data) {
            config = decoded
            save()
        } else if let restored = Self.loadFromUserDefaults() {
            config = restored
            save()
        } else {
            config = DeckConfig()
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            save()
        }
    }

    /// 14 项 deck.v2.* 配置集中持久化于 UserDefaults（与 config.json 同步）
    func syncUserDefaults() {
        let d = UserDefaults.standard
        let cfg = config
        d.set(cfg.trigger, forKey: "deck.v2.triggerModifier")
        d.set(Double(cfg.launchDelay), forKey: "deck.v2.triggerDelayMs")
        d.set(cfg.showClosed, forKey: "deck.v2.showClosedPinned")
        d.set(cfg.hideActiveOnRetap, forKey: "deck.v2.hideActiveOnRetap")
        d.set(cfg.hideOnModifierRelease, forKey: "deck.v2.hideOnModifierRelease")
        d.set(cfg.mode == KeyMode.basic.rawValue ? "auto" : "custom", forKey: "deck.v2.bindingMode")
        d.set(cfg.charMode, forKey: "deck.v2.charScope")
        d.set(cfg.layout, forKey: "deck.v2.keyboardArea")
        d.set(cfg.hudTheme, forKey: "deck.v2.hudTheme")
        d.set(cfg.appearance.iconSize, forKey: "deck.v2.iconSize")
        d.set(cfg.appearance.position, forKey: "deck.v2.hudPosition")
        d.set(cfg.appearance.screen == "focus" ? "activeWindow" : cfg.appearance.screen,
              forKey: "deck.v2.targetScreen")

        let pinned: [[String: Any]] = (cfg.bindings ?? [:])
            .filter { $0.value.pinned }
            .compactMap { id, rec in
                guard let key = KeyTable.label(at: rec.slot) as String?, !key.isEmpty else { return nil }
                return ["bundleId": id, "name": id, "key": key]
            }
        d.set(pinned, forKey: "deck.v2.pinnedApps")

        let silent: [[String: Any]] = cfg.silentApps.compactMap { id, mode in
            guard SilentMode(rawValue: mode) != nil else { return nil }
            return ["bundleId": id, "mode": mode]
        }
        d.set(silent, forKey: "deck.v2.silentApps")
    }

    private static func loadFromUserDefaults() -> DeckConfig? {
        let d = UserDefaults.standard
        guard d.string(forKey: "deck.v2.triggerModifier") != nil else { return nil }
        var cfg = DeckConfig()
        cfg.trigger = d.string(forKey: "deck.v2.triggerModifier") ?? TriggerKey.control.rawValue
        cfg.launchDelay = Int(d.double(forKey: "deck.v2.triggerDelayMs"))
        if d.object(forKey: "deck.v2.triggerDelayMs") == nil { cfg.launchDelay = 150 }
        cfg.showClosed = d.object(forKey: "deck.v2.showClosedPinned") as? Bool ?? true
        cfg.hideActiveOnRetap = d.object(forKey: "deck.v2.hideActiveOnRetap") as? Bool ?? true
        cfg.hideOnModifierRelease = d.object(forKey: "deck.v2.hideOnModifierRelease") as? Bool ?? true
        let bMode = d.string(forKey: "deck.v2.bindingMode") ?? "auto"
        cfg.mode = bMode == "custom" ? KeyMode.advanced.rawValue : KeyMode.basic.rawValue
        cfg.charMode = d.string(forKey: "deck.v2.charScope") ?? CharMode.both.rawValue
        cfg.layout = d.string(forKey: "deck.v2.keyboardArea") ?? KeyLayout.left.rawValue
        cfg.hudTheme = d.string(forKey: "deck.v2.hudTheme") ?? HUDTheme.dark.rawValue
        cfg.appearance.iconSize = d.object(forKey: "deck.v2.iconSize") as? Double ?? 76
        cfg.appearance.position = d.string(forKey: "deck.v2.hudPosition") ?? "center"
        let screen = d.string(forKey: "deck.v2.targetScreen") ?? "mouse"
        cfg.appearance.screen = screen == "activeWindow" ? "focus" : screen
        if let arr = d.array(forKey: "deck.v2.silentApps") as? [[String: Any]] {
            for item in arr {
                guard let id = item["bundleId"] as? String,
                      let mode = item["mode"] as? String,
                      SilentMode(rawValue: mode) != nil else { continue }
                cfg.silentApps[id] = mode
            }
        }
        if let arr = d.array(forKey: "deck.v2.pinnedApps") as? [[String: Any]] {
            var map: [String: SlotRecord] = [:]
            for item in arr {
                guard let id = item["bundleId"] as? String,
                      let key = item["key"] as? String,
                      let slot = KeyTable.slot(forLabel: key) else { continue }
                map[id] = SlotRecord(slot: slot, lastUsed: 0, pinned: true)
            }
            cfg.bindings = map
        }
        return cfg
    }

    func save() {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(config) {
            try? data.write(to: file)
        }
        syncUserDefaults()
    }

    var diagnosticLogURL: URL { dir.appendingPathComponent("diagnostic.log") }

    var trigger: TriggerKey {
        get { TriggerKey(rawValue: config.trigger) ?? .control }
        set { config.trigger = newValue.rawValue; save() }
    }

    var mode: KeyMode {
        get { KeyMode(rawValue: config.mode) ?? .basic }
        set { config.mode = newValue.rawValue; save() }
    }

    var charMode: CharMode {
        get { CharMode(rawValue: config.charMode) ?? .both }
        set { config.charMode = newValue.rawValue; save() }
    }

    var layout: KeyLayout {
        get { KeyLayout(rawValue: config.layout) ?? .left }
        set { config.layout = newValue.rawValue; save() }
    }

    var showClosed: Bool {
        get { config.showClosed }
        set { config.showClosed = newValue; save() }
    }

    var launchDelay: Int {
        get { min(400, max(0, config.launchDelay)) }
        set { config.launchDelay = min(400, max(0, newValue)); save() }
    }

    var appearance: Appearance {
        get { config.appearance }
        set { config.appearance = newValue; save() }
    }

    var bindings: [String: SlotRecord] {
        get { config.bindings ?? [:] }
        set { config.bindings = newValue; save() }
    }

    var hideActiveOnRetap: Bool {
        get { config.hideActiveOnRetap }
        set { config.hideActiveOnRetap = newValue; save() }
    }

    var hideOnModifierRelease: Bool {
        get { config.hideOnModifierRelease }
        set { config.hideOnModifierRelease = newValue; save() }
    }

    var hudTheme: HUDTheme {
        get { HUDTheme(rawValue: config.hudTheme) ?? .dark }
        set { config.hudTheme = newValue.rawValue; save() }
    }

    var silentApps: [String: SilentMode] {
        get {
            var out: [String: SilentMode] = [:]
            for (id, raw) in config.silentApps {
                if let m = SilentMode(rawValue: raw) { out[id] = m }
            }
            return out
        }
    }

    func silentMode(for bundleID: String) -> SilentMode? {
        silentApps[bundleID]
    }

    func setSilentMode(_ mode: SilentMode?, for bundleID: String) {
        if let mode = mode {
            config.silentApps[bundleID] = mode.rawValue
        } else {
            config.silentApps.removeValue(forKey: bundleID)
        }
        save()
    }

    /// 当前生效的键池下标
    var keyPool: [Int] { KeyTable.keyPool(char: charMode, layout: layout) }

    // MARK: 开机自启（LaunchAgent，macOS 12 通用）

    private var launchAgentPlist: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/com.local.deck.plist")
    }

    var launchAtLogin: Bool {
        FileManager.default.fileExists(atPath: launchAgentPlist.path)
    }

    func setLaunchAtLogin(_ on: Bool) {
        let plist = launchAgentPlist
        if on {
            guard let exe = Bundle.main.executablePath else { return }
            try? FileManager.default.createDirectory(
                at: plist.deletingLastPathComponent(), withIntermediateDirectories: true)
            let dict: [String: Any] = [
                "Label": "com.local.deck",
                "ProgramArguments": [exe],
                "RunAtLoad": true,
                "KeepAlive": false
            ]
            _ = (dict as NSDictionary).write(to: plist, atomically: true)
        } else {
            try? FileManager.default.removeItem(at: plist)
        }
    }
}
