import Foundation

struct Profile: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var limit: Double
    var delay: Double
    var repeatAfter: Double
    var custom = false

    static let presets = [
        Profile(name: "Reading", limit: 0.4, delay: 5, repeatAfter: 90),
        Profile(name: "Study", limit: 0.38, delay: 6, repeatAfter: 120),
        Profile(name: "Work", limit: 0.44, delay: 12, repeatAfter: 240),
        Profile(name: "Gaming", limit: 0.46, delay: 20, repeatAfter: 300)
    ]
    func tooClose(_ width: Double) -> Bool { width >= limit * (custom ? 1.12 : 1) }
}

struct Candidate {
    let x, y, width: Double
    func score(previous: Candidate?) -> Double {
        var score = width * (1 - 0.85 * (abs(x - 0.5) + 0.5 * abs(y - 0.5)))
        if let p = previous {
            score += max(0, 0.18 - abs(p.x - x) - abs(p.y - y) - abs(p.width - width))
        }
        return score
    }
}

struct Calibration {
    private var values = [Double]()
    mutating func record(_ width: Double?) -> Double? {
        guard let width, width > 0 else { values.removeAll(); return nil }
        values.append(width)
        if values.count > 5 { values.removeFirst() }
        guard values.count == 5 else { return nil }
        let sorted = values.sorted()
        return sorted[4] - sorted[0] <= sorted[2] * 0.08 ? sorted[2] : nil
    }
}

struct Hold {
    private var since: Double?
    private var next = 0.0
    mutating func due(_ condition: Bool, now: Double, delay: Double, cooldown: Double) -> Bool {
        guard condition else { since = nil; return false }
        if since == nil { since = now }
        guard now - (since ?? now) >= delay, now >= next else { return false }
        next = now + cooldown
        return true
    }
}

struct Rest: Codable {
    var started = Date()
    var completed = 0
    var deadline: Date { started.addingTimeInterval(1200) }
    func credits(at now: Date) -> Int { completed + (now >= deadline ? 1 : 0) }
    mutating func extend(at now: Date) {
        guard now >= deadline else { return }
        completed += 1
        started = now
    }
}
