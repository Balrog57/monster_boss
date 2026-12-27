"""Chronomètre le démarrage et la disponibilité des cartes sur deux visites Chromium."""
import argparse
import time

from playwright.sync_api import sync_playwright

from web_smoke import wait_for_game_boot, wait_for_pack


def measure(page, url, visit):
    start = time.monotonic()
    wait_for_game_boot(page, url)
    boot = time.monotonic() - start
    wait_for_pack(page, "cards")
    cards = time.monotonic() - start
    sizes = page.evaluate("""() => {
        const sizes = {boot: 0, cards: 0, rules: 0};
        const groups = new Map();
        for (const [key, pack] of Object.entries(webManifest)) {
            for (const [path] of pack.parts)
                groups.set(new URL(path, document.baseURI).href, key);
        }
        for (const entry of performance.getEntriesByType('resource')) {
            const key = groups.get(entry.name);
            sizes[key === 'cards' || key === 'rules' ? key : 'boot'] += entry.transferSize;
        }
        return sizes;
    }""")
    print(f"{visit} : moteur {boot:.2f} s, cartes disponibles a {cards:.2f} s, "
          f"octets transferes {sizes}", flush=True)
    if sizes["rules"]:
        raise RuntimeError("Livrets telecharges avant ouverture de RULES")
    page.wait_for_timeout(2500)
    if len(page.screenshot()) < 50000:
        raise RuntimeError("Ecran titre vide")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--url", default="http://127.0.0.1:8090/")
    args = parser.parse_args()
    with sync_playwright() as pw:
        browser = pw.chromium.launch()
        tab = browser.new_page(viewport={"width": 1920, "height": 1080})
        for label in ("Premiere visite", "Retour"):
            measure(tab, args.url, label)
        browser.close()
