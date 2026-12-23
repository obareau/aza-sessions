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
    /// Réglages de Vigie (lecture seule) : on y prend les dossiers des prises.
    public static var settingsURL: URL {
        URL(fileURLWithPath: NSHomeDirectory() + "/Library/Application Support/Vigie/settings.json")
    }

    /// Tous les dossiers de prises de Vigie, celui de travail d'abord ; vide si
    /// Vigie n'a jamais servi sur ce Mac. Un dossier d'un disque débranché reste
    /// dans la liste : la lecture le saute.
    public static func baseFolders() -> [URL] {
        // Essais : `AZA -vigieFolder <dossier>` ne lit que ce dossier de prises (démo).
        if let p = UserDefaults.standard.string(forKey: "vigieFolder"), !p.isEmpty { return [folder(p)] }
        let mac = folder(NSHomeDirectory() + "/Music/Vigie")
        if FileManager.default.fileExists(atPath: settingsURL.path) {
            return folders(settings: (try? Data(contentsOf: settingsURL)) ?? Data(), mac: mac)
        }
        return FileManager.default.fileExists(atPath: mac.path) ? [mac] : []
    }

    /// Les dossiers que donnent les réglages de Vigie : `baseFolder`, celui de
    /// ce Mac, puis `folders` (Vigie 1.9, les dossiers déjà choisis sur d'autres
    /// disques ; clé absente avant). Chacun une seule fois.
    public static func folders(settings: Data, mac: URL) -> [URL] {
        let o = (try? JSONSerialization.jsonObject(with: settings)) as? [String: Any] ?? [:]
        let more = (o["folders"] as? [Any] ?? []).compactMap { $0 as? String }
        let all = [o["baseFolder"] as? String ?? "", mac.path] + more
        var seen = Set<String>()
        return all.filter { !$0.isEmpty }.map(folder).filter { seen.insert(place($0)).inserted }
    }

    private static func folder(_ p: String) -> URL {
        URL(fileURLWithPath: (p as NSString).expandingTildeInPath, isDirectory: true)
    }

    /// Le chemin réel, pour reconnaître un même endroit écrit de deux façons.
    private static func place(_ u: URL) -> String { u.resolvingSymlinksInPath().standardizedFileURL.path }

    /// Les prises de plusieurs dossiers, par identifiant. Un dossier absent ne
    /// donne rien.
    static func collect(_ dirs: [URL]) -> [String: VigieTake] {
        var all: [String: VigieTake] = [:]
        for dir in dirs {
            guard let it = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: nil,
                                                          options: [.skipsHiddenFiles]) else { continue }
            for case let u as URL in it where u.lastPathComponent.hasSuffix(".vigie.json") {
                guard let t = read(u) else { continue }
                if let old = all[t.id], !better(t, than: old) { continue }
                all[t.id] = t
            }
        }
        return all
    }

    /// La même prise à deux endroits (déplacement en cours, original resté sur
    /// un disque protégé) : la plus complète, sinon la fiche la plus récente.
    private static func better(_ a: VigieTake, than b: VigieTake) -> Bool {
        a.files.count != b.files.count ? a.files.count > b.files.count : modified(a.sheet) > modified(b.sheet)
    }

    private static func modified(_ u: URL) -> Date {
        (try? FileManager.default.attributesOfItem(atPath: u.path))?[.modificationDate] as? Date ?? .distantPast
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
    public static func takes(for s: Session, bases: [URL]) -> [VigieTake] {
        let names = names(for: s)
        let wanted = ownKeys(s).union(s.vigieJams)
        let folders = Set(names.map(clean) + s.vigieJams.compactMap { $0.split(separator: "|", maxSplits: 1).last.map(String.init) })
        let all = collect(bases.flatMap { b in folders.sorted().map { b.appendingPathComponent($0, isDirectory: true) } })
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
    /// que `takes(for:bases:)`, dans l'autre sens : une prise a une séance si sa
    /// fiche en porte l'identifiant, ou si une séance du même jour a son nom.
    public static func orphanJams(sessions: [Session], bases: [URL]) -> [VigieJam] {
        var claimed = Set<String>()
        for s in sessions {
            claimed.formUnion(ownKeys(s))
            claimed.formUnion(s.vigieJams)
        }
        let all = collect(bases).filter { $0.value.date != .distantPast }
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
    /// (`<Session>_<jour>_compte-rendu.md`, un par session et par jour), dans
    /// tous ses dossiers. Une jam à cheval sur deux disques peut en avoir deux :
    /// le plus récent suffit, sauf si l'autre porte des notes qu'il n'a pas.
    public static func reports(for takes: [VigieTake], bases: [URL]) -> [URL] {
        var names: [String] = [], dirs: [String: [URL]] = [:]
        for t in takes {
            let session = clean(t.session), day = localDay(t.date)
            let name = "\(session)_\(day)_compte-rendu.md"
            if dirs[name] == nil {
                names.append(name)
                dirs[name] = bases.map { $0.appendingPathComponent(session).appendingPathComponent(day) }
            }
            dirs[name]?.append(t.sheet.deletingLastPathComponent())
        }
        return names.flatMap { name -> [URL] in
            var seen = Set<String>()
            let found = (dirs[name] ?? []).map { $0.appendingPathComponent(name) }
                .filter { FileManager.default.fileExists(atPath: $0.path) && seen.insert(place($0)).inserted }
            guard found.count > 1 else { return found }
            var kept: [URL] = [], notes: [String] = []
            for u in found.sorted(by: { modified($0) > modified($1) }) {
                let n = jamNotes((try? String(contentsOf: u, encoding: .utf8)) ?? "")
                if kept.isEmpty || (!n.isEmpty && !notes.contains { $0.contains(n) }) { kept.append(u); notes.append(n) }
            }
            return kept
        }
    }

    /// Ce qu'Olivier a écrit sous « Notes de jam » ; vide si Vigie n'y a laissé
    /// que son texte d'attente (`JamReport` dans Vigie).
    static func jamNotes(_ text: String) -> String {
        guard let r = text.range(of: "## Notes de jam") else { return "" }
        let n = text[r.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
        return n.hasPrefix("_") && n.hasSuffix("Vigie ne touche pas à cette partie._") ? "" : n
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
