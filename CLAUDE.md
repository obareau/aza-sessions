# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Projet

Journal de sessions musicales pour l'univers de fiction **AZA** (dystopie personnelle d'Olivier — Dark Ambient / Industriel, Scaër, Bretagne).

Le dépôt contient **deux apps** :

| | Où | État |
|---|---|---|
| **App macOS native** (SwiftUI) | `macos/` | ✅ **L'app vivante depuis le 2026-11-14.** C'est là qu'on travaille. |
| App web Flask + SQLite | racine (`app.py`, blueprints) | ⏸ **Plus déployée.** Roblab est hors service depuis le 2026-11-07 (alimentation). Gardée comme référence de portage et pour l'import de `sessions.db`. |

Sauf demande explicite, **une demande sur « AZA » concerne l'app native**. Le portage
est complet : toutes les fonctions de l'app web existent dans `macos/`.

Version de l'app native : `Store.version` dans `macos/Sources/AZA/Store.swift`
(**1.28.1** au 2026-12-23). La dernière version web était **v3.36.0**.

---

## App native — `macos/`

### Commandes

```bash
bash macos/build_app.sh             # → macos/build/AZA.app (universel, signé ad hoc) ; lance aza-check
bash macos/build_app.sh --install   # copie aussi dans ~/Applications
swift build --package-path macos                                 # build de dev
"$(swift build --package-path macos --show-bin-path)/aza-check"  # auto-test du cœur
```

Construite avec les **seuls Command Line Tools** (pas de Xcode) : voir « Pièges » plus bas.

Avant de remplacer l'app installée, **la quitter proprement** (elle enregistre en
quittant) : `osascript -e 'tell application id "com.robotariis.aza-sessions" to quit'`.

### Structure (Swift Package, macOS 13+)

- `Sources/AZACore` — modèle (`Models.swift`, `Modules.swift`), stockage JSON (`Storage.swift`,
  graines dans `Seed`), logique métier (`Logic.swift`, `Engines.swift`), nom de prise R8,
  exports, fiches imprimables (`Sheets.swift`), patcher (`Patch.swift`), lore, recherche ⌘K
  (`GlobalSearch.swift`), historique (`History.swift`), import `sessions.db` (`SQLiteImport.swift`).
  **La logique va ici**, pas dans les vues : c'est ce que `aza-check` peut tester.
- `Sources/AZA` — l'app SwiftUI. `Store.swift` tient le document, `Prefs.swift` les réglages.
- `Sources/aza-check` — auto-test en ligne de commande (`check(cond, "libellé")`), lancé par
  `build_app.sh`. **Toute logique nouvelle y ajoute ses vérifications.** `--demo <fichier>` écrit
  un jeu de démo, `--sheets <dossier>` des fiches HTML d'exemple.

### Données

- Un seul fichier JSON : `~/Documents/AZA Sessions/aza-sessions.json` par défaut. Chez Olivier,
  il est dans **iCloud Drive** : `~/Library/Mobile Documents/com~apple~CloudDocs/AZA Sessions/`
  (chemin dans la préférence `dataFile`). Médias du journal dans `journal-media/` à côté.
- ⛔ **On reste en JSON, pas de migration SQLite** (décidé le 2026-12-06). Le fichier fait
  quelques dizaines de Ko. Une base SQLite et ses fichiers `-wal`/`-shm` se corrompent dans
  iCloud Drive. La synchro (empreinte du fichier unique, copies `conflit-…`), l'annuler par états
  complets et l'historique par sauvegardes reposent tous sur ce fichier unique.
- Décodage **tolérant** : chaque champ a une valeur par défaut (`c.v(.cle, défaut)`). Un champ
  nouveau s'ajoute avec un défaut dans `init(from:)`, jamais en `decode` strict, sinon les
  fichiers existants deviennent illisibles.
- Les **graines** (`Seed`) ne servent qu'à un fichier neuf. Pour apporter des données nouvelles
  à un fichier existant, passer par un geste explicite et confirmé (ex. « Compléter le deck AZA »
  dans Stratégies obliques), jamais par une écriture automatique à l'ouverture.

