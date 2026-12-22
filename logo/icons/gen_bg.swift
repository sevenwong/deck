import AppKit

let S: CGFloat = 1024
let outDir = "/tmp/qlogo4"
try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

func c(_ hex: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(calibratedRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: a)
}
func rr(_ r: NSRect, _ rad: CGFloat) -> NSBezierPath {
    NSBezierPath(roundedRect: r, xRadius: rad, yRadius: rad)
}
func fillGrad(_ path: NSBezierPath, _ colors: [NSColor], angle: CGFloat, from: NSRect) {
    NSGraphicsContext.saveGraphicsState()
    path.addClip()
    NSGradient(colors: colors)?.draw(in: from, angle: angle)
    NSGraphicsContext.restoreGraphicsState()
}
func withShadow(_ blur: CGFloat, _ dy: CGFloat, _ a: CGFloat, _ body: () -> Void) {
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: dy), blur: blur, color: c(0x000000, a).cgColor)
    body()
    ctx.restoreGState()
}
func drawCentered(_ str: String, in rect: NSRect, font: NSFont, color: NSColor) {
    let p = NSMutableParagraphStyle(); p.alignment = .center
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color, .paragraphStyle: p]
    let s = str as NSString
    let h = s.size(withAttributes: attrs).height
    s.draw(in: NSRect(x: rect.minX, y: rect.midY - h / 2, width: rect.width, height: h), withAttributes: attrs)
}

func render(_ w: Int, _ draw: (CGFloat) -> Void) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: w,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                               isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current?.imageInterpolation = .high
    let ctx = NSGraphicsContext.current!.cgContext
    let k = CGFloat(w) / S
    ctx.scaleBy(x: k, y: k)
    draw(k)
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

func save(_ rep: NSBitmapImageRep, _ name: String) {
    let url = URL(fileURLWithPath: outDir + "/" + name)
    try! rep.representation(using: .png, properties: [:])!.write(to: url)
}

// ---------- 共用：macOS 圆角底板 ----------
func baseTile(_ colors: [NSColor], angle: CGFloat = 62, light: Bool = false) -> NSRect {
    let r = NSRect(x: 100, y: 100, width: 824, height: 824)
    let p = rr(r, 186)
    withShadow(46, -14, 0.30) {
        NSColor.black.setFill(); p.fill()
    }
    fillGrad(p, colors, angle: angle, from: r)
    NSGraphicsContext.saveGraphicsState()
    p.addClip()
    if light {
        NSGradient(starting: c(0xFFFFFF, 0.55), ending: c(0xFFFFFF, 0))?.draw(
            fromCenter: NSPoint(x: 320, y: 890), radius: 0,
            toCenter: NSPoint(x: 320, y: 890), radius: 600, options: [])
        NSGradient(starting: c(0x000000, 0.10), ending: c(0x000000, 0))?.draw(
            fromCenter: NSPoint(x: 512, y: 100), radius: 0,
            toCenter: NSPoint(x: 512, y: 430), radius: 560, options: [])
    } else {
        NSGradient(starting: c(0xFFFFFF, 0.26), ending: c(0xFFFFFF, 0))?.draw(
            fromCenter: NSPoint(x: 300, y: 880), radius: 0,
            toCenter: NSPoint(x: 300, y: 880), radius: 560, options: [])
    }
    NSGraphicsContext.restoreGraphicsState()
    c(0xFFFFFF, light ? 0.75 : 0.20).setStroke()
    let st = rr(r.insetBy(dx: 1.5, dy: 1.5), 184.5); st.lineWidth = 3; st.stroke()
    return r
}

