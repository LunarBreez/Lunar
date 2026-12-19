#!/usr/bin/env bash
# Test de l'épinglage des actions : prouve que le contrôle accepte des
# workflows épinglés par SHA et qu'il REFUSE un tag, une branche, un SHA
# abrégé ou une action sans référence. Lancé par le job « Garde-fous de
# release » de la CI.
set -Eeuo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
script="$(cd "$root/.." && pwd)/check-actions-pinned.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

fail() {
  echo "ÉCHEC : $1" >&2
  exit 1
}

sha="3d3c42e5aac5ba805825da76410c181273ba90b1"

# Écrit un workflow d'une étape `uses:` et dit si le contrôle l'accepte.
accepted() {
  rm -rf "$work/wf"
  mkdir -p "$work/wf"
  printf 'jobs:\n  essai:\n    steps:\n      %s\n' "$1" >"$work/wf/essai.yml"
  "$script" "$work/wf" >/dev/null 2>&1
}

accepted "- uses: actions/checkout@$sha # v7.0.1" || fail "un SHA complet doit être accepté"
accepted "- uses: \"actions/checkout@$sha\"" || fail "un SHA complet entre guillemets doit être accepté"
accepted "- uses: ./.github/actions/locale" || fail "une action du dépôt doit être acceptée"
accepted "- name: sans action" || fail "une étape sans action doit être acceptée"

accepted "- uses: actions/checkout@v7" && fail "un tag doit être refusé"
accepted "- uses: actions/checkout@main" && fail "une branche doit être refusée"
accepted "- uses: actions/checkout@${sha:0:12}" && fail "un SHA abrégé doit être refusé"
accepted "- uses: actions/checkout" && fail "une action sans référence doit être refusée"
accepted "uses: org/depot/.github/workflows/w.yml@v1" && fail "un workflow réutilisable sur tag doit être refusé"

# Un seul écart suffit, même entouré de références correctes.
mkdir -p "$work/mixte"
cat >"$work/mixte/a.yml" <<WORKFLOW
jobs:
  a:
    steps:
      - uses: actions/checkout@$sha
      - uses: actions/cache@v4
      - uses: actions/checkout@$sha
WORKFLOW
"$script" "$work/mixte" >/dev/null 2>&1 && fail "un écart parmi des références correctes doit être refusé"

# Dossier vide ou absent : le contrôle ne doit pas réussir sans rien lire.
mkdir -p "$work/vide"
"$script" "$work/vide" >/dev/null 2>&1 && fail "un dossier sans workflow doit être refusé"
"$script" "$work/absent" >/dev/null 2>&1 && fail "un dossier absent doit être refusé"

# Les workflows du dépôt passent le contrôle.
"$script" >/dev/null || fail "les workflows du dépôt doivent être épinglés"

echo "OK : le contrôle d'épinglage accepte les SHA complets et refuse le reste."
