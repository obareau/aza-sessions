import AppKit
import AVFoundation
import AZACore
import SwiftUI

/// Dans la fiche d'un projet : le disque, ses morceaux dans l'ordre, et
/// l'écoute d'une traite.
struct DiscView: View {
    @EnvironmentObject var store: Store
    @Binding var project: Project
    var openSession: (Int) -> Void
    @StateObject private var player = VigiePlayer()
    @Local private var audio: [Int: VigieTake] = [:]
    /// Les prises de chaque séance du disque, pour en choisir une autre.
    @Local private var takes: [Int: [VigieTake]] = [:]
    @Local private var loaded = false
    @Local private var copied = false

    static let types = ["wav", "aif", "aiff", "flac", "mp3", "m4a", "caf"]

    private var sessions: [Session] {
        let ids = Set(project.tracks.compactMap(\.sessionId))
        return store.data.sessions.filter { ids.contains($0.id) }
    }

    var body: some View {
        let total = project.tracks.compactMap { audio[$0.id]?.seconds }.reduce(0, +)
        Section {
            if project.tracks.isEmpty {
                Text("Mets ici les morceaux du disque : « + Disque » dans la liste des séances plus bas, ou un fichier audio.")
                    .azaFont(.caption).foregroundStyle(.secondary)
            }
            if !project.tracks.isEmpty {
                // Un seul bloc : en lignes séparées, le Form les tassait à chaque ajout.
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(project.tracks.enumerated()), id: \.element.id) { i, t in
                        if i > 0 { Divider() }
                        row(t, i)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                if !audio.isEmpty {
                    Button { if player.playing == nil { play(from: 0) } else { player.stop() } } label: {
                        Label(player.playing == nil ? "Écouter" : "Arrêter",
                              systemImage: player.playing == nil ? "play.fill" : "stop.fill")
                    }
                    .help("Écouter le disque d'une traite, du premier au dernier morceau")
                }
                Button { if let u = Panels.open(types: Self.types) { project.addToDisc(file: u) } } label: {
                    Label("Fichier…", systemImage: "waveform.badge.plus")
                }
                .help("Ajoute un fichier audio au bout du disque. Il reste où il est, AZA ne le copie pas.")
                Spacer()
                if !project.tracks.isEmpty {
                    Button(copied ? "Copiée ✓" : "Copier la liste") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(store.data.discText(project, seconds: audio.mapValues(\.seconds)), forType: .string)
                        copied = true
                    }
                    .buttonStyle(.borderless).help("Copie les titres et les durées, en texte")
                }
            }
            if loaded && !project.tracks.isEmpty {
                Text(project.discTodo(audio: Set(audio.keys))).azaFont(.caption).foregroundStyle(.secondary)
            }
        } header: {
            let n = project.tracks.count
            Text("LE DISQUE" + (n == 0 ? "" : " · \(n) MORCEAU\(n > 1 ? "X" : "")") + (total > 0 ? " · \(VigieLink.duration(total))" : ""))
                .azaHeading()
        }
        .task(id: project.tracks.map { "\($0.id)|\($0.sessionId ?? 0)|\($0.takeId)|\($0.file)" }
              + sessions.map { "\($0.id)|\($0.date)|\($0.audioFile)|\($0.title)|\($0.vigieJams)" }) { await load() }
        .onChange(of: project.tracks) { _ in copied = false }
        .onDisappear { player.stop() }
    }

    private func binding(_ id: Int) -> Binding<DiscTrack> {
        Binding(get: { project.tracks.first { $0.id == id } ?? DiscTrack(id: id) },
                set: { new in if let i = project.tracks.firstIndex(where: { $0.id == id }) { project.tracks[i] = new } })
    }

    private func row(_ t: DiscTrack, _ i: Int) -> some View {
        let on = player.playing == t.playId
        let b = binding(t.id)
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text("\(i + 1)").azaFont(.body, mono: true)
                    .foregroundStyle(on ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary)).frame(width: 20, alignment: .trailing)
                Button { if on { player.stop() } else { play(from: i) } } label: {
                    Image(systemName: on ? "stop.fill" : "play.fill").frame(width: 16)
                }
                .buttonStyle(.borderless).disabled(audio[t.id] == nil)
                .accessibilityLabel(on ? "Arrêter" : "Écouter à partir du morceau \(i + 1)")
                .help(on ? "Arrêter" : "Écouter le disque à partir d'ici")
                TextField("Titre", text: b.title, prompt: Text(store.data.title(of: DiscTrack(id: 0, sessionId: t.sessionId))))
                    .labelsHidden().azaFont(.body, mono: true)
                Text(audio[t.id].map { VigieLink.duration($0.seconds) } ?? "–:––").azaFont(.body, mono: true).foregroundStyle(.secondary)
            }
            HStack(spacing: 8) {
                Picker("État", selection: b.status) {
                    ForEach(DiscTrack.State.allCases, id: \.self) { Text($0.label).tag($0.rawValue) }
                }
                .labelsHidden().fixedSize()
                Text(source(t)).azaFont(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                Spacer(minLength: 4)
                Button { project.moveTrack(t.id, by: -1) } label: { arrow("chevron.up") }
                    .disabled(i == 0).accessibilityLabel("Monter le morceau \(i + 1)").help("Monter")
                Button { project.moveTrack(t.id, by: 1) } label: { arrow("chevron.down") }
                    .disabled(i == project.tracks.count - 1).accessibilityLabel("Descendre le morceau \(i + 1)").help("Descendre")
                options(t, b)
            }
            .buttonStyle(.borderless).padding(.leading, 28)
            if on { ProgressView(value: player.progress).progressViewStyle(.linear) }
        }
    }

    private func arrow(_ name: String) -> some View {
        Image(systemName: name).frame(width: 20, height: 16).contentShape(Rectangle())
    }

    private func options(_ t: DiscTrack, _ b: Binding<DiscTrack>) -> some View {
        Menu {
            let list = t.sessionId.flatMap { takes[$0] } ?? []
            if t.file.isEmpty && list.count > 1 {
                Picker("Prise", selection: b.takeId) {
                    Text("La dernière ★, sinon la dernière").tag("")
                    ForEach(list) { k in Text("\(Clock.stamp(k.date)) · \(VigieLink.duration(k.seconds))\(k.star ? " ★" : "")").tag(k.id) }
                }
            }
            Button(t.file.isEmpty ? "Jouer un fichier audio à la place…" : "Changer de fichier audio…") {
                if let u = Panels.open(types: Self.types) { b.wrappedValue.file = Project.short(u) }
            }
            if !t.file.isEmpty && t.sessionId != nil { Button("Revenir à la prise de la séance") { b.wrappedValue.file = "" } }
            if let s = t.sessionId { Button("Ouvrir la séance") { player.stop(); openSession(s) } }
            Divider()
            Button("Retirer du disque") {
                if player.playing == t.playId { player.stop() }
                project.tracks.removeAll { $0.id == t.id }
            }
        } label: { Image(systemName: "ellipsis.circle") }
            .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
            .accessibilityLabel("Options du morceau").help("Choisir la prise ou le fichier, ouvrir la séance, retirer du disque")
    }

    /// D'où vient le son, ou pourquoi il n'y en a pas.
    private func source(_ t: DiscTrack) -> String {
        if !t.file.isEmpty {
            let name = (t.file as NSString).lastPathComponent
            return loaded && audio[t.id] == nil ? "Introuvable : \(name)" : name
        }
        guard let s = store.data.sessions.first(where: { $0.id == t.sessionId }) else { return "Séance supprimée" }
        if loaded && audio[t.id] == nil { return "\(s.date) · sans prise" }
        return s.date + (audio[t.id]?.star == true ? " · prise ★" : "")
    }

    private func play(from i: Int) { player.play(project.tracks.dropFirst(i).compactMap { audio[$0.id] }) }

    private func load() async {
        let tracks = project.tracks, list = sessions, base = VigieTakesView.base()
        let r = await Task.detached(priority: .utility) { () -> ([Int: [VigieTake]], [Int: VigieTake]) in
            var takes: [Int: [VigieTake]] = [:], audio: [Int: VigieTake] = [:]
            if let base { for s in list { takes[s.id] = VigieLink.takes(for: s, base: base) } }
            for t in tracks {
                audio[t.id] = t.audio(takes: t.sessionId.flatMap { takes[$0] } ?? []) { (try? AVAudioPlayer(contentsOf: $0))?.duration }
            }
            return (takes, audio)
        }.value
        guard !Task.isCancelled else { return }
        (takes, audio) = r
        loaded = true
    }
}
