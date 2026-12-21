import Foundation

@main struct Checks {
    static func main() {
        let start = Date(timeIntervalSince1970: 0)
        var rest = Rest(started: start)
        precondition(rest.credits(at: start + 1199) == 0)
        precondition(rest.credits(at: start + 1200) == 1)
        precondition(rest.credits(at: start + 5000) == 1)
        rest.extend(at: start + 2400)
        precondition(rest.credits(at: start + 3599) == 1)
        precondition(rest.credits(at: start + 3600) == 2)
        var calibration = Calibration()
        for v in [0.39, 0.4, 0.41, 0.4] { precondition(calibration.record(v) == nil) }
        precondition(calibration.record(0.405) == 0.4)
        precondition(calibration.record(nil) == nil)
        let p = Profile(name: "Bed", limit: 0.4, delay: 5, repeatAfter: 60, custom: true)
        precondition(!p.tooClose(0.42) && p.tooClose(0.46))
        var timer = Hold()
        precondition(!timer.due(true, now: 0, delay: 5, cooldown: 60))
        precondition(timer.due(true, now: 5, delay: 5, cooldown: 60))
        precondition(!timer.due(true, now: 6, delay: 5, cooldown: 60))
        let center = Candidate(x: 0.5, y: 0.5, width: 0.4)
        let side = Candidate(x: 0.9, y: 0.5, width: 0.26)
        precondition(center.score(previous: nil) > side.score(previous: nil))
        print("Break, calibration, distance, cooldown and viewer checks passed")
    }
}
