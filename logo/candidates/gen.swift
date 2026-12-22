import AppKit

let S: CGFloat = 1024
let outDir = "/tmp/qlogo2"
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

// ---------- 深色圆角底板 ----------
func plate(_ colors: [NSColor], angle: CGFloat = 68) -> NSRect {
    let r = NSRect(x: 100, y: 100, width: 824, height: 824)
    let p = rr(r, 186)
    withShadow(44, -14, 0.34) {
        NSColor.black.setFill(); p.fill()
    }
    fillGrad(p, colors, angle: angle, from: r)
    NSGraphicsContext.saveGraphicsState()
    p.addClip()
    NSGradient(starting: c(0xFFFFFF, 0.11), ending: c(0xFFFFFF, 0))?.draw(
        fromCenter: NSPoint(x: 512, y: 900), radius: 0,
        toCenter: NSPoint(x: 512, y: 600), radius: 560, options: [])
    NSGraphicsContext.restoreGraphicsState()
    c(0xFFFFFF, 0.16).setStroke()
    let st = rr(r.insetBy(dx: 1.5, dy: 1.5), 184.5); st.lineWidth = 3; st.stroke()
    return r
}

// ---------- 应用格（中心坐标） ----------
func appTile(cx: CGFloat, cy: CGFloat, size: CGFloat, top: UInt32, bottom: UInt32, glyph: Int) {
    let r = NSRect(x: cx - size / 2, y: cy - size / 2, width: size, height: size)
    let p = rr(r, size * 0.235)
    withShadow(16, -6, 0.30) {
        NSColor.black.setFill(); p.fill()
    }
    fillGrad(p, [c(top), c(bottom)], angle: -90, from: r)
    NSGraphicsContext.saveGraphicsState()
    p.addClip()
    NSGradient(starting: c(0xFFFFFF, 0.32), ending: c(0xFFFFFF, 0))?.draw(
        fromCenter: NSPoint(x: cx - size * 0.1, y: r.maxY - size * 0.04), radius: 0,
        toCenter: NSPoint(x: cx, y: cy), radius: size * 0.72, options: [])
    NSGraphicsContext.restoreGraphicsState()
    let s = size
    c(0xFFFFFF, 0.95).setFill()
    switch glyph {
    case 0:
        NSBezierPath(ovalIn: NSRect(x: cx - s * 0.21, y: cy - s * 0.21, width: s * 0.42, height: s * 0.42)).fill()
    case 1:
        rr(NSRect(x: cx - s * 0.18, y: cy - s * 0.18, width: s * 0.36, height: s * 0.36), s * 0.10).fill()
    default:
        let tri = NSBezierPath()
        tri.move(to: NSPoint(x: cx - s * 0.15, y: cy + s * 0.20))
        tri.line(to: NSPoint(x: cx + s * 0.21, y: cy))
        tri.line(to: NSPoint(x: cx - s * 0.15, y: cy - s * 0.20))
        tri.close()
        tri.lineWidth = s * 0.085
        tri.lineJoinStyle = .round
        c(0xFFFFFF, 0.95).setStroke()
        tri.fill(); tri.stroke()
    }
}

func badge(_ digit: String, x: CGFloat, y: CGFloat, size: CGFloat) {
    let r = NSRect(x: x, y: y, width: size, height: size)
    let p = rr(r, size * 0.29)
    withShadow(10, -4, 0.30) {
        c(0x0E0F16, 0.94).setFill(); p.fill()
    }
    c(0xFFFFFF, 0.22).setStroke(); p.lineWidth = 2.5; p.stroke()
    let style = NSMutableParagraphStyle(); style.alignment = .center
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: size * 0.66, weight: .bold),
        .foregroundColor: NSColor.white,
        .paragraphStyle: style
    ]
    let s = digit as NSString
    let h = s.size(withAttributes: attrs).height
    s.draw(in: NSRect(x: x, y: y + (size - h) / 2 - size * 0.02, width: size, height: h), withAttributes: attrs)
}

