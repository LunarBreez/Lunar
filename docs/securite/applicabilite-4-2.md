# Matrice d'applicabilité IEC 62443-4-2

Pour chaque exigence de composant, ce que LUNAR en fait. LUNAR est une **application logicielle** :
les exigences communes (CR) et celles des applications (SAR) s'appliquent ; celles des équipements
embarqués (EDR), hôtes (HDR) et réseau (NDR) ne s'appliquent pas.

Les intitulés sont abrégés. En cas de doute sur un libellé ou sur une amélioration d'exigence (RE),
l'édition de la norme citée au contrat fait foi.

| Statut | Sens |
| --- | --- |
| Couvert | LUNAR le fait ; une exigence `EXI-SEC` et sa preuve sont citées |
| Délégué | Le poste de relevé le fournit ; c'est une hypothèse du [contexte](contexte.md) et une consigne du [guide](guide.md) |
| Sans objet | Le composant n'a pas la fonction visée ; la raison est donnée |
| Écart | Rien ne le couvre aujourd'hui |

## FR 1 — Identification et authentification

LUNAR n'a ni comptes ni interface distante : il tourne dans la session d'un opérateur déjà
authentifié par le système.

| Exigence | Objet | Statut | Justification |
| --- | --- | --- | --- |
| CR 1.1 | Authentification des utilisateurs humains | Délégué | Session du système d'exploitation |
| CR 1.2 | Authentification des processus et équipements | Sans objet | Aucune communication avec un autre composant |
| CR 1.3 | Gestion des comptes | Délégué | Aucun compte propre |
| CR 1.4 | Gestion des identifiants | Délégué | Aucun identifiant propre |
| CR 1.5 | Gestion des authentifiants | Sans objet | Aucun secret stocké ni par défaut |
| CR 1.7 | Robustesse des mots de passe | Délégué | Politique du système |
| CR 1.8 | Certificats PKI | Sans objet | Aucun certificat utilisé à l'exécution |
| CR 1.9 | Authentification par clé publique | Sans objet | Idem |
| CR 1.10 | Retour d'authentification masqué | Délégué | Écran de connexion du système |
| CR 1.11 | Tentatives de connexion infructueuses | Délégué | Idem |
| CR 1.12 | Bannière d'usage | Délégué | Idem |
| CR 1.14 | Authentification par clé symétrique | Sans objet | Aucune clé |

## FR 2 — Contrôle d'utilisation

| Exigence | Objet | Statut | Justification |
| --- | --- | --- | --- |
| CR 2.1 | Application des autorisations | Délégué | Un seul rôle, l'opérateur ; LUNAR ne demande aucun privilège hors capture (EXI-SEC-014) |
| CR 2.2 | Usage du sans-fil | Sans objet | Aucune fonction sans fil |
| SAR 2.4 | Code mobile | Sans objet | Aucun script, macro ni greffon ; la synthèse HTML produite est inerte (EXI-SEC-011) |
| CR 2.5 | Verrouillage de session | Délégué | Verrouillage de la session du système |
| CR 2.6 | Fin de session distante | Sans objet | Aucune session distante |
| CR 2.7 | Sessions concurrentes | Sans objet | Idem |
| CR 2.8 | Événements auditables | Couvert en partie | Journal de l'application (EXI-SEC-016) : démarrage, capture, imports, exports, erreurs. Ce n'est pas un journal d'audit de sécurité au sens de la norme |
| CR 2.9 | Capacité de stockage des journaux | Couvert | Rotation et rétention bornées (EXI-SEC-016) |
| CR 2.10 | Réponse aux échecs de journalisation | Écart | Un journal qui ne s'écrit plus n'arrête ni ne prévient |
| CR 2.11 | Horodatage | Couvert | Lignes horodatées en UTC (EXI-SEC-016) ; l'horloge est celle du poste |
| CR 2.12 | Non-répudiation | Écart | Aucune identité d'opérateur dans le journal ni dans un relevé (MEN-009, MEN-014) |

## FR 3 — Intégrité du système

