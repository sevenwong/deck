import AppKit

let outDir = "/Users/wangqiang/WorkBuddy/2026-12-18-00-34-00/QuickSwitch/logo/icons/statusbar2"
let S: CGFloat = 18

func rr(_ r: NSRect, _ rad: CGFloat) -> NSBezierPath { NSBezierPath(roundedRect: r, xRadius: rad, yRadius: rad) }
func black() -> NSColor { NSColor(calibratedWhite: 0, alpha: 1) }

/// 画一条几何 D（镂空或实心都用同一路径）
func dPath(center cx: CGFloat, bottom: CGFloat, top: CGFloat, width w: CGFloat) -> NSBezierPath {
    // 竖笔在左，弧在右
    let left = cx - w / 2
    let p = NSBezierPath()
    p.move(to: NSPoint(x: left, y: top))
    p.line(to: NSPoint(x: left + w * 0.42, y: top))
    p.curve(to: NSPoint(x: left + w * 0.42, y: bottom),
            controlPoint1: NSPoint(x: left + w * 1.02, y: top),
            controlPoint2: NSPoint(x: left + w * 1.02, y: bottom))
    p.line(to: NSPoint(x: left, y: bottom))
    p.close()
    return p
}

/// kind 0: 实心圆角方 + 镂空 D
/// kind 1: 描边圆角方 + D
/// kind 2: 扇形三张牌
/// kind 3: 胶囊描边 + 三格
func drawK(_ kind: Int) {
    let ctx = NSGraphicsContext.current!.cgContext
    switch kind {
    case 0:
        black().setFill()
        rr(NSRect(x: 1.9, y: 1.9, width: 14.2, height: 14.2), 4.0).fill()
        ctx.saveGState()
        ctx.setBlendMode(.clear)
        let dp = dPath(center: 8.6, bottom: 12.9, top: 5.1, width: 6.9)
        dp.lineWidth = 2.15
        dp.lineJoinStyle = .round
        dp.stroke()
        ctx.restoreGState()
    case 1:
        black().setStroke()
        let sq = rr(NSRect(x: 2.0, y: 2.0, width: 14.0, height: 14.0), 3.8)
        sq.lineWidth = 1.55
        sq.stroke()
        let dp = dPath(center: 8.7, bottom: 12.5, top: 5.5, width: 6.2)
        dp.lineWidth = 1.85
        dp.lineJoinStyle = .round
        dp.stroke()
    case 2:
        // 三张牌绕底部中心扇形展开
        let pivot = NSPoint(x: 9.0, y: 3.4)
        for deg in [-24.0, 0.0, 24.0] as [CGFloat] {
            ctx.saveGState()
            ctx.translateBy(x: pivot.x, y: pivot.y)
            ctx.rotate(by: deg * .pi / 180)
            black().setFill()
            rr(NSRect(x: -2.45, y: 0.0, width: 4.9, height: 11.2), 1.5).fill()
            ctx.restoreGState()
        }
    default:
        black().setStroke()
        let pill = rr(NSRect(x: 1.35, y: 4.35, width: 15.3, height: 9.3), 4.65)
        pill.lineWidth = 1.6
        pill.stroke()
        black().setFill()
        for cx in [5.1, 9.0, 12.9] as [CGFloat] {
            rr(NSRect(x: cx - 1.3, y: 9.0 - 1.3, width: 2.6, height: 2.6), 0.8).fill()
        }
    }
}

func renderMask(_ px: Int, _ kind: Int) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current?.imageInterpolation = .high
    let ctx = NSGraphicsContext.current!.cgContext
    let k = CGFloat(px) / S
    ctx.scaleBy(x: k, y: k)
    drawK(kind)
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

let codes = ["A_Dsolid", "B_Doutline", "C_fan", "D_pill"]
let names = ["A 实心方块 + 镂空 D", "B 描边方块 + D", "C 扇形三张牌", "D 胶囊框 + 三格"]
for k in 0..<4 {
    for (px, suf) in [(18, "_18.png"), (36, "_36.png"), (72, "_72.png")] {
        try! renderMask(px, k).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: outDir + "/" + codes[k] + suf))
    }
}

