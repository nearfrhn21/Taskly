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

public enum AppTheme: String, CaseIterable, Hashable, Identifiable, Codable {
    case dark = "dark"
    case light = "light"
    case spiderVerse = "spider_verse"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .dark: return "Dark"
        case .light: return "Light"
        case .spiderVerse: return "Spider-Verse"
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
        default:
            self = .dark
        }
    }
}

public enum PanelLocation: String, CaseIterable, Identifiable, Codable {
    case notch = "notch"
    case dock = "dock"
    case floating = "floating"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .notch: return "Notch"
        case .dock: return "Dock"
        case .floating: return "Floating"
        }
    }

    public var systemImage: String {
        switch self {
        case .notch: return "macbook"
        case .dock: return "dock.rectangle"
        case .floating: return "macwindow.on.rectangle"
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

public struct NoteItem: Identifiable, Codable, Equatable {
    public var id: UUID
    public var content: String
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        content: String = "",
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.content = content
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public var previewTitle: String {
        let firstLine = content
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first(where: { !$0.isEmpty }) ?? ""
        if firstLine.isEmpty { return "Untitled note" }
        if firstLine.count <= 34 { return firstLine }
        return String(firstLine.prefix(34)) + "…"
    }

    public var formattedTimestamp: String {
        let cal = Calendar.current
        let tf = DateFormatter()
        if cal.isDateInToday(updatedAt) {
            tf.dateFormat = "h:mm a"
            return tf.string(from: updatedAt)
        } else if cal.isDateInYesterday(updatedAt) {
            return "Yesterday"
        } else {
            tf.dateFormat = "d MMM"
            return tf.string(from: updatedAt)
        }
    }
}
