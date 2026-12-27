"""Mesure brute du corpus fourni, indépendamment des seuils de régression."""
import argparse
from collections import Counter, defaultdict
from hashlib import sha256
import json
from pathlib import Path

from PIL import Image, ImageChops

from image_diff import PAIRS, REF, measure


RULES_MENUS = frozenset({
    "apk_orig/menu_main_single_multiplayer_options_store.png",
    "apk_orig2/01_mainmenu.png",
    "apk_orig2/menu2.png",
})
# Main.gd, show_menu et dimensions natives de buttons/button.webp.
RULES_RECT = (988, 524, 504, 192)


def compare(apk, web, chrome, reference=None, *, pixel_counts=None):
    masks = [RULES_RECT] if reference in RULES_MENUS else []
    with Image.open(apk) as a, Image.open(web) as b:
        if a.size != b.size:
            raise ValueError(f"Résolutions différentes {apk} {a.size} {b.size}")
        fingerprint = sha256(b.convert("RGB").tobytes()).digest()
        diff = ImageChops.difference(a.convert("RGB"), b.convert("RGB"))
        for x, y, w, h in masks:
            if a.size != (1920, 1080):
                raise ValueError("Le masque RULES exige un rendu 1920 × 1080")
            diff.paste((0, 0, 0), (x, y, x + w, y + h))
        red, green, blue = diff.split()
        histogram = ImageChops.lighter(red, ImageChops.lighter(green, blue)).histogram()
        changed = sum(histogram[1:])
        if pixel_counts is not None:
            pixel_counts["compared"] += a.width * a.height - sum(w * h for _, _, w, h in masks)
            pixel_counts["changed"] += changed
            pixel_counts["one"] += histogram[1]
            pixel_counts["large"] += sum(histogram[17:])
    result = measure(str(apk), str(web), masks, chrome)
    return changed == 0, fingerprint, result["mean"], result["pct"], result["cell"], result["chrome"], changed


def report(folder, output, cycles):
    cfg = json.loads(Path(PAIRS).read_text(encoding="utf8"))
    labels = {"godot": "Historique", "diagnostic": "Complément", "replacement": "Remplacement"}
    totals = Counter()
    pixel_counts = Counter()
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
            rows.append(f"| {apk} | {shot} | Remplacement | — | — | — | — | — | — | - |")
            continue
        frame = manifest[shot]
        if type(frame) is not int or frame < 0 or frame in frames:
            raise ValueError(f"Trame invalide ou partagée {shot} ({frame})")
        frames.add(frame)
        board = pair.get("kind") == "board" or pair[kind].startswith(("extra_", "gap_", "levelup_"))
        chrome = cfg["kinds"]["board"]["chrome"] if board else []
        same, fingerprint, mean, pct, cell, ui, changed = compare(
            Path(REF) / apk, path, chrome, apk, pixel_counts=pixel_counts)
        pixels.add(fingerprint)
        results[apk] = (frame, fingerprint, same)
        matches += same
        ui = "—" if ui is None else f"{ui:.2f}"
        rows.append(f"| {apk} | {shot} | {labels[kind]} | {mean:.2f} | {pct:.2f} | {cell:.2f} | {ui} | {changed} | {'oui' if same else 'non'} | {frame} |")
    if not RULES_MENUS <= seen:
        raise ValueError("Référence du menu RULES manquante")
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
             "Chaque pixel différent sur au moins un canal RVB compte une fois. Aucun redimensionnement.",
             "", "Seul le bouton RULES est exclu des mesures (x 988 à 1491, y 524 à 715 inclus) sur "
             + ", ".join(sorted(RULES_MENUS)) + ".", "",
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
    lines += ["## Amplitude des écarts RVB", "",
              "Pour chaque pixel, le plus grand écart absolu des trois canaux détermine sa ligne. "
              "Toute valeur non nulle fait échouer la prise.", "",
              "| Écart maximal | Pixels |", "|---|---:|",
              f"| 0 | {pixel_counts['compared'] - pixel_counts['changed']} |",
              f"| 1 | {pixel_counts['one']} |",
              f"| 2 à 16 | {pixel_counts['changed'] - pixel_counts['one'] - pixel_counts['large']} |",
              f"| 17 à 255 | {pixel_counts['large']} |",
              f"| Total comparé | {pixel_counts['compared']} |", "",
              "## Inventaire", "", "| APK | Capture web | Groupe | Moyenne | % | Pire case | Zones fixes | Pixels différents | Identique | Trame |",
              "|---|---|---|---:|---:|---:|---:|---:|---|---:|", *rows]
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
