import AppKit

// 纯矢量菜单栏模板图：圆角矩形外框（描边）+ 三格（左/右空心描边，中间实心），无灰边/阴影/渐变。
// 取定稿 PNG 的构形，比例收紧为内容 22×14pt，避免与其他菜单栏图标并排显得过长；上下/左右内边距均衡。
// 输出：Resources/StatusIcon.svg（给 Xcode 当 Template Image 用）与 Resources/StatusIcon.pdf（本工程矢量用）。

let resDir = "/Users/wangqiang/WorkBuddy/2026-12-18-00-34-00/QuickSwitch/Resources"
let H: CGFloat = 14                 // 整体高度微降，收紧上下内边距
let contentW: CGFloat = 22          // 图形本体宽度（宽高比 1.57:1）
let stroke: CGFloat = 1.0
let outerR: CGFloat = 3.8
let tile: CGFloat = 5.6             // 方格相对高度略增
let tileR: CGFloat = 1.3
let gap: CGFloat = 0.85
let sideInset: CGFloat = (contentW - tile * 3 - gap * 2) / 2   // 左右内边距约 1.75pt，比之前更宽松
let tileTop: CGFloat = (H - tile) / 2                          // 垂直居中
let padX: CGFloat = 3               // 左右各留透明边距，和相邻菜单栏图标拉开距离
let W: CGFloat = contentW + padX * 2
let tileXs: [CGFloat] = [padX + sideInset, padX + sideInset + tile + gap, padX + sideInset + (tile + gap) * 2]

let f = { (v: CGFloat) in String(format: "%.3f", Double(v)) }

// ---------- SVG ----------
var svg = """
<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" width="\(f(W))" height="\(f(H))" viewBox="0 0 \(f(W)) \(f(H))">
  <g fill="none" stroke="#000000" stroke-width="\(f(stroke))">
    <rect x="\(f(padX + stroke/2))" y="\(f(stroke/2))" width="\(f(contentW - stroke))" height="\(f(H - stroke))" rx="\(f(outerR - stroke/2))"/>
    <rect x="\(f(tileXs[0] + stroke/2))" y="\(f(tileTop + stroke/2))" width="\(f(tile - stroke))" height="\(f(tile - stroke))" rx="\(f(tileR - stroke/2))"/>
    <rect x="\(f(tileXs[2] + stroke/2))" y="\(f(tileTop + stroke/2))" width="\(f(tile - stroke))" height="\(f(tile - stroke))" rx="\(f(tileR - stroke/2))"/>
  </g>
  <rect x="\(f(tileXs[1]))" y="\(f(tileTop))" width="\(f(tile))" height="\(f(tile))" rx="\(f(tileR))" fill="#000000"/>
</svg>

"""
try! svg.write(toFile: resDir + "/StatusIcon.svg", atomically: true, encoding: .utf8)

// ---------- PDF（矢量，Cocoa NSImage 自动按需栅格化） ----------
let pdfURL = URL(fileURLWithPath: resDir + "/StatusIcon.pdf") as CFURL
var box = CGRect(x: 0, y: 0, width: W, height: H)
let consumer = CGDataConsumer(url: pdfURL)!
let ctx = CGContext(consumer: consumer, mediaBox: &box, nil)!

