import SwiftUI
import UserNotifications

struct Day: Codable {
    var breaks = 0
    var warnings = 0
    var outside = false
    var games = 0
    var best = 0
    var gameXP = 0
    var xp: Int { breaks * 20 + (outside ? 10 : 0) + gameXP }
}

struct Journal: Codable {
    var profiles = Profile.presets
    var selected = 0
    var rest: Rest?
    var days: [String: Day] = [:]
    var xp: Int { days.values.reduce(0) { $0 + $1.xp } }
    var current: Profile { profiles.indices.contains(selected) ? profiles[selected] : Profile.presets[0] }
    static func key(_ date: Date = Date()) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
    var streak: Int {
        var n = 0
        var day = Date()
        while (days[Self.key(day)]?.xp ?? 0) > 0 {
            n += 1
            day = Calendar.current.date(byAdding: .day, value: -1, to: day) ?? .distantPast
        }
        return n
    }
}

final class Store: ObservableObject {
    @Published var data: Journal {
        didSet {
            guard !blocked else { return }
            do {
                let encoded = try JSONEncoder().encode(data)
                try encoded.write(to: url, options: [.atomic, .completeFileProtection])
                var path = url
                var values = URLResourceValues()
                values.isExcludedFromBackup = true
                try path.setResourceValues(values)
            } catch { notice = "Could not save your latest changes locally." }
        }
    }
    @Published var notice = ""
    private let url: URL
    private var blocked = false
    init() {
        let path = URL.applicationSupportDirectory.appending(path: "journal.json")
        url = path
        do {
            try FileManager.default.createDirectory(at: path.deletingLastPathComponent(), withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: path.path) {
                data = try JSONDecoder().decode(Journal.self, from: Data(contentsOf: path))
            } else { data = Journal() }
        } catch {
            data = Journal()
            blocked = true
            notice = "History could not be loaded. Saving is paused to protect your data. Reopen after unlocking or clear history to reset."
        }
    }

    func record(_ update: (inout Day) -> Void) {
        update(&data.days[Journal.key(), default: Day()])
    }

    func begin() {
        let now = Date()
        var rest = data.rest ?? Rest(started: now)
        rest.extend(at: now)
        data.rest = rest
        schedule("break", "Still taking a break?", "Open Eye Guardian to finish or continue for another 20 minutes.", after: 1200)
    }

    func finish() {
        guard let rest = data.rest else { return }
        let count = rest.credits(at: Date())
        var next = data
        next.rest = nil
        next.days[Journal.key(), default: Day()].breaks += count
        data = next
        cancel("break")
        notice = count > 0 ? "Break complete · +\(count * 20) XP" : "Break ended early · 0 XP"
    }

    func cancel(_ id: String) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        center.removeDeliveredNotifications(withIdentifiers: [id])
    }

    func schedule(_ id: String, _ title: String, _ body: String, after seconds: Double, repeatDaily: Bool = false) {
        Task { @MainActor in
            let center = UNUserNotificationCenter.current()
            do {
                guard try await center.requestAuthorization(options: [.sound, .alert]) else {
                    notice = "Notifications are off. Enable them in iPhone Settings for reminders."
                    return
                }
                let content = UNMutableNotificationContent()
                content.title = title
                content.body = body
                content.sound = .default
                let trigger: UNNotificationTrigger
                if repeatDaily {
                    let minutes = Int(seconds / 60)
                    trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: minutes / 60, minute: minutes % 60), repeats: true)
                } else if id == "break" {
                    guard let rest = data.rest else { return }
                    trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, rest.deadline.timeIntervalSinceNow), repeats: false)
                } else {
                    trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: true)
                }
                try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            } catch { notice = "The reminder could not be scheduled." }
        }
    }

    func reset() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
        blocked = false
        data = Journal()
    }
}
