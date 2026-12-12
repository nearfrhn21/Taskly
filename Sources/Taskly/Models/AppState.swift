import Foundation
import SwiftUI
import Combine
import ServiceManagement

public final class AppState: ObservableObject {
    public static let shared = AppState()

    @Published public var currentTab: NotchTab = .task {
        didSet {
            StorageManager.shared.updateSetting { $0.selectedTab = currentTab.rawValue }
        }
    }

    @Published public var isShowingSettings: Bool = false
    @Published public var isPanelOpen: Bool = false
    @Published public var activeTopInset: CGFloat = 36
    @Published public var activeScreenHasNotch: Bool = true

    @Published public var isPinned: Bool = false {
        didSet {
            StorageManager.shared.updateSetting { $0.isPinned = isPinned }
        }
    }

    // MARK: - User Settings
    @Published public var soundOnTaskComplete: Bool = true {
        didSet {
            StorageManager.shared.updateSetting { $0.soundOnTaskComplete = soundOnTaskComplete }
        }
    }

    @Published public var soundOnNotesCopy: Bool = true {
        didSet {
            StorageManager.shared.updateSetting { $0.soundOnNotesCopy = soundOnNotesCopy }
        }
    }

    @Published public var soundOnTimerFinish: Bool = true {
        didSet {
            StorageManager.shared.updateSetting { $0.soundOnTimerFinish = soundOnTimerFinish }
        }
    }

    @Published public var theme: AppTheme = .dark {
        didSet {
            StorageManager.shared.updateSetting { $0.theme = theme }
        }
    }

    @Published public var panelLocation: PanelLocation = .notch {
        didSet {
            StorageManager.shared.updateSetting { $0.panelLocation = panelLocation }
        }
    }

    public var savedFloatingOrigin: CGPoint? {
        didSet {
            StorageManager.shared.updateSetting {
                $0.floatingOriginX = savedFloatingOrigin.map { Double($0.x) }
                $0.floatingOriginY = savedFloatingOrigin.map { Double($0.y) }
            }
        }
    }

    @Published public var allowCopyPasteItems: Bool = true {
        didSet {
            StorageManager.shared.updateSetting { $0.allowCopyPasteItems = allowCopyPasteItems }
        }
    }

    @Published public var launchAtLogin: Bool = false {
        didSet {
            StorageManager.shared.updateSetting { $0.launchAtLogin = launchAtLogin }
            updateLaunchAtLoginRegistration(enabled: launchAtLogin)
        }
    }

    @Published public var hasCompletedOnboarding: Bool = false {
        didSet {
            StorageManager.shared.updateSetting { $0.hasCompletedOnboarding = hasCompletedOnboarding }
        }
    }

    // MARK: - Tasks & Notes
    @Published public var tasks: [TaskItem] = []
    @Published public var notes: [NoteItem] = []
    @Published public var activeNoteId: UUID = UUID() {
        didSet {
            StorageManager.shared.updateSetting { $0.activeNoteId = activeNoteId }
        }
    }
    @Published public var noteText: String = ""

    private var cancellables = Set<AnyCancellable>()

    private init() {
        let settings = StorageManager.shared.loadSettings()
        self.currentTab = NotchTab(rawValue: settings.selectedTab) ?? .task
        self.isPinned = settings.isPinned
        self.soundOnTaskComplete = settings.soundOnTaskComplete
        self.soundOnNotesCopy = settings.soundOnNotesCopy
        self.soundOnTimerFinish = settings.soundOnTimerFinish
        self.theme = settings.theme
        self.panelLocation = settings.panelLocation
        if let fx = settings.floatingOriginX, let fy = settings.floatingOriginY {
            self.savedFloatingOrigin = CGPoint(x: fx, y: fy)
        }
        self.allowCopyPasteItems = settings.allowCopyPasteItems
        self.launchAtLogin = settings.launchAtLogin
        self.hasCompletedOnboarding = settings.hasCompletedOnboarding
        self.tasks = StorageManager.shared.loadTasks()
        let loadedNotes = StorageManager.shared.loadNotes()
        self.notes = loadedNotes
        if let savedId = settings.activeNoteId,
           let matched = loadedNotes.first(where: { $0.id == savedId }) {
            self.activeNoteId = matched.id
            self.noteText = matched.content
        } else if let first = loadedNotes.first {
            self.activeNoteId = first.id
            self.noteText = first.content
        } else {
            let blank = NoteItem(content: "")
            self.notes = [blank]
            self.activeNoteId = blank.id
            self.noteText = ""
        }
    }

    public func completeOnboarding(opening tab: NotchTab? = nil) {
        if let tab = tab {
            self.currentTab = tab
        }
        if !self.hasCompletedOnboarding {
            self.hasCompletedOnboarding = true
        }
    }

