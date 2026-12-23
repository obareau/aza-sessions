import AppKit
import AZACore
import SwiftUI

/// Au-dessus de la liste des séances : les jams enregistrées dans Vigie qui
/// n'ont pas de séance. Rien ne se crée tout seul : un clic sur « Créer »
/// reprend le jour, la durée, le nom de prise et les repères.
/// Une jam peut aussi être rattachée à une séance déjà créée.
/// Invisible quand il n'y a rien à rattraper, ou sans Vigie sur ce Mac.
struct VigieJamsView: View {
    @EnvironmentObject var store: Store
    var onCreate: (Int) -> Void
    @Local private var jams: [VigieJam] = []
    @Local private var showAll = false
    /// Jams écartées à la main (essais, réglages) : un identifiant par ligne.
    @AppStorage(VigieJamsView.hiddenKey) private var hidden = ""

    static let hiddenKey = "vigieHiddenJams"

    /// Relire quand une séance change de nom ou de jour, est créée ou supprimée.
    private var key: Int {
        var h = Hasher()
        for s in store.data.sessions { h.combine(s.id); h.combine(s.date); h.combine(s.audioFile); h.combine(s.title); h.combine(s.vigieJams) }
        return h.finalize()
    }

    private var visible: [VigieJam] {
        let off = Set(hidden.components(separatedBy: "\n"))
        return jams.filter { !off.contains($0.id) }
    }

    var body: some View {
        let list = visible
        VStack(alignment: .leading, spacing: 6) {
            if !list.isEmpty {
                Text("JAMS VIGIE SANS SÉANCE · \(list.count)").azaHeading()
                ForEach(showAll ? list : Array(list.prefix(3))) { row($0) }
                if list.count > 3 {
                    Button(showAll ? "Réduire" : "Voir les \(list.count - 3) autres") { showAll.toggle() }
                        .buttonStyle(.borderless).azaFont(.caption)
                }
                Divider()
            }
        }
        .padding(.horizontal, list.isEmpty ? 0 : 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .task(id: key) {
            // Laisse finir la frappe dans la fiche avant de relire le dossier.
            try? await Task.sleep(nanoseconds: 300_000_000)
            if !Task.isCancelled { await reload() }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await reload() }
        }
    }

    private func row(_ j: VigieJam) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            line(j)
            // La séance du jour existe peut-être déjà sous un autre nom : éviter un doublon.
            if let s = VigieLink.sameDaySession(for: j, in: store.data.sessions) {
                Button("↳ Rattacher à « \(s.displayTitle) »") { attach(j, s.id) }
                    .buttonStyle(.link).azaFont(.caption).lineLimit(1)
                    .help("Relier cette jam à la séance du \(s.date) au lieu d'en créer une")
            }
        }
    }

    private func attach(_ j: VigieJam, _ id: Int) {
        store.attach(jam: j, to: id)
        onCreate(id)
    }

    private func line(_ j: VigieJam) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text(j.session).azaFont(.body, mono: true).lineLimit(1)
                    if j.stars > 0 { Text("★\(j.stars)").azaFont(.caption, mono: true).foregroundStyle(.tint) }
                }
                // Sans l'année : la colonne est étroite, et ces jams sont récentes (date entière en infobulle).
                Text("\(j.day.dropFirst(5)) · \(j.takes.count) prise\(j.takes.count > 1 ? "s" : "") · \(j.minutes) min")
                    .azaFont(.caption, mono: true).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
                    .help(j.day)
            }
            Spacer(minLength: 4)
            Button("Créer") { onCreate(store.newSession(jam: j)) }
                .fixedSize()
                .accessibilityLabel("Créer la séance")
                .help("Nouvelle séance avec le jour, la durée, le nom de prise, les repères et le matériel nommé dans les pistes")
            Menu {
                Section("Rattacher à la séance") {
                    ForEach(recent) { s in Button("\(s.date) — \(s.displayTitle)") { attach(j, s.id) } }
                }
            } label: { Image(systemName: "link") }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                .accessibilityLabel("Rattacher cette jam")
                .help("Rattacher cette jam à une séance existante")
            Button { hidden += (hidden.isEmpty ? "" : "\n") + j.id } label: { Image(systemName: "xmark") }
                .buttonStyle(.borderless)
                .accessibilityLabel("Masquer cette jam")
                .help("Masquer cette jam (rien n'est supprimé ; à réafficher depuis le menu des filtres)")
        }
    }

    private var recent: [Session] {
        Array(store.data.sessions.filter { $0.sessionType == "music" }.sorted { ($0.date, $0.id) > ($1.date, $1.id) }.prefix(15))
    }

    private func reload() async {
        let bases = VigieTakesView.bases()
        guard !bases.isEmpty else { jams = []; return }
        let sessions = store.data.sessions
        let asked = key
        let found = await Task.detached(priority: .utility) {
            VigieLink.orphanJams(sessions: sessions, bases: bases)
        }.value
        // Une lecture partie avant une création ne doit pas remettre la jam dans la liste.
        // (la clé a changé : une nouvelle lecture suit).
        guard asked == key else { return }
        if jams != found { jams = found }
    }
}
