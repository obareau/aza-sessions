import Foundation

/// Lecture / écriture du fichier JSON, avec la même politique de sauvegarde
/// que `core/backup.py` : 5 copies datées, et pas de copie si rien n'a changé
/// depuis la dernière (sinon des ouvertures répétées évideraient la rétention).
public struct JSONStorage: Sendable {
    public let url: URL
    public var backupCount = 5

    public init(url: URL) { self.url = url }

    public static var defaultURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("AZA Sessions", isDirectory: true)
            .appendingPathComponent("aza-sessions.json")
    }

    public var backupDir: URL {
        url.deletingLastPathComponent().appendingPathComponent("backups", isDirectory: true)
    }

    public static func encode(_ data: AZAData) throws -> Data {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try enc.encode(data)
    }

    public static func decode(_ raw: Data) throws -> AZAData {
        try JSONDecoder().decode(AZAData.self, from: raw)
    }

    /// `nil` si le fichier n'existe pas encore.
    public func load() throws -> AZAData? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try Self.decode(Data(contentsOf: url))
    }

    /// Écriture atomique : un plantage en cours d'écriture laisse l'ancien fichier intact.
    public func save(_ data: AZAData) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        try Self.encode(data).write(to: url, options: .atomic)
    }

    /// Copie datée du fichier courant. Retourne l'URL créée, ou nil si sautée.
    @discardableResult
    public func backup(now: Date = Date()) throws -> URL? {
        let fm = FileManager.default
        guard fm.fileExists(atPath: url.path) else { return nil }
        try fm.createDirectory(at: backupDir, withIntermediateDirectories: true)
        let current = try Data(contentsOf: url)
        let existing = try backups()
        if let last = existing.first, (try? Data(contentsOf: last)) == current { return nil }

        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyyMMdd-HHmmss"
        var dest = backupDir.appendingPathComponent("aza-sessions-\(f.string(from: now)).json")
        var n = 2
        while fm.fileExists(atPath: dest.path) {
            dest = backupDir.appendingPathComponent("aza-sessions-\(f.string(from: now))-\(n).json")
            n += 1
        }
        try current.write(to: dest, options: .atomic)
        for old in try backups().dropFirst(backupCount) { try? fm.removeItem(at: old) }
        return dest
    }

    /// Sauvegardes, la plus récente d'abord.
    public func backups() throws -> [URL] {
        let fm = FileManager.default
        guard fm.fileExists(atPath: backupDir.path) else { return [] }
        return try fm.contentsOfDirectory(at: backupDir, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.hasPrefix("aza-sessions-") && $0.pathExtension == "json" }
            .sorted { $0.lastPathComponent > $1.lastPathComponent }
    }
}

