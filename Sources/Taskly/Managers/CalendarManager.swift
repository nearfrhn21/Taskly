import Foundation
import EventKit
import Combine
import AppKit

public struct CalendarEventItem: Identifiable, Equatable {
    public let id: String
    public let title: String
    public let startDate: Date
    public let endDate: Date
    public let isAllDay: Bool

    public init(id: String, title: String, startDate: Date, endDate: Date, isAllDay: Bool) {
        self.id = id
        self.title = title
        self.startDate = startDate
        self.endDate = endDate
        self.isAllDay = isAllDay
    }

    public var startTimeFormatted: String {
        if isAllDay { return "All day" }
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: startDate)
    }

    public var durationFormatted: String {
        if isAllDay { return "All day" }
        let interval = endDate.timeIntervalSince(startDate)
        let hours = Int(interval) / 3600
        let minutes = (Int(interval) % 3600) / 60

        if hours > 0 && minutes > 0 {
            return "\(hours)h \(minutes)m"
        } else if hours > 0 {
            return "\(hours)hr\(hours > 1 ? "s" : "")"
        } else {
            return "\(max(1, minutes))mins"
        }
    }
}

public struct DayItem: Identifiable, Equatable {
    public var id: Date { date }
    public let date: Date
    public let dayNumber: Int
    public let isWeekend: Bool
    public let isToday: Bool
    public var hasEvents: Bool
    public var eventCount: Int
}

public final class CalendarManager: ObservableObject {
    public static let shared = CalendarManager()

    private let eventStore = EKEventStore()
    @Published public var hasPermission: Bool = false
    @Published public var permissionDenied: Bool = false
    @Published public var selectedDate: Date = Calendar.current.startOfDay(for: Date())
    @Published public var weekDays: [DayItem] = []
    @Published public var eventsForSelectedDate: [CalendarEventItem] = []

    public var todayDate: Date {
        Calendar.current.startOfDay(for: Date())
    }

    public var minSelectableDate: Date {
        weekDays.first?.date ?? todayDate
    }

    public var maxSelectableDate: Date {
        weekDays.last?.date ?? todayDate
    }

