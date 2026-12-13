# Parité Godot et APK 2.2.6 au 13 décembre 2026

Branche `codex/parite-226-20261213`, départ `17ee43ce`, Godot 4.7.2. La parité reste partielle. Les écarts voulus sont conservés dans le menu et le réseau. Rules occupe la place de la boutique et le multijoueur passe par un salon.

## Parcours et référence

Contrôle | Preuve du 13 décembre | Limite ou écart
---|---|---
Soul Harvest, avant confirmation | Film `g2_t6.mp4`, dépôt vers 13,00 s, voile 13,80–14,02 s, cibles 14,50–14,80 s. Godot attend 0,8 s puis commence le bandeau. Les cartes partent à 1,4 s puis en décalé. L’aperçu à gauche passe devant la bulle et la première cible. Il ne reste plus en double dans la main. | Comparaison à 960 × 540 de la scène à trois âmes. La main garde un espace vide. Les héros et le plateau de test diffèrent du film. Départ des animations contrôlé dans le code, arrivée exacte de chaque carte à mesurer.
Soul Harvest, après confirmation | Essai Chromium avec trois âmes, temps entre reprise du traitement et pile vide de 6 052 et 6 047 ms. Test Godot `spell_choice_then_bar` réussi à 1, 2 et 3 âmes. Une âme évite le choix. Plusieurs âmes attendent la confirmation. | Dans `g3_c.mp4`, dépôt à 70,57 s et départ à 76,65 s. La mesure de 6,08 s concerne une autre séquence. La bande qui apparaît ensuite est la défausse. À 83 s on voit des salles et des sorts, dont Soul Harvest.
Défausse après le sort | À 960 × 540, les traits dorés occupent les lignes 148 et 348 dans la capture APK à 83 s et dans Chromium. Le clic sur la pile ouvre puis ferme le carrousel. Voir `after83.png` et `pile-players-choice/open.png`, `closed.png`. | Les quatre salles du test sont moins nombreuses que les cartes du film. Le temps de déploiement complet reste à comparer avec le même contenu.
Rejeu | 6 scénarios de base, 6 avec les paquets APK et 12 de base élargis. 2 941 contrôles concordants, zéro refus, initialisation identique pour les 24 traces. | Le rejeu suit les décisions enregistrées. Les décisions différées et passives restent détaillées dans les journaux.
IA | Les 49 désaccords de passe ont disparu après correction de la synchronisation du rejeu. Aucun désaccord mesuré dans les quatre séries. | Certaines fenêtres ne sont pas comparables. Voir le détail ci-dessous.
Tutoriel | 3/3 graines, 37/37 contrôles rejoués et 9/9 en exécution directe par graine. Test UI `tutorial` réussi. Dans Chromium, King Croak, défausse, trois constructions guidées, activation de Bottomless Pit, Assassin sur le mage adverse, blessure et retour au jeu libre. Voir les captures `tut/step050.png`, `step115.png`, `step127.png`, `step171.png`, `step190.png` et `step194.png`. Après la cinquième salle, les explications du LEVEL UP se terminent et le choix de King Croak apparaît. Sélection de Liger’s Den, captures 215 à 220. La session s’arrête après cette séquence du tutoriel. | Une seule trace distincte. La comparaison audiovisuelle de chaque écran avec une capture de l’APK reste à faire.
Solo Chromium | Export temporaire instrumenté en lecture seule, clics et glissés Playwright, vitesse rapide. Après correction du bouton PASS, fin au tour 7, siège 1 à 10 âmes, écran de défaite, zéro erreur console. | Un premier essai s'est bloqué au tour 2. Avant correction, pause et reprise ont permis de finir un autre essai au tour 8. Le test `ai_refresh` échouait avant correction et passe après. La retouche finale de l’aperçu a été vérifiée séparément.
Salon Chromium | `web_online_smoke.py`, scénario p2, deux profils. 78 s de préparation puis 315 s de jeu, tour 7, siège 0 vainqueur, aucun problème signalé. | Export après le patch de rejeu, avant les retouches de plateau. Les décisions non pilotées peuvent expirer et être reprises par le serveur. Les parties par extension sont détaillées séparément.
Sons | Les 42 WAV sont identiques aux données RIFF des WPK. Les deux MP3 correspondent octet par octet. Test `audio_parity` des appels de lecture. | Mixage, niveau sonore et synchronisation à l’écoute non vérifiés.
Rendu et animations | `apk_anims` couvre défausse, glisser, inclinaison, survol, ville et particules adverses. `apk_particles` et `shipped_menus` réussis. | Comparaison visuelle ciblée sur Soul Harvest. Aucune conclusion globale image par image.

Les tests isolés `shipped_menus` et `audio_parity` ont réussi leurs assertions, puis Godot a signalé respectivement 1 et 5 ressources encore utilisées à la fermeture. Une relance avec `--verbose` a terminé proprement. La cause de cet écart intermittent reste à établir.

