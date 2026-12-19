# Sécurité du développement de LUNAR

Ce dossier applique à LUNAR la série IEC 62443, pour ce qui concerne un fournisseur de produit :

- l'**IEC 62443-4-1**, le cycle de développement sécurisé : comment LUNAR est développé, vérifié,
  publié et corrigé ;
- l'**IEC 62443-4-2**, les exigences techniques d'un composant : ce que LUNAR garantit une fois
  livré.

C'est un guide de mise en œuvre, pas une déclaration de conformité : LUNAR n'est ni évalué ni
certifié, et ce dépôt ne revendique ni niveau de sécurité (SL) ni niveau de maturité (ML). Les
identifiants de la norme (SM-6, CR 3.5…) servent à la traçabilité ; son texte fait foi.

| Document | Pratique | Contenu |
| --- | --- | --- |
| Cette page | SM | Plan de développement sécurisé : les huit pratiques, leurs preuves dans le dépôt, les écarts |
| [Contexte de sécurité](contexte.md) | SR-1 | Le produit, ses frontières de confiance, ce qu'il suppose du poste |
| [Modèle de menaces](menaces.md) | SR-2 | Menaces `MEN-nnn`, par frontière, méthode STRIDE |
| [Exigences de sécurité](exigences.md) | SR-3, SR-4 | Exigences `EXI-SEC-nnn`, chacune avec ses menaces et ses preuves |
| [Matrice d'applicabilité 4-2](applicabilite-4-2.md) | SM-3 | Chaque exigence de composant : couverte, déléguée, sans objet ou en écart |
| [Standard de codage](codage.md) | SI-1, SI-2 | Règles de codage, dérogations, liste de relecture |
| [Guide de sécurité](guide.md) | SG | Installer, durcir, exploiter et retirer LUNAR |
| [Politique de sécurité](../../SECURITY.md) | DM | Signaler une vulnérabilité, traitement, divulgation |

## Fil de traçabilité

```text
Contexte (frontières, hypothèses)
   -> Modèle de menaces          MEN-nnn
   -> Exigences de sécurité      EXI-SEC-nnn, rattachées à la 4-2 (FR, CR) ou à la 4-1
   -> Preuves                    tests, scripts de contrôle, cibles de fuzzing, jobs de CI
   -> Résultats                  runs de CI et de release, conservés par GitHub
   -> Guide de sécurité          hypothèses et consignes pour le poste
```

`script/ci/check-traceability.py` tient ce fil à chaque push : une exigence sans preuve, une preuve
qui ne désigne plus rien (test renommé, script supprimé, job retiré) ou une menace sans traitement
fait échouer la CI. `script/ci/check-traceability.py --matrix` écrit la matrice exigence, menaces,
preuves ; la CI la publie dans le résumé de chaque run.

## Les huit pratiques

Pour chaque pratique : ce qui est en place et où en trouver la preuve. Ce qui manque est regroupé
dans les [écarts connus](#écarts-connus).

### 1. Gestion de la sécurité (SM)

| Exigence | En place | Preuve |
| --- | --- | --- |
| SM-1 Processus | Ce plan, versionné avec le code | `docs/securite/` |
| SM-2 Responsabilités | Le mainteneur du dépôt tient tous les rôles : auteur, relecteur, validateur de release | Environnement `production` de GitHub |
| SM-3 Applicabilité | Composant de type application logicielle | [Matrice d'applicabilité](applicabilite-4-2.md) |
| SM-5 Périmètre | Ce dépôt : les quatre crates, les scripts, les workflows | `SECURITY.md`, « Périmètre » |
| SM-6 Intégrité des fichiers | Sources des dépendances commitées et comparées à crates.io ; `Cargo.lock` commité ; toolchain figée ; binaire Linux reproductible, reconstruit et comparé avant chaque publication (EXI-SEC-021) | `vendor/`, `script/vendor.sh --verify`, `rust-toolchain.toml`, `script/ci/check-reproducible-build.sh`, job `reproduction` de `release.yml` |
| SM-7 Environnement de développement | Runners éphémères de GitHub ; jeton en lecture seule par défaut ; actions épinglées par SHA ; outils de CI épinglés par version et SHA-256 ; compilation hors ligne depuis `vendor/` ; détection de secrets au push | `ci.yml`, `release.yml`, `script/ci/install-*.sh`, `script/ci/check-actions-pinned.sh` |
| SM-8 Clés privées | Aucune clé à protéger : signature Sigstore sans clé, liée à l'identité du workflow de release | `release.yml` |
| SM-9 Composants tiers | Registre cargo-vet, avis RustSec par deux outils, licences et sources contrôlées, dépendances inutilisées refusées | `supply-chain/`, `deny.toml`, jobs `audits`, `deny`, `udeps` |
| SM-10 Développement par un tiers | Sans objet : aucun sous-traitant | |
| SM-11 Problèmes de sécurité | Un défaut trouvé en développement est corrigé avec un test ou une entrée de régression, et noté « Sécurité » au changelog | `CHANGELOG.md`, `crates/lunar-flows-core/fuzz/regressions/` |

### 2. Exigences de sécurité (SR)

| Exigence | En place | Preuve |
| --- | --- | --- |
| SR-1 Contexte | Produit, frontières, hypothèses | [Contexte](contexte.md) |
| SR-2 Menaces | STRIDE par frontière, risques résiduels déclarés | [Modèle de menaces](menaces.md) |
| SR-3, SR-4 Exigences | Identifiées, vérifiables, rattachées et prouvées | [Exigences](exigences.md), `script/ci/check-traceability.py` |
| SR-5 Revue | Menaces et exigences se relisent dans la pull request qui les modifie | Modèle de pull request |

### 3. Sécurité dès la conception (SD)

| Principe | En place |
| --- | --- |
| Surface d'attaque minimale | Aucune émission, aucun port, aucun service, aucune mise à jour automatique (EXI-SEC-001) |
| Moindre privilège | Aucun privilège hors `CAP_NET_RAW` pour capturer (EXI-SEC-014) |
| Échec sûr | Une entrée refusée ne modifie rien (EXI-SEC-007) |
| Défense en profondeur | Langage sûr en mémoire, puis validation, puis bornes, puis fuzzing ; à la livraison, vendor, puis audits, puis signature, puis vérification avant publication |
| Séparation | Lecture des formats non fiables dans un crate sans `unsafe` ni interface (`lunar-flows-core`) ; logique d'interface sans fenêtre (`lunar-ui-logic`) |
| Cryptographie standard | Aucune à l'exécution ; signature par Sigstore |

### 4. Implémentation sécurisée (SI)

| Exigence | En place | Preuve |
| --- | --- | --- |
| SI-1 Revue | Pull request, liste de relecture, CI verte | Modèle de pull request |
| SI-2 Standard de codage | Règles tenues par clippy, `forbid(unsafe_code)` et les contrôles de dépendances | [Standard de codage](codage.md), `Cargo.toml` |

### 5. Vérification et validation (SVV)

| Exigence | En place | Preuve |
| --- | --- | --- |
| SVV-1 Tests des exigences | Chaque exigence cite ses tests | [Exigences](exigences.md), job `linux` |
| SVV-2 Tests des mesures | Chaque menace renvoie à une exigence prouvée ou à un risque résiduel | Job `tracabilite` |
| SVV-3 Tests de vulnérabilité | Cinq cibles de fuzzing bornées à chaque push ; entrées de régression versionnées ; avis RustSec | Jobs `fuzz`, `audits`, `deny` |
| SVV-3 Contrôles du binaire | Passivité, plancher glibc, chargement différé de Npcap ; chaque contrôle éprouvé sur un cas à refuser | Job `gardes`, `release.yml` |

### 6. Gestion des défauts (DM)

| Exigence | En place | Preuve |
| --- | --- | --- |
| DM-1 Réception | Signalement privé, français ou anglais | `SECURITY.md` |
| DM-2 Revue | Accusé de réception et qualification, délais indicatifs | `SECURITY.md` |
| DM-3 Évaluation | Avis RustSec relus à chaque push ; SBOM de chaque version pour savoir ce qui est livré | Jobs `audits`, `deny` ; fichiers `*.cdx.json` |
| DM-4 Traitement | Correctif dans la version suivante ; avis ignoré seulement avec sa raison | `deny.toml` |
| DM-5 Divulgation | Divulgation coordonnée, avis de sécurité GitHub | `SECURITY.md` |

### 7. Mises à jour de sécurité (SUM)

| Exigence | En place | Preuve |
| --- | --- | --- |
| SUM-1 Qualification | Un correctif passe toute la CI, puis la release à blanc | `ci.yml`, `release.yml` (lancement manuel) |
| SUM-2 Documentation | Entrées « Sécurité » du changelog, reprises dans l'application | `CHANGELOG.md`, menu Aide |
| SUM-3 Dépendances et système | Cibles et prérequis déclarés ; plancher glibc vérifié | `README.md`, `script/ci/check-binary-glibc-floor.sh` |
| SUM-4 Livraison | Archives et SBOM signés, attestés, vérifiés avant publication | EXI-SEC-017 |

### 8. Guides de sécurité (SG)

| Exigence | En place |
| --- | --- |
| SG-1 Défense en profondeur | [Guide](guide.md#ce-que-lunar-fait-pour-sa-propre-sécurité) |
| SG-2 Mesures attendues de l'environnement | [Guide](guide.md#ce-que-lunar-attend-du-poste) |
| SG-3 Durcissement | [Guide](guide.md#installer) |
| SG-4 Fin de vie | [Guide](guide.md#retirer-lunar-dun-poste) |
| SG-5 Exploitation | [Guide](guide.md#exploiter) |
| SG-6 Comptes | [Guide](guide.md#comptes) |
| SG-7 Revue | Le guide se relit dans la pull request qui change un fichier écrit, un droit demandé ou une hypothèse |

## Écarts connus

Ce qui manque au regard de la norme, par ordre d'importance. Un écart se ferme par une modification
du dépôt ou de ses réglages, et cette liste se met à jour dans la même pull request.

| Écart | Pratique ou exigence | Conséquence |
| --- | --- | --- |
| Le signalement privé de vulnérabilité n'est pas activé sur le dépôt GitHub | DM-1 | Le canal que décrit `SECURITY.md` ne s'ouvre pas : un déclarant n'a pas de voie privée |
| La branche `main` n'est pas protégée | SM-6, SI-1 | La relecture et la CI verte avant fusion ne sont pas imposées par la forge |
| Les commits et les tags ne sont pas signés | SM-6 | L'auteur d'un commit n'est pas prouvé (MEN-017) |
| Un seul mainteneur | SM-2, SVV-5 | Ni relecteur ni testeur indépendant de l'auteur |
| Aucun test d'intrusion | SVV-4 | Les protections n'ont été éprouvées que par leur auteur |
| Pas de délai cible de correction par gravité | DM-4, SUM-5 | Seuls l'accusé de réception et la qualification ont un délai |
| Le binaire Windows n'est pas prouvé reproductible ; l'image de build Linux n'est pas figée par le dépôt | SM-6, SM-7 | EXI-SEC-021 ne vaut que pour Linux, et pour une même image `ubuntu-22.04` de GitHub |
| La plupart des dépendances sont exemptées d'audit | SM-9 | Une exemption accepte un crate sans l'avoir relu (MEN-016) |
| Le fuzzing est borné à 90 s par cible, sans campagne continue | SVV-3 | Un défaut profond peut rester hors de portée |
| L'arrêt de la capture à 250 000 flux n'a pas de test | CR 7.1 | MEN-002 repose sur une relecture |
| La passivité n'est pas vérifiée sur le binaire Windows | CR 5.1 | EXI-SEC-001 ne vaut que pour Linux (MEN-003) |
| Les relevés ne sont ni signés ni scellés | CR 3.4, CR 2.12 | MEN-009 |
| Le journal n'est ni protégé ni collecté ; un échec d'écriture est silencieux | CR 2.10, CR 3.9, CR 6.2 | MEN-014 |
| Le guide de sécurité n'est pas dans l'archive livrée | SG | L'opérateur doit le lire dans le dépôt, à la version qu'il installe |
| Le processus n'a pas encore été audité | SM-12, SM-13 | Ce plan date de sa première rédaction ; rien ne prouve encore qu'il est tenu dans la durée |
