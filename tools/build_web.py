"""Export Godot Web en blocs immuables, sans réencoder les textures."""
import base64
import gzip
import hashlib
import io
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import zipfile

from godot_exe import godot_exe

ROOT = Path(__file__).resolve().parents[1]
PROJECT = ROOT / "src/frontend"
PACKS = {"cards": ("assets/apk_cards/", "assets/cards/"), "rules": ("assets/rules/",)}
MIB = 1024 * 1024


def export(mode, target):
    subprocess.run([godot_exe(), "--headless", "--path", str(PROJECT),
                    mode, "Web", str(target)], check=True)
    if not target.stat().st_size:
        raise RuntimeError(f"Export vide : {target}")


def textures(archive, prefixes):
    # La table .import et les textures compilées doivent toujours voyager ensemble.
    names = {path for path in archive.namelist() if path.startswith(prefixes)}
    if not names or not all(n.endswith(".import") for n in names):
        raise ValueError(f"Contenu inattendu : {prefixes}")
    files = names.copy()
    for path in names:
        refs = re.findall(rb'^path(?:\.\w+)?="res://([^"]+)"', archive.read(path), re.M)
        if not refs:
            raise ValueError(f"Texture introuvable : {path}")
        files.update(ref.decode() for ref in refs)
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w") as pack:
        for path in sorted(files):
            # Date fixe pour réutiliser les blocs même après un nouvel export.
            pack.writestr(zipfile.ZipInfo(path), archive.read(path))
    print(f"{prefixes} : {len(names)} images, {buf.tell()} octets")
    return buf.getvalue()


def chunks(out, data, size):
    parts = []
    for pos in range(0, len(data), size):
        part = data[pos:pos + size]
        digest = hashlib.sha256(part)
        name = f"blocks/{digest.hexdigest()}.bin"
        (out / name).write_bytes(part)
        compressed = gzip.compress(part, compresslevel=9, mtime=0)
        if len(compressed) < len(part):
            (out / (name + ".gz")).write_bytes(compressed)
        parts.append([name, "sha256-" + base64.b64encode(digest.digest()).decode()])
    return {"size": len(data), "step": size, "parts": parts}


def replace_once(text, old, new):
    if text.count(old) != 1:
        raise ValueError(f"Format de l'export Godot à vérifier : {old}")
    return text.replace(old, new)


def build(out):
    (out / "blocks").mkdir(exist_ok=True, parents=True)
    manifest = {}
    with tempfile.TemporaryDirectory() as tmp:
        full = Path(tmp) / "all.zip"
        export("--export-pack", full)
        with zipfile.ZipFile(full) as archive:
            for key, prefixes in PACKS.items():
                manifest[key] = chunks(out, textures(archive, prefixes), 2 * MIB)

    preset = PROJECT / "export_presets.cfg"
    original = preset.read_bytes()
    excludes = ",".join(p + "*" for group in PACKS.values() for p in group)
    boot = replace_once(original.decode(), 'exclude_filter="', f'exclude_filter="{excludes},')
    try:
        preset.write_bytes(boot.encode())
        export("--export-release", out / "index.html")
    finally:
        preset.write_bytes(original)

    for filename, step in [("index.pck", 2 * MIB), ("index.wasm", 6 * MIB)]:
        manifest[filename] = chunks(out, (out / filename).read_bytes(), step)
    # Seul le préchargeur Godot passe par le chargeur de blocs. Aucune
    # interception des autres fetch de la page ou de la connexion multijoueur.
    script = out / "index.js"
    hook = "return fetch(file).then(function (response) {"
    loader = (ROOT / "deploy/web_loader.js").read_text(encoding="utf-8")
    js = replace_once(script.read_text(encoding="utf-8"), hook,
                      "if (webAssets.has(file)) return webAssets.boot(file, tracker[file], raw);\n\t\t" + hook)
    script.write_bytes((loader + "\n" + js).encode())
    page = out / "index.html"
    html = replace_once(page.read_text(encoding="utf-8"), '<script src="index.js">',
                        '<script>const webManifest=' + json.dumps(manifest, separators=(",", ":"))
                        + ';</script>\n\t\t<script src="index.js">')
    page.write_bytes(html.encode())
    for filename in ("index.js", "index.wasm", "index.pck"):
        (out / (filename + ".gz")).write_bytes(gzip.compress((out / filename).read_bytes(), mtime=0))


if __name__ == "__main__":
    build(Path(sys.argv[1]).resolve())
