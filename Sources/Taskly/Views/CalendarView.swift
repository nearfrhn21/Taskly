import SwiftUI

public struct CalendarView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var calendarManager: CalendarManager

    @State private var isHoveringSync: Bool = false
    @State private var isHoveringToday: Bool = false
    @State private var isHoveringPrev: Bool = false
    @State private var isHoveringNext: Bool = false
    @State private var hoveredDayId: Date?

    public init() {}

    private var formattedDateHeader: String {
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
            weekdayFormatter.dateFormat = "EEE"
            return "\(weekdayFormatter.string(from: date)), \(dateString)"
        }
    }

    public var body: some View {
        let palette = ThemePalette.palette(for: appState.theme)
        let isToday = Calendar.current.isDateInToday(calendarManager.selectedDate)
        let selectedMonth = Calendar.current.component(.month, from: calendarManager.selectedDate)

        ScrollViewReader { scrollProxy in
            ZStack(alignment: .topTrailing) {
                // Main Calendar Content (Figma 78:1272 unsynced / 78:1693 synced)
                VStack(spacing: 0) {
                    // Row 1: Centered Selected Date Header ("Today, 4 Dec 2026")
                    Text(formattedDateHeader)
                        .font(.system(size: 13, weight: .regular))
                        .foregroundColor(palette.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.bottom, 4)

                    // Row 2: Responsive Full-Width 7-Day Date Strip with Chevrons (Figma 78:1873: justify-between across 448pt+)
                    HStack(spacing: 16) {
                        Button(action: {
                            let target = calendarManager.goToPreviousWeek()
                            let weekStart = calendarManager.startOfWeek(for: target)
                            withAnimation(.easeInOut(duration: 0.22)) {
                                scrollProxy.scrollTo(weekStart, anchor: .leading)
                            }
                        }) {
                            TasklyIcon(
                                "Controls/chevron-left",
                                fallback: "chevron.left",
                                size: 20,
                                isTemplate: true,
                                preserveIntrinsicSize: true
                            )
                            .foregroundColor(
                                !calendarManager.canGoPreviousWeek
                                    ? palette.iconMuted.opacity(0.35)
                                    : (isHoveringPrev ? palette.textPrimary : palette.iconMuted)
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(!calendarManager.canGoPreviousWeek)
                        .onHover { hovering in
                            isHoveringPrev = hovering
                        }
                        .tasklyTooltip(calendarManager.canGoPreviousWeek ? "Previous week" : nil, edge: .bottomLeading)

                        GeometryReader { stripGeo in
                            let tileWidth: CGFloat = 44
                            let dynamicSpacing = max(6, (stripGeo.size.width - (tileWidth * 7)) / 6)

                            ScrollView(.horizontal, showsIndicators: false) {
                                LazyHStack(spacing: dynamicSpacing) {
                                    ForEach(calendarManager.weekDays) { day in
                                        let isSelected = Calendar.current.isDate(day.date, inSameDayAs: calendarManager.selectedDate)
                                        let isHovered = (hoveredDayId == day.id)
                                        let dayMonth = Calendar.current.component(.month, from: day.date)
                                        let isDifferentMonth = (dayMonth != selectedMonth)

                                        Button {
                                            withAnimation(.easeInOut(duration: 0.15)) {
                                                calendarManager.selectDate(day.date)
                                            }
                                        } label: {
                                            VStack(spacing: 1) {
                                                Text("\(day.dayNumber)")
                                                    .font(.system(size: 13, weight: .medium))
                                                    .foregroundColor(
                                                        day.isWeekend ? NotchTheme.weekendRed : palette.textPrimary
                                                    )

                                                // Subtle 2pt event indicator dots (Figma Frame 56: 11x2)
                                                HStack(spacing: 1.5) {
                                                    let dotCount = calendarManager.hasPermission
                                                        ? min(4, day.eventCount)
                                                        : (day.hasEvents ? 4 : 0)
                                                    ForEach(0..<dotCount, id: \.self) { _ in
                                                        Circle()
                                                            .fill(palette.textPrimary.opacity(isSelected ? 0.85 : 0.65))
                                                            .frame(width: 2, height: 2)
                                                    }
                                                }
                                                .frame(height: 2)
                                                .opacity(day.hasEvents ? 1.0 : 0.0)
                                            }
                                            .padding(.top, 2)
                                            .padding(.bottom, 4)
                                            .frame(width: tileWidth, height: 28)
                                            .background(
                                                Group {
                                                    if isSelected {
                                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                            .fill(palette.activePillHighlight)
                                                    } else if isHovered {
                                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                            .fill(palette.activePillHighlight.opacity(0.45))
                                                    }
                                                }
                                            )
                                            .opacity(isDifferentMonth && !isSelected ? 0.40 : 1.0)
                                            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                        }
                                        .buttonStyle(.plain)
                                        .onHover { hovering in
                                            hoveredDayId = hovering ? day.id : (hoveredDayId == day.id ? nil : hoveredDayId)
                                        }
                                        .id(day.id)
                                    }
                                }
                            }
                        }
                        .frame(height: 28)

                        Button(action: {
                            let target = calendarManager.goToNextWeek()
                            let weekStart = calendarManager.startOfWeek(for: target)
                            withAnimation(.easeInOut(duration: 0.22)) {
                                scrollProxy.scrollTo(weekStart, anchor: .leading)
                            }
                        }) {
                            TasklyIcon(
                                "Controls/chevron-right",
                                fallback: "chevron.right",
                                size: 20,
                                isTemplate: true,
                                preserveIntrinsicSize: true
                            )
                            .foregroundColor(
                                !calendarManager.canGoNextWeek
                                    ? palette.iconMuted.opacity(0.35)
                                    : (isHoveringNext ? palette.textPrimary : palette.iconMuted)
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(!calendarManager.canGoNextWeek)
                        .onHover { hovering in
                            isHoveringNext = hovering
                        }
                        .tasklyTooltip(calendarManager.canGoNextWeek ? "Next week" : nil, edge: .bottomTrailing)
                    }

                    // Row 3: Unsynced Prompt (Figma 78:1270) vs Synced Events List (Figma 78:1691)
                    if !calendarManager.hasPermission {
                        VStack(spacing: 2) {
                            Text("Sync your calendar")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(palette.textPrimary)

                            Text("Worry not, we never store your data.")
                                .font(.system(size: 13, weight: .regular))
                                .foregroundColor(palette.completedTextColor)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if calendarManager.permissionDenied {
                                calendarManager.openCalendarSettings()
                            } else {
                                calendarManager.requestPermission()
                            }
                        }
                    } else {
                        ScrollView(.vertical, showsIndicators: false) {
                            LazyVStack(spacing: 0) {
                                if calendarManager.eventsForSelectedDate.isEmpty {
                                    Text("No scheduled events")
                                        .font(.system(size: 13, weight: .regular))
                                        .foregroundColor(palette.placeholderColor)
                                        .frame(maxWidth: .infinity, alignment: .center)
                                        .padding(.top, 28)
                                } else {
                                    ForEach(Array(calendarManager.eventsForSelectedDate.enumerated()), id: \.element.id) { index, event in
                                        eventRow(event, palette: palette, tooltipEdge: index == 0 ? .bottom : .top)

                                        if index < calendarManager.eventsForSelectedDate.count - 1 {
                                            Rectangle()
                                                .fill(palette.divider)
                                                .frame(height: 1)
                                        }
                                    }
                                }
                            }
                            .padding(.top, 8)
                        }
                    }
                }
                .padding(.top, appState.activeTopInset)
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Top-Right Utility Controls: Target ◎ + Optional Orange Sync Pill (Figma 78:1291 & 78:1643/1709)
                HStack(spacing: 4) {
                    Button(action: {
                        let today = calendarManager.todayDate
                        let weekStart = calendarManager.startOfWeek(for: today)
                        withAnimation(.easeInOut(duration: 0.22)) {
                            calendarManager.selectDate(today)
                            scrollProxy.scrollTo(weekStart, anchor: .leading)
                        }
                    }) {
                        TasklyIcon(
                            "Controls/today",
                            fallback: "scope",
                            size: 20,
                            isTemplate: true,
                            preserveIntrinsicSize: true
                        )
                        .foregroundColor(
                            isToday
                                ? (isHoveringToday ? palette.textPrimary.opacity(0.75) : palette.textPrimary)
                                : palette.accent
                        )
                        .frame(width: 24, height: 24)
                        .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .onHover { hovering in
                        isHoveringToday = hovering
                    }
                    .tasklyTooltip("Go to today", edge: .bottomTrailing)

                    if !calendarManager.hasPermission {
                        Button(action: {
                            if calendarManager.permissionDenied {
                                calendarManager.openCalendarSettings()
                            } else {
                                calendarManager.requestPermission()
                            }
                        }) {
                            Text("Sync")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(palette.accentForeground)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .frame(height: 24)
                                .background(
                                    ZStack {
                                        Capsule()
                                            .fill(palette.accent)
                                        if isHoveringSync {
                                            Capsule()
                                                .fill(NotchTheme.primaryHoverOverlay)
                                        }
                                    }
                                )
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .onHover { hovering in
                            withAnimation(.easeInOut(duration: 0.12)) {
                                isHoveringSync = hovering
                            }
                        }
                        .tasklyTooltip(calendarManager.permissionDenied ? "Calendar Privacy" : "Sync Calendar", edge: .bottomTrailing)
                    }
                }
                .padding(.top, 5)
                .padding(.trailing, 5)
            }
            .onAppear {
                let weekStart = calendarManager.startOfWeek(for: calendarManager.selectedDate)
                DispatchQueue.main.async {
                    scrollProxy.scrollTo(weekStart, anchor: .leading)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onChange(of: appState.isPanelOpen) { isOpen in
            if !isOpen {
                isHoveringSync = false
                isHoveringToday = false
                isHoveringPrev = false
                isHoveringNext = false
                hoveredDayId = nil
            }
        }
    }

    @ViewBuilder
    private func eventRow(_ event: CalendarEventItem, palette: ThemePalette, tooltipEdge: TasklyTooltipEdge = .top) -> some View {
        Button {
            calendarManager.openAppleCalendar(for: event)
        } label: {
            HStack(spacing: 16) {
                Text(event.startTimeFormatted)
                    .font(.system(size: 13, weight: .regular))
                    .monospacedDigit()
                    .foregroundColor(palette.accent)
                    .frame(width: 48, alignment: .leading)

                Text(event.title)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundColor(palette.textPrimary)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(event.durationFormatted)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundColor(palette.placeholderColor)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .frame(minWidth: 56, alignment: .trailing)
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .tasklyTooltip(event.tooltipSummary, edge: tooltipEdge)
    }
}
