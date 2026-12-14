#!/usr/bin/env python3
"""Lance les suites Godot headless, une par une, et echoue si un marqueur de succes manque ou si la sortie contient « SCRIPT ERROR ».

Godot sous Windows ne propage pas toujours le code de sortie : on verifie la sortie.
Usage : python tools/run_godot_tests.py      (env GODOT = chemin de l'executable, optionnel)
"""
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from godot_exe import godot_exe  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
T = "res://godot/tests/"
SOAK_ALL = "players-choice,players-choice-wiki,hidden-heroes,tools,tools-wiki,next-level,crash-landing,minibosses,iod"
SUITES = [
    ("goldens", T + "Goldens.tscn", "GOLDENS OK", []),
    ("coverage", T + "Coverage.tscn", "COVERAGE OK", []),
    ("soak", T + "Soak.tscn", "SOAK OK", []),
    ("soak APK decks", T + "Soak.tscn", "SOAK OK", ["--", "--sets=players-choice,hidden-heroes,tools", "--ship-all"]),
    # Mode livre (defaut de l'appli, CardDB.SHIPPED_SETS) ; les paquets fermes (minibosses, iod, tools, wiki) exigent `--ship-all` dans les soaks ci-dessous.
    ("soak shipped packs", T + "Soak.tscn", "SOAK OK", ["--", "--sets=players-choice,hidden-heroes,next-level,crash-landing", "--runs=3"]),
    ("soak The Next Level", T + "Soak.tscn", "SOAK OK", ["--", "--sets=next-level", "--runs=4"]),
    ("soak Minibosses", T + "Soak.tscn", "SOAK OK", ["--", "--sets=minibosses", "--runs=4", "--ship-all"]),
    ("soak Respawn + Dark Laboratory", T + "Soak.tscn", "SOAK OK", ["--", "--sets=minibosses", "--players=3", "--runs=1", "--seed=924676852", "--ship-all"]),
    ("soak Tools of Hero-Kind (wiki)", T + "Soak.tscn", "SOAK OK", ["--", "--sets=tools-wiki", "--runs=4", "--ship-all"]),
    ("soak Implements of Destruction (wiki)", T + "Soak.tscn", "SOAK OK", ["--", "--sets=iod,crash-landing", "--runs=4", "--ship-all"]),
    ("soak Player's Choice (wiki)", T + "Soak.tscn", "SOAK OK", ["--", "--sets=players-choice,players-choice-wiki", "--runs=4", "--ship-all"]),
    ("soak Crash Landing 5-6 players", T + "Soak.tscn", "SOAK OK", ["--", "--sets=crash-landing", "--players=5,6", "--runs=3"]),
    ("soak Crash Landing 5-6 players (Hidden Heroes, Tools)", T + "Soak.tscn", "SOAK OK", ["--", "--sets=crash-landing,hidden-heroes,tools", "--players=5,6", "--runs=2", "--ship-all"]),
    ("soak Crash Landing 5-6 players (The Next Level)", T + "Soak.tscn", "SOAK OK", ["--", "--sets=crash-landing,next-level", "--players=5,6", "--runs=2"]),
    ("soak Crash Landing 5-6 players (Minibosses)", T + "Soak.tscn", "SOAK OK", ["--", "--sets=crash-landing,minibosses", "--players=5,6", "--runs=2", "--ship-all"]),
    ("soak Crash Landing 5-6 players (Tools wiki, IOD)", T + "Soak.tscn", "SOAK OK", ["--", "--sets=crash-landing,tools-wiki,iod", "--players=5,6", "--runs=2", "--ship-all"]),
    ("soak TNL + variants", T + "Soak.tscn", "SOAK OK", ["--", "--sets=next-level,hard-wiki,choose-wiki,machinations-wiki", "--runs=3"]),
    ("soak Unlimited Lives", T + "Soak.tscn", "SOAK OK", ["--", "--sets=unlimited-wiki,machinations-wiki,hard-wiki", "--runs=3"]),
    ("soak all packs", T + "Soak.tscn", "SOAK OK", ["--", f"--sets={SOAK_ALL}", "--runs=3", "--ship-all"]),
    # Parties qui bouclaient sans fin (graines fixes) : Tomb of Terrors reprenant sa propre carte (le soak choisissait l'option 0), puis Respawn + Arcane Crypt.
    ("soak base sans heros ni salles", T + "Soak.tscn", "SOAK OK", ["--", "--sets=base", "--players=4", "--runs=1", "--seed=2017662297"]),
    ("soak graines bloquees", T + "Soak.tscn", "SOAK OK", ["--", f"--sets={SOAK_ALL}", "--players=4", "--runs=1", "--seed=1266755014", "--ship-all"]),
    ("soak graine Respawn + Arcane Crypt", T + "Soak.tscn", "SOAK OK", ["--", f"--sets={SOAK_ALL}", "--players=2", "--runs=1", "--seed=3204597387", "--ship-all"]),
    # Crash Landing a 6 : une phase de construction riche en sorts (5 passes par sort) epuisait la garde fixe de Match._drive_ai.
    ("soak graine Crash Landing 6 joueurs (garde IA)", T + "Soak.tscn", "SOAK OK", ["--", "--sets=crash-landing", "--players=6", "--runs=1", "--seed=3574345357"]),
    # Dark Laboratory + Omega : ApkAI._select_spell_to_discard (defausse de sort choisie dans les options).
    ("soak graine Dark Laboratory + Omega", T + "Soak.tscn", "SOAK OK", ["--", f"--sets={SOAK_ALL}", "--players=4", "--runs=1", "--seed=1058539585", "--ship-all"]),
    ("online", T + "OnlineTest.tscn", "ONLINE OK", []),
    ("ui smoke", T + "UiSmoke.tscn", "UISMOKE OK", []),
]


