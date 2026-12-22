import Foundation

// Suivi d'un morceau : les séances reliées par « Séance liée », de la première
// jam à la dernière reprise. Rien n'est enregistré en plus : la chaîne se
// déduit des liens (`linkedSession`), posés par « Reprendre », « Copier le
// setup » ou à la main.

extension AZAData {
    /// Toutes les séances du même morceau que `id`, dans l'ordre où elles ont
    /// été jouées. Une séance reprise deux fois garde ses deux suites. Une
    /// boucle dans les liens (possible à la main) n'est parcourue qu'une fois.
    public func thread(of id: Int) -> [Session] {
        let byId = Dictionary(sessions.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        guard byId[id] != nil else { return [] }
        var near: [Int: [Int]] = [:]
        for s in sessions {
            guard let p = s.linkedSession, byId[p] != nil, p != s.id else { continue }
            near[p, default: []].append(s.id)
            near[s.id, default: []].append(p)
        }
        var seen: Set<Int> = [id], queue = [id]
        while let n = queue.popLast() {
            for m in near[n] ?? [] where seen.insert(m).inserted { queue.append(m) }
        }
        return seen.compactMap { byId[$0] }.sorted { ($0.date, $0.id) < ($1.date, $1.id) }
    }

    /// Les séances qui découlent de `id` : la lier à l'une d'elles ferait une boucle.
    public func followUps(of id: Int) -> Set<Int> {
        var children: [Int: [Int]] = [:]
        for s in sessions { if let p = s.linkedSession { children[p, default: []].append(s.id) } }
        var seen: Set<Int> = [], queue = [id]
        while let n = queue.popLast() {
            for c in children[n] ?? [] where c != id && seen.insert(c).inserted { queue.append(c) }
        }
        return seen
    }

    /// Supprime une séance. Celles qui la reprenaient sont reliées à celle
    /// qu'elle reprenait : le suivi du morceau ne se coupe pas en deux.
    public mutating func removeSession(_ id: Int) {
        let parent = sessions.first { $0.id == id }?.linkedSession
        let gone = sessions.first { $0.id == id }?.displayTitle ?? ""
        sessions.removeAll { $0.id == id }
        for i in sessions.indices where sessions[i].linkedSession == id {
            sessions[i].linkedSession = parent == sessions[i].id ? nil : parent
        }
        // Un morceau du disque reste, avec son titre ; il a perdu sa prise.
        for p in projects.indices {
            for t in projects[p].tracks.indices where projects[p].tracks[t].sessionId == id {
                projects[p].tracks[t].sessionId = nil
                if projects[p].tracks[t].title.isEmpty { projects[p].tracks[t].title = gone }
            }
        }
        if live?.linkedSession == id { live?.linkedSession = parent }
    }
}

extension VigieLink {
    /// Ce qu'on écoute d'une séance pour suivre le morceau : ses prises ★,
    /// sinon sa dernière prise.
    public static func highlights(_ takes: [VigieTake]) -> [VigieTake] {
        let stars = takes.filter(\.star)
        return stars.isEmpty ? Array(takes.suffix(1)) : stars
    }
}
