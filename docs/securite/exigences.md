# Exigences de sécurité

Pratiques SR-3 et SR-4 de l'IEC 62443-4-1 : ce que LUNAR doit garantir, d'où vient chaque exigence
et ce qui la prouve. Les menaces sont décrites dans le [modèle de menaces](menaces.md) ; les
rattachements renvoient à l'IEC 62443-4-2 (FR, CR) ou à une pratique de la 4-1.

## Règles

- Un identifiant `EXI-SEC-nnn` ne change jamais de sens ; une exigence retirée garde son numéro.
- Une exigence s'énonce de façon vérifiable et cite au moins une menace et une preuve.
- Une preuve désigne quelque chose qui tourne : un test, un script de contrôle, une cible de
  fuzzing, un job de CI.

  | Forme | Désigne |
  | --- | --- |
  | `test:<fichier.rs>::<nom>` | un test Rust, lancé par `cargo test --workspace` |
  | `script:<chemin>` | un script de contrôle du dépôt |
  | `fuzz:<cible>` | une cible de `crates/lunar-flows-core/fuzz` |
  | `ci:<workflow.yml>#<job>` | un job d'un workflow GitHub |

- `script/ci/check-traceability.py` vérifie à chaque push que chaque preuve existe, et que chaque
  menace a une exigence ou un risque résiduel déclaré. Il ne juge pas la valeur d'une preuve : cela
  reste à la relecture. `script/ci/check-traceability.py --matrix` écrit la matrice de traçabilité.
- Une modification qui touche une exigence cite son identifiant dans le message de commit.

## Passivité

### EXI-SEC-001 — Le binaire n'émet rien sur le réseau écouté

- **Énoncé** : le binaire Linux livré ne lie aucune primitive d'émission libpcap
  (`pcap_sendpacket`, `pcap_inject`) et n'embarque aucun client HTTP.
- **Rattachement** : FR 5 / CR 5.1 ; FR 7 / CR 7.7.
- **Menaces** : MEN-003.
- **Preuves** : `script:script/ci/check-binary-is-passive.sh` sur le binaire de release
  (`ci:release.yml#linux`) ; le contrôle lui-même est éprouvé sur des binaires fabriqués pour
  émettre, par `script:script/ci/tests/test-check-binary-is-passive.sh` (`ci:ci.yml#gardes`).

## Entrées non fiables

### EXI-SEC-002 — Aucun lecteur de fichier ne panique sur une entrée hostile

- **Énoncé** : une capture PCAP ou PCAPNG, une matrice CSV ou XLSX, un fichier de labels ou un
  relevé WinAudit arbitraire est lu ou refusé avec une erreur, sans panic, blocage ni erreur de
  sanitizer.
- **Rattachement** : FR 3 / CR 3.5 ; pratique SVV-3.
- **Menaces** : MEN-004.
- **Preuves** : `fuzz:pcap_reader`, `fuzz:matrix_reader`, `fuzz:xlsx_reader`,
  `fuzz:winaudit_reader`, bornés à chaque push (`ci:ci.yml#fuzz`) ;
  `test:crates/lunar-flows-core/src/matrix.rs::hostile_timestamps_never_panic`.

### EXI-SEC-003 — Une trame indécodable est ignorée sans arrêter la capture

- **Énoncé** : une trame arbitraire reçue en capture directe est décodée ou ignorée ; elle ne fait
  ni paniquer le décodage ni arrêter le traitement des trames suivantes.
- **Rattachement** : FR 3 / CR 3.5 ; FR 7 / CR 7.1.
- **Menaces** : MEN-001.
- **Preuves** : `fuzz:packet_frames` ;
  `test:crates/lunar-engine/src/state/capture/capture_handle/threads/processing.rs::drain_channel_skips_unparseable_packets`.

### EXI-SEC-004 — Un classeur XLSX est lu dans des bornes

- **Énoncé** : une feuille est lue cellule par cellule, dans la limite de 256 colonnes, 1 048 576
  lignes et 8 millions de cellules ; un classeur qui les dépasse est refusé sans réserver la plage
  qu'il déclare.
- **Rattachement** : FR 7 / CR 7.2.
- **Menaces** : MEN-005.
- **Preuves** :
  `test:crates/lunar-flows-core/src/xlsx.rs::far_apart_cells_are_refused_without_allocating_the_range_between` ;
  `fuzz:xlsx_reader`.

### EXI-SEC-005 — Les compteurs saturent au lieu de déborder