### Store — règles qui ont déjà coûté

- **N'écrire que si `dirty`.** Les affectations de `data` dans `init()` passent par le `didSet`
  et marquaient tout « à enregistrer » : remettre `dirty = false` en fin d'init. Sinon le
  fichier était réécrit à l'ouverture, ce qui peut écraser le travail d'un autre Mac.
- Un rechargement externe (autre Mac) passe par `applyingExternal`, l'annuler par `applyingUndo`.
- **Une fiche se retrouve par son identifiant, jamais par sa position.** L'éditeur de fiche
  relisait le catalogue par index. Après une suppression, il retombait sur la fiche voisine et
  renommait les séances de la fiche supprimée à son nom (corrigé en 1.12.1). Le renommage
  passe maintenant par `Store.beginGearEdit` / `commitGearRename(id)` et `AZAData.renameGear`.
- Un renommage de fiche est répercuté dans les séances **à la validation** (Entrée, changement
  de fiche, fermeture de l'app), **pas à chaque frappe**. Sinon un nom intermédiaire
  (« NTS-1 (effets) » qui passe par « NTS-1 ») pourrait fondre les séances de deux fiches.
- Un matériel tapé librement dans une séance **crée sa fiche** au catalogue
  (`AZAData.adoptGear`). Le bouton « Noms des séances » du catalogue rattrape les noms orphelins.

### Pièges SwiftUI sans Xcode

- **Pas de `@State`** : la macro n'existe pas sans Xcode. L'état local passe par **`@Local`**
  (`Sources/AZA/Local.swift`).
- **Ne jamais lire un `@EnvironmentObject` dans un modificateur de style.** Les annotations
  Swift Charts et `ImageRenderer` n'en héritent pas, et l'app plante (crash 1.5.0 sur
  Statistiques). Passer par `@Environment(\.azaStyle)`.
- La scène `MenuBarExtra` et un gros `.commands { … }` en place font **déborder la pile au
  lancement** (type de `AZAApp.body` trop profond, plantage dans le démangleur Swift). Le menu
  reste dans `AZACommands` + vues `AZAMenu*`, la barre de menus en `NSStatusItem` (`MenuBar.swift`).
- Toujours `.azaRoot()` **avant** les `.environmentObject(...)`.
- Pas d'`onKeyPress` (macOS 13) : la palette ⌘K passe par un moniteur clavier AppKit.

### Vérifier à l'écran sans toucher aux données d'Olivier

L'app sait photographier sa propre fenêtre, sans autorisation d'enregistrement d'écran :

```bash
BIN=$(swift build --package-path macos --show-bin-path)
"$BIN/aza-check" --demo /tmp/aza-demo/aza-demo.json
macos/build/AZA.app/Contents/MacOS/AZA -snapshotDir /tmp/aza-shots -dataFile /tmp/aza-demo/aza-demo.json -theme machine
```

Les arguments `-dataFile`, `-theme`… passent par le domaine d'arguments : rien n'est écrit dans
les préférences. Les captures du README (`macos/docs/screenshots/`) sont produites ainsi.

### Version et build

- **Deux endroits à bumper ensemble** : `Store.version` (`Sources/AZA/Store.swift`) et
  `VERSION` dans `macos/build_app.sh`.
- Le **numéro de build** est calculé par `build_app.sh` : nombre de commits du dépôt
  (`CFBundleVersion`), plus le commit court (`AZABuildCommit`, suffixé `+modifs` si l'arbre
  n'est pas propre). Il s'affiche sous le titre, en bas du menu latéral, et dans À propos.
  → **Commiter avant de construire** la version qu'on installe, pour qu'elle porte un commit propre.
- Les nouveautés vont dans le tableau **« Nouveautés »** du `README.md` racine (une ligne par
  version). `CHANGELOG.md` et `app.py` sont ceux de l'app web : on n'y touche plus.

### Règles avant tout commit (app native)

1. Bumper `Store.version` **et** `VERSION` de `build_app.sh`.
2. Ajouter la ligne de la version au tableau « Nouveautés » du `README.md`.
3. `aza-check` passe (le build le lance de toute façon).
4. Ne jamais commiter de données (`*.json` d'usager, `sessions.db`, `journal-media/`).
5. Message `feat(macos): …` / `fix(macos): … (vX.Y.Z)`.

Releases GitHub `macos-vX.Y.Z` (dmg + zip + `SHA256SUMS.txt`), faites à la main ; la dernière
publiée est **macos-v1.28.1**.

### Points connus

- Récap IA : par défaut l'Ollama du Mac (`Recap.defaultURL`, `http://localhost:11434`, depuis
  1.22.1) et `qwen3.5:cloud`, un modèle cloud qui demande `ollama signin`. Les échecs du récap sont
  toujours affichés, avec quoi faire (leçon du recap web resté mort en silence).

---

## Décisions arrêtées (valent pour les deux apps)

### Nom de prise Zoom R8

`AZAData.takeName(for:)` (natif) / `CatalogueEngine.take_name()` (web) fabrique le nom depuis
les codes du catalogue : `MFRMG5_1` pour MicroFreak + MS-50G, première prise du jour.

⚠️ **Contraintes de la machine, vérifiées au manuel (p. 94)** : un nom de **projet** fait
**8 caractères au plus** et n'accepte que **A-Z, 0-9 et `_`**. Le tiret est refusé. (Les noms
de **fichier** audio tolèrent 219 caractères et le tiret ; ce n'est pas ce qu'AZA nomme.)
Au-delà de 8, **c'est le préfixe qu'on rogne, jamais le rang** : deux prises du même
après-midi au même nom seraient pires qu'un nom tronqué.

✅ **Compteur quotidien, et la collision inter-jours est ACCEPTÉE** (décidé le 2026-09-27). La
carte SD est vidée régulièrement sur un PC, donc deux journées ne coexistent jamais dessus.
⛔ **Ne pas « corriger » ce point** : compter les usages d'une chaîne (`MFMG5_7`) ajoute un
chiffre sans service rendu, et inscrire la date (`MF0927_1`) mange l'espace des codes.

✅ **Codes de 3 lettres** (décidé le 2026-09-29) : « MFR » se relit six mois plus tard, « MF »
se devine. Le R8 laisse 6 caractères aux codes (8 moins `_1`) : deux codes de 3 tiennent
exactement. La proposition de codes ne touche pas aux codes déjà posés.

### Lore — Obsidian est la référence, AZA lit

✅ **Aucune entité de lore n'est stockée dans AZA** (décidé le 2026-09-27). Lieux, factions,
entités, personnages et chronologie vivent dans le vault Obsidian
(`~/robotariis/PUBLICATIONS-QUARTZ/Lore/` par défaut, `LoreReader.defaultRoot`) et sont **lus**.
Rien n'est copié dans le JSON.

⛔ Pas de tables ni de CRUD de lore, pas d'import « pour aller plus vite » : deux copies
divergent dès la première correction faite d'un seul côté, et c'est le vault qui a raison.

⚠️ La barre verticale d'un wikilink est aussi le séparateur de cellule Markdown :
`[[cgu|C.G.U.]]` dans un tableau se résout **avant** le découpage des cellules.

### Prises audio — saisie manuelle, pas de scan

⛔ **Pas de scan de dossier, d'import de carte SD ni d'upload de fichier audio.** Olivier saisit
ses noms de prise **à la main** (« je les rentre à la main », 2026-09-28). Une version qui
dépouillait un dossier a été livrée puis retirée le jour même (web v3.28.0 → v3.29.0). L'écran
Prises ne fait que **relire les noms saisis** et signaler ceux qui reviennent. Le générateur de
nom *propose*, la frappe inscrit.

✅ **Exception choisie par Olivier le 2026-12-13 : les prises Vigie** (`AZACore/Vigie.swift`,
`AZA/VigieViews.swift`). AZA **lit** les fiches `<stem>.vigie.json` que Vigie pose à côté de
ses WAV, seulement sous `<dossier Vigie>/<nom de la séance>/`, pour les **afficher** dans la
fiche de séance. Rien n'est importé, copié ni saisi à la place d'Olivier : `audioFile` reste
tapé ou proposé par le générateur. AZA n'écrit jamais dans le dossier de Vigie, et Vigie
n'écrit jamais dans le JSON d'AZA (il le lit pour son menu AZA). Correspondance : `aza` =
id de séance dans la fiche, sinon même nom (`VigieLink.clean`, copie de `Naming.clean` de
Vigie : les garder identiques) et même jour. Le bouton « Reprendre les repères dans
Timestamps » (1.16.0) n'écrit dans `timestamps` que sur clic, en ajoutant des lignes
`Vigie HH:MM:SS : …` : c'est un geste d'Olivier, pas une saisie automatique.
Les comptes rendus de jam (1.17.0) suivent la même règle : Vigie écrit
`<Session>_<jour>_compte-rendu.md` à côté des prises ; AZA le **lit** (`VigieLink.reports`)
pour l'ouvrir, et le **recopie dans le vault** (dossier d'Olivier, pas celui de Vigie) quand une
séance y est écrite, intégré à la note par `![[…_vigie]]`.
Les jams sans séance (1.18.0, `VigieLink.orphanJams`, `AZA/VigieJamsView.swift`) sont listées
au-dessus des séances. « Créer » remplit jour, durée, nom de prise et repères **sur clic** :
c'est la seule fois où AZA remplit `audioFile` depuis Vigie. Ne rien créer tout seul, ne pas
deviner le reste. Essai : `-vigieFolder <dossier>` remplace tous les dossiers de Vigie.
Plusieurs disques (1.28.1, Vigie 1.9) : `VigieLink.baseFolders()` rend `baseFolder`, `~/Music/Vigie` puis
`folders` des réglages de Vigie. Toute lecture prend `bases: [URL]`, jamais le seul `baseFolder`. Un dossier
absent est sauté ; une prise en double (même `id`) garde la copie la plus complète, puis la fiche la plus
récente. Essai à plusieurs dossiers : `CFFIXED_USER_HOME=<dossier de démo>`, avec un
`Library/Application Support/Vigie/settings.json` dedans.
Depuis 1.20.0, `Session.vigieJams` retient les jams d'une séance (clés `jour|nom`, voir
`VigieLink.key`) : « Rattacher » n'ajoute que ce lien, jamais `audioFile` ni un autre champ. Le
jour d'une prise est celui où sa **jam a commencé** (`jamDays` : suite à moins d'une heure), pas
celui du dossier Vigie. Matériel : nom complet d'une fiche active dans un nom de piste, sinon rien.

