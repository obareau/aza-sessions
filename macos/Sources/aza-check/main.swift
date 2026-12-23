// aza-check — auto-test du cœur (JSON, sauvegardes, nom de prise, import SQLite).
// Usage : aza-check <dossier de travail>
import AZACore
import CoreGraphics
import ImageIO
import Foundation
import SQLite3

// `aza-check --sheets <dossier>` : écrit les 5 fiches d'exemple (aperçu / contrôle PDF).
if CommandLine.arguments.count > 2, CommandLine.arguments[1] == "--sheets" {
    let dir = CommandLine.arguments[2]
    var d = Seed.initial()
    d.catalogue[0].controls = "-- OSCILLATEUR\nCutoff\nReso\nFiltre: LP | BP | HP"
    d.catalogue[0].code = "MFR"
    var s = Session(id: 1, date: "2026-11-14")
    s.title = "MÉMOIRE RÉSIDUELLE"; s.machines = ["MicroFreak"]; s.effects = ["Sonicake Smartbox"]
    s.comments = String(repeating: "Une nappe longue qui dérive. ", count: 40); s.rating = 4; s.audioFile = "MFR_1"
    s.oblique = "Commence par la fin."
    d.sessions = [s]
    var k = KnobSheet(id: 1, gearId: d.catalogue[0].id); k.sessionId = 1; k.values = ["Cutoff": "7", "Filtre": "LP"]
    d.knobSheets = [k]
    let pages = ["session": Sheets.session(s, data: d, version: "dev"), "recall": Sheets.recall(s, data: d, version: "dev"),
                 "atelier": Sheets.workshop(gear: ["MicroFreak", "Volca Drum"], data: d, version: "dev"),
                 "blank": Sheets.blankForm(data: d, version: "dev"), "catalogue": Sheets.catalogue(d.catalogue, filter: "", version: "dev")]
    for (n, html) in pages { try html.write(toFile: dir + "/" + n + ".html", atomically: true, encoding: .utf8) }
    print("✓ 5 fiches écrites dans \(dir)")
    exit(0)
}

// `aza-check --demo <fichier.json>` : jeu de données de démonstration (captures d'écran, essais).
if CommandLine.arguments.count > 2, CommandLine.arguments[1] == "--demo" {
    var d = Seed.initial()
    func gid(_ n: String) -> Int { d.catalogue.first { $0.name == n }!.id }
    func setGear(_ n: String, maker: String, code: String, fav: Bool = false, purpose: String = "", intent: String = "", controls: String = "") {
        let i = d.catalogue.firstIndex { $0.name == n }!
        d.catalogue[i].manufacturer = maker; d.catalogue[i].code = code; d.catalogue[i].favorite = fav
        d.catalogue[i].purpose = purpose; d.catalogue[i].intent = intent; d.catalogue[i].controls = controls
    }
    setGear("MicroFreak", maker: "Arturia", code: "MFR", fav: true, purpose: "Synthé hybride, source principale",
            intent: "Nappes Karplus, textures granulaires",
            controls: "-- OSCILLATEUR\nType: BasicW | Karplus | Texturer | Harmo\nWave\nTimbre\nShape\n-- FILTRE\nCutoff\nResonance\n-- ENVELOPPE\nAttack\nDecay\nSustain")
    setGear("NTS-1", maker: "Korg", code: "NT1", fav: true, purpose: "Petit synthé + effets", intent: "Basses, reverb longue")
    setGear("Volca Drum", maker: "Korg", code: "VDR", purpose: "Percussions FM / modélisation")
    setGear("Sonicake Smartbox", maker: "Sonicake", code: "SBX", purpose: "Multi-effet guitare", intent: "Saturation, delay sale")
    setGear("Korg Pandora PX Mini", maker: "Korg", code: "KPX")
    setGear("Zoom R8", maker: "Zoom", code: "ZR8", purpose: "Enregistreur 8 pistes")
    setGear("Ableton Live", maker: "Ableton", code: "ABL")
    setGear("Tera Pro", maker: "Synthetic Bits", code: "TER")
    d.projects = [Project(id: 1, title: "B.O. Scaër"), Project(id: 2, title: "Relais 3")]
    d.projects[0].color = "#D4380D"; d.projects[0].description = "Bande originale des nuits de Scaër."
    d.projects[1].color = "#2D4A6B"; d.projects[1].description = "Transmissions du relais nord."
    let titles = ["MÉMOIRE RÉSIDUELLE", "NODE SCAER-7", "CORROSION LENTE", "A.212 — SIGNAL", "STRATE SOUTERRAINE",
                  "VEILLE MÉCANIQUE", "CDX-14 / CENDRE NOCTURNE", "RUMEUR CONTINUE", "RELIQUE-08", "BALISE TARDIVE",
                  "SOMMEIL CONFORME", "NODE KERGLAZ-3", "LATENCE BASSE", "INVENTAIRE MUET"]
    let setups: [([String], [String], [String])] = [
        (["MicroFreak"], ["Sonicake Smartbox"], []), (["NTS-1", "Volca Drum"], [], ["Ableton Live"]),
        (["MicroFreak", "NTS-1"], ["Korg Pandora PX Mini"], []), (["Volca Drum"], ["Sonicake Smartbox"], ["Ableton Live"]),
    ]
    let modes = ["Dawless", "Hybride", "Dawless", "Full DAW"], intents = ["B.O AZA", "Exploration", "Jam", "B.O AZA"]
    let chars = [["Drone", "Ambient"], ["Rythmique", "Industriel"], ["Texturé", "Drone"], ["Noise", "Percussif"]]
    let notes = ["Une nappe qui dérive sur vingt minutes, le Karplus en boucle derrière la saturation.",
                 "Le Volca tient la pulsation, la basse du NTS-1 vient la contredire. Garder le passage à 12:40.",
                 "Moins de sources, plus de profondeur : deux voix seulement, et beaucoup de silence.",
                 "Session courte, énergie haute. Le delay sale de la Smartbox fait tout le travail."]
    let cal = Calendar(identifier: .gregorian)
    var day = Clock.day("2026-11-14")!
    for i in 0..<titles.count {
        var s = Session(id: i + 1, date: Clock.day(day))
        let k = i % 4
        s.title = titles[i]; s.machines = setups[k].0; s.effects = setups[k].1; s.daws = setups[k].2
        s.mode = modes[k]; s.intention = intents[k]; s.character = chars[k]; s.comments = notes[k]
        s.durationMin = [45, 30, 75, 20][k] + i; s.rating = [5, 4, 3, 4, 5, 2][i % 6]; s.energyLevel = [2, 3, 1, 3][k]
        s.projectId = i % 3 == 2 ? nil : (i % 2) + 1; s.tempo = ["", "92", "", "128"][k]; s.tonality = ["Ré mineur", "", "La", ""][k]
        s.oblique = d.obliques[i % d.obliques.count].text; s.tags = [["nuit"], ["live", "rythme"], ["drone"], ["sale"]][k]
        s.influences = [["Lustmord"], ["Vromb", "Converter"], ["Alva Noto"], ["Synapscape"]][k]
        s.releasePotential = i % 5 == 0; s.toRework = i % 4 == 1
        s.signalRouting = s.machines.joined(separator: " + ") + (s.effects.isEmpty ? "" : " → " + s.effects.joined()) + " → Zoom R8"
        s.audioFile = d.takeName(for: s)
        if i == 0 { s.recapClaude = "La nappe s'est levée avant moi. J'ai laissé le Karplus tourner dans la saturation jusqu'à ce que le souffle devienne une architecture. Rien n'a été décidé : la machine a déformé, j'ai seulement écouté." }
        d.sessions.append(s)
        day = cal.date(byAdding: .day, value: -[1, 2, 1, 3][k], to: day)!
    }
    var p = PatchLayout(id: 1, name: "Studio — chaîne Scaër")
    let a = p.addNode("MicroFreak", type: "machine", x: 80, y: 80, catalogueId: gid("MicroFreak"))
    let b = p.addNode("NTS-1", type: "machine", x: 80, y: 260, catalogueId: gid("NTS-1"))
    let c = p.addNode("Volca Drum", type: "machine", x: 80, y: 420, catalogueId: gid("Volca Drum"))
    let e = p.addNode("Sonicake Smartbox", type: "effet", x: 380, y: 120, catalogueId: gid("Sonicake Smartbox"))
    let f = p.addNode("Behringer Uphoria 1820", type: "machine", x: 680, y: 260, catalogueId: gid("Behringer Uphoria 1820"))
    let g = p.addNode("Ableton Live", type: "daw", x: 960, y: 260, catalogueId: gid("Ableton Live"))
    let h = p.addNode("Zoom R8", type: "machine", x: 960, y: 80, catalogueId: gid("Zoom R8"))
    let lp = p.addNode("Launchpad Pro mk3", type: "machine", x: 680, y: 460, catalogueId: gid("Launchpad Pro mk3"))
    p.nodes[0].note = "algo Karplus"
    p.connect(a, e, signal: "audio"); p.connect(e, f, signal: "audio"); p.connect(b, f, signal: "audio")
    p.connect(c, f, signal: "audio"); p.connect(f, g, signal: "usb"); p.connect(e, h, signal: "audio")
    p.connect(lp, g, signal: "midi"); p.connect(g, c, signal: "midi"); p.connect(g, b, signal: "midi"); p.connect(a, b, signal: "cv")
    p.connections[0].label = "stéréo"
    p.sessionId = 1
    d.patches = [p]
    var pn = PresetNote(id: 1, date: "2026-11-10", presetName: "Brume portuaire"); pn.catalogueId = gid("MicroFreak")
    pn.rating = 5; pn.evocation = "Un quai dans le brouillard, des chaînes au loin"; pn.sessionId = 1
    var pn2 = PresetNote(id: 2, date: "2026-11-02", presetName: "Grès 04"); pn2.catalogueId = gid("NTS-1"); pn2.rating = 4
    d.presets = [pn, pn2]
    var ks = KnobSheet(id: 1, gearId: gid("MicroFreak")); ks.sessionId = 1; ks.presetId = 1; ks.label = "Brume portuaire"
    ks.values = ["Type": "Karplus", "Wave": "6.5", "Timbre": "3", "Cutoff": "4.5", "Resonance": "7", "Attack": "8", "Decay": "6"]
    d.knobSheets = [ks]
    d.gearNotes = [GearNote(id: 1, gearId: gid("MicroFreak"), date: "2026-11-08", note: "Le Karplus aime une résonance haute et un cutoff à mi-course.")]
    d.gearPairings = [{ var x = GearPairing(id: 1, gearId: gid("MicroFreak"), partnerId: gid("Sonicake Smartbox")); x.note = "saturation + delay sale"; return x }()]
    d.tracks = [InspiringTrack(id: 1, title: "The Last Light"), InspiringTrack(id: 2, title: "Xerrox Phaenomenon")]
    d.tracks[0].artist = "Lustmord"; d.tracks[1].artist = "Alva Noto"
    d.inspirations = [Inspiration(id: 1, content: "Une ville qui respire par ses relais"), Inspiration(id: 2, content: "Le silence comme instrument")]
    d.mirack = [MiRackModule(id: 1, name: "Plaits"), MiRackModule(id: 2, name: "Clouds")]
    d.mirack[0].category = "Oscillateur"; d.mirack[0].mastered = true; d.mirack[1].category = "Effet"
    d.wishlist = [WishItem(id: 1, name: "Wasp"), WishItem(id: 2, name: "Digitone")]
    d.wishlist[0].manufacturer = "Behringer"; d.wishlist[0].price = 129; d.wishlist[0].priority = "Bientôt"
    d.wishlist[1].manufacturer = "Elektron"; d.wishlist[1].price = 749; d.wishlist[1].priority = "Rêve"
    let url = URL(fileURLWithPath: CommandLine.arguments[2])
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    // Journal de démo : images dithérées (charte Robōtariis) et une note audio synthétique.
    let media = url.deletingLastPathComponent().appendingPathComponent("journal-media")
    try FileManager.default.createDirectory(at: media, withIntermediateDirectories: true)
    func demoImage(_ name: String, seed: Int) throws {
        let w = 320, h = 220
        var px = [UInt8](repeating: 0, count: w * h * 4)
        let bayer: [[Double]] = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
        for y in 0..<h { for x in 0..<w {
            let fx = Double(x) / Double(w), fy = Double(y) / Double(h)
            let v = 0.5 + 0.5 * sin(fx * 6.0 + Double(seed)) * cos(fy * 4.0 + Double(seed) * 0.7) - fy * 0.35
            let on = v > (bayer[y % 4][x % 4] + 0.5) / 16
            let i = (y * w + x) * 4
            px[i] = on ? 0xF9 : 0x11; px[i + 1] = on ? 0x73 : 0x12; px[i + 2] = on ? 0x16 : 0x10; px[i + 3] = 255
        } }
        let ctx = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let dest = CGImageDestinationCreateWithURL(media.appendingPathComponent(name) as CFURL, "public.png" as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
        CGImageDestinationFinalize(dest)
    }
    try demoImage("demo-quai.png", seed: 1); try demoImage("demo-relais.png", seed: 4); try demoImage("demo-friche.png", seed: 7)
    // 2 s de drone (WAV 16 bits mono)
    var wav = Data(); let sr = 22050, n = sr * 2
    func le<T: FixedWidthInteger>(_ v: T) { withUnsafeBytes(of: v.littleEndian) { wav.append(contentsOf: $0) } }
    wav.append(contentsOf: Array("RIFF".utf8)); le(UInt32(36 + n * 2)); wav.append(contentsOf: Array("WAVEfmt ".utf8))
    le(UInt32(16)); le(UInt16(1)); le(UInt16(1)); le(UInt32(sr)); le(UInt32(sr * 2)); le(UInt16(2)); le(UInt16(16))
    wav.append(contentsOf: Array("data".utf8)); le(UInt32(n * 2))
    for i in 0..<n {
        let t = Double(i) / Double(sr)
        let v = 0.3 * sin(2 * .pi * 55 * t) + 0.15 * sin(2 * .pi * 82.4 * t) * sin(.pi * t / 2)
        le(Int16(max(-1, min(1, v)) * 30000))
    }
    try wav.write(to: media.appendingPathComponent("demo-drone.wav"))
    func entry(_ id: Int, _ date: String, _ title: String, _ body: String, mood: Int?, feelings: [String], assoc: [String],
               images: [String] = [], audio: Bool = false, session: Int? = nil, bookmark: Bool = false, prompt: String = "") -> DiaryEntry {
        var e = DiaryEntry(id: id, date: date)
        e.title = title; e.body = body; e.mood = mood; e.feelings = feelings; e.associations = assoc
        e.bookmarked = bookmark; e.prompt = prompt; e.place = "Scaër"
        e.attachments = images.map { DiaryAttachment(kind: .image, file: $0) }
        if audio { var a = DiaryAttachment(kind: .audio, file: "demo-drone.wav"); a.caption = "Le drone du quai, enregistré au téléphone"; e.attachments.append(a) }
        if let s = session { e.sessionIds = [s] }
        return e
    }
    d.diary = [
        entry(1, "2026-11-14 23:40:00", "Le quai, après la séance",
              "La nappe tenait encore dans ma tête en sortant. Le brouillard sur le quai avait exactement la texture du Karplus saturé.\n\nJe veux retrouver ce grain demain : résonance haute, cutoff à mi-course, et rien d'autre.",
              mood: 6, feelings: ["Inspiré", "Calme"], assoc: ["Musique", "Scaër"], images: ["demo-quai.png"], audio: true,
              session: 1, bookmark: true, prompt: "Qu'as-tu retenu de « MÉMOIRE RÉSIDUELLE » (2026-11-14) ?"),
        entry(2, "2026-11-13 19:05:00", "", "Journée lourde. Pas touché aux machines, mais j'ai relu les notes du Relais 3 et une scène s'est dessinée : la tour qui émet seule, la nuit, pour personne.",
              mood: 3, feelings: ["Fatigué", "Curieux"], assoc: ["Lore", "Travail"], images: ["demo-relais.png"]),
        entry(3, "2026-11-11 22:15:00", "Corrosion lente", "Trois prises, aucune bonne, mais la troisième avait un accident de 40 secondes qui vaut la soirée.",
              mood: 5, feelings: ["Concentré"], assoc: ["Musique"], session: 3),
        entry(4, "2026-11-09 16:30:00", "Friche ouest", "Marche jusqu'à la friche. Les tôles qui battent au vent : un séquenceur sans horloge.",
              mood: 6, feelings: ["Reconnaissant", "Curieux"], assoc: ["Nature", "Scaër"], images: ["demo-friche.png"]),
        entry(5, "2026-11-08 21:00:00", "", "Commence par la fin. Alors j'ai commencé par le silence final, et remonté jusqu'au premier son.",
              mood: 4, feelings: ["Calme"], assoc: ["Musique"], prompt: "Commence par la fin."),
    ]
    try JSONStorage(url: url).save(d)
    print("✓ démo : \(d.sessions.count) séances, \(d.patches.count) patch → \(url.path)")
    exit(0)
}

var failures = 0
var passed = 0
func check(_ cond: Bool, _ what: String) {
    if cond { passed += 1 } else { failures += 1; print("✗ \(what)") }
}

let work = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1]
               : NSTemporaryDirectory() + "aza-check")
