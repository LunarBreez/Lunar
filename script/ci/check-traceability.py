#!/usr/bin/env python3
"""Traçabilité des exigences de sécurité : chaque exigence a une preuve qui
existe, chaque menace a une exigence ou un risque résiduel assumé.

Lit docs/securite/exigences.md et docs/securite/menaces.md et refuse :

  - une exigence (`### EXI-SEC-nnn`) sans preuve, sans rattachement ou sans
    menace ;
  - une preuve qui ne désigne rien : test introuvable dans son fichier,
    script absent ou non exécutable, cible de fuzzing absente, job absent du
    workflow ;
  - une menace (`### MEN-nnn`) citée sans exister, ou qui n'est couverte par
    aucune exigence sans être déclarée « risque résiduel » ;
  - un identifiant en double.

Formes de preuve, entre accents graves dans la ligne « Preuves » d'une
exigence :

    test:<fichier.rs>::<nom_du_test>
    script:<chemin>
    fuzz:<cible>
    ci:<workflow.yml>#<job>

Le contrôle porte sur l'existence des preuves, pas sur leur valeur : qu'un
test prouve bien l'exigence reste une affaire de relecture.

Usage : check-traceability.py [--root <dépôt>] [--matrix]
  --matrix écrit la matrice exigence -> menaces -> preuves en Markdown.
"""

import argparse
import os
import re
import sys
from pathlib import Path

REQUIREMENTS = "docs/securite/exigences.md"
THREATS = "docs/securite/menaces.md"
FUZZ_TARGETS = "crates/lunar-flows-core/fuzz/fuzz_targets"
WORKFLOWS = ".github/workflows"

REQUIREMENT_HEADING = re.compile(r"^### (EXI-SEC-\d{3})\b\s*[:—-]?\s*(.*)$")
THREAT_HEADING = re.compile(r"^### (MEN-\d{3})\b\s*[:—-]?\s*(.*)$")
REQUIREMENT_ID = re.compile(r"\bEXI-SEC-\d{3}\b")
THREAT_ID = re.compile(r"\bMEN-\d{3}\b")
PROOF = re.compile(r"`((?:test|script|fuzz|ci):[^`]+)`")
FIELD = re.compile(r"^- \*\*([^*]+?)\*\*\s*:\s*(.*)$")
RESIDUAL = "risque résiduel"


def sections(path, heading):
    """Découpe un fichier en sections `(identifiant, titre, ligne, corps)`.

    Une section court de son titre au prochain titre de niveau 1 à 3.
    """
    found = []
    current = None
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        match = heading.match(line)
        if match:
            current = [match.group(1), match.group(2).strip(), number, []]
            found.append(current)
        elif re.match(r"^#{1,3} ", line):
            current = None
        elif current is not None:
            current[3].append(line)
    return [(ident, title, number, "\n".join(body)) for ident, title, number, body in found]


def fields(body):
    """Champs `- **Nom** : valeur` d'une section, lignes de suite comprises."""
    result = {}
    name = None
    for line in body.splitlines():
        match = FIELD.match(line)
        if match:
            name = match.group(1).strip().lower()
            result[name] = match.group(2)
        elif name is not None and line.startswith("  "):
            result[name] += "\n" + line
        elif line.strip():
            name = None
    return result


def proof_error(root, proof):
    """Message d'erreur si la preuve ne désigne rien, `None` sinon."""
    kind, _, target = proof.partition(":")
    if kind == "test":
        file, separator, name = target.partition("::")
        if not separator or not re.fullmatch(r"\w+", name):
            return "forme attendue : test:<fichier.rs>::<nom_du_test>"
        source = root / file
        if not source.is_file():
            return f"fichier introuvable : {file}"
        text = source.read_text(encoding="utf-8")
        if not re.search(rf"#\[test\]\s*(?:#\[[^\]]*\]\s*)*fn {name}\(", text):
            return f"aucun test `{name}` dans {file}"
        return None
    if kind == "script":
        script = root / target
        if not script.is_file():
            return f"script introuvable : {target}"
        if not os.access(script, os.X_OK):
            return f"script non exécutable : {target}"
        return None
    if kind == "fuzz":
        if not re.fullmatch(r"\w+", target):
            return "forme attendue : fuzz:<cible>"
        if not (root / FUZZ_TARGETS / f"{target}.rs").is_file():
            return f"cible de fuzzing introuvable : {target}"
        return None
    workflow, separator, job = target.partition("#")
    if not separator or not re.fullmatch(r"[\w-]+", job):
        return "forme attendue : ci:<workflow.yml>#<job>"
    file = root / WORKFLOWS / workflow
    if not file.is_file():
        return f"workflow introuvable : {workflow}"
    if not re.search(rf"^  {re.escape(job)}:\s*$", file.read_text(encoding="utf-8"), re.M):
        return f"aucun job `{job}` dans {workflow}"
    return None


