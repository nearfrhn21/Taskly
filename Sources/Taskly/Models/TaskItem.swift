import Foundation
import SwiftUI

public enum NotchTab: Int, CaseIterable, Identifiable, Codable {
    case task = 0
    case notes = 1
    case board = 2
    case timer = 3
    case calendar = 4

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .task: return "Task"
        case .notes: return "Notes"
        case .board: return "Board"
        case .timer: return "Timer"
        case .calendar: return "Calendar"
        }
    }

    public var systemImage: String {
        switch self {
        case .task: return "list.bullet.rectangle"
        case .notes: return "square.and.pencil"
        case .board: return "doc.on.doc"
        case .timer: return "stopwatch"
        case .calendar: return "calendar"
        }
    }
}

public struct AppTheme: RawRepresentable, Hashable, Identifiable, Codable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public static let dark = AppTheme(rawValue: "dark")
    public static let light = AppTheme(rawValue: "light")
    public static let spiderVerse = AppTheme(rawValue: "spider_verse")
    public static let barbie = AppTheme(rawValue: "barbie")

    public static var allCases: [AppTheme] {
        [.dark, .light, .spiderVerse, .barbie] + ThemePluginRegistry.shared.registeredThemes
    }

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .dark: return "Dark"
        case .light: return "Light"
        case .spiderVerse: return "Spider-Verse"
        case .barbie: return "Barbie"
        default:
            return ThemePluginRegistry.shared.descriptor(for: self)?.displayName ?? rawValue
        }
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = (try? container.decode(String.self)) ?? "dark"
        switch raw {
        case "dark", "pure_black":
            self = .dark
        case "light":
            self = .light
        case "spider_verse", "spiderverse":
            self = .spiderVerse
        case "barbie":
            self = .barbie
        default:
            if let resolved = ThemePluginRegistry.shared.resolve(rawValue: raw) {
                self = resolved
            } else {
                self = .dark
            }
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

public struct TaskItem: Identifiable, Codable, Equatable {
    public var id: UUID
    public var title: String
    public var isCompleted: Bool
    public var createdAt: Date
    public var order: Int

    public init(id: UUID = UUID(), title: String, isCompleted: Bool = false, createdAt: Date = Date(), order: Int = 0) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
        self.createdAt = createdAt
        self.order = order
    }
}