try? FileManager.default.removeItem(at: work)
try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)

// 1. Aller-retour JSON
var d = Seed.initial()
check(d.obliques.count == 100 && d.influences.count == 16 && d.catalogue.count == 36, "graines")
var s = Session(id: d.nextSessionId(), date: "2026-11-14")
s.machines = ["MicroFreak"]; s.effects = ["Sonicake Smartbox"]; s.rating = 4; s.tags = ["drone", "nuit"]
d.sessions.append(s)
let back = try JSONStorage.decode(JSONStorage.encode(d))
check(back == d, "aller-retour JSON")

// 2. Décodage tolérant : champs absents → valeurs par défaut
let minimal = #"{"sessions":[{"id":7,"date":"2026-01-02"}],"catalogue":[{"id":1,"name":"X"}]}"#
let m = try JSONStorage.decode(Data(minimal.utf8))
check(m.sessions.first?.id == 7 && m.sessions.first?.machines == [] && m.catalogue.first?.active == true,
      "décodage tolérant")

// 3. Sauvegardes : pas de doublon, rétention de 5
let st = JSONStorage(url: work.appendingPathComponent("aza.json"))
try st.save(d)
check(try st.backup() != nil, "première sauvegarde")
check(try st.backup() == nil, "sauvegarde sautée si inchangé")
for i in 0..<7 {
    var dd = d; dd.projects.append(Project(id: i + 1, title: "P\(i)"))
    try st.save(dd)
    try st.backup(now: Date().addingTimeInterval(Double(i + 1)))
}
check(try st.backups().count == 5, "rétention de 5 sauvegardes")
check(try st.load() != nil, "relecture du fichier")

// 4. Nom de prise R8
var t = Seed.initial()
t.catalogue[t.catalogue.firstIndex { $0.name == "MicroFreak" }!].code = "mf"
t.catalogue[t.catalogue.firstIndex { $0.name == "Sonicake Smartbox" }!].code = "SBX"
var a = Session(id: 1, date: "2026-11-14"); a.machines = ["MicroFreak"]; a.effects = ["Sonicake Smartbox"]
check(t.takeName(for: a) == "MFSBX_1", "nom de prise : \(t.takeName(for: a))")
a.audioFile = "MFSBX_1"; t.sessions.append(a)
var b = Session(id: 2, date: "2026-11-14"); b.machines = a.machines; b.effects = a.effects
check(t.takeName(for: b) == "MFSBX_2", "rang du jour")
var c = Session(id: 3, date: "2026-11-15"); c.machines = a.machines; c.effects = a.effects
check(t.takeName(for: c) == "MFSBX_1", "compteur quotidien")
var e = Session(id: 4, date: "2026-11-14"); e.machines = ["Volca Drum"]
check(t.takeName(for: e) == "", "pas de code, pas de nom")

// 5. Markdown
check(t.markdown(a, version: "1").contains("## Machines\nMicroFreak"), "export Markdown")

// 6. Import d'une base Flask (schéma ancien : sans manufacturer/code/no_draw)
let dbPath = work.appendingPathComponent("sessions.db").path
var db: OpaquePointer?
sqlite3_open(dbPath, &db)
let sql = """
CREATE TABLE sessions (id INTEGER PRIMARY KEY, date TEXT NOT NULL, mode TEXT, machines TEXT,
  effects TEXT, rating INTEGER, tags TEXT, to_rework INTEGER DEFAULT 0, project_id INTEGER,
  linked_session INTEGER, title TEXT, character TEXT, comments TEXT);
CREATE TABLE projects (id INTEGER PRIMARY KEY, title TEXT, description TEXT, color TEXT);
CREATE TABLE catalogue (id INTEGER PRIMARY KEY, type TEXT, name TEXT, active INTEGER, favorite INTEGER, notes TEXT);
CREATE TABLE obliques (id INTEGER PRIMARY KEY, text TEXT, active INTEGER);
INSERT INTO sessions VALUES (3,'2025-06-01','Dawless','MicroFreak, NTS-1','',4,'drone,  nuit',1,9,NULL,'Nappe','Drone, Noise','é « ok »');
INSERT INTO sessions VALUES (5,'2025-06-02',NULL,NULL,NULL,NULL,NULL,0,NULL,3,NULL,NULL,NULL);
INSERT INTO projects VALUES (9,'Scaër','desc','#112233');
INSERT INTO catalogue VALUES (1,'machine','MicroFreak',1,1,NULL);
INSERT INTO obliques VALUES (1,'Commence par la fin.',0);
"""
sqlite3_exec(db, sql, nil, nil, nil)
sqlite3_close(db)
let imp = try SQLiteImport.load(path: dbPath)
let s3 = imp.sessions.first { $0.id == 3 }
check(imp.sessions.count == 2, "import : 2 séances")
check(s3?.machines == ["MicroFreak", "NTS-1"] && s3?.tags == ["drone", "nuit"], "import : listes")
check(s3?.toRework == true && s3?.projectId == 9 && s3?.comments == "é « ok »", "import : champs")
check(imp.sessions.first { $0.id == 5 }?.linkedSession == 3, "import : séance liée")
check(imp.projects.first?.color == "#112233" && imp.catalogue.first?.favorite == true, "import : projets, catalogue")
check(imp.obliques.first?.active == false && imp.influences.isEmpty, "import : obliques, table absente")
check(imp.nextSessionId() == 6, "import : identifiants suivants")
check((try? SQLiteImport.load(path: work.appendingPathComponent("aza.json").path)) == nil, "import : refuse un non-SQLite")

// 7. Modules ajoutés
let titles = Titles.propose(5)
check(titles.count == 5 && Set(titles).count == 5, "titres : 5 distincts")
check(!titles.contains { $0.contains("SIGNAL RÉSIDUELLE") }, "titres : accord du genre")

var dr = Seed.initial()
for i in dr.catalogue.indices where !["MicroFreak", "Sonicake Smartbox"].contains(dr.catalogue[i].name) {
    dr.catalogue[i].noDraw = true
}
dr.catalogue[dr.catalogue.firstIndex { $0.name == "MicroFreak" }!].code = "MFR"
let tir = dr.draw()
check(tir.instrument?.name == "MicroFreak" && tir.treatment?.name == "Sonicake Smartbox", "tirage : hors tirage respecté")
check(tir.take == "MFR_1" && !tir.oblique.isEmpty && !tir.title.isEmpty, "tirage : prise, oblique, titre")

let codes = CodeProposer.propose(Seed.initial().catalogue)
let byName = Dictionary(uniqueKeysWithValues: Seed.initial().catalogue.map { ($0.name, $0.id) })
check(codes[byName["MicroFreak"]!] == "MFR", "codes : MicroFreak → \(codes[byName["MicroFreak"]!] ?? "nil")")
check(codes[byName["NTS-1"]!] == "NT1", "codes : NTS-1 → \(codes[byName["NTS-1"]!] ?? "nil")")
check(codes[byName["Zoom R8"]!] == "ZR8", "codes : Zoom R8 → \(codes[byName["Zoom R8"]!] ?? "nil")")
check(Set(codes.values).count == codes.count, "codes : pas de doublon")
var withCode = Seed.initial(); withCode.catalogue[0].code = "XYZ"
check(CodeProposer.propose(withCode.catalogue)[withCode.catalogue[0].id] == nil, "codes : existant intouché")

let ctl = parseControls("-- OSC\nCutoff\n# rien\nFiltre: LP | BP | HP\n\nReso")
check(ctl.map(\.kind) == [.section, .dial, .switch, .dial] && ctl[2].options == ["LP", "BP", "HP"], "façade : déclaration")

var reg = AZAData()
for (i, (date, take)) in [("2026-11-01", "MF_1"), ("2026-11-02", "mf_1"), ("2026-11-03", "NT_1"), ("2026-11-04", "")].enumerated() {
    var s = Session(id: i + 1, date: date); s.audioFile = take; reg.sessions.append(s)
}
let groupsR = reg.takeRegistry()
check(groupsR.count == 2 && groupsR.first { $0.key == "MF_1" }?.duplicate == true, "prises : doublon insensible à la casse")

var stData = AZAData()
let today = Clock.day("2026-11-14")!
for (i, day) in ["2026-11-14", "2026-11-13", "2026-11-12", "2026-11-01", "2026-10-31"].enumerated() {
    var s = Session(id: i + 1, date: day); s.rating = 3; s.energyLevel = 2; s.durationMin = 30 + i; s.machines = ["MicroFreak"]
    stData.sessions.append(s)
}
let sts = stData.stats(today: today)!
check(sts.streak == 3 && sts.maxStreak == 3, "stats : série \(sts.streak) / record \(sts.maxStreak)")
check(sts.totalMinutes == 160 && sts.thisMonth == 4 && !sts.monthlyRating.isEmpty, "stats : totaux et tendances")
check(stData.stats(today: Clock.day("2026-11-16")!)!.streak == 0, "stats : série rompue")

var sp = Seed.initial(); sp.inspirations = [Inspiration(id: 1, content: "Une idée")]
check(sp.sparks().contains { $0.kind == "Idée en vrac" }, "spark : idées en vrac")

var gp = Seed.initial()
gp.gearPairings = [GearPairing(id: 1, gearId: 1, partnerId: 16)]
check(gp.pairings(of: 16).first?.partner.id == 1 && gp.pairings(of: 1).first?.partner.id == 16, "carnet : association des deux côtés")

