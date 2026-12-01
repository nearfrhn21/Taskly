import SwiftUI

public struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    public var onClose: (() -> Void)?

    public init(onClose: (() -> Void)? = nil) {
        self.onClose = onClose
    }

    public var body: some View {
        let palette = ThemePalette.palette(for: appState.theme)

        VStack(spacing: 0) {
            // Modal Title Bar (draggable via window background)
            HStack {
                HStack(spacing: 8) {
                    ZStack {
                        Image(systemName: "hexagon")
                            .font(.system(size: 14, weight: .semibold))
                        Circle()
                            .stroke(lineWidth: 1.3)
                            .frame(width: 5, height: 5)
                    }
                    .foregroundColor(NotchTheme.orange)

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
                            .fill(palette.surfaceHighlight)
                            .frame(width: 24, height: 24)
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                    }
                    .frame(width: 30, height: 30)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Close Settings (Esc)")
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 10)

            Divider().background(palette.divider)

            // Settings Content
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    // APPEARANCE
                    VStack(alignment: .leading, spacing: 8) {
                        sectionHeader("APPEARANCE", palette: palette)

                        HStack {
                            Text("Theme")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(palette.textPrimary)

                            Spacer()

                            HStack(spacing: 4) {
                                ForEach(AppTheme.allCases) { themeOption in
                                    let isSelected = (appState.theme == themeOption)
                                    Text(themeOption.displayName)
                                        .font(.system(size: 11.5, weight: isSelected ? .semibold : .regular))
                                        .foregroundColor(isSelected ? .white : palette.textSecondary)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(
                                            Capsule()
                                                .fill(isSelected ? NotchTheme.orange : palette.surfaceHighlight)
                                        )
                                        .contentShape(Rectangle())
                                        .onTapGesture {
                                            withAnimation(.easeInOut(duration: 0.15)) {
                                                appState.theme = themeOption
                                            }
                                        }
                                }
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(palette.isLight ? Color.black.opacity(0.04) : Color.white.opacity(0.06))
                        )
                    }

                    // SOUNDS
                    VStack(alignment: .leading, spacing: 8) {
                        sectionHeader("SOUNDS", palette: palette)

                        VStack(spacing: 0) {
                            settingToggleRow(
                                title: "Task marked as done",
                                isOn: $appState.soundOnTaskComplete,
                                palette: palette
                            ) { enabled in
                                if enabled { SoundManager.shared.playTaskComplete() }
                            }

                            Divider().background(palette.divider).padding(.horizontal, 12)

                            settingToggleRow(
                                title: "Copying from notes",
                                isOn: $appState.soundOnNotesCopy,
                                palette: palette
                            ) { enabled in
                                if enabled { SoundManager.shared.playNotesCopy() }
                            }

                            Divider().background(palette.divider).padding(.horizontal, 12)

                            settingToggleRow(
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
                            settingToggleRow(
                                title: "Allow copy & paste items",
                                isOn: $appState.allowCopyPasteItems,
                                palette: palette
                            )

                            Divider().background(palette.divider).padding(.horizontal, 12)

                            settingToggleRow(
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
                }
                .padding(18)
            }
        }
        .frame(width: 400, height: 350)
        .background(
            ZStack {
                if palette.isLiquidGlass {
                    LiquidGlassBackdrop()
                    Rectangle().fill(.ultraThinMaterial).opacity(0.55)
                    palette.panelBackground
                    NotchTheme.liquidGlassSheen
                } else {
                    palette.panelBackground
                }
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            Group {
                if palette.isLiquidGlass {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(NotchTheme.liquidGlassBorder, lineWidth: 0.8)
                } else {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(palette.borderColor, lineWidth: 0.75)
                }
            }
        )
        .shadow(color: Color.black.opacity(palette.isLight ? 0.16 : 0.32), radius: 16, x: 0, y: 8)
        .shadow(color: Color.black.opacity(palette.isLight ? 0.06 : 0.14), radius: 4, x: 0, y: 2)
        .padding(24)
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
    private func settingToggleRow(
        title: String,
        isOn: Binding<Bool>,
        palette: ThemePalette,
        onChange: ((Bool) -> Void)? = nil
    ) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 13, weight: .regular))
                .foregroundColor(palette.textPrimary)

            Spacer()

            ZStack(alignment: isOn.wrappedValue ? .trailing : .leading) {
                Capsule()
                    .fill(isOn.wrappedValue ? NotchTheme.orange : palette.surfaceHighlight)
                    .frame(width: 34, height: 18)

                Circle()
                    .fill(Color.white)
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
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }
}
