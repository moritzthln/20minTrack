import SwiftUI
import TwentyCore

/// Settings → time zone for days recorded before zones were stored per
/// day. New days remember their zone on their own.
struct ZoneSettingsSection: View {
    let preferences: Preferences

    @State private var identifier = ""

    private static let systemTag = ""
    private static let zones = TimeZone.knownTimeZoneIdentifiers.sorted()

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(loc("Zeitzone", "Time zone")).font(.headline)
            HStack {
                Text(loc("Ältere Tage zeigen in", "Show older days in"))
                Picker("", selection: Binding(
                    get: { identifier },
                    set: { value in
                        identifier = value
                        preferences.legacyZone = value.isEmpty ? nil : TimeZone(identifier: value)
                        NotificationCenter.default.post(name: .trackerSettingsChanged, object: nil)
                    }
                )) {
                    Text(loc("Aktuelle Zeitzone des Macs", "The Mac's current zone")).tag(Self.systemTag)
                    Divider()
                    ForEach(Self.zones, id: \.self) { zone in
                        Text(zone.replacingOccurrences(of: "_", with: " ")).tag(zone)
                    }
                }
                .labelsHidden()
                .fixedSize()
            }
            Text(loc(
                "Jeder neue Tag merkt sich die Zeitzone, in der du ihn erlebt hast — auf Reisen bleibt die Statistik richtig. Diese Einstellung gilt nur für Tage von davor.",
                "Every new day remembers the zone you lived it in, so statistics stay right while traveling. This setting only applies to days from before."
            ))
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .onAppear { identifier = preferences.legacyZone?.identifier ?? Self.systemTag }
    }
}
