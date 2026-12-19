## Objet

<!-- Ce que change cette pull request, et pourquoi. -->

## Sécurité

Liste de relecture de `docs/securite/codage.md`. Cochez ce qui est vérifié ; écrivez « sans objet »
en face de ce qui ne s'applique pas.

- [ ] Les entrées externes ajoutées ou modifiées sont validées (taille, type, format, bornes).
- [ ] Les erreurs sont traitées, sans panic et sans masquer la cause.
- [ ] Aucun nouveau code `unsafe`, ou il est justifié, minimal, commenté et testé.
- [ ] Les données écrites dans un export sont neutralisées pour l'outil qui l'ouvrira.
- [ ] Le journal reste sans contenu de paquet ni secret.
- [ ] Dépendance ajoutée ou mise à jour : `vendor/` et `supply-chain/` suivent, dans le même commit.
- [ ] Frontière de confiance, format lu ou chaîne de publication touchés : `docs/securite/menaces.md`
      et `docs/securite/exigences.md` sont à jour.
- [ ] Chaque exigence `EXI-SEC` touchée garde un test, et le commit cite son identifiant.
- [ ] `docs/securite/guide.md` dit toujours vrai (fichiers écrits, droits demandés, hypothèses).
- [ ] Écart fermé ou ouvert : la liste des écarts de `docs/securite/README.md` est à jour.

## Vérification

<!-- Commandes lancées et résultat ; ce qui n'a pas pu être vérifié. -->
