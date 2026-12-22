import Foundation

// Le disque d'un projet : ses morceaux dans l'ordre, chacun avec le son retenu.
// AZA ne copie ni ne déplace aucun fichier audio, il retient lequel jouer.

public struct DiscTrack: Codable, Identifiable, Hashable, Sendable {
    public enum State: String, CaseIterable, Sendable {
        case rough = "", mix = "mixer", ready = "pret"
        public var label: String {
            switch self {
            case .rough: "À travailler"
            case .mix: "À mixer"
            case .ready: "Prêt"
            }
        }
    }

    public var id: Int
    public var title = ""
    /// La séance d'où vient le morceau ; `nil` pour un fichier seul.
    public var sessionId: Int?
    /// La prise Vigie choisie ; vide : la dernière prise ★, sinon la dernière.
    public var takeId = ""
    /// Un fichier audio (le mix, par exemple). Il passe avant la prise.
    public var file = ""
    /// `State`, en texte.
    public var status = ""

    public init(id: Int, title: String = "", sessionId: Int? = nil, file: String = "") {
        self.id = id; self.title = title; self.sessionId = sessionId; self.file = file
    }

    enum CodingKeys: String, CodingKey { case id, title, sessionId, takeId, file, status }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        title = c.v(.title, ""); sessionId = c.v(.sessionId, nil); takeId = c.v(.takeId, "")
        file = c.v(.file, ""); status = c.v(.status, "")
    }

    /// Une valeur inconnue (fichier d'une version plus récente) vaut « à travailler ».
    public var state: State { State(rawValue: status) ?? .rough }

    /// La prise retenue parmi celles de la séance. Une prise choisie puis
    /// supprimée dans Vigie laisse la place au choix par défaut.
    public func pick(_ takes: [VigieTake]) -> VigieTake? {
        takes.first { $0.id == takeId && !takeId.isEmpty } ?? takes.last(where: \.star) ?? takes.last
    }

    /// Le son du morceau, prêt pour le lecteur ; `nil` s'il n'y en a pas sur ce Mac.
    /// L'identifiant est celui du morceau : la même prise peut servir deux fois.
    public func audio(takes: [VigieTake], fileSeconds: (URL) -> Double?) -> VigieTake? {
        if !file.isEmpty {
            let u = URL(fileURLWithPath: (file as NSString).expandingTildeInPath)
            guard let s = fileSeconds(u) else { return nil }
            return VigieTake(id: playId, date: .distantPast, session: "", stem: u.lastPathComponent, files: [u], labels: [],
                             seconds: s, markers: [], star: false, note: "", aza: nil, sheet: u)
        }
        guard var t = pick(takes) else { return nil }
        t.id = playId
        return t
    }

    public var playId: String { "disque-\(id)" }
}

public extension Project {
    /// Met une séance au bout du disque. Sans effet si elle y est déjà.
    mutating func addToDisc(_ s: Session) {
        guard !tracks.contains(where: { $0.sessionId == s.id }) else { return }
        tracks.append(DiscTrack(id: nextTrackId, title: s.title.trimmingCharacters(in: .whitespaces), sessionId: s.id))
    }

    /// Met un fichier audio au bout du disque, sous son nom sans extension.
    mutating func addToDisc(file u: URL) {
        tracks.append(DiscTrack(id: nextTrackId, title: u.deletingPathExtension().lastPathComponent, file: Self.short(u)))
    }

    /// Monte (-1) ou descend (+1) un morceau d'un rang.
    mutating func moveTrack(_ id: Int, by step: Int) {
        guard let i = tracks.firstIndex(where: { $0.id == id }), tracks.indices.contains(i + step) else { return }
        tracks.swapAt(i, i + step)
    }

    /// « ~/Music/mix.wav » : le même chemin vaut sur un Mac où la session a un autre nom.
    static func short(_ u: URL) -> String { (u.path as NSString).abbreviatingWithTildeInPath }

    internal var nextTrackId: Int { (tracks.map(\.id).max() ?? 0) + 1 }

    /// Ce qui manque avant de sortir le disque. `audio` : les morceaux qui ont un son.
    func discTodo(audio: Set<Int>) -> String {
        guard !tracks.isEmpty else { return "" }
        let rough = tracks.filter { $0.state == .rough }.count, mix = tracks.filter { $0.state == .mix }.count
        let mute = tracks.filter { !audio.contains($0.id) }.count
        let parts = [rough > 0 ? "\(rough) à travailler" : "", mix > 0 ? "\(mix) à mixer" : "", mute > 0 ? "\(mute) sans son" : ""]
            .filter { !$0.isEmpty }
        return parts.isEmpty ? "Tout est prêt" : "Reste : " + parts.joined(separator: " · ")
    }
}

public extension AZAData {
    /// Le titre d'un morceau : le sien, sinon celui de sa séance.
    func title(of t: DiscTrack) -> String {
        let own = t.title.trimmingCharacters(in: .whitespaces)
        return own.isEmpty ? sessions.first { $0.id == t.sessionId }?.displayTitle ?? "Sans titre" : own
    }

    /// La liste des morceaux en texte, avec les durées connues.
    func discText(_ p: Project, seconds: [Int: Double]) -> String {
        var out = [p.title, ""]
        for (i, t) in p.tracks.enumerated() {
            out.append("\(i + 1). \(title(of: t))" + (seconds[t.id].map { " — " + VigieLink.duration($0) } ?? ""))
        }
        let total = p.tracks.compactMap { seconds[$0.id] }.reduce(0, +)
        if total > 0 { out += ["", "Durée : " + VigieLink.duration(total)] }
        return out.joined(separator: "\n")
    }
}
