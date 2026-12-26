"""Exporte la scène de test dans une copie temporaire et mesure les captures de Chromium."""
import base64
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time
from http.server import ThreadingHTTPServer

from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from godot_exe import godot_exe
import web_serve


def export(project):
    shutil.copytree(ROOT / "src/frontend", project, ignore=shutil.ignore_patterns(
        "build_web", "editor", "shader_cache", "exported"))
    for path, replacements in [
        ("project.godot", [("godot/scenes/Main.tscn", "godot/tests/CaptureScreens.tscn")]),
        ("export_presets.cfg", [("godot/tests/*,", ""), ('include_filter="godot/scripts',
            'include_filter="godot/tests/CaptureScreens.tscn,godot/tests/capture_screens.gd,godot/scripts')]),
    ]:
        file = project / path
        data = file.read_text(encoding="utf8")
        for old, new in replacements:
            if data.count(old) != 1:
                raise RuntimeError(f"Préréglage inattendu dans {path} pour {old}")
            data = data.replace(old, new)
        file.write_text(data, encoding="utf8")
    site = project / "godot/build_web"
    site.mkdir()
    subprocess.run([godot_exe(), "--headless", "--path", str(project), "--export-release",
                    "Web", str(site / "index.html")], check=True, timeout=600)
    return site


def capture(site, out):
    web_serve.Handler.root = str(site.resolve())
    os.environ["WEB_SERVE_QUIET"] = "1"
    chunks, errors, count = [], [], 0
    frames = {}
    done = False

    def receive(message):
        nonlocal done, count
        line = message.text
        if line.startswith("BM_FRAME "):
            _, name, number = line.split()
            if name in frames:
                errors.append(f"Double capture {name}")
            frames[name] = int(number)
        elif line.startswith("BM_PNG "):
            chunks.append(line[7:])
        elif line.startswith("BM_END "):
            name = line[7:]
            if not re.fullmatch(r"[a-zA-Z0-9_-]+", name):
                raise ValueError(name)
            data = base64.b64decode("".join(chunks), validate=True)
            chunks.clear()
            if not data.startswith(b"\x89PNG\r\n\x1a\n") or data[16:24] != bytes.fromhex("0000078000000438"):
                raise ValueError(f"PNG 1920x1080 attendu pour {name}")
            (out / f"godot_{name}.png").write_bytes(data)
            count += 1
            print(count, name, flush=True)
        elif line.startswith("ALL GODOT SCREENS CAPTURED: "):
            done = int(line.split()[-1]) == count and count > 0
        elif "ws://127.0.0.1:1/ws" in line and "ERR_UNSAFE_PORT" in line:
            # _online_menus simule explicitement un serveur absent sur le port 1.
            print("Serveur absent simulé", flush=True)
        elif message.type == "error" or "SCRIPT ERROR" in line:
            errors.append(line[:500])
            print(line[:500], flush=True)

    with ThreadingHTTPServer(("127.0.0.1", 0), web_serve.Handler) as server, sync_playwright() as pw:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            browser = pw.chromium.launch(headless=True)
            page = browser.new_page(viewport={"width": 1920, "height": 1080})
            page.on("console", receive)
            page.on("pageerror", lambda e: errors.append(str(e)))
            page.goto(f"http://127.0.0.1:{server.server_port}/")
            deadline = time.monotonic() + 2400
            while not done and not errors and time.monotonic() < deadline:
                page.wait_for_timeout(250)
            browser.close()
        finally:
            server.shutdown()
    (out / "frames.json").write_text(json.dumps(frames, indent=2), encoding="utf8")
    if len(set(frames.values())) != count or len(frames) != count:
        errors.append("Nombre de trames distinctes incorrect")
    if not done or errors or chunks:
        raise RuntimeError(f"Capture incomplète ({count}) {errors[:5]}")


if __name__ == "__main__":
    dest = ROOT / "docs/reference/web"
    dest.mkdir(parents=True, exist_ok=True)
    out = Path(tempfile.mkdtemp(prefix="chromium-", dir=dest))
    print(out, flush=True)
    with tempfile.TemporaryDirectory(prefix="bm-capture-") as tmp:
        capture(export(Path(tmp) / "project"), out)
    baseline = subprocess.call([sys.executable, str(Path(__file__).with_name("image_diff.py")),
                                "--check", f"--godot-dir=web/{out.name}", f"--tag={out.name}"])
    args = [sys.executable, str(Path(__file__).with_name("corpus.py")), str(out)]
    cycles = dest / "evidence226"
    if cycles.is_dir():
        args.extend(["--cycles", str(cycles)])
    corpus = subprocess.call(args)
    sys.exit(baseline or corpus)
