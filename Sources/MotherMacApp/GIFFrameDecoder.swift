import AppKit
import ImageIO
import UniformTypeIdentifiers

struct GIFFrameSequence {
    let frames: [NSImage]
}

enum GIFFrameDecoder {
    static func loadFrames(from url: URL) throws -> GIFFrameSequence {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            throw NSError(domain: "MotherMacApp", code: 1, userInfo: [NSLocalizedDescriptionKey: "GIF를 열 수 없어요."])
        }
        let count = CGImageSourceGetCount(source)
        let frames = (0..<count).compactMap { index -> NSImage? in
            guard let image = CGImageSourceCreateImageAtIndex(source, index, nil) else { return nil }
            return NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height))
        }
        guard !frames.isEmpty else {
            throw NSError(domain: "MotherMacApp", code: 2, userInfo: [NSLocalizedDescriptionKey: "GIF 프레임을 읽지 못했어요."])
        }
        return GIFFrameSequence(frames: frames)
    }
}