**Suivi du morceau** (1.21.0, `Thread.swift`, `ThreadView`) : la chaîne se déduit de `linkedSession`,
rien d'autre n'est stocké. Supprimer une séance passe par `AZAData.removeSession`, qui relie ses
suites à la séance qu'elle reprenait. Écoute = prises ★, sinon la dernière prise.

**Spark ↔ séance** (1.22.0, `SparkLink.swift`) : `Session.sparks` et `LiveSession.sparks` gardent des
`Spark.id` (« type|texte »), pas un numéro de fiche : modifier le texte d'une idée la rend « jamais
jouée ». `Spark.setup` dit ce que l'idée préremplit ; ajouter une idée n'efface ni matériel ni notes.

**Vue projet** (1.23.0, `ProjectSummary.swift`, `ProjectView.swift`) : tout est calculé depuis les
séances du projet ; seul `Project.status` est stocké (`""` en cours, `pause`, `sorti` ; une valeur
inconnue vaut en cours). Les morceaux sont les chaînes de `thread(of:)` limitées au projet.

**Contrainte du jour** (1.24.0, `DailyOblique.swift`) : calculée depuis la date et les cartes
actives, jamais stockée, donc identique sur tous les Mac. Ne pas toucher à `score` : la carte du
jour changerait. La journée va de 5 h à 5 h. Les nouvelles séances et Ce soir prennent
`dailyOblique()` ; `randomOblique()` reste pour les dés, Spark et le Journal.