// ============================================================
// 方案 1：Deck —— 应用像牌一样扇形摊开，按角标出牌
// ============================================================
func card(w: CGFloat, h: CGFloat, top: UInt32, bottom: UInt32, glyph: Int, digit: String) {
    let r = NSRect(x: -w / 2, y: 0, width: w, height: h)
    let p = rr(r, 52)
    withShadow(34, -12, 0.45) {
        c(0x000000, 0.62).setFill(); p.fill()
    }
    fillGrad(p, [c(top), c(bottom)], angle: -72, from: r)
    NSGraphicsContext.saveGraphicsState()
    p.addClip()
    NSGradient(starting: c(0xFFFFFF, 0.40), ending: c(0xFFFFFF, 0))?.draw(
        fromCenter: NSPoint(x: 0, y: h * 0.99), radius: 0,
        toCenter: NSPoint(x: 0, y: h * 0.52), radius: w * 0.98, options: [])
    NSGradient(starting: c(0x000000, 0.20), ending: c(0x000000, 0))?.draw(
        fromCenter: NSPoint(x: 0, y: 0), radius: 0,
        toCenter: NSPoint(x: 0, y: h * 0.30), radius: w * 0.90, options: [])
    NSGraphicsContext.restoreGraphicsState()

    // 白色图形
    let cy = h * 0.52, s = w * 0.60
    c(0xFFFFFF, 0.95).setFill()
    switch glyph {
    case 0:
        NSBezierPath(ovalIn: NSRect(x: -s * 0.21, y: cy - s * 0.21, width: s * 0.42, height: s * 0.42)).fill()
    case 1:
        rr(NSRect(x: -s * 0.18, y: cy - s * 0.18, width: s * 0.36, height: s * 0.36), s * 0.10).fill()
    default:
        let tri = NSBezierPath()
        tri.move(to: NSPoint(x: -s * 0.15, y: cy + s * 0.20))
        tri.line(to: NSPoint(x: s * 0.21, y: cy))
        tri.line(to: NSPoint(x: -s * 0.15, y: cy - s * 0.20))
        tri.close()
        tri.lineWidth = s * 0.08
        tri.lineJoinStyle = .round
        c(0xFFFFFF, 0.95).setStroke()
        tri.fill(); tri.stroke()
    }

    // 内描边
    c(0xFFFFFF, 0.32).setStroke()
    let ip = rr(r.insetBy(dx: 3, dy: 3), 50); ip.lineWidth = 5; ip.stroke()

    // 角标（卡左上角）
    badge(digit, x: -w / 2 + 16, y: h - 98, size: 82)
}

func deckCard(_ top: UInt32, _ bottom: UInt32, glyph: Int, digit: String) {
    let w: CGFloat = 300, h: CGFloat = 470
    let r = NSRect(x: -w / 2, y: 0, width: w, height: h)
    let p = rr(r, 50)
    withShadow(36, -12, 0.48) {
        c(0x000000, 0.66).setFill(); p.fill()
    }
    fillGrad(p, [c(top), c(bottom)], angle: -72, from: r)
    NSGraphicsContext.saveGraphicsState()
    p.addClip()
    NSGradient(starting: c(0xFFFFFF, 0.42), ending: c(0xFFFFFF, 0))?.draw(
        fromCenter: NSPoint(x: 0, y: h * 0.99), radius: 0,
        toCenter: NSPoint(x: 0, y: h * 0.50), radius: w * 1.0, options: [])
    NSGradient(starting: c(0x000000, 0.22), ending: c(0x000000, 0))?.draw(
        fromCenter: NSPoint(x: 0, y: 0), radius: 0,
        toCenter: NSPoint(x: 0, y: h * 0.30), radius: w * 0.92, options: [])
    NSGraphicsContext.restoreGraphicsState()

    if !digit.isEmpty {
        // 主牌：白色圆形 + 角标
        let s: CGFloat = w * 0.58
        let cy = h * 0.52
        c(0xFFFFFF, 0.96).setFill()
        switch glyph {
        case 0:
            NSBezierPath(ovalIn: NSRect(x: -s * 0.23, y: cy - s * 0.23, width: s * 0.46, height: s * 0.46)).fill()
        case 1:
            rr(NSRect(x: -s * 0.20, y: cy - s * 0.20, width: s * 0.40, height: s * 0.40), s * 0.11).fill()
        default:
            let tri = NSBezierPath()
            tri.move(to: NSPoint(x: -s * 0.16, y: cy + s * 0.22))
            tri.line(to: NSPoint(x: s * 0.23, y: cy))
            tri.line(to: NSPoint(x: -s * 0.16, y: cy - s * 0.22))
            tri.close()
            tri.lineWidth = s * 0.085
            tri.lineJoinStyle = .round
            c(0xFFFFFF, 0.96).setStroke()
            tri.fill(); tri.stroke()
        }
        badge(digit, x: -w / 2 + 18, y: h - 104, size: 88)
    }

    c(0xFFFFFF, 0.34).setStroke()
    let ip = rr(r.insetBy(dx: 3, dy: 3), 48); ip.lineWidth = 5; ip.stroke()
}

