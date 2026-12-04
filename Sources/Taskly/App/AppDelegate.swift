import AppKit
import SwiftUI
import Combine

public final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var cancellables = Set<AnyCancellable>()

    public func applicationDidFinishLaunching(_ notification: Notification) {
        // Run as accessory utility so it doesn't take up dock space
        NSApp.setActivationPolicy(.accessory)

        // Setup hidden Edit menu so ⌘A (Select All), ⌘C, ⌘V, ⌘X, ⌘Z work natively
        setupMainMenu()

        // Setup status item in macOS menu bar
        setupStatusItem()

        // Register global hotkey (Option + Space)
        HotKeyManager.shared.onHotKeyTriggered = {
            NotchPanelController.shared.toggle()
        }
        HotKeyManager.shared.registerDefault()

        // Observe timer to display countdown in menu bar when panel is collapsed
        TimerManager.shared.$remainingSeconds
            .combineLatest(TimerManager.shared.$isRunning)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] remaining, isRunning in
                self?.updateStatusItemTitle(remaining: remaining, isRunning: isRunning)
            }
            .store(in: &cancellables)

        // Show panel on launch
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            NotchPanelController.shared.show()
        }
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
            button.image = NSImage(systemSymbolName: "menubar.dock.rectangle", accessibilityDescription: "Taskly")
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
    }

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            NotchPanelController.shared.toggle()
            return
        }

        if event.type == .rightMouseUp {
            let menu = NSMenu()
            menu.addItem(NSMenuItem(title: "Toggle Notch Panel (⌥ Space)", action: #selector(togglePanel), keyEquivalent: ""))
            menu.addItem(NSMenuItem.separator())

            let tabMenu = NSMenu()
            for tab in NotchTab.allCases {
                let item = NSMenuItem(title: tab.title, action: #selector(selectTabFromMenu(_:)), keyEquivalent: "\(tab.rawValue + 1)")
                item.tag = tab.rawValue
                tabMenu.addItem(item)
            }
            let switchItem = NSMenuItem(title: "Switch Tab", action: nil, keyEquivalent: "")
            switchItem.submenu = tabMenu
            menu.addItem(switchItem)

            menu.addItem(NSMenuItem(title: "Settings...", action: #selector(openSettingsFromMenu), keyEquivalent: ","))
            menu.addItem(NSMenuItem(title: "Show Welcome Screen", action: #selector(showOnboardingFromMenu), keyEquivalent: ""))
            menu.addItem(NSMenuItem.separator())
            menu.addItem(NSMenuItem(title: "Quit Taskly", action: #selector(quitApp), keyEquivalent: "q"))

            statusItem?.menu = menu
            statusItem?.button?.performClick(nil)
            statusItem?.menu = nil
        } else {
            NotchPanelController.shared.toggle()
        }
    }

    @objc private func togglePanel() {
        NotchPanelController.shared.toggle()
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

    private func updateStatusItemTitle(remaining: Int, isRunning: Bool) {
        guard let button = statusItem?.button else { return }
        if isRunning {
            let mins = remaining / 60
            let secs = remaining % 60
            button.title = String(format: " %02d:%02d", mins, secs)
            button.image = NSImage(systemSymbolName: "timer", accessibilityDescription: "Timer Running")
        } else {
            button.title = ""
            button.image = NSImage(systemSymbolName: "menubar.dock.rectangle", accessibilityDescription: "Taskly")
        }
    }

    public func applicationWillTerminate(_ notification: Notification) {
        HotKeyManager.shared.unregister()
        StorageManager.shared.saveNoteImmediately(AppState.shared.noteText)
        StorageManager.shared.saveTasks(AppState.shared.tasks)
        StorageManager.shared.updateSetting {
            $0.selectedTab = AppState.shared.currentTab.rawValue
            $0.lastTimerMinutes = TimerManager.shared.totalMinutes
            $0.isPinned = AppState.shared.isPinned
        }
    }
}
