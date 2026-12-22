import AVFoundation
import Foundation

// Le disque dessiné : la place de chaque morceau sur le vinyle, et la forme
// du son qui creuse le sillon.

public enum DiscGroove {
    /// La part du vinyle de chaque morceau, du bord (0) à l'étiquette (1),
    /// selon sa durée. Un morceau sans son garde une bande mince, et un très
    /// court reste assez large pour être visé.
    public static func rings(_ seconds: [Double?]) -> [Range<Double>] {
        guard !seconds.isEmpty else { return [] }
        let known = seconds.compactMap { $0 }.filter { $0 > 0 }
        let mean = known.isEmpty ? 1 : known.reduce(0, +) / Double(known.count)
        let weights = seconds.map { s -> Double in
            guard let s, s > 0 else { return mean * 0.4 }
            return max(s, mean * 0.3)
        }
        let total = weights.reduce(0, +)
        var at = 0.0
        return weights.map { w in
            let start = at
            at += w / total
            return start..<max(start, at)
        }
    }

    /// Le morceau sous l'aiguille, et où dans le morceau (0…1).
    public static func hit(_ x: Double, _ rings: [Range<Double>]) -> (index: Int, progress: Double)? {
        guard let i = rings.firstIndex(where: { $0.contains(x) }) else { return nil }
        return (i, (x - rings[i].lowerBound) / (rings[i].upperBound - rings[i].lowerBound))
    }

    /// Position de l'aiguille pour un morceau en cours.
    public static func position(_ i: Int, _ progress: Double, _ rings: [Range<Double>]) -> Double? {
        guard rings.indices.contains(i) else { return nil }
        return rings[i].lowerBound + (rings[i].upperBound - rings[i].lowerBound) * min(1, max(0, progress))
    }
}

public enum Waveform {
    /// La forme du son en `count` valeurs de 0 à 1. On ne lit qu'un court
    /// extrait par valeur : une jam d'une heure se dessine aussi vite qu'un
    /// morceau. Plusieurs pistes sont additionnées, calées sur la première
    /// comme à l'écoute. Vide si rien ne se lit.
    public static func shape(_ files: [URL], count: Int = 600) -> [Float] {
        var power = [Float](repeating: 0, count: count)
        var length: Double?
        for u in files {
            guard let f = try? AVAudioFile(forReading: u), f.length > 0 else { continue }
            let rate = f.processingFormat.sampleRate
            let seconds = length ?? Double(f.length) / rate
            length = seconds
            let window = AVAudioFrameCount(min(2048, max(1, seconds * rate / Double(count))))
            guard let buf = AVAudioPCMBuffer(pcmFormat: f.processingFormat, frameCapacity: window) else { continue }
            for i in 0..<count {
                let at = AVAudioFramePosition(seconds * rate * Double(i) / Double(count))
                guard at < f.length else { break }
                f.framePosition = at
                guard (try? f.read(into: buf, frameCount: window)) != nil, buf.frameLength > 0, let ch = buf.floatChannelData else { continue }
                var sum: Float = 0
                for c in 0..<Int(buf.format.channelCount) {
                    for n in 0..<Int(buf.frameLength) { sum += ch[c][n] * ch[c][n] }
                }
                power[i] += sum / Float(buf.frameLength)
            }
        }
        guard length != nil else { return [] }
        let rms = power.map { $0.squareRoot() }
        // En dessous, c'est du silence : ne pas gonfler le bruit de fond.
        guard let top = rms.max(), top > 0.0005 else { return [Float](repeating: 0, count: count) }
        return rms.map { $0 / top }
    }
}

public extension Project {
    /// De quoi remplir un disque vide : les séances du projet notées 4 ou plus,
    /// sinon toutes celles qui ne sont pas ratées. De la plus ancienne à la plus récente.
    func discCandidates(_ sessions: [Session]) -> [Session] {
        let mine = sessions.filter { $0.projectId == id && $0.sessionType == "music" && !$0.failed }
            .sorted { ($0.date, $0.id) < ($1.date, $1.id) }
        let best = mine.filter { ($0.rating ?? 0) >= 4 }
        return best.isEmpty ? mine : best
    }

    /// Avancement : combien de morceaux sont prêts.
    var readyTracks: Int { tracks.filter { $0.state == .ready }.count }
}

public extension DiscTrack.State {
    /// L'état suivant, en boucle : un clic sur la pastille suffit.
    var next: DiscTrack.State {
        switch self {
        case .rough: .mix
        case .mix: .ready
        case .ready: .rough
        }
    }
}
