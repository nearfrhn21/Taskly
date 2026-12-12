import AppKit
import SwiftUI
import Combine

public final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var cancellables = Set<AnyCancellable>()

    public func applicationDidFinishLaunching(_ notification: Notification) {
        // Show in the macOS Dock only when Location is set to Dock; otherwise run cleanly as an accessory utility
        let initialPolicy: NSApplication.ActivationPolicy = (AppState.shared.panelLocation == .dock) ? .regular : .accessory
        NSApp.setActivationPolicy(initialPolicy)
        NotchPanelController.applyAppIconToDock()

        // Setup hidden Edit menu so ⌘A (Select All), ⌘C, ⌘V, ⌘X, ⌘Z work natively
        setupMainMenu()

        // Setup status item in macOS menu bar
        setupStatusItem()

        // Register global hotkey (Option + Space)
        HotKeyManager.shared.onHotKeyTriggered = {
            NotchPanelController.shared.toggle()
        }
        HotKeyManager.shared.registerDefault()

        // Observe tasks & timer to display minimized status directly in the macOS menu bar
        AppState.shared.$tasks
            .combineLatest(
                TimerManager.shared.$remainingSeconds,
                TimerManager.shared.$isRunning,
                TimerManager.shared.$isFinishedThresholdActive
            )
            .receive(on: DispatchQueue.main)
            .sink { [weak self] tasks, remaining, isRunning, isFinishedHold in
                let activeTasks = tasks.filter { !$0.isCompleted }.count
                let timerActive = isRunning || isFinishedHold
                self?.updateStatusItem(activeTasks: activeTasks, remaining: remaining, isTimerActive: timerActive)
            }
            .store(in: &cancellables)

        // Show panel on launch
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            NotchPanelController.shared.show()
        }
    }

    public func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if AppState.shared.panelLocation == .dock {
            NotchPanelController.shared.handleDockIconClick()
        } else {
            NotchPanelController.shared.toggle()
        }
        return false
    }

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Quit Taskly", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu

        let editMenuItem = NSMenuItem()
        mainMenu.addItem(editMenuItem)
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(NSMenuItem.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu

        NSApp.mainMenu = mainMenu
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem?.button {
            button.image = menuBarBrandImage() ?? NSImage(systemSymbolName: "menubar.dock.rectangle", accessibilityDescription: "Taskly")
            button.imagePosition = .imageLeading
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
    }

    /// Loads custom `Icons/Indicators/menubar.(pdf|png|svg)` scaled cleanly to macOS menu bar height (16pt).
    private func menuBarBrandImage() -> NSImage? {
        guard let raw = IconRegistry.shared.customImage(path: "Indicators/menubar", isTemplate: true) else {
            return nil
        }
        let img = (raw.copy() as? NSImage) ?? raw
        let targetHeight: CGFloat = 16
        if img.size.height > 0 && img.size.width > 0 {
            let aspect = img.size.width / img.size.height
            img.size = NSSize(width: round(targetHeight * aspect), height: targetHeight)
        } else {
            img.size = NSSize(width: targetHeight, height: targetHeight)
        }
        img.isTemplate = true
        return img
    }

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        // Menu bar icon acts strictly as status indicator & menu access (does not open/toggle the notch panel)
        let menu = NSMenu()

        let activeTasks = AppState.shared.tasks.filter { !$0.isCompleted }.count
        let tasksSummary = activeTasks == 0
            ? "Tasks: All done"
            : "Tasks: \(activeTasks) active"
        let tasksItem = NSMenuItem(title: tasksSummary, action: nil, keyEquivalent: "")
        tasksItem.isEnabled = false
        menu.addItem(tasksItem)

        if TimerManager.shared.isTimerActive {
            let timerItem = NSMenuItem(title: "Timer: \(TimerManager.shared.formattedTime)", action: nil, keyEquivalent: "")
            timerItem.isEnabled = false
            menu.addItem(timerItem)
        }

        menu.addItem(NSMenuItem.separator())

        let toggleTitle = AppState.shared.isPanelOpen ? "Hide Taskly" : "Show Taskly"
        menu.addItem(NSMenuItem(title: toggleTitle, action: #selector(togglePanel), keyEquivalent: ""))

        let locationMenuItem = NSMenuItem(title: "Location", action: nil, keyEquivalent: "")
        let locationSubmenu = NSMenu()
        for loc in PanelLocation.allCases {
            let item = NSMenuItem(title: loc.displayName, action: #selector(selectLocationFromMenu(_:)), keyEquivalent: "")
            item.representedObject = loc.rawValue
            item.state = (AppState.shared.panelLocation == loc) ? .on : .off
            locationSubmenu.addItem(item)
        }
        locationMenuItem.submenu = locationSubmenu
        menu.addItem(locationMenuItem)

        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Settings...", action: #selector(openSettingsFromMenu), keyEquivalent: ","))
        menu.addItem(NSMenuItem(title: "Show Welcome Screen", action: #selector(showOnboardingFromMenu), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit Taskly", action: #selector(quitApp), keyEquivalent: "q"))

        statusItem?.menu = menu
        statusItem?.button?.performClick(nil)
        statusItem?.menu = nil
    }

    @objc private func togglePanel() {
        NotchPanelController.shared.toggle()
    }

    @objc private func selectLocationFromMenu(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String,
           let loc = PanelLocation(rawValue: raw) {
            AppState.shared.panelLocation = loc
        }
    }

    @objc private func selectTabFromMenu(_ sender: NSMenuItem) {
        if let tab = NotchTab(rawValue: sender.tag) {
            AppState.shared.isShowingSettings = false
            AppState.shared.currentTab = tab
            NotchPanelController.shared.show()
        }
    }

    @objc private func openSettingsFromMenu() {
        SettingsWindowController.shared.open()
    }

    @objc private func showOnboardingFromMenu() {
        AppState.shared.hasCompletedOnboarding = false
        NotchPanelController.shared.show()
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }

    private func updateStatusItem(activeTasks: Int, remaining: Int, isTimerActive: Bool) {
        guard let button = statusItem?.button else { return }
        let mins = remaining / 60
        let secs = remaining % 60
        let timeStr = String(format: "%02d:%02d", mins, secs)
        let customIcon = menuBarBrandImage()

        if isTimerActive && activeTasks > 0 {
            button.image = customIcon ?? NSImage(systemSymbolName: "timer", accessibilityDescription: "Taskly Status")
            button.title = " \(timeStr) · \(activeTasks)"
        } else if isTimerActive {
            button.image = customIcon ?? NSImage(systemSymbolName: "timer", accessibilityDescription: "Timer Running")
            button.title = " \(timeStr)"
        } else if activeTasks > 0 {
            button.image = customIcon ?? NSImage(systemSymbolName: "checkmark.square", accessibilityDescription: "Active Tasks")
            button.title = " \(activeTasks)"
        } else {
            button.image = customIcon ?? NSImage(systemSymbolName: "menubar.dock.rectangle", accessibilityDescription: "Taskly")
            button.title = ""
        }
    }

    public func applicationWillTerminate(_ notification: Notification) {
        HotKeyManager.shared.unregister()
        StorageManager.shared.saveNotesImmediately(AppState.shared.notes)
        StorageManager.shared.saveNoteImmediately(AppState.shared.noteText)
        StorageManager.shared.saveTasks(AppState.shared.tasks)
        StorageManager.shared.updateSetting {
            $0.selectedTab = AppState.shared.currentTab.rawValue
            $0.lastTimerMinutes = TimerManager.shared.totalMinutes
            $0.isPinned = AppState.shared.isPinned
        }
    }
}
