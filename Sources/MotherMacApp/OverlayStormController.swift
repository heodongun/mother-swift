import AppKit

@MainActor
final class OverlayStormController {
    private var windows: [NSWindow] = []
    private var imageViews: [NSImageView] = []
    private var timer: Timer?
    private var frames: [NSImage] = []
    private var frameIndex = 0

    func showOverlayStorm() throws {
        if windows.isEmpty {
            let url = Bundle.module.url(forResource: "punishment-overlay", withExtension: "gif")!
            frames = try GIFFrameDecoder.loadFrames(from: url).frames
            buildWindows()
        }
        windows.forEach { $0.orderFrontRegardless() }
        startAnimating()
    }

    func hideOverlayStorm() {
        timer?.invalidate()
        timer = nil
        windows.forEach { $0.orderOut(nil) }
    }

    private func buildWindows() {
        guard let screen = NSScreen.main else { return }
        let frame = screen.visibleFrame
        let columns = 5
        let rows = 4
        let width = min(240.0, frame.width / CGFloat(columns) - 18)
        let height = min(240.0, frame.height / CGFloat(rows) - 18)
        let xGap = max(8.0, (frame.width - CGFloat(columns) * width) / CGFloat(columns + 1))
        let yGap = max(8.0, (frame.height - CGFloat(rows) * height) / CGFloat(rows + 1))

        for row in 0..<rows {
            for col in 0..<columns {
                let origin = NSPoint(
                    x: frame.minX + xGap + CGFloat(col) * (width + xGap),
                    y: frame.maxY - CGFloat(row + 1) * (height + yGap)
                )
                let window = NSWindow(
                    contentRect: NSRect(origin: origin, size: NSSize(width: width, height: height)),
                    styleMask: .borderless,
                    backing: .buffered,
                    defer: false
                )
                window.isOpaque = false
                window.backgroundColor = .clear
                window.hasShadow = false
                window.level = .floating
                window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
                let imageView = NSImageView(frame: window.contentView!.bounds)
                imageView.imageScaling = .scaleAxesIndependently
                imageView.animates = false
                imageView.autoresizingMask = [.width, .height]
                window.contentView?.addSubview(imageView)
                windows.append(window)
                imageViews.append(imageView)
            }
        }
        applyFrame()
    }

    private func startAnimating() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.04, repeats: true) { [weak self] _ in
            _Concurrency.Task { @MainActor in
                self?.advanceFrame()
            }
        }
    }

    private func advanceFrame() {
        guard !frames.isEmpty else { return }
        frameIndex = (frameIndex + 1) % frames.count
        applyFrame()
    }

    private func applyFrame() {
        guard !frames.isEmpty else { return }
        imageViews.forEach { $0.image = frames[frameIndex] }
    }
}
