import Foundation

/// Un dessin tramé tiré d'un texte : le même titre donne toujours le même
/// motif, un autre titre en donne un autre. Rien n'est enregistré.
public struct Motif: Equatable, Sendable {
    public enum Family: Int, CaseIterable, Sendable { case waves, rings, horizon, signal, weave }

    public let family: Family
    let a, b, phase, cx, cy: Double

    public init(_ seed: String) {
        // FNV-1a : `hashValue` change à chaque lancement, pas celui-ci.
        var h: UInt64 = 0xcbf29ce484222325
        for b in seed.trimmingCharacters(in: .whitespaces).lowercased().utf8 { h = (h ^ UInt64(b)) &* 0x100000001b3 }
        // Brassage final : sans lui, deux titres voisins se ressemblent.
        h = (h ^ (h >> 33)) &* 0xff51afd7ed558ccd
        h = (h ^ (h >> 33)) &* 0xc4ceb9fe1a85ec53
        h ^= h >> 33
        func part(_ shift: UInt64) -> Double { Double((h >> shift) & 0xff) / 255 }
        family = Family.allCases[Int((h >> 56) % UInt64(Family.allCases.count))]
        a = part(0); b = part(8); phase = part(16) * 2 * .pi; cx = part(24) * 1.6 - 0.8; cy = part(32) * 1.6 - 0.8
    }

    /// Densité d'encre (0…1) en un point ; `u` et `v` vont de -1 à 1.
    public func ink(_ u: Double, _ v: Double) -> Double {
        let x: Double
        switch family {
        case .waves: x = 0.5 + 0.5 * sin((3 + a * 5) * u + phase) * cos((2 + b * 5) * v + phase / 3)
        case .rings: x = 0.5 + 0.5 * sin(hypot(u - cx, v - cy) * (9 + a * 12) - phase)
        case .horizon: x = (v + 1) / 2 + 0.28 * sin((2 + a * 4) * u + phase) + 0.12 * sin((7 + b * 9) * u)
        case .signal:
            let line = 0.55 * sin((2 + a * 4) * u + phase) * cos((1 + b * 3) * u)
            x = 1.05 - abs(v - line) * (1.3 + b)
        case .weave: x = 0.5 + 0.3 * sin((u + v) * (5 + a * 9) + phase) + 0.3 * sin((u - v) * (4 + b * 7))
        }
        return min(1, max(0, x))
    }

    private static let bayer: [[Double]] = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

    /// Vrai si le point de trame est encré.
    public func dot(_ col: Int, _ row: Int, of cols: Int, _ rows: Int) -> Bool {
        let side = Double(max(cols, rows))
        let u = (Double(col) + 0.5 - Double(cols) / 2) / side * 2, v = (Double(row) + 0.5 - Double(rows) / 2) / Double(rows) * 2
        return ink(u * min(3, Double(cols) / Double(rows)), v) > (Self.bayer[row % 4][col % 4] + 0.5) / 16
    }
}

/// Un jour joué, sur le disque de l'année.
public struct YearDay: Equatable, Sendable {
    public let day: String
    /// Place sur le tour (0…1) : il y a un an en 0, aujourd'hui juste avant 1.
    public let turn: Double
    public let sessions: [Session]
    public var minutes: Int { sessions.compactMap(\.durationMin).reduce(0, +) }
    public var rating: Int { sessions.compactMap(\.rating).max() ?? 0 }
    /// La séance à ouvrir : la plus longue du jour.
    public var main: Session? { sessions.max { ($0.durationMin ?? 0, $0.id) < ($1.durationMin ?? 0, $1.id) } }
}

public extension AZAData {
    /// Les jours joués des 365 derniers jours, du plus ancien au plus récent.
    func yearDays(today: Date = Date()) -> [YearDay] {
        let cal = Calendar(identifier: .iso8601), end = cal.startOfDay(for: today)
        return Dictionary(grouping: sessions) { String($0.date.prefix(10)) }.compactMap { day, list in
            guard let d = Clock.day(day), let age = cal.dateComponents([.day], from: cal.startOfDay(for: d), to: end).day,
                  (0..<365).contains(age) else { return nil }
            return YearDay(day: day, turn: Double(364 - age) / 365, sessions: list)
        }
        .sorted { $0.day < $1.day }
    }

    /// Les débuts de mois sur le même tour, avec leur nom court.
    static func yearMonths(today: Date = Date()) -> [(turn: Double, name: String)] {
        let cal = Calendar(identifier: .iso8601), end = cal.startOfDay(for: today)
        let names = ["JAN", "FÉV", "MAR", "AVR", "MAI", "JUN", "JUL", "AOÛ", "SEP", "OCT", "NOV", "DÉC"]
        return (0..<365).reversed().compactMap { age in
            guard let d = cal.date(byAdding: .day, value: -age, to: end), cal.component(.day, from: d) == 1 else { return nil }
            return (Double(364 - age) / 365, names[cal.component(.month, from: d) - 1])
        }
    }

    /// Retire une seule des deux cartes de matériel, sans retomber sur la même si possible.
    func redraw(_ d: Draw, instrument: Bool) -> Draw {
        var n = d
        let old = instrument ? d.instrument?.id : d.treatment?.id
        for _ in 0..<12 {
            let x = draw()
            if instrument { n.instrument = x.instrument } else { n.treatment = x.treatment }
            if (instrument ? n.instrument?.id : n.treatment?.id) != old { break }
        }
        var s = Session(id: -1, date: Clock.today())
        if let i = n.instrument { s.machines = [i.name] }
        if let t = n.treatment { s.effects = [t.name] }
        n.take = takeName(for: s)
        return n
    }
}

public extension LiveSession {
    /// Le tempo saisi, s'il est jouable : « 120 », « 92,5 », « 120 BPM ».
    var bpm: Double? {
        let t = tempo.replacingOccurrences(of: ",", with: ".").prefix { $0.isNumber || $0 == "." || $0 == " " }
        guard let v = Double(t.trimmingCharacters(in: .whitespaces)), (20...400).contains(v) else { return nil }
        return v
    }
}
