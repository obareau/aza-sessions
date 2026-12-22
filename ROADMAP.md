# ROADMAP — AZA

> Carte des possibles : pas un backlog, pas de deadlines.
> Mis à jour : 2026-12-22 (app native **1.22.1**)

Ce fichier dit ce qui reste ouvert et ce qui est écarté, avec la raison. Ce qui est livré est
dans le tableau « Nouveautés » du [README](README.md) (app native) et dans le
[CHANGELOG](CHANGELOG.md) (app web, jusqu'à la v3.36.0).

---

## Où on en est

- **L'app vivante est l'app macOS native** (`macos/`), depuis le 2026-11-14. L'app web Flask
  n'est plus déployée : elle sert de référence et de source d'import.
- AZA est le **journal** : avant, pendant et après une séance. **D.I.M** est le séquenceur de
  performance, **Vigie** l'enregistreur de jam. Vigie et AZA se lisent, chacun n'écrit que chez lui.
- La boucle est complète : Spark ou Ce soir → séance en cours → prises Vigie → fiche → reprise →
  suivi du morceau.

⚠️ **Ce qui manque le plus, ce sont des séances.** Avant d'ajouter une fonction, se demander si
elle sert **dès la première séance** ou si elle suppose un historique qui n'existe pas.

## À éprouver en vrai

Livré et testé sur des données de démo seulement. Une vraie jam vaut mieux qu'une fonction de plus.

- [ ] Une jam Vigie complète : prises, repères, compte rendu, puis **Créer** ou **Rattacher** (1.15 à 1.20).
- [ ] Le matériel coché par le nom des pistes : demande de nommer les pistes comme au catalogue (1.20).
- [ ] L'écoute enchaînée du suivi, à l'oreille : les prises de démo sont silencieuses (1.21).
- [ ] Le menu 🔗 des jams, le lien « Jouée le… » de Spark, la fiche de rappel avec une idée (1.20, 1.22).
- [ ] Un récap IA complet : `qwen3.5:cloud` demande un compte (`ollama signin`), ou un modèle local.

## À corriger

Rien de connu. Les deux derniers défauts (Ollama par défaut sur Roblab, matériel jamais joué absent
de Spark) sont corrigés en 1.22.1.

## Idées ouvertes

| Idée | Où ça en est |
|---|---|
| **Vue projet** : durée totale, évolution, en cours ou sorti | La fiche projet liste ses séances et les compte, sans durée ni statut. Le suivi du morceau couvre déjà une partie du besoin |
| **Contrainte du jour** : une seule, fixe toute la journée | Le bandeau de stratégie tire au hasard à chaque ouverture |
| **Séance ratée** : la garder sans regret, à part | Rien aujourd'hui ; une note basse ne dit pas la même chose |
| **Couleur d'humeur, lieu** de la séance | Le Journal a déjà l'état d'esprit et le lieu, et une entrée peut être liée à une séance. À voir si ça suffit |
| **Tap tempo** dans la fiche | Le tempo se tape au clavier. ⚠️ Un tap à la main, pas le tempo par horloge MIDI, qui est refusé |
| **Écouter les prises hors Vigie** dans la fiche | Les prises Vigie s'écoutent ; un autre fichier s'ouvre dans le Finder |
| **Carte du lore** : chaque séance occupe un lieu | Attend des séances qui portent un lieu (`loreLink`) : sans elles, la carte serait vide |

---

## Écarté : ne pas reproposer

| Quoi | Pourquoi |
|---|---|
| **Scan de dossier, import de carte SD** | Les noms de prise se saisissent à la main (2026-09-28). Seule exception, choisie : lire les fiches de Vigie |
| **Capture MIDI, tempo par horloge MIDI** | « je m'en fous » (2026-11-17) |
| **Dictée vocale / Whisper** | N'a jamais marché à l'usage, retirée en web v3.25.0 |
| **Migration SQLite** de l'app native | Se corrompt dans iCloud Drive ; un JSON de quelques dizaines de Ko suffit (2026-12-06) |
| **Tables de lore dans AZA** | Le vault Obsidian fait foi, AZA lit (2026-09-27) |
| **Compatibilité macOS 12 Monterey** | Abandonnée ; minimum macOS 13 |
| **Prompteur, Ableton Link, quantize des cues** | Partis chez D.I.M (2026-08-08). D.I.M compte en mesures : le quantize n'y a pas de raison d'être |
| **Rang de prise inter-jours, date dans le nom R8** | 8 caractères au plus ; la carte SD est vidée régulièrement (2026-09-27) |

Devenu sans objet avec l'app native : binaire PyInstaller, synchro de `sessions.db` sur le réseau
(iCloud Drive depuis la 1.9), QR code vers `localhost`, PWA hors ligne, API REST, factorisation
des `_get_db()`.

## Leçons à garder

- **Vérifier l'écran avant de rouvrir un item.** Plusieurs lignes de l'ancienne carte étaient
  déjà livrées (heatmap, records, duplication).
- **Un échec silencieux ne se voit pas.** Le récap Ollama est resté mort sans que personne le
  remarque : le modèle n'existait plus. Les échecs s'affichent, toujours.
- **« Le service répond » ne veut pas dire « la fonction marche »** : passer par le chemin de l'usager.
- **Pas de tendance sans données.** Les courbes restent cachées sous 5 points (`Stats.minPoints`).

---

## Demandes externes (Argus)

<!-- argus:begin -->
- [ ] ⇐ Homelab : Intégration d'une section dédiée aux guides d'installation dans le journal des sessions.
      _pourquoi : Cela permettrait une meilleure cohérence et facilitation de l'accès à ces informations cruciales pour les nouveaux contributeurs._
<!-- argus:end -->

**Réponse à la demande Homelab (2026-09-27) — écartée, case laissée décochée.**
Le motif avancé est « faciliter l'accès pour les nouveaux contributeurs ». AZA
est le journal musical personnel d'une seule personne : il n'a pas de
contributeurs, et n'est pas un site de documentation. Les guides d'installation
ont déjà leur domicile — le dépôt `homelab-install` — et les recopier ici
créerait une seconde vérité à maintenir, exactement ce qu'on vient d'éviter pour
le lore. Si le besoin réel est « retrouver les guides depuis n'importe où », il
se règle côté Homelab ou Homepage, pas en ajoutant une section au journal.