    // MARK: - Launch at Login
    private func updateLaunchAtLoginRegistration(enabled: Bool) {
        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                // Ad-hoc signed local bundles may require moving to /Applications for SMAppService
                print("Launch at Login update note: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Tasks
    public func addTask(title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        objectWillChange.send()
        // Insert newest task at the top of the list; older tasks move down
        let newItem = TaskItem(title: trimmed, isCompleted: false, order: 0)
        tasks.insert(newItem, at: 0)
        normalizeAndSaveTasks()
    }

    public func toggleTask(_ task: TaskItem) {
        if let idx = tasks.firstIndex(where: { $0.id == task.id }) {
            objectWillChange.send()
            tasks[idx].isCompleted.toggle()
            let updated = tasks.remove(at: idx)
            if updated.isCompleted {
                SoundManager.shared.playTaskComplete()
                // Sinks to the end of the list
                tasks.append(updated)
            } else {
                // Moves back to the bottom of active tasks
                let firstCompletedIdx = tasks.firstIndex(where: { $0.isCompleted }) ?? tasks.count
                tasks.insert(updated, at: firstCompletedIdx)
            }
            normalizeAndSaveTasks()
        }
    }

    public func updateTaskTitle(_ task: TaskItem, newTitle: String) {
        if let idx = tasks.firstIndex(where: { $0.id == task.id }) {
            objectWillChange.send()
            let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                deleteTask(task)
            } else {
                tasks[idx].title = trimmed
                normalizeAndSaveTasks()
            }
        }
    }

    public func deleteTask(_ task: TaskItem) {
        objectWillChange.send()
        tasks.removeAll(where: { $0.id == task.id })
        normalizeAndSaveTasks()
    }

    public func deleteTasks(at offsets: IndexSet) {
        objectWillChange.send()
        tasks.remove(atOffsets: offsets)
        normalizeAndSaveTasks()
    }

    public func moveTasks(from source: IndexSet, to destination: Int) {
        objectWillChange.send()
        tasks.move(fromOffsets: source, toOffset: destination)
        normalizeAndSaveTasks()
    }

    public func clearCompletedTasks() {
        objectWillChange.send()
        tasks.removeAll(where: { $0.isCompleted })
        normalizeAndSaveTasks()
    }

    private func normalizeAndSaveTasks() {
        for (index, _) in tasks.enumerated() {
            tasks[index].order = index
        }
        StorageManager.shared.saveTasks(tasks)
    }

    // MARK: - Notes
    public func updateNoteText(_ newText: String) {
        self.noteText = newText
        if let idx = notes.firstIndex(where: { $0.id == activeNoteId }) {
            notes[idx].content = newText
            notes[idx].updatedAt = Date()
        } else {
            let created = NoteItem(id: activeNoteId, content: newText)
            notes.insert(created, at: 0)
        }
        StorageManager.shared.saveNotesDebounced(notes)
        StorageManager.shared.saveNoteDebounced(newText)
    }

    public func selectNote(_ note: NoteItem) {
        guard let matched = notes.first(where: { $0.id == note.id }) else { return }
        activeNoteId = matched.id
        noteText = matched.content
    }

    public func createNewNote() {
        // Persist current note before switching
        StorageManager.shared.saveNotesImmediately(notes)
        // If the current active note is already completely empty, just stay on it
        if let current = notes.first(where: { $0.id == activeNoteId }),
           current.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return
        }
        let fresh = NoteItem(content: "")
        notes.insert(fresh, at: 0)
        activeNoteId = fresh.id
        noteText = ""
        StorageManager.shared.saveNotesImmediately(notes)
    }

    public func deleteNote(_ note: NoteItem) {
        notes.removeAll(where: { $0.id == note.id })
        if notes.isEmpty {
            let fresh = NoteItem(content: "")
            notes = [fresh]
            activeNoteId = fresh.id
            noteText = ""
        } else if activeNoteId == note.id {
            activeNoteId = notes[0].id
            noteText = notes[0].content
        }
        StorageManager.shared.saveNotesImmediately(notes)
    }

    // MARK: - Clear All Local Data
    public func clearAllLocalData() {
        objectWillChange.send()
        tasks.removeAll()
        StorageManager.shared.saveTasks([])

        let blank = NoteItem(content: "")
        notes = [blank]
        activeNoteId = blank.id
        noteText = ""
        StorageManager.shared.saveNotesImmediately(notes)
        StorageManager.shared.saveNoteImmediately("")

        MoodboardManager.shared.clearAll()
        TimerManager.shared.reset()
        CalendarManager.shared.unsyncCalendar()
    }
}
