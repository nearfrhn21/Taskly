import Foundation
import AppKit
import SwiftUI
import UniformTypeIdentifiers
import LinkPresentation

public final class MoodboardManager: ObservableObject {
    public static let shared = MoodboardManager()

    @Published public var items: [MoodboardItem] = []
    @Published public var loadingItemIDs: Set<UUID> = []
    @Published public var isExternalDragActive: Bool = false
    @Published public var isExternalDropHovered: Bool = false
    @Published public var statusToast: String?

    private let imageCache = NSCache<NSString, NSImage>()
    private var toastWorkItem: DispatchWorkItem?

    /// Ephemeral, cookie-less, cache-less session for optional public link preview fetching
    private lazy var ephemeralSession: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.httpShouldSetCookies = false
        config.httpCookieAcceptPolicy = .never
        config.urlCache = nil
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.timeoutIntervalForRequest = 7.0
        config.timeoutIntervalForResource = 10.0
        return URLSession(configuration: config)
    }()

    private init() {
        imageCache.countLimit = 40
        self.items = StorageManager.shared.loadMoodboardItems()
    }

    public func image(for item: MoodboardItem) -> NSImage? {
        guard let filename = item.imageFilename else { return nil }
        let key = filename as NSString
        if let cached = imageCache.object(forKey: key) {
            return cached
        }
        let url = StorageManager.shared.moodboardImageURL(filename: filename)
        if let img = NSImage(contentsOf: url) {
            imageCache.setObject(img, forKey: key)
            return img
        }
        return nil
    }

    private func saveImageToDisk(_ image: NSImage, maxDimension: CGFloat = 800) -> (filename: String, aspectRatio: Double)? {
        let resized = resizeImageIfNeeded(image, maxDimension: maxDimension)
        var jpegData: Data?

        if let cgImage = resized.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            let rep = NSBitmapImageRep(cgImage: cgImage)
            jpegData = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.85])
        }
        if jpegData == nil,
           let tiff = resized.tiffRepresentation,
           let bitmap = NSBitmapImageRep(data: tiff) {
            jpegData = bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.85])
        }
        guard let data = jpegData else { return nil }

        let filename = "\(UUID().uuidString).jpg"
        let destURL = StorageManager.shared.moodboardImageURL(filename: filename)
        do {
            try data.write(to: destURL, options: .atomic)
            try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: destURL.path)
            let size = resized.size
            let ratio = size.height > 0 ? Double(size.width / size.height) : 1.0
            let clampedRatio = max(0.55, min(2.0, ratio))
            imageCache.setObject(resized, forKey: filename as NSString)
            return (filename, clampedRatio)
        } catch {
            return nil
        }
    }

    @discardableResult
    public func addImage(_ image: NSImage) -> Bool {
        guard let saved = saveImageToDisk(image, maxDimension: 800) else { return false }
        let item = MoodboardItem(kind: .image, imageFilename: saved.filename, aspectRatio: saved.aspectRatio)
        DispatchQueue.main.async {
            self.items.append(item)
            self.save()
            self.showToast("Image added")
        }
        return true
    }

    @discardableResult
    public func addImageFromFileURL(_ url: URL) -> Bool {
        if let img = NSImage(contentsOf: url) {
            return addImage(img)
        }
        return false
    }

    public func addColor(hex: String) {
        var normalized = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if !normalized.hasPrefix("#") {
            normalized = "#\(normalized)"
        }
        guard Color(hex: normalized) != nil else { return }

        let item = MoodboardItem(kind: .color, hexColor: normalized, aspectRatio: 1.0)
        DispatchQueue.main.async {
            self.items.append(item)
            self.save()
            self.showToast("Color \(normalized) added")
        }
    }

    public func addLink(urlString: String, title: String? = nil) {
        var cleaned = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        if !cleaned.lowercased().hasPrefix("http://") && !cleaned.lowercased().hasPrefix("https://") {
            cleaned = "https://\(cleaned)"
        }
        guard let url = URL(string: cleaned) else { return }

        let item = MoodboardItem(kind: .link, urlString: cleaned, title: title, aspectRatio: 1.55)
        DispatchQueue.main.async {
            self.items.append(item)
            self.loadingItemIDs.insert(item.id)
            self.save()
            self.showToast("Link added")
            self.fetchLinkThumbnail(for: item.id, url: url)
        }
    }

    // MARK: - Local .txt File Items
    @discardableResult
    public func addText(_ rawText: String, preferredTitle: String? = nil) -> Bool {
        let trimmedCheck = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedCheck.isEmpty, let data = rawText.data(using: .utf8) else { return false }

        let filename = "\(UUID().uuidString).txt"
        let destURL = StorageManager.shared.moodboardImageURL(filename: filename)
        do {
            try data.write(to: destURL, options: .atomic)
            try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: destURL.path)

            let shortTitle = preferredTitle?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
                ? preferredTitle!.trimmingCharacters(in: .whitespacesAndNewlines)
                : deriveShortTextTitle(from: trimmedCheck)

            let item = MoodboardItem(kind: .text, textFilename: filename, title: shortTitle, aspectRatio: 1.4)
            DispatchQueue.main.async {
                self.items.append(item)
                self.save()
                self.showToast("Saved as .txt")
            }
            return true
        } catch {
            return false
        }
    }

    @discardableResult
    public func addTextFromFileURL(_ url: URL) -> Bool {
        guard let content = try? String(contentsOf: url, encoding: .utf8) else { return false }
        let baseName = url.deletingPathExtension().lastPathComponent
        return addText(content, preferredTitle: baseName)
    }

    public func readTextContent(for item: MoodboardItem) -> String? {
        guard let filename = item.textFilename else { return nil }
        let url = StorageManager.shared.moodboardImageURL(filename: filename)
        return try? String(contentsOf: url, encoding: .utf8)
    }

    public func revealInFinder(_ item: MoodboardItem) {
        if let filename = item.textFilename ?? item.imageFilename {
            let url = StorageManager.shared.moodboardImageURL(filename: filename)
            if FileManager.default.fileExists(atPath: url.path) {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
        }
    }

    private func deriveShortTextTitle(from text: String) -> String {
        let firstLine = text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first(where: { !$0.isEmpty }) ?? text
        let words = firstLine.split(whereSeparator: { $0.isWhitespace })
        let joined = words.prefix(4).joined(separator: " ")
        if joined.count > 22 {
            return String(joined.prefix(21)) + "…"
        }
        return joined.isEmpty ? "Snippet" : joined
    }

    // MARK: - Website Thumbnail Fetcher (Ephemeral, SSRF-Safe, Offline-Graceful)
    private func isSafePublicWebURL(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased(), scheme == "https" || scheme == "http",
              let host = url.host?.lowercased(), !host.isEmpty else {
            return false
        }
        // Block loopback, link-local, mDNS, and RFC1918 private network addresses
        if host == "localhost" || host == "::1" || host == "0.0.0.0" || host.hasSuffix(".local") || host.hasSuffix(".internal") {
            return false
        }
        if host.hasPrefix("127.") || host.hasPrefix("10.") || host.hasPrefix("192.168.") || host.hasPrefix("169.254.") {
            return false
        }
        if host.hasPrefix("172.") {
            let parts = host.split(separator: ".")
            if parts.count >= 2, let second = Int(parts[1]), (16...31).contains(second) {
                return false
            }
        }
        return true
    }

    private func fetchLinkThumbnail(for itemID: UUID, url: URL) {
        guard isSafePublicWebURL(url) else {
            finishLoading(itemID)
            return
        }

        // 1. Direct image URL
        let ext = url.pathExtension.lowercased()
        if ["png", "jpg", "jpeg", "webp", "gif", "heic"].contains(ext) {
            downloadThumbnailImage(from: url) { [weak self] image in
                if let img = image {
                    self?.attachThumbnail(img, title: nil, to: itemID)
                } else {
                    self?.finishLoading(itemID)
                }
            }
            return
        }

        // 2. Fetch webpage HTML for og:image / twitter:image using cookie-less ephemeral session
        var request = URLRequest(url: url)
        request.timeoutInterval = 7.0
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.6 Safari/605.1.15", forHTTPHeaderField: "User-Agent")
        request.setValue("text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8", forHTTPHeaderField: "Accept")

        ephemeralSession.dataTask(with: request) { [weak self] data, response, _ in
            guard let self = self else { return }
            let finalURL = response?.url ?? url
            guard self.isSafePublicWebURL(finalURL) else {
                self.finishLoading(itemID)
                return
            }

            if let data = data, data.count <= 1_500_000,
               let html = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) {
                let pageTitle = self.extractHTMLTitle(from: html)
                if let rawImageStr = self.extractMetaImageURL(from: html),
                   let resolvedURL = self.resolveImageURL(rawImageStr, baseURL: finalURL),
                   self.isSafePublicWebURL(resolvedURL) {
                    self.downloadThumbnailImage(from: resolvedURL) { img in
                        if let img = img {
                            self.attachThumbnail(img, title: pageTitle, to: itemID)
                        } else {
                            self.tryLinkPresentation(for: itemID, url: finalURL, fallbackTitle: pageTitle)
                        }
                    }
                    return
                }
                self.tryLinkPresentation(for: itemID, url: finalURL, fallbackTitle: pageTitle)
                return
            }

            self.tryLinkPresentation(for: itemID, url: finalURL, fallbackTitle: nil)
        }.resume()
    }

    private func tryLinkPresentation(for itemID: UUID, url: URL, fallbackTitle: String?) {
        DispatchQueue.main.async {
            let provider = LPMetadataProvider()
            provider.timeout = 7.0
            provider.startFetchingMetadata(for: url) { [weak self] metadata, _ in
                guard let self = self else { return }
                let bestTitle = metadata?.title ?? fallbackTitle

                if let imageProvider = metadata?.imageProvider {
                    self.extractNSImage(from: imageProvider) { img in
                        if let img = img, img.size.width >= 60, img.size.height >= 40 {
                            self.attachThumbnail(img, title: bestTitle, to: itemID)
                        } else {
                            // Failed to get real preview thumbnail -> keep clean web-icon link card
                            self.updateLinkTitleOnly(bestTitle, for: itemID)
                        }
                    }
                } else {
                    self.updateLinkTitleOnly(bestTitle, for: itemID)
                }
            }
        }
    }

    private func extractNSImage(from provider: NSItemProvider, completion: @escaping (NSImage?) -> Void) {
        let imageTypes = [UTType.png.identifier, UTType.jpeg.identifier, UTType.image.identifier]
        for typeID in imageTypes {
            if provider.hasItemConformingToTypeIdentifier(typeID) {
                provider.loadDataRepresentation(forTypeIdentifier: typeID) { data, _ in
                    if let data = data, let img = NSImage(data: data) {
                        completion(img)
                    } else {
                        completion(nil)
                    }
                }
                return
            }
        }
        if provider.canLoadObject(ofClass: NSImage.self) {
            provider.loadObject(ofClass: NSImage.self) { obj, _ in
                completion(obj as? NSImage)
            }
        } else {
            completion(nil)
        }
    }

    private func resolveImageURL(_ raw: String, baseURL: URL) -> URL? {
        if raw.hasPrefix("//") {
            let scheme = baseURL.scheme ?? "https"
            return URL(string: "\(scheme):\(raw)")
        }
        return URL(string: raw, relativeTo: baseURL)?.absoluteURL
    }

    private func downloadThumbnailImage(from url: URL, completion: @escaping (NSImage?) -> Void) {
        guard isSafePublicWebURL(url) else {
            completion(nil)
            return
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 7.0
        req.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.6 Safari/605.1.15", forHTTPHeaderField: "User-Agent")
        ephemeralSession.dataTask(with: req) { data, _, _ in
            // Cap max thumbnail download size at 4 MB
            if let data = data, data.count <= 4_000_000,
               let img = NSImage(data: data), img.size.width >= 60, img.size.height >= 40 {
                completion(img)
            } else {
                completion(nil)
            }
        }.resume()
    }

    private func attachThumbnail(_ image: NSImage, title: String?, to itemID: UUID) {
        guard let saved = saveImageToDisk(image, maxDimension: 480) else {
            finishLoading(itemID)
            return
        }
        DispatchQueue.main.async {
            if let idx = self.items.firstIndex(where: { $0.id == itemID }) {
                self.items[idx].imageFilename = saved.filename
                if let t = title?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty, self.items[idx].title == nil {
                    self.items[idx].title = t
                }
                self.save()
            }
            self.loadingItemIDs.remove(itemID)
        }
    }

    private func updateLinkTitleOnly(_ title: String?, for itemID: UUID) {
        DispatchQueue.main.async {
            if let t = title?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty,
               let idx = self.items.firstIndex(where: { $0.id == itemID }),
               self.items[idx].title == nil {
                self.items[idx].title = t
                self.save()
            }
            self.loadingItemIDs.remove(itemID)
        }
    }

    private func finishLoading(_ itemID: UUID) {
        DispatchQueue.main.async {
            self.loadingItemIDs.remove(itemID)
        }
    }

    private func extractMetaImageURL(from html: String) -> String? {
        let patterns = [
            #"<meta[^>]+(?:property|name)\s*=\s*["'](?:og:image|og:image:secure_url|og:image:url|twitter:image|twitter:image:src)["'][^>]+content\s*=\s*["']([^"']+)["']"#,
            #"<meta[^>]+content\s*=\s*["']([^"']+)["'][^>]+(?:property|name)\s*=\s*["'](?:og:image|og:image:secure_url|og:image:url|twitter:image|twitter:image:src)["']"#,
            #"<link[^>]+rel\s*=\s*["']image_src["'][^>]+href\s*=\s*["']([^"']+)["']"#
        ]
        let nsHTML = html as NSString
        let range = NSRange(location: 0, length: min(nsHTML.length, 200_000))

        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
               let match = regex.firstMatch(in: html, options: [], range: range),
               match.numberOfRanges > 1 {
                let raw = nsHTML.substring(with: match.range(at: 1))
                    .replacingOccurrences(of: "&amp;", with: "&")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if !raw.isEmpty {
                    return raw
                }
            }
        }
        return nil
    }

    private func extractHTMLTitle(from html: String) -> String? {
        let pattern = #"<title[^>]*>([^<]+)</title>"#
        let nsHTML = html as NSString
        let range = NSRange(location: 0, length: min(nsHTML.length, 60_000))
        if let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
           let match = regex.firstMatch(in: html, options: [], range: range),
           match.numberOfRanges > 1 {
            return nsHTML.substring(with: match.range(at: 1)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return nil
    }

    // MARK: - Universal AppKit Drag & Drop Support
    public static var supportedDraggedTypes: [NSPasteboard.PasteboardType] {
        var types: [NSPasteboard.PasteboardType] = [
            .fileURL,
            .png,
            .tiff,
            .URL,
            .string,
            NSPasteboard.PasteboardType("public.image"),
            NSPasteboard.PasteboardType("public.jpeg"),
            NSPasteboard.PasteboardType("public.heic"),
            NSPasteboard.PasteboardType("org.webmproject.webp"),
            NSPasteboard.PasteboardType("com.compuserve.gif"),
            NSPasteboard.PasteboardType("com.apple.pasteboard.promised-file-url")
        ]
        for promised in NSFilePromiseReceiver.readableDraggedTypes {
            let pbType = NSPasteboard.PasteboardType(promised)
            if !types.contains(pbType) {
                types.append(pbType)
            }
        }
        return types
    }

    private static let imageExtensions: Set<String> = [
        "png", "jpg", "jpeg", "webp", "heic", "heif", "gif", "tiff", "tif", "bmp", "avif"
    ]

    /// Fast, non-blocking check whether a drag pasteboard contains an image from any app (Finder, Browser, Photos, Figma, etc.)
    public func containsDraggableImage(_ pb: NSPasteboard) -> Bool {
        guard let types = pb.types, !types.isEmpty else { return false }

        // 1. Direct image pixel data UTIs (Chrome, Safari, Photos, Preview, Figma, etc.)
        let directImageTypes: Set<String> = [
            NSPasteboard.PasteboardType.png.rawValue,
            NSPasteboard.PasteboardType.tiff.rawValue,
            "public.image",
            "public.jpeg",
            "public.png",
            "public.heic",
            "org.webmproject.webp",
            "com.compuserve.gif"
        ]
        if types.contains(where: { directImageTypes.contains($0.rawValue) }) {
            return true
        }

        // 2. Promised file from Photos / Safari / Chrome
        if types.contains(NSPasteboard.PasteboardType("com.apple.pasteboard.promised-file-content-type")) {
            if let utiStr = pb.string(forType: NSPasteboard.PasteboardType("com.apple.pasteboard.promised-file-content-type")),
               let utType = UTType(utiStr),
               utType.conforms(to: .image) {
                return true
            }
        }

        // 3. File URLs or Web Image URLs
        if let urls = pb.readObjects(forClasses: [NSURL.self], options: nil) as? [URL] {
            for url in urls {
                let ext = url.pathExtension.lowercased()
                if Self.imageExtensions.contains(ext) {
                    return true
                }
            }
        }

        return false
    }

    /// Processes an AppKit dragging pasteboard dropped onto the Board panel
    @discardableResult
    public func handleDraggingPasteboard(_ pb: NSPasteboard) -> Bool {
        var addedAny = false

        // 1. Local image files or web URLs
        if let urls = pb.readObjects(forClasses: [NSURL.self], options: nil) as? [URL], !urls.isEmpty {
            var webURLsToHandle: [URL] = []
            for url in urls {
                if url.isFileURL {
                    let ext = url.pathExtension.lowercased()
                    if ext == "txt" {
                        if addTextFromFileURL(url) {
                            addedAny = true
                        }
                    } else if Self.imageExtensions.contains(ext) || NSImage(contentsOf: url) != nil {
                        if addImageFromFileURL(url) {
                            addedAny = true
                        }
                    }
                } else if url.scheme == "http" || url.scheme == "https" {
                    webURLsToHandle.append(url)
                }
            }

            if addedAny {
                return true
            }

            // If dragging an image from a browser, prefer raw NSImage pixel data first (instant, works even for auth-protected images!)
            if let directImg = extractImageFromPasteboard(pb) {
                return addImage(directImg)
            }

            // Otherwise handle dragged web URLs (if direct image URL, download as image; else add as link with thumbnail)
            for webURL in webURLsToHandle {
                let ext = webURL.pathExtension.lowercased()
                if Self.imageExtensions.contains(ext) {
                    downloadThumbnailImage(from: webURL) { [weak self] img in
                        if let img = img {
                            self?.addImage(img)
                        } else {
                            self?.addLink(urlString: webURL.absoluteString)
                        }
                    }
                    addedAny = true
                } else {
                    addLink(urlString: webURL.absoluteString)
                    addedAny = true
                }
            }
            if addedAny {
                return true
            }
        }

        // 2. Raw image data (browsers, Photos, Preview, Figma, Slack, Screenshots)
        if let img = extractImageFromPasteboard(pb) {
            return addImage(img)
        }

        // 3. Promised files (Photos app, Safari, Mail, etc.)
        if let promiseReceivers = pb.readObjects(forClasses: [NSFilePromiseReceiver.self], options: nil) as? [NSFilePromiseReceiver],
           !promiseReceivers.isEmpty {
            let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("TasklyDrops", isDirectory: true)
            try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
            let queue = OperationQueue()
            for receiver in promiseReceivers {
                receiver.receivePromisedFiles(atDestination: tempDir, options: [:], operationQueue: queue) { [weak self] fileURL, error in
                    guard error == nil else { return }
                    let ext = fileURL.pathExtension.lowercased()
                    if ext == "txt" {
                        _ = self?.addTextFromFileURL(fileURL)
                    } else {
                        _ = self?.addImageFromFileURL(fileURL)
                    }
                    try? FileManager.default.removeItem(at: fileURL)
                }
            }
            return true
        }

        // 4. String (hex color, URL, or plain text saved as .txt)
        if let rawStr = pb.string(forType: .string) {
            let trimmed = rawStr.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                if isHexColor(trimmed) {
                    addColor(hex: trimmed)
                    return true
                }
                if looksLikeURL(trimmed) {
                    addLink(urlString: trimmed)
                    return true
                }
                return addText(rawStr)
            }
        }

        return false
    }

    private func extractImageFromPasteboard(_ pb: NSPasteboard) -> NSImage? {
        if let img = NSImage(pasteboard: pb), img.size.width > 0, img.size.height > 0 {
            return img
        }
        let dataTypes: [NSPasteboard.PasteboardType] = [
            .png,
            .tiff,
            NSPasteboard.PasteboardType("public.jpeg"),
            NSPasteboard.PasteboardType("public.png"),
            NSPasteboard.PasteboardType("org.webmproject.webp"),
            NSPasteboard.PasteboardType("public.heic"),
            NSPasteboard.PasteboardType("public.image")
        ]
        for type in dataTypes {
            if let data = pb.data(forType: type), let img = NSImage(data: data), img.size.width > 0, img.size.height > 0 {
                return img
            }
        }
        return nil
    }

    // MARK: - Paste / Drop / Copy / Clear
    @discardableResult
    public func pasteFromClipboard() -> Bool {
        guard AppState.shared.allowCopyPasteItems else {
            showToast("Copy/Paste disabled in Settings")
            return false
        }

        let pb = NSPasteboard.general

        // 1. Check string first if it's a hex color (e.g. #FFFFFF or FFFFFF)
        if let str = pb.string(forType: .string)?.trimmingCharacters(in: .whitespacesAndNewlines), !str.isEmpty {
            if isHexColor(str) {
                addColor(hex: str)
                return true
            }
        }

        // 2. Check file URLs or web URLs
        if let urls = pb.readObjects(forClasses: [NSURL.self], options: nil) as? [URL] {
            var handled = false
            for url in urls {
                if url.isFileURL {
                    let ext = url.pathExtension.lowercased()
                    if ext == "txt" {
                        if addTextFromFileURL(url) {
                            handled = true
                        }
                    } else if ["png", "jpg", "jpeg", "webp", "heic", "gif", "tiff", "bmp"].contains(ext) {
                        if addImageFromFileURL(url) {
                            handled = true
                        }
                    }
                } else if url.scheme == "http" || url.scheme == "https" {
                    addLink(urlString: url.absoluteString)
                    handled = true
                }
            }
            if handled { return true }
        }

        // 3. Check raw image on pasteboard (screenshots / Copy Image)
        if let image = NSImage(pasteboard: pb) {
            return addImage(image)
        }

        // 4. Check plain text string (URL -> Link card, otherwise -> .txt file item)
        if let rawStr = pb.string(forType: .string) {
            let trimmed = rawStr.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                if looksLikeURL(trimmed) {
                    addLink(urlString: trimmed)
                    return true
                }
                return addText(rawStr)
            }
        }

        showToast("Nothing to paste")
        return false
    }

    public func handleDroppedProviders(_ providers: [NSItemProvider]) -> Bool {
        var accepted = false

        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                accepted = true
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { [weak self] data, _ in
                    if let urlData = data as? Data, let url = URL(dataRepresentation: urlData, relativeTo: nil) {
                        self?.addImageFromFileURL(url)
                    } else if let url = data as? URL {
                        self?.addImageFromFileURL(url)
                    }
                }
            } else if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
                accepted = true
                provider.loadObject(ofClass: NSImage.self) { [weak self] obj, _ in
                    if let img = obj as? NSImage {
                        self?.addImage(img)
                    }
                }
            } else if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                accepted = true
                provider.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) { [weak self] data, _ in
                    if let urlData = data as? Data, let url = URL(dataRepresentation: urlData, relativeTo: nil) {
                        self?.addLink(urlString: url.absoluteString)
                    } else if let url = data as? URL {
                        self?.addLink(urlString: url.absoluteString)
                    }
                }
            } else if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                accepted = true
                provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { [weak self] data, _ in
                    var text: String?
                    if let s = data as? String {
                        text = s
                    } else if let d = data as? Data {
                        text = String(data: d, encoding: .utf8)
                    }
                    if let t = text?.trimmingCharacters(in: .whitespacesAndNewlines) {
                        if self?.isHexColor(t) == true {
                            self?.addColor(hex: t)
                        } else if self?.looksLikeURL(t) == true {
                            self?.addLink(urlString: t)
                        }
                    }
                }
            }
        }
        return accepted
    }

    public func copyItem(_ item: MoodboardItem) {
        guard AppState.shared.allowCopyPasteItems else {
            showToast("Copy/Paste disabled in Settings")
            return
        }

        let pb = NSPasteboard.general
        pb.clearContents()

        switch item.kind {
        case .image:
            if let img = image(for: item) {
                pb.writeObjects([img])
                SoundManager.shared.playNotesCopy()
                showToast("Image copied")
            }
        case .color:
            if let hex = item.hexColor {
                pb.setString(hex, forType: .string)
                SoundManager.shared.playNotesCopy()
                showToast("Copied \(hex)")
            }
        case .link:
            if let urlStr = item.urlString {
                pb.setString(urlStr, forType: .string)
                SoundManager.shared.playNotesCopy()
                showToast("Link copied")
            }
        case .text:
            if let content = readTextContent(for: item) {
                // Strictly unformatted plain text (.string only)
                pb.setString(content, forType: .string)
                SoundManager.shared.playNotesCopy()
                showToast("Text copied")
            }
        }
    }

    public func openItem(_ item: MoodboardItem) {
        switch item.kind {
        case .link:
            if let urlStr = item.urlString, let url = URL(string: urlStr),
               let scheme = url.scheme?.lowercased(), (scheme == "https" || scheme == "http") {
                NSWorkspace.shared.open(url)
            }
        case .color:
            copyItem(item)
        case .image:
            copyItem(item)
        case .text:
            copyItem(item)
        }
    }

    public func deleteItem(_ item: MoodboardItem) {
        if let filename = item.imageFilename {
            let url = StorageManager.shared.moodboardImageURL(filename: filename)
            try? FileManager.default.removeItem(at: url)
            imageCache.removeObject(forKey: filename as NSString)
        }
        if let textFile = item.textFilename {
            let url = StorageManager.shared.moodboardImageURL(filename: textFile)
            try? FileManager.default.removeItem(at: url)
        }
        items.removeAll { $0.id == item.id }
        loadingItemIDs.remove(item.id)
        save()
    }

    public func clearAll() {
        for item in items {
            if let filename = item.imageFilename {
                let url = StorageManager.shared.moodboardImageURL(filename: filename)
                try? FileManager.default.removeItem(at: url)
                imageCache.removeObject(forKey: filename as NSString)
            }
            if let textFile = item.textFilename {
                let url = StorageManager.shared.moodboardImageURL(filename: textFile)
                try? FileManager.default.removeItem(at: url)
            }
        }
        items.removeAll()
        loadingItemIDs.removeAll()
        save()
        showToast("Board cleared")
    }

    private func save() {
        StorageManager.shared.saveMoodboardItems(items)
    }

    private func showToast(_ message: String) {
        DispatchQueue.main.async {
            self.toastWorkItem?.cancel()
            withAnimation(.easeInOut(duration: 0.15)) {
                self.statusToast = message
            }
            let work = DispatchWorkItem { [weak self] in
                withAnimation(.easeInOut(duration: 0.2)) {
                    self?.statusToast = nil
                }
            }
            self.toastWorkItem = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6, execute: work)
        }
    }

    private func isHexColor(_ str: String) -> Bool {
        let s = str.hasPrefix("#") ? String(str.dropFirst()) : str
        guard s.count == 6 || s.count == 3 else { return false }
        return s.allSatisfy { $0.isHexDigit }
    }

    private func looksLikeURL(_ str: String) -> Bool {
        let lower = str.lowercased()
        if lower.hasPrefix("http://") || lower.hasPrefix("https://") {
            return true
        }
        if !str.contains(" ") && str.contains(".") && str.count > 3 {
            return true
        }
        return false
    }

    private func resizeImageIfNeeded(_ image: NSImage, maxDimension: CGFloat) -> NSImage {
        let size = image.size
        guard size.width > 0 && size.height > 0 else { return image }
        let longest = max(size.width, size.height)
        if longest <= maxDimension { return image }

        let scale = maxDimension / longest
        let newSize = NSSize(width: floor(size.width * scale), height: floor(size.height * scale))
        let newImage = NSImage(size: newSize)
        newImage.lockFocus()
        NSGraphicsContext.current?.imageInterpolation = .high
        image.draw(in: NSRect(origin: .zero, size: newSize), from: NSRect(origin: .zero, size: size), operation: .copy, fraction: 1.0)
        newImage.unlockFocus()
        return newImage
    }
}
