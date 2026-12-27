"""Vérifie la portée de l'unique exception de la comparaison stricte."""
import tempfile
import unittest
from collections import Counter
from pathlib import Path

from PIL import Image

from corpus import RULES_MENUS, compare


class RulesMaskTest(unittest.TestCase):
    def test_exact_bounds_and_references(self):
        names = {
            "apk_orig/menu_main_single_multiplayer_options_store.png",
            "apk_orig2/01_mainmenu.png",
            "apk_orig2/menu2.png",
        }
        self.assertEqual(RULES_MENUS, names)
        with tempfile.TemporaryDirectory() as folder:
            apk = Path(folder) / "apk.png"
            web = Path(folder) / "web.png"
            image = Image.new("RGB", (1920, 1080))
            image.save(apk)
            image.paste("white", (988, 524, 1492, 716))
            image.save(web)
            for name in names:
                result = compare(apk, web, [], name)
                self.assertTrue(result[0])
                self.assertEqual(result[2], 0)
            self.assertEqual(compare(apk, web, [], "apk_orig/menu2.png")[-1], 504 * 192)
            for point in [(987, 524), (1492, 715), (988, 523), (1491, 716)]:
                image.putpixel(point, (0, 0, 1))
            image.save(web)
            for name in names:
                result = compare(apk, web, [], name)
                self.assertFalse(result[0])
                self.assertEqual(result[-1], 4)
            image.putpixel((0, 0), (16, 1, 0))
            image.putpixel((1, 0), (1, 17, 1))
            image.save(web)
            counts = Counter()
            compare(apk, web, [], "apk_orig2/menu2.png", pixel_counts=counts)
            self.assertEqual(counts, {"compared": 1920 * 1080 - 504 * 192,
                                      "changed": 6, "one": 4, "large": 1})


if __name__ == "__main__":
    unittest.main()