**Séance ratée** (1.25.0) : `Session.failed` et `failReasons` (`Vocab.failReasons`). Compte dans le
temps joué, la série et l'énergie ; exclue des notes, de la meilleure séance et des reprises (sauf si elle est
aussi « à retravailler »). Les raisons survivent à un décochage : toujours tester `failed` avant de les
lire. Le matériel des ratées n'apparaît qu'à partir de `Stats.minPoints` ratées.

**Tap tempo** (1.26.0, `TapTempo.swift`, `TapButton`) : frappé à la main, clic ou ⌘T ; jamais par
horloge MIDI (refusé). L'heure vient de l'événement (`NSEvent.timestamp`). Un seul `TapButton` par
écran, à cause du raccourci. `LiveSession.tempo` passe à la séance créée.

**Des objets dessinés** (1.28.0) : le vinyle est la référence de style (crème et noir de `Vinyl`, accent
du thème, trame Bayer 4×4, Menlo). `Motif` tire un dessin tramé d'un texte, stable d'un lancement à
l'autre (FNV, jamais `hashValue`) et jamais enregistré ; `MotifView` le dessine : pochettes de séances
(`SessionCover`, `SessionBanner`), cartes de « Ce soir » (`DrawCard`), Spark. `TapeDeck` est l'en-tête de
« En cours », `YearDiscView` celui des statistiques. ⚠️ AZA ne capte pas le son : pas de « REC » ni
d'« Enregistrer » sur le magnétophone. Les formulaires de saisie restent des formulaires.

