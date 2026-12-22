import AppKit

let S: CGFloat = 1024
let outDir = "/Users/wangqiang/WorkBuddy/2026-12-18-00-34-00/QuickSwitch/logo/icons/deck"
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
/// 线性高光：不依赖径向渐变（macOS 12 上径向渐变会溢出圆角裁剪区，产生伪影）
func topSheen(_ path: NSBezierPath, _ rect: NSRect, alpha: CGFloat, fraction: CGFloat = 0.55) {
    NSGraphicsContext.saveGraphicsState()
    path.addClip()
    let g = NSRect(x: rect.minX, y: rect.maxY - rect.height * fraction, width: rect.width, height: rect.height * fraction)
    NSGradient(starting: c(0xFFFFFF, alpha), ending: c(0xFFFFFF, 0))?.draw(in: g, angle: -90)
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
func drawLeft(_ str: String, at pt: NSPoint, font: NSFont, color: NSColor) {
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
    (str as NSString).draw(at: pt, withAttributes: attrs)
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
    topSheen(p, r, alpha: light ? 0.50 : 0.24, fraction: light ? 0.60 : 0.55)
    if light {
        // 底部压一点冷灰，做出体积
        NSGraphicsContext.saveGraphicsState()
        p.addClip()
        NSGradient(colors: [c(0x000000, 0), c(0x000000, 0.10)])?.draw(
            in: NSRect(x: r.minX, y: r.minY, width: r.width, height: r.height * 0.45), angle: -90)
        NSGraphicsContext.restoreGraphicsState()
    }
    c(0xFFFFFF, light ? 0.75 : 0.20).setStroke()
    let st = rr(r.insetBy(dx: 1.5, dy: 1.5), 184.5); st.lineWidth = 3; st.stroke()
    return r
}

// ---------- 自绘卡片：彩色圆角方块 + 白色几何图形（无任何第三方图标） ----------
let cardPalettes: [(UInt32, UInt32)] = [
    (0x8087FF, 0x4135D8),  // 靛蓝
    (0xFF9A6B, 0xE4344D),  // 珊瑚
    (0x45D6B4, 0x0E9480)   // 青绿
]

func cardTile(x: CGFloat, y: CGFloat, size: CGFloat, glyph: Int, palette: (UInt32, UInt32), shadow: CGFloat = 14) {
    let r = NSRect(x: x, y: y, width: size, height: size)
    let p = rr(r, size * 0.235)
    withShadow(shadow, -shadow * 0.36, 0.26) {
        NSColor.black.setFill(); p.fill()
    }
    fillGrad(p, [c(palette.0), c(palette.1)], angle: -90, from: r)
    topSheen(p, r, alpha: 0.30, fraction: 0.60)
    // 内描边增加质感
    c(0xFFFFFF, 0.18).setStroke()
    let ins = rr(r.insetBy(dx: size * 0.02, dy: size * 0.02), size * 0.235 - size * 0.02)
    ins.lineWidth = size * 0.012; ins.stroke()

    let cx = r.midX, cy = r.midY, s = size
    c(0xFFFFFF, 0.96).setFill()
    c(0xFFFFFF, 0.96).setStroke()
    switch glyph {
    case 0: // 圆点
        let d = s * 0.44
        NSBezierPath(ovalIn: NSRect(x: cx - d / 2, y: cy - d / 2, width: d, height: d)).fill()
    case 1: // 圆角三角
        let tri = NSBezierPath()
        tri.move(to: NSPoint(x: cx - s * 0.15, y: cy + s * 0.22))
        tri.line(to: NSPoint(x: cx + s * 0.23, y: cy))
        tri.line(to: NSPoint(x: cx - s * 0.15, y: cy - s * 0.22))
        tri.close()
        tri.lineWidth = s * 0.09
        tri.lineJoinStyle = .round
        tri.fill(); tri.stroke()
    default: // 圆角方块
        let d = s * 0.38
        rr(NSRect(x: cx - d / 2, y: cy - d / 2, width: d, height: d), s * 0.115).fill()
    }
}

func badge(_ digit: String, x: CGFloat, y: CGFloat, size: CGFloat) {
    let r = NSRect(x: x, y: y, width: size, height: size)
    let p = rr(r, size * 0.28)
    withShadow(8, -3, 0.22) {
        c(0x101017, 0.92).setFill(); p.fill()
    }
    c(0xFFFFFF, 0.20).setStroke(); p.lineWidth = size * 0.05; p.stroke()
    drawCentered(digit, in: NSRect(x: x, y: y + size * 0.02, width: size, height: size),
                 font: .systemFont(ofSize: size * 0.64, weight: .bold), color: .white)
}

@discardableResult
func capsule(width: CGFloat) -> NSBezierPath {
    let cap = NSRect(x: 512 - width / 2, y: 386, width: width, height: 252)
    let capP = rr(cap, 84)
    withShadow(34, -10, 0.32) {
        c(0x111118, 0.86).setFill(); capP.fill()
    }
    topSheen(capP, cap, alpha: 0.12, fraction: 0.50)
    c(0xFFFFFF, 0.22).setStroke(); capP.lineWidth = 3; capP.stroke()
    return capP
}

// ============ 方案 A：原构图（水平三格）+ 自绘几何卡片 ============
func drawDeckA(_ bg: [NSColor], angle: CGFloat, light: Bool) {
    _ = baseTile(bg, angle: angle, light: light)
    let capP = capsule(width: 700)

    let ts: CGFloat = 148
    let gap: CGFloat = 36
    let x0 = 512 - (ts * 3 + gap * 2) / 2
    let y0: CGFloat = 512 - ts / 2

    NSGraphicsContext.saveGraphicsState()
    capP.addClip()

    let hl = NSRect(x: x0 + ts + gap - 14, y: y0 - 14, width: ts + 28, height: ts + 28)
    c(0xFFFFFF, 0.17).setFill(); rr(hl, 46).fill()

    for i in 0..<3 {
        let x = x0 + CGFloat(i) * (ts + gap)
        cardTile(x: x, y: y0, size: ts, glyph: i, palette: cardPalettes[i])
        badge(["1", "2", "3"][i], x: x - 24, y: y0 + ts - 46, size: 50)
    }
    NSGraphicsContext.restoreGraphicsState()
}

// ============ 方案 B：牌组扇形（Deck）+ 自绘几何卡片 ============
func drawDeckB(_ bg: [NSColor], angle: CGFloat, light: Bool) {
    _ = baseTile(bg, angle: angle, light: light)
    let capP = capsule(width: 620)
    let ctx = NSGraphicsContext.current!.cgContext

    let ts: CGFloat = 140
    let spacing: CGFloat = 126
    let cy: CGFloat = 512
    let rot: CGFloat = 9

    NSGraphicsContext.saveGraphicsState()
    capP.addClip()

    func drawCard(_ i: Int, rotation: CGFloat, elevated: Bool) {
        let cx = 512 + CGFloat(i - 1) * spacing
        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)
        ctx.rotate(by: rotation * .pi / 180)
        if elevated {
            let hl = NSRect(x: -ts / 2 - 12, y: -ts / 2 - 12, width: ts + 24, height: ts + 24)
            c(0xFFFFFF, 0.17).setFill(); rr(hl, 44).fill()
        }
        cardTile(x: -ts / 2, y: -ts / 2, size: ts, glyph: i, palette: cardPalettes[i],
                 shadow: elevated ? 22 : 12)
        badge(["1", "2", "3"][i], x: -ts / 2 - 6, y: ts / 2 - 42, size: 44)
        ctx.restoreGState()
    }
    drawCard(0, rotation: rot, elevated: false)
    drawCard(2, rotation: -rot, elevated: false)
    drawCard(1, rotation: 0, elevated: true)
    NSGraphicsContext.restoreGraphicsState()
}