func drawDeck(_ k: CGFloat) {
    _ = plate([c(0x252B46), c(0x11162A), c(0x07080F)], angle: 70)
    let ctx = NSGraphicsContext.current!.cgContext

    // 牌后柔光
    NSGraphicsContext.saveGraphicsState()
    ctx.setShadow(offset: .zero, blur: 130, color: c(0x5B6CFF, 0.28).cgColor)
    c(0x5B6CFF, 0.05).setFill()
    NSBezierPath(ovalIn: NSRect(x: 322, y: 390, width: 380, height: 380)).fill()
    NSGraphicsContext.restoreGraphicsState()

    struct P { let deg: CGFloat; let top: UInt32; let bot: UInt32; let glyph: Int; let digit: String; let lift: CGFloat }
    let cards: [P] = [
        P(deg: -32, top: 0x9A7BFF, bot: 0x5230DC, glyph: 0, digit: "", lift: 0),
        P(deg:  32, top: 0xFFC976, bot: 0xEF7A1F, glyph: 0, digit: "", lift: 0),
        P(deg: -16, top: 0x5CCBFF, bot: 0x1B6CE4, glyph: 0, digit: "", lift: 8),
        P(deg:  16, top: 0x5FE8B4, bot: 0x10A074, glyph: 0, digit: "", lift: 8),
        P(deg:   0, top: 0xFFA268, bot: 0xE93B58, glyph: 0, digit: "1", lift: 22)
    ]
    for card in cards {
        ctx.saveGState()
        ctx.translateBy(x: 512, y: 232 + card.lift)
        ctx.rotate(by: card.deg * .pi / 180)
        deckCard(card.top, card.bot, glyph: card.glyph, digit: card.digit)
        ctx.restoreGState()
    }
}

// ============================================================
// 方案 2：Peek —— 一道半开的缝，缝里透出彩色应用格
// ============================================================
func eyePath(cx: CGFloat, cy: CGFloat, halfW: CGFloat, lift: CGFloat) -> NSBezierPath {
    let p = NSBezierPath()
    p.move(to: NSPoint(x: cx - halfW, y: cy))
    p.curve(to: NSPoint(x: cx + halfW, y: cy),
            controlPoint1: NSPoint(x: cx - halfW * 0.52, y: cy + lift),
            controlPoint2: NSPoint(x: cx + halfW * 0.52, y: cy + lift))
    p.curve(to: NSPoint(x: cx - halfW, y: cy),
            controlPoint1: NSPoint(x: cx + halfW * 0.52, y: cy - lift),
            controlPoint2: NSPoint(x: cx - halfW * 0.52, y: cy - lift))
    p.close()
    return p
}

func drawPeek(_ k: CGFloat) {
    _ = plate([c(0x1E2A45), c(0x0D1322), c(0x05060C)], angle: 70)
    let ctx = NSGraphicsContext.current!.cgContext
    // 更窄的缝：最大高度约 0.75*150=112
    let eye = eyePath(cx: 512, cy: 512, halfW: 340, lift: 150)

    // 缝隙外发光：先画一圈很粗的发光描边（在剪裁之前）
    NSGraphicsContext.saveGraphicsState()
    ctx.setShadow(offset: .zero, blur: 70, color: c(0x58C8FF, 0.75).cgColor)
    c(0x7FE0FF, 0.55).setStroke()
    eye.lineWidth = 26
    eye.stroke()
    ctx.restoreGState()

    // 缝内内容（格子比缝高，上下被切掉 → 窥视感）
    NSGraphicsContext.saveGraphicsState()
    eye.addClip()
    c(0x05060C).setFill()
    NSBezierPath(rect: NSRect(x: 100, y: 100, width: 824, height: 824)).fill()
    let size: CGFloat = 196, gap: CGFloat = 28
    let total = size * 3 + gap * 2
    let x0 = 512 - total / 2
    let tiles: [(UInt32, UInt32, Int)] = [
        (0x7BD8FF, 0x2F8BF6, 0), (0xFFB36B, 0xFF5E5B, 1), (0x5CE8AC, 0x12B37D, 2)
    ]
    for (i, t) in tiles.enumerated() {
        appTile(cx: x0 + size / 2 + CGFloat(i) * (size + gap), cy: 512, size: size,
                top: t.0, bottom: t.1, glyph: t.2)
    }
    // 缝内上缘反光
    NSGradient(starting: c(0xFFFFFF, 0.16), ending: c(0xFFFFFF, 0))?.draw(
        in: NSRect(x: 100, y: 512, width: 824, height: 130), angle: -90)
    ctx.restoreGState()

    // 缝隙亮边
    c(0xFFFFFF, 0.72).setStroke()
    eye.lineWidth = 4
    eye.stroke()
}

