import AppKit

let S: CGFloat = 1024
let outDir = "/tmp/qlogo"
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
func baseTile(_ colors: [NSColor], angle: CGFloat = 62) -> NSRect {
    let r = NSRect(x: 100, y: 100, width: 824, height: 824)
    let p = rr(r, 186)
    // 底部投影
    withShadow(46, -14, 0.30) {
        NSColor.black.setFill(); p.fill()
    }
    // 渐变底
    fillGrad(p, colors, angle: angle, from: r)
    // 顶部高光
    NSGraphicsContext.saveGraphicsState()
    p.addClip()
    NSGradient(starting: c(0xFFFFFF, 0.26), ending: c(0xFFFFFF, 0))?.draw(
        fromCenter: NSPoint(x: 300, y: 880), radius: 0,
        toCenter: NSPoint(x: 300, y: 880), radius: 560, options: [])
    NSGraphicsContext.restoreGraphicsState()
    // 内描边
    c(0xFFFFFF, 0.20).setStroke()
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

// ============ 方案 A：HUD 胶囊 + 三应用格 + 数字角标 ============
func drawA(_ k: CGFloat) {
    _ = baseTile([c(0x6C6CFF), c(0x4A36E8), c(0x251886)], angle: 70)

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

    // 三个应用格
    let ts: CGFloat = 148
    let gap: CGFloat = 36
    let totalW = ts * 3 + gap * 2
    let x0 = 512 - totalW / 2
    let y0: CGFloat = 512 - ts / 2
    let tiles: [(UInt32, UInt32, Int)] = [
        (0x7BD8FF, 0x2F8BF6, 0),
        (0xFFB36B, 0xFF5E5B, 1),
        (0x5CE8AC, 0x12B37D, 2)
    ]
    // 中间格悬停高亮
    let hl = NSRect(x: x0 + ts + gap - 14, y: y0 - 14, width: ts + 28, height: ts + 28)
    c(0xFFFFFF, 0.17).setFill(); rr(hl, 46).fill()

    for (i, t) in tiles.enumerated() {
        let x = x0 + CGFloat(i) * (ts + gap)
        appTile(x: x, y: y0, size: ts, top: t.0, bottom: t.1, glyph: t.2)
        badge(["1", "2", "3"][i], x: x - 16, y: y0 + ts - 38, size: 54)
    }
}

// ============ 方案 B：⌃ 键帽 + 右侧三个小格 ============
func drawB(_ k: CGFloat) {
    _ = baseTile([c(0x24C7F2), c(0x3D6BFF), c(0x4B22C8)])

    // 大白色键帽
    let key = NSRect(x: 186, y: 330, width: 400, height: 400)
    let kp = rr(key, 104)
    withShadow(38, -16, 0.35) {
        c(0xF6F8FF).setFill(); kp.fill()
    }
    // 键帽底部厚度感
    NSGraphicsContext.saveGraphicsState()
    kp.addClip()
    NSGradient(starting: c(0xFFFFFF), ending: c(0xCDD8F5))?.draw(in: key, angle: -90)
    NSGraphicsContext.restoreGraphicsState()
    c(0x000000, 0.10).setStroke(); kp.lineWidth = 3; kp.stroke()
    // ⌃
    chevron(cx: key.midX, cy: key.midY - 8, halfW: 108, height: 84, lw: 46, color: c(0x1D2B6B))

    // 右侧：一个深色 HUD 条 + 三小格
    let bar = NSRect(x: 548, y: 388, width: 310, height: 248)
    let bp = rr(bar, 62)
    withShadow(30, -10, 0.32) {
        c(0x101018, 0.86).setFill(); bp.fill()
    }
    c(0xFFFFFF, 0.22).setStroke(); bp.lineWidth = 3; bp.stroke()

    let ts: CGFloat = 112
    let gap: CGFloat = 18
    let tiles: [(UInt32, UInt32)] = [(0xFF9A5A, 0xFF4D6D), (0x66D9FF, 0x2F7CF6), (0x55E6A5, 0x14B37D)]
    let totalW = ts * 3 + gap * 2
    let x0 = bar.midX - totalW / 2
    let y0 = bar.midY - ts / 2
    let hl = NSRect(x: x0 + (ts + gap) - 10, y: y0 - 10, width: ts + 20, height: ts + 20)
    c(0xFFFFFF, 0.17).setFill(); rr(hl, 36).fill()
    for (i, t) in tiles.enumerated() {
        let x = x0 + CGFloat(i) * (ts + gap)
        appTile(x: x, y: y0, size: ts, top: t.0, bottom: t.1, glyph: i)
    }
}

let variants: [(String, (CGFloat) -> Void)] = [("a", drawA)]
for (name, fn) in variants {
    save(render(1024, fn), "\(name)_1024.png")
    for s in [512, 256, 128, 64, 32, 16] {
        save(render(s, fn), "\(name)_\(s).png")
    }
}
print("generated in \(outDir)")
