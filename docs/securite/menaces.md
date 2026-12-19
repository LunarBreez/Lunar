# Modèle de menaces

Pratique SR-2 de l'IEC 62443-4-1. Les frontières de confiance sont décrites dans le
[contexte](contexte.md) ; chaque menace renvoie aux [exigences](exigences.md) qui la traitent.
`script/ci/check-traceability.py` refuse une menace qui n'a ni exigence ni risque résiduel déclaré.

À revoir à chaque évolution d'un format lu ou écrit, d'une dépendance qui lit des données non
fiables, de la chaîne de publication, ou de ce que le binaire ouvre sur le poste (fichiers, sockets,
bibliothèques).

## Méthode

STRIDE, appliquée à chaque frontière : usurpation (S), altération (T), répudiation (R), fuite
d'information (I), déni de service (D), élévation de privilèges (E).

Attaquants retenus :

- un **équipement du réseau écouté**, qui choisit les trames que LUNAR reçoit ;
- l'**auteur d'un fichier** que l'opérateur importe de bonne foi ;
- un **autre compte** du poste de relevé ;
- un **tiers sur la chaîne de livraison** : dépendance, action de CI, outil de build, hébergement
  des archives.

L'opérateur et un administrateur du poste ne sont pas des attaquants : ils ont déjà tout ce que
LUNAR pourrait leur donner.

## Réseau écouté

### MEN-001 — Trame hostile en capture directe

- **STRIDE** : D, E.
- **Scénario** : un équipement émet des trames malformées pour faire planter le décodage ou
  corrompre la mémoire du poste de relevé.
- **Mesures** : décodage en Rust sans `unsafe` dans le cœur, trame indécodable ignorée, fuzzing du
  décodage.
- **Exigences** : EXI-SEC-003, EXI-SEC-019.

### MEN-002 — Inondation de flux en capture directe

- **STRIDE** : D.
- **Scénario** : un équipement fabrique des millions de flux distincts pour épuiser la mémoire du
  poste et faire perdre le relevé en cours.
- **Mesures** : capture arrêtée à 250 000 flux, tampons et canaux bornés par la configuration,
  sauvegarde automatique.
