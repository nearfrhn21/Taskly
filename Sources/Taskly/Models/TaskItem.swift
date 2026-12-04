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

public enum AppTheme: String, CaseIterable, Identifiable, Codable {
    case dark = "dark"
    case light = "light"
    case batman = "batman"
    case jujutsuKaisen = "jujutsu_kaisen"
    case spiderVerse = "spider_verse"
    case barbie = "barbie"
    case tulip = "tulip"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .dark: return "Dark"
        case .light: return "Light"
        case .batman: return "Batman"
        case .jujutsuKaisen: return "Jujutsu Kaisen"
        case .spiderVerse: return "Spider-Verse"
        case .barbie: return "Barbie"
        case .tulip: return "Tulip"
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
        case "batman", "gotham":
            self = .batman
        case "jujutsu_kaisen", "jjk":
            self = .jujutsuKaisen
        case "spider_verse", "spiderverse":
            self = .spiderVerse
        case "barbie":
            self = .barbie
        case "tulip", "tulip_flower":
            self = .tulip
        default:
            self = .dark
        }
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
