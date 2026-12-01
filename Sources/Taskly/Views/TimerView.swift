import SwiftUI

public struct TimerView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var timerManager: TimerManager
    @State private var isEditingTime: Bool = false
    @State private var editableTimeString: String = ""
    @FocusState private var isTimeFieldFocused: Bool
    @State private var isHoveringReadout: Bool = false

    private struct PresetItem: Identifiable {
        let label: String
        let minutes: Int
        var id: String { label }
    }

    private let presets: [PresetItem] = [
        PresetItem(label: "20m", minutes: 20),
        PresetItem(label: "40m", minutes: 40),
        PresetItem(label: "1 hr", minutes: 60),
        PresetItem(label: "2 hr", minutes: 120),
        PresetItem(label: "3 hr", minutes: 180),
        PresetItem(label: "4 hr", minutes: 240)
    ]

    public init() {}

    private var canReset: Bool {
        timerManager.isRunning || timerManager.remainingSeconds != timerManager.totalMinutes * 60
    }

    public var body: some View {
        let palette = ThemePalette.palette(for: appState.theme)

        VStack(alignment: .leading, spacing: 14) {
            // Top Row: Preset Duration Pills (20m, 40m, 1 hr, 2 hr, 3 hr, 4 hr)
            HStack(spacing: 8) {
                ForEach(presets) { preset in
                    let isSelected = (timerManager.totalMinutes == preset.minutes)

                    Text(preset.label)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(isSelected ? .white : palette.textPrimary.opacity(0.85))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(isSelected ? NotchTheme.orange : palette.surfaceHighlight)
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                                timerManager.setMinutes(preset.minutes)
                            }
                        }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)

            // Bottom Row: Digital Readout + Play/Pause Button + Reset Button
            HStack(spacing: 12) {
                // Time Readout with Inline Edit Affordance
                if isEditingTime {
                    TextField("", text: $editableTimeString)
                        .textFieldStyle(.plain)
                        .font(.system(size: 36, weight: .light, design: .default))
                        .monospacedDigit()
                        .foregroundColor(palette.textPrimary)
                        .frame(width: 140)
                        .padding(.horizontal, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(NotchTheme.orange, lineWidth: 1.5)
                        )
                        .focused($isTimeFieldFocused)
                        .onSubmit {
                            commitCustomTime()
                        }
                } else {
                    HStack(spacing: 4) {
                        Text(timerManager.formattedTime)
                            .font(.system(size: 38, weight: .light, design: .default))
                            .monospacedDigit()
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .foregroundColor(palette.textPrimary)

                        if isHoveringReadout {
                            Image(systemName: "pencil")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(palette.textTertiary)
                                .transition(.opacity)
                        }
                    }
                    .padding(.horizontal, 4)
                    .padding(.vertical, 2)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(isHoveringReadout ? palette.divider : Color.clear, lineWidth: 1)
                    )
                    .contentShape(Rectangle())
                    .onHover { hovering in
                        withAnimation(.easeInOut(duration: 0.15)) {
                            isHoveringReadout = hovering
                        }
                    }
                    .onTapGesture {
                        editableTimeString = timerManager.formattedTime
                        isEditingTime = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                            isTimeFieldFocused = true
                        }
                    }
                    .help("Click to edit time directly")
                }

                // Circular Orange Play / Pause Button
                Button(action: {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                        timerManager.toggle()
                    }
                }) {
                    ZStack {
                        Circle()
                            .fill(NotchTheme.orange)
                            .frame(width: 32, height: 32)
                            .shadow(color: NotchTheme.orange.opacity(0.35), radius: 3)

                        Image(systemName: timerManager.isRunning ? "pause.fill" : "play.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .offset(x: timerManager.isRunning ? 0 : 1)
                    }
                }
                .buttonStyle(.plain)
                .frame(width: 36, height: 36)
                .contentShape(Rectangle())

                Spacer()

                // Frameless "Reset" Button (outline removed)
                Button(action: {
                    if canReset {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            timerManager.reset()
                        }
                    }
                }) {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 13, weight: .regular))
                        Text("Reset")
                            .font(.system(size: 14, weight: .regular))

                        if canReset {
                            Circle()
                                .fill(NotchTheme.orange)
                                .frame(width: 5, height: 5)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .foregroundColor(canReset ? palette.textPrimary : palette.textTertiary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
                .disabled(!canReset)
                .contentShape(Rectangle())
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
        }
    }

    private func commitCustomTime() {
        if let minutes = parseCustomTime(editableTimeString) {
            timerManager.setMinutes(minutes)
        }
        isEditingTime = false
    }

    private func parseCustomTime(_ text: String) -> Int? {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !clean.isEmpty else { return nil }

        if clean.hasSuffix("hr") || clean.hasSuffix("h") {
            let numStr = clean.replacingOccurrences(of: "hr", with: "").replacingOccurrences(of: "h", with: "")
            if let val = Double(numStr) {
                return Int(val * 60)
            }
        }

        if clean.hasSuffix("m") || clean.hasSuffix("min") {
            let numStr = clean.replacingOccurrences(of: "min", with: "").replacingOccurrences(of: "m", with: "")
            if let val = Int(numStr) {
                return val
            }
        }

        if clean.contains(":") {
            let parts = clean.split(separator: ":").compactMap { Int($0) }
            if parts.count == 3 {
                return (parts[0] * 60) + parts[1]
            } else if parts.count == 2 {
                return parts[0]
            }
        }

        if let plain = Int(clean) {
            return plain
        }

        return nil
    }
}