- **Énoncé** : les comptes de paquets et d'octets d'une matrice importée, puis ceux des paquets
  ajoutés ensuite, saturent à la capacité du compteur.
- **Rattachement** : FR 3 / CR 3.5, CR 3.6.
- **Menaces** : MEN-004, MEN-005.
- **Preuves** :
  `test:crates/lunar-flows-core/src/csv.rs::hostile_packet_counts_saturate_instead_of_overflowing` ;
  `test:crates/lunar-flows-core/src/matrix.rs::packet_after_saturated_import_does_not_overflow_the_count`.

### EXI-SEC-006 — Un projet `.lunar` n'est lu que par ses entrées à noms fixes

- **Énoncé** : l'ouverture d'un projet ne lit que les entrées `manifest.json`, `matrice.csv`,
  `labels.csv` et `capture.json` ; aucun nom d'entrée de l'archive ne sert de chemin. Un fichier
  qui n'est pas une archive, une archive sans matrice ou un schéma plus récent que celui du
  produit sont refusés.
- **Rattachement** : FR 3 / CR 3.5.
- **Menaces** : MEN-004, MEN-006.
- **Preuves** :
  `test:crates/lunar-engine/src/commandes/project/mod.rs::garbage_file_is_refused_as_invalid_archive` ;
  `test:crates/lunar-engine/src/commandes/project/mod.rs::archive_without_matrix_entry_is_refused` ;
  `test:crates/lunar-engine/src/commandes/project/mod.rs::future_schema_version_is_refused_before_any_mutation`.

### EXI-SEC-007 — Une entrée refusée ne modifie pas le relevé en cours

- **Énoncé** : un import refusé (type de liaison non pris en charge ou différent de celui du
  relevé, adresse MAC ou IP invalide dans des labels) laisse la matrice, le graphe et les labels
  dans l'état d'avant.
- **Rattachement** : FR 3 / CR 3.5, CR 3.6.
- **Menaces** : MEN-004.
- **Preuves** :
  `test:crates/lunar-flows-core/src/pcap.rs::unsupported_dlt_fails_before_any_matrix_mutation` ;
  `test:crates/lunar-flows-core/src/pcap.rs::converting_pcaps_of_different_dlt_into_one_matrix_is_refused` ;
  `test:crates/lunar-flows-core/src/csv.rs::merging_matrices_of_different_dlt_is_refused` ;
  `test:crates/lunar-engine/src/commandes/import/labels/validation.rs::malformed_ip_returns_error` ;
  `test:crates/lunar-engine/src/commandes/import/labels/validation.rs::malformed_mac_returns_error`.

### EXI-SEC-008 — La configuration de capture est bornée

- **Énoncé** : chaque paramètre de capture (tampon, canal, délai, longueur de capture, budget du
  pool) est refusé hors de ses bornes, et une configuration refusée laisse la précédente en place.
  Un champ invalide du filtre BPF empêche de l'appliquer.
- **Rattachement** : FR 3 / CR 3.5 ; FR 7 / CR 7.2.
- **Menaces** : MEN-002, MEN-013.
- **Preuves** :
  `test:crates/lunar-engine/src/state/capture/capture_config/mod.rs::validation_rejects_pool_budget_overflow` ;
  `test:crates/lunar-engine/src/state/capture/capture_config/mod.rs::validation_rejects_negative_channel_capacity` ;
  `test:crates/lunar-engine/src/state/capture/capture_config/mod.rs::setup_keeps_previous_config_when_invalid` ;
  `test:crates/lunar-ui-logic/src/bpf.rs::erreurs_de_champ_bloquent_appliquer_meme_en_edition_manuelle`.

### EXI-SEC-009 — Les entrées d'un projet sont décompressées dans des bornes

- **Énoncé** : une entrée JSON de plus de 1 Mio ou une entrée CSV de plus de 256 Mio est refusée,
  que la taille annoncée par l'archive soit vraie ou fausse.
- **Rattachement** : FR 7 / CR 7.1, CR 7.2.
- **Menaces** : MEN-005, MEN-006.
- **Preuves** :
  `test:crates/lunar-engine/src/commandes/project/mod.rs::oversized_manifest_is_refused_with_the_entry_named` ;
  `test:crates/lunar-engine/src/commandes/project/mod.rs::an_entry_is_read_up_to_its_bound_and_not_beyond` ;
  `test:crates/lunar-engine/src/commandes/project/mod.rs::bounded_read_stops_on_an_endless_stream`.

## Exports

