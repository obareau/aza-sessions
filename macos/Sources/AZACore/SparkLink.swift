import Foundation

// Spark ↔ séance : une idée se joue (elle prépare la séance en cours), la
// séance garde d'où elle vient, et Spark sait ce qui a déjà été joué.
// Une séance ne retient que `Spark.id` (« type|texte ») : l'idée reste lisible
// même si sa fiche est modifiée ou supprimée ensuite.

public extension Spark {
    /// Ce qu'une idée règle dans la séance. `none` : à lire, rien à préremplir.
    enum Setup: Hashable, Sendable {
        case none, machine, effect, synthIOS, intention, character, oblique
    }

    /// « Machine sous-utilisée|NTS-1 » → (type, texte).
    static func parts(_ id: String) -> (kind: String, text: String) {
        guard let i = id.firstIndex(of: "|") else { return ("Spark", id) }
        return (String(id[..<i]), String(id[id.index(after: i)...]))
    }
}

public extension LiveSession {
    /// Ajoute une idée à la séance sans rien effacer du matériel ni des notes.
    /// Intention et stratégie n'ont qu'une place : l'idée choisie la prend.
    mutating func add(_ s: Spark) {
        guard !sparks.contains(s.id) else { return }
        func put(_ x: String, _ list: inout [String]) { if !list.contains(x) { list.append(x) } }
        switch s.setup {
        case .none: break
        case .machine: put(s.text, &machines)
        case .effect: put(s.text, &effects)
        case .synthIOS: put(s.text, &synthsIOS)
        case .intention: intention = s.text
        case .character: put(s.text, &character)
        case .oblique: oblique = s.text
        }
        sparks.append(s.id)
    }
}

public extension AZAData {
    /// La dernière séance née de cette idée.
    func lastPlayed(_ sparkId: String) -> Session? {
        sessions.filter { $0.sparks.contains(sparkId) }.max { ($0.date, $0.id) < ($1.date, $1.id) }
    }

    /// Fin de séance : la séance créée garde ses idées de départ.
    func keepSparks(_ s: inout Session, from live: LiveSession) {
        s.sparks = live.sparks
        // Une idée retirée en cours de route emporte le caractère qu'elle visait :
        // l'écran En cours ne le montre que par elle.
        let kept = Set(live.sparks.map { Spark.parts($0).text })
        s.character = live.character.filter(kept.contains)
    }
}
