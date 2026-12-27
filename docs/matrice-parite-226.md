# Parité Godot et APK 2.2.6 au 27 décembre 2026

## Comparaison stricte avec exception pour RULES

Le [rapport des 261 prises](parite-263.md) exclut uniquement les pixels du bouton RULES sur trois menus. Les 258 autres prises sont comparées en entier. La suite historique passe ses 149 contrôles. Aucune des 261 prises ne passe le test RVB strict.

Les 27 régressions constatées entre `chromium-zyptotx1` et `chromium-1txag0ax` sont mesurées en nombre de pixels différents, à exception RULES constante. Chaque prise est comparée à sa propre référence APK.

| Exécution Chromium | Pixels différents sur 540 919 296 | Prises améliorées depuis la première exécution | Régressions |
|---|---:|---:|---:|
| zyptotx1 | 176 803 818 | — | — |
| 1txag0ax | 157 790 800 | 234 | 27 |
| 00zmfvx2 | 139 886 817 | 261 | 0 |
| jfx39jur | 132 457 445 | 261 | 0 |

Entre `00zmfvx2` et `jfx39jur`, 251 images comptent moins de pixels différents, dix gardent le même total et aucune ne régresse sur ce critère. Il reste 47 038 652 pixels dont au moins un canal diffère de plus de 16 niveaux. Le contrôle strict retourne le code 1.

| Prise | Pixels différents avant | Pixels différents après |
|---|---:|---:|
| Écran de lancement | 42 560 | 5 596 |
| Menu principal hors RULES | 53 967 | 11 051 |
| Retour au titre après fermeture | 43 932 | 6 250 |
| Carrousel du tutoriel, image 15 | 628 946 | 582 551 |
| Première pioche du tutoriel, image 63 | 621 092 | 436 692 |
| Montée de niveau, image 08 | 863 048 | 847 817 |
| Montée de niveau, image 09 | 958 864 | 936 452 |
| Montée de niveau, image 10 | 967 491 | 931 717 |
| Entrée de la victoire | 1 170 838 | 938 528 |
| Victoire avec les cristaux | 1 170 996 | 931 552 |

Sur les trois images de montée de niveau, l’écart moyen de luminosité augmente légèrement malgré la baisse du nombre de pixels différents. Le test du carrousel attend la pause qui précède le retournement. Les deux prises de victoire pilotent la rotation des cristaux à 0,303 et 0,574 seconde dans le cycle d’une seconde. Le centre de rotation (960, 648) et les dimensions des halos sont calculés dans le jeu à partir de `WinnerScene` et de `CircleOfRotatingRupisBehavior`.

Le bouton retour de 121 × 98 est centré en (80, 70) comme dans `ControlsFactory.CreateEmptyBackButton`. Sur `01_mainmenu`, la zone de 160 × 120 en haut à gauche est exacte dans Chromium. Sur `00_launch` et `quit3`, le logo de 852 × 344 en (534, 80) est exact. Ces contrôles locaux restent inclus dans le calcul sur l’image entière.

