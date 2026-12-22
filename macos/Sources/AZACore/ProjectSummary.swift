import Foundation

public extension Project {
    /// Où en est le projet. La valeur brute va dans le JSON.
    enum Status: String, CaseIterable, Sendable {
        case active = "", paused = "pause", released = "sorti"

        public var label: String {
            switch self {
            case .active: "En cours"
            case .paused: "En pause"
            case .released: "Sorti"
            }
        }
    }

    /// Une valeur inconnue (fichier d'une version plus récente) vaut « en cours ».
    var state: Status { Status(rawValue: status) ?? .active }
}

/// Le bilan d'un projet, tiré de ses séances. Rien n'est stocké.
public struct ProjectSummary: Sendable {
    /// Les séances du projet, la plus récente d'abord.
    public var sessions: [Session] = []
    public var minutes = 0
    /// Moyenne des seules séances notées, sans les ratées.
    public var rating: Double?
    public var rework = 0, release = 0, failed = 0
    /// Minutes jouées par mois (« AAAA-MM »), mois vides compris.
    public var monthly: [(month: String, minutes: Int)] = []
    /// Morceaux travaillés sur plusieurs séances du projet, dans l'ordre joué ;
    /// le plus récemment repris d'abord.
    public var pieces: [[Session]] = []

    public var first: String? { sessions.last?.date }
    public var last: String? { sessions.first?.date }

    /// La séance à reprendre : la dernière qui a du matériel. Une fiche créée
    /// à l'instant, encore vide, ne ferait rien reprendre ; une ratée non plus.
    public var resumable: Session? { sessions.first { $0.sessionType == "music" && !$0.failed && !$0.allGear.isEmpty } }
}

public extension AZAData {
    /// Projets par statut (en cours, en pause, sortis), puis par titre.
    var projectsByStatus: [Project] {
        let order = Project.Status.allCases
        return projects.sorted {
            let a = order.firstIndex(of: $0.state)!, b = order.firstIndex(of: $1.state)!
            return a != b ? a < b : $0.title.localizedCompare($1.title) == .orderedAscending
        }
    }

    func summary(project id: Int) -> ProjectSummary {
        var out = ProjectSummary()
        out.sessions = sessions.filter { $0.projectId == id }.sorted { ($0.date, $0.id) > ($1.date, $1.id) }
        out.minutes = out.sessions.compactMap(\.durationMin).reduce(0, +)
        let notes = out.sessions.filter { !$0.failed }.compactMap(\.rating).filter { $0 > 0 }
        if !notes.isEmpty { out.rating = Double(notes.reduce(0, +)) / Double(notes.count) }
        out.rework = out.sessions.filter(\.toRework).count
        out.failed = out.sessions.filter(\.failed).count
        out.release = out.sessions.filter(\.releasePotential).count

        var byMonth: [String: Int] = [:]
        for s in out.sessions where Clock.day(s.date) != nil {
            byMonth[String(s.date.prefix(7)), default: 0] += s.durationMin ?? 0
        }
        if let a = byMonth.keys.min(), let b = byMonth.keys.max() {
            out.monthly = Self.months(from: a, to: b).map { ($0, byMonth[$0] ?? 0) }
        }

        var seen: Set<Int> = []
        for s in out.sessions where !seen.contains(s.id) {
            let chain = thread(of: s.id).filter { $0.projectId == id }
            seen.formUnion(chain.map(\.id))
            if chain.count > 1 { out.pieces.append(chain) }
        }
        return out
    }

    /// « 2026-11 » … « 2027-02 », bornes comprises.
    internal static func months(from a: String, to b: String) -> [String] {
        let p = a.split(separator: "-").compactMap { Int($0) }
        guard p.count == 2 else { return [] }
        var (y, m) = (p[0], p[1]), out: [String] = []
        while out.count < 1200 {
            let k = String(format: "%04d-%02d", y, m)
            if k > b { break }
            out.append(k)
            m += 1
            if m > 12 { m = 1; y += 1 }
        }
        return out
    }
}
