import Foundation
import SwiftUI

public enum MoodboardItemKind: String, Codable, Equatable {
    case image
    case color
    case link
    case text
}

public struct MoodboardItem: Identifiable, Codable, Equatable {
    public var id: UUID
    public var kind: MoodboardItemKind
    public var imageFilename: String?
    public var textFilename: String?
    public var hexColor: String?
    public var urlString: String?
    public var title: String?
    public var aspectRatio: Double
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        kind: MoodboardItemKind,
        imageFilename: String? = nil,
        textFilename: String? = nil,
        hexColor: String? = nil,
        urlString: String? = nil,
        title: String? = nil,
        aspectRatio: Double = 1.0,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.kind = kind
        self.imageFilename = imageFilename
        self.textFilename = textFilename
        self.hexColor = hexColor
        self.urlString = urlString
        self.title = title
        self.aspectRatio = aspectRatio
        self.createdAt = createdAt
    }

    public var displayDomain: String {
        if let title = title, !title.isEmpty {
            return title
        }
        if let urlStr = urlString, let url = URL(string: urlStr), let host = url.host {
            return host.replacingOccurrences(of: "www.", with: "")
        }
        return urlString ?? "Link"
    }

    public var displayTextTitle: String {
        if let title = title, !title.isEmpty {
            return title
        }
        return "Snippet"
    }
}
