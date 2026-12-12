import SwiftUI
import AppKit

public struct TimerView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var timerManager: TimerManager
    @State private var isEditingTime: Bool = false
    @State private var editableTimeString: String = ""
    @FocusState private var isTimeFieldFocused: Bool
    @State private var suppressBlurCommit: Bool = false

    // Hover states matching Figma variants (78:1208 Reset, 78:1104 Play/Pause, Preset Chips)
    @State private var isHoveringReset: Bool = false
    @State private var isHoveringPlayPause: Bool = false
    @State private var hoveredPresetId: String?

    private struct PresetItem: Identifiable {
        let label: String
        let minutes: Int
        var id: String { label }
    }

    // Exact 5 presets from updated Figma 78:914
    private let presets: [PresetItem] = [
        PresetItem(label: "25m", minutes: 25),
        PresetItem(label: "40m", minutes: 40),
        PresetItem(label: "1hr", minutes: 60),
        PresetItem(label: "2hrs", minutes: 120),
        PresetItem(label: "4hrs", minutes: 240)
    ]

    public init() {}

    /// Live active chip calculation:
    /// - While typing, parses the input on every keystroke; if the typed duration doesn't match a preset (e.g. `15m`),
    ///   all chips immediately turn off.
    /// - When idle/running, matches the timer's total duration against the preset list (e.g. `00:30:00` keeps all chips off).
    private var activePresetMinutes: Int? {
        if isEditingTime {
            guard let parsedSeconds = parseCustomDurationSeconds(editableTimeString),
                  parsedSeconds % 60 == 0 else {
                return nil
            }
            let mins = parsedSeconds / 60
            return presets.contains(where: { $0.minutes == mins }) ? mins : nil
        }

        guard timerManager.totalSeconds % 60 == 0 else { return nil }
        let mins = timerManager.totalSeconds / 60
        return presets.contains(where: { $0.minutes == mins }) ? mins : nil
    }

    public var body: some View {
        let palette = ThemePalette.palette(for: appState.theme)
        let activeMinutes = activePresetMinutes

        ZStack(alignment: .topTrailing) {
            // Centered Content Area (Figma 78:918)
            VStack(spacing: 23) {
                // Row 1: 5 Centered Preset Duration Chips (Figma 78:1067: gap 10pt)
                HStack(spacing: 10) {
                    ForEach(presets) { preset in
                        let isSelected = (activeMinutes == preset.minutes)
                        let isHovered = (hoveredPresetId == preset.id)

                        Button {
                            selectPreset(preset)
                        } label: {
                            Text(preset.label)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(isSelected ? palette.accentForeground : palette.textPrimary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .frame(height: 24)
                                .background(
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(isSelected ? palette.accent : palette.activePillHighlight)
                                        if isHovered {
                                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                .fill(isSelected ? NotchTheme.primaryHoverOverlay : NotchTheme.secondaryHoverOverlay)
                                        }
                                    }
                                )
                                .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .onHover { hovering in
                            withAnimation(.easeInOut(duration: 0.12)) {
                                hoveredPresetId = hovering ? preset.id : (hoveredPresetId == preset.id ? nil : hoveredPresetId)
                            }
                        }
                    }
                }
                .padding(.top, 24)

                // Row 2: Borderless HH:MM:SS Readout + Circular Orange Play/Pause Chip (Figma 78:1268 & 78:1104)
                HStack(spacing: 12) {
                    ZStack {
                        if isEditingTime {
                            TextField("", text: $editableTimeString)
                                .textFieldStyle(.plain)
                                .font(.system(size: 40, weight: .regular))
                                .monospacedDigit()
                                .multilineTextAlignment(.center)
                                .foregroundColor(palette.textPrimary)
                                .tint(palette.accent)
                                .accentColor(palette.accent)
                                .frame(width: 184, height: 50)
                                .focused($isTimeFieldFocused)
                                .onSubmit {
                                    commitCustomTime()
                                }
                                .onExitCommand {
                                    cancelEditingTime()
                                }
                        } else {
                            Text(timerManager.formattedHMS)
                                .font(.system(size: 40, weight: .regular))
                                .monospacedDigit()
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .foregroundColor(palette.textPrimary)
                                .frame(width: 184, height: 50, alignment: .center)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    beginEditingTime()
                                }
                                .tasklyTooltip("Click to edit", edge: .top)
                        }
                    }
                    .frame(width: 184, height: 50)

                    // Circular Orange Play / Pause Button (Figma 78:1104: 32x32, #FF892C + 20% black hover overlay)
                    Button(action: {
                        if isEditingTime {
                            commitCustomTime()
                        }
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                            timerManager.toggle()
                        }
                    }) {
                        ZStack {
                            Circle()
                                .fill(palette.accent)
                                .frame(width: 32, height: 32)

                            if isHoveringPlayPause {
                                Circle()
                                    .fill(NotchTheme.primaryHoverOverlay)
                                    .frame(width: 32, height: 32)
                            }

                            TasklyIcon(
                                timerManager.isRunning ? "Controls/pause" : "Controls/play",
                                fallback: timerManager.isRunning ? "pause.fill" : "play.fill",
                                size: 20,
                                isTemplate: true,
                                preserveIntrinsicSize: true
                            )
                            .foregroundColor(palette.accentForeground)
                        }
                        .frame(width: 32, height: 32)
                        .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .onHover { hovering in
                        withAnimation(.easeInOut(duration: 0.12)) {
                            isHoveringPlayPause = hovering
                        }
                    }
                    .accessibilityLabel(timerManager.isRunning ? "Pause timer" : "Start timer")
                    .tasklyTooltip(timerManager.isRunning ? "Pause" : "Start", edge: .top)
                }

                Spacer(minLength: 0)
            }
            .padding(.top, appState.activeTopInset)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .onTapGesture {
                if isEditingTime {
                    commitCustomTime()
                }
            }

            // Top-Right Reset Pill Button (Figma 78:1208: Enabled / Hovered with 90° icon rotation & rgba(135,135,135,0.5) overlay)
            Button(action: {
                if isEditingTime {
                    cancelEditingTime()
                }
                withAnimation(.easeInOut(duration: 0.15)) {
                    timerManager.reset()
                }
            }) {
                HStack(spacing: 4) {
                    TasklyIcon(
                        "Controls/reset",
                        fallback: "arrow.counterclockwise",
                        size: 20,
                        isTemplate: true,
                        preserveIntrinsicSize: true
                    )
                    .rotationEffect(.degrees(isHoveringReset ? 90 : 0))

                    Text("Reset")
                        .font(.system(size: 13, weight: .medium))
                }
                .foregroundColor(palette.textPrimary)
                .padding(.leading, 6)
                .padding(.trailing, 8)
                .padding(.vertical, 2)
                .frame(height: 24)
                .background(
                    ZStack {
                        Capsule()
                            .fill(palette.activePillHighlight)
                        if isHoveringReset {
                            Capsule()
                                .fill(NotchTheme.secondaryHoverOverlay)
                        }
                    }
                )
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                withAnimation(.spring(response: 0.22, dampingFraction: 0.78)) {
                    isHoveringReset = hovering
                }
            }
            .padding(.top, 5)
            .padding(.trailing, 5)
            .tasklyTooltip("Reset timer", edge: .bottomTrailing)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onChange(of: isTimeFieldFocused) { focused in
            if !focused && isEditingTime && !suppressBlurCommit {
                commitCustomTime()
            }
        }
        .onDisappear {
            if isEditingTime {
                commitCustomTime()
            }
        }
        .onChange(of: appState.isPanelOpen) { isOpen in
            if !isOpen {
                if isEditingTime {
                    cancelEditingTime()
                }
                isHoveringReset = false
                isHoveringPlayPause = false
                hoveredPresetId = nil
            }
        }
    }

    // MARK: - Input & Preset Actions
    private func beginEditingTime() {
        timerManager.pause()
        editableTimeString = timerManager.formattedHMS
        isEditingTime = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
            isTimeFieldFocused = true
        }
    }

    private func selectPreset(_ preset: PresetItem) {
        suppressBlurCommit = true
        isEditingTime = false
        isTimeFieldFocused = false
        NSApp.keyWindow?.makeFirstResponder(nil)

        withAnimation(.spring(response: 0.25, dampingFraction: 0.78)) {
            timerManager.setMinutes(preset.minutes)
        }

        DispatchQueue.main.async {
            suppressBlurCommit = false
        }
    }

    private func commitCustomTime() {
        guard isEditingTime else { return }
        if let seconds = parseCustomDurationSeconds(editableTimeString) {
            withAnimation(.easeInOut(duration: 0.15)) {
                timerManager.setDuration(seconds: seconds)
            }
        }
        isEditingTime = false
        isTimeFieldFocused = false
        NSApp.keyWindow?.makeFirstResponder(nil)
    }

    private func cancelEditingTime() {
        suppressBlurCommit = true
        isEditingTime = false
        isTimeFieldFocused = false
        NSApp.keyWindow?.makeFirstResponder(nil)
        DispatchQueue.main.async {
            suppressBlurCommit = false
        }
    }

    /// Parses user timer input such as `15m`, `15min`, `1hr`, `2hrs`, `1.5h`, `90s`, `00:15:00`, `15:30`, or plain minutes `15`.
    private func parseCustomDurationSeconds(_ text: String) -> Int? {
        let clean = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: " ", with: "")
        guard !clean.isEmpty else { return nil }

        // Combined format like "1h30m" or "1hr30m"
        if let regex = try? NSRegularExpression(pattern: #"^(?:(\d+(?:\.\d+)?)(?:hrs|hr|h))?(?:(\d+(?:\.\d+)?)(?:mins|min|m))?(?:(\d+)(?:secs|sec|s))?$"#),
           let match = regex.firstMatch(in: clean, range: NSRange(location: 0, length: (clean as NSString).length)) {
            let ns = clean as NSString
            let hStr = match.range(at: 1).location != NSNotFound ? ns.substring(with: match.range(at: 1)) : nil
            let mStr = match.range(at: 2).location != NSNotFound ? ns.substring(with: match.range(at: 2)) : nil
            let sStr = match.range(at: 3).location != NSNotFound ? ns.substring(with: match.range(at: 3)) : nil

            if hStr != nil || mStr != nil || sStr != nil {
                var total = 0
                if let hStr, let h = Double(hStr) { total += Int(round(h * 3600)) }
                if let mStr, let m = Double(mStr) { total += Int(round(m * 60)) }
                if let sStr, let s = Int(sStr) { total += s }
                return total > 0 ? total : nil
            }
        }

        // Colon format: HH:MM:SS or MM:SS
        if clean.contains(":") {
            let parts = clean.split(separator: ":").compactMap { Int($0) }
            if parts.count == 3 {
                let total = (parts[0] * 3600) + (parts[1] * 60) + parts[2]
                return total > 0 ? total : nil
            } else if parts.count == 2 {
                let total = (parts[0] * 60) + parts[1]
                return total > 0 ? total : nil
            }
        }

        // Plain number -> interpreted as minutes (e.g. "15" -> 15m)
        if let plainMinutes = Double(clean), plainMinutes > 0 {
            return Int(round(plainMinutes * 60))
        }

        return nil
    }
}
