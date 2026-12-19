#!/usr/bin/env bash
# Chaîne de construction : toute action GitHub tierce est épinglée par le SHA
# complet de son commit, jamais par un tag ou une branche, que son auteur peut
# déplacer. Une action du dépôt lui-même (`./…`) n'a pas de référence à
# épingler. Lancé par le job « Garde-fous de release » de la CI.
#
# Usage : check-actions-pinned.sh [dossier de workflows]
set -Eeuo pipefail

dir="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/.github/workflows}"
[[ -d "$dir" ]] || { echo "ÉCHEC : dossier introuvable : $dir" >&2; exit 1; }

shopt -s nullglob
files=("$dir"/*.yml "$dir"/*.yaml)
[[ "${#files[@]}" -gt 0 ]] || { echo "ÉCHEC : aucun workflow dans $dir" >&2; exit 1; }

status=0
count=0
for file in "${files[@]}"; do
  number=0
  while IFS= read -r line || [[ -n "$line" ]]; do
    number=$((number + 1))
    [[ "$line" =~ ^[[:space:]]*(-[[:space:]]+)?uses:[[:space:]]*([^[:space:]#]+) ]] || continue
    action="${BASH_REMATCH[2]}"
    action="${action%\"}"; action="${action#\"}"
    action="${action%\'}"; action="${action#\'}"
    count=$((count + 1))
    [[ "$action" == ./* ]] && continue
    if [[ ! "$action" =~ @[0-9a-f]{40}$ ]]; then
      echo "ÉCHEC : $file:$number : action non épinglée par SHA : $action" >&2
      status=1
    fi
  done <"$file"
done

[[ "$status" -eq 0 ]] || exit 1
echo "Actions épinglées : $count références dans ${#files[@]} workflows."
