import SwiftUI
import AppKit

/// Centralized scalable icon loader.
/// Looks up custom icons in `Taskly.app/Contents/Resources/Icons/<folder>/<name>.(pdf|png|svg)`
/// and falls back cleanly to an SF Symbol if no custom file is provided yet.
public final class IconRegistry {
    public static let shared = IconRegistry()

    private let cache = NSCache<NSString, NSImage>()

    private init() {
        cache.countLimit = 64
    }

    public func customImage(path: String, isTemplate: Bool = true) -> NSImage? {
        let cacheKey = "\(path)|\(isTemplate)" as NSString
        if let cached = cache.object(forKey: cacheKey) {
            return cached
        }

        var candidateRoots: [URL] = []
        if let bundleRoot = Bundle.main.resourceURL?.appendingPathComponent("Icons", isDirectory: true) {
            candidateRoots.append(bundleRoot)
        }
        candidateRoots.append(
            URL(fileURLWithPath: FileManager.default.currentDirectoryPath, isDirectory: true)
                .appendingPathComponent("Icons", isDirectory: true)
        )

        let extensions = ["pdf", "png", "svg"]
        for iconsRoot in candidateRoots {
            for ext in extensions {
                let fileURL = iconsRoot.appendingPathComponent("\(path).\(ext)")
                if FileManager.default.fileExists(atPath: fileURL.path),
                   let img = NSImage(contentsOf: fileURL) {
                    img.isTemplate = isTemplate
                    cache.setObject(img, forKey: cacheKey)
                    return img
                }
            }
        }
        return nil
    }
}

public struct TasklyIcon: View {
    public let path: String
    public let fallbackSystemName: String
    public let size: CGFloat
    public let weight: Font.Weight
    public let isTemplate: Bool
    public let preserveIntrinsicSize: Bool

    public init(
        _ path: String,
        fallback: String,
        size: CGFloat = 14,
        weight: Font.Weight = .medium,
        isTemplate: Bool = true,
        preserveIntrinsicSize: Bool = false
    ) {
        self.path = path
        self.fallbackSystemName = fallback
        self.size = size
        self.weight = weight
        self.isTemplate = isTemplate
        self.preserveIntrinsicSize = preserveIntrinsicSize
    }

    public var body: some View {
        if let nsImage = IconRegistry.shared.customImage(path: path, isTemplate: isTemplate) {
            if preserveIntrinsicSize, nsImage.size.width > 0, nsImage.size.height > 0 {
                Image(nsImage: nsImage)
                    .renderingMode(isTemplate ? .template : .original)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: nsImage.size.width, height: nsImage.size.height)
                    .frame(width: size, height: size, alignment: .center)
            } else {
                Image(nsImage: nsImage)
                    .renderingMode(isTemplate ? .template : .original)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: size, height: size)
            }
        } else {
            Image(systemName: fallbackSystemName)
                .font(.system(size: size, weight: weight))
        }
    }
}
