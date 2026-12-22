import AppKit
import AVFoundation
import AZACore
import SwiftUI

/// Réécoute d'une prise Vigie : toutes ses pistes en même temps, calées
/// sur une même horloge. Une seule prise à la fois.
@MainActor
final class VigiePlayer: ObservableObject {
    @Published private(set) var playing: String?
    @Published private(set) var progress: Double = 0
    private var players: [AVAudioPlayer] = []
    private var timer: Timer?
    /// Prises à jouer ensuite (suivi d'un morceau).
    private var queue: [VigieTake] = []

    func toggle(_ t: VigieTake) {
        if playing == t.id { stop() } else { play([t]) }
    }

    /// Joue des prises l'une après l'autre.
    func play(_ takes: [VigieTake]) {
        stop()
        queue = takes
        next()
    }

    private func next() {
        halt()
        while !queue.isEmpty { if start(queue.removeFirst()) { return } }
    }

    /// Faux si aucun fichier de la prise ne se lit.
    private func start(_ t: VigieTake) -> Bool {
        let ps = t.files.compactMap { try? AVAudioPlayer(contentsOf: $0) }
        guard let first = ps.first else { return false }
        ps.forEach { $0.prepareToPlay() }
        let start = first.deviceCurrentTime + 0.1
        ps.forEach { $0.play(atTime: start) }
        players = ps
        playing = t.id
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let p = self.players.first, p.duration > 0 else { return }
                if !self.players.contains(where: \.isPlaying) && p.currentTime == 0 { self.next(); return }
                self.progress = p.currentTime / p.duration
            }
        }
        return true
    }

    func stop() {
        queue = []
        halt()
    }

    private func halt() {
        players.forEach { $0.stop() }
        players = []
        playing = nil
        progress = 0
        timer?.invalidate(); timer = nil
    }
}

/// Dans la fiche d'une séance : les prises que Vigie a enregistrées pour elle.
/// Lecture seule : rien n'est écrit dans le dossier de Vigie. La section
/// n'apparaît que si Vigie sert sur ce Mac.
struct VigieTakesView: View {
    @Binding var session: Session
    @StateObject private var player = VigiePlayer()
    @Local private var takes: [VigieTake] = []
    @Local private var loaded = false

    private var key: String { "\(session.id)|\(session.audioFile)|\(session.title)|\(session.date)|\(session.vigieJams)" }

    var body: some View {
        if let base = Self.base() {
            Section {
                if takes.isEmpty {
                    Text(loaded ? emptyHint : "Lecture du dossier de Vigie…")
                        .azaFont(.caption).foregroundStyle(.secondary)
                }
                ForEach(takes) { t in row(t) }
                ForEach(VigieLink.detachable(session), id: \.self) { k in
                    HStack {
                        Text("Jam rattachée : " + k.replacingOccurrences(of: "|", with: " · "))
                            .azaFont(.caption).foregroundStyle(.secondary).lineLimit(1)
                        Spacer()
                        Button("Détacher") { player.stop(); session.vigieJams.removeAll { $0 == k } }
                            .buttonStyle(.borderless)
                            .help("Défaire le lien : la jam revient au-dessus de la liste des séances. Aucune prise n'est supprimée.")
                    }
                }
                let lines = VigieLink.timestampLines(takes)
                if !lines.isEmpty {
                    let pending = VigieLink.mergeTimestamps(session.timestamps, lines).added
                    HStack {
                        Spacer()
                        Text(pending == 0 ? "Repères déjà dans les timestamps" : "")
                            .azaFont(.caption).foregroundStyle(.secondary)
                        if pending > 0 {
                            Button("Reprendre les repères dans Timestamps (\(pending) prise\(pending > 1 ? "s" : ""))") {
                                session.timestamps = VigieLink.mergeTimestamps(session.timestamps, lines).text
                            }
                            .help("Ajoute une ligne par prise : « Vigie 19:19:57 : ◆1 0:03 · ◆2 0:07 — note ». Rien de ce que tu as tapé n'est modifié.")
                        }
                    }
                }
            } header: {
                HStack {
                    Text("PRISES VIGIE" + (takes.isEmpty ? "" : " · \(takes.count) · \(VigieLink.duration(takes.reduce(0) { $0 + $1.seconds }))"))
                        .azaHeading()
                    Spacer()
                    ForEach(VigieLink.reports(for: takes), id: \.self) { r in
                        Button { NSWorkspace.shared.open(r) } label: { Label("Compte rendu", systemImage: "doc.text") }
                            .buttonStyle(.borderless)
                            .help("Ouvrir le compte rendu de jam écrit par Vigie : \(r.lastPathComponent)")
                    }
                    Button { reload(base) } label: { Image(systemName: "arrow.clockwise") }
                        .buttonStyle(.borderless)
                        .help("Relire le dossier de Vigie")
                }
            }
            .task(id: key) { reload(base) }
            .onDisappear { player.stop() }
        }
    }

    /// Dossier de Vigie, relu au plus toutes les 10 s (la vue est recréée à
    /// chaque frappe dans la fiche).
    private static var cache: (at: Date, url: URL?)?
    static func base() -> URL? {
        if let c = cache, Date().timeIntervalSince(c.at) < 10 { return c.url }
        let u = VigieLink.baseFolder()
        cache = (Date(), u)
        return u
    }

    private var emptyHint: String {
        let name = VigieLink.names(for: session).first ?? ""
        return "Aucune prise. Dans Vigie, choisir cette séance dans le menu AZA (session « \(name) ») avant de jouer."
    }

    @ViewBuilder
    private func row(_ t: VigieTake) -> some View {
        let on = player.playing == t.id
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 10) {
                Button { player.toggle(t) } label: {
                    Image(systemName: on ? "stop.fill" : "play.fill").frame(width: 16)
                }
                .buttonStyle(.borderless)
                .help(on ? "Arrêter" : "Écouter toutes les pistes")
                Text(Self.hour.string(from: t.date)).azaFont(.body, mono: true)
                Text(VigieLink.duration(t.seconds)).azaFont(.body, mono: true).foregroundStyle(.secondary)
                if t.star { Text("★").foregroundStyle(.orange) }
                if !t.markers.isEmpty {
                    Text("◆\(t.markers.count)").azaFont(.caption, mono: true).foregroundStyle(.secondary)
                        .help(t.markers.map { VigieLink.duration($0) }.joined(separator: " · "))
                }
                Text(t.labels.joined(separator: " · ")).azaFont(.caption).foregroundStyle(.secondary)
                    .lineLimit(1).truncationMode(.tail)
                Spacer()
                Button("Finder") { NSWorkspace.shared.activateFileViewerSelecting(t.files) }
                    .buttonStyle(.borderless)
            }
            if on {
                ProgressView(value: player.progress).progressViewStyle(.linear).tint(.orange)
            }
            if !t.note.isEmpty {
                Text(t.note).azaFont(.caption).foregroundStyle(.secondary).padding(.leading, 26)
            }
        }
    }

    private func reload(_ base: URL) {
        let s = session
        Task.detached(priority: .utility) {
            let list = VigieLink.takes(for: s, base: base)
            await MainActor.run { takes = list; loaded = true }
        }
    }

    private static let hour: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "HH:mm:ss"; return f
    }()
}