func tinted(_ file: String, _ color: NSColor, _ size: CGFloat) -> NSImage {
    let img = NSImage(contentsOfFile: file)!
    let t = NSImage(size: NSSize(width: size, height: size))
    t.lockFocus()
    img.draw(in: NSRect(x: 0, y: 0, width: size, height: size), from: .zero, operation: .sourceOver, fraction: 1.0)
    color.setFill()
    NSRect(x: 0, y: 0, width: size, height: size).fill(using: .sourceAtop)
    t.unlockFocus()
    return t
}
func makePreview() {
    let W: CGFloat = 960, H: CGFloat = 640
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W * 2), pixelsHigh: Int(H * 2),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let c = NSGraphicsContext.current!.cgContext
    c.scaleBy(x: 2, y: 2)
    let ctx = NSGraphicsContext.current!
    ctx.imageInterpolation = .high
    NSColor(calibratedWhite: 0.93, alpha: 1).setFill(); NSRect(x: 0, y: 0, width: W, height: H).fill()

    let rowH: CGFloat = 160
    for k in 0..<4 {
        let yTop = H - CGFloat(k) * rowH
        let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 13, weight: .semibold), .foregroundColor: NSColor(calibratedWhite: 0.15, alpha: 1)]
        (names[k] as NSString).draw(at: NSPoint(x: 24, y: yTop - 26), withAttributes: attrs)

        // 放大图（黑）用于看轮廓
        let big = NSImage(contentsOfFile: outDir + "/" + codes[k] + "_72.png")!
        big.draw(in: NSRect(x: 24, y: yTop - rowH + 20, width: 96, height: 96), from: .zero, operation: .sourceOver, fraction: 1.0)

        // 浅色菜单栏条（深色字）
        let lightBar = NSRect(x: 160, y: yTop - rowH + 92, width: 760, height: 40)
        NSColor(calibratedRed: 0.97, green: 0.97, blue: 0.97, alpha: 1).setFill(); lightBar.fill()
        tinted(outDir + "/" + codes[k] + "_18.png", NSColor(calibratedWhite: 0.12, alpha: 1), 18).draw(in: NSRect(x: 190, y: lightBar.midY - 9, width: 18, height: 18), from: .zero, operation: .sourceOver, fraction: 1.0)
        tinted(outDir + "/" + codes[k] + "_36.png", NSColor(calibratedWhite: 0.12, alpha: 1), 36).draw(in: NSRect(x: 240, y: lightBar.midY - 18, width: 36, height: 36), from: .zero, operation: .sourceOver, fraction: 1.0)
        // 混排参照：几个现有菜单栏图标风格的假字形
        let sample: [NSAttributedString.Key: Any] = [.font: NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .regular), .foregroundColor: NSColor(calibratedWhite: 0.25, alpha: 1)]
        ("04:23  73°C  周六" as NSString).draw(at: NSPoint(x: 320, y: lightBar.midY - 8), withAttributes: sample)

        // 深色菜单栏条（浅色字）
        let darkBar = NSRect(x: 160, y: yTop - rowH + 42, width: 760, height: 40)
        NSColor(calibratedRed: 0.14, green: 0.14, blue: 0.17, alpha: 1).setFill(); darkBar.fill()
        tinted(outDir + "/" + codes[k] + "_18.png", NSColor(calibratedWhite: 0.98, alpha: 1), 18).draw(in: NSRect(x: 190, y: darkBar.midY - 9, width: 18, height: 18), from: .zero, operation: .sourceOver, fraction: 1.0)
        tinted(outDir + "/" + codes[k] + "_36.png", NSColor(calibratedWhite: 0.98, alpha: 1), 36).draw(in: NSRect(x: 240, y: darkBar.midY - 18, width: 36, height: 36), from: .zero, operation: .sourceOver, fraction: 1.0)
        let sample2: [NSAttributedString.Key: Any] = [.font: NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .regular), .foregroundColor: NSColor(calibratedWhite: 0.9, alpha: 1)]
        ("04:23  73°C  周六" as NSString).draw(at: NSPoint(x: 320, y: darkBar.midY - 8), withAttributes: sample2)
    }
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: outDir + "/preview.png"))
}
makePreview()
print("done")
