import AppKit

let outDir = "/Users/wangqiang/WorkBuddy/2026-12-18-00-34-00/QuickSwitch/logo/icons/deck"
let newIcon = outDir + "/deck_A_cream_1024.png"
let oldIcon = outDir + "/../bg_cream_1024.png"

func c(_ hex: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(calibratedRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}
func rr(_ r: NSRect, _ rad: CGFloat) -> NSBezierPath { NSBezierPath(roundedRect: r, xRadius: rad, yRadius: rad) }
func drawLeft(_ str: String, at pt: NSPoint, font: NSFont, color: NSColor) {
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
    (str as NSString).draw(at: pt, withAttributes: attrs)
}
func icon(_ path: String, in rect: NSRect, shadow: Bool = false) {
    guard let img = NSImage(contentsOfFile: path) else { print("missing \(path)"); return }
    if shadow {
        let ctx = NSGraphicsContext.current!.cgContext
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 6, color: c(0x000000, 0.35).cgColor)
        img.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1.0)
        ctx.restoreGState()
    } else {
        img.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1.0)
    }
}
func grad(_ r: NSRect, _ colors: [UInt32], angle: CGFloat) {
    let cols = colors.map { c($0) }
    NSGraphicsContext.saveGraphicsState()
    NSBezierPath(rect: r).addClip()
    NSGradient(colors: cols)?.draw(in: r, angle: angle)
    NSGraphicsContext.restoreGraphicsState()
}

let W: CGFloat = 1400
let H: CGFloat = 1010
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSGraphicsContext.current?.imageInterpolation = .high
let ctx = NSGraphicsContext.current!.cgContext

// 坐标原点在左下。自下而上分区：dark dock 0..280 / light dock 280..560 / hero 560..1010
// ===== 顶部 hero =====
let hero = NSRect(x: 0, y: 560, width: W, height: 450)
grad(hero, [0xFAFAFC, 0xE9ECF1], angle: -90)

icon(newIcon, in: NSRect(x: 70, y: 560 + 88, width: 290, height: 290))
drawLeft("Deck", at: NSPoint(x: 420, y: 560 + 318), font: .systemFont(ofSize: 74, weight: .bold), color: c(0x14161C))
drawLeft("A · cream · 自绘几何卡片（无 Apple 图标）", at: NSPoint(x: 424, y: 560 + 278),
         font: .systemFont(ofSize: 24, weight: .medium), color: c(0x5A6170))

// 新旧对比
drawLeft("旧（上架风险）", at: NSPoint(x: 424, y: 560 + 172), font: .systemFont(ofSize: 19, weight: .medium), color: c(0x7A8291))
icon(oldIcon, in: NSRect(x: 424, y: 560 + 84, width: 84, height: 84))
drawLeft("→", at: NSPoint(x: 526, y: 560 + 108), font: .systemFont(ofSize: 38, weight: .regular), color: c(0x8A92A0))
drawLeft("新", at: NSPoint(x: 590, y: 560 + 172), font: .systemFont(ofSize: 19, weight: .medium), color: c(0x7A8291))
icon(newIcon, in: NSRect(x: 590, y: 560 + 84, width: 84, height: 84))

// 小尺寸
let sizes: [(CGFloat, String)] = [(64, "64"), (32, "32"), (16, "16")]
var sx: CGFloat = 760
for (s, name) in sizes {
    let y: CGFloat = 560 + 122 - (s - 16) / 2
    icon(outDir + "/deck_A_cream_\(Int(s)).png", in: NSRect(x: sx, y: y, width: s, height: s))
    drawLeft(name, at: NSPoint(x: sx, y: 560 + 86), font: .systemFont(ofSize: 17), color: c(0x8A92A0))
    sx += s + 46
}

// ===== Dock 模拟 =====
let apps: [String] = [
    "/System/Library/CoreServices/Finder.app/Contents/Resources/Finder.icns",
    "/Applications/Safari.app/Contents/Resources/AppIcon.icns",
    "/System/Applications/Messages.app/Contents/Resources/AppIcon.icns",
    "/System/Applications/Maps.app/Contents/Resources/AppIcon.icns",
    "/System/Applications/Notes.app/Contents/Resources/AppIcon.icns",
    "/System/Applications/Music.app/Contents/Resources/AppIcon.icns",
    "/System/Applications/App Store.app/Contents/Resources/AppIcon.icns",
    "/Applications/Google Chrome.app/Contents/Resources/app.icns",
    newIcon
]
func dockStrip(_ y0: CGFloat, _ colors: [UInt32], dark: Bool, label: String) {
    grad(NSRect(x: 0, y: y0, width: W, height: 280), colors, angle: -60)
    let sz: CGFloat = 76, gap: CGFloat = 16, pad: CGFloat = 22
    let barW = CGFloat(apps.count) * sz + CGFloat(apps.count - 1) * gap + pad * 2
    let barH: CGFloat = 112
    let bar = NSRect(x: (W - barW) / 2, y: y0 + 70, width: barW, height: barH)
    let barP = rr(bar, 30)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 18, color: c(0x000000, dark ? 0.45 : 0.22).cgColor)
    c(dark ? 0xFFFFFF : 0xFFFFFF, dark ? 0.14 : 0.55).setFill(); barP.fill()
    ctx.restoreGState()
    c(0xFFFFFF, dark ? 0.18 : 0.85).setStroke(); barP.lineWidth = 1.5; barP.stroke()

    for (i, p) in apps.enumerated() {
        let x = bar.minX + pad + CGFloat(i) * (sz + gap)
        let r = NSRect(x: x, y: bar.midY - sz / 2, width: sz, height: sz)
        icon(p, in: r, shadow: false)
        if i == apps.count - 1 {
            // 新图标下方加一个“运行中”指示点，并标注
            NSBezierPath(ovalIn: NSRect(x: r.midX - 3, y: bar.minY + 5, width: 6, height: 6)).fill()
            drawLeft("Deck", at: NSPoint(x: r.midX - 17, y: bar.minY - 26),
                     font: .systemFont(ofSize: 15, weight: .medium), color: dark ? c(0xFFFFFF, 0.85) : c(0x30353F, 0.8))
        }
    }
    drawLeft(label, at: NSPoint(x: 40, y: y0 + 24), font: .systemFont(ofSize: 17, weight: .medium),
             color: dark ? c(0xFFFFFF, 0.65) : c(0x30353F, 0.65))
}
dockStrip(280, [0xDCE6F2, 0xB9CBE0, 0x8FA9C6], dark: false, label: "浅色壁纸 · Dock @76pt")
dockStrip(0, [0x22304A, 0x121A2B, 0x090D16], dark: true, label: "深色壁纸 · Dock @76pt")

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: outDir + "/preview_dock.png"))
print("saved preview_dock.png")
