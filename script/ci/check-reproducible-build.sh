#!/usr/bin/env bash
# Preuve de reproductibilité du build : les fichiers suivis du dépôt, copiés
# dans un autre dossier et compilés une seconde fois, donnent le même binaire
# que la compilation sur place, octet pour octet. Les deux compilations
# partent de zéro, chacune dans son dossier de sortie : rien n'est partagé
# entre elles, hormis la toolchain et le système.
#
# Ce que le script prouve : le binaire ne dépend ni du chemin du dépôt, ni
# de l'heure, ni d'un tirage au hasard à la compilation. Ce qu'il ne prouve
# pas : qu'une autre machine, avec un autre éditeur de liens ou d'autres
# bibliothèques système, donnerait le même binaire.
#
# Usage : check-reproducible-build.sh
#   BUILD_SCRIPT : script de compilation, relatif à la racine du dépôt
#                  (défaut script/build-release.sh). Il doit écrire sous
#                  CARGO_TARGET_DIR.
#   ARTIFACT     : binaire produit, relatif à CARGO_TARGET_DIR
#                  (défaut release/lunar).
#   REPO_ROOT    : dépôt à éprouver (défaut : celui de ce script).
#   WORK_DIR     : dossier de travail à garder (défaut : temporaire, supprimé).
set -Eeuo pipefail

root="${REPO_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)}"
build="${BUILD_SCRIPT:-script/build-release.sh}"
artifact="${ARTIFACT:-release/lunar}"

fail() {
  echo "ÉCHEC : $1" >&2
  exit 1
}

[[ -x "$root/$build" ]] || fail "script de compilation introuvable ou non exécutable : $build"

if [[ -n "${WORK_DIR:-}" ]]; then
  work="$WORK_DIR"
  mkdir -p "$work"
else
  work="$(mktemp -d)"
  trap 'rm -rf "$work"' EXIT
fi
copy="$work/autre-chemin/depot"
rm -rf "$work/autre-chemin" "$work/sur-place" "$work/copie"
mkdir -p "$copy"

# Copie des fichiers suivis, tels qu'ils sont dans l'arbre de travail : ni
# target/, ni fichier ignoré, ni l'historique.
(cd "$root" && git ls-files -z | tar --null --files-from=- -cf -) | tar -xf - -C "$copy"

echo "Compilation sur place : $root"
(cd "$root" && CARGO_TARGET_DIR="$work/sur-place" "$root/$build")
echo "Compilation de la copie : $copy"
(cd "$copy" && CARGO_TARGET_DIR="$work/copie" "$copy/$build")

first="$work/sur-place/$artifact"
second="$work/copie/$artifact"
[[ -s "$first" ]] || fail "binaire absent après la compilation sur place : $artifact"
[[ -s "$second" ]] || fail "binaire absent après la compilation de la copie : $artifact"

sum_first="$(sha256sum "$first" | cut -d' ' -f1)"
sum_second="$(sha256sum "$second" | cut -d' ' -f1)"
echo "sur place : $sum_first"
echo "copie     : $sum_second"

if [[ "$sum_first" != "$sum_second" ]]; then
  differing="$(cmp -l "$first" "$second" 2>/dev/null | wc -l || true)"
  echo "tailles : $(stat -c %s "$first") et $(stat -c %s "$second") octets ; $differing octets diffèrent" >&2
  fail "le build n'est pas reproductible : deux compilations des mêmes sources donnent deux binaires"
fi
echo "Build reproductible : $artifact identique depuis deux dossiers ($sum_first)."