**Le disque** (1.27.0, `Disc.swift`, `DiscView`) : `Project.tracks`, dans l'ordre. Un morceau joue son
`file` s'il en a un, sinon la prise `takeId`, sinon la dernière prise ★, sinon la dernière. AZA ne
copie aucun fichier audio. Supprimer une séance garde le morceau (`removeSession`).
Écran à part (`Pane.disc`), choix du projet par `nav.disc`. `DiscGroove` (testé) place les anneaux et
l'aiguille ; `Waveform.shape` lit de courts extraits, jamais le fichier entier. Dans `VinylView`, les
sillons sont `Equatable` et tournent sans être redessinés : ne rien y faire dépendre de `progress`.

⚠️ **Ouvrir le son hors du fil principal** (`VigiePlayer.start`) : `prepareToPlay` ne revient jamais si
l'interface audio du Mac est bloquée (vu le 2026-12-22 avec une Audient iD4). Essais sur une autre
sortie : `-audioDevice BuiltInSpeakerDevice`.

⚠️ **Hauteurs dans un `Form`** : une vue étirable (`TextEditor`, forme sans hauteur) prend celle des
autres lignes, qui se tassent ou se chevauchent. Texte long : `MultiLine`, dont la hauteur vient d'un
texte caché. Autres lignes : `.fixedSize(horizontal: false, vertical: true)`. Une liste qui grandit
(le disque) va dans un seul `VStack`. Grilles de puces (`FlowToggles`) : leur propre `Section`,
`columns: 3`.

### Fonctions retirées ou refusées — ne pas reproposer

- ⛔ **Dictée vocale / Whisper** : retirée en web v3.25.0 (« ça n'a jamais marché whisper dans
  aza »). Leçon : **« le service répond » ne veut pas dire « la fonctionnalité marche »** ;
  vérifier par le chemin que l'usager emprunte.
- ⛔ **Capture MIDI** (enregistrer en `.mid`) et **tempo automatique par horloge MIDI** :
  « capture midi et tempo auto je m'en fous » (2026-11-17). Le SysEx (envoi de banques DX7)
  reste utile, rien à voir.
- ⛔ **Migration SQLite** de l'app native : voir « Données ».

### Avant de jouer / après avoir joué

| Écran (natif) | Quand | Quoi |
|---|---|---|
| **Ce soir** | **avant** | **Reprendre** une séance marquée (1.19), ou tirage : instrument + traitement + oblique + titre + nom de prise |
| **Feuille d'atelier** (impression) | **pendant** | feuille **vierge**, potards en jauges à noircir au stylo |
| **Fiche de rappel** (impression) | **après** | la chaîne et les façades **relevées**, pour rejouer |

