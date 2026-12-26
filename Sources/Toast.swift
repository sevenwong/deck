import AppKit
import QuartzCore

/// 胶囊 Toast：纯 AppKit NSPanel + 透明 18pt 阴影留白 + CALayer 圆角阴影胶囊。
/// 无系统窗口直角边框残影；淡入 0.12s、停留 1.35s、淡出 0.22s。
final class DeckToast {
    static let shared = DeckToast()

    private static let pad: CGFloat = 18
    private let panel: NSPanel
    private let container: NSView
    private let capsule = CALayer()
    private let label = CATextLayer()
    private var hideTimer: Timer?

    private init() {
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 260, height: 72),
                        styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .screenSaver
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.ignoresMouseEvents = true

        container = NSView(frame: panel.contentRect(forFrameRect: panel.frame))
        container.wantsLayer = true
        container.layer?.backgroundColor = NSColor.clear.cgColor
        panel.contentView = container

        capsule.cornerRadius = 17
        capsule.backgroundColor = NSColor(calibratedWhite: 0.11, alpha: 0.94).cgColor
        capsule.shadowColor = NSColor.black.cgColor
        capsule.shadowOpacity = 0.24
        capsule.shadowRadius = 10
        capsule.shadowOffset = NSSize(width: 0, height: -3)
        container.layer?.addSublayer(capsule)

        label.alignmentMode = .center
        label.fontSize = 13
        label.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        label.foregroundColor = NSColor.white.cgColor
        label.contentsScale = NSScreen.main?.backingScaleFactor ?? 2
        capsule.addSublayer(label)
    }

    func show(_ text: String) {
        hideTimer?.invalidate()
        hideTimer = nil

        let font = NSFont.systemFont(ofSize: 13, weight: .medium)
        let textW = (text as NSString).size(withAttributes: [.font: font]).width
        let capW = max(140, ceil(textW) + 44)
        let capH: CGFloat = 34
        let total = NSSize(width: capW + Self.pad * 2, height: capH + Self.pad * 2)

        container.frame = NSRect(origin: .zero, size: total)
        panel.setContentSize(total)
        capsule.frame = NSRect(x: Self.pad, y: Self.pad, width: capW, height: capH)
        capsule.cornerRadius = capH / 2
        label.frame = capsule.bounds

        let screen = NSScreen.main ?? NSScreen.screens.first
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        panel.setFrameOrigin(NSPoint(x: visible.midX - total.width / 2,
                                     y: visible.maxY - total.height - 28))

        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        label.string = NSAttributedString(string: text, attributes: [
            .font: font,
            .foregroundColor: NSColor.white,
            .paragraphStyle: paragraph
        ])

        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.12
            panel.animator().alphaValue = 1
        }
        hideTimer = Timer.scheduledTimer(withTimeInterval: 0.12 + 1.35, repeats: false) { [weak self] _ in
            self?.dismiss()
        }
    }

    private func dismiss() {
        hideTimer?.invalidate()
        hideTimer = nil
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.22
            panel.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            self?.panel.orderOut(nil)
        })
    }
}
