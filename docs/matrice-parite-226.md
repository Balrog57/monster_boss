# Parité Godot et APK 2.2.6 au 13 décembre 2026

Branche `codex/parite-226-20261213`, départ `17ee43ce`, Godot 4.7.2. La parité reste partielle. Les écarts voulus sont conservés dans le menu et le réseau. Rules occupe la place de la boutique et le multijoueur passe par un salon.

## Parcours et référence

Contrôle | Preuve du 13 décembre | Limite ou écart
---|---|---
Soul Harvest, avant confirmation | Film `g2_t6.mp4`, dépôt vers 13,00 s, voile 13,80–14,02 s, cibles 14,50–14,80 s. Godot attend 0,8 s puis commence le bandeau. Les cartes partent à 1,4 s puis en décalé. L’aperçu à gauche passe devant la bulle et la première cible. Il ne reste plus en double dans la main. | Comparaison à 960 × 540 de la scène à trois âmes. La main garde un espace vide. Les héros et le plateau de test diffèrent du film. Départ des animations contrôlé dans le code, arrivée exacte de chaque carte à mesurer.
Soul Harvest, après confirmation | Essai Chromium avec trois âmes, temps entre reprise du traitement et pile vide de 6 052 et 6 047 ms. Test Godot `spell_choice_then_bar` réussi à 1, 2 et 3 âmes. Une âme évite le choix. Plusieurs âmes attendent la confirmation. | Dans `g3_c.mp4`, dépôt à 70,57 s et départ à 76,65 s. La mesure de 6,08 s concerne une autre séquence. La bande qui apparaît ensuite est la défausse. À 83 s on voit des salles et des sorts, dont Soul Harvest.
Défausse après le sort | À 960 × 540, les traits dorés occupent les lignes 148 et 348 dans la capture APK à 83 s et dans Chromium. Le clic sur la pile ouvre puis ferme le carrousel. Voir `after83.png` et `pile-players-choice/open.png`, `closed.png`. | Les quatre salles du test sont moins nombreuses que les cartes du film. Le temps de déploiement complet reste à comparer avec le même contenu.
Rejeu | 6 scénarios de base, 6 avec les paquets APK et 12 de base élargis. 2 941 contrôles concordants, zéro refus, initialisation identique pour les 24 traces. | Le rejeu suit les décisions enregistrées. Les décisions différées et passives restent détaillées dans les journaux.
IA | 24 870 mesures concordantes, dont 10 908 ensembles de coups utilisables. Les 27 traces couvrent tous les appels de capacité consignés. | Zéro mesure indisponible sur ce corpus. Les autres graines ne sont pas couvertes.
Tutoriel | 3/3 graines, 37/37 contrôles rejoués et 9/9 directs par graine. Les 19 étapes UI passent sans saut. APK 2.2.6 sous BlueStacks et Godot dans Chromium suivis jusqu’au LEVEL UP de King Croak. | Une seule trace distincte pour les trois graines. Après le LEVEL UP, Chromium propose Liger’s Den. Dans les prises APK t52 et post, le plateau affiche déjà Adventure Phase et reste au même état. Cause non établie.
Solo Chromium | Export temporaire instrumenté en lecture seule, clics et glissés Playwright, vitesse rapide. Après correction du bouton PASS, fin au tour 7, siège 1 à 10 âmes, écran de défaite, zéro erreur console. | Un premier essai s'est bloqué au tour 2. Avant correction, pause et reprise ont permis de finir un autre essai au tour 8. Le test `ai_refresh` échouait avant correction et passe après. La retouche finale de l’aperçu a été vérifiée séparément.
Salon Chromium | `web_online_smoke.py`, scénario p2, deux profils. 78 s de préparation puis 315 s de jeu, tour 7, siège 0 vainqueur, aucun problème signalé. | Export après le patch de rejeu, avant les retouches de plateau. Les décisions non pilotées peuvent expirer et être reprises par le serveur. Les parties par extension sont détaillées séparément.
Sons | 42 WAV et 2 MP3 contrôlés directement dans l’APK. Hachages SHA-256 identiques pour les 44 fichiers. Tests des appels, des six catégories de salles, des 15 boss APK et des limites du mélangeur. | La capture Android ne contient pas de piste sonore. Latence de sortie, volume perçu et superposition réelle entre les deux appareils non mesurés.
Rendu et animations | Échelle et positions du carrousel corrigées. Les tests de glisser, de défausse, de survol, de ville et de particules passent. Les contrôles visuels incluent les étapes du tutoriel et Soul Harvest. | Les écarts de couleur et de temps restent mesurables. Voir le relevé ci-dessous.

Les tests isolés pouvaient quitter en pleine lecture de la musique et d’une voix. Le nettoyage final arrête les lectures. Les relances de `boss_carousel`, `boss_flip`, `spell_drop_parity` et `audio` se terminent sans avertissement. La campagne `extras` a réussi en 313,8 s avant les derniers ajouts de tests audio et de nettoyage. Les ajouts ont été vérifiés séparément.

