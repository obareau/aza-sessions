import Foundation

/// Une séance à reprendre, et pourquoi AZA la propose.
public struct ResumeCandidate: Identifiable, Hashable, Sendable {
    public var session: Session
    /// Ses prises Vigie favorites (★), les plus anciennes d'abord.
    public var starred: [VigieTake]
    public var id: Int { session.id }

    public var reasons: [String] {
        var out: [String] = []
        if session.toRework { out.append("À retravailler") }
        if !starred.isEmpty { out.append("★ \(starred.count) prise\(starred.count > 1 ? "s" : "") Vigie") }
        if session.releasePotential { out.append("Potentiel release") }
        return out
    }

    /// « À retravailler » passe avant une prise favorite, qui passe avant un potentiel.
    var weight: Int { (session.toRework ? 4 : 0) + (starred.isEmpty ? 0 : 2) + (session.releasePotential ? 1 : 0) }
}

extension AZAData {
    /// Les séances musicales qui méritent une suite : seulement celles
    /// qu'Olivier a marquées (à retravailler, potentiel release, ou une prise
    /// ★ dans Vigie). Une séance déjà reprise (une autre lui est liée) n'est
    /// plus proposée : c'est la dernière de la chaîne qui compte. Une séance
    /// ratée ne revient que si elle est aussi « à retravailler ».
    public func resumeCandidates(starred: [Int: [VigieTake]] = [:]) -> [ResumeCandidate] {
        let resumed = Set(sessions.compactMap(\.linkedSession))
        return sessions
            .filter { $0.sessionType == "music" && !resumed.contains($0.id) && (!$0.failed || $0.toRework) }
            .map { ResumeCandidate(session: $0, starred: starred[$0.id] ?? []) }
            .filter { $0.weight > 0 }
            .sorted { ($0.weight, $0.session.date, $0.id) > ($1.weight, $1.session.date, $1.id) }
    }

    /// La séance en cours qui reprend `s` : même matériel, même cadre, liée à elle.
    public func live(resuming s: Session) -> LiveSession {
        var l = LiveSession()
        l.machines = s.machines; l.effects = s.effects; l.daws = s.daws
        l.synthsIOS = s.synthsIOS; l.plugins = s.plugins
        l.mode = s.mode; l.intention = s.intention; l.projectId = s.projectId
        l.tempo = s.tempo
        l.linkedSession = s.id
        return l
    }

    /// Fin de séance : lie la séance créée à celle qu'elle reprend, et en garde
    /// ce que l'écran En cours ne montre pas (iPad, Zynthian, routing).
    public func linkResumed(_ s: inout Session, from live: LiveSession) {
        guard let id = live.linkedSession, let old = sessions.first(where: { $0.id == id }) else { return }
        s.linkedSession = id
        s.ipad = old.ipad; s.zynthian = old.zynthian; s.signalRouting = old.signalRouting
    }
}

extension VigieLink {
    /// Les prises ★ de chaque séance (par identifiant de séance).
    public static func starredTakes(sessions: [Session], bases: [URL]) -> [Int: [VigieTake]] {
        var out: [Int: [VigieTake]] = [:]
        for s in sessions {
            let stars = takes(for: s, bases: bases).filter(\.star)
            if !stars.isEmpty { out[s.id] = stars }
        }
        return out
    }
}
