import Foundation

public final class StorageManager {
    public static let shared = StorageManager()

    private let fileManager = FileManager.default
    public let appSupportURL: URL
    private let tasksFileURL: URL
    private let notesFileURL: URL
    private let notesListFileURL: URL
    private let settingsFileURL: URL
    public let moodboardDirURL: URL
    private let moodboardFileURL: URL

    private var noteSaveWorkItem: DispatchWorkItem?

    public struct AppSettings: Codable {
        public var selectedTab: Int
        public var lastTimerMinutes: Int
        public var isPinned: Bool
        public var soundOnTaskComplete: Bool
        public var soundOnNotesCopy: Bool
        public var soundOnTimerFinish: Bool
        public var theme: AppTheme
        public var allowCopyPasteItems: Bool
        public var launchAtLogin: Bool
        public var hasCompletedOnboarding: Bool
        public var calendarSyncEnabled: Bool
        public var activeNoteId: UUID?
        public var panelLocation: PanelLocation
        public var floatingOriginX: Double?
        public var floatingOriginY: Double?

        public init(
            selectedTab: Int = 0,
            lastTimerMinutes: Int = 20,
            isPinned: Bool = false,
            soundOnTaskComplete: Bool = true,
            soundOnNotesCopy: Bool = true,
            soundOnTimerFinish: Bool = true,
            theme: AppTheme = .dark,
            allowCopyPasteItems: Bool = true,
            launchAtLogin: Bool = false,
            hasCompletedOnboarding: Bool = false,
            calendarSyncEnabled: Bool = true,
            activeNoteId: UUID? = nil,
            panelLocation: PanelLocation = .notch,
            floatingOriginX: Double? = nil,
            floatingOriginY: Double? = nil
        ) {
            self.selectedTab = selectedTab
            self.lastTimerMinutes = lastTimerMinutes
            self.isPinned = isPinned
            self.soundOnTaskComplete = soundOnTaskComplete
            self.soundOnNotesCopy = soundOnNotesCopy
            self.soundOnTimerFinish = soundOnTimerFinish
            self.theme = theme
            self.allowCopyPasteItems = allowCopyPasteItems
            self.launchAtLogin = launchAtLogin
            self.hasCompletedOnboarding = hasCompletedOnboarding
            self.calendarSyncEnabled = calendarSyncEnabled
            self.activeNoteId = activeNoteId
            self.panelLocation = panelLocation
            self.floatingOriginX = floatingOriginX
            self.floatingOriginY = floatingOriginY
        }

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            self.selectedTab = (try? c.decode(Int.self, forKey: .selectedTab)) ?? 0
            self.lastTimerMinutes = (try? c.decode(Int.self, forKey: .lastTimerMinutes)) ?? 20
            self.isPinned = (try? c.decode(Bool.self, forKey: .isPinned)) ?? false
            self.soundOnTaskComplete = (try? c.decode(Bool.self, forKey: .soundOnTaskComplete)) ?? true
            self.soundOnNotesCopy = (try? c.decode(Bool.self, forKey: .soundOnNotesCopy)) ?? true
            self.soundOnTimerFinish = (try? c.decode(Bool.self, forKey: .soundOnTimerFinish)) ?? true
            self.theme = (try? c.decode(AppTheme.self, forKey: .theme)) ?? .dark
            self.allowCopyPasteItems = (try? c.decode(Bool.self, forKey: .allowCopyPasteItems)) ?? true
            self.launchAtLogin = (try? c.decode(Bool.self, forKey: .launchAtLogin)) ?? false
            self.hasCompletedOnboarding = (try? c.decode(Bool.self, forKey: .hasCompletedOnboarding)) ?? false
            self.calendarSyncEnabled = (try? c.decode(Bool.self, forKey: .calendarSyncEnabled)) ?? true
            self.activeNoteId = try? c.decodeIfPresent(UUID.self, forKey: .activeNoteId)
            self.panelLocation = (try? c.decode(PanelLocation.self, forKey: .panelLocation)) ?? .notch
            self.floatingOriginX = try? c.decodeIfPresent(Double.self, forKey: .floatingOriginX)
            self.floatingOriginY = try? c.decodeIfPresent(Double.self, forKey: .floatingOriginY)
        }
    }

    private init() {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let legacyURL = base.appendingPathComponent("NotchTask", isDirectory: true)
        self.appSupportURL = base.appendingPathComponent("Taskly", isDirectory: true)

        // Seamless one-time migration from legacy NotchTask folder so existing tasks/notes/board are preserved
        if !fileManager.fileExists(atPath: appSupportURL.path),
           fileManager.fileExists(atPath: legacyURL.path) {
            try? fileManager.copyItem(at: legacyURL, to: appSupportURL)
        }

        self.tasksFileURL = appSupportURL.appendingPathComponent("tasks.json")
        self.notesFileURL = appSupportURL.appendingPathComponent("notes.txt")
        self.notesListFileURL = appSupportURL.appendingPathComponent("notes.json")
        self.settingsFileURL = appSupportURL.appendingPathComponent("settings.json")
        self.moodboardDirURL = appSupportURL.appendingPathComponent("moodboard", isDirectory: true)
        self.moodboardFileURL = appSupportURL.appendingPathComponent("moodboard.json")

        createDirectoriesIfNeeded()
    }

    private func createDirectoriesIfNeeded() {
        let dirAttrs: [FileAttributeKey: Any] = [.posixPermissions: 0o700]
        if !fileManager.fileExists(atPath: appSupportURL.path) {
            try? fileManager.createDirectory(at: appSupportURL, withIntermediateDirectories: true, attributes: dirAttrs)
        } else {
            try? fileManager.setAttributes(dirAttrs, ofItemAtPath: appSupportURL.path)
        }
        if !fileManager.fileExists(atPath: moodboardDirURL.path) {
            try? fileManager.createDirectory(at: moodboardDirURL, withIntermediateDirectories: true, attributes: dirAttrs)
        } else {
            try? fileManager.setAttributes(dirAttrs, ofItemAtPath: moodboardDirURL.path)
        }
    }

    private func writePrivateFile(_ data: Data, to url: URL) {
        try? data.write(to: url, options: .atomic)
        try? fileManager.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }

    // MARK: - Settings
    public func loadSettings() -> AppSettings {
        guard let data = try? Data(contentsOf: settingsFileURL),
              let settings = try? JSONDecoder().decode(AppSettings.self, from: data) else {
            return AppSettings()
        }
        return settings
    }

    public func saveSettings(_ settings: AppSettings) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        if let data = try? encoder.encode(settings) {
            writePrivateFile(data, to: settingsFileURL)
        }
    }

    public func updateSetting(modify: (inout AppSettings) -> Void) {
        var settings = loadSettings()
        modify(&settings)
        saveSettings(settings)
    }

    // MARK: - Tasks
    public func loadTasks() -> [TaskItem] {
        guard let data = try? Data(contentsOf: tasksFileURL) else {
            let initial = [
                TaskItem(title: "Task 2", isCompleted: false, order: 0),
                TaskItem(title: "Task 1", isCompleted: true, order: 1)
            ]
            saveTasks(initial)
            return initial
        }

        if let decoded = try? JSONDecoder().decode([TaskItem].self, from: data) {
            return decoded.sorted { $0.order < $1.order }
        }
        return []
    }

    public func saveTasks(_ tasks: [TaskItem]) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        if let data = try? encoder.encode(tasks) {
            writePrivateFile(data, to: tasksFileURL)
        }
    }

    // MARK: - Notes (Multi-Note JSON + Legacy notes.txt Migration)
    public func loadNotes() -> [NoteItem] {
        if let data = try? Data(contentsOf: notesListFileURL),
           let decoded = try? JSONDecoder().decode([NoteItem].self, from: data),
           !decoded.isEmpty {
            return decoded
        }
        // Migrate existing single notes.txt into the first note item
        let legacyText = loadNote()
        let initial = [NoteItem(content: legacyText)]
        saveNotesImmediately(initial)
        return initial
    }

    public func saveNotesDebounced(_ notes: [NoteItem]) {
        noteSaveWorkItem?.cancel()
        let snapshot = notes
        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            let encoder = JSONEncoder()
            encoder.outputFormatting = .prettyPrinted
            if let data = try? encoder.encode(snapshot) {
                self.writePrivateFile(data, to: self.notesListFileURL)
            }
        }
        noteSaveWorkItem = workItem
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 0.25, execute: workItem)
    }

    public func saveNotesImmediately(_ notes: [NoteItem]) {
        noteSaveWorkItem?.cancel()
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        if let data = try? encoder.encode(notes) {
            writePrivateFile(data, to: notesListFileURL)
        }
    }

    public func loadNote() -> String {
        if let text = try? String(contentsOf: notesFileURL, encoding: .utf8) {
            return text
        }
        return ""
    }

    public func saveNoteDebounced(_ content: String) {
        noteSaveWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self, let data = content.data(using: .utf8) else { return }
            self.writePrivateFile(data, to: self.notesFileURL)
        }
        noteSaveWorkItem = workItem
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 0.25, execute: workItem)
    }

    public func saveNoteImmediately(_ content: String) {
        noteSaveWorkItem?.cancel()
        if let data = content.data(using: .utf8) {
            writePrivateFile(data, to: notesFileURL)
        }
    }

    // MARK: - Moodboard
    public func loadMoodboardItems() -> [MoodboardItem] {
        guard let data = try? Data(contentsOf: moodboardFileURL),
              let decoded = try? JSONDecoder().decode([MoodboardItem].self, from: data) else {
            return []
        }
        return decoded
    }

    public func saveMoodboardItems(_ items: [MoodboardItem]) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        if let data = try? encoder.encode(items) {
            writePrivateFile(data, to: moodboardFileURL)
        }
    }

    public func moodboardImageURL(filename: String) -> URL {
        return moodboardDirURL.appendingPathComponent(filename)
    }
}