// 8. Import des tables secondaires
let db2 = work.appendingPathComponent("full.db").path
var h: OpaquePointer?
sqlite3_open(db2, &h)
sqlite3_exec(h, """
CREATE TABLE sessions (id INTEGER PRIMARY KEY, date TEXT NOT NULL);
CREATE TABLE gear_wishlist (id INTEGER PRIMARY KEY, manufacturer TEXT, name TEXT, type TEXT, price REAL, priority TEXT, notes TEXT, url TEXT, acquired INTEGER);
CREATE TABLE preset_notes (id INTEGER PRIMARY KEY, date TEXT, catalogue_id INTEGER, preset_name TEXT, evocation TEXT, song_idea TEXT, influence_id INTEGER, rating INTEGER, tags TEXT, session_id INTEGER, notes TEXT);
CREATE TABLE knob_sheets (id INTEGER PRIMARY KEY, gear_id INTEGER, session_id INTEGER, label TEXT, values_json TEXT, notes TEXT, created_at TEXT, preset_id INTEGER);
CREATE TABLE gear_pairings (id INTEGER PRIMARY KEY, gear_id INTEGER, partner_id INTEGER, note TEXT);
CREATE TABLE live_session (id INTEGER PRIMARY KEY, started_at TEXT, notes_live TEXT, machines TEXT, effects TEXT, daws TEXT, synths_ios TEXT, plugins TEXT, mode TEXT, intention TEXT, oblique TEXT, project_id INTEGER);
INSERT INTO sessions VALUES (1, '2026-01-01');
INSERT INTO gear_wishlist VALUES (1, 'Behringer', 'Wasp', 'Synthétiseur', 129.5, 'Bientôt', NULL, NULL, 0);
INSERT INTO preset_notes VALUES (4, '2026-02-02', 1, 'Brume', 'brouillard', NULL, NULL, 5, NULL, 1, NULL);
INSERT INTO knob_sheets VALUES (2, 1, 1, 'Nappe', '{"Cutoff": 7, "Reso": 0, "Filtre": "LP", "Env": 2.5}', '', '2026-02-02 10:00:00', 4);
INSERT INTO gear_pairings VALUES (1, 1, 2, 'chaud');
INSERT INTO live_session VALUES (1, '2026-11-14 20:00:00', 'ça tourne', 'MicroFreak', '', '', '', '', 'Dawless', '', 'Commence par la fin.', NULL);
""", nil, nil, nil)
sqlite3_close(h)
let full = try SQLiteImport.load(path: db2)
check(full.wishlist.first?.price == 129.5 && full.wishlist.first?.priority == "Bientôt", "import : wishlist")
check(full.presets.first?.presetName == "Brume" && full.presets.first?.rating == 5, "import : presets")
let ks = full.knobSheets.first
check(ks?.values == ["Cutoff": "7", "Reso": "0", "Filtre": "LP", "Env": "2.5"] && ks?.presetId == 4, "import : relevé (0 gardé)")
check(full.gearPairings.first?.note == "chaud", "import : associations")
check(full.live?.machines == ["MicroFreak"] && full.live?.mode == "Dawless", "import : séance en cours")
check(try JSONStorage.decode(JSONStorage.encode(full)) == full, "aller-retour JSON complet")

// 9. Patcher
var pl = PatchLayout(id: 1, name: "Studio")
let mf = pl.addNode("MicroFreak", type: "machine", x: 100, y: 100)
let sb = pl.addNode("Smartbox", type: "effet", x: 400, y: 100)
let ab = pl.addNode("Ableton Live", type: "daw", x: 700, y: 100)
let nt = pl.addNode("NTS-1", type: "machine", x: 100, y: 300)
pl.connect(mf, sb, signal: "audio"); pl.connect(sb, ab, signal: "audio"); pl.connect(nt, ab, signal: "midi")
check(pl.connect(mf, mf, signal: "audio") == nil, "patch : pas de câble sur soi-même")
check(pl.routingText() == "MicroFreak → Smartbox → Ableton Live\nNTS-1 → Ableton Live", "patch : routing\n\(pl.routingText())")
let fields = pl.sessionFields()
check(fields.gear[.machines] == ["MicroFreak", "NTS-1"] && fields.gear[.daws] == ["Ableton Live"], "patch : → séance")
var lone = PatchLayout(id: 2, name: "x")
lone.addNode("Ableton Live", type: "daw", x: 0, y: 0); lone.addNode("MicroFreak", type: "machine", x: 0, y: 0)
check(lone.routingText() == "MicroFreak → Ableton Live", "patch : routing sans câble, ordre des types")
let back2 = try PatchLayout.fromPortable(pl.portableJSON(), id: 9)
check(back2.nodes.map(\.label) == pl.nodes.map(\.label) && back2.connections.count == 3
      && back2.routingText() == pl.routingText(), "patch : JSON portable aller-retour")
let md = pl.mermaid(session: nil)
check(md.contains("graph LR") && md.contains("n4 -.->|\"midi\"| n3"), "patch : Mermaid")
check(pl.svg().contains("marker-end=\"url(#arrow-midi)\""), "patch : SVG")
var par = pl; par.connect(mf, sb, signal: "midi")
let c1 = par.cable(par.connections[0])!, c2 = par.cable(par.connections.last!)!
check(abs(c1.c1y - c2.c1y) > 10, "patch : câbles parallèles écartés")
check(c1.distance(to: c1.midX, c1.midY) < 3, "patch : clic sur un câble")
var withSession = PatchLayout(id: 3, name: "s")
var src = Session(id: 1, date: "2026-11-14"); src.machines = ["MicroFreak", "NTS-1"]; src.effects = ["Sonicake Smartbox"]
check(withSession.importSession(src, catalogue: Seed.initial().catalogue) == 3
      && withSession.nodes.first?.catalogueId != nil, "patch : import depuis une séance")

let db3 = work.appendingPathComponent("patch.db").path
var h3: OpaquePointer?
sqlite3_open(db3, &h3)
sqlite3_exec(h3, """
CREATE TABLE sessions (id INTEGER PRIMARY KEY, date TEXT NOT NULL);
CREATE TABLE patch_layouts (id INTEGER PRIMARY KEY, name TEXT, session_id INTEGER, created_at TEXT);
CREATE TABLE patch_nodes (id INTEGER PRIMARY KEY, layout_id INTEGER, label TEXT, x REAL, y REAL, node_type TEXT, color TEXT, catalogue_id INTEGER, note TEXT);
CREATE TABLE patch_connections (id INTEGER PRIMARY KEY, layout_id INTEGER, from_id INTEGER, to_id INTEGER, label TEXT, signal_type TEXT, note TEXT);
INSERT INTO patch_layouts VALUES (5, 'Live set', NULL, '2026-03-03 10:00:00');
INSERT INTO patch_nodes VALUES (11, 5, 'MicroFreak', 120, 80, 'machine', '#D4380D', NULL, 'algo Karplus');
INSERT INTO patch_nodes VALUES (12, 5, 'Wasp', 400, 80, 'synth_android', '', NULL, '');
INSERT INTO patch_connections VALUES (7, 5, 11, 12, 'clock', 'midi', '');
""", nil, nil, nil)
sqlite3_close(h3)
let pimp = try SQLiteImport.load(path: db3)
let lay = pimp.patches.first
check(lay?.name == "Live set" && lay?.nodes.count == 2 && lay?.connections.first?.fromId == 11, "import : patch")
check(lay?.nodes.last?.color.hasPrefix("#") == true && lay?.nodes.first?.note == "algo Karplus", "import : nœuds, type custom coloré")

// 10. SysEx DX7
var v1 = DX7Voice.initVoice
check(v1.name == "INIT VOICE" && v1.bytes[15] == 2 && v1.bytes[12] == 56, "sysex : INIT VOICE (ratio 1, detune centré)")
v1.name = "Brümé ÉTÉ trop long"
check(v1.name == "Brume ETE", "sysex : nom ASCII 10 car. (\(v1.name))")
var slots = [DX7Voice?](repeating: nil, count: 32); slots[3] = v1
let bulk = DX7.buildBulk(slots, channel: 2)
check(bulk.count == 4104 && bulk[0] == 0xF0 && bulk[2] == 2 && bulk[3] == 0x09 && bulk.last == 0xF7, "sysex : bulk 4104 octets")
check(DX7.bulkChecksumOK(bulk), "sysex : checksum")
var broken = bulk; broken[100] ^= 0x01
check(!DX7.bulkChecksumOK(broken), "sysex : checksum faux détecté")
check(DX7.patchNames(bulk)[3] == "Brume ETE" && DX7.patchNames(bulk)[0] == "INIT VOICE", "sysex : noms des 32 voix")
check(DX7.withChannel(bulk, 15)[2] == 15 && DX7.withChannel([0xF0, 0x41, 0x10, 0xF7], 5)[2] == 0x10, "sysex : canal Yamaha seulement")
check(DX7.voices(bulk)?.count == 32 && DX7.voices([0xF0, 0xF7]) == nil, "sysex : découpage du bulk")
check(DX7.checksum([0x7F, 0x01]) == 0x00 && DX7.checksum([0x01]) == 0x7F, "sysex : complément à 2 sur 7 bits")
check(SysexBank(id: 1, name: "b", data: Data(bulk)).format == "DX7 · 32-voice bulk", "sysex : format")

let db4 = work.appendingPathComponent("sysex.db").path
var h4: OpaquePointer?
sqlite3_open(db4, &h4)
sqlite3_exec(h4, "CREATE TABLE sessions (id INTEGER PRIMARY KEY, date TEXT NOT NULL); CREATE TABLE sysex_banks (id INTEGER PRIMARY KEY, name TEXT, format TEXT, size INTEGER, data BLOB, created_at TEXT);", nil, nil, nil)
var stmt4: OpaquePointer?
sqlite3_prepare_v2(h4, "INSERT INTO sysex_banks VALUES (3, 'Rom1A', 'x', 4104, ?, '2026-01-01 00:00:00')", -1, &stmt4, nil)
let blobData = Data(bulk)
blobData.withUnsafeBytes { _ = sqlite3_bind_blob(stmt4, 1, $0.baseAddress, Int32(blobData.count), nil) }
sqlite3_step(stmt4); sqlite3_finalize(stmt4); sqlite3_close(h4)
let simp = try SQLiteImport.load(path: db4)
check(simp.sysexBanks.first?.data == blobData && simp.sysexBanks.first?.name == "Rom1A", "import : banque SysEx (BLOB avec octets nuls)")
check(try JSONStorage.decode(JSONStorage.encode(simp)) == simp, "sysex : aller-retour JSON (base64)")

// 11. Lore (vault factice)
let vault = work.appendingPathComponent("vault")
func put(_ rel: String, _ text: String) throws {
    let u = vault.appendingPathComponent(rel)
    try FileManager.default.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
    try text.write(to: u, atomically: true, encoding: .utf8)
}
try put("Lore/Factions/index.md", "# Sommaire")
try put("Lore/Factions/Majeures/cgu-rectitude.md", """
---
title: "C.G.U. de la Rectitude"
tags: [faction, administration]
---
# Ignoré

> La conformité n'est pas une option, c'est un climat que l'on respire chaque matin.
> Définition : organe central de la Rectitude, chargé de tout.
> Trop court.
""")
try put("Lore/Lieux/scaer.md", """
# Scaër

Une ville de **granit** reliée au [[relais-3|Relais 3]] par la ligne quatre, toujours humide.
""")
try put("Lore/Temps/timeline.md", """
---
title: Chronologie
---
## Ère zéro
| Date | Grégorien | Événement |
|------|-----------|-----------|
| An 0 | 2413 | Fondation du [[cgu|C.G.U.]] |
## Ère des relais
| A.12 | 2425 | Mise en service du [[relais-3]] |
""")
let lore = LoreReader(path: vault.path)
check(lore.available && !LoreReader(path: work.appendingPathComponent("rien").path).available, "lore : disponibilité")
let fac = lore.entries("Factions")
check(fac.count == 1 && fac[0].title == "C.G.U. de la Rectitude" && fac[0].subsection == "Majeures"
      && fac[0].tags == ["faction", "administration"], "lore : frontmatter, sous-dossier, index ignoré")
let lieux = lore.entries("Lieux")
check(lieux.first?.title == "Scaër" && lieux.first?.description == "Une ville de granit reliée au Relais 3 par la ligne quatre, toujours humide.",
      "lore : titre # et premier paragraphe nettoyé")
let tl = lore.timeline()
check(tl.count == 2 && tl[0].event == "Fondation du C.G.U." && tl[0].era == "Ère zéro" && tl[1].era == "Ère des relais",
      "lore : chronologie (wikilink à barre dans un tableau)")
let qs = lore.quotes()
check(qs.count == 1 && qs[0].source == "C.G.U. de la Rectitude", "lore : citations (définitions et trop courtes écartées)")
check(LoreReader.search(lore.all(), "granit").count == 1 && LoreReader.search(lore.all(), "ADMINISTRATION").count == 1, "lore : recherche")

// 12. Fiches imprimables
var shd = Seed.initial()
let mfIdx = shd.catalogue.firstIndex { $0.name == "MicroFreak" }!
shd.catalogue[mfIdx].code = "MFR"; shd.catalogue[mfIdx].controls = "-- OSC\nCutoff\nFiltre: LP | BP"
var shs = Session(id: 3, date: "2026-11-14"); shs.machines = ["MicroFreak"]; shs.effects = ["Sonicake Smartbox"]
shs.comments = "<b>pas du HTML</b>"; shs.audioFile = "MFR_1"
shd.sessions = [shs]
var shk = KnobSheet(id: 1, gearId: shd.catalogue[mfIdx].id); shk.sessionId = 3; shk.values = ["Cutoff": "7", "Filtre": "LP"]
shd.knobSheets = [shk]
let rec = Sheets.recall(shs, data: shd, version: "t")
check(rec.contains("&lt;b&gt;pas du HTML") && !rec.contains("<b>pas du HTML"), "fiches : texte échappé")
check(rec.range(of: "MicroFreak")!.lowerBound < rec.range(of: "Sonicake Smartbox")!.lowerBound
      && rec.contains("width:70%") && rec.contains("pas relevé") == false, "fiches : rappel (ordre du signal, façade)")
let ws = Sheets.workshop(gear: ["MicroFreak", "Volca Drum"], data: shd, version: "t")
check(ws.contains("<b>MFR_</b>") && ws.contains("◻ LP") && ws.components(separatedBy: "class=\"gauge\"").count - 1 == 7,
      "fiches : atelier (préfixe de prise, sélecteur, jauges + lignes vides)")
check(Sheets.blankForm(data: shd, version: "t").contains("Behringer Uphoria 1820"), "fiches : formulaire vierge")
check(Sheets.catalogue(shd.catalogue, filter: "", version: "t").contains("A4 landscape"), "fiches : catalogue en paysage")