## Accord de l’IA

Le dernier constructeur restait dans `activePlayer` pendant la révélation différée. Le rejeu lui demandait de passer jusqu’à huit fois de plus. Dans `debug-apk-packs.log`, s2-p2, séquence 145, l’index va de 2 à 9 pour deux sièges. Les activations proposées pour BMA038 et BMA009 correspondaient à ces sollicitations artificielles. Les anciens scores de 282/290 et 240/281 comptaient aussi les passes artificielles concordantes.

[Le rejeu](../src/frontend/godot/scripts/ApkParityTrace.gd) s’arrête désormais à la fin de l’ordre des constructeurs. Les décisions de capacité enregistrées restent traitées par `_ai_flush_choices`. Le premier contrôle de Goldens vérifie que l’index reste à 2 pendant cette révélation. La priorité des coups reste inchangée. Aucun état de partie modifié par les requêtes de comparaison.

Série | Traces | Passes concordantes | Ensembles utilisables concordants | Mesures concordantes, tous types | Indisponibilités signalées
---|---:|---:|---:|---:|---:
base | 6 | 78/78 | 2 319/2 319 | 5 334/5 334 | 0
apk-packs | 6 | 82/82 | 2 136/2 136 | 4 917/4 917 | 0
wide, dont s7-p4 | 12 | 238/238 | 6 309/6 309 | 14 280/14 280 | 0
tutorial-tut | 3 | 3/3 | 144/144 | 339/339 | 0

Une décision peut donner plusieurs mesures. Le fichier `rejeu.csv` vérifie, pour chaque trace, que le nombre d’ensembles mesurés est égal au nombre d’appels `abilityChoices` de l’oracle. Le rejeu suit encore les décisions enregistrées. Les étapes passives et les décisions différées sont détaillées dans les rapports.

Les 617 signalements de la révision 4635f621 sont résolus comme suit.

- Les 573 appels de capacité ajoutent 573 comparaisons de coups utilisables et 573 comparaisons de coups retenus. Le rejeu conserve les fenêtres des sièges sans héros et l’état avant révélation ou fin du tour. Pour les pioches de Liger’s Den et Recycling Center, la réponse à la capacité reste ouverte même si le sort a quitté la pile. Ce dernier point corrige deux propositions injustifiées de Bottomless Pit et Zombie Prison dans apk-packs s3-p3, étapes 99 et 727.
- Les 44 signalements de Téléportation concernaient des ensembles déjà comptés. La comparaison conserve désormais BMA053 dans les deux ensembles. La fin de parcours d’un héros précède la désignation du suivant. La distinction appartient au rejeu et ne modifie pas les contrôles humains.

## Comparaison directe du tutoriel

L’archive contient les captures APK 1 920 × 1 080, leurs versions à 640 × 360, les images de Chromium et `rendu.csv`. Les valeurs ci-dessous sont les moyennes des différences absolues par canal RVB sur 255. Les zones sont indiquées dans le CSV. Le redimensionnement de l’APK et le décalage entre les prises influencent ces valeurs.

Étape | APK / Chromium | Observation
---|---|---
Boss | bossapk / 025 avant et après | La carte de King Croak était trop petite. Les échelles de CarrouselHorizontalComponent.cs donnent 114 % au centre, 64 %, 61 % et 58 % sur les côtés. Écart sur la carte de 41,51 avant correction puis 11,08 sur le nouvel export.
Défausse | t06 / 043 et t09 / 050 | Même main de sept cartes et mêmes choix Liger’s Den et Zombie Attack. Écarts sur la rangée de 13,89 puis 14,85.
Construction | t15 / 057, t18 / 071, t22 / 089 | Construction Zone, Golem Factory puis Bottomless Pit. Avant chaque pose, écarts plein écran de 8,18, 7,85 et 9,17.
Aventure | t24 à t28 / 115 à 138 | Le guerrier entre dans Bottomless Pit. L’activation détruit la salle et rapporte la première âme. Le cadrage du zoom dépend du moment du clic.
Assassin | t29 / 141 et t30 / 171 | Même mage ciblé à l’entrée adverse, même consigne et barre de réponse. Écarts locaux de 12,38 et 12,67.
Traversée | t32 à t34 / 181 à 190 | Le mage passe de 5 à 3 PV et blesse Seducia. La comparaison locale au premier passage donne 42,00. Les pions et l’animation du cœur ne sont pas synchronisés. Voir les planches film et filmweb.
Retour au jeu | t36 / 194 | Même main, mêmes deux salles et même ville, écart plein écran de 9,39.
Niveau supérieur | t49 / 215, t50 / 216 | Explication à cinq salles et dialogue suivant aux mêmes emplacements. Écarts locaux de 19,84 et 5,84. Le texte en cours de frappe et le personnage à droite diffèrent.

Le film APK `mage.mp4` dure 24,02 s. La planche `film.png` échantillonne à 0,5 s. La planche `filmweb.png` reprend les captures 181 à 190, espacées d’environ 0,89 s. La blessure puis le dialogue suivent la deuxième salle dans les deux cas. Cette cadence ne permet pas de trancher un décalage de quelques images.

