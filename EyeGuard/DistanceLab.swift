import SwiftUI
import AVFoundation

struct DistanceLab: View {
    @EnvironmentObject var store: Store
    @Environment(\.scenePhase) var phase
    @StateObject private var camera = Camera()
    @AppStorage("private") private var privacy = false
    @AppStorage("blink") private var blink = false
    @AppStorage("seconds") private var seconds = 120.0
    @AppStorage("tilt") private var tilt = false
    @AppStorage("light") private var light = false
    @AppStorage("optimize") private var optimize = false
    @State private var running = false
    @State private var visible = false
    @State private var reading = Reading()
    @State private var calibration = Calibration()
    @State private var position: Double?
    @State private var draft: Profile?
    @State private var warning = Hold()
    @State private var angle = Hold()
    @State private var other = Hold()
    @State private var tip = ""
    @State private var until = 0.0
    @State private var last = 0.0
    @State private var lastExtra = 0.0
    @State private var ignore = false
    @State private var prompt = false
    @State private var blinkTime = 0.0
    @State private var closed = 0.0
    @State private var count = 0
    @State private var granted = false
    private let watchdog = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var profile: Profile { store.data.current }
    private var status: String {
        if let error = reading.error { return error }
        if reading.count == 0 { return "Center your face in the frame" }
        if profile.tooClose(reading.width) { return "Move a little farther away" }
        return "Comfortable distance"
    }

