# Contexte de sécurité du produit

Pratique SR-1 de l'IEC 62443-4-1 : ce que LUNAR est, où il tourne, ce qu'il suppose de son
environnement. Le [modèle de menaces](menaces.md) et les [exigences](exigences.md) en découlent.

## Le produit

LUNAR relève des matrices de flux réseau. Il écoute une interface ou lit des captures, agrège les
flux, les dessine, les étiquette et les exporte. Son usage visé est le relevé de flux sur un réseau
industriel, depuis un poste branché sur un port miroir ou une sonde passive (TAP).

| Élément | Valeur |
| --- | --- |
| Rôle au sens de la norme | Fournisseur de produit (parties 4-1 et 4-2) |
| Type de composant (4-2) | Application logicielle : exigences CR communes et SAR |
| Forme livrée | Un exécutable par cible, dans une archive signée ; pas d'installeur, pas de service |
| Cibles | Linux x86_64 (Ubuntu 22.04, glibc 2.35) et Windows 10/11 x86_64 |
| Utilisateurs | Un opérateur à la fois, sur sa session du poste de relevé |
| Mise à jour | Manuelle : nouvelle archive, vérifiée par l'opérateur ; aucune mise à jour automatique |

LUNAR n'est pas un équipement du système de contrôle : il n'en fait pas partie, n'en commande rien
et n'y est relié que par un flux entrant. Il n'a ni comptes, ni rôles, ni interface distante.

## Ce que LUNAR traite

- Des **trames** reçues en capture directe, donc émises par n'importe quel équipement du réseau
  écouté, attaquant compris.
- Des **fichiers** choisis par l'opérateur et à tenir pour non fiables : captures PCAP et PCAPNG,
  matrices CSV et XLSX, fichiers de labels CSV et XLSX, relevés WinAudit, projets `.lunar`.
- Ses **propres fichiers** : configuration de capture, journaux, sauvegarde automatique, dossiers
  temporaires.
- Des **exports** ouverts ensuite par d'autres outils : matrice et labels en CSV, synthèse HTML,
  graphe en PNG, projet `.lunar`, archive de journaux.

Un relevé est sensible : il décrit la topologie d'un réseau industriel (adresses IP et MAC, noms
d'hôtes, protocoles, ports). LUNAR ne garde pas le contenu des paquets, seulement les flux agrégés.

## Frontières de confiance

```text
  Réseau écouté            Poste de relevé (session de l'opérateur)
 ───────────────          ┌──────────────────────────────────────────────┐
  trames (entrant) ──────▶│ libpcap / Npcap ─▶ décodage ─▶ matrice, graphe│
  aucune émission  ◀──╳───│                                               │
                          │ fichiers importés ─▶ lecteurs ─▶ matrice      │
  Opérateur ─────────────▶│ interface (fenêtre locale)                    │
                          │ exports ─▶ tableur, navigateur, autre LUNAR   │
                          └──────────────────────────────────────────────┘
  Dépôt, CI, release ────▶ archive signée ─▶ vérification par l'opérateur
```

Quatre frontières sont franchies par des données non fiables :

1. le réseau écouté vers le décodage des trames ;
2. un fichier importé vers ses lecteurs ;
3. un export vers l'outil qui l'ouvre (tableur, navigateur) ;
4. la chaîne de construction vers le poste de l'opérateur.

L'opérateur et sa session sont de confiance. Un autre compte du même poste ne l'est pas.

## Hypothèses sur l'environnement

Ces hypothèses sont reprises dans le [guide de sécurité](guide.md), qui dit quoi faire pour les
tenir. Si l'une d'elles tombe, le niveau de sécurité atteint sur le terrain est inférieur à ce que
le produit sait faire.

| Hypothèse | Pourquoi LUNAR en dépend |
| --- | --- |
| Le poste de relevé est dédié, maintenu et à jour | LUNAR n'a pas de protection propre contre un poste compromis |
| La session de l'opérateur est authentifiée par le système | LUNAR n'authentifie personne |
| Le disque du poste est chiffré | Les relevés et les journaux sont écrits en clair |
| Le poste est relié au réseau écouté par un port miroir ou un TAP | La passivité du binaire ne remplace pas une liaison physiquement à sens unique |
| L'archive est vérifiée avant le premier lancement | Rien dans le binaire ne se vérifie lui-même |
| Sous Windows, Npcap vient de son éditeur et `System32` est intègre | LUNAR charge Npcap depuis ce dossier |
| L'horloge du poste est juste | Les journaux et les périodes de relevé en dépendent |

## Niveau de sécurité

Le niveau cible (SL-T) appartient à l'exploitant : il sort de l'analyse de risque de la zone où le
poste de relevé est déployé, et LUNAR ne le connaît pas. Ce dépôt ne déclare donc pas de niveau de
capacité (SL-C) global.

La [matrice d'applicabilité](applicabilite-4-2.md) donne à la place, exigence par exigence, ce que
LUNAR couvre, ce qu'il délègue au poste et ce qui manque. Elle permet à un intégrateur de comparer
LUNAR au SL-T de sa zone, par exigence fondamentale :

| Exigence fondamentale | Position de LUNAR |
| --- | --- |
| FR 1 Identification et authentification | Déléguée au système du poste |
| FR 2 Contrôle d'utilisation | Déléguée au système ; journal local sans protection d'intégrité |
| FR 3 Intégrité du système | Entrées validées et fuzzées, livrables signés ; relevés non signés |
| FR 4 Confidentialité des données | Déléguée au poste (chiffrement du disque) ; fichiers temporaires privés |
| FR 5 Flux de données restreints | Aucun flux sortant, aucun port en écoute : vérifié sur le binaire |
| FR 6 Réponse en temps utile aux événements | Journal exportable ; pas de remontée vers un SIEM |
| FR 7 Disponibilité des ressources | Entrées bornées, sauvegarde automatique et reprise |

## Hors périmètre

- La sécurité du réseau écouté et de ses équipements.
- Le durcissement du poste de relevé, décrit comme hypothèse et non fourni.
- Npcap, libpcap, le serveur graphique et le système : tiers, hors de ce dépôt.
- Les builds non officiels et les forks modifiés.