// 13. Patcher lié au catalogue
var lk = Seed.initial()
let mfG = lk.catalogue.first { $0.name == "MicroFreak" }!
let ntsG = lk.catalogue.first { $0.name == "NTS-1" }!
var lp = PatchLayout(id: 1, name: "lié")
let n1 = lp.addNode(mfG.name, type: mfG.type, x: 0, y: 0, catalogueId: mfG.id)
let n2 = lp.addNode("NTS-1", type: "free", x: 300, y: 0)            // libre, même nom qu'une fiche
let n3 = lp.addNode("Pédale maison", type: "free", x: 600, y: 0)
let n4 = lp.addNode(ntsG.name, type: "machine", x: 0, y: 200, catalogueId: ntsG.id)
lp.nodes[3].color = "#123456"                                       // couleur choisie à la main
lk.patches = [lp]
check(lk.syncPatches() && lk.patches[0].node(n2)?.catalogueId == ntsG.id && lk.patches[0].node(n2)?.nodeType == "machine",
      "lien : nœud libre relié par son nom")
check(lk.patches[0].node(n3)?.catalogueId == nil, "lien : nom inconnu reste libre")
check(!lk.syncPatches(), "lien : synchro idempotente")
let mfI = lk.catalogue.firstIndex { $0.id == mfG.id }!
lk.catalogue[mfI].name = "MicroFreak MK2"; lk.catalogue[mfI].type = "synth_ios"
lk.syncPatches()
check(lk.patches[0].node(n1)?.label == "MicroFreak MK2" && lk.patches[0].node(n1)?.nodeType == "synth_ios"
      && lk.patches[0].node(n1)?.color == PatchVocab.color("synth_ios"), "lien : renommage et type suivis, couleur de type")
let ntsI = lk.catalogue.firstIndex { $0.id == ntsG.id }!
lk.catalogue[ntsI].type = "effet"; lk.syncPatches()
check(lk.patches[0].node(n4)?.color == "#123456" && lk.patches[0].node(n4)?.nodeType == "effet", "lien : couleur manuelle gardée")
lk.catalogue.remove(at: ntsI); lk.syncPatches()
check(lk.patches[0].node(n4)?.catalogueId == nil && lk.patches[0].node(n4)?.label == "NTS-1", "lien : fiche supprimée → nœud délié, gardé")
lk.patches[0].nodes[0].catalogueId = nil; lk.patches[0].nodes[0].detached = true; lk.patches[0].nodes[0].label = "Ableton Live"
lk.syncPatches()
check(lk.patches[0].nodes[0].catalogueId == nil, "lien : nœud délié à la main jamais relié d'office")
check(lk.patches(using: lk.catalogue.first { $0.name == "MicroFreak MK2" }?.id ?? -1).isEmpty
      && lk.patches(using: lk.catalogue.first { $0.name == "Ableton Live" }!.id).isEmpty, "lien : patches d'une fiche")

// 14. Récap, CSV, vault
var rs = Session(id: 8, date: "2026-11-14"); rs.machines = ["MicroFreak"]; rs.comments = "nappe, souffle"; rs.durationMin = 40
let pr = Recap.prompt(for: rs)
check(pr.contains("Machines : MicroFreak") && pr.contains("Notes live : nappe, souffle") && pr.contains("Effets : —")
      && !pr.contains("{"), "récap : prompt musique complet")