- **Exigences** : EXI-SEC-008, EXI-SEC-015. Risque résiduel : l'arrêt à 250 000 flux n'a pas de test
  dédié (voir les écarts du [plan](README.md#écarts-connus)).

### MEN-003 — Le poste de relevé émet sur le réseau écouté

- **STRIDE** : T, D.
- **Scénario** : une régression ou une dépendance fait émettre des trames ou ouvrir une connexion
  depuis le poste, sur un réseau industriel où tout trafic imprévu est un incident.
- **Mesures** : aucune primitive d'émission libpcap ni client HTTP dans le binaire, vérifié à chaque
  release ; aucune mise à jour automatique, aucune télémétrie.
- **Exigences** : EXI-SEC-001. Risque résiduel : la preuve porte sur le binaire Linux ; le binaire
  Windows n'est pas couvert, et les sockets locaux (serveur graphique, portails du bureau) restent
  une affaire de relecture.

## Fichiers importés

### MEN-004 — Fichier hostile qui fait planter un lecteur

- **STRIDE** : D, E.
- **Scénario** : une capture, une matrice, un classeur ou un relevé WinAudit construit pour
  déclencher un panic, une lecture hors bornes ou un débordement dans un lecteur.
- **Mesures** : lecteurs en Rust sans `unsafe`, validation champ par champ, fuzzing de chaque
  lecteur, refus avant toute modification de l'état.
- **Exigences** : EXI-SEC-002, EXI-SEC-005, EXI-SEC-006, EXI-SEC-007, EXI-SEC-019.

### MEN-005 — Fichier qui épuise la mémoire ou le disque

- **STRIDE** : D.
- **Scénario** : un fichier de quelques centaines d'octets qui déclare une feuille immense, une
  archive qui se décompresse en plusieurs gigaoctets, des compteurs au-delà de leur capacité.
- **Mesures** : bornes sur les feuilles XLSX et sur chaque entrée d'un projet, compteurs saturants.
- **Exigences** : EXI-SEC-004, EXI-SEC-005, EXI-SEC-009.

### MEN-006 — Projet `.lunar` piégé

- **STRIDE** : T, D.
- **Scénario** : une archive dont les noms d'entrées sortent du dossier d'extraction (« zip slip »),
  ou dont le manifeste annonce une taille fausse.
- **Mesures** : seules des entrées à noms fixes sont lues, aucun nom de l'archive ne sert de chemin,
  lecture bornée même quand l'annonce ment, schéma inconnu refusé.
- **Exigences** : EXI-SEC-006, EXI-SEC-009.

## Exports

### MEN-007 — Formule injectée dans un export CSV

- **STRIDE** : T, E.
- **Scénario** : un nom d'hôte, un label ou un champ de protocole commençant par `=`, `+`, `-` ou
  `@` arrive dans le tableur de l'analyste, qui l'exécute comme une formule.
- **Mesures** : toute cellule de texte est neutralisée à l'export, et rétablie à l'import.
- **Exigences** : EXI-SEC-010.

### MEN-008 — Contenu actif injecté dans la synthèse HTML

- **STRIDE** : T, I.
- **Scénario** : une donnée du relevé contenant du HTML ou du script s'exécute dans le navigateur
  de celui qui ouvre la synthèse.
- **Mesures** : toute donnée est échappée ; la page interdit tout chargement et tout script par sa
  politique de sécurité du contenu.
- **Exigences** : EXI-SEC-011.

### MEN-009 — Relevé altéré entre deux opérateurs

- **STRIDE** : T, R.
- **Scénario** : une matrice ou un projet est modifié après son export ; celui qui le reçoit ne peut
  pas le détecter.
- **Mesures** : aucune dans le produit. Les relevés ne sont ni signés ni scellés.
- **Exigences** : aucune. Risque résiduel : l'intégrité d'un relevé repose sur son canal de
  transmission (voir le [guide](guide.md#transmettre-un-relevé)).

## Poste de relevé

### MEN-010 — Lecture des données du relevé par un autre compte

- **STRIDE** : I.
- **Scénario** : un autre compte du poste lit ou prépare à l'avance les dossiers temporaires où
  LUNAR dépose une matrice pendant l'ouverture ou l'enregistrement d'un projet.
- **Mesures** : dossiers temporaires privés (`0700` sous Unix), à nom imprévisible, créés de façon
  exclusive et supprimés ensuite.
- **Exigences** : EXI-SEC-012. Risque résiduel : la configuration, les journaux et la sauvegarde
  automatique prennent les droits par défaut de la session, et ne sont pas chiffrés.

### MEN-011 — Bibliothèque de capture détournée sous Windows

- **STRIDE** : T, E.
- **Scénario** : une `wpcap.dll` déposée à côté de l'exécutable ou dans un dossier du `PATH` est
  chargée à la place de celle de Npcap.
- **Mesures** : chargement différé, par chemin complet depuis `System32\Npcap`, dépendances limitées
  à ce dossier et à `System32`.
- **Exigences** : EXI-SEC-013.

### MEN-012 — Privilèges excessifs pour capturer

- **STRIDE** : E.
- **Scénario** : faute de mieux, l'opérateur lance LUNAR en administrateur ; tout défaut d'un
  lecteur s'exploite alors avec tous les droits.
- **Mesures** : sous Linux, la capture ne demande que `CAP_NET_RAW` sur le binaire ; sans ce droit,
  LUNAR démarre, importe, et refuse la capture avec la commande à passer.
- **Exigences** : EXI-SEC-014.

### MEN-013 — Configuration de capture hors bornes

- **STRIDE** : D.
- **Scénario** : un fichier de configuration modifié ou un projet ouvert demande un tampon ou un
  canal démesuré, et la capture épuise la mémoire.
- **Mesures** : chaque paramètre est borné ; une configuration invalide laisse la précédente en
  place. Les champs du filtre BPF sont validés avant d'être appliqués.
- **Exigences** : EXI-SEC-008.

### MEN-014 — Journal absent, perdu ou altéré

- **STRIDE** : R.
- **Scénario** : après un incident, le journal ne permet pas de dire ce que LUNAR a fait, ou a été
  modifié.
- **Mesures** : lignes horodatées en UTC, rotation et rétention bornées, export en une archive.
- **Exigences** : EXI-SEC-016. Risque résiduel : le journal est un fichier de la session, sans
  protection d'intégrité ni envoi vers un collecteur.

## Chaîne de livraison

### MEN-015 — Archive altérée ou contrefaite

- **STRIDE** : S, T.
- **Scénario** : l'opérateur télécharge une archive modifiée, ou une archive qui ne vient pas de ce
  dépôt.
- **Mesures** : signature Sigstore et attestation de provenance de chaque archive et de chaque
  SBOM, vérifiées avant publication ; l'identité attendue du signataire est publiée ; le binaire
  Linux se reconstruit à l'identique depuis les sources.
- **Exigences** : EXI-SEC-017, EXI-SEC-021. Risque résiduel : la vérification demande un accès au
  journal public Sigstore ou une racine de confiance apportée à la main ; le binaire Windows n'est
  pas prouvé reproductible.

### MEN-016 — Dépendance compromise ou vulnérable

- **STRIDE** : T, E.
- **Scénario** : une version piégée d'un crate est publiée, ou une vulnérabilité est découverte dans
  un crate livré.
- **Mesures** : sources vendorisées et comparées à crates.io, chaque crate audité ou exempté
  nommément, avis RustSec lus par deux outils, dépendances inutilisées refusées, SBOM livré.
- **Exigences** : EXI-SEC-018. Risque résiduel : une exemption n'est pas un audit ; la plupart des
  crates sont aujourd'hui exemptés.

### MEN-017 — Chaîne de construction compromise

- **STRIDE** : T, E.
- **Scénario** : une action GitHub, un outil de CI ou un commit non relu modifie ce qui est
  construit, signé ou publié.
- **Mesures** : actions épinglées par SHA, outils téléchargés à version et SHA-256 fixés, jeton en
  lecture seule sauf pour les jobs qui signent ou publient, publication derrière une validation
  manuelle ; le binaire Linux publié est reconstruit par un second runner et comparé.
- **Exigences** : EXI-SEC-020, EXI-SEC-021. Risque résiduel : la branche `main` n'est pas protégée et les commits
  ne sont pas signés (voir les écarts du [plan](README.md#écarts-connus)).