    public var selectedMonthYearTitle: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: selectedDate)
    }

    public var weekLabel: String {
        let weekOfMonth = Calendar.current.component(.weekOfMonth, from: selectedDate)
        return "Week \(weekOfMonth)"
    }

    public var canGoPreviousWeek: Bool {
        selectedDate > minSelectableDate
    }

    public var canGoNextWeek: Bool {
        selectedDate < maxSelectableDate
    }

    @discardableResult
    public func goToPreviousWeek() -> Date {
        let calendar = Calendar.current
        let candidate = calendar.date(byAdding: .day, value: -7, to: selectedDate) ?? minSelectableDate
        let clamped = max(minSelectableDate, calendar.startOfDay(for: candidate))
        selectDate(clamped)
        return clamped
    }

    @discardableResult
    public func goToNextWeek() -> Date {
        let calendar = Calendar.current
        let candidate = calendar.date(byAdding: .day, value: 7, to: selectedDate) ?? maxSelectableDate
        let clamped = min(maxSelectableDate, calendar.startOfDay(for: candidate))
        selectDate(clamped)
        return clamped
    }

    private var cancellables = Set<AnyCancellable>()

    private init() {
        generateDateStrip()
        checkPermission()
        setupNotificationObserver()
    }

    private func setupNotificationObserver() {
        NotificationCenter.default.publisher(for: .EKEventStoreChanged, object: eventStore)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.refreshEvents()
            }
            .store(in: &cancellables)
    }

    public func checkPermission() {
        let status = EKEventStore.authorizationStatus(for: .event)
        switch status {
        case .authorized, .fullAccess:
            hasPermission = true
            permissionDenied = false
            refreshEvents()
        case .denied, .restricted:
            hasPermission = false
            permissionDenied = true
            loadMockEventsIfNoPermission()
        case .notDetermined, .writeOnly:
            hasPermission = false
            permissionDenied = false
            loadMockEventsIfNoPermission()
        @unknown default:
            loadMockEventsIfNoPermission()
        }
    }

    public func requestPermission() {
        if #available(macOS 14.0, *) {
            eventStore.requestFullAccessToEvents { [weak self] granted, _ in
                DispatchQueue.main.async {
                    self?.hasPermission = granted
                    self?.permissionDenied = !granted
                    if granted {
                        self?.refreshEvents()
                    }
                }
            }
        } else {
            eventStore.requestAccess(to: .event) { [weak self] granted, _ in
                DispatchQueue.main.async {
                    self?.hasPermission = granted
                    self?.permissionDenied = !granted
                    if granted {
                        self?.refreshEvents()
                    }
                }
            }
        }
    }

    public func openCalendarSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
            NSWorkspace.shared.open(url)
        }
    }

    public func openAppleCalendar(for event: CalendarEventItem? = nil) {
        if let url = URL(string: "calshow:\(event?.startDate.timeIntervalSinceReferenceDate ?? selectedDate.timeIntervalSinceReferenceDate)") {
            NSWorkspace.shared.open(url)
        } else if let calAppURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.iCal") {
            NSWorkspace.shared.openApplication(at: calAppURL, configuration: NSWorkspace.OpenConfiguration())
        }
    }

    public func selectDate(_ date: Date) {
        selectedDate = Calendar.current.startOfDay(for: date)
        refreshEvents()
    }

    /// Generates dates from 3 months prior to today up to 6 months ahead
    public func generateDateStrip() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        guard let threeMonthsEarlier = calendar.date(byAdding: .month, value: -3, to: today),
              let sixMonthsLater = calendar.date(byAdding: .month, value: 6, to: today) else { return }

        var days: [DayItem] = []
        var cursor = threeMonthsEarlier

        while cursor <= sixMonthsLater {
            let dayNumber = calendar.component(.day, from: cursor)
            let weekday = calendar.component(.weekday, from: cursor)
            let isWeekend = (weekday == 1 || weekday == 7)
            let isToday = calendar.isDateInToday(cursor)

            days.append(DayItem(
                date: cursor,
                dayNumber: dayNumber,
                isWeekend: isWeekend,
                isToday: isToday,
                hasEvents: false,
                eventCount: 0
            ))

            guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
        }

        self.weekDays = days
    }

    public func refreshEvents() {
        guard hasPermission else {
            loadMockEventsIfNoPermission()
            return
        }

        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: selectedDate)
        guard let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) else { return }

        // 1. Events for the selected day
        let dayPredicate = eventStore.predicateForEvents(withStart: startOfDay, end: endOfDay, calendars: nil)
        let ekEvents = eventStore.events(matching: dayPredicate)

        self.eventsForSelectedDate = ekEvents.sorted { $0.startDate < $1.startDate }.map { ek in
            CalendarEventItem(
                id: ek.eventIdentifier ?? UUID().uuidString,
                title: ek.title ?? "Untitled Event",
                startDate: ek.startDate,
                endDate: ek.endDate,
                isAllDay: ek.isAllDay
            )
        }

        // 2. Single batched query across the full window (-3m to +6m) for event dot indicators
        if let rangeStart = weekDays.first?.date,
           let lastDate = weekDays.last?.date,
           let rangeEnd = calendar.date(byAdding: .day, value: 1, to: lastDate) {
            let rangePredicate = eventStore.predicateForEvents(withStart: rangeStart, end: rangeEnd, calendars: nil)
            let allEvents = eventStore.events(matching: rangePredicate)

            var countsByDay: [Date: Int] = [:]
            for event in allEvents {
                let dayKey = calendar.startOfDay(for: event.startDate)
                countsByDay[dayKey, default: 0] += 1
            }

            for i in 0..<weekDays.count {
                let count = countsByDay[weekDays[i].date] ?? 0
                weekDays[i].hasEvents = count > 0
                weekDays[i].eventCount = count
            }
        }
    }

    private func loadMockEventsIfNoPermission() {
        let calendar = Calendar.current
        let baseDate = selectedDate

        let d14 = calendar.date(bySettingHour: 14, minute: 0, second: 0, of: baseDate) ?? baseDate
        let d16 = calendar.date(bySettingHour: 16, minute: 0, second: 0, of: baseDate) ?? baseDate
        let d18 = calendar.date(bySettingHour: 18, minute: 0, second: 0, of: baseDate) ?? baseDate
        let d1830 = calendar.date(bySettingHour: 18, minute: 30, second: 0, of: baseDate) ?? baseDate

        self.eventsForSelectedDate = [
            CalendarEventItem(id: "mock-1", title: "Event 1", startDate: d14, endDate: d16, isAllDay: false),
            CalendarEventItem(id: "mock-2", title: "Event 2", startDate: d18, endDate: d1830, isAllDay: false)
        ]

        // Mark sample dots on the week around today when not yet synced
        let today = todayDate
        for i in 0..<weekDays.count {
            let diff = calendar.dateComponents([.day], from: today, to: weekDays[i].date).day ?? 99
            if diff >= 0 && diff < 7 {
                weekDays[i].hasEvents = true
                weekDays[i].eventCount = 2
            }
        }
    }
}