TIMEOUT_S = 300
TIMEOUT_BY_SUITE = {"ui smoke": 600}  # ~275-310 s a lui seul


def run(scene: str, args: list[str], timeout: int = TIMEOUT_S) -> tuple[str, bool]:
    p = subprocess.Popen([godot_exe(), "--headless", "--path", os.path.join(ROOT, "src", "frontend"), scene, *args],
                         stdout=subprocess.PIPE, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL)
    timed_out = False
    try:
        out, _ = p.communicate(timeout=timeout)
    except subprocess.TimeoutExpired:
        timed_out = True
        # On tue l'arbre de CE run seulement (un taskkill global tuerait aussi l'editeur / d'autres suites).
        if os.name == "nt":
            subprocess.run(["taskkill", "/F", "/T", "/PID", str(p.pid)], capture_output=True)
        else:
            p.kill()
        out, _ = p.communicate()
    return out.decode("utf-8", errors="replace"), timed_out


def main() -> int:
    failed = 0
    for label, scene, marker, args in SUITES:
        limit = TIMEOUT_BY_SUITE.get(label, TIMEOUT_S)
        out, timed_out = run(scene, args, limit)
        if not timed_out and marker in out and "SCRIPT ERROR" not in out:
            print(f"[godot] {label}: OK", flush=True)
            continue
        failed += 1
        print(f"[godot] {label}: ECHEC" + (f" - TIMEOUT after {limit} s" if timed_out else ""), flush=True)
        print("\n".join(out.splitlines()[-20:]), flush=True)
        print("\n".join([l for l in out.splitlines() if re.search(r"ERROR|ECHEC|SCRIPT", l)][:10]), flush=True)
    print(f"[godot] {len(SUITES) - failed}/{len(SUITES)} suites OK")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(errors="replace")  # console cp1252 : un U+FFFD dans la sortie d'une suite ne doit pas planter le rapport
    sys.exit(main())