def duplicates(items):
    """Identifiants présents plus d'une fois, dans l'ordre du fichier."""
    seen = set()
    twice = []
    for ident, *_ in items:
        if ident in seen and ident not in twice:
            twice.append(ident)
        seen.add(ident)
    return twice


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--root", default=Path(__file__).resolve().parents[2], type=Path)
    parser.add_argument("--matrix", action="store_true")
    args = parser.parse_args()
    root = args.root

    errors = []
    for file in (REQUIREMENTS, THREATS):
        if not (root / file).is_file():
            print(f"ÉCHEC : {file} introuvable", file=sys.stderr)
            return 1

    requirements = sections(root / REQUIREMENTS, REQUIREMENT_HEADING)
    threats = sections(root / THREATS, THREAT_HEADING)
    if not requirements:
        errors.append(f"{REQUIREMENTS} : aucune exigence (### EXI-SEC-nnn)")
    if not threats:
        errors.append(f"{THREATS} : aucune menace (### MEN-nnn)")
    for ident in duplicates(requirements):
        errors.append(f"{REQUIREMENTS} : {ident} défini plusieurs fois")
    for ident in duplicates(threats):
        errors.append(f"{THREATS} : {ident} défini plusieurs fois")

    threat_ids = {ident for ident, *_ in threats}
    requirement_ids = {ident for ident, *_ in requirements}
    covered = set()
    rows = []

    for ident, title, number, body in requirements:
        where = f"{REQUIREMENTS}:{number} : {ident}"
        entry = fields(body)
        for name in ("énoncé", "rattachement"):
            if not entry.get(name, "").strip():
                errors.append(f"{where} : champ « {name} » absent ou vide")
        cited = THREAT_ID.findall(entry.get("menaces", ""))
        if not cited:
            errors.append(f"{where} : aucune menace citée (champ « Menaces »)")
        for threat in cited:
            if threat not in threat_ids:
                errors.append(f"{where} : menace inconnue {threat}")
            covered.add(threat)
        proofs = PROOF.findall(entry.get("preuves", ""))
        if not proofs:
            errors.append(f"{where} : aucune preuve (champ « Preuves »)")
        for proof in proofs:
            problem = proof_error(root, proof)
            if problem:
                errors.append(f"{where} : preuve `{proof}` : {problem}")
        attachment = entry.get("rattachement", "").strip().rstrip(".")
        rows.append((ident, title, attachment, cited, proofs))

    for ident, _title, number, body in threats:
        where = f"{THREATS}:{number} : {ident}"
        entry = fields(body)
        treatment = entry.get("exigences", "")
        for requirement in REQUIREMENT_ID.findall(treatment):
            if requirement not in requirement_ids:
                errors.append(f"{where} : exigence inconnue {requirement}")
        residual = RESIDUAL in treatment.lower()
        if ident not in covered and not residual:
            errors.append(
                f"{where} : couverte par aucune exigence et non déclarée « {RESIDUAL} »"
            )

    if errors:
        for error in errors:
            print(f"ÉCHEC : {error}", file=sys.stderr)
        return 1

    if args.matrix:
        print("| Exigence | Intitulé | Rattachement | Menaces | Preuves |")
        print("| --- | --- | --- | --- | --- |")
        for ident, title, attachment, cited, proofs in rows:
            shown = "<br>".join(f"`{proof}`" for proof in proofs)
            print(f"| {ident} | {title} | {attachment} | {', '.join(cited)} | {shown} |")
    else:
        proofs = sum(len(row[4]) for row in rows)
        print(
            f"Traçabilité : {len(rows)} exigences, {proofs} preuves, "
            f"{len(threats)} menaces dont {len(threat_ids - covered)} sans exigence "
            "(risque résiduel déclaré)."
        )
    return 0


if __name__ == "__main__":
    sys.exit(main())
