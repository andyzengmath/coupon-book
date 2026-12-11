import AppKit
import CouponBookCore
import CryptoKit
import Foundation
import ImageIO
import Observation
import UniformTypeIdentifiers

/// Card face images: official card art downloaded once into `Cache/`, and pictures the user imported into
/// `Custom/`. Both folders sit next to the data file, so copying that folder keeps the faces too.
@MainActor
@Observable
final class CardArtStore {
    private(set) var images: [CardArtSource: NSImage] = [:]
    @ObservationIgnored private var loading: Set<CardArtSource> = []
    /// Sources that failed this launch (offline, moved image…); retried on the next launch.
    @ObservationIgnored private var failed: Set<CardArtSource> = []

    let directory: URL
    var cacheDirectory: URL { directory.appendingPathComponent("Cache", isDirectory: true) }
    var customDirectory: URL { directory.appendingPathComponent("Custom", isDirectory: true) }

    init(directory: URL) {
        self.directory = directory
    }

    func image(for source: CardArtSource?) -> NSImage? {
        guard let source else { return nil }
        return images[source]
    }

    func load(_ source: CardArtSource?) async {
        guard let source, images[source] == nil, !failed.contains(source), !loading.contains(source) else { return }
        loading.insert(source)
        let cacheDirectory = cacheDirectory
        let customDirectory = customDirectory
        let art = await Task.detached(priority: .utility) {
            await CardArtStore.fetch(source, cacheDirectory: cacheDirectory, customDirectory: customDirectory)
        }.value
        loading.remove(source)
        if let art {
            images[source] = NSImage(cgImage: art.image, size: NSSize(width: art.image.width, height: art.image.height))
        } else {
            failed.insert(source)
        }
    }

    /// Copies a picture into `Custom/` (downscaled, EXIF orientation applied) and returns its file name.
    func importCustomImage(from url: URL) throws -> String {
        let data = try Data(contentsOf: url)
        guard let image = Self.decode(data, maxPixelSize: Self.storedPixelSize) else { throw CardArtError.unreadableImage }
        try FileManager.default.createDirectory(at: customDirectory, withIntermediateDirectories: true)
        let name = "\(Self.customPrefix)\(UUID().uuidString).png"
        let destinationURL = customDirectory.appendingPathComponent(name)
        guard let destination = CGImageDestinationCreateWithURL(destinationURL as CFURL, UTType.png.identifier as CFString, 1, nil)
        else { throw CardArtError.cannotSave }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw CardArtError.cannotSave }
        return name
    }

    /// Deletes imported pictures no card uses any more. Run only after a normal load, so a damaged data
    /// file can't make every picture look unused.
    func removeUnusedCustomImages(keeping used: Set<String>) {
        let fm = FileManager.default
        guard let names = try? fm.contentsOfDirectory(atPath: customDirectory.path) else { return }
        for name in names where name.hasPrefix(Self.customPrefix) && !used.contains(name) {
            try? fm.removeItem(at: customDirectory.appendingPathComponent(name))
        }
    }

    /// Forgets downloaded card art so it is fetched again.
    func clearDownloads() {
        try? FileManager.default.removeItem(at: cacheDirectory)
        images = images.filter { if case .customFile = $0.key { true } else { false } }
        failed.removeAll()
    }

    // MARK: - Loading (off the main actor)

    private nonisolated static let customPrefix = "custom-"
    /// Large enough for the biggest face (≈300 pt) on a Retina screen.
    private nonisolated static let displayPixelSize = 720
    private nonisolated static let storedPixelSize = 1600
    private nonisolated static let userAgent =
        "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"

    private struct DecodedArt: @unchecked Sendable {
        // CGImage is immutable, so handing it across actors is safe.
        let image: CGImage
    }

    private nonisolated static func fetch(_ source: CardArtSource, cacheDirectory: URL, customDirectory: URL) async -> DecodedArt? {
        switch source {
        case .customFile(let name):
            guard let data = try? Data(contentsOf: customDirectory.appendingPathComponent(name)) else { return nil }
            return prepare(data)
        case .remote(let url):
            let cacheFile = cacheDirectory.appendingPathComponent(cacheName(for: url))
            if let data = try? Data(contentsOf: cacheFile), let art = prepare(data) { return art }
            var request = URLRequest(url: url, timeoutInterval: 30)
            request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
            request.setValue("image/png,image/jpeg,image/webp,image/*;q=0.8,*/*;q=0.5", forHTTPHeaderField: "Accept")
            guard let (data, response) = try? await URLSession.shared.data(for: request),
                  let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
                  let art = prepare(data)
            else { return nil }
            try? FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
            try? data.write(to: cacheFile, options: .atomic)
            return art
        }
    }

    private nonisolated static func cacheName(for url: URL) -> String {
        let digest = SHA256.hash(data: Data(url.absoluteString.utf8))
        let hex = digest.prefix(10).map { String(format: "%02x", $0) }.joined()
        let ext = url.pathExtension.lowercased()
        return ["png", "jpg", "jpeg", "webp", "gif", "avif", "heic"].contains(ext) ? "\(hex).\(ext)" : "\(hex).img"
    }

    /// Decodes, trims transparent margins and turns portrait designs on their side, so every face fills
    /// the same landscape frame.
    private nonisolated static func prepare(_ data: Data) -> DecodedArt? {
        guard let image = decode(data, maxPixelSize: displayPixelSize) else { return nil }
        return DecodedArt(image: landscape(trimmed(image)))
    }

    private nonisolated static func decode(_ data: Data, maxPixelSize: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil), CGImageSourceGetCount(source) > 0 else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    private nonisolated static func trimmed(_ image: CGImage) -> CGImage {
        switch image.alphaInfo {
        case .none, .noneSkipFirst, .noneSkipLast: return image
        default: break
        }
        let width = image.width, height = image.height
        guard width > 0, height > 0,
              let context = CGContext(
                  data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              )
        else { return image }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let pixels = context.data?.assumingMemoryBound(to: UInt8.self) else { return image }

        // Row 0 of the bitmap is the top of the image, matching `cropping(to:)`.
        var minX = width, minY = height, maxX = -1, maxY = -1
        for y in 0..<height {
            let row = pixels + y * width * 4
            for x in 0..<width where row[x * 4 + 3] > 12 {
                if x < minX { minX = x }
                if x > maxX { maxX = x }
                if y < minY { minY = y }
                if y > maxY { maxY = y }
            }
        }
        guard maxX >= minX, maxY >= minY else { return image }
        let box = CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
        guard box.width >= CGFloat(width) * 0.2, box.height >= CGFloat(height) * 0.2,
              box.width < CGFloat(width) - 2 || box.height < CGFloat(height) - 2
        else { return image }
        return image.cropping(to: box) ?? image
    }

    private nonisolated static func landscape(_ image: CGImage) -> CGImage {
        let width = image.width, height = image.height
        guard Double(height) > Double(width) * 1.1,
              let context = CGContext(
                  data: nil, width: height, height: width, bitsPerComponent: 8, bytesPerRow: 0,
                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              )
        else { return image }
        // Quarter turn counter-clockwise: the card's top edge ends up on the left.
        context.translateBy(x: CGFloat(height), y: 0)
        context.rotate(by: .pi / 2)
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage() ?? image
    }
}

enum CardArtError: LocalizedError {
    case unreadableImage
    case cannotSave

    var errorDescription: String? {
        switch self {
        case .unreadableImage: "无法识别这张图片。"
        case .cannotSave: "无法保存图片。"
        }
    }
}