### EXI-SEC-010 — Aucune cellule exportée n'est une formule

- **Énoncé** : toute cellule de texte d'un export CSV (matrice et labels, colonnes d'adresses
  comprises) qui commence par un caractère déclencheur de formule est neutralisée ; le réimport
  rend la valeur d'origine.
- **Rattachement** : FR 3 / CR 3.5.
- **Menaces** : MEN-007.
- **Preuves** :
  `test:crates/lunar-flows-core/src/matrix.rs::every_text_cell_is_neutralised_on_export` ;
  `test:crates/lunar-flows-core/src/matrix.rs::every_known_formula_trigger_is_escaped_and_round_trips` ;
  `test:crates/lunar-flows-core/src/matrix.rs::label_rows_neutralise_mac_and_ip_columns_too`.

### EXI-SEC-011 — La synthèse HTML est inerte

- **Énoncé** : toute donnée du relevé écrite dans la synthèse HTML est échappée, et la page porte
  une politique de sécurité du contenu qui interdit tout chargement et tout script.
- **Rattachement** : FR 3 / CR 3.5.
- **Menaces** : MEN-008.
- **Preuves** :
  `test:crates/lunar-ui-logic/src/investigation/synthesis_html.rs::les_donnees_du_releve_sont_echappees_jamais_interpretees` ;
  `test:crates/lunar-ui-logic/src/investigation/synthesis_html.rs::la_politique_csp_interdit_tout_chargement`.

## Poste de relevé

### EXI-SEC-012 — Les dossiers temporaires sont privés et jamais réutilisés

- **Énoncé** : les données d'un relevé ne transitent que par un dossier temporaire créé de façon
  exclusive, à nom imprévisible, aux droits `0700` sous Unix ; un chemin déjà présent n'est jamais
  repris, et deux opérations concurrentes ne partagent pas le leur.
- **Rattachement** : FR 4 / CR 4.1.
- **Menaces** : MEN-010.
- **Preuves** :
  `test:crates/lunar-engine/src/commandes/project/mod.rs::temp_dirs_are_distinct_and_private` ;
  `test:crates/lunar-engine/src/commandes/project/mod.rs::a_prepared_path_is_never_reused` ;
  `test:crates/lunar-engine/src/commandes/export/logs.rs::concurrent_exports_do_not_share_a_temporary_path`.

### EXI-SEC-013 — Sous Windows, Npcap est chargé en différé depuis le dossier système

- **Énoncé** : `lunar.exe` n'importe ni `wpcap.dll` ni `Packet.dll` directement ; elles sont
  chargées à la demande, par chemin complet depuis `System32\Npcap`. Sans Npcap, LUNAR démarre et
  dit quoi installer.
- **Rattachement** : FR 3 / CR 3.4 ; FR 7 / CR 7.7.
- **Menaces** : MEN-011.
- **Preuves** : `script:script/ci/check-windows-npcap-delayload.sh` sur le binaire de release
  (`ci:release.yml#windows`), éprouvé par
  `script:script/ci/tests/test-check-windows-npcap-delayload.sh` ;
  `test:crates/lunar-engine/src/npcap.rs::missing_message_tells_what_to_install_and_what_still_works`.

### EXI-SEC-014 — LUNAR démarre et importe sans aucun privilège

- **Énoncé** : le binaire démarre, ouvre sa fenêtre et importe des fichiers sous un compte sans
  privilège ; seule la capture directe demande un droit, limité à `CAP_NET_RAW` sous Linux.
- **Rattachement** : FR 2 / CR 2.1 ; FR 7 / CR 7.7.
- **Menaces** : MEN-012.
- **Preuves** : `script:script/ci/smoke-linux.sh`, lancé sans privilège sur le binaire de release
  (`ci:release.yml#linux`).

### EXI-SEC-015 — Un relevé interrompu se reprend

- **Énoncé** : pendant une session, le relevé modifié est sauvegardé automatiquement ; après un
  arrêt brutal, LUNAR propose de le reprendre, et une fermeture propre retire cette proposition.
- **Rattachement** : FR 7 / CR 7.3, CR 7.4.
- **Menaces** : MEN-002.
- **Preuves** :
  `test:crates/lunar-engine/src/commandes/project/mod.rs::autosave_writes_a_modified_survey_and_stop_removes_the_sentinel` ;
  `test:crates/lunar-engine/src/commandes/project/mod.rs::dropping_the_session_without_stop_keeps_the_recovery_offer` ;
  `test:crates/lunar-engine/src/commandes/project/mod.rs::recovery_needs_both_sentinel_and_autosave`.