ℹ️ `GearItem.noDraw` écarte une fiche du **tirage** sans la désactiver : une carte son ou un
contrôleur reste cochable en séance. Ne pas remplacer ça par une heuristique sur les noms ou
les types : le catalogue range tout en `machine`, et c'est le geste de l'usager qui tranche.

ℹ️ **Reprendre** (`AZACore/Resume.swift`, `AZA/ResumeView.swift`) ne propose que ce qu'Olivier a
marqué : `toRework`, `releasePotential` ou une prise ★ de Vigie rattachée à la séance. Une séance
qui a déjà une suite (`linkedSession` d'une autre) n'est plus proposée. `LiveSession.linkedSession`
porte le lien jusqu'à la fin de la séance en cours ; rien n'est décoché sur l'originale.

⚠️ **« Pas relevé » n'est pas « à zéro »** (façades) : une commande absente d'un relevé n'a pas
été lue ; un `0` stocké est un vrai réglage. Ne pas mettre de valeur par défaut.

⚠️ Le constat de fond (2026-09-29) : beaucoup de modules pour très peu de séances. Avant
d'ajouter une fonctionnalité, se demander si elle produit quelque chose **dès la première
séance** ou si elle suppose un historique qui n'existe pas.

---

## App web Flask (historique)

Plus déployée : Roblab, le serveur de `sessions.lan` / `sessions.robotariis.com`, est hors
service. **Ne pas proposer de déploiement ni de `ssh roblab`.** On la garde pour lire comment
une fonction marchait avant son portage, et parce que l'app native importe `sessions.db`
(Fichier › Importer une base sessions.db…, en lecture seule).

```bash
python app.py                  # local, port auto-détecté à partir de 5001
.venv/bin/pytest tests/ -v     # tests
.venv/bin/ruff check .         # linter (ruff.toml)
```

- `app.py` enregistre 20 blueprints, chacun en `<module>/{__init__,api,engine}.py`
  (`XxxEngine(db_path)` porte le SQL, `_engine()` dans `api.py`). `wsgi.py` = entrée Gunicorn.
- `core/init_db.py` crée les 19 tables et migre par `ALTER TABLE … ADD COLUMN` dans un `try/except`.
- Version dans `VERSION` d'`app.py`, historique dans `CHANGELOG.md`.
- Pièges notés à l'époque : un `<script>` dans `{% block title %}` ne tourne jamais ; Jinja relit
  les templates à chaque requête alors que Gunicorn garde le Python chargé (un `url_for` vers une
  route pas encore chargée donnait une 500).

---

## Contexte AZA

Univers de fiction dystopique personnel. Une séance peut correspondre à un élément du lore
(scène, lieu, ambiance de la B.O.) ; le champ `lore_link` pointe vers le vault Obsidian. Les
stratégies obliques AZA s'inspirent des Oblique Strategies de Brian Eno, mais **les textes sont
propres à AZA** : ne pas recopier les cartes d'Eno. Style musical : Dark Ambient / Industriel,
dans la tradition PanSonic, Vromb, Synapscape, Hands Productions, Ant-Zen.

Vocabulaire du lore : « pilier » est banni, dire « point d'appui » ou « socle ».

## Session de travail — convention d'écosystème

**En ouvrant ce projet**, lire `ROADMAP.md` : il porte ce qui reste à faire et, sous
« Demandes externes (Argus) », ce que d'autres projets attendent d'ici.

ℹ️ Le `ROADMAP.md` a été réécrit pour l'app native le 2026-12-22 : à éprouver, à corriger, idées
ouvertes, écarté. Ce qui est livré n'y va pas, mais dans le tableau « Nouveautés » du README.

**Avant de finir**, le mettre à jour dans le même commit que le code :

- cocher `- [x]` ce qui est fait, y compris dans le bloc des demandes externes ;
- ajouter ce qui a été découvert en chemin, même mal formulé : une ligne imprécise vaut
  mieux qu'un savoir perdu ;
- retirer ou requalifier ce qui n'a plus de sens.

⚠️ Le bloc entre `<!-- argus:begin -->` et `<!-- argus:end -->` du ROADMAP appartient à Argus,
qui le régénère depuis sa base. On y coche des cases, on n'y écrit pas à la main.
