import SwiftUI

struct Preferences: View {
    @EnvironmentObject var store: Store
    @AppStorage("dark") private var dark = false
    @AppStorage("blink") private var blink = false
    @AppStorage("seconds") private var seconds = 120.0
    @AppStorage("tilt") private var tilt = false
    @AppStorage("light") private var light = false
    @AppStorage("optimize") private var optimize = false
    @AppStorage("resets") private var resets = false
    @AppStorage("night") private var night = false
    @AppStorage("bed") private var bed = 1320
    @State private var clear = false
    var body: some View {
        Form {
            Section("Appearance") { Toggle("Dark theme", isOn: $dark) }
            Section {
                Toggle("20/20 reset every 20 minutes", isOn: $resets)
                    .onChange(of: resets) { _, enabled in
                        if enabled { store.schedule("reset", "Time to look away", "Rest your gaze on something far away for 20 seconds.", after: 1200) }
                        else { store.cancel("reset") }
                    }
                Toggle("Daily wind-down", isOn: $night)
                    .onChange(of: night) { _, enabled in
                        if enabled { scheduleNight() } else { store.cancel("night") }
                    }
                if night {
                    DatePicker("Bedtime", selection: Binding(get: {
                        Calendar.current.date(bySettingHour: bed / 60, minute: bed % 60, second: 0, of: Date()) ?? Date()
                    }, set: { date in
                        bed = Calendar.current.component(.hour, from: date) * 60 + Calendar.current.component(.minute, from: date)
                        scheduleNight()
                    }), displayedComponents: .hourAndMinute)
                }
            } header: { Text("Local reminders") } footer: {
                Text("Scheduled by time, even when your screen is off. Check iPhone notification permissions and Focus if alerts are silent.")
            }
            Section {
                Toggle("Blink reminders", isOn: $blink)
                if blink {
                    Text("Every \(Int(seconds)) seconds").monospacedDigit()
                    Slider(value: $seconds, in: 15...300, step: 15)
                    Text("Default 2 minutes · Try 15 seconds for testing").font(.caption)
                }
                Toggle("Head tilt", isOn: $tilt)
                Toggle("Brightness guidance", isOn: $light)
                Toggle("Optimization mode (Beta)", isOn: $optimize)
            } header: { Text("Advanced · Distance Lab") } footer: {
                Text("Optimization checks less often when no face is visible. Blink counts, angles and scene lighting are estimates.")
            }
            Section("Privacy") {
                Text("Camera checks pause outside Distance Lab. No account, face storage or analytics. Profiles and history stay local. Reports are shared only when you choose. This app provides reminders, not medical advice.")
                Button("Clear profiles and history", role: .destructive) { clear = true }
            }
        }.navigationTitle("Settings")
            .confirmationDialog("Clear history, custom profiles and reminders?", isPresented: $clear) {
                Button("Clear data", role: .destructive) {
                    resets = false
                    night = false
                    store.reset()
                    for name in ["EyeGuardian.jpg", "EyeGuardian.pdf"] {
                        try? FileManager.default.removeItem(at: FileManager.default.temporaryDirectory.appending(path: name))
                    }
                }
            }
    }

    private func scheduleNight() {
        store.schedule("night", "Time to wind down", "Ready to put the phone away?", after: Double(bed * 60), repeatDaily: true)
    }
}

struct Trail: View {
    @EnvironmentObject var store: Store
    @Environment(\.scenePhase) var phase
    @State private var hits = 0
    @State private var seconds = 0
    @State private var speed = 1
    @State private var point = CGPoint(x: 0.5, y: 0.5)
    @State private var ball = 0
    private let colors: [Color] = [.teal, .orange, .purple]
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    var body: some View {
        VStack(spacing: 18) {
            Text("Tap each target before it moves. Score five hits for 5 XP.")
            Picker("Pace", selection: $speed) {
                Text("Steady").tag(1)
                Text("Quick").tag(2)
            }.pickerStyle(.segmented).disabled(seconds > 0)
            HStack {
                ForEach(0..<3) { index in
                    Button {
                        ball = index
                    } label: {
                        Label("\(index * 50) XP", systemImage: index == ball ? "checkmark.circle.fill" : "circle.fill")
                    }.tint(colors[index]).disabled(store.data.xp < index * 50)
                }
            }
            Text("\(seconds)s   ·   \(hits) hits   ·   Best \(store.data.days.values.map { $0.best }.max() ?? 0)").monospacedDigit()
            GeometryReader { bounds in
                ZStack {
                    RoundedRectangle(cornerRadius: 26).fill(Color(.secondarySystemBackground))
                    if seconds > 0 {
                        Button { hits += 1; move() } label: {
                            Circle().fill(colors[ball].gradient).frame(width: 56, height: 56)
                        }.accessibilityLabel("Target")
                            .position(x: bounds.size.width * point.x, y: bounds.size.height * point.y)
                    } else {
                        Button("Play 20 seconds") { hits = 0; seconds = 20; move() }.buttonStyle(.borderedProminent)
                    }
                }
            }
        }.padding().navigationTitle("Focus Trail")
            .onReceive(timer) { _ in
                guard seconds > 0 else { return }
                seconds -= 1
                if seconds == 0 {
                    store.record {
                        $0.games += 1
                        $0.best = max($0.best, hits)
                        if hits >= 5 { $0.gameXP += 5 }
                    }
                } else if seconds.isMultiple(of: speed == 1 ? 2 : 1) { move() }
            }
            .onChange(of: phase) { _, state in if state != .active { seconds = 0 } }
    }
    private func move() {
        point = CGPoint(x: CGFloat.random(in: 0.15...0.85), y: CGFloat.random(in: 0.15...0.85))
    }
}