rs.sessionType = "veille"
check(Recap.prompt(for: rs).hasSuffix("Résumé :"), "récap : prompt veille")
let rq = Recap.request(for: rs, baseURL: "http://192.168.1.100:11434/", model: "m")
check(rq?.url?.absoluteString == "http://192.168.1.100:11434/api/generate" && rq?.httpMethod == "POST", "récap : requête")
check(Recap.request(for: rs, baseURL: "pas une url", model: "m") == nil, "récap : URL invalide refusée")
check((try? Recap.parse(Data(#"{"response":"  Le drone tenait.  "}"#.utf8), status: 200).get()) == "Le drone tenait.", "récap : réponse")
if case .failure(let e) = Recap.parse(Data(#"{"error":"model 'x' not found"}"#.utf8), status: 404) {
    check(e.message.contains("404") && e.message.contains("not found"), "récap : erreur lisible (modèle absent)")
} else { check(false, "récap : erreur lisible (modèle absent)") }
if case .failure = Recap.parse(Data(#"{"response":""}"#.utf8), status: 200) { check(true, "") } else { check(false, "récap : vide = erreur") }
var cd = AZAData(); var cs = Session(id: 1, date: "2026-11-14"); cs.comments = "ligne 1\n« ok », \"cité\""; cs.machines = ["A", "B"]
cd.sessions = [cs]
let csv = cd.csv()
check(csv.hasPrefix("\u{FEFF}id,session_type") && csv.contains("\"A, B\"") && csv.contains("\"ligne 1\n« ok », \"\"cité\"\"\""), "csv : échappement")
let vdir = work.appendingPathComponent("vault-export/Sessions")
check((try? cd.exportToVault(cs, folder: vdir, version: "t")) == "session_20261114_1.md"
      && FileManager.default.fileExists(atPath: vdir.appendingPathComponent("session_20261114_1.md").path), "vault : fichier écrit")

// 15. Journal
var jd = Seed.initial()
var je = DiaryEntry(id: 1, date: "2026-11-14 22:00:00"); je.body = "Première ligne\nLa suite du texte ici."
check(je.displayTitle == "Première ligne" && je.excerpt == "La suite du texte ici." && je.wordCount == 7, "journal : titre et extrait")
je.title = "Nuit"; check(je.displayTitle == "Nuit" && je.excerpt.hasPrefix("Première"), "journal : titre saisi")
jd.diary = [je, DiaryEntry(id: 2, date: "2026-11-13 10:00:00"), DiaryEntry(id: 3, date: "2026-11-12 10:00:00"),
            DiaryEntry(id: 4, date: "2026-11-05 10:00:00")]
jd.diary[1].mood = 6; jd.diary[2].mood = 2; jd.diary[1].feelings = ["Calme"]; jd.diary[2].feelings = ["Calme", "Fatigué"]
let jins = jd.diaryInsights(today: Clock.day("2026-11-14")!)
check(jins.streak == 3 && jins.longestStreak == 3 && jins.entriesThisYear == 4 && jins.moodAverage == 4
      && jins.feelings.first?.0 == "Calme", "journal : aperçu (série, humeur, ressentis)")
check(jd.diaryInsights(today: Clock.day("2026-11-15")!).streak == 3 && jd.diaryInsights(today: Clock.day("2026-11-16")!).streak == 0,
      "journal : série tolère « pas encore écrit aujourd'hui »")
check(jd.diarySearch("suite").map(\.id) == [1] && jd.diarySearch("CALME").count == 2 && jd.diarySearch("").first?.id == 1,
      "journal : recherche")
var js = Session(id: 9, date: "2026-11-13"); js.title = "NODE SCAER-7"; jd.sessions = [js]
let jp = jd.diaryPrompts(today: Clock.day("2026-11-14")!, lore: ["Une citation du lore."])
check(jp.contains { $0.sessionId == 9 } && jp.contains { $0.kind == "Lore" } && jp.contains { $0.kind == "Réflexion" },
      "journal : suggestions (séance récente, lore, réflexions)")
jd.diary[0].sessionIds = [9]
check(!jd.diaryPrompts(today: Clock.day("2026-11-14")!).contains { $0.sessionId == 9 }, "journal : pas de suggestion pour une séance déjà racontée")
jd.diary[0].mood = 6; jd.diary[0].attachments = [DiaryAttachment(kind: .image, file: "x.png")]
let jmd = jd.diaryMarkdown(jd.diary[0])
check(jmd.hasPrefix("---\ndate: 2026-11-14 22:00:00") && jmd.contains("humeur: 6") && jmd.contains("![[x.png]]")
      && jmd.contains("NODE SCAER-7"), "journal : export Markdown (frontmatter, médias, liens)")
check(DiaryAttachment.kind(forExtension: "HEIC") == .image && DiaryAttachment.kind(forExtension: "m4a") == .audio, "journal : type de média")
check(try JSONStorage.decode(JSONStorage.encode(jd)) == jd, "journal : aller-retour JSON")
check(try JSONStorage.decode(Data(#"{"diary":[{"id":3}]}"#.utf8)).diary.first?.feelings == [], "journal : décodage tolérant")

// 16. Synchro / sauvegarde iCloud Drive (dossiers temporaires, pas le vrai iCloud)
let syncRoot = work.appendingPathComponent("sync")
let local = syncRoot.appendingPathComponent("local/aza-sessions.json")
let cloud = syncRoot.appendingPathComponent("cloud/AZA Sessions/aza-sessions.json")
try FileManager.default.createDirectory(at: local.deletingLastPathComponent().appendingPathComponent("journal-media"), withIntermediateDirectories: true)
try Data("{\"format\":1}".utf8).write(to: local)
try Data("img".utf8).write(to: local.deletingLastPathComponent().appendingPathComponent("journal-media/a.png"))
try DataFolder.copy(json: local, to: cloud, overwriteJSON: false)
check(FileManager.default.fileExists(atPath: cloud.path)
      && FileManager.default.fileExists(atPath: cloud.deletingLastPathComponent().appendingPathComponent("journal-media/a.png").path),
      "icloud : copie JSON + médias")
try Data("autre mac".utf8).write(to: cloud)
try DataFolder.copy(json: local, to: cloud, overwriteJSON: false)
check((try? String(contentsOf: cloud, encoding: .utf8)) == "autre mac", "icloud : JSON existant non écrasé (useExisting)")
try DataFolder.copy(json: local, to: cloud, overwriteJSON: true)
check((try? String(contentsOf: cloud, encoding: .utf8)) == "{\"format\":1}", "icloud : JSON remplacé si demandé")
let evicted = syncRoot.appendingPathComponent("cloud/AZA Sessions/x.json")
try Data().write(to: CloudDrive.placeholder(for: evicted))
check(CloudDrive.isEvicted(evicted) && !CloudDrive.isEvicted(cloud) && CloudDrive.placeholder(for: evicted).lastPathComponent == ".x.json.icloud",
      "icloud : fichier déchargé détecté")
for n in ["aza-sessions 2.json", "aza-sessions 3.json", "aza-sessions-notes.json", "aza-sessions 2.txt"] {
    try Data().write(to: cloud.deletingLastPathComponent().appendingPathComponent(n))
}
check(CloudDrive.conflictCopies(of: cloud).map(\.lastPathComponent) == ["aza-sessions 2.json", "aza-sessions 3.json"], "icloud : copies de conflit")
check(FileFingerprint(data: Data("a".utf8)) != FileFingerprint(data: Data("b".utf8))
      && FileFingerprint.of(cloud) == FileFingerprint(data: (try? Data(contentsOf: cloud)) ?? Data()), "icloud : empreinte")
let bdir = syncRoot.appendingPathComponent("backups-cloud")
let media = local.deletingLastPathComponent().appendingPathComponent("journal-media")
let r1 = try CloudBackup.run(json: local, media: media, into: bdir, now: Clock.day("2026-11-10")!)
let r2 = try CloudBackup.run(json: local, media: media, into: bdir, now: Clock.day("2026-11-11")!)
check(r1.file?.lastPathComponent == "aza-sessions-2026-11-10.json" && r1.mediaCopied == 1 && r2.file == nil && r2.mediaCopied == 0,
      "icloud : sauvegarde du jour, rien si inchangé")
for day in 12...20 {
    try Data("v\(day)".utf8).write(to: local)
    _ = try CloudBackup.run(json: local, media: media, into: bdir, keep: 5, now: Clock.day("2026-11-\(day)")!)
}
check(CloudBackup.list(bdir).count == 5 && CloudBackup.list(bdir).first?.lastPathComponent == "aza-sessions-2026-11-20.json",
      "icloud : rétention des sauvegardes")

// 17. Annuler / historique
var z_hist = EditHistory()
var z_h0 = Seed.initial(); var z_h1 = z_h0; z_h1.sessions.append(Session(id: 1, date: "2026-11-17"))
let z_t0 = Date(timeIntervalSince1970: 1000)
z_hist.record(before: z_h0, after: z_h1, at: z_t0)
var z_h2 = z_h1; z_h2.sessions[0].title = "A"
z_hist.record(before: z_h1, after: z_h2, at: z_t0.addingTimeInterval(0.5))        // même geste : regroupé
var z_h3 = z_h2; z_h3.diary.append(DiaryEntry(id: 1))
z_hist.record(before: z_h2, after: z_h3, at: z_t0.addingTimeInterval(0.8))        // autre partie : nouvelle étape
check(z_hist.undoStack.count == 2 && z_hist.undoLabel == "journal", "annuler : regroupement et libellé")
let z_u1 = z_hist.undo(current: z_h3)
check(z_u1 == z_h2 && z_hist.undoLabel == "séances" && z_hist.redoLabel == "journal", "annuler : retour d'une étape")
let z_u2 = z_hist.undo(current: z_u1!)
check(z_u2 == z_h0 && !z_hist.canUndo, "annuler : le geste regroupé s'annule d'un coup")
check(z_hist.redo(current: z_u2!) == z_h2 && z_hist.redo(current: z_h2) == z_h3 && !z_hist.canRedo, "rétablir")
z_hist.record(before: z_h3, after: z_h0, at: z_t0.addingTimeInterval(10))
check(!z_hist.canRedo, "annuler : une nouvelle modification efface « rétablir »")
var z_lim = EditHistory(); z_lim.limit = 3
for i in 0..<6 { var x = z_h0; x.obliques.removeLast(i); z_lim.record(before: z_h0, after: x, at: z_t0.addingTimeInterval(Double(i) * 10)) }
check(z_lim.undoStack.count == 3, "annuler : limite de la pile")

var z_bk = Seed.initial()
var z_sA = Session(id: 1, date: "2026-11-01"); z_sA.title = "Gardée"
var z_sB = Session(id: 2, date: "2026-11-02"); z_sB.title = "Supprimée depuis"
var z_sC = Session(id: 3, date: "2026-11-03"); z_sC.title = "Avant modif"
z_bk.sessions = [z_sA, z_sB, z_sC]; z_bk.diary = [DiaryEntry(id: 4)]
var z_now = z_bk; z_now.sessions.removeAll { $0.id == 2 }; z_now.sessions[1].title = "Après modif"
z_now.sessions.append(Session(id: 9, date: "2026-11-17")); z_now.diary = []; z_now.obliques.removeLast()
let z_df = z_now.diff(fromBackup: z_bk)
let z_ds = z_df.parts.first { $0.name == "Séances" }!
check(z_ds.onlyInBackup == [2] && z_ds.onlyInCurrent == [9] && z_ds.changed == [3]
      && z_df.parts.first { $0.name == "Journal" }!.onlyInBackup == [4] && z_df.otherChanges == ["stratégies"], "historique : différences")
check(z_bk.diff(fromBackup: z_bk).isEmpty, "historique : identique")
var z_rec = z_now
check(z_rec.recover(sessions: [2, 3], diary: [4], from: z_bk) == 3, "historique : récupération")
check(z_rec.sessions.contains { $0.id == 2 && $0.title == "Supprimée depuis" }
      && z_rec.sessions.contains { $0.title == "Avant modif (restaurée)" && $0.id != 3 && $0.linkedSession == 3 }
      && z_rec.sessions.first { $0.id == 3 }?.title == "Après modif" && z_rec.diary.count == 1,
      "historique : supprimée revient, modifiée revient à côté")

// 18. Recherche globale
var gs = Seed.initial()
var gs1 = Session(id: 1, date: "2026-11-10"); gs1.title = "MÉMOIRE RÉSIDUELLE"; gs1.machines = ["MicroFreak"]
gs1.comments = "Une longue nappe sur le quai de Scaër, le Karplus saturé derrière."
var gs2 = Session(id: 2, date: "2026-11-12"); gs2.title = "Corrosion lente"; gs2.machines = ["NTS-1"]
gs.sessions = [gs1, gs2]
var gse = DiaryEntry(id: 1, date: "2026-11-13 20:00:00"); gse.body = "Retour du quai, brouillard épais.\nLa mémoire des machines."
gs.diary = [gse]
check(gs.globalSearch("scaer").contains { $0.kind == .session && $0.ref == "1" }, "recherche : sans accents (Scaër)")
check(gs.globalSearch("MEMOIRE").first?.ref == "1" && gs.globalSearch("MEMOIRE").first?.kind == .session,
      "recherche : le titre passe avant le texte")
check(Set(gs.globalSearch("quai").map(\.kind)) == [.session, .diary], "recherche : séances et journal")
check(gs.globalSearch("quai karplus").map(\.kind) == [.session], "recherche : tous les mots requis")
check(gs.globalSearch("microfreak").contains { $0.kind == .gear && $0.title == "MicroFreak" }
      && gs.globalSearch("microfreak").first?.kind == .gear, "recherche : fiche catalogue en tête sur son nom")
check(gs.globalSearch("   ").isEmpty && gs.globalSearch("zzzz").isEmpty, "recherche : vide / rien")
let snip = SearchText.snippet(String(repeating: "abc ", count: 60) + "le mot Karplus ici " + String(repeating: "xyz ", count: 60), terms: ["karplus"])
check(snip.hasPrefix("…") && snip.contains("Karplus") && snip.hasSuffix("…") && snip.count < 130, "recherche : extrait autour du mot")
check(gs.globalSearch("strategie").isEmpty == false || gs.globalSearch("machine").contains { $0.kind == .oblique }, "recherche : stratégies obliques")

// Noms libres saisis dans une séance → fiches du catalogue
var og = Seed.initial()
let ogCount = og.catalogue.count
let pedal = og.adoptGear("  Boss RE-20 ", type: "effet")
check(pedal?.name == "Boss RE-20" && pedal?.type == "effet" && og.catalogue.count == ogCount + 1,
      "catalogue : un effet tapé dans une séance devient une fiche")
check(og.adoptGear("boss re-20", type: "effet")?.id == pedal?.id && og.catalogue.count == ogCount + 1,
      "catalogue : pas de doublon à la casse près")
check(og.adoptGear("microfreak", type: "effet")?.type == "machine" && og.catalogue.count == ogCount + 1,
      "catalogue : un nom déjà fiché garde sa fiche et son type")
let offIdx = og.catalogue.firstIndex { $0.id == pedal!.id }!
og.catalogue[offIdx].active = false
check(og.adoptGear("Boss RE-20", type: "effet")?.active == true, "catalogue : la saisie réactive une fiche éteinte")
var os1 = Session(id: 1, date: "2026-12-01"); os1.effects = ["Strymon Deco", "Sonicake Smartbox"]; os1.machines = ["Moog DFAM"]
var os2 = Session(id: 2, date: "2026-12-02"); os2.effects = ["strymon deco"]
og.sessions = [os1, os2]
let orph = og.orphanGear()
check(orph.count == 2 && orph.contains { $0.name == "Strymon Deco" && $0.type == "effet" }
      && orph.contains { $0.name == "Moog DFAM" && $0.type == "machine" }, "catalogue : noms orphelins des séances")
check(og.adoptOrphanGear() == 2 && og.orphanGear().isEmpty, "catalogue : rattrapage des noms orphelins")

// Renommer une fiche : séances et séance en cours suivent
var rn = Seed.initial()
var rs1 = Session(id: 1, date: "2026-12-01"); rs1.effects = ["Sonicake Smartbox", "Zoom R8 (effets)"]
var rs2 = Session(id: 2, date: "2026-12-02"); rs2.machines = ["MicroFreak"]
rn.sessions = [rs1, rs2]
var rl = LiveSession(); rl.effects = ["Sonicake Smartbox"]; rn.live = rl
check(rn.renameGear(from: "Sonicake Smartbox", to: " Smartbox ") && rn.sessions[0].effects == ["Smartbox", "Zoom R8 (effets)"]
      && rn.live?.effects == ["Smartbox"] && rn.sessions[1].machines == ["MicroFreak"], "renommer : séances et séance en cours")
check(!rn.renameGear(from: "Absent", to: "X") && !rn.renameGear(from: "Smartbox", to: "  "), "renommer : rien à faire")
check(rn.renameGear(from: "Smartbox", to: "Zoom R8 (effets)") && rn.sessions[0].effects == ["Zoom R8 (effets)"],
      "renommer : pas de doublon dans une séance")

// Deck de stratégies : un ancien deck de 25 se complète sans doublon
var ob = Seed.initial()
check(Set(Seed.obliques).count == Seed.obliques.count && ob.missingSeedObliques().isEmpty, "obliques : deck de 100 sans doublon")
ob.obliques = Array(ob.obliques.prefix(25))
ob.obliques[0].text = "  la MACHINE ne ment pas.  Elle déforme. "; ob.obliques[1].active = false
ob.obliques.append(Oblique(id: 999, text: "Une carte à moi."))
check(ob.missingSeedObliques().count == 75, "obliques : 75 cartes manquent à un ancien deck")
check(ob.addMissingSeedObliques() == 75 && ob.obliques.count == 101 && ob.missingSeedObliques().isEmpty
      && !ob.obliques[1].active && Set(ob.obliques.map(\.id)).count == 101, "obliques : complément sans toucher l'existant")

// Lien Vigie : les prises d'une séance, retrouvées par leurs fiches
check(VigieLink.clean(" Jam du  soir ") == "Jam-du-soir" && VigieLink.clean("a/b:c") == "a-b-c"
      && VigieLink.clean("MFSBX_1") == "MFSBX_1", "vigie : nom de dossier comme Vigie")
let vbase = work.appendingPathComponent("vigie", isDirectory: true)
let noon = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 12))!
let isoF = ISO8601DateFormatter()
func vigieSheet(_ folder: String, _ day: String, _ id: String, session: String, date: Date, aza: Int?, files: Bool = true) {
    let dir = vbase.appendingPathComponent(folder).appendingPathComponent(day)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let wav = "\(id)_T01_Synthé.wav"
    if files { FileManager.default.createFile(atPath: dir.appendingPathComponent(wav).path, contents: Data([0])) }
    var o: [String: Any] = ["vigie": 1, "id": id, "date": isoF.string(from: date), "session": session, "stem": id,
                            "files": [wav], "labels": ["T01 Synthé"], "seconds": 12.5, "markers": [1.5, 4.0],
                            "star": true, "note": "pont à garder"]
    if let aza { o["aza"] = aza }
    try? JSONSerialization.data(withJSONObject: o).write(to: dir.appendingPathComponent("\(id).vigie.json"))
}
vigieSheet("MFSBX_1", "2026-12-13", "A", session: "MFSBX_1", date: noon, aza: 7)                            // liée par id
vigieSheet("MFSBX_1", "2026-12-13", "B", session: "MFSBX_1", date: noon.addingTimeInterval(60), aza: nil)  // même nom, même jour
vigieSheet("MFSBX_1", "2026-12-14", "C", session: "MFSBX_1", date: noon.addingTimeInterval(86400), aza: nil) // autre jour
vigieSheet("MFSBX_1", "2026-12-13", "D", session: "MFSBX_1", date: noon, aza: 8)                            // autre séance
vigieSheet("MFSBX_1", "2026-12-13", "E", session: "MFSBX_1", date: noon, aza: 7, files: false)              // fichiers effacés
vigieSheet("Nuit-blanche", "2026-12-13", "F", session: "Nuit blanche", date: noon.addingTimeInterval(120), aza: nil) // par le titre
var vs = Session(id: 7, date: "2026-12-13"); vs.audioFile = "MFSBX_1"; vs.title = "Nuit blanche"
let found = VigieLink.takes(for: vs, bases: [vbase])
check(found.map(\.id) == ["A", "B", "F"], "vigie : prises d'une séance (\(found.map(\.id)))")
check(found.first?.markers == [1.5, 4.0] && found.first?.star == true && found.first?.note == "pont à garder"
      && found.first?.files.first?.lastPathComponent == "A_T01_Synthé.wav" && found.first?.seconds == 12.5, "vigie : fiche lue")
var other = Session(id: 9, date: "2026-12-14"); other.audioFile = "MFSBX_1"
check(VigieLink.takes(for: other, bases: [vbase]).map(\.id) == ["C"], "vigie : un nom de prise repris un autre jour")
check(VigieLink.takes(for: Session(id: 7, date: "2026-12-13"), bases: [work.appendingPathComponent("absent")]).isEmpty,
      "vigie : pas de dossier, pas de prise")
check(VigieLink.names(for: vs) == ["MFSBX_1", "Nuit blanche", "AZA-7"], "vigie : noms possibles d'une séance")
// Lien 3 : repères des prises → timestamps de la séance
let vtl = VigieLink.timestampLines(found)
check(vtl.count == 3 && vtl[0] == "Vigie 12:00:00 : ◆1 0:01 · ◆2 0:04 — pont à garder", "vigie : ligne de repères (\(vtl.first ?? "-"))")
var noMarks = found[0]; noMarks.markers = []
check(VigieLink.timestampLines([noMarks]).isEmpty, "vigie : prise sans repère, pas de ligne")
let m1 = VigieLink.mergeTimestamps("", vtl)
check(m1.added == 3 && m1.text == vtl.joined(separator: "\n"), "vigie : repères dans des timestamps vides")
let m2 = VigieLink.mergeTimestamps(m1.text, vtl)
check(m2.added == 0 && m2.text == m1.text, "vigie : reprendre deux fois n'ajoute rien")
let mine = "Intro qui respire : 0:30\nVigie 12:00:00 : ◆1 retouché à la main"
let m3 = VigieLink.mergeTimestamps(mine, vtl)
check(m3.added == 2 && m3.text.hasPrefix(mine + "\n")
      && m3.text.components(separatedBy: "pont à garder").count == 3 && m3.text.contains("◆1 retouché"),
      "vigie : le texte tapé reste, une prise retouchée n'est pas reprise")

// Comptes rendus de jam de Vigie : trouvés à côté des prises, recopiés dans le vault
check(VigieLink.reports(for: found, bases: [vbase]).isEmpty, "vigie : pas de compte rendu, rien")
let cr1 = vbase.appendingPathComponent("MFSBX_1/2026-12-13/MFSBX_1_2026-12-13_compte-rendu.md")
let cr2 = vbase.appendingPathComponent("Nuit-blanche/2026-12-13/Nuit-blanche_2026-12-13_compte-rendu.md")
try? "# MFSBX_1\n\n## Notes de jam\n\nbelle soirée".write(to: cr1, atomically: true, encoding: .utf8)
try? "# Nuit blanche".write(to: cr2, atomically: true, encoding: .utf8)
let crs = VigieLink.reports(for: found, bases: [vbase])
check(crs.map(\.lastPathComponent) == ["MFSBX_1_2026-12-13_compte-rendu.md", "Nuit-blanche_2026-12-13_compte-rendu.md"],
      "vigie : comptes rendus d'une séance (un par session et par jour)")
let crVault = work.appendingPathComponent("vault-vigie", isDirectory: true)
let crNames = (try? VigieLink.copyReports(crs, to: crVault, sessionFile: "session_20261213_7.md")) ?? []
check(crNames == ["session_20261213_7_vigie-1", "session_20261213_7_vigie-2"]
      && (try? String(contentsOf: crVault.appendingPathComponent("session_20261213_7_vigie-1.md"), encoding: .utf8))?.contains("belle soirée") == true,
      "vigie : comptes rendus recopiés dans le vault")
check((try? VigieLink.copyReports([cr1], to: crVault, sessionFile: "session_20261213_7.md")) == ["session_20261213_7_vigie"],
      "vigie : un seul compte rendu, nom sans numéro")

// Vigie 1.9 : des prises sur plusieurs disques
let macV = work.appendingPathComponent("vigie-mac", isDirectory: true), ssd = work.appendingPathComponent("vigie-ssd", isDirectory: true)
let gone = URL(fileURLWithPath: "/Volumes/AZA-disque-absent/Vigie", isDirectory: true)
func vigieFolders(_ o: [String: Any]) -> [String] {
    VigieLink.folders(settings: (try? JSONSerialization.data(withJSONObject: o)) ?? Data(), mac: macV).map(\.path)
}
check(vigieFolders(["baseFolder": ssd.path]) == [ssd.path, macV.path] && vigieFolders(["baseFolder": ssd.path, "folders": [String]()]) == [ssd.path, macV.path],
      "disques : Vigie plus ancien, sans la liste des dossiers")
check(vigieFolders(["baseFolder": macV.path, "folders": [ssd.path + "/", gone.path, macV.path, "", ssd.path]]) == [macV.path, ssd.path, gone.path],
      "disques : dossier de travail d'abord, chacun une seule fois")
check(vigieFolders([:]) == [macV.path] && vigieFolders(["baseFolder": "", "folders": "x"]) == [macV.path]
      && VigieLink.folders(settings: Data("{".utf8), mac: macV) == [macV], "disques : réglages incomplets ou illisibles, le dossier du Mac")
func diskTake(_ base: URL, _ id: String, at date: Date, tracks: Int = 1, present: Int? = nil, note: String = "", sheetDate: Date = noon) {
    let dir = base.appendingPathComponent("SSD_1/\(VigieLink.localDay(date))")
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let wavs = (1...tracks).map { "\(id)_T0\($0).wav" }
    for w in wavs.prefix(present ?? tracks) { FileManager.default.createFile(atPath: dir.appendingPathComponent(w).path, contents: Data([0])) }
    let sheet = dir.appendingPathComponent("\(id).vigie.json")
    try? JSONSerialization.data(withJSONObject: ["id": id, "date": isoF.string(from: date), "session": "SSD_1", "stem": id, "files": wavs,
                                                 "labels": wavs, "seconds": 60, "note": note] as [String: Any]).write(to: sheet)
    try? FileManager.default.setAttributes([.modificationDate: sheetDate], ofItemAtPath: sheet.path)
}
diskTake(macV, "K1", at: noon)
diskTake(ssd, "K2", at: noon.addingTimeInterval(120))
diskTake(macV, "K3", at: noon.addingTimeInterval(240), tracks: 2, present: 1, sheetDate: noon.addingTimeInterval(999))  // original à moitié retiré
diskTake(ssd, "K3", at: noon.addingTimeInterval(240), tracks: 2)
diskTake(macV, "K4", at: noon.addingTimeInterval(360), note: "ancienne")                                               // original resté sur place
diskTake(ssd, "K4", at: noon.addingTimeInterval(360), note: "à jour", sheetDate: noon.addingTimeInterval(60))
let disks = [macV, gone, ssd]
var ksd = Session(id: 50, date: "2026-12-13"); ksd.audioFile = "SSD_1"
let kt = VigieLink.takes(for: ksd, bases: disks)
check(kt.map(\.id) == ["K1", "K2", "K3", "K4"], "disques : prises des deux dossiers, une fois chacune, disque absent ignoré (\(kt.map(\.id)))")
check(kt.count == 4 && kt[2].files.count == 2 && kt[3].note == "à jour", "disques : prise en double, la plus complète puis la plus récente")
check(VigieLink.takes(for: ksd, bases: [macV, gone]).map(\.id) == ["K1", "K3", "K4"] && VigieLink.takes(for: ksd, bases: [gone]).isEmpty,
      "disques : disque débranché, le reste se lit")
let kj = VigieLink.orphanJams(sessions: [], bases: disks)
check(kj.count == 1 && kj.first?.takes.count == 4 && VigieLink.orphanJams(sessions: [ksd], bases: disks).isEmpty,
      "disques : une jam sur deux disques reste une seule jam")
func diskReport(_ base: URL, _ notes: String, at date: Date) {
    let u = base.appendingPathComponent("SSD_1/2026-12-13/SSD_1_2026-12-13_compte-rendu.md")
    try? "# SSD_1\n\n## Notes de jam\n\n\(notes)\n".write(to: u, atomically: true, encoding: .utf8)
    try? FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: u.path)
}
func reportDisks(_ takes: [VigieTake]) -> [Bool] { VigieLink.reports(for: takes, bases: disks).map { $0.path.hasPrefix(ssd.path + "/") } }
let waiting = "_Écris ici ce que tu veux garder de la jam : Vigie ne touche pas à cette partie._"
diskReport(ssd, waiting, at: noon)
check(reportDisks([kt[0]]) == [true], "disques : compte rendu trouvé sur l'autre disque")
diskReport(macV, waiting, at: noon.addingTimeInterval(60))
check(reportDisks(kt) == [false], "disques : deux comptes rendus de la même jam, le plus récent")
diskReport(ssd, "refaire le pont", at: noon)
check(reportDisks(kt) == [false, true], "disques : des notes écrites sur l'autre disque restent visibles")
diskReport(macV, "refaire le pont\n\net la fin", at: noon.addingTimeInterval(60))
check(reportDisks(kt) == [false], "disques : notes déjà reprises, un seul compte rendu")

// Jams sans séance → séance créée depuis la jam
let jBase = work.appendingPathComponent("vigie-jams", isDirectory: true)
func jamSheet(_ session: String, _ id: String, _ date: Date, seconds: Double = 600, aza: Int? = nil) {
    let day = VigieLink.localDay(date)
    let dir = jBase.appendingPathComponent(VigieLink.clean(session)).appendingPathComponent(day)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    FileManager.default.createFile(atPath: dir.appendingPathComponent("\(id).wav").path, contents: Data([0]))
    var o: [String: Any] = ["id": id, "date": isoF.string(from: date), "session": session, "stem": id, "files": ["\(id).wav"],
                            "labels": ["T01"], "seconds": seconds, "markers": id == "J1" ? [41.0] : [], "star": id == "J2"]
    if let aza { o["aza"] = aza }
    try? JSONSerialization.data(withJSONObject: o).write(to: dir.appendingPathComponent("\(id).vigie.json"))
}
check(VigieLink.orphanJams(sessions: [], bases: [work.appendingPathComponent("absent")]).isEmpty, "jams : pas de dossier, rien")
jamSheet("Jam du soir", "J1", noon)                                   // 12:00 → 12:10
jamSheet("Jam du soir", "J2", noon.addingTimeInterval(1200))          // 12:20 → 12:30 : 30 min avec la pause
jamSheet("Jam du soir", "J3", noon.addingTimeInterval(5 * 3600))      // 17:00 → 17:10 : coupure non comptée
jamSheet("Jam du soir", "J4", noon.addingTimeInterval(86400))         // le lendemain : une autre jam
jamSheet("MFSBX_1", "J5", noon, aza: 7)                               // liée à une séance
jamSheet("a/b", "J6", noon.addingTimeInterval(-86400))                // nom à nettoyer
let jams = VigieLink.orphanJams(sessions: [], bases: [jBase])
check(jams.map { $0.takes.map(\.id) } == [["J4"], ["J1", "J2", "J3"], ["J6"]], "jams : groupées par nom et par jour, récentes d'abord")
check(jams.count > 1 && jams[1].minutes == 40 && jams[1].stars == 1, "jams : durée sans la longue coupure")
if jams.count == 3 {
    let js = VigieLink.session(from: jams[1], id: 21)
    check(js.id == 21 && js.date == "2026-12-13" && js.durationMin == 40 && js.audioFile == "Jam du soir"
          && js.timestamps == "Vigie 12:00:00 : ◆1 0:41" && js.rating == nil && js.energyLevel == nil && js.title.isEmpty,
          "jams : séance préremplie, rien de deviné")
    check(VigieLink.takes(for: js, bases: [jBase]).map(\.id) == ["J1", "J2", "J3"], "jams : la séance créée retrouve ses prises")
    check(VigieLink.orphanJams(sessions: [js], bases: [jBase]).map(\.day) == ["2026-12-14", "2026-12-12"], "jams : une fois créée, elle sort de la liste")
    let slash = VigieLink.session(from: jams[2], id: 22)
    check(slash.audioFile == "a-b" && VigieLink.takes(for: slash, bases: [jBase]).map(\.id) == ["J6"], "jams : nom avec « / » relié aussi")
}

// Reprendre : les séances marquées qui attendent une suite
var rd = AZAData()
func rs(_ id: Int, _ date: String, _ change: (inout Session) -> Void = { _ in }) {
    var s = Session(id: id, date: date); change(&s); rd.sessions.append(s)
}
rs(1, "2026-12-01") { $0.toRework = true; $0.machines = ["MicroFreak"]; $0.zynthian = ["Z1"]; $0.signalRouting = "MF → R8"; $0.mode = "Dawless" }
rs(2, "2026-12-05") { $0.releasePotential = true }
rs(3, "2026-12-06")
rs(4, "2026-12-07") { $0.toRework = true; $0.sessionType = "lore" }
rs(5, "2026-12-08") { $0.toRework = true }
rs(6, "2026-12-09") { $0.linkedSession = 5 }
check(rd.resumeCandidates().map(\.id) == [1, 2], "reprendre : séances marquées, ni lore ni déjà reprises")
let rTake = found[0]
let rc = rd.resumeCandidates(starred: [3: [rTake], 1: [rTake]])
check(rc.map(\.id) == [1, 3, 2] && rc[0].reasons == ["À retravailler", "★ 1 prise Vigie"] && rc[2].reasons == ["Potentiel release"],
      "reprendre : une prise ★ compte, ordre et raisons")
check(AZAData().resumeCandidates().isEmpty, "reprendre : rien de marqué, rien à proposer")
check(VigieLink.starredTakes(sessions: [vs, other], bases: [vbase]).mapValues { $0.count } == [7: 3, 9: 1], "reprendre : prises ★ par séance")
let resLive = rd.live(resuming: rd.sessions[0])
let resLive2 = try? JSONDecoder().decode(LiveSession.self, from: JSONEncoder().encode(resLive))
check(resLive.machines == ["MicroFreak"] && resLive.mode == "Dawless" && resLive2?.linkedSession == 1, "reprendre : séance en cours liée, relue du JSON")
var rNew = Session(id: 7, date: "2026-12-22")
rd.linkResumed(&rNew, from: resLive)
check(rNew.linkedSession == 1 && rNew.zynthian == ["Z1"] && rNew.signalRouting == "MF → R8", "reprendre : lien et routing gardés à la fin")
rd.sessions.append(rNew)
check(rd.resumeCandidates().map(\.id) == [2], "reprendre : une séance reprise n'est plus proposée")
var rNone = Session(id: 8, date: "2026-12-22")
rd.linkResumed(&rNone, from: LiveSession())
check(rNone.linkedSession == nil, "reprendre : séance ordinaire, pas de lien")

// Jams : rattacher, matériel par nom de piste, passage de minuit
if jams.count == 3 {
    var ex = Session(id: 30, date: "2026-12-13"); ex.audioFile = "MFX_1"; ex.title = "Ma séance"
    let before = ex
    check(VigieLink.takes(for: ex, bases: [jBase]).isEmpty && VigieLink.sameDaySession(for: jams[1], in: [ex])?.id == 30,
          "rattacher : séance du même jour proposée")
    VigieLink.attach(jams[1], to: &ex); VigieLink.attach(jams[1], to: &ex)
    check(ex.audioFile == before.audioFile && ex.durationMin == nil && ex.vigieJams == ["2026-12-13|Jam-du-soir"],
          "rattacher : seul le lien change, une seule fois")
    check(VigieLink.takes(for: ex, bases: [jBase]).map(\.id) == ["J1", "J2", "J3"]
          && !VigieLink.orphanJams(sessions: [ex], bases: [jBase]).contains { $0.day == "2026-12-13" }, "rattacher : prises retrouvées, jam retirée de la liste")
    check(VigieLink.sameDaySession(for: jams[1], in: [ex]) == nil && VigieLink.detachable(ex) == ex.vigieJams, "rattacher : détachable, plus proposée")
    let exBack = try? JSONDecoder().decode(Session.self, from: JSONEncoder().encode(ex))
    check(exBack == ex, "rattacher : lien relu du JSON")
    var made = VigieLink.session(from: jams[1], id: 31)
    check(VigieLink.detachable(made).isEmpty, "rattacher : une séance créée depuis la jam n'a rien à détacher")
    made.audioFile = "AUTRE_1"
    check(VigieLink.takes(for: made, bases: [jBase]).count == 3, "rattacher : renommer la prise ne perd plus les prises")
}
func gi(_ id: Int, _ type: String, _ name: String, active: Bool = true) -> GearItem {
    var g = GearItem(id: id, type: type, name: name); g.active = active; return g
}
let gearCat = [gi(1, "machine", "MicroFreak"), gi(2, "machine", "Volca"), gi(3, "machine", "Volca Drum"), gi(4, "machine", "NTS-1"),
               gi(5, "effet", "Éclipse"), gi(6, "machine", "Vieux", active: false), gi(7, "machine", "T8"), gi(8, "daw", "Live")]
check(VigieLink.gear(in: ["T01-02 microfreak lead", "T03 VolcaDrum", "T04-05 NTS1", "T06 eclipse", "T07 Vieux", "T08 Synthé", "T09 Analogue 1", "T10 MicroFreak"],
                     catalogue: gearCat).map(\.id) == [1, 3, 4, 5], "matériel : nom entier dans la piste, fiche active, le plus précis")
check(VigieLink.gear(in: ["T01 Oliver", "T02 delivery"], catalogue: gearCat).isEmpty, "matériel : pas de bout de mot")
let nBase = work.appendingPathComponent("vigie-nuit", isDirectory: true)
func nightSheet(_ id: String, _ date: Date, _ label: String = "T01 MicroFreak") {
    let dir = nBase.appendingPathComponent("Nuit").appendingPathComponent(VigieLink.localDay(date))
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    FileManager.default.createFile(atPath: dir.appendingPathComponent("\(id).wav").path, contents: Data([0]))
    try? JSONSerialization.data(withJSONObject: ["id": id, "date": isoF.string(from: date), "session": "Nuit", "stem": id, "files": ["\(id).wav"],
                                                 "labels": [label], "seconds": 600] as [String: Any]).write(to: dir.appendingPathComponent("\(id).vigie.json"))
}
nightSheet("N1", noon.addingTimeInterval(11.5 * 3600))   // 23:30 → 23:40
nightSheet("N2", noon.addingTimeInterval(12.25 * 3600), "T02 Éclipse")  // 00:15 → 00:25 le lendemain
nightSheet("N3", noon.addingTimeInterval(33 * 3600))     // 21:00 le lendemain soir : même jour que N2
let night = VigieLink.orphanJams(sessions: [], bases: [nBase])
check(night.map(\.day) == ["2026-12-14", "2026-12-13"] && night.map { $0.takes.map(\.id) } == [["N3"], ["N1", "N2"]],
      "minuit : une seule jam, le lendemain soir en est une autre (\(night.map { $0.takes.map(\.id) }))")
if let n = night.last {
    let ns = VigieLink.session(from: n, id: 40, catalogue: gearCat)
    check(ns.date == "2026-12-13" && ns.machines == ["MicroFreak"] && ns.effects == ["Éclipse"], "minuit : séance de la veille au soir, matériel coché")
    check(VigieLink.takes(for: ns, bases: [nBase]).map(\.id) == ["N1", "N2"]
          && VigieLink.orphanJams(sessions: [ns], bases: [nBase]).map { $0.takes.map(\.id) } == [["N3"]], "minuit : rien que cette nuit-là")
    check(ns.durationMin == 55 && VigieLink.sameDaySession(for: n, in: [Session(id: 41, date: "2026-12-14")])?.id == 41,
          "minuit : durée d'une traite, séance du lendemain proposée")
}

// Suivi d'un morceau de séance en séance
var th = AZAData()
for (id, date, link) in [(1, "2026-12-01", nil), (2, "2026-12-05", 1), (3, "2026-12-09", 2), (4, "2026-12-07", 1), (5, "2026-12-02", nil), (6, "2026-12-03", 99)] as [(Int, String, Int?)] {
    var s = Session(id: id, date: date); s.linkedSession = link; th.sessions.append(s)
}
check([1, 2, 3, 4].allSatisfy { th.thread(of: $0).map(\.id) == [1, 2, 4, 3] }, "suivi : même chaîne depuis chaque séance, dans l'ordre joué")
check(th.thread(of: 5).map(\.id) == [5] && th.thread(of: 6).map(\.id) == [6] && th.thread(of: 77).isEmpty, "suivi : séance isolée, lien perdu, séance absente")
check(th.followUps(of: 1) == [2, 3, 4] && th.followUps(of: 2) == [3] && th.followUps(of: 3).isEmpty, "suivi : suites d'une séance")
var thDel = th; thDel.live = th.live(resuming: th.sessions[1]); thDel.removeSession(2)
check(thDel.thread(of: 3).map(\.id) == [1, 4, 3] && thDel.sessions.first { $0.id == 3 }?.linkedSession == 1 && thDel.live?.linkedSession == 1,
      "suivi : supprimer une séance du milieu ne coupe pas la chaîne")
thDel.removeSession(1)
check(thDel.sessions.filter { [3, 4].contains($0.id) }.allSatisfy { $0.linkedSession == nil }, "suivi : supprimer la première libère ses suites")
var loop = th; loop.sessions[0].linkedSession = 3
check(loop.thread(of: 2).map(\.id) == [1, 2, 4, 3] && loop.followUps(of: 1) == [2, 3, 4], "suivi : une boucle ne bloque rien")
var hi = found; hi.indices.forEach { hi[$0].star = false }
check(VigieLink.highlights(hi).map(\.id) == [hi.last!.id] && VigieLink.highlights(found).count == 3 && VigieLink.highlights([]).isEmpty,
      "suivi : prises ★, sinon la dernière")

// Spark ↔ séance
func spk(_ k: String, _ t: String, _ u: Spark.Setup) -> Spark { Spark(icon: "", kind: k, text: t, sub: "", setup: u) }
var skl = LiveSession(); skl.machines = ["NTS-1"]; skl.notes = "déjà là"; skl.intention = "Live"
for s in [spk("M", "MicroFreak", .machine), spk("M2", "NTS-1", .machine), spk("E", "Smartbox", .effect), spk("S", "Drambo", .synthIOS), spk("I", "Exploration", .intention),
          spk("C", "Sale", .character), spk("O", "Commence par la fin.", .oblique), spk("Idée en vrac", "a|b", .none), spk("M", "MicroFreak", .machine)] { skl.add(s) }
check(skl.machines == ["NTS-1", "MicroFreak"] && skl.effects == ["Smartbox"] && skl.synthsIOS == ["Drambo"] && skl.intention == "Exploration"
      && skl.character == ["Sale"] && skl.oblique == "Commence par la fin." && skl.notes == "déjà là" && skl.sparks.count == 8, "spark : une idée prépare la séance sans rien effacer")
check(Spark.parts("Idée en vrac|a|b") == ("Idée en vrac", "a|b") && Spark.parts("seul").text == "seul", "spark : type et texte retrouvés")
var skNo = skl; skNo.sparks.removeAll { $0 == "C|Sale" }; var skNoS = Session(id: 1, date: "2026-12-01"); AZAData().keepSparks(&skNoS, from: skNo)
check(skNoS.character.isEmpty && skNoS.sparks.count == 7, "spark : idée retirée, son caractère aussi")
var skd = Seed.initial(); skd.inspirations = (1...6).map { Inspiration(id: $0, content: "Idée \($0)") }
var sks = Session(id: 1, date: "2026-12-01"); skd.keepSparks(&sks, from: skl); skd.sessions = [sks]
check(sks.sparks == skl.sparks && sks.character == ["Sale"] && skd.lastPlayed("M|MicroFreak")?.id == 1 && skd.lastPlayed("M|Autre") == nil, "spark : la séance garde ses idées")
skd.sessions[0].sparks = (1...5).map { "Idée en vrac|Idée \($0)" }
check((0..<30).allSatisfy { _ in skd.sparks().filter { $0.kind == "Idée en vrac" }.map(\.text).contains("Idée 6") }, "spark : une idée jamais jouée passe devant")
skd.live = skl
let skr = try! JSONDecoder().decode(AZAData.self, from: JSONEncoder().encode(skd))
check(skr.live?.sparks == skl.sparks && skr.live?.character == ["Sale"] && skr.sessions[0].sparks.count == 5, "spark : enregistré et relu")
let skOld = try! JSONDecoder().decode(LiveSession.self, from: Data("{\"startedAt\":\"2026-12-01 20:00:00\"}".utf8))
check(skOld.sparks.isEmpty && skOld.character.isEmpty, "spark : ancien fichier relu")
check(skd.sparks().first { $0.kind == "Stratégie AZA" }?.setup == .oblique, "spark : stratégie jouable")

// Spark : le matériel jamais joué, pris dans le catalogue
var skg = AZAData()
func gi(_ id: Int, _ t: String, _ n: String) -> GearItem { GearItem(id: id, type: t, name: n) }
skg.catalogue = [gi(1, "machine", "Usée"), gi(2, "machine", "Neuve"), gi(3, "machine", "Éteinte"), gi(4, "machine", "Carte son"), gi(5, "effet", "Pédale")]
skg.catalogue[2].active = false; skg.catalogue[3].noDraw = true
skg.sessions = (1...4).map { var s = Session(id: $0, date: "2026-12-0\($0)"); s.machines = ["usée"]; return s }
let skgS = (0..<20).flatMap { _ in skg.sparks() }
check(Set(skgS.filter { $0.setup == .machine }.map(\.text)) == ["Neuve"] && Set(skgS.filter { $0.setup == .effect }.map(\.text)) == ["Pédale"],
      "spark : matériel jamais joué proposé ; ni inactif, ni hors tirage, ni déjà courant")
check(skgS.first { $0.setup == .machine }?.sub == "Jamais utilisée dans tes 4 sessions", "spark : dit « jamais utilisée »")
skg.sessions += (5...8).map { Session(id: $0, date: "2026-12-0\($0)") }; skg.sessions[4].machines = ["Neuve"]
check((0..<20).flatMap { _ in skg.sparks() }.filter { $0.setup == .machine }.allSatisfy { $0.sub == "Utilisée dans 1 session sur 8" }, "spark : matériel peu joué toujours proposé")
check(Recap.defaultURL == "http://localhost:11434", "récap : Ollama du Mac par défaut")
if case .failure(let e) = Recap.parse(Data("{\"error\":\"Unauthorized\"}".utf8), status: 401) { check(e.message.contains("ollama signin"), "récap : compte à connecter") } else { check(false, "récap : 401") }
if case .failure(let e) = Recap.parse(Data("{\"error\":\"model not found\"}".utf8), status: 404) { check(e.message.contains("ollama pull"), "récap : modèle absent") } else { check(false, "récap : 404") }

// Vue projet
var pj = AZAData()
pj.projects = [Project(id: 1, title: "Zone"), Project(id: 2, title: "Alpha"), Project(id: 3, title: "Beta"), Project(id: 4, title: "Écho")]
pj.projects[1].status = "sorti"; pj.projects[2].status = "pause"; pj.projects[3].status = "inconnu"
check(pj.projectsByStatus.map(\.id) == [4, 1, 3, 2], "projet : en cours, en pause, puis sortis")
for (id, date, min, note, link, proj) in [(1, "2026-11-10", 30, 4, nil, 1), (2, "2027-01-05", 45, nil, 1, 1), (3, "2027-01-20", nil, 5, nil, 1), (4, "2027-01-21", 60, 1, 2, 2), (5, "2026-12-01", 99, 0, nil, nil)]
    as [(Int, String, Int?, Int?, Int?, Int?)] {
    var s = Session(id: id, date: date); s.durationMin = min; s.rating = note; s.linkedSession = link; s.projectId = proj; pj.sessions.append(s)
}
pj.sessions[2].toRework = true
let ps = pj.summary(project: 1)
check(ps.sessions.map(\.id) == [3, 2, 1] && ps.minutes == 75 && ps.rating == 4.5 && ps.rework == 1 && ps.release == 0
      && ps.first == "2026-11-10" && ps.last == "2027-01-20", "projet : bilan des séances")
check(ps.monthly.map(\.month) == ["2026-11", "2026-12", "2027-01"] && ps.monthly.map(\.minutes) == [30, 0, 45], "projet : mois vide compris, passage d'année")
check(ps.pieces.map { $0.map(\.id) } == [[1, 2]] && pj.summary(project: 2).pieces.isEmpty, "projet : morceaux, sans les séances d'un autre projet")
check(ps.resumable == nil, "projet : rien à reprendre sans matériel")
var pjR = pj; pjR.sessions[0].machines = ["NTS-1"]
check(pjR.summary(project: 1).resumable?.id == 1, "projet : reprend la dernière séance avec du matériel")
let pe = pj.summary(project: 3)
check(pe.sessions.isEmpty && pe.rating == nil && pe.monthly.isEmpty && pe.first == nil, "projet : vide")
let pOld = try! JSONDecoder().decode(Project.self, from: Data(#"{"id":7,"title":"Ancien"}"#.utf8))
let pNew = try! JSONDecoder().decode(Project.self, from: JSONEncoder().encode(pj.projects[1]))
check(pOld.state == .active && pNew.state == .released, "projet : statut enregistré, ancien fichier relu")

// Contrainte du jour
var cj = Seed.initial()
let cj0 = Clock.stampDate("2026-12-22 21:00:00")!
func cjAt(_ s: String) -> String? { cj.dailyOblique(Clock.stampDate(s)!) }
check(cjAt("2026-12-22 05:00:00") == cjAt("2026-12-22 23:59:00") && cjAt("2026-12-22 21:00:00") == cjAt("2026-12-23 04:59:00")
      && cjAt("2026-12-23 04:59:00") != cjAt("2026-12-23 05:00:00"), "contrainte : fixe de 5 h à 5 h, minuit compris")
let cjYear = (0..<365).map { cj.dailyOblique(Calendar.current.date(byAdding: .day, value: $0, to: cj0)!)! }
check(zip(cjYear, cjYear.dropFirst()).allSatisfy { $0 != $1 } && Set(cjYear).count > 80, "contrainte : jamais deux jours de suite, \(Set(cjYear).count) cartes en un an")
let cjT = cj.dailyOblique(cj0)!
var cjR = cj; cjR.obliques.reverse()
check(cjR.dailyOblique(cj0) == cjT, "contrainte : ne dépend pas de l'ordre du deck")
check(cjT == "Fais durer la fin deux fois plus longtemps que prévu.", "contrainte : même carte à chaque lancement")
var cjE = cj; cjE.obliques.indices.forEach { cjE.obliques[$0].active = false }
check(cjE.dailyOblique(cj0) == nil, "contrainte : aucune carte active")
cjE.obliques[3].active = true
check(cjE.dailyOblique(cj0) == cjE.obliques[3].text, "contrainte : une seule carte active")
var cjS = Session(id: 4, date: "2026-12-23"); cjS.oblique = cjT; cj.sessions = [cjS]
check(cj.session(ofConstraint: cjT, now: Clock.stampDate("2026-12-23 01:00:00")!)?.id == 4 && cj.session(ofConstraint: cjT, now: cj0) == nil
      && cj.session(ofConstraint: "autre", now: Clock.stampDate("2026-12-23 01:00:00")!) == nil, "contrainte : séance du jour, après minuit aussi")
check(cj.draw().oblique == cj.dailyOblique(), "contrainte : le tirage de Ce soir la reprend")

// Séance ratée
var ra = AZAData()
for i in 1...8 {
    var s = Session(id: i, date: "2026-12-0\(i)"); s.machines = ["NTS-1"]; s.durationMin = 10; s.rating = 4; s.projectId = 1
    if i > 3 { s.failed = true; s.rating = 1; s.failReasons = i % 2 == 0 ? ["Fatigue"] : ["Fatigue", "Interrompue"]; s.releasePotential = true }
    ra.sessions.append(s)
}
ra.projects = [Project(id: 1, title: "P")]
let raSt = ra.stats(today: Clock.day("2026-12-08")!)!
check(raSt.failed.map(\.id) == [8, 7, 6, 5, 4] && raSt.failReasons.map(\.0) == ["Fatigue", "Interrompue"] && raSt.failReasons.map(\.1) == [5, 2], "ratée : raisons comptées")
check(raSt.failGear.count == 1 && raSt.failGear[0].failed == 5 && raSt.failGear[0].total == 8, "ratée : matériel, sur toutes ses séances")
check(raSt.totalMinutes == 80 && raSt.streak == 8 && raSt.total == 8, "ratée : compte dans le temps et la série")
check(raSt.ratingDist[0].1 == 0 && raSt.ratingDist[3].1 == 3 && raSt.monthlyRating.isEmpty && raSt.best?.failed == false, "ratée : hors des notes")
let raP = ra.summary(project: 1)
check(raP.failed == 5 && raP.rating == 4 && raP.minutes == 80 && raP.resumable?.id == 3, "ratée : bilan du projet, reprise de la dernière réussie")
check(ra.resumeCandidates().isEmpty, "ratée : pas proposée à la reprise")
var raW = ra; raW.sessions[7].toRework = true
check(raW.resumeCandidates().map(\.id) == [8], "ratée : proposée si elle est aussi à retravailler")
raW.sessions[7].failed = false
check(raW.stats()!.failGear.isEmpty && raW.stats()!.failed.count == 4, "ratée : pas de tendance sous 5, raisons ignorées une fois décochée")
let raJ = try JSONDecoder().decode(AZAData.self, from: JSONEncoder().encode(ra))
let raO = try JSONDecoder().decode(Session.self, from: Data(#"{"id": 3, "date": "2026-12-01"}"#.utf8))
check(raJ == ra && !raO.failed && raO.failReasons.isEmpty, "ratée : JSON, et fichier d'avant la 1.25")
check(ra.csv().contains("fail_reasons\r\n") && ra.csv().contains("1,\"Fatigue, Interrompue\"\r\n") && ra.sessions[4].failText == "Séance ratée : fatigue, interrompue", "ratée : exports")

// Tap tempo
func tapped(_ ts: [Double]) -> TapTempo { var t = TapTempo(); ts.forEach { t.tap(at: $0) }; return t }
func beats(_ bpm: Double, _ n: Int, from: Double = 100) -> [Double] { (0..<n).map { from + Double($0) * 60 / bpm } }
check([40.0, 92, 120, 174, 240].allSatisfy { tapped(beats($0, 8)).bpm == Int($0) }, "tap : tempo exact de 40 à 240")
check(tapped(beats(120, 3)).bpm == nil && tapped(beats(120, 4)).bpm == 120, "tap : rien avant 4 frappes")
let tapHand = zip(beats(100, 12), [0.02, -0.015, 0.01, -0.02, 0.018, 0, -0.01, 0.02, -0.02, 0.012, 0.005, -0.018]).map { $0 + $1 }
check(abs(tapped(tapHand).bpm! - 100) <= 1, "tap : une main qui hésite de 20 ms reste à 1 BPM près")
check(tapped(beats(120, 6) + beats(90, 4, from: 110)).bpm == 90, "tap : une pause recommence")
check(tapped(beats(120, 6) + beats(70, 6, from: 102.5 + 60 / 70)).bpm == 70, "tap : changement de tempo sans pause")
var tapSkip = beats(120, 12); tapSkip.remove(at: 5)
check(tapped(tapSkip).bpm == 120, "tap : un temps sauté ne fausse pas la suite")
check(tapped(beats(120, 6).flatMap { [$0, $0 + 0.05] }).bpm == 120, "tap : rebonds ignorés")
check(tapped(beats(130, 40)).taps.count == 16 && tapped([5, 4]).taps == [4], "tap : mémoire bornée, horloge qui recule")
var tapL = LiveSession(); tapL.tempo = "92"
let tapJ = try JSONDecoder().decode(LiveSession.self, from: JSONEncoder().encode(tapL))
var tapS = Session(id: 1, date: "2026-12-01"); tapS.tempo = "128"
check(tapJ.tempo == "92" && AZAData().live(resuming: tapS).tempo == "128", "tap : tempo gardé en direct, repris avec la séance")

// Le disque
var dq = AZAData()
dq.projects = [Project(id: 1, title: "Relais")]
for i in 1...3 { var s = Session(id: i, date: "2026-12-0\(i)"); s.title = i == 2 ? "" : "M\(i)"; dq.sessions.append(s) }
for s in dq.sessions { dq.projects[0].addToDisc(s) }
dq.projects[0].addToDisc(dq.sessions[0])
check(dq.projects[0].tracks.map(\.sessionId) == [1, 2, 3] && dq.title(of: dq.projects[0].tracks[1]) == "2026-12-02", "disque : une séance une seule fois, titre repris")
dq.projects[0].moveTrack(3, by: -1); dq.projects[0].moveTrack(1, by: -1)
check(dq.projects[0].tracks.map(\.id) == [1, 3, 2], "disque : ordre, sans sortir de la liste")
dq.projects[0].addToDisc(file: URL(fileURLWithPath: NSHomeDirectory() + "/Music/Mix final.wav"))
check(dq.projects[0].tracks[3].file == "~/Music/Mix final.wav" && dq.projects[0].tracks[3].title == "Mix final" && dq.projects[0].tracks[3].id == 4, "disque : fichier audio")
func dqTake(_ id: String, star: Bool = false) -> VigieTake? {
    let dir = work.appendingPathComponent("disque-\(id)"); try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    try? Data().write(to: dir.appendingPathComponent("a.wav"))
    let u = dir.appendingPathComponent("a.vigie.json")
    try? Data(#"{"id": "\#(id)", "date": "2026-12-01T20:00:00Z", "files": ["a.wav"], "seconds": 90, "star": \#(star)}"#.utf8).write(to: u)
    return VigieLink.read(u)
}
let dqTakes = [dqTake("a", star: true), dqTake("b", star: true), dqTake("c")].compactMap { $0 }
var dqT = dq.projects[0].tracks[0]
check(dqTakes.count == 3 && dqT.pick(dqTakes)?.id == "b" && dqT.pick([dqTakes[2]])?.id == "c" && dqT.pick([]) == nil, "disque : dernière prise ★, sinon la dernière")
dqT.takeId = "a"
check(dqT.pick(dqTakes)?.id == "a" && dqT.pick(Array(dqTakes.dropFirst()))?.id == "b", "disque : prise choisie, et sa disparition")
check(dqT.audio(takes: dqTakes) { _ in nil }?.id == "disque-1" && dqT.audio(takes: dqTakes) { _ in nil }?.seconds == 90, "disque : son d'une prise")
dqT.file = "~/Music/x.wav"
check(dqT.audio(takes: dqTakes) { _ in 42 }?.seconds == 42 && dqT.audio(takes: dqTakes) { _ in nil } == nil, "disque : le fichier passe avant la prise, et peut manquer")
check(dq.projects[0].discTodo(audio: [1, 2]) == "Reste : 4 à travailler · 2 sans son", "disque : ce qui reste")
var dqP = dq.projects[0]; dqP.tracks.indices.forEach { dqP.tracks[$0].status = "pret" }
check(dqP.discTodo(audio: [1, 2, 3, 4]) == "Tout est prêt" && Project(id: 9, title: "").discTodo(audio: []) == "", "disque : prêt, ou vide")
check(dq.discText(dq.projects[0], seconds: [1: 60, 3: 75]) == "Relais\n\n1. M1 — 1:00\n2. M3 — 1:15\n3. 2026-12-02\n4. Mix final\n\nDurée : 2:15", "disque : liste en texte")
var dqD = dq; dqD.removeSession(2)
check(dqD.projects[0].tracks.count == 4 && dqD.projects[0].tracks[2].sessionId == nil && dqD.projects[0].tracks[2].title == "2026-12-02", "disque : séance supprimée, morceau gardé")
let dqJ = try JSONDecoder().decode(AZAData.self, from: JSONEncoder().encode(dq))
let dqO = try JSONDecoder().decode(Project.self, from: Data(#"{"id": 1, "title": "x"}"#.utf8))
check(dqJ == dq && dqO.tracks.isEmpty, "disque : JSON, et projet d'avant la 1.27")

// Le vinyle
let vr = DiscGroove.rings([60, 180, nil])
check(vr.count == 3 && vr[0].lowerBound == 0 && abs(vr[2].upperBound - 1) < 1e-9 && vr[1].lowerBound == vr[0].upperBound, "vinyle : les morceaux couvrent tout le disque")
check(abs((vr[1].upperBound - vr[1].lowerBound) / vr[0].upperBound - 3) < 1e-9 && vr[2].upperBound > vr[2].lowerBound, "vinyle : largeur selon la durée, bande mince sans son")
check(DiscGroove.rings([]).isEmpty && DiscGroove.rings([nil, nil]).count == 2 && DiscGroove.hit(-0.1, vr) == nil && DiscGroove.hit(1.2, vr) == nil, "vinyle : disque vide, aiguille hors du disque")
let vh = DiscGroove.hit(DiscGroove.position(1, 0.25, vr)!, vr)
check(vh?.index == 1 && abs((vh?.progress ?? 0) - 0.25) < 1e-9, "vinyle : aiguille et position se répondent")
func vWav(_ name: String, _ level: (Int) -> Double) -> URL {
    let n = 48000; var d = Data()
    func u32(_ v: Int) { withUnsafeBytes(of: UInt32(v).littleEndian) { d.append(contentsOf: $0) } }
    func u16(_ v: Int) { withUnsafeBytes(of: UInt16(truncatingIfNeeded: v).littleEndian) { d.append(contentsOf: $0) } }
    d.append(contentsOf: Array("RIFF".utf8)); u32(36 + n * 2); d.append(contentsOf: Array("WAVEfmt ".utf8))
    u32(16); u16(1); u16(1); u32(24000); u32(48000); u16(2); u16(16); d.append(contentsOf: Array("data".utf8)); u32(n * 2)
    for i in 0..<n { u16(Int(level(i) * 20000) * (i % 40 < 20 ? 1 : -1)) }
    let u = work.appendingPathComponent(name); try? d.write(to: u); return u
}
let vShape = Waveform.shape([vWav("v1.wav") { $0 < 24000 ? 0.25 : 1 }], count: 100)
check(vShape.count == 100 && abs(vShape[10] - 0.25) < 0.02 && abs(vShape[90] - 1) < 0.02, "vinyle : la forme suit le son")
check(Waveform.shape([vWav("v2.wav") { _ in 0 }], count: 10) == [Float](repeating: 0, count: 10) && Waveform.shape([work.appendingPathComponent("rien.wav")]).isEmpty, "vinyle : silence plat, fichier absent vide")
var vp = Project(id: 5, title: "V"), vsess: [Session] = []
for (i, n) in [5, 2, 4].enumerated() { var s = Session(id: i + 1, date: "2026-12-0\(3 - i)"); s.projectId = 5; s.rating = n; vsess.append(s) }
check(vp.discCandidates(vsess).map(\.id) == [3, 1] && vp.discCandidates([vsess[1]]).map(\.id) == [2], "vinyle : meilleures séances, sinon toutes")
vp.tracks = [DiscTrack(id: 1)]; vp.tracks[0].status = DiscTrack.State.rough.next.next.rawValue
check(vp.readyTracks == 1 && vp.tracks[0].state.next == .rough, "vinyle : états en boucle")

// Motifs tramés, disque de l'année, tirage carte par carte
let moA = Motif("Veille mécanique")
check(moA == Motif(" VEILLE MÉCANIQUE ") && moA != Motif("Dérive basse"), "motif : stable pour un titre, différent pour un autre")
check(Set((0..<60).map { Motif("titre \($0)").family }).count == Motif.Family.allCases.count, "motif : toutes les familles sortent")
check((0..<60).allSatisfy { n in
    let m = Motif("titre \(n)"), on = (0..<1600).filter { m.dot($0 % 40, $0 / 40, of: 40, 40) }.count
    return on > 80 && on < 1520
}, "motif : ni vide ni plein")
var yd = AZAData(); let ydNow = Clock.day("2026-12-22")!
for (i, x) in ["2026-12-22", "2026-12-22", "2025-12-23", "2025-12-22", "2026-12-23"].enumerated() {
    var s = Session(id: i + 1, date: x); s.durationMin = 10 * (i + 1); s.rating = i; yd.sessions.append(s)
}
let ydDays = yd.yearDays(today: ydNow)
check(ydDays.map(\.day) == ["2025-12-23", "2026-12-22"] && ydDays[0].turn == 0 && ydDays[1].turn < 1, "année : 365 jours, ni avant ni après")
check(ydDays[1].minutes == 30 && ydDays[1].main?.id == 2 && ydDays[1].rating == 1, "année : un jour réunit ses séances")
check(AZAData.yearMonths(today: ydNow).map(\.name) == ["JAN", "FÉV", "MAR", "AVR", "MAI", "JUN", "JUL", "AOÛ", "SEP", "OCT", "NOV", "DÉC"], "année : douze mois")
var dw = AZAData()
for (i, t) in ["machine", "machine", "effet", "effet"].enumerated() { dw.catalogue.append(GearItem(id: i + 1, type: t, name: "G\(i + 1)")) }
let dw1 = dw.draw(), dw2 = dw.redraw(dw1, instrument: true)
check(dw2.treatment?.id == dw1.treatment?.id && dw2.title == dw1.title && dw2.oblique == dw1.oblique && dw2.instrument != nil, "tirage : une seule carte change")
var lb = LiveSession()
check(["120", "92,5", "120 BPM", "", "rapide", "5"].map { t -> Double? in lb.tempo = t; return lb.bpm } == [120, 92.5, 120, nil, nil, nil], "tempo : lu ou ignoré")

print(failures == 0 ? "✓ aza-check : \(passed) vérifications OK" : "✗ aza-check : \(failures) échec(s), \(passed) OK")
exit(failures == 0 ? 0 : 1)
