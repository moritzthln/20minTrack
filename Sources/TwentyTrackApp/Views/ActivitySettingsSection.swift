import SwiftUI
import TwentyCore

/// Settings → Activity: websites shown as their own rows (Timer's "Eigene
/// Einträge"); every other website stays under its browser.
struct ActivitySettingsSection: View {
    let preferences: Preferences

    @State private var sites: [String] = []
    @State private var newSite = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(loc("Aktivität", "Activity")).font(.headline)
            Text(loc("Eigene Einträge (Websites)", "Own entries (websites)"))
                .font(.caption).foregroundStyle(.secondary)
            ForEach(sites, id: \.self) { site in
                HStack {
                    Text(site)
                    Spacer()
                    Button { save(sites.filter { $0 != site }) } label: { Image(systemName: "minus.circle") }
                        .buttonStyle(.borderless)
                        .help(loc("Entfernen", "Remove"))
                }
            }
            HStack {
                TextField(loc("z. B. reddit.com", "e.g. reddit.com"), text: $newSite)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(add)
                Button(action: add) { Image(systemName: "plus.circle.fill") }
                    .buttonStyle(.borderless)
                    .disabled(Preferences.normalizedSite(newSite).isEmpty)
            }
            Text(loc(
                "Diese Websites erscheinen in der Aktivität als eigene Zeilen, über alle Browser zusammengezählt (inkl. Subdomains). Alle anderen stehen aufklappbar unter ihrem Browser.",
                "These websites appear as their own rows in Activity, summed across browsers (subdomains included). All others fold out under their browser."
            ))
            .font(.caption).foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .onAppear { sites = preferences.activitySites }
    }

    private func add() {
        guard !Preferences.normalizedSite(newSite).isEmpty else { return }
        save(sites + [newSite])
        newSite = ""
    }

    private func save(_ list: [String]) {
        preferences.activitySites = list
        sites = preferences.activitySites
    }
}
