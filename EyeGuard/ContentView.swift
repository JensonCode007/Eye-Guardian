import SwiftUI
import Charts

struct ContentView: View {
    @StateObject private var store = Store()
    @AppStorage("dark") private var dark = false

    var body: some View {
        TabView {
            NavigationStack { Home() }.tabItem { Label("Today", systemImage: "sun.max") }
            NavigationStack { History() }.tabItem { Label("Insights", systemImage: "chart.bar") }
            NavigationStack { Preferences() }.tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .environmentObject(store)
        .preferredColorScheme(dark ? .dark : nil)
        .tint(Color(red: 0.04, green: 0.57, blue: 0.47))
        .alert("Eye Guardian", isPresented: Binding(get: { !store.notice.isEmpty }, set: { if !$0 { store.notice = "" } })) {
            Button("OK") { store.notice = "" }
        } message: { Text(store.notice) }
    }
}

struct Home: View {
    @EnvironmentObject var store: Store
    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                NavigationLink { DistanceLab() } label: {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "eye").font(.largeTitle)
                            Spacer()
                            Label("On device", systemImage: "lock.fill").font(.caption.bold())
                        }.foregroundStyle(Color.mint)
                        Text("Distance Lab").font(.title.bold())
                        Text("Find your comfortable distance. Get a nudge when your phone drifts closer.").font(.subheadline)
                        Divider().overlay(.white.opacity(0.35))
                        HStack {
                            Text(store.data.current.name).lineLimit(1)
                            Spacer()
                            Label("Open lab", systemImage: "arrow.up.right")
                        }.font(.headline)
                    }.padding(22).foregroundStyle(.white)
                        .background(LinearGradient(colors: [Color(red: 0.04, green: 0.30, blue: 0.29), Color(red: 0.08, green: 0.16, blue: 0.28)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 26))
                }.buttonStyle(.plain)
                HStack {
                    stat("Breaks today", store.data.days[Journal.key()]?.breaks ?? 0)
                    stat("Total XP", store.data.xp)
                    stat("Day streak", store.data.streak)
                }.padding(.vertical, 14).background(.background, in: RoundedRectangle(cornerRadius: 20))
                VStack(alignment: .leading, spacing: 12) {
                    Label("20-minute break", systemImage: "leaf.fill").font(.title3.bold())
                    if let rest = store.data.rest {
                        TimelineView(.periodic(from: .now, by: 1)) { tick in
                            if tick.date < rest.deadline {
                                Text(rest.deadline, style: .timer).font(.largeTitle.monospacedDigit())
                            } else {
                                Button("Still on break · another 20 min") { store.begin() }
                            }
                            Button("Finish · +\(rest.credits(at: tick.date) * 20) XP") { store.finish() }.buttonStyle(.borderedProminent)
                        }
                    } else {
                        Text("Step away from your screen. Earn 20 XP for each full break you confirm.").foregroundStyle(.secondary)
                        Button("Start break") { store.begin() }.buttonStyle(.borderedProminent)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading).padding(20)
                    .background(.background, in: RoundedRectangle(cornerRadius: 20))
                NavigationLink { Trail() } label: {
                    HStack {
                        Label("Focus Trail", systemImage: "circle.hexagongrid.fill")
                        Spacer()
                        Text("Level \(store.data.xp / 100 + 1)")
                        Image(systemName: "chevron.right")
                    }.font(.headline).padding(20).background(.background, in: RoundedRectangle(cornerRadius: 20))
                }
                let done = store.data.days[Journal.key()]?.outside == true
                Button(done ? "Outdoor time logged today" : "I spent time outside · +10 XP") {
                    store.record { $0.outside = true }
                }.disabled(done)
            }.padding()
        }.background(Color(.systemGroupedBackground)).navigationTitle("Eye Guardian")
    }
    private func stat(_ name: String, _ value: Int) -> some View {
        VStack {
            Text(String(value)).font(.title2.bold().monospacedDigit())
            Text(name).font(.caption).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity)
    }
}

struct History: View {
    @EnvironmentObject var store: Store
    @State private var export: URL?
    private var week: [Date] {
        (0..<7).reversed().compactMap { Calendar.current.date(byAdding: .day, value: -$0, to: Date()) }
    }
    var body: some View {
        List {
            Section("Breaks · last seven days") {
                Chart(week, id: \.self) { date in
                    BarMark(x: .value("Day", date, unit: .day), y: .value("Breaks", store.data.days[Journal.key(date)]?.breaks ?? 0))
                        .foregroundStyle(.teal.gradient).cornerRadius(5)
                }.frame(height: 155)
            }
            Section("Activity in Eye Guardian") {
                if store.data.days.isEmpty { Text("Complete a break or log outdoor time to get started.") }
                ForEach(store.data.days.keys.sorted(by: >), id: \.self) { key in
                    if let day = store.data.days[key] {
                        VStack(alignment: .leading) {
                            Text("\(key)   ·   \(day.xp) XP").bold()
                            Text("\(day.breaks) breaks · \(day.warnings) warnings · \(day.games) games").font(.footnote)
                        }
                    }
                }
            }
            Section("Personal report · last seven days") {
                Button("Create PDF") { export = report(pdf: true) }
                Button("Create JPEG") { export = report(pdf: false) }
                if let export { ShareLink(item: export) }
            }
        }.navigationTitle("Insights").onDisappear { export = nil }
    }

    private func report(pdf: Bool) -> URL? {
        let rect = CGRect(x: 0, y: 0, width: 680, height: 600)
        let image = UIGraphicsImageRenderer(bounds: rect).image { context in
            UIColor.white.setFill()
            context.fill(rect)
            func line(_ text: String, _ y: Int, _ size: CGFloat) {
                (text as NSString).draw(at: CGPoint(x: 32, y: y), withAttributes: [.font: UIFont.systemFont(ofSize: size), .foregroundColor: UIColor.black])
            }
            line("Eye Guardian  /  Weekly report", 32, 32)
            line("Local activity in Eye Guardian only", 88, 19)
            for (index, date) in week.enumerated() {
                let key = Journal.key(date)
                let day = store.data.days[key] ?? Day()
                line("\(key)     \(day.breaks) breaks    \(day.warnings) alerts    \(day.games) games    \(day.xp) XP", 148 + index * 55, 18)
            }
        }
        let file = FileManager.default.temporaryDirectory.appending(path: pdf ? "EyeGuardian.pdf" : "EyeGuardian.jpg")
        let bytes = pdf ? UIGraphicsPDFRenderer(bounds: rect).pdfData { ctx in ctx.beginPage(); image.draw(in: rect) } : image.jpegData(compressionQuality: 0.92)
        do {
            guard let bytes else { return nil }
            try bytes.write(to: file, options: [.atomic, .completeFileProtection])
            return file
        } catch { store.notice = "Report could not be saved."; return nil }
    }
}
