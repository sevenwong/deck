import AppKit

let S: CGFloat = 18
let outDir = "/Users/wangqiang/WorkBuddy/2026-12-18-00-34-00/QuickSwitch/logo/icons/statusbar"
try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

func rr(_ r: NSRect, _ rad: CGFloat) -> NSBezierPath { NSBezierPath(roundedRect: r, xRadius: rad, yRadius: rad) }
func black(_ a: CGFloat = 1) -> NSColor { NSColor(calibratedWhite: 0, alpha: a) }
func white(_ a: CGFloat = 1) -> NSColor { NSColor(calibratedWhite: 1, alpha: a) }

/// kind 0 = A 实心胶囊挖三格；1 = B 描边胶囊三格；2 = C 扇形三卡
func drawK(_ kind: Int) {
    switch kind {
    case 0:
        black().setFill()
        rr(NSRect(x: 0.6, y: 4.0, width: 16.8, height: 10.0), 5.0).fill()
        let ctx = NSGraphicsContext.current!.cgContext
        ctx.saveGState()
        ctx.setBlendMode(.clear)
        for cx in [4.7, 9.0, 13.3] as [CGFloat] {
            rr(NSRect(x: cx - 1.45, y: 7.45, width: 2.9, height: 3.1), 0.8).fill()
        }
        ctx.restoreGState()
    case 1:
        black().setStroke()
        let pill = rr(NSRect(x: 1.2, y: 4.6, width: 15.6, height: 8.8), 4.4)
        pill.lineWidth = 1.5
        pill.stroke()
        black().setFill()
        for cx in [5.0, 9.0, 13.0] as [CGFloat] {
            rr(NSRect(x: cx - 1.25, y: 7.75, width: 2.5, height: 2.5), 0.7).fill()
        }
    default:
        let ctx = NSGraphicsContext.current!.cgContext
        let tiles: [(CGFloat, CGFloat, CGFloat)] = [(4.7, 8.8, -14), (9.0, 9.6, 0), (13.3, 8.8, 14)]
        for (x, y, deg) in tiles {
            ctx.saveGState()
            ctx.translateBy(x: x, y: y)
            ctx.rotate(by: deg * .pi / 180)
            black().setFill()
            rr(NSRect(x: -2.35, y: -2.35, width: 4.7, height: 4.7), 1.2).fill()
            ctx.restoreGState()
        }
    }
}

func render(_ pt: CGFloat, _ kind: Int) -> NSBitmapImageRep {
    let px = Int(pt * 2)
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

let names = ["A 实心胶囊挖三格", "B 描边胶囊三格", "C 扇形三卡"]
for k in 0..<3 {
    let name = ["sb_A", "sb_B", "sb_C"][k]
    for (pt, suffix) in [(9.0, "_18.png"), (18.0, "_36.png"), (36.0, "_72.png")] {
        try! render(pt, k).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: outDir + "/" + name + suffix))
    }
}

// ---------- 预览：浅色/深色菜单栏背景 + 放大图 ----------
func makePreview() {
    let W: CGFloat = 1060, H: CGFloat = 560
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current?.imageInterpolation = .high
    NSColor(calibratedRed: 0.93, green: 0.93, blue: 0.95, alpha: 1).setFill()
    NSRect(x: 0, y: 0, width: W, height: H).fill()

    let rowH: CGFloat = 172
    for (k, title) in names.enumerated() {
        let top = H - CGFloat(k) * rowH
        // 标签
        let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 16, weight: .semibold), .foregroundColor: NSColor(calibratedWhite: 0.2, alpha: 1)]
        (title as NSString).draw(at: NSPoint(x: 24, y: top - 32), withAttributes: attrs)

        let big = NSImage(contentsOfFile: outDir + "/" + ["sb_A", "sb_B", "sb_C"][k] + "_72.png")!
        big.draw(in: NSRect(x: 24, y: top - rowH + 30, width: 110, height: 110), from: .zero, operation: .sourceOver, fraction: 1.0)

        // 浅色菜单栏条
        let lightBar = NSRect(x: 170, y: top - rowH + 96, width: 400, height: 44)
        NSColor(calibratedRed: 0.97, green: 0.97, blue: 0.97, alpha: 1).setFill(); lightBar.fill()
        NSImage(contentsOfFile: outDir + "/" + ["sb_A", "sb_B", "sb_C"][k] + "_36.png")!.draw(in: NSRect(x: 190, y: lightBar.minY + 4, width: 36, height: 36), from: .zero, operation: .sourceOver, fraction: 1.0)
        NSImage(contentsOfFile: outDir + "/" + ["sb_A", "sb_B", "sb_C"][k] + "_18.png")!.draw(in: NSRect(x: 250, y: lightBar.midY - 9, width: 18, height: 18), from: .zero, operation: .sourceOver, fraction: 1.0)
        // 深色菜单栏条（白色渲染，模拟模板模式）
        let darkBar = NSRect(x: 170, y: top - rowH + 40, width: 400, height: 44)
        NSColor(calibratedRed: 0.16, green: 0.16, blue: 0.19, alpha: 1).setFill(); darkBar.fill()
        for (nm, rect) in [("_36.png", NSRect(x: 190, y: darkBar.minY + 4, width: 36, height: 36)), ("_18.png", NSRect(x: 250, y: darkBar.midY - 9, width: 18, height: 18))] {
            // 用 CIFilter 变色太绕：直接读图按 alpha 重绘成白色
            let img = NSImage(contentsOfFile: outDir + "/" + ["sb_A", "sb_B", "sb_C"][k] + nm)!
            let t = NSImage(size: img.size)
            t.lockFocus()
            img.draw(in: NSRect(origin: .zero, size: img.size), from: .zero, operation: .sourceOver, fraction: 1.0)
            NSColor(calibratedWhite: 1, alpha: 1).setFill()
            NSRect(origin: .zero, size: img.size).fill(using: .sourceAtop)
            t.unlockFocus()
            t.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1.0)
        }
    }
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: outDir + "/preview_statusbar.png"))
}
makePreview()
print("statusbar icons generated")
