# Boss Monster - Web (Godot 4)

Recréation de **Boss Monster: Master of the Dungeon** (APK 2.2.6) jouable dans le navigateur : solo contre l'IA
(2 à 4 joueurs, 2 à 6 avec Crash Landing), parties en ligne en salons (code de salle ou liste publique), sans boutique : tout est débloqué.
Le jeu de base est toujours inclus. En solo et en salon, le carrousel propose Player's Choice, Hidden Heroes, The Next Level, Crash Landing, Tools of Hero-Kind et Player's Choice Wiki.
Les onze cartes de Player's Choice et les six cartes de son complément wiki se sélectionnent séparément. À cinq ou six joueurs, il faut Crash Landing et aucun des deux paquets Player's Choice. Power-Up Pack reste indisponible comme dans l'APK. Rise of the Minibosses et Implements of Destruction sont retirées en entier, faute d’illustrations complètes. Le catalogue livré contient 327 cartes.
Client **Godot 4.7 Compatibility** (export Web, threads désactivés : aucun header COOP/COEP requis), pas de Node ni de base de données.
Consulter le [bilan de parité du 26 décembre](docs/matrice-parite-226.md) et l’[audit historique](AUDIT.md).

## Stack

- **Client** : Godot 4.7.2 Compatibility, viewport 1920×1080 (`src/frontend/project.godot`, `src/frontend/godot/`)
- **Moteur GDScript** : `src/frontend/godot/scripts/` (`Match`, `BossEngine`, `AI`, `CardDB`, UI `Main`/`BoardUI`...)
- **Serveur multijoueur** : Godot headless, WebSocket (`src/frontend/godot/server/`, protocole dans `PROTOCOL.md`), parties en mémoire
- **Assets** : `src/frontend/assets/` (cartes WebP, UI extraite de l'APK, audio, fonts) ; données de cartes : `src/frontend/godot/data/cards.json` (source unique)
- **Déploiement** : nginx (export statique) + conteneur serveur Godot derrière `/ws` (`deploy/`)

## Démarrage rapide

Prérequis : Godot 4.7.2 (variable `GODOT`, sinon `tools/godot_exe.py` cherche le chemin Windows par défaut puis `godot`), Python 3.

```bash
# 1. Jouer / éditer : ouvrir src/frontend/project.godot dans l'éditeur Godot 4.7 et lancer la scène principale
# 2. Exporter le client web (~57 Mo pck)
godot --headless --path src/frontend --import          # une fois, pour les class_name
godot --headless --path src/frontend --export-release Web godot/build_web/index.html
# 3. Ouvrir http://127.0.0.1:8090/ après le démarrage du serveur de salons.
# Ctrl+C arrête le jeu et le serveur local. Omettre --rooms pour le solo seul.
python tools/web_serve.py --rooms
```

Production : `docker compose -f deploy/docker-compose.yml up -d --build` (l'export est fait dans le build Docker, port 8090) ; voir `deploy/DEPLOYMENT.md`.

## Tests & outils

```bash
python tools/run_godot_tests.py          # suites Godot headless (goldens, coverage, soaks, online, ui smoke) ; c'est ce que lance la CI
python tools/parity/apk.py               # parité vs l'APK d'origine : LOCAL UNIQUEMENT (oracle .NET + apk-original/ non versionné, voir tools/parity/README.md)
python tools/verify_assets.py            # faces APK, assets UI, effectifs du set de base
python tools/merge_expansions.py         # fusionne les packs wiki dans cards.json + recalcule `implemented`
```

## Structure du repo

```
src/frontend/            projet Godot 4 (res:// = src/frontend/)
  godot/scripts/         moteur et UI (Match, BossEngine, AI, CardDB, BoardUI, Main...)
  godot/data/            cards.json (477 cartes)
  godot/server/          serveur multijoueur headless (+ ViewFilter : informations cachées)
  godot/tests/           suites Godot headless (lancées par tools/run_godot_tests.py)
  assets/                cartes WebP, UI, audio, fonts, pages des livrets de règles (versionnés)
deploy/                  Dockerfile (export + nginx), Dockerfile.server, docker-compose.yml, DEPLOYMENT.md
security/                SECURITY.md + .env.example (jamais de secret commité)
docs/                    règles, catalogue des cartes ; docs/reference/ (captures APK) est local et ignoré par git
tools/                   scripts Python (stdlib, Pillow pour l'art) : runners de tests/parité, extraction APK / wiki ; apk-oracle/ = oracle .NET
apk-original/            APK + décompilation (référence locale, ni versionné ni embarqué)
```

## Références

Règles : le C# décompilé de l'APK (`apk-original/`, via l'oracle `tools/apk-oracle/`), puis `docs/rules/rules.md`.
Extracteur d'APK : `tools/extract_apk_226.py`.