`AtlasBlend.gdshader` rétablit l’alpha prémultiplié des sprites avant interpolation. La correction automatique des bordures à l’import modifiait les pixels peu opaques. Elle est désactivée pour ces sept textures. Le shader utilise [le mode de mélange de Godot](https://github.com/godotengine/godot-docs/blob/master/tutorials/shaders/shader_reference/canvas_item_shader.rst), moteur déjà intégré sous licence MIT. [PixiJS](https://github.com/pixijs/pixijs/blob/dev/src/rendering/renderers/shared/texture/sources/TextureSource.ts), également sous licence MIT, gère la prémultiplication au chargement. Ajouter ce second moteur pour le navigateur ne couvrirait pas les tests natifs.

Le bandeau du carrousel et celui de la défausse utilisent l’opacité 0,8 de `MiddleCarouselAnimationBehavior.CreateBackPanel`. Les panneaux latéraux utilisent une opacité arrondie sur 8 bits. La série de montée de niveau fait progresser les interpolations des salles, des cartes et de la bannière sur une horloge commune pour isoler le temps d’encodage des PNG. Les prises du tutoriel 101 et 102 suivent la mise en pile de la capacité. Les deux prises du tour 7 reprennent la main et les salles visibles dans la référence. Les tests de capture vérifient des instants précis et ne certifient pas la durée réelle entre deux images.

## Cartes et composition du plateau

Les 189 images des planches RGBA4444 et RGBA8888 sont extraites sans perte, avec remise en alpha droit pour les sprites prémultipliés. Huit fichiers sans suffixe reproduisent la variante A. Le test `tools/parity/test_card_textures.py` compare les pixels des 189 images décodées puis contrôle les huit copies. Le contrôle automatique `tools/verify_assets.py` vérifie le format WebP sans perte et les copies. L’identité des textures ne suffit pas à établir celle du rendu.

La géométrie part du rectangle 350 × 488 de `CardEntity.cs:56`. La caméra à 45° projette les cartes de la pioche et de la défausse selon leur ordre de dessin, de −4 à −3, et le conteneur de zoom selon les profondeurs de `GamePlayBaseScene` et `CardZoomComponent`. Le retournement de défausse utilise la même projection que la pioche. Dans `TutorialFirstDrawedCardScene`, la carte rejoint la scène du tutoriel à sa taille native et reste au centre jusqu’à la fermeture du dialogue.

La galerie multiplie les dimensions natives de chaque face de 350 pixels de large par 0,8 pour la grille et par 1,8 pour le détail. Les hauteurs des textures de base vont de 488 à 501 pixels. Le fond de 1920 × 995 est centré avec le décalage horizontal de `GalleryScene.cs:148`. Les onglets utilisent les échelles 0,37 et 0,42. Les cartes des héros en ville ont une échelle de 0,44 et un pas de 230 pixels.

Les scénarios de minuterie, de leurre et de combat utilisent les cartes visibles sur chaque prise. Les mesures de ces états reconstitués contrôlent le rendu à un instant donné. Elles ne prouvent pas que la partie de l’APK est rejouée à l’identique.

| Prise | Écart moyen avant sur 255 | Écart moyen après sur 255 |
|---|---:|---:|
| Galerie des boss | 8,35 | 1,49 |
| Minuterie pleine | 17,16 | 4,58 |
| Minuterie presque vide | 17,13 | 4,55 |
| Motivation sur la pile | 16,80 | 4,75 |
| Activation de Mimic Vault | 16,68 | 6,71 |
| Tombe du boss | 16,62 | 6,74 |
| Survol de Bottomless Pit, tut_39_drag | 5,76 | 3,42 |

Le survol de Bottomless Pit avance par pas de 1/60 s dans la capture, avec les mêmes interpolations que le jeu. Le bord supérieur atteint la ligne 502 sur `tut_39_drag` dans les deux rendus. À la prise suivante `tut_41_drag`, il atteint la ligne 501 dans Chromium et 502 dans l’APK.

## Tutoriel et confirmation de sortie

Pendant les 200 ms du fondu, le décor reste visible et les salles et entrées des donjons disparaissent. La première construction diffère aussi l’apparition de la main. Le test `quit_transition` vérifie la restitution des couloirs après annulation et à la fin de la transition. Le test `tutorial` vérifie la disparition de CONTINUE et le retour de la main, puis parcourt les 19 étapes.

Les prises de référence montrent des instants intermédiaires. Le scénario mesure la progression du fondu à partir de l’opacité du voile sur les pierres, puis avance l’horloge du jeu avant la prise. Les deux vues de sortie utilisent désormais le même plateau avec King Croak, Seducia, deux Brainsucker Hive et les trois cartes en main.

| Image | Écart moyen avant sur 255 | Écart moyen après sur 255 | Pixels RVB différents après |
|---|---:|---:|---:|
| quit1 | 22,45 | 2,56 | 781 930 |
| quit2 | 11,19 | 1,87 | 884 440 |
| tut_34_drag | 8,87 | 1,48 | 595 771 |
| tut_83 | 5,64 | 1,90 | 376 136 |
| tut_103 | 4,76 | 1,45 | 486 330 |
| tut_116 | 15,04 | 2,22 | 393 357 |

Le tutoriel compose le voile, les textes et la bulle en un seul groupe pendant le fondu. Le [moteur GLES3 de Godot 4.7](https://github.com/godotengine/godot/blob/4.7/drivers/gles3/storage/texture_storage.cpp#L2393-L2404) utilise RGBA8 pour une cible transparente et RGB10_A2 pour une cible opaque. Le jeu utilise la première avec un fond opaque séparé. Sur `tut_116`, 78 256 pixels diffèrent encore de plus de 16 niveaux sur au moins un canal. Le contrôle strict compte aussi les écarts inférieurs ou égaux à 16.

## Relevé antérieur des cartes et transitions de niveau

**Le test strict donne 0/261 images identiques.** Les 261 paires utilisent 261 trames distinctes dans une exécution de Chromium. Elles produisent 255 images RVB distinctes. Un écran immobile peut donner des pixels identiques sur plusieurs trames. La colonne Trame indique le compteur de Godot.

Les 31 groupes dont les images Android diffèrent ont chacun une prise web de contenu distinct par référence. Les deux remplacements de la boutique restent hors du calcul. Le [rapport Chromium](parite-263.md) mesure les 261 images sans masque. Les 149 tests historiques passent avec leurs seuils et leurs masques d'origine.

Le jeu recalcule la main sans la carte en cours de glissement. Le sélecteur fait entrer les cartes depuis le coin inférieur gauche, de l'échelle 0,4 à 0,7, avec au plus une nouvelle carte par image. Les retournements emploient le centre de projection du plateau. Pendant un choix, le zoom de Draculord passe devant le bandeau.

Le scénario des sept prises de niveau reconstitue la même main, les deux donjons, les héros et le choix final. Il déclenche les animations du jeu sur ce plateau. Les tests de partie vérifient séparément le déclenchement par les règles. Les gains mesurés incluent les corrections du scénario et celles du jeu.

Par rapport à `fba92c3`, l'écart moyen de luminosité diminue pour 45 vues, reste stable pour 186 et augmente pour 30, au centième près. La cadence du navigateur peut faire varier l'instant des prises.

| Mesure sur 255 | fba92c3 | Nouvelle capture |
|---|---:|---:|
| Moyenne | 7,41 | 6,72 |
| Médiane | 5,67 | 5,63 |
| ability_bottomless_pit_activated_red_glow_room_zoom_hero_in_room_timer_t9.png | 21,53 | 10,47 |
| ability_opponent_dark_lab_card_lifted_has_played_a_room_ability_bubble.png | 17,94 | 8,58 |
| build_card_selected_in_hand.png | 21,60 | 3,46 |
| build_dark_laboratory_played_deck_card_draw_prompt.png | 17,48 | 7,37 |
| build_drag_card_valid_slot_highlight.png | 8,40 | 6,19 |
| build_drag_over_occupied_slot_stack_target.png | 11,04 | 7,35 |
| build_dragging_card_over_slot_midway.png | 22,52 | 4,59 |
| build_facedown_rooms_flying_in_both_dungeons.png | 10,13 | 7,16 |
| drag_advanced_room_monsters_ballroom_greyscale_zoom_cannot_place_empty_slot.png | 18,65 | 11,11 |
| drag_motivation_spell_with_boss_card_zoom_pinned.png | 12,30 | 9,41 |
| drag_neanderthal_cave_preview_overlapping_hand_t7.png | 18,01 | 15,68 |
| drag_trap_room_over_occupied_slot_stack.png | 10,65 | 8,39 |
| draw_card_center_zoom_preview.png | 11,14 | 4,91 |
| longpress_bottomless_pit_trap_zoom_hand_6_cards_t5.png | 17,46 | 5,63 |
| longpress_neanderthal_cave_zoom_hand_7_cards_t6.png | 17,86 | 6,78 |
| overlay_choose_spell_to_discard_dark_laboratory_with_boss_zoom.png | 22,37 | 12,66 |
| spell_drag_midway_valid_targets_gold_border.png | 11,70 | 7,63 |
| spell_drag_over_target_room.png | 12,04 | 7,96 |
| tap_own_dungeon_room_brainsucker_hive_zoom.png | 18,20 | 10,76 |
| levelup_06.png | 11,17 | 9,47 |
| levelup_07.png | 10,20 | 9,06 |
| levelup_08.png | 14,14 | 13,43 |
| levelup_09.png | 19,70 | 14,82 |
| levelup_10.png | 24,44 | 10,84 |
| levelup_14.png | 16,42 | 7,89 |
| levelup_selected.png | 16,99 | 8,61 |

## Relevé de fba92c3

Le glissement part du zoom en cours et centre la carte sur le doigt, y compris au bord du plateau. La carte ne reste plus en double dans la main. Le scénario de capture observe la frappe, les poses de King Croak, le mouvement des pointeurs, les pulsations de PASS TURN et DONE et le retournement du boss. Les instants intermédiaires et certaines mains sont reconstitués. Ces mesures ne certifient pas la cadence en continu.

Par rapport à `b9bd302`, l'écart moyen de luminosité diminue pour 84 vues, reste stable pour 113 et augmente pour 64, au centième près.

| Mesure sur 255 | b9bd302 | Prises distinctes |
|---|---:|---:|
| Moyenne | 7,61 | 7,41 |
| Médiane | 5,68 | 5,67 |
| build_drag_over_occupied_slot_stack_target.png | 10,85 | 11,04 |
| drag_trap_room_over_occupied_slot_stack.png | 11,29 | 10,65 |
| spell_drag_over_target_room.png | 12,98 | 12,04 |
| spell_drag_preview_motivation_large.png | 12,93 | 12,95 |
| levelup_06.png | 11,17 | 11,17 |
| tut_18.png | 5,19 | 1,91 |
| levelup_14.png | 21,43 | 16,42 |
| levelup_selected.png | 21,86 | 16,99 |
| lose_rip.png | 5,10 | 5,10 |
| tut_118.png | 3,65 | 3,29 |

## Relevé antérieur de b9bd302 avec 327 cartes

**Le contrôle strict échoue sur les 261 paires.** Aucune image n’est identique en RVB sur tous ses pixels. Les 149 paires historiques respectent leurs seuils. Les 112 mesures complémentaires n’ont pas de seuil de tolérance ajouté.

Par rapport au relevé de `3a12545`, l’écart moyen de luminosité diminue pour 252 vues, reste stable pour sept et augmente pour deux, au centième près. Les hausses concernent la deuxième bulle de King Croak (+0,63) et la révélation du boss du tutoriel (+0,02). Les animations sont échantillonnées sur des exécutions différentes. Les cinq prises de King Croak comparées à pose fixée passent le seuil de 4,5.

| Écart absolu de luminosité sans masque, sur 255 | Avant | Après |
|---|---:|---:|
| Moyenne des 261 vues | 8,60 | 7,61 |
| Médiane des 261 vues | 6,34 | 5,68 |
| Écran titre | 1,02 | 0,17 |
| Réglages | 1,50 | 0,52 |
| Jackpot Stash et Recycling Center | 24,53 | 13,28 |
| Deux aperçus pendant le glissement | 23,38 | 15,50 |
| Survol de Succubus Spa | 28,12 | 13,18 |
| Trepidation et horloge | 26,04 | 13,90 |
| Retournement de la pioche du tutoriel | 5,86 | 4,82 |
| Défausse du Laboratoire sombre | 16,98 | 7,98 |
| Passage de niveau, avant le choix | 15,18 | 11,17 |
| Ouverture du bandeau | 13,57 | 10,19 |
| Cartes en vol | 20,53 | 14,13 |
| Arrivée des cartes | 24,56 | 19,72 |

La référence est l’APK 2.2.6, version Android 131298. Godot 4.7.2 utilise Rules à la place de la boutique, les salons Web pour le multijoueur et six compléments facultatifs. Rise of the Minibosses et Implements of Destruction ont été retirées en entier, soit 150 cartes. Les anciennes règles restent vérifiables avec les données de test hors distribution. Les 97 images provisoires et leur générateur ont été supprimés.

| Vérification | Critère et résultat |
|---|---|
| Catalogue | 327 cartes implémentées et 327 textures chargées, aucune image provisoire. Le serveur refuse les identifiants des deux paquets retirés, y compris à deux joueurs. |
| Régression | 26 suites Godot réussies sur 26. Les sept sélections réseau hors base, dont Tools avec et sans effets wiki, atteignent une fin de partie. Les anciens scénarios de règles chargent leur propre archive locale, exclue des images Docker et de l’export Web. |
| Chromium en 1920 × 1080 | Les contrôles historiques portent sur 149 vues. Le [relevé intégral](parite-263.md) distingue les 112 comparaisons complémentaires et les deux écrans d’achat remplacés. |
| Jeu de base | Graines 1 à 7 à deux, trois et quatre joueurs. Les 21 parties ont atteint leur terme. Les 2 758 contrôles d’état et les 21 initialisations concordent avec le code de l’APK. |
| IA | Le contrôle `--strict-ai` donne 25 232 mesures concordantes, dont 11 170 ensembles de coups utilisables et autant d’ensembles retenus par l’IA. Aucune requête indisponible, aucune mutation par le test. La mesure distingue les décisions de cible de la pioche du pas suivant et prend en compte les réponses après Counterspell. |
| Tutoriel | Trois relectures de quatre tours par l’oracle et 19 étapes du parcours d’interface sans saut. La première bulle laisse vides les compteurs adverses de blessures et de sorts jusqu’à la révélation du boss. |
| Menus Android rejoués | Mesure en 1920 × 1080 contre Chromium. Écarts moyens sur 255 pour le titre 0,92, le menu 1,56, les options 1,42, la vitesse rapide 1,50 et le nombre de joueurs 2,28. Les cinq mesures passent les seuils existants. La zone Rules est exclue du menu principal. |
| Animation de l’introduction | Face à une image fixe, deux des cinq prises Android dépassaient 4,5 sur 255. Le [relevé intégral](parite-263.md) compare chaque prise à la pose correspondante du cycle de sept images, à 8 images/s. Le déphasage au démarrage reste libre. |

Cette attestation porte sur les cas mesurés. Les comparaisons utilisent les masques de contenu et les tolérances de `tools/parity/frame_pairs.json`. Les animations peuvent différer selon l’instant de capture, notamment le mouvement du personnage dans la seconde bulle du tutoriel. Les 739 décisions implicites et les 3 932 décisions passives comptabilisées séparément par le harnais ne sont pas certifiées individuellement. Les extensions wiki et les salons Web sont testés selon leurs propres règles.

SHA-256 de l’APK fourni `78592b483d8c7c4b8aaba1095f855226344565fb3d1b112a48113c2e90852ffd`. Les [commandes de vérification](../tools/parity/README.md) utilisent les fichiers locaux de référence.

Les relevés ci-dessous décrivent les versions antérieures, avant retrait des deux extensions. Leurs nombres de cartes et de paquets sont historiques.

## Historique de l’export local à 477 cartes

Le jeu se lance avec `python tools/web_serve.py --rooms` après export. La page et le serveur de salons sont limités à la boucle locale. Le test de démarrage a reçu HTTP 200 sur la page, puis HTTP 101 pour le relais WebSocket. Après interruption, les deux ports étaient libérés.

| Domaine | Résultat du dernier contrôle |
|---|---|
| Menus et plateau en 1920 × 1080 | Les 149 paires mesurées respectent les seuils en natif et dans Chromium. Aucune capture attendue ne manque. La scène de test Web a produit 130 captures, dont certaines servent à plusieurs références Android. Relance avec `python tools/parity/web_capture.py`. |
| Règles et IA de base | 12 parties supplémentaires contre le code de l’APK, graines 4 à 7 à deux, trois et quatre joueurs. Les 1 606 contrôles d’état et les 6 309 ensembles de choix IA comparables concordent. Le harnais écarte 431 décisions implicites. |
| Cartes | 2 728 assertions réussies. Les 477 cartes se chargent. Le livret de Minibosses a fourni onze illustrations. Parmi les 304 cartes vérifiées par le contrôle des extensions, 207 ont une illustration et 97 une face provisoire. |
| Minibosses | Spectral Bomb attire deux clercs. Loot Box nécessite deux pièces disponibles, réservées jusqu’à la révélation puis dépensées pour piocher deux sorts. Une annulation libère la réserve. |
| Interface | Galerie, extensions, menus et 19 étapes du tutoriel sans saut validés après les corrections. |
| Réseau Godot | Parties terminées à deux, cinq et six joueurs et neuf parties supplémentaires avec les sélections d’extensions testées séparément. |
| Salon Chromium sur l’export jouable | Deux clients avec Tools, Minibosses, Implements of Destruction et Player’s Choice Wiki. Résultat commun au tour 4, siège 1 vainqueur. Les clients ont reçu 147 et 143 états. Le serveur a refusé quatre demandes `adventureNext` du premier client avec le délai d’aventure réduit à une seconde. Le test tolère jusqu’à cinq refus et n’a signalé aucune divergence. |

La scène de comparaison du début de l’aventure conserve le voleur et le fou en ville comme sur la capture Android. La partie jouée avec la graine du test attire les deux héros. Sa capture distincte `adventure_phase_banner_live` attend l’apparition du bandeau et documente la transition. Elle ne sert pas au calcul de l’écart entre les deux plateaux.

## Corrections du rendu

Les fonds du menu et des donjons sont extraits des vingt textures du projet Android. L’extraction conserve désormais les couleurs décodées des fonds R5G6B5 et ETC1. L’import Godot des dix-neuf fonds WebP et des 196 textures du dossier `apk_cards` utilise le mode sans perte. Ce choix augmente la taille de l’export et ne restaure aucune information déjà absente des fichiers sources.

Le retournement suit la rotation de `FlipCardBehavior.Update` autour de l’axe Y et le champ vertical de 45° de `DBMBaseScene`. Le shader corrige la hauteur des deux bords et la perspective des coordonnées de texture, puis restitue le matériau de la carte. La largeur reste pilotée par le même angle. L’approche 2D a été comparée aux exemples de [CodeVogel](https://github.com/codevogel/faux-3d-perspective-shader-godot) (MIT) et [Operation404](https://github.com/operation404/Godot-2D-Perspective-Shader) (Apache 2.0). Le shader du projet ne reprend pas leur code.

Le zoom d’une salle conserve son abscisse et limite son centre vertical entre 400 et 600, comme `DungeonFrame_ShowRoomSlotDetail`. Les capacités de Jackpot Stash et Recycling Center s’affichent sur la pile des capacités. Le sélecteur de montée de niveau recalcule les positions à chaque arrivée selon `CardPositionComponent.PositionX`. Sa première carte arrive au centre. Les deux suivantes déplacent les cartes précédentes. Les deux tests de survol contrôlent l’agrandissement avant la capture. Lorsque Chromium ne déplace pas le curseur, le banc d’essai active directement le survol de la carte.

## Chronométrage de fin de partie

Sur cette exécution de `UiSmoke` en Godot local à vitesse normale, les trois durées restent dans les tolérances du test. La colonne Android provient des films de référence. Ces mesures incluent les délais de rendu et varient d’une exécution à l’autre.

| Événement | Android | Godot | Écart |
|---|---:|---:|---:|
| Défaite | 4,333 s | 4,268 s | −65 ms |
| Victoire | 4,112 s | 4,167 s | +55 ms |
| Dernier héros de l’IA après élimination du joueur | 3,733 s | 3,820 s | +87 ms |

## Reproduction du contrôle visuel

Lancer `python tools/parity/web_capture.py` avec les références Android dans `docs/reference/apk_orig` et `docs/reference/apk_orig2`. Le script exporte la scène de test, relève les images de Chromium et vérifie les seuils historiques. Il écrit également `corpus.md` dans le dossier de captures. Pour exiger l’égalité de chaque pixel en couleur, lancer `python tools/parity/corpus.py DOSSIER_CHROMIUM --strict --cycles docs/reference/web/evidence226`. Les cinq prises du cycle doivent alors être présentes. Le contrôle strict signale tout écart même sur les paires qui passent les seuils historiques.

Les 114 références complémentaires comprennent 74 plateaux, sept vues de menus, de résultat et de transition, 31 vues du tutoriel et deux écrans de déverrouillage retirés. Les mains et les donjons sont reconstitués dans `EXTRA_STATES`. Le numéro de chaque scène reste celui de son entrée initiale dans `frame_pairs.json`, en partant de zéro. Les comparaisons utilisent le chemin Android et le nom de la scène. Plusieurs instants très rapprochés sont comparés au même état du tutoriel. Les écarts de contenu et de position restent visibles dans les mesures.

Les déplacements de cartes suivent `CardMoveBehavior.UpdateAbsolute`. À chaque image, le coefficient vaut 0,009 fois le nombre entier de millisecondes écoulées, limité à 1. Les seuils d’arrêt sont 0,1 pixel, 0,001 radian et 0,01 pour l’échelle. Le sélecteur de choix utilise aussi le délai de 600 ms du sélecteur de cibles avant l’arrivée échelonnée des cartes. Les tests de l’interface vérifient le délai, l’arrivée et la sélection.

## Premier contrôle local du 27 décembre 2026

Sur la base de `ef83e8ce`, les menus proposent huit extensions ou compléments en plus du jeu de base. Tools active aussi les effets du wiki. Les six cartes wiki de Player’s Choice ont une tuile indépendante afin que la sélection d’origine conserve ses onze cartes. Power-Up Pack reste grisé. Les mentions « fermé » des relevés précédents décrivent les anciennes versions.

| Vérification | Résultat et portée |
|---|---|
| Oracle de l’APK 2.2.6 | Six parties de base à deux et trois joueurs, 686 contrôles d’état concordants, trois relectures du tutoriel sur quatre tours. Le harnais signale 183 décisions ignorées, notamment des choix de cible implicites. |
| Règles et catalogue | 2 724 assertions réussies. Les 477 cartes ont un type et une texture chargeable. Sur les 304 illustrations d’extension contrôlées par `verify_assets.py`, 107 de Minibosses et une d’Implements of Destruction restent provisoires. |
| Interface Godot | Suite complète réussie en 425,2 secondes, dont 19 étapes du tutoriel sans saut. La dernière capture native respecte les seuils sur 149 paires. Parmi les 263 images Android, 114 restent sans comparaison. |
| Salons Godot | Parties terminées à deux, cinq et six joueurs. Neuf parties supplémentaires, une par identifiant hors base, dont Tools avec et sans effets wiki. |
| Chromium | Parcours solo, redimensionnement et salon à deux clients avec Tools, Minibosses, Implements of Destruction et Player’s Choice Wiki. Vainqueur identique au tour 8, 94 états par client. Le serveur peut jouer une décision expirée. Le refus de Player’s Choice Wiki à cinq joueurs avec Crash Landing est vérifié séparément. |

Le serveur de test ignore désormais les fichiers gzip antérieurs à l’export. Le premier essai Chromium du jour chargeait une ancienne version. Les résultats retenus viennent des relances. Le salon a été joué avant les dernières retouches des pions, des couleurs et de l’aide. Le parcours solo a été rejoué après ces retouches.

### Comparaison directe Android et Chromium

En 1920 × 1080, les cinq menus passent les seuils existants. La comparaison du menu principal exclut le rectangle où Rules remplace la boutique. L’aide pour cinq et six joueurs se trouve désormais sur la sélection des extensions. La vitesse normale reste la valeur par défaut. Pour comparer les réglages, le test sélectionne FAST comme sur Android puis revient à la vitesse normale.

| Écran | Écart moyen sur 255 en jeu libre | Écart moyen sur 255 à état contrôlé |
|---|---:|---:|
| Titre | 0,93 | |
| Menu principal | 1,56 | |
| Options | 1,84 | |
| Réglages rapides | 1,50 | |
| Nombre de joueurs | 2,28 | |
| Défausse | 17,79 hors seuil | 3,78 conforme |
| Pause | 8,41 hors seuil | 1,73 conforme |

Le parcours libre affiche King Croak contre Robobo. Les décors changent avec les boss. Une copie de test exportée avec la scène de capture a repris les états de référence de `capture_screens.gd` avec Draculord contre King Croak, graine 424242 et animations sautées. Les seuils et masques de `frame_pairs.json` sont inchangés. Cette vérification porte sur deux images fixes. Elle ne certifie ni toutes les combinaisons de boss ni la synchronisation des animations dans un navigateur.

La consigne de défausse colore « 2 CARDS » en entier et la sélection du boss utilise le même or `#cdb15f` que `CustomColors.cs`. Pixel Lincoln et les héros de Rise of the Minibosses utilisent des pions du jeu fourni de classe analogue. Le contrôle `pawn_scale` vérifie la présence et la surface visible de chaque personnage.

Les preuves locales se trouvent sous `docs/reference/web/` dans `final226v2` pour le solo, `controlled226` pour le plateau à état contrôlé, `salon226b` pour le salon et `evidence226` pour les journaux et empreintes. L’APK porte l’empreinte SHA-256 `78592B483D8C7C4B8AABA1095F855226344565FB3D1B112A48113C2E90852FFD`.

## Contrôle du 14 décembre

La certification reste ouverte. Les preuves du jour sont dans `parite-14.zip`. Les parties par paquet et les 27 traces de la campagne précédente conservent leur date et leur portée. Aucun nouveau paquet activé. La livraison demandée après cet audit ne vaut pas certification.

### Correctifs de livraison du 14 décembre

- Lors de la distribution, les cinq retournements simultanés sont limités à trois voix équivalentes dans Chromium. Sur la sortie réelle à 5,4254 s de `sendmix39.wav`, le gain estimé est de +6,47 dB contre +5,75 dans la prise Android. L’écart passe de 4,50 à 0,72 dB. Sur 500 ms, le niveau RMS atteint −13,41 dBFS contre −12,44 dans l’APK. La proportion au-dessus de 0,98 passe de 2,319 % à 0,15 % sur le Web. Le double retournement de construction reste à +2,70 dB contre +2,94 dans l’APK. Les chiffres ci-dessous décrivent la campagne antérieure à cette limitation.
- Le test de rotation échantillonne à vitesse réelle. Deux passages consécutifs du scénario `boss_flip` ont réussi pendant la campagne, dont un sous charge. Le nettoyage libère les flux après arrêt. Les sept scénarios isolés passent sans avertissement à la fermeture, dont les 19 étapes sans saut et le contrôle de gain `audio_parity`.
- L’image serveur installe libfontconfig1 pour le démarrage headless. Les contrôles de publication sont séparés du relevé de parité.


### Régressions vérifiées pendant la publication

- Sur le serveur de jeu, deux profils Chromium ont terminé la partie de contrôle de la révision `e613df75` en 879 s, tour 7, siège 0 vainqueur. Les deux clients donnent le même résultat, sans coup illégal. Ce contrôle précède les derniers changements de fin de partie.
- La relance locale donne 2 730 contrôles de règles réussis et ONLINE OK à deux, cinq et six joueurs. La CI a signalé deux indicateurs du rejeu non classés. `betweenHeroes` et `triggerBattle` sont désormais explicitement exclus des vues réseau. Les données de rejeu restent locales.
- La graine 2017662297 avec quatre joueurs de base atteignait 4 000 pas au tour 1 465 sans résultat. La nouvelle régression se termine en 1 112 pas au tour 20, siège 2 vainqueur. Le scénario rejoint les suites permanentes.
- **Écart volontaire avec le jeu Android.** Hors rejeu uniquement, pour les paquets APK, le départage existant s’applique après un tour sans leurre si la ville, les entrées des survivants, les pioches de héros et la pioche et défausse de salles sont vides. Les cinq contrôles ciblés couvrent le départage, le rejeu strict, une entrée occupée, un leurre et une salle récupérable. La simple disparition du dernier héros ne suffit pas.
- La bibliothèque de polices est installée aussi dans l’image de construction Web. Le second export Docker est exempt des erreurs de chargement rencontrées pendant le premier import.

### King Croak au quatrième tour

Contrôle | Résultat et preuve | Limite
---|---|---
Pose simultanée | Specter’s Sanctum, Goblin Armory puis Jackpot Stash après le premier tour guidé. Le jeu Android, Chromium et les deux sondes .NET arrivent à cinq salles de chaque côté. Voir `b15-full.png`, `v2/step176.png`, événements 88 et 90 de `forced2.json`. | Les sondes imposent les trois poses à la suite des gestes du tutoriel. Le choix du joueur dans Android reste indépendant.
Dialogue et bandeaux | Le portrait de Seducia reste partiellement visible pendant les deux pages. Le panneau se déplace maintenant avec le portrait, de +700 à −740 en coordonnées locales. Le retour dure 330 ms pour la plaque et 500 ms pour le portrait. Les deux sorties doivent finir avant que le sélecteur s’ouvre. Voir `LevelUpBanner.cs` lignes 142 à 161, `GamePlayBaseScene.cs` lignes 975 à 987, `tut_levelup.log` et `board.png`. | L’avancement de 195 ms du portrait adverse à la suspension est estimé sur t49 et t50. Le cadrage varie entre les prises.
Choix de la salle | L’assemblage DBMGame.dll 2.2.6 demande une salle parmi huit, dans l’ordre 019, 013, 013, 014, 020, 014, 026, 026 du paquet BMA. `RoomInDeck.TryToAutoresolve` renvoie faux. La cible suivante, le boss, se résout automatiquement. Même ordre dans le sélecteur Web. | L’oracle exécute la logique avec une interaction scriptée. Il ne rend pas les scènes Android.
Deux issues dans la logique | Dans `forced2.json`, le choix de l’IA pour le siège humain donne BMA019 et une pose en case 0 à l’étape 103. Dans `liger.json`, la dernière BMA026 passe dans la main à l’étape 102 et y reste en Aventure à l’étape 105. La sélection manuelle de Liger’s Den dans Chromium produit cette main de quatre cartes, voir `v2/step198.png`. | Les fichiers `TutorialHumanBrain.cs` et `LigerTutorialHumanBrain.cs` de l’archive sont les deux variantes de la sonde temporaire. Le rejeu standard reste inchangé.
Écart Android | Le film `level.mp4` montre les deux bandeaux vers 34 s puis le leurre et l’Aventure sans sélecteur visible. Même ville, trois cartes en main et mêmes héros aux entrées sur `b21-full.png` et `b22-full.png`, à 14 min 03 s d’intervalle. La pause répond encore. | Deux observations concordantes avec la prise du 13. Le point exact de blocage de l’interface Android reste inconnu. Retirer le choix contredirait le résolveur mesuré. Le sélecteur reste donc disponible.

### Comparaison du son en sortie

Prises stéréo à 48 kHz du processus HD-Player et du service audio de Chromium. Le canal Android, initialement muet, a été rétabli par l’utilisateur. Les prises muettes sont exclues. Pour isoler chaque application, [ProcTap](https://github.com/m96-chan/ProcTap) (MIT) offre une interface Python directe. [ApplicationLoopback.NET](https://github.com/Yellow-Dog-Man/ApplicationLoopback.NET) (MIT) et [ProcessLoopbackCapture](https://github.com/Naseband/ProcessLoopbackCapture) (Unlicense) auraient demandé un programme .NET ou C++ supplémentaire. Aucun de ces outils dans l’application livrée.

Le script `mix.py` de l’archive réduit chaque signal en mono à 12 kHz et cherche les extraits par corrélation. Les valeurs sont des gains estimés en dB par projection sur la source décodée, avec une référence commune par son. Pour la musique, médiane des fenêtres de 1 s de corrélation au moins égale à 0,95. Les CSV contiennent aussi des détections faibles ou redondantes. Les comparer uniquement aux gestes connus. Les horloges des WAV et du film ne sont pas synchronisées.

Événement | APK | Chromium avant | Chromium corrigé
---|---:|---:|---:
Musique du donjon, première construction | −3,10 | −3,04 | −3,04
Clic de confirmation | −3,05 | −0,08 | −3,07
Retournement simultané des deux salles | +2,94 | +5,96 | +2,92
Intervalle clic → retournement | 232 ms | 293 ms | 299 ms
Retournement des cinq cartes après défausse | +5,75 | non mesuré | +10,25

Les captures de construction sont `apk2` à 23,128 s, `web3` à 4,012 s et `vmix40` à 18,475 s. Les comparaisons de défausse utilisent `apk1` et `vmix40`. Les 42 effets mono reçoivent −3,01 dB par lecteur Web, y compris les boucles. Un premier essai sur le bus atténuait également la musique dans la prise et a été écarté. Les curseurs, les fichiers et le mixage natif sont inchangés.

Sur 500 ms à partir du retournement, le signal complet de la première construction donne −17,26 dBFS RMS sur Android, −14,29 avant et −16,03 après correction sur le Web. Pour les cinq cartes, la sortie atteint −12,44 contre −10,05 dBFS RMS. La proportion des échantillons dépassant 0,98 en valeur absolue est de 0,30 % contre 2,32 %. Voir `sortie.csv`. Les notes de musique superposées diffèrent selon la durée des gestes.

Le cumul des cinq retournements reste différent. Les gains mesurés dépendent du décalage entre les voix et de la saturation. Le clic et le double retournement sont proches en niveau, avec 67 ms d’écart entre les intervalles. La latence jusqu’aux haut-parleurs et le volume perçu ne sont pas mesurés.

### Timing mesuré au niveau supérieur

Dans `apklevel.csv`, le retournement à 0,9305 s précède le son de Seducia à 1,7664 s de 836 ms. Dans `weblevel.csv`, le même intervalle était de 19 ms. Après l’attente du retournement et du retour à l’échelle de la salle, `finalmix175.csv` donne 9,2541 puis 10,0354 s, soit **781 ms**. L’écart passe de −817 à −55 ms sur ces prises. Les durées de lecture des dialogues diffèrent et sont exclues.

Le gain estimé du signal de Seducia est de −3,08 dB sur Android et −3,52 dB dans Chromium. Pour King Croak, on mesure −3,12 à 30,1173 s et −3,41 à 28,6448 s. Les deux sons sont identifiables séparément. La planche `last.png` reprend les étapes 178 à 187 du dernier export. Le double bandeau précède le sélecteur. La prise `final/step191.png` montre les quatre cartes en Aventure. Le journal `final.log` se termine sans problème de console. Les intervalles sont calculés dans chaque enregistrement et restent sensibles aux pertes de trames audio sous charge.

### Rendu et contrôles

Le bouton Play Boss Monster utilise désormais la pierre de confirmation et son état pressé à 400 × 103, centré à 49 % de la largeur et 90 % de la hauteur. Sur le rectangle x 740 à 1141 et y 920 à 1024, l’écart RVB moyen passe de 39,96 à 26,95 sur 255. L’encre du texte occupe x 766 à 1113 et y 965 à 979 dans Chromium contre x 767 à 1112 et y 963 à 980 sous Android. Voir `button.txt`. La police et le filtrage restent visibles dans les différences.

Les deux sorties sont maintenant capturées en 1 920 × 1 080. Le fichier `pixels.csv` donne les résultats natifs puis les comparaisons après la même réduction à 640 × 360. Sur les trois poses initiales, les écarts RVB natifs sont de 4,38, 4,42 et 5,87 sur 255. La zone du portrait de Seducia donne encore 13,04. Les valeurs du 13 décembre mélangeaient une capture Web à 640 × 360 et une réduction de la capture Android. Les différences dues au protocole de mesure ne constituent pas une correction du jeu.

Goldens donne 2 725 succès. Les tests isolés `boss_carousel`, `boss_flip`, `tut_levelup`, `tutorial`, `audio`, `audio_parity` et `apk_anims` passent. La couverture déclarée de `audio_parity` est vide. Le contrôle `tutorial` confirme 19 étapes sans saut. Des avertissements intermittents à la fermeture concernent deux ressources encore utilisées. Le dernier passage détaillé se termine proprement dans `tut-verbose.log`. Un essai de `boss_flip` sous charge n’a compté que sept cartes. Le dernier passage a réussi.

## Parcours et référence

Contrôle | Preuve du 13 décembre | Limite ou écart
---|---|---
Soul Harvest, avant confirmation | Film `g2_t6.mp4`, dépôt vers 13,00 s, voile 13,80–14,02 s, cibles 14,50–14,80 s. Godot attend 0,8 s puis commence le bandeau. Les cartes partent à 1,4 s puis en décalé. L’aperçu à gauche passe devant la bulle et la première cible. Il ne reste plus en double dans la main. | Comparaison à 960 × 540 de la scène à trois âmes. La main garde un espace vide. Les héros et le plateau de test diffèrent du film. Départ des animations contrôlé dans le code, arrivée exacte de chaque carte à mesurer.
Soul Harvest, après confirmation | Essai Chromium avec trois âmes, temps entre reprise du traitement et pile vide de 6 052 et 6 047 ms. Test Godot `spell_choice_then_bar` réussi à 1, 2 et 3 âmes. Une âme évite le choix. Plusieurs âmes attendent la confirmation. | Dans `g3_c.mp4`, dépôt à 70,57 s et départ à 76,65 s. La mesure de 6,08 s concerne une autre séquence. La bande qui apparaît ensuite est la défausse. À 83 s on voit des salles et des sorts, dont Soul Harvest.
Défausse après le sort | À 960 × 540, les traits dorés occupent les lignes 148 et 348 dans la capture APK à 83 s et dans Chromium. Le clic sur la pile ouvre puis ferme le carrousel. Voir `after83.png` et `pile-players-choice/open.png`, `closed.png`. | Les quatre salles du test sont moins nombreuses que les cartes du film. Le temps de déploiement complet reste à comparer avec le même contenu.
Rejeu | 6 scénarios de base, 6 avec les paquets APK et 12 de base élargis. 2 941 contrôles concordants, zéro refus, initialisation identique pour les 24 traces. | Le rejeu suit les décisions enregistrées. Les décisions différées et passives restent détaillées dans les journaux.
IA | 24 870 mesures concordantes, dont 10 908 ensembles de coups utilisables. Les 27 traces couvrent tous les appels de capacité consignés. | Zéro mesure indisponible sur ce corpus. Les autres graines ne sont pas couvertes.
Tutoriel | 3/3 graines, 37/37 contrôles rejoués et 9/9 directs par graine. Les 19 étapes UI passent sans saut. APK 2.2.6 sous BlueStacks et Godot dans Chromium suivis jusqu’au LEVEL UP de King Croak. | Une seule trace distincte pour les trois graines. Après le LEVEL UP, Chromium propose Liger’s Den. Dans les prises APK t52 et post, le plateau affiche déjà Adventure Phase et reste au même état. Le 14 décembre, l’oracle confirme huit choix et le film confirme l’absence de sélecteur. Voir le contrôle du quatrième tour.
Solo Chromium | Export temporaire instrumenté en lecture seule, clics et glissés Playwright, vitesse rapide. Après correction du bouton PASS, fin au tour 7, siège 1 à 10 âmes, écran de défaite, zéro erreur console. | Un premier essai s'est bloqué au tour 2. Avant correction, pause et reprise ont permis de finir un autre essai au tour 8. Le test `ai_refresh` échouait avant correction et passe après. La retouche finale de l’aperçu a été vérifiée séparément.
Salon Chromium | `web_online_smoke.py`, scénario p2, deux profils. 78 s de préparation puis 315 s de jeu, tour 7, siège 0 vainqueur, aucun problème signalé. | Export après le patch de rejeu, avant les retouches de plateau. Les décisions non pilotées peuvent expirer et être reprises par le serveur. Les parties par extension sont détaillées séparément.
Sons | 42 WAV et 2 MP3 contrôlés directement dans l’APK. Hachages SHA-256 identiques pour les 44 fichiers. Tests des appels, des six catégories de salles, des 15 boss APK et des limites du mélangeur. | Prises de sortie réelles ajoutées le 14 décembre. Le cumul de cinq retournements diffère encore. Voir le relevé sonore.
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
Power-Up Pack | Aucun paquet local | Tuile retirée | Aucune carte dans le catalogue. | Indisponible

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