    var body: some View {
        Form {
            Section {
                if running && granted {
                    CameraPreview(session: camera.session)
                        .aspectRatio(0.8, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                    Text(status).font(.headline)
                    if !tip.isEmpty { Text(tip).foregroundStyle(.orange) }
                    if blink {
                        Text("Blink in \(max(0, Int(ceil(seconds - blinkTime))))s · \(count) estimated blinks")
                    }
                    if tilt && reading.count > 0 {
                        Text("Roll \(Int(reading.roll))° · Pitch \(Int(reading.pitch))°")
                    }
                    if light && reading.light < 45 {
                        Text(UIScreen.main.brightness > 0.7 ? "Bright screen in a dim scene. Try lowering brightness." : "Dim scene. Try a soft light.")
                    }
                }
                Button(running ? "Stop camera" : "Start front camera") {
                    if running { running = false; sync() }
                    else {
                        Task { @MainActor in
                            granted = await AVCaptureDevice.requestAccess(for: .video)
                            running = granted
                            if !granted { store.notice = "Enable Camera for Eye Guardian in iPhone Settings." }
                            sync()
                        }
                    }
                }
            } footer: {
                Text("Checks run only while Distance Lab is visible. Camera frames are processed here and never saved. Distance is relative to face size.")
            }
            Section("Viewing distance") {
                Picker("Profile", selection: $store.data.selected) {
                    ForEach(Array(store.data.profiles.enumerated()), id: \.element.id) { index, p in
                        Text(p.name).tag(index)
                    }
                }
                Text("Alert after \(Int(profile.delay))s · Repeat after \(Int(profile.repeatAfter))s")
                Button("Set this distance") {
                    if let position, ProcessInfo.processInfo.systemUptime - last < 1 {
                        draft = Profile(name: "", limit: position, delay: 5, repeatAfter: 90, custom: true)
                    }
                }.disabled(!running || position == nil)
                Text("Hold your preferred position with one face in view until the button activates.").font(.footnote)
                if profile.custom {
                    Button("Delete selected profile", role: .destructive) {
                        let index = store.data.selected
                        store.data.selected = 0
                        store.data.profiles.remove(at: index)
                    }
                }
            }
            Section {
                Picker("Multiple faces", selection: $privacy) {
                    Text("Public").tag(false)
                    Text("Private").tag(true)
                }.pickerStyle(.segmented)
            } footer: {
                Text("Both modes follow the likely viewer. Private alerts you to another face after 2 seconds. A photo can trigger it too.")
            }
        }
        .navigationTitle("Distance Lab")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { visible = true; sync() }
        .onDisappear { visible = false; running = false; sync() }
        .onChange(of: phase) { _, _ in sync() }
        .onChange(of: profile.id) { _, _ in warning = Hold(); tip = "" }
        .onChange(of: privacy) { _, _ in ignore = false; other = Hold() }
        .onReceive(watchdog) { _ in
            guard running, visible, phase == .active, draft == nil, last > 0,
                  ProcessInfo.processInfo.systemUptime - last > 2 else { return }
            position = nil
            if reading.error == nil { reading = Reading(error: "Waiting for camera frames. Restart if needed.") }
        }
        .onReceive(camera.$reading) { sample in
            if running && visible && phase == .active && draft == nil { process(sample) }
        }
        .sheet(item: $draft, onDismiss: { sync() }) { p in
            ProfileEditor(profile: p).onAppear {
                camera.configure(active: false, blink: false, optimized: false)
            }
        }
        .alert("Another face detected", isPresented: $prompt) {
            Button("Yes, ignore") { ignore = true }
            Button("No, check in 30s") { other = Hold(); lastExtra = ProcessInfo.processInfo.systemUptime; untilRetry = lastExtra + 30 }
        } message: { Text("Ignore until the other face leaves the frame?") }
    }

    @State private var untilRetry = 0.0

    private func sync() {
        calibration = Calibration()
        position = nil
        warning = Hold()
        angle = Hold()
        other = Hold()
        ignore = false
        prompt = false
        tip = ""
        last = 0
        untilRetry = 0
        blinkTime = 0
        closed = 0
        camera.configure(active: running && visible && phase == .active && draft == nil, blink: blink, optimized: optimize)
    }

    private func process(_ value: Reading) {
        let now = ProcessInfo.processInfo.systemUptime
        let dt = now - last
        if dt > 1 { calibration = Calibration(); warning = Hold(); angle = Hold(); other = Hold() }
        last = now
        reading = value
        position = calibration.record(value.count == 1 && value.light > 25 ? value.width : nil)
        if now >= until { tip = "" }
        if now - lastExtra > 3 { ignore = false; untilRetry = 0 }
        if value.count > 1 { lastExtra = now }
        if other.due(privacy && value.count > 1 && !ignore, now: now, delay: 2, cooldown: 0),
           !prompt && now >= untilRetry { prompt = true }
        if warning.due(value.count > 0 && profile.tooClose(value.width), now: now, delay: profile.delay, cooldown: profile.repeatAfter) {
            store.record { $0.warnings += 1 }
            remind("Bring your phone back to your chosen distance.", now)
        }
        if angle.due(tilt && (abs(value.roll) >= 16 || value.pitch <= -18), now: now, delay: 10, cooldown: 120) {
            remind("Try adjusting your head angle.", now)
        }
        guard blink && value.count > 0 else { closed = 0; return }
        if dt <= 1 { blinkTime += dt }
        if blinkTime >= seconds { blinkTime = 0; remind("Blink gently and relax your eyes.", now) }
        if let eyes = value.eyes {
            if eyes < 0.16 && closed == 0 { closed = now }
            if eyes > 0.2 && closed > 0 {
                if (0.04...0.5).contains(now - closed) { count += 1 }
                closed = 0
            }
        }
    }

    private func remind(_ message: String, _ now: Double) {
        tip = message
        until = now + 5
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}

struct ProfileEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var profile: Profile
    var body: some View {
        NavigationStack {
            Form {
                TextField("Name, e.g. Desk", text: $profile.name)
                Stepper("First alert after \(Int(profile.delay))s", value: $profile.delay, in: 5...60, step: 5)
                Stepper("Repeat every \(Int(profile.repeatAfter))s", value: $profile.repeatAfter, in: 30...600, step: 30)
                Button("Save and use") {
                    store.data.profiles.append(profile)
                    store.data.selected = store.data.profiles.count - 1
                    dismiss()
                }.disabled(profile.name.trimmingCharacters(in: .whitespaces).isEmpty)
            }.navigationTitle("Custom distance")
                .toolbar { Button("Cancel") { dismiss() } }
        }
    }
}