Fin de partie | Film APK | Test Godot | Godot − APK
---|---:|---:|---:
Mort | 4,333 s | 4,262 s | −71 ms
Victoire | 4,112 s | 4,158 s | +46 ms
IA après le coup | 3,733 s | 3,820 s | +87 ms

Ces durées proviennent du contrôle `gameover-delay` dans `extras.log`. Le fichier `audio.csv` identifie les données RIFF de chaque WPK et les deux musiques. Le test `voices.log` contrôle les quatre variantes de voix par boss, le mouvement avant le bruit de salle, le plafond de dix voix, les boucles et la baisse de musique. Les demandes abandonnées lors de la saturation volontaire restent dans le journal. Le test isolé inclut maintenant le titre et la flèche Retour, absents du premier essai. Les sons réservés à la boutique ou à l’ancien salon public ne sont pas ajoutés.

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

[Inventaire des 381 identifiants avec visuels et renvois aux tests](cartes-parite-226.md). Les quantités sont celles du catalogue. Les fichiers ont été décodés, sans validation esthétique exhaustive. Les 2 725 assertions de Goldens ont réussi. Le [relevé par carte](effets-parite-226.md) rattache les 96 identifiants de base et les 381 des extensions aux contrôles exécutés. Pour chacun des 182 héros, un test vérifie l’égalité en ville, le leurre vers le siège 1 et son exclusion après élimination. Les tests de moteur et les simulations ci-dessous complètent les parcours Chromium. Ils ne certifient pas toutes les interactions entre cartes.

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

Les cartes absentes des journaux de simulation ont passé les tests ciblés. Voir les assertions 980, 1021, 1027 et 1038 pour les quatre boss TNL, 1490 et 1502 pour les boss CRL, 1857 et 1918 pour Kazanna et Minotaur Catacombs. Kazanna de RMB est distincte de TNL007.

Les cinq inventaires wiki ont les mêmes identifiants que les fichiers locaux d’extension. Les différences de contenu de The Next Level incluent les catégories de TNL062 et TNL063, les trésors de TNL100 et l’exemplaire unique de TNL114. Les [tests du livret](../src/frontend/godot/tests/goldens_tnl.gd#L195) justifient ces choix. Les classes et trésors de TNL097, TNL114 et RMB104 diffèrent aussi. Les tests de RMB014, RMB015 et RMB020 vérifient la révélation, le transfert et la dépense de pièces. La comparaison de ces cas avec une partie de référence reste ouverte. Aucun paquet supplémentaire n’a été ouvert.

## Reproduction

Le correctif Windows `monster-boss-oracle-2026-12-13.patch` a pour SHA-256 `0F8DA74CAEDA3A79DED30895C051887DD4D43FFDB24C9044D0CEA72419DE562D`. Il borne la recherche des cibles lors d’une seconde pose identique, retrouve les piles de Hellcow par identifiant d’exemplaire et traite le choix vide de Seducia lorsque l’annulation de l’IA est permise. Le rejeu utilise désormais l’identifiant d’exemplaire quand il est disponible. Les contrôles 2722 à 2725 couvrent deux copies de Monstrous Monument, un autre propriétaire en attente et la limite de phase.

Les fichiers `oracle-*.json` des quatre dossiers Windows `oracle-patch3-{base,apk-packs,wide,tutorial-tut}` ont été copiés seuls dans des dossiers neufs. Utiliser `APK_PARITY_OUT` par série puis `python tools/parity/apk.py --skip-gen`. Ajouter `--ai-agreement` pour les trois premières et `--tutorial --ai-agreement` pour la dernière, en laissant le programme ajouter le suffixe `-tut`.

Le solo natif par extension utilise `UiSmoke.tscn`, un siège humain piloté par le test et un adversaire IA. Le salon natif utilise deux clients Godot WebSocket sur localhost, contrôle le pack côté serveur, la reconnexion, les vues masquées et la concordance du résultat. Le même test refuse les paquets fermés. Les tests internes de cartes peuvent charger des données hors distribution. La liste publique de CardDB reste inchangée.

```powershell
godot --headless --path src/frontend res://godot/tests/Goldens.tscn -- --checks
godot --headless --path src/frontend res://godot/tests/OnlineTest.tscn -- --shipped-packs
foreach ($pack in 'players-choice','hidden-heroes','next-level','crash-landing') {
    godot --headless --path src/frontend res://godot/tests/UiSmoke.tscn -- --players=2 --humans=1 --games=1 --seed=21 "--sets=base,$pack"
}
foreach ($test in 'audio','boss_carousel','boss_flip','tut_levelup','tut_decks','spell_drop_parity','ai_refresh','spell_choice_then_bar','shipped_menus','tutorial','audio_parity','apk_anims','apk_particles') {
    godot --headless --path src/frontend res://godot/tests/UiSmoke.tscn -- "--only=$test"
}
```
