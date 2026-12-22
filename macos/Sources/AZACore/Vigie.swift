import Foundation

// Lien avec Vigie, le carnet de jam multipiste (github.com/obareau/vigie).
//
// AZA LIT les fiches que Vigie pose à côté de chaque prise
// (`<stem>.vigie.json`) et n'écrit jamais dans le dossier de Vigie. Le lien
// passe par le nom : dans Vigie, le menu AZA prend le nom de prise d'une
// séance (MFSBX_1) comme nom de session, et la fiche retient l'identifiant de
// la séance (`aza`). Vigie range ses prises sous `<dossier>/<session>/<jour>/`.

/// Une prise Vigie, telle que décrite par sa fiche.
public struct VigieTake: Identifiable, Hashable, Sendable {
    public var id: String
    public var date: Date
    public var session: String
    public var stem: String
    public var files: [URL]
    public var labels: [String]
    public var seconds: Double
    public var markers: [Double]
    public var star: Bool
    public var note: String
    public var aza: Int?
    public var sheet: URL
}

/// Une jam enregistrée dans Vigie sans séance AZA : les prises d'un même nom
/// de session et d'un même jour, les plus anciennes d'abord. Une jam qui passe
/// minuit reste une seule jam (Vigie, lui, range par jour).
public struct VigieJam: Identifiable, Hashable, Sendable {
    public var session: String
    public var day: String
    public var takes: [VigieTake]
    public var id: String { VigieLink.key(day: day, name: session) }

    /// Temps passé à jouer, en minutes : du début de la première prise à la
    /// fin de la dernière, sans les coupures de plus d'une heure.
    public var minutes: Int {
        var total = 0.0
        var end: Date?
        for t in takes.sorted(by: { $0.date < $1.date }) {
            let stop = t.date.addingTimeInterval(t.seconds)
            guard let e = end else { total += t.seconds; end = stop; continue }
            if t.date.timeIntervalSince(e) > 3600 { total += t.seconds }
            else { total += max(0, stop.timeIntervalSince(e)) }
            end = max(e, stop)
        }
        return max(1, Int((total / 60).rounded()))
    }

    public var stars: Int { takes.filter(\.star).count }
}

public enum VigieLink {
    /// Réglages de Vigie (lecture seule) : on y prend le dossier des prises.
    public static var settingsURL: URL {
        URL(fileURLWithPath: NSHomeDirectory() + "/Library/Application Support/Vigie/settings.json")
    }

    /// Le dossier des prises de Vigie ; nil si Vigie n'a jamais servi sur ce Mac.
    public static func baseFolder() -> URL? {
        let fm = FileManager.default
        // Essais : `AZA -vigieFolder <dossier>` lit un autre dossier de prises (démo).
        if let p = UserDefaults.standard.string(forKey: "vigieFolder"), !p.isEmpty {
            return URL(fileURLWithPath: (p as NSString).expandingTildeInPath, isDirectory: true)
        }
        if let data = try? Data(contentsOf: settingsURL),
           let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let p = obj["baseFolder"] as? String, !p.isEmpty {
            return URL(fileURLWithPath: (p as NSString).expandingTildeInPath, isDirectory: true)
        }
        let def = URL(fileURLWithPath: NSHomeDirectory() + "/Music/Vigie", isDirectory: true)
        return fm.fileExists(atPath: settingsURL.path) || fm.fileExists(atPath: def.path) ? def : nil
    }

    /// Le nom de dossier que Vigie tire d'un nom de session (même règle que
    /// `Naming.clean` dans Vigie).
    public static func clean(_ s: String) -> String {
        let banned = CharacterSet(charactersIn: "/\\:*?\"<>|").union(.controlCharacters).union(.newlines)
        var out = String(s.unicodeScalars.map { banned.contains($0) ? "-" : Character($0) })
        out = out.trimmingCharacters(in: .whitespaces)
        out = out.split(whereSeparator: { $0 == " " }).joined(separator: "-")
        while out.contains("--") { out = out.replacingOccurrences(of: "--", with: "-") }
        out = out.trimmingCharacters(in: CharacterSet(charactersIn: "-."))
        return out.isEmpty ? "Session" : String(out.prefix(60))
    }

