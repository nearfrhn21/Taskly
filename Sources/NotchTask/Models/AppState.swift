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

    // MARK: - Tasks & Notes
    @Published public var tasks: [TaskItem] = []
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
        self.allowCopyPasteItems = settings.allowCopyPasteItems
        self.launchAtLogin = settings.launchAtLogin
        self.tasks = StorageManager.shared.loadTasks()
        self.noteText = StorageManager.shared.loadNote()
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
        // Keep oldest task on top and append new task at the bottom of active tasks
        let insertIndex = tasks.firstIndex(where: { $0.isCompleted }) ?? tasks.count
        let newItem = TaskItem(title: trimmed, isCompleted: false, order: insertIndex)
        tasks.insert(newItem, at: insertIndex)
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
        StorageManager.shared.saveNoteDebounced(newText)
    }
}
