import Foundation

public extension AZAData {
    func nextSessionId() -> Int { (sessions.map(\.id).max() ?? 0) + 1 }
    func nextProjectId() -> Int { (projects.map(\.id).max() ?? 0) + 1 }
    func nextGearId() -> Int { (catalogue.map(\.id).max() ?? 0) + 1 }
    func nextInfluenceId() -> Int { (influences.map(\.id).max() ?? 0) + 1 }
    func nextObliqueId() -> Int { (obliques.map(\.id).max() ?? 0) + 1 }

    func project(_ id: Int?) -> Project? {
        guard let id else { return nil }
        return projects.first { $0.id == id }
    }

    func randomOblique() -> String? {
        obliques.filter(\.active).randomElement()?.text
    }

    // MARK: Nom de prise Zoom R8 — même règle que CatalogueEngine.take_name()

    static let takeMax = 8
    static let takeSep = "_"
    static let codeOrder: [GearField] = [.machines, .effects, .synthsIOS, .plugins]

    /// Codes catalogue des noms donnés, dans l'ordre, sans doublon.
    /// Un nom sans code est ignoré : on n'invente pas d'abréviation.
    func codes(for names: [String]) -> [String] {
        var byName: [String: String] = [:]
        for g in catalogue {
            let c = String(g.code.uppercased().unicodeScalars.filter {
                ("A"..."Z").contains($0) || ("0"..."9").contains($0) || $0 == "_"
            }.map(Character.init))
            if !c.isEmpty { byName[g.name] = c }
        }
        var out: [String] = []
        for n in names.map({ $0.trimmingCharacters(in: .whitespaces) }) where !n.isEmpty {
            if let c = byName[n], !out.contains(c) { out.append(c) }
        }
        return out
    }

    /// « MFMG5_1 » : codes concaténés + rang du jour. Au-delà de 8 caractères
    /// on rogne le préfixe, jamais le rang. Compteur quotidien (collision
    /// inter-jours acceptée — décision du 2026-09-27).
    func takeName(for s: Session) -> String {
        let names = Self.codeOrder.flatMap { s[keyPath: $0.keyPath] }
        let prefix = codes(for: names).joined()
        guard !prefix.isEmpty else { return "" }
        let probe = String(prefix.prefix(Self.takeMax))
        let already = sessions.filter {
            $0.id != s.id && $0.date.prefix(10) == s.date.prefix(10) && $0.audioFile.hasPrefix(probe)
        }.count
        let suffix = "\(Self.takeSep)\(already + 1)"
        let room = max(1, Self.takeMax - suffix.count)
        return String(prefix.prefix(room)) + suffix
    }

    // MARK: Export Markdown (format de session_to_md, compatible Obsidian)

    func markdown(_ s: Session, version: String) -> String {
        func or(_ v: String) -> String { v.isEmpty ? "—" : v }
        func list(_ v: [String]) -> String { v.isEmpty ? "—" : v.joined(separator: ", ") }
        let projectLine = project(s.projectId).map { "\n**Projet:** \($0.title)" } ?? ""
        return """
        # Session \(s.date)

        **Type:** \(Vocab.sessionTypeLabel(s.sessionType))
        **Mode:** \(or(s.mode))
        **Intention:** \(or(s.intention))
        **Durée:** \(s.durationMin.map(String.init) ?? "—") min
        **Énergie:** \(String(repeating: "⚡", count: s.energyLevel ?? 0))
        **Note:** \(String(repeating: "★", count: s.rating ?? 0))\(projectLine)

        ## Machines
        \(list(s.machines))

        ## Effets hardware
        \(list(s.effects))

        ## DAW
        \(list(s.daws))

        ## Synthés iOS
        \(list(s.synthsIOS))

        ## Apps iPad
        \(list(s.ipad))

        ## Zynthian / Raspberry Pi
        \(list(s.zynthian))

        ## Plugins
        \(list(s.plugins))

        ## Signal routing
        \(or(s.signalRouting))

        ## Algo MicroFreak
        \(or(s.microfreakAlgo))

        ## Patches / Presets
        \(or(s.patches))

        ## Caractère sonore
        \(list(s.character))

        ## Timestamps intéressants
        \(or(s.timestamps))

        ## Fichier audio
        \(or(s.audioFile))

        ## Tags
        \(list(s.tags))

        ## Influences
        \(list(s.influences))

        ## Lien lore AZA
        \(or(s.loreLink))

        ## Stratégie AZA
        > \(or(s.oblique))

        ## Notes libres
        \(or(s.comments))

        ## Récap session Claude
        \(or(s.recapClaude))

        ---
        *À retravailler: \(s.toRework ? "Oui" : "Non") | Potentiel release: \(s.releasePotential ? "Oui" : "Non")\(s.failed ? " | " + s.failText : "")*
        *Journal de Sessions AZA v\(version)*

        """
    }
}

