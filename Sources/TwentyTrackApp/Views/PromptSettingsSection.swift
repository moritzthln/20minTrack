import SwiftUI
import TwentyCore

/// Settings → "Nachfragen": how often and when the check-in window asks.
/// The grid stays 20 minutes; nothing is ever filled in automatically.
struct PromptSettingsSection: View {
    let preferences: Preferences

    @State private var every = 20
    @State private var skipAway = false
    @State private var hoursEnabled = false
    @State private var start = 480
    @State private var end = 1320
    @State private var suggest = true

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(loc("Nachfragen", "Check-in rhythm")).font(.headline)
            HStack {
                Text(loc("Fenster öffnen alle", "Ask every"))
                Picker("", selection: binding($every) { preferences.promptEveryMinutes = $0 }) {
                    ForEach(Preferences.promptRhythms, id: \.self) { minutes in
                        Text(rhythmTitle(minutes)).tag(minutes)
                    }
                }
                .labelsHidden()
                .fixedSize()
            }
            Text(loc(
                "Dazwischen zeigt nur das Menüleisten-Symbol, wie viel offen ist. Beim Fragen trägst du alles auf einmal ein.",
                "In between, only the menu bar icon shows what's open. When asked, you log it all at once."
            ))
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            Toggle(
                loc("Label aus der Aktivität vorschlagen", "Suggest a label from activity"),
                isOn: binding($suggest) { preferences.suggestFromActivity = $0 }
            )
            Text(loc(
                "Wählt das Label vor, das du bei den benutzten Apps meist nimmst. Gespeichert wird erst mit Enter.",
                "Preselects the label you usually pick for the apps you used. Nothing is saved until you press Return."
            ))
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            Toggle(
                loc("Nicht fragen, wenn ich nicht am Mac bin", "Don't ask while I'm away from the Mac"),
                isOn: binding($skipAway) { preferences.skipPromptWhenAway = $0 }
            )
            Text(loc(
                "Nach 5 Minuten ohne Eingabe gilt der Mac als verlassen. Wenn du zurück bist, kommt eine Frage für die ganze Zeit.",
                "After 5 minutes without input you count as away. On your return, one question covers the whole time."
            ))
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            HStack {
                Toggle(loc("Nur fragen von", "Only ask from"), isOn: binding($hoursEnabled) {
                    preferences.activeHoursEnabled = $0
                })
                timePicker($start) { preferences.activeHoursStart = $0 }
                    .disabled(!hoursEnabled)
                Text(loc("bis", "to"))
                timePicker($end) { preferences.activeHoursEnd = $0 }
                    .disabled(!hoursEnabled)
            }
            Text(loc(
                "Die Zeit außerhalb wird beim ersten Check-in danach abgefragt — nichts geht verloren.",
                "Time outside is asked at the first check-in afterwards — nothing gets lost."
            ))
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .onAppear(perform: load)
    }

    private func rhythmTitle(_ minutes: Int) -> String {
        switch minutes {
        case 20: return loc("20 min (jeder Block)", "20 min (every block)")
        case 60: return loc("1 Stunde", "1 hour")
        case 120: return loc("2 Stunden", "2 hours")
        default: return "\(minutes) min"
        }
    }

    private func timePicker(_ value: Binding<Int>, save: @escaping (Int) -> Void) -> some View {
        Picker("", selection: binding(value, save: save)) {
            ForEach(Array(stride(from: 0, through: 23 * 60 + 30, by: 30)), id: \.self) { minute in
                Text(String(format: "%02d:%02d", minute / 60, minute % 60)).tag(minute)
            }
        }
        .labelsHidden()
        .fixedSize()
    }

    private func binding<T>(_ state: Binding<T>, save: @escaping (T) -> Void) -> Binding<T> {
        Binding(get: { state.wrappedValue }, set: { value in
            state.wrappedValue = value
            save(value)
            NotificationCenter.default.post(name: .trackerSettingsChanged, object: nil)
        })
    }

    private func load() {
        every = preferences.promptEveryMinutes
        skipAway = preferences.skipPromptWhenAway
        suggest = preferences.suggestFromActivity
        hoursEnabled = preferences.activeHoursEnabled
        start = preferences.activeHoursStart - preferences.activeHoursStart % 30
        end = preferences.activeHoursEnd - preferences.activeHoursEnd % 30
    }
}
