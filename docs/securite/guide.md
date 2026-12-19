# Guide de sécurité

Pratique SG de l'IEC 62443-4-1 : installer, utiliser et retirer LUNAR de façon sûre. Ce guide
s'adresse à celui qui prépare le poste de relevé et à l'opérateur. Il vaut pour la version du dépôt
où il se trouve.

## Ce que LUNAR fait pour sa propre sécurité

- **Il n'émet rien.** Le binaire Linux ne contient aucune primitive d'émission libpcap ni client
  HTTP ; c'est vérifié sur chaque binaire publié. Pas de mise à jour automatique, pas de télémétrie,
  aucun port en écoute.
- **Il se méfie de ce qu'il lit.** Captures, matrices, classeurs, labels, relevés WinAudit et
  projets sont validés et lus dans des bornes ; un fichier refusé ne modifie pas le relevé en
  cours. Les lecteurs sont fuzzés à chaque modification.
- **Il neutralise ce qu'il écrit.** Aucune cellule d'un export CSV n'est une formule ; la synthèse
  HTML n'exécute et ne charge rien.
- **Il ne demande aucun privilège**, hors le droit de capturer.
- **Il se reprend.** Le relevé en cours est sauvegardé automatiquement et proposé à la reprise
  après un arrêt brutal.
- **Il est livré signé**, avec l'inventaire de ses dépendances (SBOM).

Le détail et les preuves sont dans les [exigences](exigences.md).

## Ce que LUNAR attend du poste

