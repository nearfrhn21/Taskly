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

        guard let iconsRoot = Bundle.main.resourceURL?.appendingPathComponent("Icons", isDirectory: true) else {
            return nil
        }

        let extensions = ["pdf", "png", "svg"]
        for ext in extensions {
            let fileURL = iconsRoot.appendingPathComponent("\(path).\(ext)")
            if FileManager.default.fileExists(atPath: fileURL.path),
               let img = NSImage(contentsOf: fileURL) {
                img.isTemplate = isTemplate
                cache.setObject(img, forKey: cacheKey)
                return img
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

    public init(
        _ path: String,
        fallback: String,
        size: CGFloat = 14,
        weight: Font.Weight = .medium,
        isTemplate: Bool = true
    ) {
        self.path = path
        self.fallbackSystemName = fallback
        self.size = size
        self.weight = weight
        self.isTemplate = isTemplate
    }

    public var body: some View {
        if let nsImage = IconRegistry.shared.customImage(path: path, isTemplate: isTemplate) {
            Image(nsImage: nsImage)
                .renderingMode(isTemplate ? .template : .original)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: size, height: size)
        } else {
            Image(systemName: fallbackSystemName)
                .font(.system(size: size, weight: weight))
        }
    }
}
