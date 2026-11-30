"""Vérifie les écrans de la maquette avant relecture.

Usage : python3 docs/maquette/verifier.py [fichier.html ...]
Sans argument, vérifie tous les écrans de docs/maquette/ecrans/ (sauf le modèle).
Repère ce que le navigateur cache : page en double, texte de l'assistant oublié dans le fichier,
caractères chinois, couleurs écrites en dur, socle non chargé.
"""

import re
import sys
from pathlib import Path

ECRANS = Path(__file__).parent / "ecrans"

CONTROLES = [
    ("une seule page HTML", lambda t: t.lower().count("<!doctype html>") == 1 and t.count("</html>") == 1),
    ("aucun texte d'assistant oublié", lambda t: not re.search(r"```|<tool_call>|</?think>|<arg_key>", t)),
    ("aucun caractère chinois", lambda t: not re.search(r"[一-鿿]", t)),
    ("aucune couleur en dur", lambda t: not re.search(r"#[0-9A-Fa-f]{3,8}\b|rgba?\(|hsla?\(", t)),
    ("socle chargé", lambda t: "../socle/config.js" in t and "../socle/socle.css" in t and "../socle/socle.js" in t),
    ("Tailwind en version fixée", lambda t: "cdn.tailwindcss.com/3.4.16" in t),
    ("en français", lambda t: 'lang="fr"' in t),
]


def verifier(fichier: Path) -> list[str]:
    texte = fichier.read_text(encoding="utf-8")
    return [nom for nom, ok in CONTROLES if not ok(texte)]


def main() -> int:
    fichiers = [Path(a) for a in sys.argv[1:]] or sorted(f for f in ECRANS.glob("*.html") if f.name != "_modele.html")
    echecs = 0
    for fichier in fichiers:
        problemes = verifier(fichier)
        echecs += bool(problemes)
        print(f"{'OK  ' if not problemes else 'ÉCHEC'} {fichier.name}" + "".join(f"\n      - manque : {p}" for p in problemes))
    return 1 if echecs else 0


if __name__ == "__main__":
    sys.exit(main())
