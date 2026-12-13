# Parité Godot et APK 2.2.6 au 13 décembre 2026

Branche `codex/parite-226-20261213`, départ `17ee43ce`, Godot 4.7.2. La parité reste partielle. Les écarts voulus sont conservés dans le menu et le réseau. Rules occupe la place de la boutique et le multijoueur passe par un salon.

## Parcours et référence

Contrôle | Preuve du 13 décembre | Limite ou écart
---|---|---
Soul Harvest, avant confirmation | Film `g2_t6.mp4`, dépôt vers 13,00 s, voile 13,80–14,02 s, cibles 14,50–14,80 s. Godot attend 0,8 s puis commence le bandeau. Les cartes partent à 1,4 s puis en décalé. L’aperçu à gauche passe devant la bulle et la première cible. Il ne reste plus en double dans la main. | Comparaison à 960 × 540 de la scène à trois âmes. La main garde un espace vide. Les héros et le plateau de test diffèrent du film. Départ des animations contrôlé dans le code, arrivée exacte de chaque carte à mesurer.
Soul Harvest, après confirmation | Essai Chromium avec trois âmes, temps entre reprise du traitement et pile vide de 6 052 et 6 047 ms. Test Godot `spell_choice_then_bar` réussi à 1, 2 et 3 âmes. Une âme évite le choix. Plusieurs âmes attendent la confirmation. | Dans `g3_c.mp4`, dépôt à 70,57 s et départ à 76,65 s. La mesure de 6,08 s concerne une autre séquence. Le sélecteur tardif à 80,8–81,9 s reste à reproduire.
Rejeu | 6 scénarios de base, 6 avec les paquets APK et 12 de base élargis. 2 941 contrôles concordants, zéro refus, initialisation identique pour les 24 traces. | Le rejeu suit les décisions enregistrées. Les décisions différées et passives restent détaillées dans les journaux.
IA | Ensembles de coups utilisables identiques sur 2 185 décisions de base et 2 014 avec paquets. | Accord sur les passes de 282/290 et 240/281. L’IA active parfois BMA038 ou BMA009 quand l’APK passe. Comparaison optionnelle de l’IA interrompue sur s7-p4, série élargie rejouée sans cette option.
Tutoriel | 3/3 graines, 37/37 contrôles rejoués et 9/9 en exécution directe par graine. Test UI `tutorial` réussi. | Une seule trace distincte. Parcours des écrans et voix du tutoriel non comparés intégralement dans Chromium.
Solo Chromium | Export temporaire instrumenté en lecture seule, clics et glissés Playwright, vitesse rapide. Après correction du bouton PASS, fin au tour 7, siège 1 à 10 âmes, écran de défaite, zéro erreur console. | Un premier essai s'est bloqué au tour 2. Avant correction, pause et reprise ont permis de finir un autre essai au tour 8. Le test `ai_refresh` échouait avant correction et passe après. La retouche finale de l’aperçu a été vérifiée séparément.
Salon Chromium | `web_online_smoke.py`, scénario p2, deux profils. 78 s de préparation puis 315 s de jeu, tour 7, siège 0 vainqueur, aucun problème signalé. | Export après le patch de rejeu, avant les retouches de plateau. Les décisions non pilotées peuvent expirer et être reprises par le serveur. Les essais Chromium par extension n'ont pas abouti. Voir les parties WebSocket ci-dessous.
Sons | Les 42 WAV sont identiques aux données RIFF des WPK. Les deux MP3 correspondent octet par octet. Test `audio_parity` des appels de lecture. | Mixage, niveau sonore et synchronisation à l’écoute non vérifiés.
Rendu et animations | `apk_anims` couvre défausse, glisser, inclinaison, survol, ville et particules adverses. `apk_particles` et `shipped_menus` réussis. | Comparaison visuelle ciblée sur Soul Harvest. Aucune conclusion globale image par image.

Les tests isolés `shipped_menus` et `audio_parity` ont réussi leurs assertions, puis Godot a signalé respectivement 1 et 5 ressources encore utilisées à la fermeture. Une relance avec `--verbose` a terminé proprement. La cause de cet écart intermittent reste à établir.

## Extensions

[Inventaire des 381 identifiants avec visuels et renvois aux tests](cartes-parite-226.md). Les quantités sont celles du catalogue. Les fichiers ont été décodés, sans validation esthétique exhaustive. Les 2 517 assertions de Goldens ont réussi. Une partie ou une occurrence dans un test ne garantit pas chaque branche d'effet.

