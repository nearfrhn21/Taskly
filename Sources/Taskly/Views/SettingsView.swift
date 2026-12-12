import SwiftUI
import AppKit

public struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var calendarManager: CalendarManager
    public var onClose: (() -> Void)?

    @State private var isThemeMenuOpen: Bool = false
    @State private var hoveredThemeOption: AppTheme?
    @State private var isHoveringThemeButton: Bool = false
    @State private var hoveredLocationOption: PanelLocation?
    @State private var isConfirmingUnsync: Bool = false
    @State private var isConfirmingClearData: Bool = false
    @State private var didClearDataRecently: Bool = false

    @State private var isHoveringUnsync: Bool = false
    @State private var isHoveringSync: Bool = false
    @State private var isHoveringClearData: Bool = false
    @State private var isHoveringQuit: Bool = false
    @State private var isHoveringClose: Bool = false

    public init(onClose: (() -> Void)? = nil) {
        self.onClose = onClose
    }

    public var body: some View {
        let palette = ThemePalette.palette(for: appState.theme)

        ZStack(alignment: .topTrailing) {
            VStack(spacing: 0) {
            // Modal Title Bar (draggable via window background)
            HStack {
                HStack(spacing: 8) {
                    switch palette.theme {
                    case .spiderVerse:
                        ZStack {
                            SpiderEmblemShape()
                                .fill(NotchTheme.spiderCyan.opacity(0.65))
                                .offset(x: -1, y: 0)
                            SpiderEmblemShape()
                                .fill(palette.accent)
                        }
                        .frame(width: 17, height: 19)
                    case .dark, .light:
                        TasklyIcon(
                            "Navigation/settings",
                            fallback: "hexagon",
                            size: 18,
                            isTemplate: true
                        )
                        .foregroundColor(palette.accent)
                    }

                    Text("Settings")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(palette.textPrimary)
                }

                Spacer()

                Button(action: {
                    onClose?()
                }) {
                    ZStack {
                        Circle()
                            .fill(isHoveringClose ? palette.activePillHighlight : palette.surfaceHighlight)
                            .frame(width: 24, height: 24)

                        TasklyIcon(
                            "Controls/close",
                            fallback: "xmark",
                            size: 15,
                            isTemplate: true
                        )
                        .foregroundColor(isHoveringClose ? palette.textPrimary : palette.iconMuted)
                    }
                    .frame(width: 30, height: 30)
                    .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .onHover { hovering in
                    isHoveringClose = hovering
                }
                .help("Close Settings (Esc)")
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 10)

            Rectangle()
                .fill(palette.divider)
                .frame(height: 1)

            // Settings Content
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    // APPEARANCE
                    VStack(alignment: .leading, spacing: 8) {
                        sectionHeader("APPEARANCE", palette: palette)

                        VStack(spacing: 0) {
                            HStack(spacing: 10) {
                                settingSystemIcon("paintpalette", palette: palette)

                                Text("Theme")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(palette.textPrimary)

                                Spacer()

                                Button(action: {
                                    withAnimation(.easeInOut(duration: 0.14)) {
                                        isThemeMenuOpen.toggle()
                                    }
                                }) {
                                    HStack(spacing: 6) {
                                        themeOptionIcon(for: appState.theme, color: palette.accent)

                                        Text(appState.theme.displayName)
                                            .font(.system(size: 12.5, weight: .medium))
                                            .foregroundColor(palette.textPrimary)

                                        Image(systemName: isThemeMenuOpen ? "chevron.up" : "chevron.down")
                                            .font(.system(size: 9.5, weight: .medium))
                                            .foregroundColor(palette.iconMuted)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                .fill(palette.activePillHighlight)
                                            if isHoveringThemeButton || isThemeMenuOpen {
                                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                    .fill(NotchTheme.secondaryHoverOverlay.opacity(0.6))
                                            }
                                        }
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .stroke(isThemeMenuOpen ? palette.accent.opacity(0.75) : palette.cardBorder, lineWidth: 0.8)
                                    )
                                    .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                }
                                .buttonStyle(.plain)
                                .onHover { hovering in
                                    isHoveringThemeButton = hovering
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)

                            rowDivider(palette: palette)

                            // Location Segmented Picker (Notch | Dock | Floating)
                            HStack(spacing: 10) {
                                settingSystemIcon("macwindow.on.rectangle", palette: palette)

                                Text("Location")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(palette.textPrimary)

                                Spacer(minLength: 6)

                                HStack(spacing: 2) {
                                    ForEach(PanelLocation.allCases) { location in
                                        let isSelected = (appState.panelLocation == location)
                                        let isHovered = (hoveredLocationOption == location)

                                        Button(action: {
                                            withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                                                appState.panelLocation = location
                                            }
                                        }) {
                                            HStack(spacing: 4) {
                                                Image(systemName: location.systemImage)
                                                    .font(.system(size: 10.5, weight: .medium))
                                                Text(location.displayName)
                                                    .font(.system(size: 11.5, weight: isSelected ? .semibold : .medium))
                                            }
                                            .foregroundColor(
                                                isSelected
                                                    ? palette.accentForeground
                                                    : (isHovered ? palette.textPrimary : palette.textSecondary)
                                            )
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4.5)
                                            .background(
                                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                    .fill(
                                                        isSelected
                                                            ? palette.accent
                                                            : (isHovered ? palette.activePillHighlight : Color.clear)
                                                    )
                                            )
                                            .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                        }
                                        .buttonStyle(.plain)
                                        .onHover { hovering in
                                            withAnimation(.easeInOut(duration: 0.1)) {
                                                hoveredLocationOption = hovering ? location : (hoveredLocationOption == location ? nil : hoveredLocationOption)
                                            }
                                        }
                                        .help(locationTooltip(for: location))
                                    }
                                }
                                .padding(2.5)
                                .background(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(palette.isLight ? Color.black.opacity(0.06) : Color.black.opacity(0.32))
                                )
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                        }
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(palette.isLight ? Color.black.opacity(0.04) : Color.white.opacity(0.06))
                        )
                    }

                    // SOUNDS (linear Figma SVG icons matching Tasks, Notes, Timer)
                    VStack(alignment: .leading, spacing: 8) {
                        sectionHeader("SOUNDS", palette: palette)

                        VStack(spacing: 0) {
                            settingSVGIconToggleRow(
                                iconPath: "Navigation/task-active",
                                fallback: "checkmark.circle",
                                title: "Task marked as done",
                                isOn: $appState.soundOnTaskComplete,
                                palette: palette
                            ) { enabled in
                                if enabled { SoundManager.shared.playTaskComplete() }
                            }

                            rowDivider(palette: palette)

                            settingSVGIconToggleRow(
                                iconPath: "Controls/copy",
                                fallback: "square.on.square",
                                title: "Copying from notes",
                                isOn: $appState.soundOnNotesCopy,
                                palette: palette
                            ) { enabled in
                                if enabled { SoundManager.shared.playNotesCopy() }
                            }

                            rowDivider(palette: palette)

                            settingSVGIconToggleRow(
                                iconPath: "Navigation/timer",
                                fallback: "stopwatch",
                                title: "Timer finished",
                                isOn: $appState.soundOnTimerFinish,
                                palette: palette
                            ) { enabled in
                                if enabled { SoundManager.shared.playTimerFinish() }
                            }
                        }
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(palette.isLight ? Color.black.opacity(0.04) : Color.white.opacity(0.06))
                        )
                    }

                    // GENERAL
                    VStack(alignment: .leading, spacing: 8) {
                        sectionHeader("GENERAL", palette: palette)

                        VStack(spacing: 0) {
                            settingSystemIconToggleRow(
                                icon: "doc.on.clipboard",
                                title: "Allow copy & paste items",
                                isOn: $appState.allowCopyPasteItems,
                                palette: palette
                            )

                            rowDivider(palette: palette)

                            settingSystemIconToggleRow(
                                icon: "power",
                                title: "Open app at startup",
                                isOn: $appState.launchAtLogin,
                                palette: palette
                            )
                        }
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(palette.isLight ? Color.black.opacity(0.04) : Color.white.opacity(0.06))
                        )
                    }

                    // DATA & PRIVACY (Calendar Unsync + Clear All Local Data)
                    VStack(alignment: .leading, spacing: 8) {
                        sectionHeader("DATA & PRIVACY", palette: palette)

                        VStack(spacing: 0) {
                            // Calendar Sync / Unsync Row
                            HStack(spacing: 10) {
                                settingSVGIcon("Navigation/calendar", fallback: "calendar", palette: palette)

                                VStack(alignment: .leading, spacing: 1) {
                                    Text("Calendar sync")
                                        .font(.system(size: 13, weight: .regular))
                                        .foregroundColor(palette.textPrimary)

                                    Text(calendarManager.hasPermission ? "Connected to Apple Calendar" : "Not synced")
                                        .font(.system(size: 11, weight: .regular))
                                        .foregroundColor(palette.textTertiary)
                                }

                                Spacer()

                                if calendarManager.hasPermission {
                                    if isConfirmingUnsync {
                                        HStack(spacing: 6) {
                                            actionPill(
                                                title: "Cancel",
                                                isDestructive: false,
                                                isPrimary: false,
                                                isHovered: false,
                                                palette: palette
                                            ) {
                                                withAnimation(.easeInOut(duration: 0.15)) {
                                                    isConfirmingUnsync = false
                                                }
                                            }

                                            actionPill(
                                                title: "Unsync",
                                                isDestructive: true,
                                                isPrimary: false,
                                                isHovered: false,
                                                palette: palette
                                            ) {
                                                withAnimation(.easeInOut(duration: 0.15)) {
                                                    calendarManager.unsyncCalendar()
                                                    isConfirmingUnsync = false
                                                }
                                            }
                                        }
                                        .transition(.scale(scale: 0.94).combined(with: .opacity))
                                    } else {
                                        actionPill(
                                            title: "Unsync",
                                            isDestructive: false,
                                            isPrimary: false,
                                            isHovered: isHoveringUnsync,
                                            palette: palette
                                        ) {
                                            withAnimation(.easeInOut(duration: 0.15)) {
                                                isConfirmingUnsync = true
                                                isConfirmingClearData = false
                                            }
                                        }
                                        .onHover { hovering in
                                            isHoveringUnsync = hovering
                                        }
                                        .help("Disconnect Apple Calendar from Taskly")
                                    }
                                } else {
                                    actionPill(
                                        title: calendarManager.permissionDenied ? "Privacy" : "Sync",
                                        isDestructive: false,
                                        isPrimary: true,
                                        isHovered: isHoveringSync,
                                        palette: palette
                                    ) {
                                        if calendarManager.permissionDenied {
                                            calendarManager.openCalendarSettings()
                                        } else {
                                            calendarManager.requestPermission()
                                        }
                                    }
                                    .onHover { hovering in
                                        isHoveringSync = hovering
                                    }
                                    .help(calendarManager.permissionDenied ? "Open macOS Calendar Privacy Settings" : "Sync Apple Calendar")
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)

                            rowDivider(palette: palette)

                            // Clear All Local Data Row
                            HStack(spacing: 10) {
                                settingSVGIcon(
                                    isHoveringClearData ? "Controls/clear-hover" : "Controls/clear",
                                    fallback: "trash",
                                    palette: palette
                                )

                                VStack(alignment: .leading, spacing: 1) {
                                    Text("Clear all data")
                                        .font(.system(size: 13, weight: .regular))
                                        .foregroundColor(palette.textPrimary)

                                    Text("Tasks, notes, board & calendar sync")
                                        .font(.system(size: 11, weight: .regular))
                                        .foregroundColor(palette.textTertiary)
                                }

                                Spacer()

                                if didClearDataRecently {
                                    Text("Cleared")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(palette.accent)
                                        .padding(.horizontal, 8)
                                        .frame(height: 24)
                                        .background(Capsule().fill(palette.accent.opacity(0.14)))
                                        .transition(.opacity)
                                } else if isConfirmingClearData {
                                    HStack(spacing: 6) {
                                        actionPill(
                                            title: "Cancel",
                                            isDestructive: false,
                                            isPrimary: false,
                                            isHovered: false,
                                            palette: palette
                                        ) {
                                            withAnimation(.easeInOut(duration: 0.15)) {
                                                isConfirmingClearData = false
                                            }
                                        }

                                        actionPill(
                                            title: "Clear",
                                            isDestructive: true,
                                            isPrimary: false,
                                            isHovered: false,
                                            palette: palette
                                        ) {
                                            performClearAllData()
                                        }
                                    }
                                    .transition(.scale(scale: 0.94).combined(with: .opacity))
                                } else {
                                    actionPill(
                                        title: "Clear",
                                        isDestructive: false,
                                        isPrimary: false,
                                        isHovered: isHoveringClearData,
                                        palette: palette
                                    ) {
                                        withAnimation(.easeInOut(duration: 0.15)) {
                                            isConfirmingClearData = true
                                            isConfirmingUnsync = false
                                        }
                                    }
                                    .onHover { hovering in
                                        isHoveringClearData = hovering
                                    }
                                    .help("Clear all local Taskly data")
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                        }
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(palette.isLight ? Color.black.opacity(0.04) : Color.white.opacity(0.06))
                        )
                    }

                    // Quit Taskly (lives at the end of the scroll content, away from the window edge)
                    Button(action: {
                        NSApplication.shared.terminate(nil)
                    }) {
                        HStack(spacing: 10) {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                                .font(.system(size: 14, weight: .regular))
                                .foregroundColor(NotchTheme.weekendRed)
                                .frame(width: 20, height: 20)

                            Text("Quit Taskly")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(NotchTheme.weekendRed)

                            Spacer()

                            Text("⌘Q")
                                .font(.system(size: 11, weight: .regular))
                                .foregroundColor(palette.textTertiary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(
                                    isHoveringQuit
                                        ? NotchTheme.weekendRed.opacity(0.10)
                                        : (palette.isLight ? Color.black.opacity(0.04) : Color.white.opacity(0.06))
                                )
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .onHover { hovering in
                        withAnimation(.easeInOut(duration: 0.12)) {
                            isHoveringQuit = hovering
                        }
                    }
                    .padding(.top, 2)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
            }
            .contentShape(Rectangle())
            }

            // Floating Theme Dropdown Overlay (always above ScrollView & sections, tap-outside dismiss)
            if isThemeMenuOpen {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.14)) {
                            isThemeMenuOpen = false
                        }
                    }

                VStack(spacing: 2) {
                    ForEach(AppTheme.allCases) { themeOption in
                        let isSelected = (appState.theme == themeOption)
                        let isHovered = (hoveredThemeOption == themeOption)

                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                appState.theme = themeOption
                                isThemeMenuOpen = false
                            }
                            SoundManager.shared.playThemePreview(for: themeOption)
                        }) {
                            HStack(spacing: 8) {
                                themeOptionIcon(for: themeOption, color: isSelected ? palette.accent : palette.iconMuted)
                                    .frame(width: 18)

                                Text(themeOption.displayName)
                                    .font(.system(size: 12.5, weight: isSelected ? .medium : .regular))
                                    .foregroundColor(palette.textPrimary)

                                Spacer(minLength: 8)

                                if isSelected {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10.5, weight: .semibold))
                                        .foregroundColor(palette.accent)
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(isHovered ? palette.activePillHighlight : Color.clear)
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .onHover { hovering in
                            hoveredThemeOption = hovering ? themeOption : (hoveredThemeOption == themeOption ? nil : hoveredThemeOption)
                        }
                    }
                }
                .padding(4)
                .frame(width: 174)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(palette.isLight ? Color(red: 0.98, green: 0.98, blue: 0.99) : Color(red: 0.11, green: 0.11, blue: 0.12))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(palette.cardBorder, lineWidth: 0.8)
                )
                .shadow(color: Color.black.opacity(palette.isLight ? 0.10 : 0.28), radius: 10, x: 0, y: 4)
                .padding(.top, 126)
                .padding(.trailing, 30)
                .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .topTrailing)))
            }
        }
        .frame(width: 400, height: 504)
        .background(
            ZStack {
                // Always keep an opaque, hit-testable base so scrollWheel and clicks never fall through transparent NSPanel
                palette.panelBackground

                switch palette.theme {
                case .spiderVerse:
                    SpiderVerseSettingsBackdrop()
                case .dark, .light:
                    EmptyView()
                }
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(palette.borderColor, lineWidth: 0.75)
        )
        .shadow(color: Color.black.opacity(palette.isLight ? 0.11 : 0.26), radius: 12, x: 0, y: 5)
        .padding(28)
        .onDisappear {
            isThemeMenuOpen = false
            isConfirmingUnsync = false
            isConfirmingClearData = false
        }
    }

    private func locationTooltip(for location: PanelLocation) -> String {
        switch location {
        case .notch:
            return "Anchor to the top display notch / menu bar"
        case .dock:
            return "Embed Taskly in the macOS Dock (click the Dock icon to open)"
        case .floating:
            return "Draggable always-on-top card (stays open; toggle with ⌥Space)"
        }
    }

    private func performClearAllData() {
        withAnimation(.easeInOut(duration: 0.15)) {
            appState.clearAllLocalData()
            isConfirmingClearData = false
            didClearDataRecently = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation(.easeOut(duration: 0.2)) {
                didClearDataRecently = false
            }
        }
    }

    @ViewBuilder
    private func themeOptionIcon(for theme: AppTheme, color: Color) -> some View {
        switch theme {
        case .dark:
            Image(systemName: "moon")
                .font(.system(size: 12, weight: .regular))
                .foregroundColor(color)
        case .light:
            Image(systemName: "sun.max")
                .font(.system(size: 12, weight: .regular))
                .foregroundColor(color)
        case .spiderVerse:
            SpiderEmblemShape()
                .fill(color)
                .frame(width: 13, height: 14)
        }
    }

    @ViewBuilder
    private func rowDivider(palette: ThemePalette) -> some View {
        Rectangle()
            .fill(palette.divider)
            .frame(height: 1)
            .padding(.horizontal, 12)
    }

    @ViewBuilder
    private func settingSystemIcon(_ systemName: String, palette: ThemePalette) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 14, weight: .regular))
            .foregroundColor(palette.iconMuted)
            .frame(width: 20, height: 20, alignment: .center)
    }

    @ViewBuilder
    private func settingSVGIcon(_ path: String, fallback: String, palette: ThemePalette) -> some View {
        TasklyIcon(
            path,
            fallback: fallback,
            size: 16,
            isTemplate: true
        )
        .foregroundColor(palette.iconMuted)
        .frame(width: 20, height: 20, alignment: .center)
    }

    @ViewBuilder
    private func sectionHeader(_ text: String, palette: ThemePalette) -> some View {
        Text(text)
            .font(.system(size: 10.5, weight: .semibold))
            .tracking(0.8)
            .foregroundColor(palette.textTertiary)
            .padding(.leading, 4)
    }

    @ViewBuilder
    private func actionPill(
        title: String,
        isDestructive: Bool,
        isPrimary: Bool,
        isHovered: Bool,
        palette: ThemePalette,
        action: @escaping () -> Void
    ) -> some View {
        let baseFill: Color = isDestructive
            ? NotchTheme.weekendRed
            : (isPrimary ? palette.accent : palette.activePillHighlight)
        let textColor: Color = isDestructive
            ? .white
            : (isPrimary ? palette.accentForeground : palette.textPrimary)

        Button(action: action) {
            Text(title)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundColor(textColor)
                .padding(.horizontal, 10)
                .frame(height: 24)
                .background(
                    ZStack {
                        Capsule().fill(baseFill)
                        if isHovered {
                            Capsule().fill((isDestructive || isPrimary) ? NotchTheme.primaryHoverOverlay : NotchTheme.secondaryHoverOverlay)
                        }
                    }
                )
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func settingSystemIconToggleRow(
        icon: String,
        title: String,
        isOn: Binding<Bool>,
        palette: ThemePalette,
        onChange: ((Bool) -> Void)? = nil
    ) -> some View {
        HStack(spacing: 10) {
            settingSystemIcon(icon, palette: palette)

            Text(title)
                .font(.system(size: 13, weight: .regular))
                .foregroundColor(palette.textPrimary)

            Spacer()

            toggleControl(isOn: isOn, palette: palette, onChange: onChange)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private func settingSVGIconToggleRow(
        iconPath: String,
        fallback: String,
        title: String,
        isOn: Binding<Bool>,
        palette: ThemePalette,
        onChange: ((Bool) -> Void)? = nil
    ) -> some View {
        HStack(spacing: 10) {
            settingSVGIcon(iconPath, fallback: fallback, palette: palette)

            Text(title)
                .font(.system(size: 13, weight: .regular))
                .foregroundColor(palette.textPrimary)

            Spacer()

            toggleControl(isOn: isOn, palette: palette, onChange: onChange)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private func toggleControl(
        isOn: Binding<Bool>,
        palette: ThemePalette,
        onChange: ((Bool) -> Void)? = nil
    ) -> some View {
        ZStack(alignment: isOn.wrappedValue ? .trailing : .leading) {
            Capsule()
                .fill(isOn.wrappedValue ? palette.accent : palette.surfaceHighlight)
                .frame(width: 34, height: 18)

            Circle()
                .fill(isOn.wrappedValue && palette.usesDarkToggleThumb ? palette.accentForeground : Color.white)
                .frame(width: 14, height: 14)
                .padding(2)
                .shadow(color: Color.black.opacity(0.2), radius: 1, x: 0, y: 1)
        }
        .frame(width: 40, height: 26)
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.spring(response: 0.22, dampingFraction: 0.78)) {
                isOn.wrappedValue.toggle()
            }
            onChange?(isOn.wrappedValue)
        }
    }
}
