# Journal de Sessions AZA

> Application de documentation et de performance musicale pour le projet **AZA** —
> univers de fiction dystopique dont les sessions de création constituent la bande originale.

**App macOS** · [Télécharger](https://github.com/obareau/aza-sessions/releases/latest) · [Code de l'app](macos/) · [App web (historique)](#application-web-flask--historique)

![AZA — le Journal](macos/docs/screenshots/journal.png)

---

## App native macOS

Le journal tourne désormais en **app native macOS (SwiftUI)**, sans serveur : toutes les données
tiennent dans **un seul fichier JSON** (`~/Documents/AZA Sessions/aza-sessions.json`), sauvegardé à
chaque modification, avec 5 copies datées. Toutes les fonctions de l'app web Flask ont été portées.

### Installer

1. Télécharger **`AZA-macos-vX.Y.Z.dmg`** depuis les [releases](https://github.com/obareau/aza-sessions/releases/latest)
   et glisser AZA dans Applications.
2. Au premier lancement : **clic droit → Ouvrir** (app signée ad-hoc, non notariée).

macOS 13 Ventura ou plus récent · binaire universel (Apple Silicon et Intel).
Pour reprendre une base de l'app web : **Fichier › Importer une base sessions.db…**

### iCloud Drive : synchro et sauvegarde (nouveau en 1.9)

Dans **Réglages › Données › iCloud Drive** :
- **Synchroniser avec iCloud Drive** : le JSON, les photos et sons du journal et les sauvegardes passent dans
  `iCloud Drive/AZA Sessions`, et tous tes Mac travaillent sur les mêmes données. AZA recharge ce qu'un autre
  Mac a écrit, ne réécrit jamais un fichier qu'elle n'a pas modifié, et en cas de collision garde les deux
  versions (`backups/conflit-…`).
- **Sauvegarde quotidienne dans iCloud Drive** : même sans synchro, une copie datée du JSON par jour
  (30 gardées) et les médias du journal partent dans `iCloud Drive/AZA Sessions — Sauvegardes`. Une sauvegarde
  hors du Mac, sans rien payer de plus que ton iCloud.

Pas de CloudKit : il faudrait un compte développeur Apple. AZA s'appuie sur iCloud Drive, que macOS synchronise
lui-même ; un fichier déchargé par « Optimiser le stockage » est retéléchargé avant d'être lu.

### Prises Vigie (nouveau en 1.15)

[Vigie](https://github.com/obareau/vigie) est le carnet de jam multipiste : il enregistre ce que tu
joues sur ton interface audio, piste par piste. Les deux apps se répondent par le **nom de prise** :

1. Dans Vigie, le menu **AZA** à côté du nom de session liste les séances des 7 derniers jours ;
   en choisir une prend son nom de prise (`MFRSBX_1`) comme nom de session, et chaque prise
   retient le numéro de la séance.
2. Dans AZA, la fiche de la séance affiche **Prises Vigie** : heure, durée, pistes, repères,
   favori et note de chaque prise. ▶ les écoute toutes pistes ensemble, **Finder** les montre.
3. **Reprendre les repères dans Timestamps** ajoute une ligne par prise à repères
   (`Vigie 19:19:57 : ◆1 0:03 · ◆2 0:07 — note`), comptés depuis le début de la prise. Ce que tu
   as tapé n'est jamais modifié, et une prise déjà reprise ne l'est pas deux fois.

![Prises Vigie dans la fiche de séance](macos/docs/screenshots/vigie.png)

4. **Compte rendu de jam** (1.17) : Vigie tient à jour une page Markdown par session et par jour
   (résumé, favoris à reprendre, chaque prise avec repères, crêtes et saturations, et tes « Notes de
   jam »). Le bouton **Compte rendu** de la fiche l'ouvre, et écrire la séance dans le vault Obsidian
   la recopie à côté de la note de séance, intégrée sous « Compte rendu de jam (Vigie) ».

5. **Jouer d'abord, noter ensuite** (1.18) : une jam enregistrée sans séance apparaît au-dessus de
   la liste des séances, sous **Jams Vigie sans séance**. **Créer** ouvre une séance avec le jour, la
   durée (coupures de plus d'une heure non comptées), le nom de prise, les repères et, depuis la
   1.20, le matériel dont une piste porte le nom (« MicroFreak lead » coche MicroFreak). ✕ masque
   un essai sans rien supprimer ; le menu des filtres le réaffiche.
6. **Rattacher** (1.20) : si la séance existe déjà sous un autre nom, **↳ Rattacher à…** (ou 🔗 pour
   en choisir une autre) lui relie la jam sans changer ce qui est saisi. **Détacher**, dans la fiche,
   défait le lien. Une jam qui passe minuit compte pour le soir où elle a commencé.

Chaque app lit l'autre et n'écrit que chez elle : Vigie ne touche jamais au JSON d'AZA, AZA ne
touche jamais aux dossiers de Vigie. La section n'apparaît que si Vigie sert sur ce Mac.

Vigie 1.9 peut enregistrer sur plusieurs disques : AZA lit son dossier de travail, `~/Music/Vigie` et tous
les dossiers qu'elle a retenus. Les prises d'un disque débranché reviennent quand on le rebranche (↻
dans la fiche pour relire).

### Recherche globale ⌘K (nouveau en 1.11)

Une seule saisie pour tout AZA : séances (titre, matériel, notes, récap…), journal, catalogue, patches,
projets, presets, relevés de façade, lore, influences, stratégies, morceaux, inspirations, samples, MiRack,
wishlist, banques SysEx. Sans tenir compte des accents ni de la casse (« scaer » trouve Scaër) ; plusieurs mots
doivent tous figurer ; le titre compte plus que le texte, avec un extrait autour du mot trouvé. La même palette
ouvre un écran ou lance une action (« nouvelle séance », « statistiques », « historique »…) ; sans saisie,
elle montre ce sur quoi tu as travaillé dernièrement. **↑↓** pour choisir, **↩** pour ouvrir, **esc** pour fermer.

![Recherche globale](macos/docs/screenshots/search.png)

### Annuler, historique, barre de menus (nouveau en 1.10)

- **Annuler / Rétablir** (⌘Z / ⇧⌘Z) sur tout : séances, journal, patcher, catalogue… Une phrase tapée
  s'annule d'un coup, et le menu dit ce qui sera annulé (« Annuler — journal »).
- **Historique et restauration** (⇧⌘Y) : les sauvegardes de ce Mac (à l'ouverture et toutes les heures,
  12 gardées), les copies de conflit et les sauvegardes d'iCloud Drive. Pour chacune, ce qui a changé depuis ;
  **restaurer tout**, ou **récupérer une séance ou une entrée de journal** sans toucher au reste.
- **AZA dans la barre de menus** : chrono de la séance en cours (avec notes rapides et « Terminer → séance »),
  pomodoro, tirage du soir, une pensée à ajouter au journal. Fermer la fenêtre ne quitte plus AZA.

| | |
|---|---|
| ![Historique et restauration](macos/docs/screenshots/history.png) | ![Barre de menus](macos/docs/screenshots/menubar.png) |
| **Historique** — ce qui a changé depuis une sauvegarde, récupération à la pièce | **Barre de menus** — séance en cours, pomodoro, tirage, journal |

### Journal (nouveau en 1.8)

Un journal personnel dans l'esprit de l'app Journal d'Apple — qui n'existe pas sur macOS 13 —, mais relié
à l'univers AZA. Il est dans le groupe **Écrire** du menu, et **⇧⌘J** ouvre une nouvelle entrée depuis n'importe où.

- **Entrées** datées : date, heure et lieu modifiables après coup, titre facultatif (sinon la première ligne
  fait titre), signets, compteur de mots.
- **Photos et notes audio** : bouton, glisser-déposer, ou **enregistrement au micro**. Double-clic pour
  ouvrir une photo, lecture et légende pour chaque son.
- **État d'esprit** : 7 crans de « très désagréable » à « très agréable », puis ce que tu ressens
  (Calme, Inspiré, Fatigué…) et ce qui y est lié (Musique, Lore, Scaër…).
- **Suggestions d'écriture** tirées de ce que tu fais : les séances de la semaine pas encore racontées,
  ton dernier preset, un instrument favori, ton dernier patch, une stratégie oblique, une citation du lore,
  une inspiration, et des questions de réflexion. L'entrée garde la suggestion en exergue et se relie à la
  séance ou au matériel concerné.
- **Calendrier** du mois, avec les photos et l'humeur de chaque jour ; double-clic sur un jour vide pour
  écrire ce jour-là.
- **Aperçu** : série en cours et record, entrées, mots et jours écrits dans l'année, humeur moyenne,
  ressentis les plus fréquents, carte des jours écrits.
- **Recherche** et **filtres** : signets, avec photos, avec son, avec humeur, liées à AZA.
- **Liens** vers des séances, du matériel, un patch ou une page du lore, ouvrables d'un clic.
- **Export** Markdown, ou écriture directe dans le vault Obsidian (dossier `Journal/`, médias compris).
- **Verrou Touch ID** (ou mot de passe du Mac), refermé quand AZA passe à l'arrière-plan, et **rappel
  quotidien** à l'heure choisie : Réglages › Journal.

| | |
|---|---|
| ![Journal — fil et éditeur](macos/docs/screenshots/journal.png) | ![Journal — calendrier](macos/docs/screenshots/journal-calendar.png) |
| **Fil et éditeur** — suggestions, entrées, photo, note audio, état d'esprit | **Calendrier** — les jours écrits, avec leurs photos et leur humeur |
| ![Journal — aperçu](macos/docs/screenshots/journal-insights.png) | ![Journal — thème Béton](macos/docs/screenshots/journal-beton.png) |
| **Aperçu** — séries, mots écrits, ressentis, humeur | Le même journal en thème **Béton** |

Les photos et les sons sont des fichiers dans `journal-media/`, à côté du JSON. Les sauvegardes datées ne
couvrent que le JSON : garde ce dossier avec lui (Time Machine, iCloud…).

### En images

| | |
|---|---|
| ![Séances](macos/docs/screenshots/sessions.png) | ![Thème Béton](macos/docs/screenshots/sessions-beton.png) |
| **Séances** — tous les champs, filtres, nom de prise Zoom R8 | Les **6 thèmes** de l'app web (ici Béton) + un thème personnalisé |
| ![Patcher lié au catalogue](macos/docs/screenshots/patcher.png) | ![Ce soir — le tirage](macos/docs/screenshots/tonight.png) |
| **Patcher** — câbles audio / MIDI / CV / USB, minimap, lié en direct au catalogue | **Ce soir** — un instrument, un traitement, une contrainte, un titre, un nom de prise |
| ![Statistiques](macos/docs/screenshots/stats.png) | ![Catalogue](macos/docs/screenshots/catalogue.png) |
| **Statistiques** — séries, activité de l'année, tendances | **Catalogue** — fiche, carnet d'instrument, façade, codes de prise |
| ![Réglages](macos/docs/screenshots/settings.png) | |
| **Réglages** — taille du texte et du menu latéral, police, thème | |

### Ce qu'elle fait

- **Écrire** : journal personnel (photos, sons, état d'esprit, suggestions, calendrier, aperçu, verrou Touch ID, rappel).
- **Jouer** : Ce soir (reprendre une séance marquée, ou tirage), séance En cours avec chrono, Spark, séance rapide (⇧⌘N).
- **Séances** : séances (tous les champs, nom de prise Zoom R8, titres dans l'esthétique AZA, filtres),
  projets, registre des prises, statistiques.
- **Matériel** : catalogue (carnet d'instrument, façade, proposition de codes), **patcher**, relevés de
  façade, presets, **SysEx DX7 / Volca FM** via CoreMIDI, wishlist.
- **Références** : lore (lu depuis le vault Obsidian, rien n'est copié), influences, stratégies
  obliques, morceaux, inspirations, samples, MiRack.
- **Sorties** : fiches imprimables A4 (séance, rappel, feuille d'atelier, formulaire terrain, fiches
  matériel) en impression ou PDF ; export Markdown, CSV, JSON ; écriture dans le vault Obsidian.
- **Récap IA** via Ollama (serveur et modèle réglables ; les échecs sont toujours affichés).
- Recherche globale (⌘K), annuler / rétablir (⌘Z), historique et restauration (⇧⌘Y), AZA dans la barre de menus.
- Pomodoro, bandeau de stratégie oblique, aide clavier (⌘/), taille du texte et du menu latéral réglables.

### Nouveautés

| Version | Ce qui arrive |
|---|---|
| **1.28.1** | **Prises Vigie sur plusieurs disques** : avec Vigie 1.9, qui peut enregistrer sur un autre disque et y déplacer des sessions, AZA lit les prises et les comptes rendus dans tous ses dossiers. Un disque débranché est ignoré, une prise présente deux fois n'apparaît qu'une fois. |
| **1.28.0** | **Des objets dessinés**, dans le style du vinyle. « En cours » devient un magnétophone dont les bobines tournent, avec le chrono en grand et le tempo qui bat. « Ce soir » tire trois cartes, qu'on peut changer une par une. Chaque séance a sa pochette tramée, tirée de son titre et à la couleur de son projet. Les statistiques s'ouvrent sur l'année en disque : une encoche par jour joué, un clic ouvre la séance. |
| **1.27.0** | **Le disque** : chaque projet a son vinyle. Un anneau par morceau, le sillon dessiné d'après le vrai son ; on pose l'aiguille où on veut et tout s'enchaîne. À droite, les morceaux avec leur onde, leur ordre (à glisser) et leur état : à travailler, à mixer, prêt. Une interface audio bloquée ne gèle plus AZA. |
| **1.26.0** | **Tap tempo** : frapper le rythme au clic ou avec ⌘T, dans la fiche et pendant la séance en direct, qui a maintenant son tempo. Reprendre une séance reprend aussi le sien. Les puces « Caractère » ont leur section et ne débordent plus sur les lignes voisines. |
| **1.25.0** | **Séance ratée** : la garder à part au lieu de l'effacer, avec le pourquoi (fatigue, trop de réglages, souci technique…). Grisée dans la liste, plus proposée à la reprise, sans effet sur les moyennes de notes ; Statistiques montre ce qui revient. |
| **1.24.0** | **Contrainte du jour** : une seule stratégie oblique, la même du matin au soir (elle change à 5 h) et sur tous les Mac, dans le bandeau, Ce soir, la feuille d'atelier et chaque nouvelle séance. Un clic pour la jouer, et le bandeau montre la séance du jour. |
| **1.23.0** | **Vue projet** : bilan (séances, durée, note, à retravailler, potentiels release), temps joué par mois, morceaux suivis, statut en cours / en pause / sorti ; créer une séance dans le projet ou reprendre la dernière. |
| **1.22.1** | **Correctifs** : Spark propose aussi le matériel du catalogue jamais joué (sauf fiches inactives ou « Hors tirage »). Le récap IA s'adresse par défaut à l'Ollama du Mac, et dit quoi faire quand le modèle manque ou demande un compte. |
| **1.22.0** | **Spark ↔ séance** : une idée démarre une séance (matériel, intention, caractère ou stratégie déjà en place) ou rejoint celle en cours ; la séance garde l'idée dont elle est née, et Spark montre quand une idée a déjà été jouée. |
| **1.21.0** | **Suivi du morceau** : la fiche d'une séance liée à d'autres montre toute la suite, de la première jam à la dernière reprise, avec l'écoute des prises Vigie dans l'ordre et « Reprendre la dernière ». |
| **1.20.0** | **Jams Vigie** : rattacher une jam à une séance déjà créée (et la détacher), matériel coché quand une piste porte son nom, et une jam qui passe minuit reste une seule jam. |
| **1.19.0** | **Reprendre**, en tête de Ce soir : une séance à retravailler, un potentiel release ou une prise ★ de Vigie, à écouter et à relancer en direct avec le même matériel, liée à l'originale. |
| **1.18.0** | **Créer la séance depuis une jam Vigie** : les jams sans séance s'affichent au-dessus de la liste des séances ; **Créer** reprend le jour, la durée, le nom de prise et les repères. |
| **1.17.1** | **Correctif** : les ★ de la note et les ⚡ de l'énergie répondent de nouveau au clic, dans la fiche de séance, la bibliothèque et les presets. |
| **1.17.0** | **Compte rendu de jam Vigie** : bouton dans la fiche de séance, et recopie dans le vault Obsidian avec la séance (intégré à la note). Demande Vigie 1.7. |
| **1.16.0** | **Repères Vigie → Timestamps** : un bouton reprend les repères des prises Vigie dans les timestamps de la séance, une ligne par prise (« Vigie 19:19:57 : ◆1 0:03 · ◆2 0:07 — note »), sans toucher à ce qui est déjà tapé ni reprendre deux fois une prise. |
| **1.15.0** | **Prises Vigie** dans la fiche de séance : les prises enregistrées par [Vigie](https://github.com/obareau/vigie) pour la séance (heure, durée, pistes, repères, favori, note), à écouter toutes pistes ensemble ou à ouvrir dans le Finder. Lecture seule du dossier de Vigie. |
| **1.14.0** | **Deck de stratégies obliques porté à 100 cartes** (75 nouvelles, dans le ton AZA). Bouton **Compléter le deck AZA** pour les ajouter à des données existantes, sans toucher à tes cartes. |
| **1.13.0** | **Version et numéro de build** sous le titre AZA, en bas du menu latéral (build = nombre de commits, plus le commit), repris dans À propos. |
| **1.12.1** | **Renommer une fiche** du catalogue suit aussi dans la séance en cours, et se répercute même si l'on quitte l'app aussitôt. Supprimer une fiche ne renomme plus par erreur les séances au nom de la fiche voisine. |
| **1.12.0** | Un matériel tapé dans une séance (effet, machine…) **crée sa fiche au catalogue** et se recoche ensuite ; bouton **Noms des séances** au Catalogue pour rattraper ceux déjà saisis. |
| **1.11.0** | **Recherche globale ⌘K** sur tout AZA, avec écrans et actions dans la même palette. |
| **1.10.0** | **Annuler / Rétablir** partout, **historique et restauration** des sauvegardes (tout ou à la pièce), **AZA dans la barre de menus**. Sauvegardes locales toutes les heures. |
| **1.9.0** | **iCloud Drive** : synchro entre Mac et sauvegarde quotidienne hors du Mac. L'app ne réécrit plus un fichier inchangé (à l'ouverture comme à la fermeture). |
| **1.8.0** | **Journal** : entrées avec photos et sons, état d'esprit, suggestions AZA, calendrier, aperçu, verrou Touch ID, rappel quotidien. Puces à la couleur du thème. |
| **1.7.2** | Graphiques et calendrier d'activité à la couleur du thème ; patcher bien cadré à l'ouverture, minimap visible, nœuds lisibles en thème sombre. |
| **1.7.1** | Fin du portage de l'app web : **récap IA** (Ollama), **export vers le vault Obsidian**, **séance rapide** (⇧⌘N), export CSV, propositions de titres, filtres de séances, pomodoro, bandeau de stratégie, aide clavier, **taille du menu latéral**. |
| **1.6.0** | **Patcher lié en direct au catalogue** : renommer ou reclasser une fiche se répercute dans tous les patches ; panneau catalogue dans le patcher. |
| **1.5** | Fiches imprimables A4 (séance, rappel, atelier, formulaire, matériel) en impression ou PDF. |
| **1.0 – 1.4** | App native, sauvegarde JSON, import `sessions.db`, réglages et thèmes, patcher, SysEx DX7 / Volca FM, lecture du lore. |

Détail de chaque version : [releases](https://github.com/obareau/aza-sessions/releases).

### Construire depuis les sources

```bash
bash macos/build_app.sh            # → macos/build/AZA.app (avec les seuls Command Line Tools)
bash macos/build_app.sh --install  # copie aussi dans ~/Applications
```

Détails techniques : [`macos/README.md`](macos/README.md).

---

## Application web (Flask) — historique

> L'app web ci-dessous reste dans le dépôt pour mémoire. **Version : v3.15.1** ·
> [Changelog](CHANGELOG.md) · [Live →](https://sessions.robotariis.com)

### Ce que c'est

**Journal de Sessions AZA** est un outil personnel en trois parties :

1. **Carnet de bord musical** — documente chaque session de création (machines, patches, tempo,
   influences, notes, rating) et les organise en projets.

2. **⬡ Patcher** — mind map SVG interactif pour visualiser et documenter le routing signal
   entre machines hardware, effets, DAW, iOS et plugins.

3. **Prompteur Dawless** — scripts de set avec minutage, noms de patch et instructions.
   Vue performance plein écran avec transport DAW, horloge décompte, barre LED, avance auto.

L'application tourne **localement** (`python app.py`) ou en **cloud** sur Fly.io.

---

## Démarrage rapide

```bash
pip install -r requirements.txt
python app.py
# → http://localhost:5000
```

Pour le déploiement :

```bash
# Sur Roblab (bare metal, systemd + Gunicorn — plus de Fly.io depuis 2026)
git pull && sudo systemctl restart aza-sessions
# → https://sessions.robotariis.com
```

---

## Fonctionnalités

### Sessions musicales
| Fonction | Description |
|---|---|
| Créer / Éditer / Supprimer | Formulaire complet avec titre, date, durée |
| Copier setup | Nouvelle session pré-remplie depuis une existante |
| Liaison sessions | Chaîne de travail sur un même morceau |
| Export Markdown | Compatible Obsidian — individuel ou global |
| Export PDF | Formulaire vierge A4 imprimable |
| Export → vault Obsidian | Push direct via chemin configuré |

### Organisation
| Fonction | Description |
|---|---|
| Projets | Regrouper plusieurs sessions avec couleur et description |
| Tags | Libres, cliquables pour filtrer |
| Filtres temps réel | Texte, mode, note |
| Statistiques | Dashboard Chart.js — machines, influences, timeline mensuelle |

### ⬡ Patcher — v3.5
| Fonction | Description |
|---|---|
| Canvas SVG interactif | Nœuds drag & drop, connexions Bézier avec flèches typées |
| Types de nœuds | machine · effet · daw · synth_ios · plugin · free + **types custom** |
| Types de signal | audio (orange) · midi (bleu) · cv (vert) · usb (violet) · autre |
| Icônes + note courte | Affichées dans chaque nœud sur le canvas |
| Barre de propriétés | Label, type, signal, note — éditables en bas, sélection simple clic |
| Panneau catalogue | Picker latéral — ajouter depuis le catalogue en un clic |
| Import depuis session | Crée automatiquement les nœuds depuis une session liée |
| **Export → Session** | Bouton `→ Session` : pré-remplit le formulaire session + signal_routing depuis le graphe |
| Types custom | synth_android, fx_android, etc. — couleur auto par hash, icône ◈ |
| Autosave | AJAX 1,5 s |
| Mode Nav / Édition | Toggle mobile : navigation page ou édition canvas (pinch-to-zoom, pan 1 doigt) |
| Export Mermaid | `.md` avec `graph LR`, flèches typées, tables nœuds/connexions |
| Export SVG | Standalone, CSS vars résolus, polices embarquées |
| Export PDF | Via `window.print()` paysage |
| Export / Import JSON | Format portable `from_index/to_index` — échange entre instances |
| **Dupliquer un layout** | Copie nœuds + connexions en un clic depuis la liste |
| **Snap-to-grid** | Grille 20 px optionnelle — touche `G`, persistée en localStorage |
| **Connexions multi-type** | Plusieurs câbles entre les mêmes nœuds — offset perpendiculaire automatique |
| **Minimap** | Vue d'ensemble 180×110 px — touche `M`, clic pour naviguer |

### ⎍ SysEx Loader & Bank Editor — v3.2

| Fonction | Description |
|---|---|
| Loader | Charger un `.syx` DX7/Volca FM par glisser-déposer ou file picker |
| Détection MIDI | `navigator.requestMIDIAccess({sysex:true})` — liste toutes les sorties |
| Test connexion | Phrase C3→C5 (arpège majeur 3 octaves) pour confirmation sonore |
| Preview patches | Noms des 32 patches parsés depuis le bulk dump DX7 (packed 128 bytes) |
| Canal MIDI | Réglable 1-16, byte `0n` réécrit dans le header SysEx avant envoi |
| Envoi | `output.send(bytes)` + toast confirmation |
| Librairie | Sauvegarder / charger / télécharger / supprimer des banks (BLOB SQLite) |
| **Bank Editor** | Assembler une bank custom depuis plusieurs sources |
| Source → Custom | `[+]` par patch ou `[+ Tous]` — swapper la source sans perdre la bank |
| Réordonnancement | ↑ ↓ ✕ par slot — 32 slots, vides comblés par init voice |
| Export .syx | Build bulk dump DX7 client-side + checksum 2's complement |
| Envoi direct | Web MIDI depuis l'éditeur sans passer par le loader |

### ⬡ Prompteur Dawless
| Fonction | Description |
|---|---|
| Scripts de set | Titre, description, cues (temps · patch · action · couleur) |
| Vue performance | Trois zones prev/current/next, plein écran |
| Transport DAW | ⏮ Rewind · ⏹ Stop · ▶ Play/Pause |
| Horloge | 48px — décompte cue (auto) ou chrono global (manuel) |
| Barre LED | Segments 22px, clignotement <10s/<5s, hauteur réglable |
| Mode auto / manuel | Avance automatique ou scrub barre / Espace / swipe |
| Zoom police | A+ / A− (40–250 %) |
| Import / Export | JSON structuré + Markdown Obsidian |

### Catalogue & Références
- Machines hardware, effets, DAW, synthés iOS, plugins — **classés par fabricant**
- **Types libres** (`synth_android`, `fx_android`…) — le patcher suit automatiquement
- **Ajout inline** depuis le formulaire session — modal AJAX sans perdre le contexte
- Influences (artistes, labels)
- **Stratégies Obliques AZA** — contraintes créatives aléatoires, style Brian Eno

### Ergonomie
- **Autosave brouillon** — formulaire nouvelle session restauré si on revient
- Zoom global A+ / A− — persisté en localStorage
- Menu hamburger sur mobile/iPad
- 6 thèmes : Béton · Machine · Nord · Solarized · Gruvbox · Dracula

---

## Stack technique

| Composant | Technologie |
|---|---|
| Backend | Python 3 / Flask |
| Base de données | SQLite (`sessions.db`) |
| Hébergement | Fly.io (Docker + Gunicorn) ou local |
| Templates | Jinja2 |
| CSS | Vanilla — zéro framework externe |
| Graphiques | Chart.js |
| Patcher | SVG — Bézier, markers, drag & drop vanilla JS |
| Typographie | IBM Plex Mono / IBM Plex Sans |
| Thèmes | Béton · Machine · Nord · Solarized · Gruvbox · Dracula |

---

## Structure du projet

```
app.py                      # Launcher — init_db, blueprints
wsgi.py                     # Point d'entrée Gunicorn — init_db + backup au démarrage
Dockerfile                  # Résiduel : servait au build Fly.io, plus utilisé
core/
  db.py                     # get_db() partagé
  init_db.py                # init_db(db_path) + migrations ALTER TABLE
  oblique.py / constants.py
sessions/                   # Blueprint sessions — CRUD, exports, search
catalogue/                  # Blueprint catalogue matériel
patcher/                    # Blueprint ⬡ Patcher
  engine.py                 # PatcherEngine — save, import session/catalogue, export
  api.py                    # Routes : view, save, import JSON, export Mermaid
obliques/ influences/ spark/ dim/
templates/
  patcher_list.html         # Liste layouts + form import JSON
  patcher_view.html         # Canvas SVG interactif complet
  prompter_play.html        # Vue performance plein écran
  ...
CHANGELOG.md
sessions.db                 # NON VERSIONNÉ
```

---

## Base de données

| Table | Description |
|---|---|
| `sessions` | Sessions musicales — table principale (30+ champs) |
| `projects` | Projets — regroupement de sessions |
| `prompter_scripts` | Scripts prompteur — JSON cues |
| `patch_layouts` | Layouts patcher — nom, session liée |
| `patch_nodes` | Nœuds — label, position, type, couleur, note |
| `patch_connections` | Connexions — from/to, signal_type, label, note |
| `catalogue` | Matériel + types libres |
| `influences` | Artistes et labels |
| `obliques` | Stratégies créatives |

Les migrations sont automatiques via `ALTER TABLE … ADD COLUMN` dans `init_db()`.

---

## Déploiement Fly.io

```bash
fly launch                          # première fois — crée l'app + volume
fly deploy                          # mise à jour
fly logs --app robotariis-sessions  # logs
```

La base SQLite vit dans un volume persistant monté sur `/data`.

---

## Roadmap

Ce qui reste ouvert, ce qui est écarté et pourquoi : [`ROADMAP.md`](ROADMAP.md).

---

*Projet personnel — Olivier, Scaër, Bretagne — 2026*  
*La machine ne ment pas. Elle déforme.*