    /// Les noms sous lesquels une séance a pu être enregistrée dans Vigie :
    /// son nom de prise, son titre, ou « AZA-12 » (ce que propose Vigie).
    public static func names(for s: Session) -> [String] {
        var out: [String] = []
        let take = s.audioFile.trimmingCharacters(in: .whitespaces)
        if !take.isEmpty, !take.contains("/") { out.append(take) }
        let title = s.title.trimmingCharacters(in: .whitespaces)
        if !title.isEmpty { out.append(title) }
        out.append("AZA-\(s.id)")
        var seen = Set<String>()
        return out.filter { seen.insert(clean($0)).inserted }
    }

    /// « 2026-12-13|Jam-du-soir » : les prises d'un nom, un jour donné.
    public static func key(day: String, name: String) -> String { "\(day)|\(clean(name))" }

    /// Le jour de la jam de chaque prise (par identifiant). C'est le jour de la
    /// prise, sauf après minuit : une prise qui suit de moins d'une heure la
    /// précédente du même nom appartient encore à la jam de la veille au soir.
    static func jamDays(_ takes: [VigieTake]) -> [String: String] {
        var out: [String: String] = [:]
        for group in Dictionary(grouping: takes, by: { clean($0.session) }).values {
            var day = "", end = Date.distantPast
            for t in group.sorted(by: { ($0.date, $0.id) < ($1.date, $1.id) }) {
                if day.isEmpty || t.date.timeIntervalSince(end) > 3600 { day = localDay(t.date) }
                out[t.id] = day
                end = max(end, t.date.addingTimeInterval(t.seconds))
            }
        }
        return out
    }

    /// Les prises Vigie d'une séance, les plus anciennes d'abord. Une prise
    /// est retenue si sa fiche porte l'identifiant de la séance, ou, sans
    /// identifiant, si elle a été faite le jour de la séance sous l'un de ses
    /// noms (un nom de prise comme MFSBX_1 revient d'un jour à l'autre), ou si
    /// sa jam a été rattachée à la séance (`vigieJams`).
    public static func takes(for s: Session, base: URL) -> [VigieTake] {
        let fm = FileManager.default
        let names = names(for: s)
        let wanted = ownKeys(s).union(s.vigieJams)
        let folders = Set(names.map(clean) + s.vigieJams.compactMap { $0.split(separator: "|", maxSplits: 1).last.map(String.init) })
        var all: [String: VigieTake] = [:]
        for n in folders {
            let dir = base.appendingPathComponent(n, isDirectory: true)
            guard let it = fm.enumerator(at: dir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) else { continue }
            for case let u as URL in it where u.lastPathComponent.hasSuffix(".vigie.json") {
                if let t = read(u) { all[t.id] = t }
            }
        }
        let days = jamDays(Array(all.values))
        return all.values.filter { t in
            if let a = t.aza { return a == s.id }
            return wanted.contains(key(day: days[t.id] ?? "", name: t.session))
        }
        .sorted { $0.date < $1.date }
    }

    /// Les clés que le nom et le jour de la séance relient d'eux-mêmes.
    static func ownKeys(_ s: Session) -> Set<String> {
        Set(names(for: s).map { key(day: String(s.date.prefix(10)), name: $0) })
    }

    /// Les jams rattachées à la main, qu'on peut donc détacher.
    public static func detachable(_ s: Session) -> [String] {
        let own = ownKeys(s)
        return s.vigieJams.filter { !own.contains($0) }
    }

    /// Rattache une jam à une séance existante. Seul le lien est ajouté : rien
    /// de ce qui est saisi (nom de prise, durée, matériel) ne change.
    public static func attach(_ jam: VigieJam, to s: inout Session) {
        if !s.vigieJams.contains(jam.id) { s.vigieJams.append(jam.id) }
    }

    /// La séance à proposer pour une jam : musicale, sans jam rattachée, et du
    /// même jour (ou du lendemain si la jam a passé minuit). La plus récente
    /// s'il y en a plusieurs.
    public static func sameDaySession(for jam: VigieJam, in sessions: [Session]) -> Session? {
        let days = Set([jam.day] + jam.takes.map { localDay($0.date) })
        return sessions.filter { $0.sessionType == "music" && days.contains(String($0.date.prefix(10))) && $0.vigieJams.isEmpty }
            .max { $0.id < $1.id }
    }