/// « a, b , c » → ["a", "b", "c"] — les champs multi-valeurs de la base Flask.
public func splitList(_ s: String?) -> [String] {
    (s ?? "").split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
}

// MARK: - Noms libres saisis dans une séance → catalogue

public extension AZAData {
    /// La fiche qui porte ce nom, à la casse et aux accents près.
    func gearNamed(_ name: String) -> GearItem? {
        let n = name.trimmingCharacters(in: .whitespaces)
        return catalogue.first {
            $0.name.compare(n, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
        }
    }

    /// Inscrit au catalogue un nom tapé librement dans une séance, pour qu'il se
    /// recoche ensuite. Une fiche du même nom n'est jamais doublée ; désactivée et
    /// du même type, elle est réactivée (la saisie dit qu'elle sert). Rend la fiche.
    @discardableResult
    mutating func adoptGear(_ name: String, type: String) -> GearItem? {
        let n = name.trimmingCharacters(in: .whitespaces)
        guard !n.isEmpty else { return nil }
        if let g = gearNamed(n) {
            if g.type == type, !g.active, let i = catalogue.firstIndex(where: { $0.id == g.id }) {
                catalogue[i].active = true
                return catalogue[i]
            }
            return g
        }
        let g = GearItem(id: nextGearId(), type: type, name: n)
        catalogue.append(g)
        return g
    }

    /// Noms cochés dans des séances sans fiche au catalogue, avec le type du
    /// champ où ils ont été saisis (le premier rencontré l'emporte).
    func orphanGear() -> [(name: String, type: String)] {
        var out: [(name: String, type: String)] = []
        var seen = Set<String>()
        for s in sessions {
            for f in GearField.allCases {
                for raw in s[keyPath: f.keyPath] {
                    let n = raw.trimmingCharacters(in: .whitespaces)
                    let key = n.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
                    guard !n.isEmpty, !seen.contains(key), gearNamed(n) == nil else { continue }
                    seen.insert(key)
                    out.append((n, f.catalogueType))
                }
            }
        }
        return out
    }

    /// Crée une fiche pour chaque nom orphelin. Rend le nombre de fiches créées.
    @discardableResult
    mutating func adoptOrphanGear() -> Int {
        let orphans = orphanGear()
        for o in orphans { adoptGear(o.name, type: o.type) }
        return orphans.count
    }
}

// MARK: - Renommer une fiche partout où son nom est écrit

public extension AZAData {
    /// Remplace un nom de matériel dans les séances et la séance en cours (le
    /// patcher suit déjà ses fiches par identifiant). Rend vrai si quelque chose
    /// a changé. Un nom déjà présent sous le nouveau nom n'est pas doublé.
    @discardableResult
    mutating func renameGear(from old: String, to new: String) -> Bool {
        let new = new.trimmingCharacters(in: .whitespaces)
        guard !old.isEmpty, !new.isEmpty, old != new else { return false }
        func swap(_ list: inout [String]) -> Bool {
            guard list.contains(old) else { return false }
            var out: [String] = []
            for n in list.map({ $0 == old ? new : $0 }) where !out.contains(n) { out.append(n) }
            list = out
            return true
        }
        var changed = false
        for i in sessions.indices {
            for f in GearField.allCases where swap(&sessions[i][keyPath: f.keyPath]) { changed = true }
        }
        if var l = live {
            let kps: [WritableKeyPath<LiveSession, [String]>] = [\.machines, \.effects, \.daws, \.synthsIOS, \.plugins]
            var hit = false
            for kp in kps where swap(&l[keyPath: kp]) { hit = true }
            if hit { live = l; changed = true }
        }
        return changed
    }
}

// MARK: - Compléter le deck de stratégies obliques

public extension AZAData {
    /// Stratégies du deck AZA d'origine absentes des données (casse, accents et
    /// espaces ignorés). Un deck créé avant l'agrandissement n'a que les 25 premières.
    func missingSeedObliques() -> [String] {
        func key(_ t: String) -> String {
            t.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
                .components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
        }
        let have = Set(obliques.map { key($0.text) })
        return Seed.obliques.filter { !have.contains(key($0)) }
    }

    /// Ajoute au deck les stratégies d'origine qui manquent. Rend leur nombre.
    @discardableResult
    mutating func addMissingSeedObliques() -> Int {
        let missing = missingSeedObliques()
        for t in missing { obliques.append(Oblique(id: nextObliqueId(), text: t)) }
        return missing.count
    }
}