public enum Seed {
    public static let obliques = [
        "La machine ne ment pas. Elle déforme.",
        "Supprime une fréquence. Laisse le silence parler.",
        "Joue comme si les circuits étaient fatigués.",
        "Le bruit est une information que tu n'as pas encore comprise.",
        "Répète jusqu'à ce que la répétition devienne quelque chose d'autre.",
        "Inverse le signal. Écoute ce qui était caché.",
        "Les AZA ne rêvent pas. Ils calculent l'absence.",
        "Retire un élément. Que reste-t-il ?",
        "Le glitch n'est pas une erreur. C'est une vérité accidentelle.",
        "Joue plus lentement que tu ne le penses nécessaire.",
        "Distords jusqu'à l'os. Puis encore un peu.",
        "Qu'est-ce que cette machine voudrait dire si elle pouvait ?",
        "Le silence entre les sons est aussi une composition.",
        "Enregistre d'abord. Écoute après.",
        "La mémoire des machines ne s'efface jamais vraiment.",
        "Travaille avec ce que tu as, pas avec ce que tu voudrais avoir.",
        "Un seul paramètre. Pousse-le à l'extrême.",
        "Les AZA parlent en fréquences que les humains ont oublié d'entendre.",
        "Ce qui semble cassé est peut-être parfait.",
        "Ferme les yeux. Écoute ce que le setup dit sans toi.",
        "La contrainte est une forme de liberté.",
        "Commence par la fin.",
        "Le drone est une prière que la machine adresse au vide.",
        "Moins de sources. Plus de profondeur.",
        "Ce pattern que tu répètes depuis une heure — c'est peut-être ça, le morceau.",
        // Ajoutées en v1.14.0 : le deck passe de 25 à 100 cartes.
        "Coupe tout sous 80 Hz. Puis rends-en un seul.",
        "Laisse une machine jouer seule dix minutes. N'interviens pas.",
        "Le premier son de la séance sera aussi le dernier.",
        "Enregistre la pièce vide. Le studio a déjà quelque chose à dire.",
        "Accorde tout un demi-ton trop bas.",
        "Un rythme qui boite vaut mieux qu'un rythme qui marche au pas.",
        "Ce que tu effaces laisse une trace. Garde la trace.",
        "Joue d'une seule main. L'autre tient le filtre.",
        "Change de machine au milieu de la phrase.",
        "Le réseau est tombé. Il reste ce qui tourne sans lui.",
        "Scaër, quatre heures du matin : qu'entend-on par la fenêtre ?",
        "Fais sonner l'espace avant de faire sonner l'instrument.",
        "Ralentis le tempo de moitié. Garde les mêmes notes.",
        "Ce son-là, tu l'as déjà fait. Fais-le plus mal.",
        "Branche l'effet à l'envers dans la chaîne.",
        "Une seule note pendant cinq minutes. Tout le reste bouge autour.",
        "La saturation est une météo, pas un réglage.",
        "Écris le titre avant de jouer. Puis désobéis-lui.",
        "Ne touche plus aux réglages. Joue avec ce qui est là.",
        "Ce qui grésille dans le câble a droit à sa piste.",
        "Imagine que cette prise sera la seule trace de la soirée.",
        "Les AZA n'archivent pas les mélodies. Seulement les fréquences de panne.",
        "Laisse le delay répondre à ta place.",
        "Fais disparaître le rythme sans que personne ne s'en aperçoive.",
        "Un son par minute. Pas plus.",
        "Joue pour quelqu'un qui écoute de l'autre côté du mur.",
        "Trop propre. Salis la prise.",
        "Trop sale. Trouve la ligne claire dedans.",
        "Repars du réglage d'usine. Tourne un seul bouton.",
        "Ce qui est en retrait doit passer devant.",
        "Le tempo n'existe pas. Seulement des distances.",
        "Fais durer la fin deux fois plus longtemps que prévu.",
        "Réécoute ta dernière séance. Reprends là où elle a lâché.",
        "Les machines se souviennent du dernier patch. Pas toi.",
        "Remplace la mélodie par un souffle.",
        "Choisis un son que tu détestes. Rends-le nécessaire.",
        "Pas de reverb. Trouve la profondeur ailleurs.",
        "Fais tourner une boucle jusqu'à ne plus l'entendre. Puis change un détail.",
        "Une erreur de câblage est un nouveau patch.",
        "L'usine s'est arrêtée. Que reste-t-il dans la halle ?",
        "Ce qui gronde sous le sol n'a pas de note.",
        "Débranche une machine en plein jeu. Écoute le trou.",
        "Le silence aussi peut saturer.",
        "Pense en couches de poussière, pas en pistes.",
        "Laisse une imperfection exactement là où on l'entendra.",
        "Joue la ligne de basse avec le mauvais instrument.",
        "Ne finis pas. Arrête-toi.",
        "Commence au milieu d'une phrase.",
        "Les AZA comptent en cycles, pas en mesures.",
        "Ce qui revient trois fois devient un motif. Ce qui revient trente fois devient un lieu.",
        "Écoute à très bas volume. Ce qui survit, garde-le.",
        "Écoute très fort, une seule fois.",
        "Prête l'oreille au ventilateur de l'ordinateur. Accorde-toi dessus.",
        "Le signal arrive en retard. Laisse-le arriver.",
        "Trouve le son de la rouille.",
        "Coupe la prise trop tôt.",
        "Une machine conduit, les autres suivent. Change de conducteur.",
        "Ce que tu n'oses pas publier est peut-être le plus juste.",
        "Brouillard sur l'Isole : un passe-bas qui ne s'ouvre jamais.",
        "Fais respirer la machine : ouvre, ferme, ouvre.",
        "Aucune boucle ne doit durer un nombre rond de mesures.",
        "Refais ton geste d'hier, de mémoire.",
        "Le bruit de fond est le premier instrument de la séance.",
        "Passe tout en mono. Écoute ce qui disparaît.",
        "Un appareil de moins que prévu.",
        "Le premier réglage qui te fait sourire est suspect.",
        "Les AZA ne composent pas. Ils laissent fuir.",
        "Ce morceau est une transmission interceptée. Qui l'envoie ?",
        "Plus de temps sur le son que sur les notes.",
        "Écoute la chute des notes, pas leur attaque.",
        "Une seule prise, pas de retouche.",
        "Ton setup est un organisme. Où est sa blessure ?",
        "Fais de la fausse note une tonalité.",
        "Termine la séance en notant ce que tu n'as pas fait.",
        "Le vide n'est pas une absence de son. C'est une pression.",
    ]

    public static let items: [(String, [String])] = [
        ("machine", ["MicroFreak", "NTS-1", "Volca Drum", "Volca Kick", "Launchpad Pro mk3",
                     "MacBook Intel (instrument)", "Mac M4", "iPad/iPhone", "PC Windows",
                     "Zoom R8", "Zoom H4n", "BCD 3000", "Behringer Uphoria 1820",
                     "Audient ID4 mk2", "CME WIDI Pro"]),
        ("effet", ["NTS-1 (effets)", "Sonicake Smartbox", "Korg Pandora PX Mini",
                   "Zoom R8 (effets)", "Zoom H4n (effets)"]),
        ("daw", ["Ableton Live", "Logic Pro", "MainStage"]),
        ("synth_ios", ["Tera Pro", "MiRack", "Condukt", "Stepolyarp", "Peach", "Seqnd",
                       "Blue Arp", "LK for Live"]),
        ("plugin", ["Kilohearts Suite", "Baby Audio Tekno", "VCV Rack",
                    "Arturia MiniFreak V", "Arturia Analog Lab"]),
    ]

    public static let influences = [
        "PanSonic", "Vromb", "Synapscape", "P·A·L", "Converter", "Raison d'Être", "Lustmord",
        "Alva Noto", "Fennesz", "Monolake", "Actress", "Esplendor Geométrico", "Noisex",
        "Hands Productions", "Ant-Zen", "Culture of Violence",
    ]

    public static func initial() -> AZAData {
        var d = AZAData()
        d.obliques = obliques.enumerated().map { Oblique(id: $0.offset + 1, text: $0.element) }
        var id = 1
        for (type, names) in items {
            for n in names { d.catalogue.append(GearItem(id: id, type: type, name: n)); id += 1 }
        }
        d.influences = influences.enumerated().map { Influence(id: $0.offset + 1, name: $0.element) }
        return d
    }
}
