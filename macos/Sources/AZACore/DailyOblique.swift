import Foundation

// Contrainte du jour : une stratégie, la même toute la journée et sur tous les
// Mac. Rien n'est stocké : elle se calcule depuis la date et les cartes actives.

public extension AZAData {
    /// La journée de jeu change à 5 h : une jam qui passe minuit garde sa contrainte.
    static let dayStartsAt = 5
    /// Une carte sortie depuis moins de jours que ça laisse sa place.
    static let obliqueRest = 20

    /// Le jour de jeu (« AAAA-MM-JJ ») d'un instant.
    static func playDay(_ now: Date = Date()) -> String {
        Clock.day(Calendar.current.date(byAdding: .hour, value: -dayStartsAt, to: now) ?? now)
    }

    /// La contrainte du jour, ou `nil` sans carte active. Chaque carte a un
    /// score tiré du jour et de son texte, la plus haute gagne : ajouter ou
    /// retirer une autre carte ne la change donc presque jamais.
    func dailyOblique(_ now: Date = Date()) -> String? {
        var deck = Set(obliques.filter(\.active).map(\.text)).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard !deck.isEmpty else { return nil }
        let cal = Calendar.current
        let all = deck
        for back in 1..<(min(Self.obliqueRest, all.count / 2) + 1) {
            if let d = cal.date(byAdding: .day, value: -back, to: now), let t = Self.top(all, on: Self.playDay(d)) {
                deck.remove(t)
            }
        }
        return Self.top(deck, on: Self.playDay(now))
    }

    /// La séance du jour qui porte cette contrainte, la dernière créée.
    func session(ofConstraint text: String, now: Date = Date()) -> Session? {
        let days: Set<String> = [Self.playDay(now), Clock.day(now)]
        return sessions.filter { $0.oblique == text && days.contains($0.date) }.max { $0.id < $1.id }
    }

    private static func top(_ deck: Set<String>, on day: String) -> String? {
        deck.max { (score(day, $0), $0) < (score(day, $1), $1) }
    }

    /// FNV-1a 64 bits, puis brassage. Pas `Hasher` : il change à chaque lancement.
    private static func score(_ day: String, _ text: String) -> UInt64 {
        var h: UInt64 = 0xcbf2_9ce4_8422_2325
        for b in (day + "|" + text).utf8 { h = (h ^ UInt64(b)) &* 0x0000_0100_0000_01b3 }
        h ^= h >> 33; h = h &* 0xff51_afd7_ed55_8ccd
        h ^= h >> 33; h = h &* 0xc4ce_b9fe_1a85_ec53
        return h ^ (h >> 33)
    }
}
