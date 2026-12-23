import AppKit
import AVFoundation
import AZACore
import SwiftUI

/// L'écran « Disque » : le vinyle d'un projet, et ses morceaux.
struct DiscPane: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav

    var body: some View {
        let list = store.data.projects
        let id = nav.disc ?? list.first { !$0.tracks.isEmpty }?.id ?? store.data.projectsByStatus.first?.id
        Group {
            if let i = list.firstIndex(where: { $0.id == id }) {
                DiscView(project: $store.data.projects[i]).id(list[i].id)
            } else {
                VStack(spacing: 12) {
                    Text("Un disque appartient à un projet.").foregroundStyle(.secondary)
                    Button("Créer un projet") { nav.pane = .projects }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationTitle("Disque")
    }
}

struct DiscView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    @Environment(\.azaStyle) private var style
    @Binding var project: Project
    @StateObject private var player = VigiePlayer()
    @Local private var audio: [Int: VigieTake] = [:]
    @Local private var waves: [Int: [Float]] = [:]
    /// Les prises de chaque séance du disque, pour en choisir une autre.
    @Local private var takes: [Int: [VigieTake]] = [:]
    @Local private var loaded = false
    @Local private var copied = false
    @Local private var hover: Int?
    @Local private var over = false

    static let types = ["wav", "aif", "aiff", "flac", "mp3", "m4a", "caf"]

    private var sessions: [Session] {
        let ids = Set(project.tracks.compactMap(\.sessionId))
        return store.data.sessions.filter { ids.contains($0.id) }
    }
    private var current: Int? { project.tracks.firstIndex { $0.playId == player.playing } }
    private var total: Double { project.tracks.compactMap { audio[$0.id]?.seconds }.reduce(0, +) }
    private var ink: Color { style.palette?.text ?? .primary }

    var body: some View {
        GeometryReader { g in
            let wide = g.size.width > 680
            let layout = wide ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
            layout {
                platter
                    .frame(width: wide ? max(330, g.size.width * 0.53) : nil, height: wide ? nil : g.size.height * 0.52)
                sleeve
            }
        }
        .overlay {
            if over { RoundedRectangle(cornerRadius: 6).strokeBorder(style.accent, lineWidth: 3).padding(6).allowsHitTesting(false) }
        }
        .dropDestination(for: URL.self) { urls, _ in
            let good = urls.filter { Self.types.contains($0.pathExtension.lowercased()) }
            good.forEach { project.addToDisc(file: $0) }
            return !good.isEmpty
        } isTargeted: { over = $0 }
        .task(id: project.tracks.map { "\($0.id)|\($0.sessionId ?? 0)|\($0.takeId)|\($0.file)" }.sorted()
              + sessions.map { "\($0.id)|\($0.date)|\($0.audioFile)|\($0.title)|\($0.vigieJams)" }) { await load() }
        .onChange(of: project.tracks) { _ in copied = false }
        .onDisappear { player.stop() }
    }

    // MARK: Platine

    private var platter: some View {
        let rings = DiscGroove.rings(project.tracks.map { audio[$0.id]?.seconds })
        let i = current
        return VStack(spacing: 10) {
            VinylView(title: project.title, tracks: project.tracks, rings: rings, waves: waves, playing: i,
                      spinning: player.playing != nil && !player.paused,
                      needle: i.flatMap { DiscGroove.position($0, player.progress, rings) }, hover: $hover,
                      drop: { x in
                          guard let x, let h = DiscGroove.hit(x, rings) else { player.stop(); return }
                          play(from: h.index, at: h.progress)
                      },
                      tapLabel: toggle)
                .help("Clique ou glisse sur le disque pour poser l'aiguille. L'étiquette lance ou met en pause.")
            Text(shown.map { "\($0 + 1). " + store.data.title(of: project.tracks[$0]) } ?? (project.tracks.isEmpty ? "Disque vierge" : "Pose l'aiguille"))
                .azaFont(.title3, mono: true).lineLimit(1)
                .foregroundStyle(shown != nil && shown == i ? AnyShapeStyle(style.accent) : AnyShapeStyle(.secondary))
            HStack(spacing: 22) {
                Button { if let i { play(from: player.progress < 0.03 ? previous(i) : i) } } label: { Image(systemName: "backward.fill") }
                    .accessibilityLabel("Morceau précédent").disabled(i == nil)
                Button(action: toggle) {
                    Image(systemName: player.playing != nil && !player.paused ? "pause.fill" : "play.fill")
                        .font(.system(size: 20)).foregroundStyle(Vinyl.wax)
                        .frame(width: 50, height: 50).background(Circle().fill(style.accent)).contentShape(Circle())
                }
                .accessibilityLabel("Lecture du disque").disabled(audio.isEmpty).opacity(audio.isEmpty ? 0.35 : 1)
                Button { player.skip() } label: { Image(systemName: "forward.fill") }
                    .accessibilityLabel("Morceau suivant").disabled(i == nil)
            }
            .buttonStyle(.plain).font(.system(size: 17))
            if player.stalled {
                Text(VigiePlayer.stalledText).azaFont(.caption).foregroundStyle(style.accent).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 12)
            } else {
                Text("\(VigieLink.duration(elapsed)) / \(VigieLink.duration(total))").azaFont(.callout, mono: true).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 6).padding(.vertical, 14)
    }

    /// Le morceau nommé sous le disque : celui qu'on survole, sinon celui qui joue.
    private var shown: Int? { (hover ?? current).flatMap { project.tracks.indices.contains($0) ? $0 : nil } }

    private var elapsed: Double {
        guard let i = current else { return 0 }
        let before = project.tracks[..<i].compactMap { audio[$0.id]?.seconds }.reduce(0, +)
        return before + player.progress * (audio[project.tracks[i].id]?.seconds ?? 0)
    }

    private func previous(_ i: Int) -> Int { project.tracks[..<i].lastIndex { audio[$0.id] != nil } ?? i }

    private func toggle() {
        if player.playing == nil { play(from: 0) } else { player.pause() }
    }

    private func play(from i: Int, at f: Double = 0) {
        guard project.tracks.indices.contains(i) else { return }
        // Une plage sans son : on passe au morceau suivant, depuis son début.
        let start = audio[project.tracks[i].id] == nil ? 0 : f
        player.play(project.tracks.dropFirst(i).compactMap { audio[$0.id] }, at: start)
    }

    // MARK: Pochette

    private var sleeve: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    Text(project.title.uppercased()).azaFont(.largeTitle, mono: true).fontWeight(.bold).lineLimit(2).minimumScaleFactor(0.6)
                    Spacer(minLength: 8)
                    if store.data.projects.count > 1 {
                        Menu {
                            ForEach(store.data.projectsByStatus) { p in
                                Button(p.title + (p.tracks.isEmpty ? "" : " · \(p.tracks.count)")) { player.stop(); nav.disc = p.id }
                            }
                        } label: { Image(systemName: "square.stack") }
                            .menuStyle(.borderlessButton).fixedSize().help("Voir le disque d'un autre projet")
                    }
                }
                if !project.tracks.isEmpty {
                    let n = project.tracks.count, ready = project.readyTracks
                    Text("\(n) MORCEAU\(n > 1 ? "X" : "") · \(VigieLink.duration(total)) · " + (ready == n ? "TOUT EST PRÊT" : "\(ready) PRÊT\(ready > 1 ? "S" : "") SUR \(n)"))
                        .azaFont(.caption, mono: true).foregroundStyle(ready == n ? AnyShapeStyle(style.accent) : AnyShapeStyle(.secondary))
                    HStack(spacing: 3) {
                        ForEach(project.tracks) { t in
                            Rectangle().fill(t.state == .ready ? style.accent : ink.opacity(t.state == .mix ? 0.45 : 0.15)).frame(height: 5)
                        }
                    }
                    .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 16).padding(.top, 18).padding(.bottom, 10)
            if project.tracks.isEmpty { empty } else {
                List {
                    ForEach(Array(project.tracks.enumerated()), id: \.element.id) { i, t in row(t, i) }
                        .onMove { project.tracks.move(fromOffsets: $0, toOffset: $1) }
                }
                .listStyle(.plain).scrollContentBackground(.hidden)
            }
            Divider()
            HStack {
                add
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
            .padding(.horizontal, 16).padding(.vertical, 10)
        }
    }

    private var empty: some View {
        let list = project.discCandidates(store.data.sessions)
        return VStack(alignment: .leading, spacing: 12) {
            Text("Ce disque est vierge.\nGlisse des fichiers audio ici, ou pars de tes séances.").foregroundStyle(.secondary)
            if !list.isEmpty {
                Button("Graver \(list.count == 1 ? "la meilleure séance" : "les \(list.count) meilleures séances")") { list.forEach { project.addToDisc($0) } }
                    .buttonStyle(.borderedProminent)
                    .help("Les séances du projet notées 4 ★ ou plus ; sinon toutes, sauf les ratées")
            }
            Spacer()
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
    }

    private var add: some View {
        let used = Set(project.tracks.compactMap(\.sessionId))
        let free = store.data.sessions.filter { $0.projectId == project.id && $0.sessionType == "music" && !used.contains($0.id) }
        return Menu {
            ForEach(free) { s in Button("\(s.displayTitle) · \(s.date)") { project.addToDisc(s) } }
            if !free.isEmpty { Divider() }
            Button("Fichier audio…") { if let u = Panels.open(types: Self.types) { project.addToDisc(file: u) } }
        } label: { Label("Ajouter", systemImage: "plus") }
            .menuStyle(.borderlessButton).fixedSize()
            .help("Une séance du projet, ou un fichier audio. AZA ne copie pas le fichier : il reste où il est.")
    }

    private func binding(_ id: Int) -> Binding<DiscTrack> {
        Binding(get: { project.tracks.first { $0.id == id } ?? DiscTrack(id: id) },
                set: { new in if let i = project.tracks.firstIndex(where: { $0.id == id }) { project.tracks[i] = new } })
    }

    private func row(_ t: DiscTrack, _ i: Int) -> some View {
        let on = current == i, b = binding(t.id)
        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 8) {
                Button { on ? player.pause() : play(from: i) } label: {
                    Group {
                        if on || hover == i { Image(systemName: on && !player.paused ? "pause.fill" : "play.fill") }
                        else { Text(String(format: "%02d", i + 1)).azaFont(.body, mono: true) }
                    }
                    .foregroundStyle(on ? AnyShapeStyle(style.accent) : AnyShapeStyle(.secondary)).frame(width: 24, height: 18).contentShape(Rectangle())
                }
                .buttonStyle(.plain).disabled(audio[t.id] == nil)
                .accessibilityLabel(on ? "Pause" : "Écouter à partir du morceau \(i + 1)")
                TextField("Titre", text: b.title, prompt: Text(store.data.title(of: DiscTrack(id: 0, sessionId: t.sessionId))).foregroundColor(ink))
                    .textFieldStyle(.plain).labelsHidden().azaFont(.headline, mono: true)
                    .foregroundStyle(on ? style.accent : ink)
                Button { b.wrappedValue.status = t.state.next.rawValue } label: {
                    Text(t.state.label.uppercased()).azaFont(.caption2, mono: true).fixedSize()
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .foregroundStyle(t.state == .ready ? Vinyl.wax : ink.opacity(t.state == .mix ? 1 : 0.6))
                        .background(t.state == .ready ? style.accent : .clear)
                        .overlay(Rectangle().strokeBorder(t.state == .ready ? style.accent : ink.opacity(t.state == .mix ? 0.6 : 0.25)))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain).accessibilityLabel("État du morceau \(i + 1) : \(t.state.label)")
                .help("Cliquer pour changer : à travailler, à mixer, prêt")
                options(t, b, i)
            }
            HStack(spacing: 8) {
                if let a = audio[t.id] {
                    GeometryReader { g in
                        WaveBars(wave: waves[t.id] ?? [], progress: on ? player.progress : nil, ink: ink, accent: style.accent).equatable()
                            .contentShape(Rectangle())
                            .gesture(SpatialTapGesture().onEnded { play(from: i, at: min(0.999, max(0, $0.location.x / g.size.width))) })
                    }
                    .frame(height: 24).help("Cliquer pour écouter à partir de cet endroit")
                    Text(VigieLink.duration(a.seconds)).azaFont(.caption, mono: true).foregroundStyle(.secondary)
                } else {
                    Text(loaded ? missing(t) : "…").azaFont(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                        .frame(height: 24)
                }
            }
            .padding(.leading, 32)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 5)
        .onHover { h in if h { hover = i } else if hover == i { hover = nil } }
        .listRowBackground(on ? style.accent.opacity(0.10) : hover == i ? ink.opacity(0.05) : .clear)
    }

    private func options(_ t: DiscTrack, _ b: Binding<DiscTrack>, _ i: Int) -> some View {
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
            if let s = t.sessionId { Button("Ouvrir la séance") { player.stop(); nav.open(session: s) } }
            Divider()
            Button("Monter") { project.moveTrack(t.id, by: -1) }.disabled(i == 0)
            Button("Descendre") { project.moveTrack(t.id, by: 1) }.disabled(i == project.tracks.count - 1)
            Divider()
            Button("Retirer du disque") {
                if player.playing == t.playId { player.stop() }
                project.tracks.removeAll { $0.id == t.id }
            }
        } label: { Image(systemName: "ellipsis") }
            .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
            .accessibilityLabel("Options du morceau \(i + 1)").help("Prise ou fichier joué, ordre, séance, retirer. L'ordre se change aussi en glissant la ligne.")
    }

    /// Pourquoi un morceau n'a pas de son.
    private func missing(_ t: DiscTrack) -> String {
        if !t.file.isEmpty { return "Introuvable : \((t.file as NSString).lastPathComponent)" }
        guard let s = store.data.sessions.first(where: { $0.id == t.sessionId }) else { return "Séance supprimée" }
        return "\(s.date) · pas de prise : menu ⋯ pour choisir un fichier"
    }

    // MARK: Sons

    /// Formes déjà lues, par fichiers : revenir sur l'écran ne relit rien.
    private static var shapes: [String: [Float]] = [:]

    private func load() async {
        let tracks = project.tracks, list = sessions, bases = VigieTakesView.bases()
        let r = await Task.detached(priority: .utility) { () -> ([Int: [VigieTake]], [Int: VigieTake]) in
            var takes: [Int: [VigieTake]] = [:], audio: [Int: VigieTake] = [:]
            if !bases.isEmpty { for s in list { takes[s.id] = VigieLink.takes(for: s, bases: bases) } }
            for t in tracks {
                audio[t.id] = t.audio(takes: t.sessionId.flatMap { takes[$0] } ?? []) { (try? AVAudioPlayer(contentsOf: $0))?.duration }
            }
            return (takes, audio)
        }.value
        guard !Task.isCancelled else { return }
        (takes, audio) = r
        loaded = true
        for t in tracks {
            guard let files = r.1[t.id]?.files else { waves[t.id] = nil; continue }
            let key = files.map { u in
                let d = (try? FileManager.default.attributesOfItem(atPath: u.path))?[.modificationDate] as? Date
                return "\(u.path)@\(d?.timeIntervalSince1970 ?? 0)"
            }.joined(separator: "|")
            if let w = Self.shapes[key] { waves[t.id] = w; continue }
            let w = await Task.detached(priority: .utility) { Waveform.shape(files) }.value
            guard !Task.isCancelled else { return }
            Self.shapes[key] = w
            waves[t.id] = w
        }
    }
}

/// Dans la fiche d'un projet : où en est son disque, et la porte vers lui.
struct DiscSummary: View {
    @EnvironmentObject var nav: Nav
    let project: Project

    var body: some View {
        Section {
            HStack(spacing: 12) {
                Image(systemName: "opticaldisc").font(.system(size: 26)).foregroundStyle(.tint)
                VStack(alignment: .leading, spacing: 2) {
                    let n = project.tracks.count
                    Text(n == 0 ? "Vierge" : "\(n) morceau\(n > 1 ? "x" : "")").azaFont(.body, mono: true)
                    Text(n == 0 ? "« + Disque » sur une séance, plus bas" : "\(project.readyTracks) prêt\(project.readyTracks > 1 ? "s" : "") sur \(n)")
                        .azaFont(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Ouvrir le disque") { nav.disc = project.id; nav.pane = .disc }
            }
        } header: { Text("LE DISQUE").azaHeading() }
    }
}