LUNAR ne protège pas un poste compromis. Les mesures ci-dessous sont à la charge de celui qui
prépare le poste ; sans elles, le niveau de sécurité atteint est inférieur à ce que décrit la
[matrice d'applicabilité](applicabilite-4-2.md).

| Mesure | Raison |
| --- | --- |
| Poste dédié au relevé, système maintenu et à jour | LUNAR lit des données hostiles : un poste à tout faire élargit ce qu'un défaut expose |
| Session nominative protégée, verrouillage automatique | LUNAR n'authentifie personne |
| Chiffrement du disque | Relevés, sauvegarde automatique et journaux sont écrits en clair |
| Liaison par port miroir ou TAP à sens unique | La passivité du logiciel ne remplace pas celle du lien |
| Aucune autre interface du poste reliée à un réseau pendant un relevé | Le poste ne doit pas faire pont entre le réseau écouté et un autre |
| Antivirus ou liste blanche d'exécutables selon la politique du site | LUNAR est un exécutable unique et signé, simple à autoriser |
| Horloge juste | Elle date les journaux et les périodes de relevé |

## Installer

1. Télécharger l'archive, `SHA256SUMS`, et le fichier `.sigstore.json` de l'archive depuis la
   [release](https://github.com/LunarBreez/Lunar/releases).
2. Vérifier l'archive **avant** de l'extraire ; les commandes sont dans le
   [README](../../README.md#intégration-continue-et-versions). La signature doit désigner le
   workflow `release.yml` de ce dépôt, au tag de la version.
3. Sur un poste sans accès à Internet, faire cette vérification sur un poste connecté, puis
   transférer l'archive et `SHA256SUMS` par un support contrôlé et revérifier l'empreinte à
   l'arrivée (`sha256sum -c --ignore-missing SHA256SUMS`).
4. Extraire dans un dossier que seul un administrateur peut modifier.

Le binaire Linux est reproductible : qui ne veut pas s'en remettre à la signature peut le
reconstruire depuis les sources au tag de la version et comparer son empreinte à celle des notes
de release ([README](../../README.md#build-reproductible)).

### Droit de capture sous Linux

Ne lancez pas LUNAR avec `sudo`. Donnez au binaire le seul droit qu'il lui faut :

```bash
sudo setcap cap_net_raw=eip ./lunar
```

Ce droit vaut pour quiconque peut exécuter ce fichier : restreignez son exécution au groupe des
opérateurs (`chown root:<groupe> lunar && chmod 750 lunar`, avant le `setcap`). Sans ce droit,
LUNAR démarre et importe ; seule la capture est refusée.

### Capture sous Windows

La capture demande [Npcap](https://npcap.com/), à télécharger chez son éditeur. À l'installation,
l'option qui réserve Npcap aux administrateurs oblige à lancer LUNAR en administrateur : ne la
cochez que si la politique du site l'impose. LUNAR charge Npcap depuis `System32\Npcap` et de
nulle part ailleurs ; sans Npcap, il démarre et importe.

## Matrice de flux

| Sens | Protocole, port | Pair | Usage |
| --- | --- | --- | --- |
| Entrant, interface de capture | Toute trame, en écoute seule | Réseau écouté | Relevé |

Aucun flux sortant, aucun port en écoute. Aucune règle de pare-feu n'est à ouvrir pour LUNAR ; une
règle qui interdit toute sortie depuis le poste pendant un relevé est compatible avec lui.

Les seuls échanges entre processus sont locaux : serveur graphique (X11 ou XWayland) et dialogues
de fichiers du bureau.

## Fichiers écrits sur le poste

| Emplacement (Linux) | Emplacement (Windows) | Contenu |
| --- | --- | --- |
| `~/.config/fr.lunar/` | `%APPDATA%\fr.lunar\` | Configuration de capture (`capture_config.json`), projets récents |
| `~/.local/share/fr.lunar/` | `%APPDATA%\fr.lunar\` | Sauvegarde automatique du relevé en cours, `session.lock` |
| `~/.local/share/fr.lunar/logs/` | `%LOCALAPPDATA%\fr.lunar\logs\` | Journaux `lunar.log` et `DR_LUNAR_<date>.log` |
| Dossier temporaire du système | Dossier temporaire de l'utilisateur | `lunar_project_*`, le temps d'ouvrir ou d'enregistrer un projet |
| Là où l'opérateur les enregistre | Idem | Projets `.lunar`, exports CSV, HTML, PNG, archives de journaux |

Tous ces fichiers décrivent le réseau relevé : adresses, noms d'hôtes, protocoles. Les journaux
peuvent aussi contenir des chemins de fichiers et des noms d'interfaces. Aucun n'est chiffré par
LUNAR.

## Exploiter

- **Journaux.** Au plus 30 journaux de session et 5 fichiers tournés par nom sont gardés ; un
  fichier est tourné au démarrage au-delà de 500 000 octets. `RUST_LOG` change le niveau de détail.
  Le menu exporte les journaux en une archive. LUNAR n'envoie rien : si le site collecte les
  journaux des postes, c'est à son agent de lire ce dossier.
- **Sauvegarde.** La sauvegarde automatique protège d'un arrêt brutal, pas de la perte du poste :
  enregistrez le relevé en projet `.lunar` et sauvegardez-le selon la politique du site.
- **Fichiers reçus.** Un fichier venu d'ailleurs est lu avec les contrôles décrits plus haut. Un
  fichier qui fait planter LUNAR est un défaut de sécurité : signalez-le selon
  [SECURITY.md](../../SECURITY.md), sans le publier.
- **Mises à jour.** LUNAR ne se met pas à jour seul et ne prévient pas. Suivez les
  [releases](https://github.com/LunarBreez/Lunar/releases) et les avis de sécurité du dépôt ; seule
  la dernière version reçoit des correctifs.

### Transmettre un relevé

Un projet, une matrice ou une synthèse n'est ni chiffré ni signé : celui qui le reçoit ne peut pas
savoir s'il a été modifié en route. Transmettez-le par un canal qui protège sa confidentialité et
son intégrité, et joignez son empreinte (`sha256sum`) par un autre canal quand l'enjeu le demande.

Une synthèse HTML s'ouvre dans n'importe quel navigateur sans rien charger ni exécuter. Un export
CSV s'ouvre dans un tableur sans qu'une cellule soit prise pour une formule.

## Comptes

LUNAR n'a aucun compte, aucun mot de passe et aucun secret par défaut. Qui peut ouvrir la session
et exécuter le binaire peut tout faire dans LUNAR : la gestion des comptes est celle du poste.

## Retirer LUNAR d'un poste

1. Enregistrer ou transmettre les relevés à conserver.
2. Supprimer l'exécutable, ce qui retire aussi son droit de capture.
3. Supprimer les dossiers `fr.lunar` de la configuration, des données et des journaux, listés plus
   haut, pour chaque compte qui a lancé LUNAR.
4. Supprimer les projets et exports restés sur le poste, ainsi que tout dossier `lunar_project_*`
   resté dans le dossier temporaire après un arrêt brutal.
5. Sous Windows, désinstaller Npcap s'il ne sert à rien d'autre.

Une suppression ordinaire ne rend pas les données irrécupérables : sur un poste réaffecté,
l'effacement du disque suit la politique du site. Le chiffrement du disque en fait une formalité.