func rrPath(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

ctx.beginPDFPage(nil)
ctx.setFillColor(CGColor(gray: 0, alpha: 1))
ctx.setStrokeColor(CGColor(gray: 0, alpha: 1))
ctx.setLineWidth(stroke)
// 胶囊（描边中心线内缩 stroke/2；PDF 原点在左下，y 翻转）
let outer = CGRect(x: padX + stroke/2, y: stroke/2, width: contentW - stroke, height: H - stroke)
ctx.addPath(rrPath(outer, outerR - stroke/2)); ctx.strokePath()
// 左右空心格
for x in [tileXs[0], tileXs[2]] {
    let r = CGRect(x: x + stroke/2, y: tileTop + stroke/2, width: tile - stroke, height: tile - stroke)
    ctx.addPath(rrPath(r, tileR - stroke/2)); ctx.strokePath()
}
// 中间实心格
let mid = CGRect(x: tileXs[1], y: tileTop, width: tile, height: tile)
ctx.addPath(rrPath(mid, tileR)); ctx.fillPath()
ctx.endPDFPage()
ctx.closePDF()

// ---------- 预览 PNG（浅/深菜单栏，供核对） ----------
func png(_ image: NSImage, scale: CGFloat, bg: NSColor, fg: NSColor) -> NSImage {
    let sz = NSSize(width: image.size.width, height: image.size.height)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(sz.width * scale), pixelsHigh: Int(sz.height * scale),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let c = NSGraphicsContext.current!
    c.imageInterpolation = .high
    bg.setFill(); NSRect(origin: .zero, size: NSSize(width: sz.width * scale, height: sz.height * scale)).fill()
    // 把图当模板填色
    let tinted = NSImage(size: sz)
    tinted.lockFocus()
    image.draw(in: NSRect(origin: .zero, size: sz), from: .zero, operation: .sourceOver, fraction: 1.0)
    fg.setFill(); NSRect(origin: .zero, size: sz).fill(using: .sourceAtop)
    tinted.unlockFocus()
    tinted.draw(in: NSRect(origin: .zero, size: NSSize(width: sz.width * scale, height: sz.height * scale)))
    NSGraphicsContext.restoreGraphicsState()
    return NSImage(data: rep.representation(using: .png, properties: [:])!)!
}
let img = NSImage(contentsOfFile: resDir + "/StatusIcon.pdf")!
let pLight = png(img, scale: 4, bg: .white, fg: NSColor(calibratedWhite: 0.12, alpha: 1))
let pDark = png(img, scale: 4, bg: NSColor(calibratedRed: 0.14, green: 0.14, blue: 0.17, alpha: 1), fg: .white)
// 合成对照图：浅色条 + 深色条，含 1x/2x 尺寸示意
let Wp: CGFloat = 260, Hp: CGFloat = 150
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(Wp * 2), pixelsHigh: Int(Hp * 2), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSGraphicsContext.current!.cgContext.scaleBy(x: 2, y: 2)
NSGraphicsContext.current!.imageInterpolation = .high
NSColor(calibratedWhite: 0.92, alpha: 1).setFill(); NSRect(x: 0, y: 0, width: Wp, height: Hp).fill()
let fl: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 12, weight: .semibold), .foregroundColor: NSColor(calibratedWhite: 0.2, alpha: 1)]
("浅色菜单栏 · 1x / 2x / 4x" as NSString).draw(at: NSPoint(x: 16, y: Hp - 24), withAttributes: fl)
NSColor(calibratedRed: 0.97, green: 0.97, blue: 0.97, alpha: 1).setFill(); NSRect(x: 16, y: Hp - 78, width: Wp - 32, height: 46).fill()
pLight.draw(in: NSRect(x: 28, y: Hp - 68, width: W, height: H))          // 实际尺寸（2x 屏 = 2 倍像素）
pLight.draw(in: NSRect(x: 110, y: Hp - 80, width: W * 2, height: H * 2))          // 2 倍放大
("深色菜单栏 · 自动反色" as NSString).draw(at: NSPoint(x: 16, y: 76), withAttributes: fl)
NSColor(calibratedRed: 0.14, green: 0.14, blue: 0.17, alpha: 1).setFill(); NSRect(x: 16, y: 14, width: Wp - 32, height: 54).fill()
pDark.draw(in: NSRect(x: 28, y: 22, width: W, height: H))
pDark.draw(in: NSRect(x: 110, y: 10, width: W * 2, height: H * 2))
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "/Users/wangqiang/WorkBuddy/2026-12-18-00-34-00/QuickSwitch/logo/icons/final/preview.png"))
print("W=\(W) H=\(H) stroke=\(stroke)")