// ---------- 应用格（彩色圆角方块 + 白色图形） ----------
func appTile(x: CGFloat, y: CGFloat, size: CGFloat, top: UInt32, bottom: UInt32, glyph: Int) {
    let r = NSRect(x: x, y: y, width: size, height: size)
    let p = rr(r, size * 0.235)
    withShadow(14, -5, 0.25) {
        NSColor.black.setFill(); p.fill()
    }
    fillGrad(p, [c(top), c(bottom)], angle: -90, from: r)
    // 顶部玻璃高光
    NSGraphicsContext.saveGraphicsState()
    p.addClip()
    NSGradient(starting: c(0xFFFFFF, 0.30), ending: c(0xFFFFFF, 0))?.draw(
        fromCenter: NSPoint(x: r.midX - size * 0.1, y: r.maxY - size * 0.05), radius: 0,
        toCenter: NSPoint(x: r.midX, y: r.midY), radius: size * 0.72, options: [])
    NSGraphicsContext.restoreGraphicsState()
    // 白色图形
    c(0xFFFFFF, 0.95).setFill()
    let cx = r.midX, cy = r.midY, s = size
    switch glyph {
    case 0: // 圆
        NSBezierPath(ovalIn: NSRect(x: cx - s * 0.21, y: cy - s * 0.21, width: s * 0.42, height: s * 0.42)).fill()
    case 1: // 圆角方块
        rr(NSRect(x: cx - s * 0.18, y: cy - s * 0.18, width: s * 0.36, height: s * 0.36), s * 0.10).fill()
    default: // 圆角三角（播放）
        let tri = NSBezierPath()
        tri.move(to: NSPoint(x: cx - s * 0.15, y: cy + s * 0.20))
        tri.line(to: NSPoint(x: cx + s * 0.21, y: cy))
        tri.line(to: NSPoint(x: cx - s * 0.15, y: cy - s * 0.20))
        tri.close()
        tri.lineWidth = s * 0.085
        tri.lineJoinStyle = .round
        c(0xFFFFFF, 0.95).setStroke()
        c(0xFFFFFF, 0.95).setFill()
        tri.fill(); tri.stroke()
    }
}

func badge(_ digit: String, x: CGFloat, y: CGFloat, size: CGFloat) {
    let r = NSRect(x: x, y: y, width: size, height: size)
    let p = rr(r, size * 0.28)
    withShadow(8, -3, 0.22) {
        c(0x101017, 0.92).setFill(); p.fill()
    }
    c(0xFFFFFF, 0.20).setStroke(); p.lineWidth = 2.5; p.stroke()
    drawCentered(digit, in: NSRect(x: x, y: y + size * 0.02, width: size, height: size),
                 font: .systemFont(ofSize: size * 0.64, weight: .bold), color: .white)
}

func chevron(cx: CGFloat, cy: CGFloat, halfW: CGFloat, height: CGFloat, lw: CGFloat, color: NSColor) {
    // ⌃ 形（控制键符号）
    let p = NSBezierPath()
    p.move(to: NSPoint(x: cx - halfW, y: cy - height / 2))
    p.line(to: NSPoint(x: cx, y: cy + height / 2))
    p.line(to: NSPoint(x: cx + halfW, y: cy - height / 2))
    p.lineWidth = lw
    p.lineCapStyle = .round
    p.lineJoinStyle = .round
    color.setStroke()
    p.stroke()
}

// ============ 方案 A：HUD 胶囊 + 真实应用图标 ============
let iconPaths: [String: String] = [
    "finder": "/System/Library/CoreServices/Finder.app/Contents/Resources/Finder.icns",
    "safari": "/Applications/Safari.app/Contents/Resources/AppIcon.icns",
    "messages": "/System/Applications/Messages.app/Contents/Resources/AppIcon.icns",
    "chrome": "/Applications/Google Chrome.app/Contents/Resources/app.icns"
]

/// bbox 占画布 0.836（含系统阴影），按视觉边对齐
func drawAppIcon(_ key: String, cx: CGFloat, cy: CGFloat, visual: CGFloat) {
    guard let path = iconPaths[key], let img = NSImage(contentsOfFile: path) else {
        print("icon missing: \(key)"); return
    }
    let side = visual / 0.836
    let r = NSRect(x: cx - side / 2, y: cy - side / 2, width: side, height: side)
    img.draw(in: r, from: .zero, operation: .sourceOver, fraction: 1.0,
             respectFlipped: false,
             hints: [.interpolation: NSImageInterpolation.high.rawValue])
}