    /// Les fiches actives du catalogue nommées dans les pistes d'une jam
    /// (« T01-02 MicroFreak lead » → MicroFreak). Le nom entier doit y être ;
    /// si « Volca » et « Volca Drum » conviennent, seul le plus précis compte.
    public static func gear(in labels: [String], catalogue: [GearItem]) -> [GearItem] {
        func words(_ s: String) -> [String] {
            s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
                .lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
        }
        let items = catalogue.filter(\.active).map { (item: $0, name: words($0.name).joined()) }.filter { $0.name.count >= 3 }
        var out: [GearItem] = []
        for l in labels {
            var w = words(l)
            // « T01 », « T01-02 » : le numéro de piste n'est pas un nom.
            if let f = w.first, f.first == "t", f.count > 1, f.dropFirst().allSatisfy(\.isNumber) {
                w.removeFirst()
                if let n = w.first, n.count == 2, n.allSatisfy(\.isNumber) { w.removeFirst() }
            }
            var hits: [(item: GearItem, range: Range<Int>)] = []
            for i in w.indices {
                for j in i..<w.count {
                    let joined = w[i...j].joined()
                    for x in items where x.name == joined { hits.append((x.item, i..<(j + 1))) }
                }
            }
            for h in hits where !hits.contains(where: { $0.range != h.range && $0.range.lowerBound <= h.range.lowerBound
                                                        && $0.range.upperBound >= h.range.upperBound }) {
                if !out.contains(where: { $0.id == h.item.id }) { out.append(h.item) }
            }
        }
        return out
    }

    /// Les jams qui n'ont pas de séance, les plus récentes d'abord. Même règle
    /// que `takes(for:base:)`, dans l'autre sens : une prise a une séance si sa
    /// fiche en porte l'identifiant, ou si une séance du même jour a son nom.
    public static func orphanJams(sessions: [Session], base: URL) -> [VigieJam] {
        guard let it = FileManager.default.enumerator(at: base, includingPropertiesForKeys: nil,
                                                      options: [.skipsHiddenFiles]) else { return [] }
        var claimed = Set<String>()
        for s in sessions {
            claimed.formUnion(ownKeys(s))
            claimed.formUnion(s.vigieJams)
        }
        var all: [String: VigieTake] = [:]
        for case let u as URL in it where u.lastPathComponent.hasSuffix(".vigie.json") {
            if let t = read(u), t.date != .distantPast { all[t.id] = t }
        }
        let days = jamDays(Array(all.values))
        let free = all.values.filter { $0.aza == nil && !claimed.contains(key(day: days[$0.id] ?? "", name: $0.session)) }
        return Dictionary(grouping: free) { key(day: days[$0.id] ?? "", name: $0.session) }.values.map { group in
            let takes = group.sorted { $0.date < $1.date }
            return VigieJam(session: takes[0].session, day: days[takes[0].id] ?? localDay(takes[0].date), takes: takes)
        }
        .sorted { ($0.takes[0].date, $0.id) > ($1.takes[0].date, $1.id) }
    }

    /// La séance d'une jam : jour, durée, nom de prise, repères, et le matériel
    /// dont une piste porte le nom. Le reste (note, énergie, titre) n'est pas deviné.
    public static func session(from jam: VigieJam, id: Int, catalogue: [GearItem] = []) -> Session {
        var s = Session(id: id, date: jam.day)
        s.durationMin = jam.minutes
        s.audioFile = jam.session.contains("/") ? clean(jam.session) : jam.session.trimmingCharacters(in: .whitespaces)
        if s.audioFile.isEmpty { s.audioFile = clean(jam.session) }
        s.timestamps = mergeTimestamps("", timestampLines(jam.takes)).text
        attach(jam, to: &s)
        for g in gear(in: jam.takes.flatMap(\.labels), catalogue: catalogue) {
            guard let f = GearField.allCases.first(where: { $0.catalogueType == g.type }) else { continue }
            if !s[keyPath: f.keyPath].contains(g.name) { s[keyPath: f.keyPath].append(g.name) }
        }
        return s
    }

