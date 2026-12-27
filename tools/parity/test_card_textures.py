"""Compare les textures du jeu aux planches de cartes de l'APK fourni."""
from pathlib import Path
import sys
import unittest

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import extract_apk_226 as apk


class CardTexturesTest(unittest.TestCase):
    def test_decoded_pixels_and_default_art(self):
        root = Path(apk.OUT_CARDS)
        originals = set()
        for path, folder in apk.card_atlases():
            sprites, fmt, width, height, data = apk.parse_atlas(path)
            self.assertEqual(fmt, 1 if folder in {"hidden", "playerchoice"} else 9, path)
            decode = apk.decode_rgba if fmt == 1 else apk.decode_rgba4444
            sheet = decode(data, width, height)
            for name, x, y, w, h in sprites:
                dest = root / folder / (name + ".webp")
                with self.subTest(texture=dest.name):
                    self.assertNotIn(dest, originals)
                    originals.add(dest)
                    face = sheet.crop((x, y, x + w, y + h))
                    if apk.is_premultiplied(face):
                        face = apk.unpremultiply(face)
                    with Image.open(dest) as stored:
                        self.assertEqual(stored.size, face.size)
                        self.assertTrue(stored.convert("RGBA").tobytes() == face.tobytes(),
                                        f"Pixels différents dans {dest.name}")
        self.assertEqual(len(originals), 189)
        aliases = set(root.rglob("*.webp")) - originals
        self.assertEqual(len(aliases), 8)
        for dest in aliases:
            first = dest.with_name(dest.stem + "a.webp")
            self.assertIn(first, originals)
            self.assertTrue(dest.read_bytes() == first.read_bytes(), dest.name)


if __name__ == "__main__":
    unittest.main()
