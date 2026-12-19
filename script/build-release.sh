#!/usr/bin/env bash
# Compilation release de LUNAR, reproductible : les mêmes sources donnent le
# même binaire, octet pour octet, quel que soit le dossier où le dépôt est
# cloné. C'est la commande de la release Linux et celle que rejoue
# script/ci/check-reproducible-build.sh.
#
# rustc inscrit dans le binaire les chemins absolus des sources (messages de
# panic) : ils sont ramenés à des préfixes fixes. Le reste tient au dépôt :
# toolchain figée, Cargo.lock, vendor/, graine de const-random
# (.cargo/config.toml).
#
# Ce que le script ne fixe pas : le système qui compile. L'éditeur de liens
# et les bibliothèques système liées (libpcap, GTK, X11) viennent de la
# machine ; la reproductibilité vaut pour une même image de build.
#
# Usage : build-release.sh [arguments de cargo build]
#   Le binaire est dans <CARGO_TARGET_DIR ou target>/release/lunar.
set -Eeuo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$root"

cargo_home="$(cd "${CARGO_HOME:-$HOME/.cargo}" && pwd -P)"
sysroot="$(rustc --print sysroot)"

flags=(
  "--remap-path-prefix=$root=/lunar"
  "--remap-path-prefix=$cargo_home=/cargo"
  "--remap-path-prefix=$sysroot=/rustc"
)
# RUSTFLAGS sépare ses arguments par des espaces : un chemin qui en contient
# donnerait des options tronquées, et un binaire non reproductible en silence.
for flag in "${flags[@]}"; do
  [[ "$flag" != *[[:space:]]* ]] ||
    { echo "ÉCHEC : chemin avec espace, incompatible avec RUSTFLAGS : $flag" >&2; exit 1; }
done
export RUSTFLAGS="${RUSTFLAGS:+$RUSTFLAGS }${flags[*]}"

cargo build --release --locked -p lunar "$@"
