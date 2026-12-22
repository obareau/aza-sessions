import Foundation

/// Tempo tapé à la main. Rien à voir avec une horloge MIDI : AZA n'en lit pas.
public struct TapTempo: Sendable, Equatable {
    /// En dessous, un tempo tiré de deux ou trois frappes sauterait trop.
    public static let minTaps = 4
    static let maxTaps = 16
    /// Une pause plus longue commence un nouveau comptage (24 BPM au plus lent).
    static let pause = 2.5
    /// Un rebond de souris ou de touche n'est pas une frappe (300 BPM au plus vite).
    static let bounce = 0.19

    public private(set) var taps: [TimeInterval] = []

    public init() {}

    /// Ajoute une frappe, à l'instant `t` en secondes.
    public mutating func tap(at t: TimeInterval) {
        guard let last = taps.last else { taps = [t]; return }
        let gap = t - last
        if gap < 0 || gap > Self.pause { taps = [t]; return }
        if gap < Self.bounce { return }
        // Un écart d'un tiers n'est plus une hésitation : temps sauté ou autre tempo.
        if let beat, abs(gap - beat) > beat / 3 { taps = [last, t]; return }
        taps = Array((taps + [t]).suffix(Self.maxTaps))
    }

    /// Durée d'un temps : la pente de la droite qui passe au mieux par les
    /// frappes. Une seule frappe en retard y pèse peu.
    private var beat: TimeInterval? {
        guard taps.count > 1 else { return nil }
        let n = Double(taps.count), mx = (n - 1) / 2, my = taps.reduce(0, +) / n
        var num = 0.0, den = 0.0
        for (i, t) in taps.enumerated() { num += (Double(i) - mx) * (t - my); den += (Double(i) - mx) * (Double(i) - mx) }
        return num / den
    }

    /// Le tempo, arrondi au BPM, dès `minTaps` frappes.
    public var bpm: Int? {
        guard taps.count >= Self.minTaps, let beat, beat > 0 else { return nil }
        return Int((60 / beat).rounded())
    }
}
