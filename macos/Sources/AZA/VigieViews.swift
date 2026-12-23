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
    @Published private(set) var paused = false
    /// La sortie son du Mac ne répond pas (interface audio bloquée).
    @Published private(set) var stalled = false
    /// Numéro d'ouverture : un son ouvert trop tard est ignoré.
    private var turn = 0
    private var players: [AVAudioPlayer] = []
    private var timer: Timer?
    /// Prises à jouer ensuite (suivi d'un morceau).
    private var queue: [VigieTake] = []

    static let stalledText = "La sortie son du Mac ne répond pas. Débranche et rebranche l'interface audio, ou choisis une autre sortie dans Réglages Système › Son."

    func toggle(_ t: VigieTake) {
        if playing == t.id { stop() } else { play([t]) }
    }

    /// Joue des prises l'une après l'autre.
    func play(_ takes: [VigieTake], at fraction: Double = 0) {
        stop()
        queue = takes
        next(at: fraction)
    }

    /// Passe à la prise suivante.
    func skip() { next() }

    /// Met en pause, ou reprend là où on en était.
    func pause() {
        guard playing != nil, !players.isEmpty else { return }
        if paused { paused = false; launch(at: players.first?.currentTime ?? 0) }
        else { paused = true; players.forEach { $0.pause() } }
    }

    /// Va à un endroit de la prise en cours (0…1).
    func seek(_ fraction: Double) {
        guard let p = players.first else { return }
        players.forEach { $0.stop() }
        paused = false
        progress = min(0.999, max(0, fraction))
        launch(at: p.duration * progress)
    }

    /// Toutes les pistes repartent ensemble de la même seconde.
    private func launch(at seconds: Double) {
        guard let first = players.first else { return }
        let start = first.deviceCurrentTime + 0.1
        for p in players where seconds < p.duration { p.currentTime = seconds; p.play(atTime: start) }
    }

    private func next(at fraction: Double = 0) {
        halt()
        guard !queue.isEmpty else { return }
        start(queue.removeFirst(), at: min(0.999, max(0, fraction)))
    }

    /// Les lecteurs d'une prise, passés d'un fil à l'autre une seule fois.
    private struct Deck: @unchecked Sendable { var players: [AVAudioPlayer] }

    /// Ouvre la sortie son hors de l'interface : si l'interface audio du Mac
    /// est bloquée, cet appel peut ne jamais revenir, et AZA gèlerait.
    private func start(_ t: VigieTake, at fraction: Double) {
        turn += 1
        let mine = turn, files = t.files
        // Essais : `AZA -audioDevice <UID>` joue sur une autre sortie.
        let device = UserDefaults.standard.string(forKey: "audioDevice")
        playing = t.id
        progress = fraction
        DispatchQueue.global(qos: .userInitiated).async {
            let ps = files.compactMap { try? AVAudioPlayer(contentsOf: $0) }
            for p in ps {
                if let device { p.currentDevice = device }
                p.prepareToPlay()
            }
            let deck = Deck(players: ps)
            DispatchQueue.main.async { MainActor.assumeIsolated { self.begin(deck, turn: mine) } }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.turn == mine, self.playing != nil, self.players.isEmpty else { return }
                self.stop()
                self.stalled = true
            }
        }
    }

    private func begin(_ deck: Deck, turn mine: Int) {
        guard turn == mine, playing != nil else { return }
        stalled = false
        // Aucun fichier lisible : prise suivante.
        guard let first = deck.players.first else { next(); return }
        players = deck.players
        launch(at: first.duration * progress)
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !self.paused, let p = self.players.first, p.duration > 0 else { return }
                if !self.players.contains(where: \.isPlaying) && p.currentTime == 0 { self.next(); return }
                self.progress = p.currentTime / p.duration
            }
        }
    }

    func stop() {
        queue = []
        halt()
    }

    private func halt() {
        turn += 1
        stalled = false
        players.forEach { $0.stop() }
        players = []
        playing = nil
        paused = false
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
    @Local private var reports: [URL] = []
    @Local private var loaded = false

    private var key: String { "\(session.id)|\(session.audioFile)|\(session.title)|\(session.date)|\(session.vigieJams)" }

    var body: some View {
        let bases = Self.bases()
        if !bases.isEmpty {
            Section {
                if takes.isEmpty {
                    Text(loaded ? emptyHint : "Lecture des dossiers de Vigie…")
                        .azaFont(.caption).foregroundStyle(.secondary)
                }
                ForEach(takes) { t in row(t) }
                if player.stalled { Text(VigiePlayer.stalledText).azaFont(.caption).foregroundStyle(.orange) }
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
                    ForEach(reports, id: \.self) { r in
                        Button { NSWorkspace.shared.open(r) } label: { Label("Compte rendu", systemImage: "doc.text") }
                            .buttonStyle(.borderless)
                            .help("Ouvrir le compte rendu de jam écrit par Vigie : \((r.path as NSString).abbreviatingWithTildeInPath)")
                    }
                    Button { reload(bases) } label: { Image(systemName: "arrow.clockwise") }
                        .buttonStyle(.borderless)
                        .help("Relire les dossiers de Vigie")
                }
            }
            .task(id: key) { reload(bases) }
            .onDisappear { player.stop() }
        }
    }

    /// Dossiers de Vigie, relus au plus toutes les 10 s (la vue est recréée à
    /// chaque frappe dans la fiche).
    private static var cache: (at: Date, urls: [URL])?
    static func bases() -> [URL] {
        if let c = cache, Date().timeIntervalSince(c.at) < 10 { return c.urls }
        let u = VigieLink.baseFolders()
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

    private func reload(_ bases: [URL]) {
        let s = session
        Task.detached(priority: .utility) {
            let list = VigieLink.takes(for: s, bases: bases), found = VigieLink.reports(for: list, bases: bases)
            await MainActor.run { takes = list; reports = found; loaded = true }
        }
    }

    private static let hour: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "HH:mm:ss"; return f
    }()
}