| Exigence | Objet | Statut | Justification |
| --- | --- | --- | --- |
| CR 3.1 | Intégrité des communications | Sans objet | Aucune communication émise ; les trames écoutées sont des données non fiables (EXI-SEC-003) |
| SAR 3.2 | Protection contre le code malveillant | Délégué | Antivirus ou liste blanche du poste ; l'exécutable est unique et signé, donc simple à autoriser |
| CR 3.3 | Vérification des fonctions de sécurité | Couvert | Chaque contrôle de release est éprouvé sur un cas qu'il doit refuser (job `gardes`) ; tests des exigences à chaque push |
| CR 3.4 | Intégrité du logiciel et des informations | Couvert en partie | Livrables signés et attestés (EXI-SEC-017), Npcap chargé du dossier système (EXI-SEC-013). Écart : les relevés ne sont pas signés (MEN-009) et le binaire ne se vérifie pas lui-même |
| CR 3.5 | Validation des entrées | Couvert | EXI-SEC-002 à 011 |
| CR 3.6 | Sortie déterministe | Couvert | Un import refusé ne modifie rien (EXI-SEC-007) ; LUNAR ne pilote aucune sortie physique |
| CR 3.7 | Gestion des erreurs | Couvert | Pas de `unwrap`, `expect` ni `panic` dans le code livré (lints du workspace) ; messages destinés à l'opérateur local |
| CR 3.8 | Intégrité des sessions | Sans objet | Aucune session réseau |
| CR 3.9 | Protection des informations d'audit | Écart | Journal modifiable par la session (MEN-014) |

## FR 4 — Confidentialité des données

| Exigence | Objet | Statut | Justification |
| --- | --- | --- | --- |
| CR 4.1 | Confidentialité des informations | Délégué | Rien en transit. Au repos : chiffrement du disque du poste ; dossiers temporaires privés (EXI-SEC-012) |
| CR 4.2 | Persistance des informations | Couvert en partie | Dossiers temporaires supprimés après usage ; l'effacement des relevés et des journaux est une consigne du [guide](guide.md#retirer-lunar-dun-poste) |
| CR 4.3 | Usage de la cryptographie | Sans objet | Aucune cryptographie à l'exécution. La signature des livrables est celle de Sigstore |

## FR 5 — Flux de données restreints

| Exigence | Objet | Statut | Justification |
| --- | --- | --- | --- |
| CR 5.1 | Segmentation réseau | Couvert | Aucun port en écoute, aucun flux sortant, capture passive (EXI-SEC-001). La [matrice de flux](guide.md#matrice-de-flux) est vide |

## FR 6 — Réponse en temps utile aux événements

| Exigence | Objet | Statut | Justification |
| --- | --- | --- | --- |
| CR 6.1 | Accessibilité des journaux | Couvert | Fichiers texte lisibles, export en archive (EXI-SEC-016) |
| CR 6.2 | Surveillance continue | Écart | Aucune remontée vers un collecteur ; l'envoi irait contre la passivité, la collecte revient donc à un agent du poste |

## FR 7 — Disponibilité des ressources

| Exigence | Objet | Statut | Justification |
| --- | --- | --- | --- |
| CR 7.1 | Protection contre le déni de service | Couvert en partie | Entrées bornées (EXI-SEC-003, 004, 009). Écart : l'arrêt à 250 000 flux en capture n'a pas de test dédié (MEN-002) |
| CR 7.2 | Gestion des ressources | Couvert | EXI-SEC-004, 008, 009 |
| CR 7.3 | Sauvegarde | Couvert | Projets `.lunar`, sauvegarde automatique (EXI-SEC-015) |
| CR 7.4 | Restauration | Couvert | Reprise après arrêt brutal (EXI-SEC-015) |
| CR 7.6 | Paramètres réseau et sécurité | Couvert | Configuration de capture dans un fichier JSON lisible, enregistrée dans chaque projet |
| CR 7.7 | Fonctionnalité minimale | Couvert | Aucune émission, aucun service, aucun client réseau (EXI-SEC-001) ; dépendances inutilisées refusées (EXI-SEC-018) |
| CR 7.8 | Inventaire des composants | Couvert | SBOM CycloneDX signé par cible, à chaque release |