Paquet | Identifiants / exemplaires | Visuels locaux | Effets et limites | Solo / salon, en tours
---|---:|---|---|---
Player’s Choice | 11 / 11 | 11 APK | Identifiants, quantités, XP des 7 boss et statistiques des 3 héros concordants. Hellcow couvert par le rejeu. Effets individuels à confirmer en jeu. | 8 / 8
Hidden Heroes | 41 / 41 | 41 APK | 41 entrées dans le JSON malgré les 40 annoncées au menu. PV, âmes, blessures et quantités identiques. Aucune capacité propre dans le JSON APK. | 7 / 10
The Next Level | 115 / 161 | 115 wiki | 69/73 cartes hors héros observées dans les journaux de simulation, 9/13 boss montés de niveau. Doc Scarecrow, Dr. Timebender, Nicolius et Eclipse absents de ces journaux. | 7 / 9
Crash Landing | 33 / 45 | 33 wiki | 19/21 hors héros en simulation. Imperiatrix et Mando ont des tests ciblés mais aucune occurrence dans cette simulation. | 9 / 11
Tools of Hero-Kind | 25 / 26 | 25 APK hors export | 20 objets, 4 salles et 1 sort. Identifiants et quantités identiques. Le jeton oracle ToolsHeroKind ne valide pas les effets des objets en jeu. | Fermé, non joué
Rise of the Minibosses | 121 / 166 | 14 wiki, 107 provisoires | 77/79 hors héros et miniboss en simulation interne. Minotaur Catacombs et Kazanna non vus. 51 révélations, 109 promotions. | Fermé, non joué
Implements of Destruction | 29 / 29 | 28 wiki, Laser Drill provisoire | Catalogue conforme au fichier local. Effets complets en partie non vérifiés. | Fermé, non joué
Player’s Choice wiki | 6 / 6 | 6 wiki hors export | Complément distinct du paquet APK. Catalogue conforme au fichier local. Effets complets non vérifiés. | Fermé, non joué
Power-Up Pack | Aucun paquet local | Tuile uniquement | COMING SOON. Aucune carte à vérifier dans le catalogue. | Indisponible

Les cinq inventaires wiki ont les mêmes identifiants que les fichiers locaux d’extension. Les différences de contenu de The Next Level incluent les catégories de TNL062 et TNL063, les trésors de TNL100 et l’exemplaire unique de TNL114. Les [tests du livret](../src/frontend/godot/tests/goldens_tnl.gd#L195) justifient ces choix. Les classes et trésors de TNL097, TNL114 et RMB104 diffèrent aussi. Les gains de pièces de RMB014, RMB015 et RMB020 sont à contrôler avec leurs conditions de déclenchement. Aucun paquet supplémentaire n’a été ouvert.

## Reproduction

Le correctif Windows `monster-boss-oracle-2026-12-13.patch` a pour SHA-256 `0F8DA74CAEDA3A79DED30895C051887DD4D43FFDB24C9044D0CEA72419DE562D`. Il borne la recherche des cibles lors d’une seconde pose identique, retrouve les piles de Hellcow par identifiant d’exemplaire et traite le choix vide de Seducia lorsque l’annulation de l’IA est permise. Le premier cas utilise encore le numéro de carte. Le cas de plusieurs propriétaires simultanés reste à isoler.

Les fichiers `oracle-*.json` des quatre dossiers Windows `oracle-patch3-{base,apk-packs,wide,tutorial-tut}` ont été copiés seuls dans des dossiers neufs. Utiliser `APK_PARITY_OUT` par série puis `python tools/parity/apk.py --skip-gen`. Ajouter `--ai-agreement` pour les deux premières et `--tutorial --ai-agreement` pour la dernière, en laissant le programme ajouter le suffixe `-tut`.

Le solo par extension utilise `UiSmoke.tscn`, un siège humain piloté par le test et un adversaire IA. Le salon utilise deux clients Godot WebSocket sur localhost, contrôle le pack côté serveur, la reconnexion, les vues masquées et la concordance du résultat. Le même test refuse les paquets fermés. Les tests internes de cartes peuvent charger des données hors distribution. La liste publique de CardDB reste inchangée.

```powershell
godot --headless --path src/frontend res://godot/tests/Goldens.tscn
godot --headless --path src/frontend res://godot/tests/OnlineTest.tscn -- --shipped-packs
foreach ($pack in 'players-choice','hidden-heroes','next-level','crash-landing') {
    godot --headless --path src/frontend res://godot/tests/UiSmoke.tscn -- --players=2 --humans=1 --games=1 --seed=21 "--sets=base,$pack"
}
foreach ($test in 'ai_refresh','spell_choice_then_bar','shipped_menus','tutorial','audio_parity','apk_anims','apk_particles') {
    godot --headless --path src/frontend res://godot/tests/UiSmoke.tscn -- "--only=$test"
}
```
