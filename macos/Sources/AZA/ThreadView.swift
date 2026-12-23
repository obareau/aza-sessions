import AZACore
import SwiftUI

/// Dans la fiche d'une séance : le morceau suivi de séance en séance, quand
/// d'autres séances lui sont liées. Invisible pour une séance isolée.
struct ThreadView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    let session: Session
    var onOpen: (Int) -> Void
    @StateObject private var player = VigiePlayer()
    @Local private var takes: [Int: [VigieTake]] = [:]

    var body: some View {
        let list = store.data.thread(of: session.id)
        if list.count > 1 {
            let playlist = list.flatMap { VigieLink.highlights(takes[$0.id] ?? []) }
            Section {
                ForEach(Array(list.enumerated()), id: \.element.id) { i, s in
                    row(s, number: i + 1, previous: i > 0 ? list[i - 1] : nil)
                }
                HStack {
                    if !playlist.isEmpty {
                        Button {
                            if player.playing == nil { player.play(playlist) } else { player.stop() }
                        } label: {
                            Label(player.playing == nil ? "Écouter dans l'ordre" : "Arrêter",
                                  systemImage: player.playing == nil ? "play.fill" : "stop.fill")
                        }
                        .help("Les prises ★ de chaque séance, sinon sa dernière prise, de la première à la dernière séance")
                    }
                    Spacer()
                    if let last = list.last {
                        Button { if store.resume(last) { player.stop(); nav.pane = .live } } label: {
                            Label("Reprendre la dernière", systemImage: "record.circle")
                        }
                        .help("Démarre une séance avec le matériel de « \(last.displayTitle) », liée à elle")
                    }
                }
            } header: {
                let min = list.compactMap(\.durationMin).reduce(0, +)
                Text("SUIVI DU MORCEAU · \(list.count) SÉANCES" + (min > 0 ? " · \(min) MIN" : "")).azaHeading()
            }
            .task(id: list.map { "\($0.id)|\($0.date)|\($0.audioFile)|\($0.title)|\($0.vigieJams)" }) { await load(list) }
            .onDisappear { player.stop() }
        }
    }

    private func row(_ s: Session, number: Int, previous: Session?) -> some View {
        let mine = takes[s.id] ?? []
        let best = VigieLink.highlights(mine)
        let on = best.contains { $0.id == player.playing }
        let here = s.id == session.id
        return HStack(alignment: .top, spacing: 10) {
            Text("\(number)").azaFont(.body, mono: true)
                .foregroundStyle(here ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary)).frame(width: 20, alignment: .trailing)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    if here {
                        Text(s.displayTitle).azaFont(.body, mono: true).lineLimit(1)
                        Text("cette séance").azaFont(.caption).foregroundStyle(.tint)
                    } else {
                        Button(s.displayTitle) { player.stop(); onOpen(s.id) }
                            .buttonStyle(.link).azaFont(.body, mono: true).lineLimit(1).help("Ouvrir cette séance")
                    }
                }
                Text(facts(s, takes: mine.count)).azaFont(.caption, mono: true).foregroundStyle(.secondary).lineLimit(1)
                // Deux suites à la même séance : dire laquelle est reprise.
                if let p = s.linkedSession, p != previous?.id, let old = store.data.sessions.first(where: { $0.id == p }) {
                    Text("↳ reprend « \(old.displayTitle) »").azaFont(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                let notes = s.comments.trimmingCharacters(in: .whitespacesAndNewlines)
                if !notes.isEmpty && !here { Text(notes).azaFont(.caption).lineLimit(2) }
            }
            Spacer(minLength: 4)
            if !best.isEmpty {
                Button { if on { player.stop() } else { player.play(best) } } label: {
                    Image(systemName: on ? "stop.fill" : "play.fill").frame(width: 16)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(on ? "Arrêter" : "Écouter la séance \(number)")
                .help(on ? "Arrêter" : "Écouter ses prises ★, sinon sa dernière prise")
            }
        }
    }

    private func facts(_ s: Session, takes n: Int) -> String {
        [s.date, s.durationMin.map { "\($0) min" } ?? "", String(repeating: "★", count: s.rating ?? 0),
         String(repeating: "⚡", count: s.energyLevel ?? 0), n > 0 ? "\(n) prise\(n > 1 ? "s" : "")" : "",
         s.failed ? "✕ ratée" : "", s.toRework ? "↻" : "", s.releasePotential ? "◆" : ""].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private func load(_ list: [Session]) async {
        let bases = VigieTakesView.bases()
        guard !bases.isEmpty else { return }
        takes = await Task.detached(priority: .utility) {
            Dictionary(uniqueKeysWithValues: list.map { ($0.id, VigieLink.takes(for: $0, bases: bases)) })
        }.value
    }
}
