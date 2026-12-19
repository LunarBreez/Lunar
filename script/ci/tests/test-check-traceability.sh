#!/usr/bin/env bash
# Test de la traçabilité : prouve que le contrôle accepte un dépôt d'essai
# cohérent et qu'il REFUSE chaque rupture du fil exigence -> menace -> preuve.
# Le dépôt d'essai est fabriqué sur place, pour que le test ne dépende pas
# des exigences réelles. Lancé par le job « Traçabilité » de la CI.
set -Eeuo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
script="$(cd "$root/.." && pwd)/check-traceability.py"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

fail() {
  echo "ÉCHEC : $1" >&2
  exit 1
}

# Dépôt d'essai cohérent : deux exigences, deux menaces dont une en risque
# résiduel, une preuve de chaque forme.
fresh() {
  rm -rf "$work/repo"
  mkdir -p "$work/repo/docs/securite" "$work/repo/src" "$work/repo/script" \
    "$work/repo/crates/lunar-flows-core/fuzz/fuzz_targets" "$work/repo/.github/workflows"
  cd "$work/repo"
  cat >docs/securite/exigences.md <<'DOC'
# Exigences

### EXI-SEC-001 — Première

- **Énoncé** : le lecteur refuse une entrée hostile.
- **Rattachement** : FR 3 / CR 3.5.
- **Menaces** : MEN-001.
- **Preuves** : `test:src/lib.rs::refuse_une_entree_hostile` ; `fuzz:lecteur` ;
  `ci:ci.yml#linux`.

### EXI-SEC-002 — Seconde

- **Énoncé** : le binaire est contrôlé.
- **Rattachement** : pratique SM-7.
- **Menaces** : MEN-001.
- **Preuves** : `script:script/controle.sh`.
DOC
  cat >docs/securite/menaces.md <<'DOC'
# Menaces

### MEN-001 — Entrée hostile

- **Exigences** : EXI-SEC-001, EXI-SEC-002.

### MEN-002 — Non traitée

- **Exigences** : aucune. Risque résiduel : assumé.
DOC
  cat >src/lib.rs <<'RUST'
#[cfg(test)]
mod tests {
    #[test]
    fn refuse_une_entree_hostile() {}

    fn pas_un_test() {}
}
RUST
  printf '#!/bin/sh\n' >script/controle.sh
  chmod +x script/controle.sh
  : >crates/lunar-flows-core/fuzz/fuzz_targets/lecteur.rs
  printf 'jobs:\n  linux:\n    steps: []\n' >.github/workflows/ci.yml
}

accepted() {
  "$script" --root "$work/repo" >/dev/null 2>&1
}

# Remplace la première occurrence de $2 par $3 dans le fichier $1 ; échoue si
# le motif est absent, pour qu'un cas ne passe pas sans rien avoir cassé.
edit() {
  python3 - "$1" "$2" "$3" <<'PY'
import sys
path, old, new = sys.argv[1:]
text = open(path, encoding="utf-8").read()
if old not in text:
    sys.exit(f"motif absent de {path} : {old}")
open(path, "w", encoding="utf-8").write(text.replace(old, new, 1))
PY
}

fresh
accepted || fail "un dépôt cohérent doit être accepté"
"$script" --root "$work/repo" --matrix | grep -q '^| EXI-SEC-002 | Seconde | pratique SM-7 | MEN-001 |' ||
  fail "la matrice doit porter une ligne par exigence"

# --- Preuves qui ne désignent rien ----------------------------------------
fresh; edit src/lib.rs "fn refuse_une_entree_hostile" "fn renomme"
accepted && fail "un test renommé doit être refusé"

fresh; edit docs/securite/exigences.md "::refuse_une_entree_hostile" "::pas_un_test"
accepted && fail "une fonction sans #[test] doit être refusée"

fresh; edit docs/securite/exigences.md "src/lib.rs::" "src/absent.rs::"
accepted && fail "un fichier de test absent doit être refusé"

fresh; rm script/controle.sh
accepted && fail "un script supprimé doit être refusé"

fresh; chmod -x script/controle.sh
accepted && fail "un script non exécutable doit être refusé"

fresh; rm crates/lunar-flows-core/fuzz/fuzz_targets/lecteur.rs
accepted && fail "une cible de fuzzing supprimée doit être refusée"

fresh; edit .github/workflows/ci.yml "  linux:" "  autre:"
accepted && fail "un job retiré du workflow doit être refusé"

fresh; edit docs/securite/exigences.md "ci:ci.yml#linux" "ci:absent.yml#linux"
accepted && fail "un workflow absent doit être refusé"

# --- Exigences incomplètes -------------------------------------------------
fresh; edit docs/securite/exigences.md '- **Preuves** : `script:script/controle.sh`.' "- **Preuves** : à écrire."
accepted && fail "une exigence sans preuve doit être refusée"

fresh; edit docs/securite/exigences.md "- **Énoncé** : le binaire est contrôlé." ""
accepted && fail "une exigence sans énoncé doit être refusée"

fresh; edit docs/securite/exigences.md "- **Rattachement** : pratique SM-7." ""
accepted && fail "une exigence sans rattachement doit être refusée"

fresh; edit docs/securite/exigences.md "- **Menaces** : MEN-001.
- **Preuves** : \`script" "- **Preuves** : \`script"
accepted && fail "une exigence sans menace doit être refusée"

fresh; edit docs/securite/exigences.md "### EXI-SEC-002" "### EXI-SEC-001"
accepted && fail "un identifiant d'exigence en double doit être refusé"

# --- Menaces ---------------------------------------------------------------
fresh; edit docs/securite/exigences.md "- **Menaces** : MEN-001.
- **Preuves** : \`script" "- **Menaces** : MEN-009.
- **Preuves** : \`script"
accepted && fail "une menace inconnue doit être refusée"

fresh; edit docs/securite/menaces.md "aucune. Risque résiduel : assumé." "aucune."
accepted && fail "une menace sans exigence ni risque résiduel doit être refusée"

fresh; edit docs/securite/menaces.md "EXI-SEC-001, EXI-SEC-002" "EXI-SEC-001, EXI-SEC-007"
accepted && fail "une exigence inconnue citée par une menace doit être refusée"

fresh; edit docs/securite/menaces.md "### MEN-002" "### MEN-001"
accepted && fail "un identifiant de menace en double doit être refusé"

# --- Fichiers absents ou vides ---------------------------------------------
fresh; rm docs/securite/menaces.md
accepted && fail "un modèle de menaces absent doit être refusé"

fresh; printf '# Exigences\n' >docs/securite/exigences.md
accepted && fail "un fichier d'exigences vide doit être refusé"

# --- Le dépôt lui-même -----------------------------------------------------
cd "$root"
"$script" >/dev/null || fail "les exigences du dépôt doivent être tracées"

echo "OK : le contrôle de traçabilité accepte un fil complet et refuse chaque rupture."
