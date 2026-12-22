import AZACore
import SwiftUI

/// En tête de « Ce soir » : une séance marquée qui attend une suite, à côté du
/// tirage au sort. Invisible tant que rien n'est marqué.
struct ResumeView: View {
    @Environment(\.azaStyle) private var style
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    @EnvironmentObject var prefs: Prefs
    @StateObject private var player = VigiePlayer()
    @Local private var starred: [Int: [VigieTake]] = [:]
    /// La séance affichée ; retenue par son identifiant, l'ordre pouvant changer.
    @Local private var shown: Int?

    var body: some View {
        let list = store.data.resumeCandidates(starred: starred)
        let index = list.firstIndex { $0.id == shown } ?? 0
        VStack(spacing: 0) {
            if !list.isEmpty { card(list[index], index: index, list: list) }
        }
        .task { await loadStars() }
        .onDisappear { player.stop() }
    }

    private func card(_ c: ResumeCandidate, index: Int, list: [ResumeCandidate]) -> some View {
        let s = c.session
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("REPRENDRE").azaHeading()
                Text(c.reasons.joined(separator: " · ")).azaFont(.caption).foregroundStyle(.secondary)
                Spacer()
                if list.count > 1 {
                    Text("\(index + 1) / \(list.count)").azaFont(.caption, mono: true).foregroundStyle(.secondary)
                    Button("Une autre") { player.stop(); shown = list[(index + 1) % list.count].id }
                        .help("Voir une autre séance à reprendre")
                }
            }
            Text(s.displayTitle).azaFont(.title2, mono: true).lineLimit(2)
            Text(([s.date] + s.allGear).joined(separator: " · "))
                .azaFont(.caption).foregroundStyle(.secondary).lineLimit(2)
            let notes = s.comments.trimmingCharacters(in: .whitespacesAndNewlines)
            if !notes.isEmpty { Text(notes).lineLimit(3) }
            ForEach(c.starred.prefix(3)) { take($0) }
            HStack {
                Button { resume(s) } label: { Label("Reprendre en direct", systemImage: "record.circle") }
                    .help("Démarre une séance avec le même matériel, liée à celle-ci")
                Button {
                    nav.print(PrintJob(title: "Fiche de rappel",
                                       html: Sheets.recall(s, data: store.data, version: Store.version),
                                       fileName: "rappel_\(s.date)_\(s.id)"))
                } label: { Label("Fiche de rappel", systemImage: "printer") }
                    .help("La chaîne et les façades relevées, pour rebrancher le même setup")
                Button("Ouvrir la séance") { nav.open(session: s.id) }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 6).fill(prefs.palette?.surface ?? Color(nsColor: .controlBackgroundColor)))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(style.accent.opacity(0.25)))
    }

    private func take(_ t: VigieTake) -> some View {
        let on = player.playing == t.id
        return HStack(spacing: 8) {
            Button { player.toggle(t) } label: { Image(systemName: on ? "stop.fill" : "play.fill").frame(width: 16) }
                .buttonStyle(.borderless)
                .accessibilityLabel(on ? "Arrêter la prise" : "Écouter la prise")
                .help(on ? "Arrêter" : "Écouter toutes les pistes")
            Text("★ " + VigieLink.duration(t.seconds)).azaFont(.body, mono: true)
            Text(t.note.isEmpty ? t.labels.joined(separator: " · ") : t.note)
                .azaFont(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
    }

    private func resume(_ s: Session) {
        guard store.data.live == nil || Panels.confirm(
            "Une séance est déjà en cours", "La remplacer par cette reprise ? Ses notes en direct seront perdues.",
            ok: "Remplacer") else { return }
        player.stop()
        store.data.live = store.data.live(resuming: s)
        nav.pane = .live
    }

    private func loadStars() async {
        guard let base = VigieTakesView.base() else { return }
        let sessions = store.data.sessions
        starred = await Task.detached(priority: .utility) {
            VigieLink.starredTakes(sessions: sessions, base: base)
        }.value
    }
}
