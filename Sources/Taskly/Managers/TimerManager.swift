import Foundation
import Combine
import AppKit
import UserNotifications

public final class TimerManager: ObservableObject {
    public static let shared = TimerManager()

    public let maxMinutes: Int = 240 // 4 hours

    @Published public var totalMinutes: Int = 30 {
        didSet {
            if !isRunning {
                remainingSeconds = totalMinutes * 60
            }
        }
    }

    @Published public var remainingSeconds: Int = 30 * 60
    @Published public var isRunning: Bool = false
    @Published public var isFinished: Bool = false
    @Published public var isFinishedThresholdActive: Bool = false

    private var timer: AnyCancellable?
    private var targetEndDate: Date?
    private var finishThresholdWorkItem: DispatchWorkItem?

    public var isTimerActive: Bool {
        isRunning || (remainingSeconds != totalMinutes * 60 && remainingSeconds > 0) || isFinishedThresholdActive
    }

    private init() {
        let savedMinutes = StorageManager.shared.loadSettings().lastTimerMinutes
        let clamped = max(1, min(maxMinutes, savedMinutes))
        self.totalMinutes = clamped
        self.remainingSeconds = clamped * 60
        requestNotificationPermission()
    }

    public var formattedTime: String {
        let hours = remainingSeconds / 3600
        let mins = (remainingSeconds % 3600) / 60
        let secs = remainingSeconds % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, mins, secs)
        } else {
            return String(format: "%02d:%02d", mins, secs)
        }
    }

    public func toggle() {
        if isRunning {
            pause()
        } else {
            start()
        }
    }

    public func start() {
        finishThresholdWorkItem?.cancel()
        finishThresholdWorkItem = nil
        isFinishedThresholdActive = false

        if remainingSeconds <= 0 {
            remainingSeconds = totalMinutes * 60
        }
        isRunning = true
        isFinished = false
        targetEndDate = Date().addingTimeInterval(TimeInterval(remainingSeconds))

        timer?.cancel()
        timer = Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.tick()
            }
    }

    public func pause() {
        isRunning = false
        timer?.cancel()
        timer = nil
        targetEndDate = nil
    }

    public func reset() {
        pause()
        finishThresholdWorkItem?.cancel()
        finishThresholdWorkItem = nil
        isFinishedThresholdActive = false
        remainingSeconds = totalMinutes * 60
        isFinished = false
    }

    public func setMinutes(_ minutes: Int) {
        finishThresholdWorkItem?.cancel()
        finishThresholdWorkItem = nil
        isFinishedThresholdActive = false

        let clamped = max(1, min(maxMinutes, minutes))
        totalMinutes = clamped
        StorageManager.shared.updateSetting { $0.lastTimerMinutes = clamped }
        if !isRunning {
            remainingSeconds = clamped * 60
        }
    }

    private func tick() {
        guard isRunning else { return }
        if let target = targetEndDate {
            let diff = Int(ceil(target.timeIntervalSinceNow))
            if diff <= 0 {
                remainingSeconds = 0
                complete()
            } else {
                remainingSeconds = diff
            }
        } else {
            if remainingSeconds > 0 {
                remainingSeconds -= 1
            } else {
                complete()
            }
        }
    }

    private func complete() {
        pause()
        isFinished = true
        isFinishedThresholdActive = true
        playSound()
        sendNotification()

        // 3-minute delay threshold before the indicator disappears
        finishThresholdWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            self?.isFinishedThresholdActive = false
            self?.isFinished = false
        }
        finishThresholdWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 180, execute: workItem)
    }

    private func playSound() {
        SoundManager.shared.playTimerFinish()
    }

    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    private func sendNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Focus Timer Completed"
        let hours = totalMinutes / 60
        let mins = totalMinutes % 60
        let durationStr = hours > 0 ? "\(hours)h \(mins > 0 ? "\(mins)m" : "")" : "\(mins) minutes"
        content.body = "Your \(durationStr) focus session has ended."
        if AppState.shared.soundOnTimerFinish {
            content.sound = UNNotificationSound.default
        }

        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}