## Accord de l’IA

Le dernier constructeur restait dans `activePlayer` pendant la révélation différée. Le rejeu lui demandait de passer jusqu’à huit fois de plus. Dans `debug-apk-packs.log`, s2-p2, séquence 145, l’index va de 2 à 9 pour deux sièges. Les activations proposées pour BMA038 et BMA009 correspondaient à ces sollicitations artificielles. Les anciens scores de 282/290 et 240/281 comptaient aussi les passes artificielles concordantes.

[Le rejeu](../src/frontend/godot/scripts/ApkParityTrace.gd#L809) s’arrête désormais à la fin de l’ordre des constructeurs. Les décisions de capacité enregistrées restent traitées par `_ai_flush_choices`. Le premier contrôle de Goldens vérifie que l’index reste à 2 pendant cette révélation. Aucun changement de stratégie de l’IA. Aucun état de partie modifié par les requêtes de comparaison.

Série | Traces | Passes concordantes | Ensembles utilisables concordants | Mesures concordantes, tous types | Indisponibilités signalées
---|---:|---:|---:|---:|---:
base | 6 | 78/78 | 2 185/2 185 | 5 066/5 066 | 143
apk-packs | 6 | 82/82 | 2 014/2 014 | 4 673/4 673 | 128
wide, dont s7-p4 | 12 | 238/238 | 6 004/6 004 | 13 670/13 670 | 334
tutorial-tut | 3 | 3/3 | 132/132 | 315/315 | 12

Une décision peut donner plusieurs mesures, dont la carte et son emplacement. Les 617 signalements incluent 44 exclusions de Téléportation (BMA053) du calcul des ensembles quand les fenêtres de héros diffèrent. Les 573 autres concernent des appels de capacité sans état comparable (partie terminée, phase, tour ou pile différents). Ils restent non vérifiés. Les rapports donnent le détail des étapes passives et des décisions sautées.

## Parties Chromium par extension

Chaque partie utilise la base avec une seule extension. En solo, le pilote Playwright clique, glisse une salle puis privilégie PASS. Une sonde de lecture dans une copie temporaire de l’export permet de vérifier les paquets, le tour, le résultat et le bandeau de fin à 640 × 360. En salon, deux clients Chromium à 960 × 540 jouent sur un serveur WebSocket local. Le serveur peut trancher à l’expiration des délais de 5 s et 1 s. La vitesse rapide sert uniquement à terminer les parties.

Extension | Solo contre IA | Salon à deux | Suffixe des preuves
---|---|---|---
Player’s Choice | Tour 10, siège 1 (dernier survivant) | Tour 8, siège 1, 308 s de jeu | `players-choice`
Hidden Heroes | Tour 7, siège 0 (dernier survivant) | Tour 8, siège 0, 268 s de jeu | `hidden-heroes`
The Next Level | Tour 7, siège 1 (10 âmes) | Tour 5, siège 0, 195 s de jeu | `next-level`
Crash Landing | Tour 11, siège 1 (dernier survivant) | Tour 5, siège 0, 173 s de jeu | `crash-landing`

Dans Crash Landing, la défausse de sort en début de partie a demandé deux clics supplémentaires pour sélectionner la première carte puis confirmer (`discard-spell.png`). Au tour 6, The Prince a proposé quatre choix. Le pilote a sélectionné une salle et un sort (`the-prince.png`).

Les quatre parties solo et les quatre salons ont un résultat et un écran de fin. Les quatre listes d’erreurs solo et les quatre listes de problèmes des salons sont vides. Les fichiers `solo-<suffixe>.log` et `online-<suffixe>.log` contiennent les résultats et les erreurs détectées. Les dossiers correspondants contiennent `chosen.png` et `final.png` pour le solo, `p2_0_packs.png` et les deux `p2_*_final.png` pour le salon. Une partie terminée ne garantit pas la sortie de chaque carte.

## Extensions

[Inventaire des 381 identifiants avec visuels et renvois aux tests](cartes-parite-226.md). Les quantités sont celles du catalogue. Les fichiers ont été décodés, sans validation esthétique exhaustive. Les 2 705 assertions de Goldens ont réussi. Le [relevé par carte](effets-parite-226.md) rattache les 96 identifiants de base et les 381 des extensions aux contrôles exécutés. Pour chacun des 182 héros, un test vérifie l’égalité en ville, le leurre vers le siège 1 et son exclusion après élimination. Les tests de moteur et les simulations ci-dessous complètent les parcours Chromium. Ils ne certifient pas toutes les interactions entre cartes.

Paquet | Identifiants / exemplaires | Visuels locaux | Effets et limites | Godot natif solo / salon, en tours
---|---:|---|---|---
Player’s Choice | 11 / 11 | 11 APK | Identifiants, quantités, XP des 7 boss et statistiques des 3 héros concordants. Hellcow couvert par le rejeu. Tests ciblés des 7 montées de niveau, de T.P.K. et des 3 héros. | 8 / 8
Hidden Heroes | 41 / 41 | 41 APK | 41 entrées dans le JSON malgré les 40 annoncées au menu. PV, âmes, blessures et quantités identiques. Aucune capacité propre dans le JSON APK. | 7 / 10
The Next Level | 115 / 161 | 115 wiki | 69/73 cartes hors héros observées dans les journaux de simulation, 9/13 boss montés de niveau. Doc Scarecrow, Dr. Timebender, Nicolius et Eclipse absents de ces journaux. | 7 / 9
Crash Landing | 33 / 45 | 33 wiki | 19/21 hors héros en simulation. Imperiatrix et Mando ont des tests ciblés mais aucune occurrence dans cette simulation. | 9 / 11
Tools of Hero-Kind | 25 / 26 | 25 APK hors export | 20 objets, 4 salles et 1 sort. Identifiants et quantités identiques. Tests des objets en isolation. Le jeton ToolsHeroKind ne prouve pas leur utilisation dans une partie APK. | Fermé, non joué
Rise of the Minibosses | 121 / 166 | 14 wiki, 107 provisoires | 77/79 hors héros et miniboss en simulation interne. Minotaur Catacombs et Kazanna non vus. 51 révélations, 109 promotions. | Fermé, non joué
Implements of Destruction | 29 / 29 | 28 wiki, Laser Drill provisoire | Catalogue conforme au fichier local. Effets complets en partie non vérifiés. | Fermé, non joué
Player’s Choice wiki | 6 / 6 | 6 wiki hors export | Complément distinct du paquet APK. Catalogue conforme au fichier local. Effets complets non vérifiés. | Fermé, non joué
Power-Up Pack | Aucun paquet local | Tuile uniquement | COMING SOON. Aucune carte à vérifier dans le catalogue. | Indisponible

Les cinq inventaires wiki ont les mêmes identifiants que les fichiers locaux d’extension. Les différences de contenu de The Next Level incluent les catégories de TNL062 et TNL063, les trésors de TNL100 et l’exemplaire unique de TNL114. Les [tests du livret](../src/frontend/godot/tests/goldens_tnl.gd#L195) justifient ces choix. Les classes et trésors de TNL097, TNL114 et RMB104 diffèrent aussi. Les tests de RMB014, RMB015 et RMB020 vérifient la révélation, le transfert et la dépense de pièces. La comparaison de ces cas avec une partie de référence reste ouverte. Aucun paquet supplémentaire n’a été ouvert.

## Reproduction

Le correctif Windows `monster-boss-oracle-2026-12-13.patch` a pour SHA-256 `0F8DA74CAEDA3A79DED30895C051887DD4D43FFDB24C9044D0CEA72419DE562D`. Il borne la recherche des cibles lors d’une seconde pose identique, retrouve les piles de Hellcow par identifiant d’exemplaire et traite le choix vide de Seducia lorsque l’annulation de l’IA est permise. Le premier cas utilise encore le numéro de carte. Le cas de plusieurs propriétaires simultanés reste à isoler.

Les fichiers `oracle-*.json` des quatre dossiers Windows `oracle-patch3-{base,apk-packs,wide,tutorial-tut}` ont été copiés seuls dans des dossiers neufs. Utiliser `APK_PARITY_OUT` par série puis `python tools/parity/apk.py --skip-gen`. Ajouter `--ai-agreement` pour les trois premières et `--tutorial --ai-agreement` pour la dernière, en laissant le programme ajouter le suffixe `-tut`.

Le solo natif par extension utilise `UiSmoke.tscn`, un siège humain piloté par le test et un adversaire IA. Le salon natif utilise deux clients Godot WebSocket sur localhost, contrôle le pack côté serveur, la reconnexion, les vues masquées et la concordance du résultat. Le même test refuse les paquets fermés. Les tests internes de cartes peuvent charger des données hors distribution. La liste publique de CardDB reste inchangée.

```powershell
godot --headless --path src/frontend res://godot/tests/Goldens.tscn -- --checks
godot --headless --path src/frontend res://godot/tests/OnlineTest.tscn -- --shipped-packs
foreach ($pack in 'players-choice','hidden-heroes','next-level','crash-landing') {
    godot --headless --path src/frontend res://godot/tests/UiSmoke.tscn -- --players=2 --humans=1 --games=1 --seed=21 "--sets=base,$pack"
}
foreach ($test in 'ai_refresh','spell_choice_then_bar','shipped_menus','tutorial','audio_parity','apk_anims','apk_particles') {
    godot --headless --path src/frontend res://godot/tests/UiSmoke.tscn -- "--only=$test"
}
```
