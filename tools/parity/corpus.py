"""Mesure brute du corpus fourni, indépendamment des seuils de régression."""
import argparse
from collections import Counter, defaultdict
from hashlib import sha256
import json
from pathlib import Path

from PIL import Image, ImageChops

from image_diff import PAIRS, REF, measure


def compare(apk, web, chrome):
    with Image.open(apk) as a, Image.open(web) as b:
        if a.size != b.size:
            raise ValueError(f"Résolutions différentes {apk} {a.size} {b.size}")
        fingerprint = sha256(b.convert("RGB").tobytes()).digest()
        identical = ImageChops.difference(a.convert("RGB"), b.convert("RGB")).getbbox() is None
    result = measure(str(apk), str(web), [], chrome)
    return identical, fingerprint, result["mean"], result["pct"], result["cell"], result["chrome"]


def report(folder, output, cycles):
    cfg = json.loads(Path(PAIRS).read_text(encoding="utf8"))
    labels = {"godot": "Historique", "diagnostic": "Complément", "replacement": "Remplacement"}
    totals = Counter()
    seen = set()
    rows = []
    matches = 0
    manifest = json.loads((folder / "frames.json").read_text(encoding="utf8"))
    frames, pixels = set(), set()
    groups = defaultdict(list)
    for pair in cfg["pairs"]:
        original = pair.get("godot") or pair.get("diagnostic")
        if original:
            groups[original].append(pair)
    repeated = {key: items for key, items in groups.items() if len(items) > 1}
    results = {}
    for pair in cfg["pairs"]:
        apk = pair["apk"]
        if apk in seen:
            raise ValueError(f"Doublon {apk}")
        seen.add(apk)
        kind, = [k for k in labels if pair.get(k)]
        shot = pair.get("sample", pair[kind])
        totals[kind] += 1
        path = folder / f"godot_{shot}.png"
        if kind == "replacement":
            with Image.open(Path(REF) / apk) as original, Image.open(path) as web:
                original.verify()
                web.verify()
            rows.append(f"| {apk} | {shot} | Remplacement | — | — | — | — | — | - |")
            continue
        frame = manifest[shot]
        if type(frame) is not int or frame < 0 or frame in frames:
            raise ValueError(f"Trame invalide ou partagée {shot} ({frame})")
        frames.add(frame)
        board = pair.get("kind") == "board" or pair[kind].startswith(("extra_", "gap_", "levelup_"))
        chrome = cfg["kinds"]["board"]["chrome"] if board else []
        same, fingerprint, mean, pct, cell, ui = compare(Path(REF) / apk, path, chrome)
        pixels.add(fingerprint)
        results[apk] = (frame, fingerprint, same)
        matches += same
        ui = "—" if ui is None else f"{ui:.2f}"
        rows.append(f"| {apk} | {shot} | {labels[kind]} | {mean:.2f} | {pct:.2f} | {cell:.2f} | {ui} | {'oui' if same else 'non'} | {frame} |")
    if totals != {"godot": 149, "diagnostic": 112, "replacement": 2}:
        raise ValueError(f"Inventaire APK 2.2.6 inattendu {totals}")

    lines = ["# Comparaison APK 2.2.6 et Chromium", "",
             f"Sur les 263 références, {matches}/261 images comparées sont identiques en RVB. "
             "Les deux écrans d’achat sont remplacés par la sélection gratuite des joueurs et des extensions.",
             "", "Les 149 contrôles historiques conservent leurs seuils dans image_diff.py. "
             "Les 112 comparaisons complémentaires incluent des états reconstitués. "
             "Les différences de cartes, de phase et de chronologie "
             "restent comprises dans les mesures. Une paire mesurée ne vaut pas validation.",
             "", "La moyenne, la pire case de la grille 12 × 7 et les zones fixes du plateau donnent les écarts "
             "absolus de luminosité sur 255. La colonne % indique la surface au-delà de 16 niveaux. "
             "Aucun masque ni redimensionnement. La colonne Identique compare tous les pixels en couleur.", "",
             "## Prises indépendantes", "",
             f"Les 261 paires utilisent {len(frames)} trames distinctes dans une exécution de Chromium. "
             f"Elles produisent {len(pixels)} images RVB distinctes. Un écran immobile peut donner des pixels "
             "identiques sur plusieurs trames. La colonne Trame indique le compteur de Godot.", ""]
    lines += ["## Groupes auparavant associés à une seule prise", "",
              "Les colonnes RVB comptent les contenus distincts de chaque côté. "
              "La dernière colonne compte les paires identiques pixel par pixel.", "",
              "| Ancienne prise | Références | RVB Android | Trames web | RVB web | Identiques |",
              "|---|---:|---:|---:|---:|---:|"]
    for key, items in repeated.items():
        android = set()
        for item in items:
            with Image.open(Path(REF) / item["apk"]) as img:
                android.add(sha256(img.convert("RGB").tobytes()).digest())
        ticks, images, equal = zip(*(results[item["apk"]] for item in items))
        lines.append(f"| `{key}` | {len(items)} | {len(android)} | {len(set(ticks))} | "
                     f"{len(set(images))} | {sum(equal)} |")
    lines.append("")
    failures = []
    if cycles:
        lines += ["## King Croak", "", "Les sept poses sont échantillonnées tous les 125 ms. "
                  "Les cinq poses de référence sont fixées à partir de la silhouette du personnage dans les prises Android. "
                  "Le plafond de 4,5 porte sur toute l’image. Ce test ne mesure pas la cadence réelle du navigateur.", "",
                  "| Prise Android | Pose web | Moyenne | Seuil respecté |", "|---|---:|---:|---|"]
        poses = [folder / f"godot_king_pose_{i}.png" for i in range(7)]
        fingerprints = set()
        for pose in poses:
            with Image.open(pose) as img:
                fingerprints.add(img.crop((349, 343, 897, 882)).convert("RGB").tobytes())
        if len(fingerprints) != 7:
            failures.append("Cycle incomplet")
        for i, index in enumerate((0, 2, 3, 6, 1), 1):
            apk = cycles / f"cycle{i}New.png"
            mean = compare(apk, poses[index], [])[2]
            if mean > 4.5:
                failures.append(apk.name)
            lines.append(f"| {apk.name} | {index} | {mean:.2f} | {'oui' if mean <= 4.5 else 'non'} |")
        lines.append("")
    lines += ["## Inventaire", "", "| APK | Capture web | Groupe | Moyenne | % | Pire case | Zones fixes | Identique | Trame |",
              "|---|---|---|---:|---:|---:|---:|---|---:|", *rows]
    output.write_text("\n".join(lines) + "\n", encoding="utf8")
    print(lines[2])
    if failures:
        raise SystemExit(", ".join(failures))
    return matches == 261


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--cycles", type=Path)
    parser.add_argument("--strict", action="store_true", help="Exiger l'identité RVB des 261 images")
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    passed = report(args.folder, args.output or args.folder / "corpus.md", args.cycles)
    if args.strict and not passed:
        raise SystemExit(1)