### EXI-SEC-016 — Le journal est horodaté, borné et exportable

- **Énoncé** : chaque ligne du journal porte sa date et son heure en UTC, son module et son
  niveau ; les fichiers sont tournés et leur nombre plafonné ; l'opérateur exporte le tout en une
  archive qui se situe elle-même (version, période).
- **Rattachement** : FR 2 / CR 2.8, CR 2.9, CR 2.11 ; FR 6 / CR 6.1.
- **Menaces** : MEN-014.
- **Preuves** : `test:crates/lunar/src/app/logs.rs::ligne_au_format_attendu` ;
  `test:crates/lunar/src/app/logs.rs::gros_fichier_tourne_et_tournes_bornes` ;
  `test:crates/lunar/src/app/logs.rs::retention_sous_le_plafond` ;
  `test:crates/lunar-engine/src/commandes/export/logs.rs::archive_carries_a_support_manifest_situating_it`.

## Chaîne de livraison

### EXI-SEC-017 — Rien n'est publié sans signature ni provenance vérifiées

- **Énoncé** : chaque archive et chaque SBOM d'une release porte une signature Sigstore et une
  attestation de provenance, produites par le job qui a construit le fichier ; toutes sont
  vérifiées contre l'identité du workflow de release avant la création de la release, qui reste un
  brouillon jusqu'à validation.
- **Rattachement** : FR 3 / CR 3.4 ; pratiques SM-6 et SUM-4.
- **Menaces** : MEN-015.
- **Preuves** : `ci:release.yml#linux`, `ci:release.yml#windows`, `ci:release.yml#sbom`,
  `ci:release.yml#assemble`, `ci:release.yml#finalize`.

### EXI-SEC-021 — Le binaire Linux se reconstruit à l'identique

- **Énoncé** : deux compilations release des mêmes sources, depuis deux dossiers différents,
  donnent le même binaire Linux octet pour octet ; le binaire d'une archive publiée est identique
  à sa reconstruction par un second runner.
- **Rattachement** : pratiques SM-6 et SM-7.
- **Menaces** : MEN-015, MEN-017.
- **Preuves** : `script:script/ci/check-reproducible-build.sh` à chaque push
  (`ci:ci.yml#reproductible`), éprouvé par
  `script:script/ci/tests/test-check-reproducible-build.sh` (`ci:ci.yml#gardes`) ;
  `ci:release.yml#reproduction`, comparé au binaire de l'archive signée par
  `ci:release.yml#assemble`.

### EXI-SEC-018 — Toute dépendance livrée est connue, vendorisée et passée aux avis de sécurité

- **Énoncé** : toute compilation prend ses dépendances dans `vendor/`, identique à ce que
  crates.io fournit pour les `Cargo.lock` ; chaque crate, à sa version exacte, est audité ou
  exempté nommément ; aucun avis RustSec non traité, aucune source hors crates.io, aucune licence
  hors liste, aucune dépendance inutilisée.
- **Rattachement** : pratiques SM-9 et DM-3.
- **Menaces** : MEN-016.
- **Preuves** : `script:script/vendor.sh` (`ci:ci.yml#vendor`) ; `ci:ci.yml#audits` ;
  `ci:ci.yml#deny` ; `ci:ci.yml#udeps`.

### EXI-SEC-019 — Le code `unsafe` est interdit dans le cœur et justifié ailleurs

- **Énoncé** : `lunar-flows-core` et `lunar-ui-logic` refusent tout `unsafe` à la compilation ;
  dans les autres crates, chaque bloc `unsafe` porte un commentaire `SAFETY:` qui le justifie.
- **Rattachement** : pratique SI-2.
- **Menaces** : MEN-001, MEN-004.
- **Preuves** : `ci:ci.yml#linux` et `ci:ci.yml#windows` (clippy `-D warnings`, lint
  `undocumented_unsafe_blocks` ; `#![forbid(unsafe_code)]` dans les deux crates).

### EXI-SEC-020 — Toute action tierce de la CI est épinglée par SHA

- **Énoncé** : chaque `uses:` des workflows désigne une action par le SHA complet de son commit.
- **Rattachement** : pratique SM-7.
- **Menaces** : MEN-017.
- **Preuves** : `script:script/ci/check-actions-pinned.sh`, éprouvé par
  `script:script/ci/tests/test-check-actions-pinned.sh` (`ci:ci.yml#gardes`).