    /// Lit une fiche de prise ; nil si elle est illisible ou si ses fichiers
    /// ont tous disparu.
    public static func read(_ sheet: URL) -> VigieTake? {
        guard let data = try? Data(contentsOf: sheet),
              let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let id = o["id"] as? String else { return nil }
        let dir = sheet.deletingLastPathComponent()
        let names = o["files"] as? [String] ?? []
        let labels = o["labels"] as? [String] ?? []
        var files: [URL] = [], kept: [String] = []
        for (i, n) in names.enumerated() {
            let f = dir.appendingPathComponent(n)
            guard FileManager.default.fileExists(atPath: f.path) else { continue }
            files.append(f)
            kept.append(i < labels.count ? labels[i] : n)
        }
        guard !files.isEmpty else { return nil }
        let iso = ISO8601DateFormatter()
        let date = (o["date"] as? String).flatMap { iso.date(from: $0) } ?? Date.distantPast
        return VigieTake(id: id, date: date, session: o["session"] as? String ?? "", stem: o["stem"] as? String ?? "",
                         files: files, labels: kept, seconds: (o["seconds"] as? NSNumber)?.doubleValue ?? 0,
                         markers: (o["markers"] as? [NSNumber])?.map(\.doubleValue) ?? [],
                         star: o["star"] as? Bool ?? false, note: o["note"] as? String ?? "",
                         aza: (o["aza"] as? NSNumber)?.intValue, sheet: sheet)
    }

    /// Une ligne de timestamps par prise qui a des repères :
    /// « Vigie 19:19:57 : ◆1 0:03 · ◆2 0:07 — pont à garder ».
    /// L'heure situe la prise, chaque temps est compté depuis son début.
    public static func timestampLines(_ takes: [VigieTake]) -> [String] {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "HH:mm:ss"
        return takes.filter { !$0.markers.isEmpty }.map { t in
            let marks = t.markers.enumerated().map { "◆\($0.offset + 1) \(duration($0.element))" }.joined(separator: " · ")
            let note = t.note.trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "\n", with: " ")
            return "Vigie \(f.string(from: t.date)) : \(marks)" + (note.isEmpty ? "" : " — \(note)")
        }
    }

    /// Ajoute au texte des timestamps les lignes qui n'y sont pas encore.
    /// Rien n'est retiré ni réécrit : ce qu'Olivier a tapé reste tel quel.
    /// Une prise déjà reprise (même « Vigie HH:MM:SS ») n'est pas ajoutée
    /// deux fois, même si sa ligne a été retouchée à la main depuis.
    public static func mergeTimestamps(_ text: String, _ lines: [String]) -> (text: String, added: Int) {
        let existing = text.components(separatedBy: .newlines)
        func key(_ l: String) -> String {
            l.trimmingCharacters(in: .whitespaces).components(separatedBy: " : ").first ?? l
        }
        var seen = Set(existing.map(key).filter { $0.hasPrefix("Vigie ") })
        var out = text
        var added = 0
        for l in lines where seen.insert(key(l)).inserted {
            if !out.isEmpty && !out.hasSuffix("\n") { out += "\n" }
            out += l
            added += 1
        }
        return (out, added)
    }

    /// Les comptes rendus de jam que Vigie a posés à côté de ces prises
    /// (`<Session>_<jour>_compte-rendu.md`, un par session et par jour).
    public static func reports(for takes: [VigieTake]) -> [URL] {
        var seen = Set<String>(), out: [URL] = []
        for t in takes {
            let dir = t.sheet.deletingLastPathComponent()
            let u = dir.appendingPathComponent("\(clean(t.session))_\(localDay(t.date))_compte-rendu.md")
            if seen.insert(u.path).inserted, FileManager.default.fileExists(atPath: u.path) { out.append(u) }
        }
        return out
    }

    /// Recopie des comptes rendus dans un dossier (le vault), sous un nom qui
    /// reprend celui de la séance ; rend les noms écrits (sans « .md », pour ![[…]]).
    public static func copyReports(_ reports: [URL], to folder: URL, sessionFile: String) throws -> [String] {
        let base = (sessionFile as NSString).deletingPathExtension
        var names: [String] = []
        for (i, r) in reports.enumerated() {
            let name = base + "_vigie" + (reports.count > 1 ? "-\(i + 1)" : "")
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let dest = folder.appendingPathComponent(name + ".md")
            let text = try String(contentsOf: r, encoding: .utf8)
            try text.write(to: dest, atomically: true, encoding: .utf8)
            names.append(name)
        }
        return names
    }

    /// « AAAA-MM-JJ » à l'heure locale : le jour du dossier Vigie.
    public static func localDay(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: d)
    }

    /// « 1:05 », « 1:02:03 ».
    public static func duration(_ t: Double) -> String {
        let s = Int(t.rounded(.down))
        return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, (s / 60) % 60, s % 60)
                         : String(format: "%d:%02d", s / 60, s % 60)
    }
}