// ============================================================
// 方案 3：Keyhole —— 钥匙孔里窥见三个应用格
// ============================================================
func drawKeyhole(_ k: CGFloat) {
    _ = plate([c(0x33204F), c(0x190E2A), c(0x08040F)], angle: 70)
    let ctx = NSGraphicsContext.current!.cgContext
    let cx: CGFloat = 512
    let R: CGFloat = 172
    let cy: CGFloat = 590
    let legX: CGFloat = 196, legY: CGFloat = 270

    // 梯形左边缘与圆的交点（相对圆心坐标）：(-70,0) + t*(-(legX-70), legY-cy)
    let ax: CGFloat = -70, ay: CGFloat = 0
    let ux: CGFloat = -(legX - 70), uy: CGFloat = legY - cy
    let A = ux * ux + uy * uy
    let B = 2 * (ax * ux + ay * uy)
    let C = ax * ax - R * R
    let t = (-B + sqrt(B * B - 4 * A * C)) / (2 * A)
    let ix = ax + t * ux, iy = ay + t * uy          // 左交点（相对圆心）
    let startAng = atan2(iy, -ix)                    // 镜像后右交点角度
    let endAng = atan2(iy, ix) + 2 * .pi             // 左交点角度（+360 保证逆时针扫过顶部）

    let path = CGMutablePath()
    path.move(to: CGPoint(x: cx + (-ix), y: cy + iy))
    path.addArc(center: CGPoint(x: cx, y: cy), radius: R,
                startAngle: startAng, endAngle: endAng, clockwise: false)
    path.addLine(to: CGPoint(x: cx - legX, y: legY))
    path.addLine(to: CGPoint(x: cx + legX, y: legY))
    path.closeSubpath()

    // 孔内内容
    NSGraphicsContext.saveGraphicsState()
    ctx.addPath(path); ctx.clip()
    c(0x07040E).setFill()
    NSBezierPath(rect: NSRect(x: 100, y: 100, width: 824, height: 824)).fill()
    let size: CGFloat = 128, gap: CGFloat = 22
    let total = size * 3 + gap * 2
    let x0 = cx - total / 2
    let tiles: [(UInt32, UInt32, Int)] = [
        (0xFFB36B, 0xFF5E5B, 0), (0x7BD8FF, 0x2F8BF6, 1), (0x5CE8AC, 0x12B37D, 2)
    ]
    for (i, t) in tiles.enumerated() {
        appTile(cx: x0 + size / 2 + CGFloat(i) * (size + gap), cy: cy, size: size,
                top: t.0, bottom: t.1, glyph: t.2)
    }
    NSGradient(starting: c(0xFF8A5B, 0.0), ending: c(0xFF4F7E, 0.45))?.draw(
        in: NSRect(x: cx - 230, y: 268, width: 460, height: 190), angle: 90)
    NSGraphicsContext.restoreGraphicsState()

    // 外发光 + 亮边（单一轮廓）
    NSGraphicsContext.saveGraphicsState()
    ctx.setShadow(offset: .zero, blur: 44, color: c(0xFF6FA8, 0.45).cgColor)
    ctx.addPath(path)
    ctx.setLineWidth(14)
    ctx.setStrokeColor(c(0xFFFFFF, 0.14).cgColor)
    ctx.strokePath()
    NSGraphicsContext.restoreGraphicsState()

    ctx.addPath(path)
    ctx.setLineWidth(5)
    ctx.setStrokeColor(c(0xFFFFFF, 0.36).cgColor)
    ctx.strokePath()
}

let variants: [(String, (CGFloat) -> Void)] = [
    ("deck", drawDeck),
    ("peek", drawPeek),
    ("keyhole", drawKeyhole)
]
for (name, fn) in variants {
    save(render(1024, fn), "\(name)_1024.png")
    for s in [256, 128, 64, 32, 16] {
        save(render(s, fn), "\(name)_\(s).png")
    }
}
print("generated in \(outDir)")
