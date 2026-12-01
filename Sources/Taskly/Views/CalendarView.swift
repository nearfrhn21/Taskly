import SwiftUI

public struct CalendarView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var calendarManager: CalendarManager

    public init() {}

    private var formattedDateSubheader: String {
        let calendar = Calendar.current
        let date = calendarManager.selectedDate
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM yyyy"
        let dateString = formatter.string(from: date)

        if calendar.isDateInToday(date) {
            return "Today, \(dateString)"
        } else if calendar.isDateInTomorrow(date) {
            return "Tomorrow, \(dateString)"
        } else if calendar.isDateInYesterday(date) {
            return "Yesterday, \(dateString)"
        } else {
            let weekdayFormatter = DateFormatter()
            weekdayFormatter.dateFormat = "EEEE"
            return "\(weekdayFormatter.string(from: date)), \(dateString)"
        }
    }

    public var body: some View {
        let palette = ThemePalette.palette(for: appState.theme)
        let isToday = Calendar.current.isDateInToday(calendarManager.selectedDate)

        ScrollViewReader { scrollProxy in
            VStack(alignment: .leading, spacing: 5) {
                // Month Header OUTSIDE on top of the date picker + Week Badge + Target Icon ◎
                HStack(spacing: 8) {
                    Text(calendarManager.selectedMonthYearTitle)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundColor(palette.textPrimary)

                    Text(calendarManager.weekLabel)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundColor(palette.textSecondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(palette.surfaceHighlight)
                        )

                    Spacer()

                    if !calendarManager.hasPermission {
                        Button(action: {
                            calendarManager.requestPermission()
                        }) {
                            Text("Sync")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(NotchTheme.orange)
                                .underline()
                                .padding(.trailing, 2)
                        }
                        .buttonStyle(.plain)
                    }

                    // Target icon button ◎ to jump & scroll back to today's date
                    Button(action: {
                        let today = calendarManager.todayDate
                        withAnimation(.easeInOut(duration: 0.22)) {
                            calendarManager.selectDate(today)
                            scrollProxy.scrollTo(today, anchor: .leading)
                        }
                    }) {
                        ZStack {
                            Circle()
                                .stroke(isToday ? palette.textTertiary : NotchTheme.orange, lineWidth: 1.3)
                                .frame(width: 14, height: 14)
                            Circle()
                                .stroke(isToday ? palette.textTertiary : NotchTheme.orange, lineWidth: 1.3)
                                .frame(width: 6, height: 6)
                        }
                        .frame(width: 26, height: 20)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help("Go to today's date")
                }
                .padding(.horizontal, 16)

                // Date Picker Strip (Dates ONLY — no month label inside tiles; scrollable -3m to +6m)
                HStack(spacing: 2) {
                    // Chevron Left: Previous Week (up to 3 months back)
                    Button(action: {
                        let target = calendarManager.goToPreviousWeek()
                        withAnimation(.easeInOut(duration: 0.22)) {
                            scrollProxy.scrollTo(target, anchor: .leading)
                        }
                    }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(calendarManager.canGoPreviousWeek ? palette.textPrimary : palette.textTertiary.opacity(0.4))
                            .frame(width: 24, height: 32)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(!calendarManager.canGoPreviousWeek)
                    .help("Previous Week")

                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(spacing: 3) {
                            ForEach(calendarManager.weekDays) { day in
                                let isSelected = Calendar.current.isDate(day.date, inSameDayAs: calendarManager.selectedDate)

                                VStack(spacing: 2) {
                                    Text("\(day.dayNumber)")
                                        .font(.system(size: 14, weight: isSelected ? .bold : .medium))
                                        .foregroundColor(
                                            day.isWeekend ? NotchTheme.weekendRed : palette.textPrimary
                                        )

                                    HStack(spacing: 2) {
                                        ForEach(0..<min(3, max(1, day.eventCount)), id: \.self) { _ in
                                            Circle()
                                                .fill(palette.textSecondary)
                                                .frame(width: 2.5, height: 2.5)
                                        }
                                    }
                                    .frame(height: 4)
                                    .opacity(day.hasEvents ? 1.0 : 0.0)
                                }
                                .frame(width: 55, height: 32)
                                .background(
                                    Group {
                                        if isSelected {
                                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                                .fill(palette.activePillHighlight)
                                        }
                                    }
                                )
                                .contentShape(Rectangle())
                                .id(day.id)
                                .onTapGesture {
                                    withAnimation(.easeInOut(duration: 0.15)) {
                                        calendarManager.selectDate(day.date)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 2)
                    }
                    .frame(height: 34)

                    // Chevron Right: Next Week (up to 6 months ahead)
                    Button(action: {
                        let target = calendarManager.goToNextWeek()
                        withAnimation(.easeInOut(duration: 0.22)) {
                            scrollProxy.scrollTo(target, anchor: .leading)
                        }
                    }) {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(calendarManager.canGoNextWeek ? palette.textPrimary : palette.textTertiary.opacity(0.4))
                            .frame(width: 24, height: 32)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(!calendarManager.canGoNextWeek)
                    .help("Next Week")
                }
                .padding(.horizontal, 8)

                // Selected Date Subheader
                Text(formattedDateSubheader)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(palette.textSecondary)
                    .padding(.horizontal, 16)

                // Events List with Slim Scrollbar Indicator
                ZStack(alignment: .trailing) {
                    ScrollView(.vertical, showsIndicators: true) {
                        LazyVStack(spacing: 0) {
                            if calendarManager.eventsForSelectedDate.isEmpty {
                                Text("No scheduled events")
                                    .font(.system(size: 13, weight: .regular))
                                    .foregroundColor(palette.textTertiary)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.vertical, 14)
                            } else {
                                ForEach(calendarManager.eventsForSelectedDate) { event in
                                    eventRow(event, palette: palette)

                                    Divider()
                                        .background(palette.divider)
                                        .padding(.horizontal, 16)
                                }
                            }
                        }
                    }
                    .scrollIndicators(.visible)

                    if calendarManager.eventsForSelectedDate.count > 2 {
                        Capsule()
                            .fill(palette.isLight ? Color.black.opacity(0.25) : Color.white.opacity(0.35))
                            .frame(width: 3.5, height: 48)
                            .padding(.trailing, 4)
                            .allowsHitTesting(false)
                    }
                }
            }
            .onAppear {
                // Start scrolled directly at the selected date (Today by default), while allowing -3 months scroll back
                DispatchQueue.main.async {
                    scrollProxy.scrollTo(calendarManager.selectedDate, anchor: .leading)
                }
            }
        }
    }

    @ViewBuilder
    private func eventRow(_ event: CalendarEventItem, palette: ThemePalette) -> some View {
        HStack(spacing: 12) {
            Text(event.startTimeFormatted)
                .font(.system(size: 13.5, weight: .bold))
                .foregroundColor(NotchTheme.orange)
                .frame(width: 48, alignment: .leading)

            Text(event.title)
                .font(.system(size: 13.5, weight: .medium))
                .foregroundColor(palette.textPrimary)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(event.durationFormatted)
                .font(.system(size: 12.5, weight: .regular))
                .foregroundColor(palette.textSecondary)
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 16)
        .contentShape(Rectangle())
        .onTapGesture {
            calendarManager.openAppleCalendar(for: event)
        }
    }
}