// ---------- 背景方案 ----------
func cream(_ fn: @escaping ([NSColor], CGFloat, Bool) -> Void) -> (CGFloat) -> Void {
    return { _ in fn([c(0xFCF8F0), c(0xEDE4D2), c(0xD5C8B0)], 70, true) }
}
func graphite(_ fn: @escaping ([NSColor], CGFloat, Bool) -> Void) -> (CGFloat) -> Void {
    return { _ in fn([c(0x565E70), c(0x2C313D), c(0x14171E)], 70, false) }
}

let variants: [(String, (CGFloat) -> Void)] = [
    ("deck_A_cream", cream(drawDeckA)),
    ("deck_B_cream", cream(drawDeckB)),
    ("deck_A_graphite", graphite(drawDeckA)),
    ("deck_B_graphite", graphite(drawDeckB))
]

for (name, fn) in variants {
    save(render(1024, fn), "\(name)_1024.png")
    for s in [512, 256, 128, 64, 32, 16] {
        save(render(s, fn), "\(name)_\(s).png")
    }
}

// ---------- 对比图 ----------
func makeSheet() {
    let rowH: CGFloat = 236
    let W: CGFloat = 1000
    let H: CGFloat = rowH * CGFloat(variants.count) + 24
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                               isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current?.imageInterpolation = .high
    c(0xF4F4F6).setFill()
    NSRect(x: 0, y: 0, width: W, height: H).fill()

    let labels: [String: String] = [
        "deck_A_cream": "A · 水平三格（原构图）· cream",
        "deck_B_cream": "B · 牌组扇形 · cream",
        "deck_A_graphite": "A · 水平三格（原构图）· graphite",
        "deck_B_graphite": "B · 牌组扇形 · graphite"
    ]
    for (idx, (name, _)) in variants.enumerated() {
        let top = H - CGFloat(idx) * rowH
        guard let img = NSImage(contentsOfFile: outDir + "/\(name)_1024.png") else { continue }
        let big = NSRect(x: 60, y: top - rowH + 18, width: 200, height: 200)
        img.draw(in: big, from: .zero, operation: .sourceOver, fraction: 1.0)

        let mid = NSRect(x: 300, y: top - rowH + 74, width: 96, height: 96)
        img.draw(in: mid, from: .zero, operation: .sourceOver, fraction: 1.0)

        let small32 = NSRect(x: 430, y: top - rowH + 98, width: 48, height: 48)
        img.draw(in: small32, from: .zero, operation: .sourceOver, fraction: 1.0)
        let small16 = NSRect(x: 500, y: top - rowH + 112, width: 20, height: 20)
        img.draw(in: small16, from: .zero, operation: .sourceOver, fraction: 1.0)

        drawLeft(labels[name] ?? name, at: NSPoint(x: 560, y: top - rowH + 122),
                 font: .systemFont(ofSize: 20, weight: .semibold), color: c(0x222222))
    }
    NSGraphicsContext.restoreGraphicsState()
    let data = rep.representation(using: .png, properties: [:])!
    try! data.write(to: URL(fileURLWithPath: outDir + "/compare.png"))
}
makeSheet()
print("generated in \(outDir)")