func drawHUDIcons(_ keys: [String], badges: Bool, badgeSize: CGFloat = 54, badgeOff: CGPoint = CGPoint(x: -16, y: -38),
                  bg: [NSColor] = [c(0x6C6CFF), c(0x4A36E8), c(0x251886)], bgAngle: CGFloat = 70, light: Bool = false) {
    _ = baseTile(bg, angle: bgAngle, light: light)

    // HUD 胶囊
    let cap = NSRect(x: 162, y: 386, width: 700, height: 252)
    let capP = rr(cap, 84)
    withShadow(34, -10, 0.32) {
        c(0x111118, 0.86).setFill(); capP.fill()
    }
    NSGraphicsContext.saveGraphicsState()
    capP.addClip()
    NSGradient(starting: c(0xFFFFFF, 0.12), ending: c(0xFFFFFF, 0))?.draw(
        fromCenter: NSPoint(x: 512, y: cap.maxY), radius: 0,
        toCenter: NSPoint(x: 512, y: cap.minY), radius: 230, options: [])
    NSGraphicsContext.restoreGraphicsState()
    c(0xFFFFFF, 0.22).setStroke(); capP.lineWidth = 3; capP.stroke()

    // 三个应用图标
    let ts: CGFloat = 148
    let gap: CGFloat = 36
    let totalW = ts * 3 + gap * 2
    let x0 = 512 - totalW / 2
    let y0: CGFloat = 512 - ts / 2

    // 中间格悬停高亮
    let hl = NSRect(x: x0 + ts + gap - 14, y: y0 - 14, width: ts + 28, height: ts + 28)
    c(0xFFFFFF, 0.17).setFill(); rr(hl, 46).fill()

    for (i, key) in keys.enumerated() {
        let x = x0 + CGFloat(i) * (ts + gap)
        drawAppIcon(key, cx: x + ts / 2, cy: y0 + ts / 2, visual: ts)
        if badges {
            badge(["1", "2", "3"][i], x: x + badgeOff.x, y: y0 + ts + badgeOff.y, size: badgeSize)
        }
    }
}

func drawA1(_ k: CGFloat) { drawHUDIcons(["finder", "safari", "messages"], badges: true) }
func drawA2(_ k: CGFloat) { drawHUDIcons(["finder", "safari", "chrome"], badges: true) }
func drawA3(_ k: CGFloat) { drawHUDIcons(["finder", "safari", "messages"], badges: false) }
func drawA4(_ k: CGFloat) { drawHUDIcons(["finder", "safari", "messages"], badges: true, badgeSize: 50, badgeOff: CGPoint(x: -24, y: -46)) }
func drawA5(_ k: CGFloat) { drawHUDIcons(["finder", "safari", "chrome"], badges: true, badgeSize: 50, badgeOff: CGPoint(x: -24, y: -46)) }

func bgGraphite(_ k: CGFloat) {
    drawHUDIcons(["finder", "safari", "messages"], badges: true, badgeSize: 50, badgeOff: CGPoint(x: -24, y: -46),
                 bg: [c(0x565E70), c(0x2C313D), c(0x14171E)], bgAngle: 70)
}
func bgCream(_ k: CGFloat) {
    drawHUDIcons(["finder", "safari", "messages"], badges: true, badgeSize: 50, badgeOff: CGPoint(x: -24, y: -46),
                 bg: [c(0xFCF8F0), c(0xEDE4D2), c(0xD5C8B0)], bgAngle: 70, light: true)
}
func bgPeach(_ k: CGFloat) {
    drawHUDIcons(["finder", "safari", "messages"], badges: true, badgeSize: 50, badgeOff: CGPoint(x: -24, y: -46),
                 bg: [c(0xFFC896), c(0xFF8A70), c(0xD6425E)], bgAngle: 70)
}
func bgForest(_ k: CGFloat) {
    drawHUDIcons(["finder", "safari", "messages"], badges: true, badgeSize: 50, badgeOff: CGPoint(x: -24, y: -46),
                 bg: [c(0x3F8570), c(0x1B4639), c(0x0A231D)], bgAngle: 70)
}
func bgInk(_ k: CGFloat) {
    drawHUDIcons(["finder", "safari", "messages"], badges: true, badgeSize: 50, badgeOff: CGPoint(x: -24, y: -46),
                 bg: [c(0x3B4A78), c(0x1B2444), c(0x0A0F22)], bgAngle: 70)
}

let variants: [(String, (CGFloat) -> Void)] = [
    ("bg_graphite", bgGraphite),
    ("bg_cream", bgCream),
    ("bg_peach", bgPeach),
    ("bg_forest", bgForest),
    ("bg_ink", bgInk)
]
for (name, fn) in variants {
    save(render(1024, fn), "\(name)_1024.png")
    for s in [512, 256, 128, 64, 32, 16] {
        save(render(s, fn), "\(name)_\(s).png")
    }
}
print("generated in \(outDir)")
