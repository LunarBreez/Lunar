# Standard de codage sécurisé

Pratique SI-2 de l'IEC 62443-4-1, et liste de relecture de la pratique SI-1. Une règle de cette
page est tenue par un outil chaque fois que c'est possible ; la colonne « Tenue par » dit lequel.

## Règles

| Règle | Tenue par |
| --- | --- |
| Formatage `rustfmt` | `cargo fmt --check` (CI) |
| Aucun avertissement du compilateur ni de clippy | `cargo clippy --workspace --all-targets -- -D warnings` (CI, Linux et Windows) |
| Pas de `unwrap`, `expect` ni `panic!` dans le code livré ; admis dans les tests | Lints `unwrap_used`, `expect_used`, `panic` ; `clippy.toml` |
| Aucun `unsafe` dans `lunar-flows-core` ni `lunar-ui-logic` | `#![forbid(unsafe_code)]` |
| Ailleurs, tout bloc `unsafe` porte un commentaire `SAFETY:` qui dit pourquoi il est sûr | Lint `undocumented_unsafe_blocks` |
| Tout élément est documenté, privé compris | Lints `missing_docs`, `missing_docs_in_private_items` |
| Toute dépendance est auditée ou exemptée nommément, vendorisée, sous licence admise, utilisée | cargo-vet, `script/vendor.sh --verify`, cargo-deny, cargo-udeps |
| Aucun secret dans le dépôt | Détection de secrets et blocage au push de GitHub (réglage du dépôt) |
| Toute action de CI est épinglée par SHA ; tout outil téléchargé l'est par version et SHA-256 | `script/ci/check-actions-pinned.sh` ; scripts `script/ci/install-*.sh` |

Règles que seul un relecteur tient :

- **Entrées non fiables.** Tout ce qui vient d'un fichier ou d'une trame est validé à son entrée :
  taille, type, format, bornes. Une taille annoncée par l'entrée n'est jamais crue : la lecture
  elle-même est bornée.
- **Refus avant mutation.** Une entrée est validée en entier avant de toucher à l'état ; un refus
  laisse le relevé comme il était.
- **Arithmétique.** Un compteur alimenté par une entrée sature ou est vérifié ; il ne déborde pas.
- **Chemins.** Aucun nom venu d'une entrée ne sert de chemin. Un fichier temporaire passe par un
  dossier privé créé de façon exclusive.
- **Sorties.** Toute donnée écrite dans un format qu'un autre outil interprète (CSV, HTML) est
  neutralisée pour cet outil.
- **Passivité.** Aucun code n'émet sur une interface, n'ouvre de connexion réseau ni ne lance de
  processus.
- **Journal.** Le journal ne reçoit ni contenu de paquet ni secret. Une erreur est journalisée là
  où elle est traitée, pas avalée.
- **Nouveau lecteur.** Un lecteur de format non fiable arrive avec sa cible de fuzzing.

## Dérogations

Un `#[allow(...)]` ou un `#[expect(...)]` sur une règle de cette page porte, sur place, la raison
de la dérogation. Une exemption cargo-vet ou un avis RustSec ignoré dans `deny.toml` porte la
sienne de la même façon. La relecture les valide comme le reste du diff.

## Relecture

Toute modification passe par une pull request relue, CI verte. Le modèle de pull request reprend
cette liste :

- Les entrées externes ajoutées ou modifiées sont-elles validées (taille, type, format, bornes) ?
- Les erreurs sont-elles traitées, sans panic et sans masquer la cause ?
- Y a-t-il du nouveau code `unsafe` ? Est-il justifié, minimal, commenté et testé ?
- Les données écrites dans un export sont-elles neutralisées pour l'outil qui l'ouvrira ?
- Le journal reste-t-il sans contenu de paquet ni secret ?
- Une dépendance est-elle ajoutée ou mise à jour ? `vendor/` et `supply-chain/` suivent-ils, dans
  le même commit ?
- Le changement touche-t-il une frontière de confiance, un format lu ou la chaîne de publication ?
  Le [modèle de menaces](menaces.md) et les [exigences](exigences.md) sont-ils à jour ?
- Chaque exigence touchée garde-t-elle un test, et le commit cite-t-il son identifiant ?
- Le [guide de sécurité](guide.md) dit-il toujours vrai (fichiers écrits, droits demandés,
  hypothèses) ?
