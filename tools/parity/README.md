# Harnais de parite Godot <-> APK

Deux harnais : `apk.py` (regles / IA, contre l'oracle .NET `tools/apk-oracle`) et `image_diff.py` (image contre image, ci-dessous). L'ancien harnais
JS <-> GDScript a ete supprime avec le code JS. Tout ce qui suit est **local** : les frames APK (`docs/reference/apk_orig*`), les captures Godot et les sorties sont ignorees par git.

## Contrôle de livraison

Pour rejouer les cas contrôlés avec le catalogue de 327 cartes, lancer ces commandes depuis la racine.

```powershell
python tools/verify_assets.py --strict-art
python tools/sync_implemented.py --check
python tools/run_godot_tests.py
python tools/parity/apk.py --seeds 1 2 3 4 5 6 7 --players 2 3 4 --strict-ai
python tools/parity/apk.py --tutorial
python tools/parity/web_capture.py
```

Le mode strict inclut l’initialisation et les mesures IA. Une différence, une requête IA indisponible, une mutation de l’état par la mesure ou une carte non reconnue font échouer le contrôle. Le rapport distingue les décisions implicites et passives.

## Comparaison complète dans Chromium

Avec les planches de l’APK 2.2.6 sous `apk-original/`, lancer `python tools/parity/test_card_textures.py` pour comparer les 189 textures décodées et leurs huit copies par défaut. Ce test local exige les planches sources. Il est indépendant du contrôle des 261 images rendues.

Lancer `python tools/parity/web_capture.py` après import du projet, avec les modèles d’export Web de Godot et Chromium de Playwright installés. Le script exporte une copie temporaire du projet avec la scène de capture comme point d’entrée. Il vérifie la résolution et transmet les images du jeu à `image_diff.py` sans modifier le client jouable. Chaque exécution crée un nouveau dossier sous `docs/reference/web` et un rapport de même nom sous `tools/parity/out`.

Les états contrôlés, les boss et les gestes proviennent de `capture_screens.gd`. Dans le scénario de liste publique, la scène simule le serveur absent sur le port 1. Les salons avec de vrais clients se testent séparément avec `tools/web_online_smoke.py`.

Le champ `sample` de `frame_pairs.json` désigne la prise à comparer quand plusieurs références partageaient un même nom. Les champs `godot` et `diagnostic` conservent le regroupement initial et déterminent les contrôles applicables. Les indices de `take_NNN` suivent l’ordre initial des références, à partir de zéro.

Conserver `frames.json` avec les PNG. Godot émet le compteur de trame après chaque rendu et avant l’encodage. Le rapport refuse une trame manquante ou réutilisée. Il distingue le nombre de prises du nombre de contenus RVB distincts, y compris pour les écrans immobiles. Les anciens dossiers sans manifeste nécessitent une nouvelle exécution.

Le second rapport `corpus.md` se trouve dans le dossier Chromium. Il mesure les 261 paires et vérifie les deux écrans gratuits de remplacement. Seul le bouton RULES est exclu des mesures sur `apk_orig/menu_main_single_multiplayer_options_store.png`, `apk_orig2/01_mainmenu.png` et `apk_orig2/menu2.png`. Le rectangle de 504 × 192 pixels commence en (988, 524). Les 258 autres comparaisons portent sur toute l’image.

Exécuter `python tools/parity/test_corpus.py` pour contrôler les limites du rectangle. Pour vérifier l’identité RVB et le cycle de King Croak, exécuter `python tools/parity/corpus.py DOSSIER_CHROMIUM --cycles docs/reference/web/evidence226 --strict`. Une différence sur un seul canal d’un seul pixel comptabilisé entraîne un code de sortie non nul. Les seuils de régression sont indépendants de ce critère.

## image_diff.py : ecart image APK / Godot (phase 5)

Pour mesurer les captures du navigateur, exporter le jeu puis lancer les deux commandes suivantes.

```
python tools/web_smoke.py --serve --shots docs/reference/web/smoke
python tools/parity/image_diff.py --web-smoke --check
```

Le rapport couvre cinq menus, la défausse initiale et la pause en 1920 × 1080. Les réglages sont capturés sur FAST comme dans la référence Android. Les deux vues du plateau dépendent des boss et du tirage. Un changement de décor peut dépasser les seuils même si les commandes sont alignées. Conserver les mesures et comparer aussi à état identique. Pour examiner une seule paire, ajouter par exemple `--only=03_settings`.

```
python tools/parity/image_diff.py --capture          # relance CaptureScreens (fenetre reelle, ~2 min) puis mesure + ecrit les PNG
python tools/parity/image_diff.py                    # mesure seule sur les captures deja la ; PNG dans docs/reference/diff/<frame>.png
python tools/parity/image_diff.py --check            # garde anti-regression : code 1 si un seuil est depasse ou une capture manque (pas de PNG)
python tools/parity/image_diff.py --only=<texte> --top=N --no-png --tag=<nom> --godot-dir=<dossier sous docs/reference>
python tools/parity/image_diff.py --freeze           # ecrit un plafond (ecart actuel + 20 %) dans les paires des kinds "freeze" qui n'en ont pas
python tools/parity/image_diff.py --tighten         # serre TOUS les plafonds a (ecart actuel x 1,15 + 0,3) et ecrit `state` (voir ci-dessous) ; a lancer apres une recapture complete
```

- **Entree** : `frame_pairs.json` (source versionnee, a editer a la main). Une entree par frame APK (263) : `godot` = nom de la capture (`docs/reference/godot_screens/godot_<nom>.png`,
  produite par `src/frontend/godot/tests/capture_screens.gd`) ou `null` avec `diagnostic` (112 vues complémentaires) ou `replacement` (deux écrans payants remplacés). Une paire peut porter des
  `mask` ([x, y, l, h, raison] : zone exclue, toujours avec sa raison), des `probes` (patch RGB moyen a comparer, tolerance), des plafonds propres `max_mean` / `max_pct` / `max_cell` / `max_chrome`
  (+ `limit_reason`). `kinds` donne les defauts : `ui` (ecrans de menu : moyenne <= 2 / 255, aucune cellule > 11), `board` (plateau : `chrome` = rectangles du decor fixe, plafonds geles par `--freeze`),
  `tutorial` (idem). Les captures 1600x1000 / 1440x1080 / 2560x1080 ne sont pas comparees (le rognage central n'a pas de sens apres mise a l'echelle).
- **Mesures** : ecart absolu moyen en gris (0-255), part de pixels > 16, grille 12 x 7 (pire cellule), SSIM par blocs de 16, moyenne sur le `chrome` du kind (hors masques), sondes RGB.
  Sorties : `tools/parity/out/<tag>.md` / `.csv` (tableau trie pire d'abord), PNG 2 x 2 (APK | Godot | diff x4 | carte de chaleur, masques en magenta).
- **Lecture** : un ecart de contenu (autres cartes, autre heros, autre boss) n'est pas un defaut ; le `chrome` (titre, defausse, colonne de droite, plaque de phase, PASS TURN) et tous les ecrans `ui`
  sont les seuls juges. Les plafonds des paires `board` sont un cliquet : les baisser quand un ecart est corrige, jamais les monter sans raison ecrite.
- **`state` / `state_reason`** (ecrits par `--tighten`) : `chrome` = l'etat de la frame APK est reproduit, l'ecart restant est du chrome + le plancher de mesure (frames APK un peu floues : ~1,5 a 3 de moyenne meme alignees au pixel) ;
  `content` = etat de partie ou image d'animation differents (autre phase, autre boss, carrousel qui s'ouvre a un autre instant...), la raison est dans `state_reason`. Critere : `ui` moyenne <= 2,5 ; `board` chrome <= 6 et pire cellule <= 40 ; `tutorial` moyenne <= 4,5. Un `state_reason` ecrit a la main est conserve.
- **Plancher** : une frame APK alignee a (0, 0) sur l'image Godot donne encore ~1,5 a 3 de moyenne en gris sur les fonds (flou de la capture BlueStacks) : sous ce seuil un ecart n'est pas un defaut.
- **Ajouter un etat** : creer la capture dans `capture_screens.gd` (groupe par defaut, sinon `--check` ne la voit pas apres un `--capture`), puis la paire dans le JSON.

## apk.py : oracle des regles
Fichiers Godot associes : `src/frontend/godot/tests/apk_parity.gd` + `ApkParity.tscn`, `scripts/ApkParityTrace.gd`.

## Machine de phases de reference (APK 2.2.6, verifie)

`GameBoard.GamePhases` (`DBMGameModel.Logic/GameBoard.cs`) — **13 phases**, pas 6 :

```
Setup_a  -> DrawRooms(5) + DrawSpells(2) + DiscardCardsInHand(2)      (le mulligan)
Setup_b  -> CheckAllPlayersDiscardsTwoCards()
Setup_c  -> DeactivateLastActivePlayer + RevealAllRoomCards()
BeginningOfTurn -> RevealItems + RevealHeroes, puis DrawRooms par joueur
                    (ou ChooseCardTypeToDraw si IsCanChooseCardToDraw),
                    CheckTriggerInDungeon<AtTheBeginingOfYourTurn>
BuildPhase_a -> ChooseNextActivePlayer ; reste en _a tant qu'il reste un joueur vivant
BuildPhase_b -> DeactivateLastActivePlayer + RevealAllRoomCards   -> les salles se revelent ICI
ExtraBuildPhase -> un joueur de PendingExtraBuiltTurns rejoue son tour
BaitPhase -> AssignHeroesToDungeons
AdventurePhase_a -> ChooseNextActivePlayer   AdventurePhase_b -> ChooseNextActiveHero
AdventurePhase_c -> ProccessActiveHero
EndOfTurnPhase -> RestoreDungeon + ReactivateAllRooms + CheckEndOfGame
EndOfGame
```

Regles cle :

- **Ordre de tour** : `PlayersPriorized => Players.OrderBy(p => p.PlayerId)`, et
  `PlayerId` est attribue dans `InititalizeGameBoard` par **XP decroissant**. Le
  boss le plus fort construit donc en premier. (ancien moteur JS : meme ordre).
- **`ExtraBuildPhase`** est declenche par `PendingExtraBuiltTurns` en
  `BeginningOfTurn` ou `BaitPhase`.
- **Aucune salle initiale.** `InternalInititalizeGameBoard` ne construit que les
  quatre pioches. Le premier coup `buildInitialRoom` du JS et du port est donc
  **inventé** : dans l'APK la premiere salle se pose en `BuildPhase_a` comme
  n'importe quelle autre, et se revele en `BuildPhase_b`.

---

# Parite Godot <-> APK ORIGINALE (`python tools/parity/apk.py`)

`tools/apk-oracle` fait jouer `DBMGame.dll` 2.2.6
(IA originale contre IA originale) et trace chaque phase, action et decision.

```bash
python tools/parity/apk.py                                     # graines 1-3 x 2 et 3 joueurs (BaseDeck), ~15 s : doit rester 6/6 OK
python tools/parity/apk.py --seeds 4 5 6 7 --players 2 3 4     # « wide » : 12/12
python tools/parity/apk.py --decks BaseDeck,PlayerChoice,HiddenHeros,ToolsHeroKind   # 6/6 ; un paquet a la fois : voir « Paquets supplementaires »
python tools/parity/apk.py --skip-gen                          # rejoue les traces deja generees
python tools/parity/apk.py --skip-gen --ai-agreement           # + accord de l'IA Godot avec l'IA oracle par type de coup (voir « Accord de l'IA »)
GODOT=<exe> python tools/parity/apk.py                         # sinon tools/godot_exe.py : C:/Tools/Godot/...console.exe, puis `godot`
APK_PARITY_OUT=<dossier> python tools/parity/apk.py            # dossier de sortie dedie
```

**Local uniquement, pas en CI** : l'oracle exige `DBMGame.dll` (dans `apk-original/`, non versionne) et le SDK .NET.
Ne jamais lancer deux rejeux en parallele (un seul Godot a la fois) ; chaque run efface son dossier de sortie, donc un `APK_PARITY_OUT` distinct par run.

Sortie : `tools/parity/out/apk/` (ou `$APK_PARITY_OUT`, gitignore) = `oracle-*.json` (traces),
`gd-*.json` (projections Godot), **`report.json`** et un tableau en console.
Le harnais ne corrige aucune regle : il rapporte. Code de sortie 1 des qu'une trace n'est pas `OK` (ou si le rejeu Godot echoue), 0 sinon.

## Fonctionnement

1. `dotnet run --project tools/apk-oracle -- --seed S --players N --out ...` pour chaque trace.
2. `ApkParity.tscn` (`apk_parity.gd` + `scripts/ApkParityTrace.gd`) monte une partie Godot avec
   **les memes bosses et les memes pioches** (cartes C# `BMA006` -> `cards.json` par `id`,
   chaque instance gardant l'id d'instance de l'oracle dans `_oid`), puis rejoue les actions et
   decisions de l'oracle **comme des coups Godot** (`buildRoom`, `activateRoom`, `playSpell`,
   `openingDiscard`, `resolveChoice`, `adventureNext`, `pass`...). L'IA Godot n'intervient jamais.
   Un coup absent de `legal_moves` est un **REFUS** (consigne dans `events`, le rejeu continue).
3. `apk.py` projette l'etat de l'oracle de la meme facon et compare aux points de controle.

Le rejeu ne recoit aucune aide de regles : Godot implemente la salle initiale (`Setup_b`, un `buildRoom` par joueur) comme l'APK ; un `buildRoom` qu'il ne propose pas est un REFUS. Le harnais ne fait que synchroniser les phases (voir « Conventions de rejeu »).

## Conditions initiales (posees par le harnais)

- Bosses : ceux de l'oracle. `pid` Godot = `playerId` - 1 ; les joueurs sont inseres par `PlayerId` croissant (comme `Match.new_match`), pas dans l'ordre des sieges de la trace : les effets sur « tous les joueurs » (Jeopardy) suivent `InGamePlayersPriorized`.
- Pioches : celles de l'oracle **apres la distribution d'ouverture** (champ `deckOrders` ajoute au
  step `Setup_a` de la trace, seul changement dans `tools/apk-oracle` : `AvoidMulliganCondition`
  remelange tout le paquet quand une main a >= 4 salles avancees ou >= 4 memes tresors, donc
  `initial` seul ne suffit pas). Sommet en premier cote oracle, inverse cote Godot (`pop_back`).
  Une seule pioche heros, dans l'ordre oracle (le port a deux pioches ordinaires/epiques).
- Mains d'ouverture : les `options` de la decision `discard` de l'oracle ; la defausse de 2 cartes
  est ensuite rejouee via `openingDiscard`.
- `Match._start_turn` est retenu (`ApkMatch`) jusqu'au step `BeginningOfTurn` de l'oracle.

## Parite d'initialisation (`initParity`, R-D15 / T-A07)

Le rejeu ci-dessus **recopie** les pioches et les mains de l'oracle : il ne mesure pas l'initialisation de Godot. `InitParity.tscn` (`init_parity.gd`) la mesure :
pour chaque trace, `Match.new_match(n, 0, paquets, graine)` (tous les sieges IA, comme l'oracle) tire avec `DbmRandom(graine)` dans l'ordre de `GameBoard.InternalInititalizeGameBoard`
(heros, salles, sorts, objets), puis les boss des IA (`Except(...).Shuffle().Take(k)`), puis la distribution (`Setup_a` : 5 salles, 2 sorts, `AvoidMulliganCondition`).
`apk.py` compare, par trace : boss des sieges, rang PlayerId, les quatre pioches avant distribution (carte et UniqueID ; heros et objets : carte seule, Godot ne les numerote pas),
les mains d'ouverture avant defausse (`options` de la decision `discard`), les quatre pioches apres distribution (`deckOrders`, mulligan compris).
Resultat dans `report.json` : `initParity` (`traces`, `ok`, `mulligans`, `mulliganOk`, `list[].diffs`) ; l'etape se saute avec `--no-init-parity` ; un ecart fait echouer le script.
Ce que cela ne couvre pas : les tirages APRES la distribution (melanges de defausse, `Shuffle()` de l'IA : elle est rejouee, pas simulee) ; le premier joueur est le rang PlayerId 1 (XP le plus haut), pas observe en jeu.

## Paquets supplementaires (`--decks`)

`--decks` est passe tel quel a l'oracle (`GameDecks` : `BaseDeck`, `PlayerChoice`, `HiddenHeros`, `ToolsHeroKind`). Le moteur Godot les nomme par
`set` dans `cards.json` : `players-choice` (KSA, 11 cartes), `hidden-heroes` (BMH, 41 heros), `tools` (THK, 25 cartes) ; le jeu de base est toujours
present (`GamePlayBaseScene` : `cardDecks = { BaseDeck } + extensions`), les autres se combinent librement (`ExpansionScene`).

- **PlayerChoice** : 7 bosses, 3 heros epiques, T.P.K. Les capacites sont lues dans `cards.json` (`levelUp`, `ability`, `heroAbility`, extraits de
  `data.json`), pas par id. Level-ups passifs (`IsLevelUpUnlocked`) : KSA001 `AddTreasuresToDungeon` (`BossEngine.dungeon_treasures`), KSA005
  `LastRoomDealDamage` (`room_damage_with_modifiers`), KSA006 `AddSoulsToBoss` (`CardDB.passive_souls`) ; KSA007 `MultiplyTreasuresDungeon` ; avec
  choix : KSA002 `RearrangeDungeon` (`rearrange-dungeon`), KSA003 `PutCardInHand` (`search-spell`), KSA004 `PlaceAtScorekeep` (`steal-hero`). Heros :
  KSA014 `LuredByWounds`, KSA016 `HeroResistDamageRoomType`, KSA017 `DeactivateDungeonAbility` (`BossEngine.abilities_locked`).
  **T.P.K.** (`IUntilEndOfGameCommand`) quitte la defausse pour rester chez le lanceur ; la condition (les 4 classes face cachee) se lit sur le
  scorekeeping de la **cible** choisie. Un humain n'a que lui-meme (`BossOwner`) ; l'IA de l'oracle (`AbilityCalculator.CheckKSA013`) designe tous les
  joueurs et `SetTarget` garde le premier (le boss de plus haute XP) : le harnais ouvre ce choix (`G.aiTargetsAllBosses`) pour rejouer l'oracle.
- **HiddenHeros** : les 41 BMH ont `ReplacesCardNumber` = BMA056-096 (memes stats). `GetCardInfoFromDeck` ecarte donc les BMA : aucune regle propre, les
  regles de heros se lisent sur `lure` / `treasures` (`CardDB.hero_lure`), plus sur l'id (`BossEngine.lure_target` etait cable sur BMA080).
- **ToolsHeroKind** n'est **pas jouable dans l'APK 2.2.6** : `CardInfoService.GetAvailableDecks` l'exclut (comme `PowerUpPack`), le magasin l'affiche
  « COMING SOON », son `data.json` n'a aucune capacite (salles, sort et objets : `null`), pas de `ai_info.json` (l'IA leve des qu'une salle THK est
  en main) et `FlipItem.Execute` leve `NotImplementedException`. Le moteur ne fait que `RevealItems` (1 objet par tour, 2 a 4 joueurs, vers
  `RevealedItemsQueue`). L'oracle le charge par reflexion avec des infos IA vides (`tools/apk-oracle/Program.cs`) pour verifier que les regles se
  reduisent a cela : objets inertes, salles ordinaires, THK025 injouable. Godot : `G.decks.items` + `G.itemQueue` (`Match._reveal_items`),
  la case a cocher est grisee dans le menu.

## Points de controle et champs compares

Godot enchaine des phases en un seul coup (fin de BUILD -> leurre -> aventure ; fin d'aventure ->
tour suivant) alors que l'oracle expose chaque `NextStep`. Pour `turnstart` et `bait`, Godot
photographie donc son etat **au moment exact** (surcharges de `_start_turn` et `_init_adventure_phase`) ;
les autres points utilisent la projection prise apres le step oracle correspondant.

| Point (step oracle) | Champs compares |
|---|---|
| `setup` : derniere `discard` de `Setup_a` | `phase`, pioches/defausses, `players.*.hand`, `.spells` |
| `turnstart` : phase `BeginningOfTurn` | `phase`, `turn`, `town`, pioches/defausses, `players.*.{souls,wounds,hand,spells,dungeon,entrance}` |
| `build` : phase `BuildPhase_a` avec joueur actif | `phase`, `turn`, `active`, `players.*.{hand,spells,dungeon,pending}` |
| `bait` : phase `BaitPhase` | comme `turnstart` (apres leurre : `entrance` et `town` significatifs) |
| `adv` : phase `AdventurePhase_c` (une salle ou la sortie du heros) | `phase`, `hero.{card,hp}` du heros actif, `players.*.{souls,wounds}` |
| `over` : `EndOfGame` | `phase`, `winner`, `players.*.{souls,wounds}` |

Projection : `hand` = codes des salles en main (trie), `spells` = codes des sorts (trie),
`dungeon` = piles de salles non vides, fond -> entree, sommet de pile en premier,
`pending` = sommet encore face cachee, `entrance` = codes des heros (trie), `town` ordonne,
pioches = `heroes` (ordinaires + epiques), `rooms`, `spells`, `discardRooms`, `discardSpells`.
`souls`/`wounds` sont les totaux (`CardDB.total_souls/total_wounds` vs `Souls`/`Wounds` C#).
`active` n'est pas compare quand l'oracle repete le joueur apres une fenetre de sorts ou sa propre construction.

Conventions de rejeu (harnais seulement, aucune regle) :

- `Setup_c`/`BeginningOfTurn` : un joueur dont l'IA oracle n'a pas pose de salle initiale fait `passBuild` cote Godot ; un `ExtraBuildPhase` oracle sans `buildRoom` derriere ferme le tour supplementaire Godot (`forcedBuild`).
- `playRoomAbility` est **retenu** jusqu'au prochain step de phase avec ses decisions : l'oracle met la capacite en file et ne l'execute qu'au `NextStep` suivant, apres d'eventuelles actions de l'IA ; Godot l'applique tout de suite. Trois cas :
  - **All-Seeing Eye (BMA025)** repondant a un sort n'est **jamais retenu** : `EnqueueAbilityTransaction` met la transaction du joueur du tour en tete et `OnAbilityApplyRequest` replace un Counterspell avant sa cible (`GameBoard.cs:1317-1332`, `:754-769`) ; la pile Godot rend cet ordre, mais seulement si l'Eye est applique pendant que le sort attend encore (les « pret » suivants le resolvent). Retenu, il arrivait apres la resolution du sort (s33-p2@37, s19-p4@359, s20-p4@368).
  - Activation **recouverte** par la construction suivante de la meme action IA : seules les capacites « Destroy this room » levent a l'execution (`GameBoard.DestroyRoom` : `Dungeon.First(slot => slot.TopRoom == room)`, `GameBoard.cs:838`, premier effet de BMA009/027/030/038/039) -> `FIZZLE` (exception C# loguee, rien ne s'execute). Dracolich Lair / Witch's Kitchen (BMA013/024) n'ont aucun effet lie a la position (`Ability.DoEffect` execute les effets dans l'ordre) : l'oracle les execute quand meme (defausse + pioche, s36-p4@357-364). Godot ne sait les appliquer que sur la salle du dessus : le harnais les rejoue juste AVANT la construction qui les recouvre (`_release_covered`), sauf si la carte construite est l'une de leurs cibles en main (cas `_stale_hand_targets`).
  - Sinon : applique au step de phase suivant, avant la fermeture de la fenetre (`_release_held`).
- `HeroDiesInThisRoom` est execute par l'oracle un `NextStep` apres l'ajout de l'ame : `ApkMatch._hero_died_trigger` retient le declencheur jusqu'au step suivant.
- Une **fenetre de sorts avant la revelation** (`buildWindow`) n'est close que par une decision de revelation : les decisions passives de Goblin Armory / Dizzygas Hallway (`Boss.GetPassiveDamage`, `@-`) ne la ferment pas (Jackpot Stash s'active apres elles, avant la revelation : s23-p2@330 ; sinon le niveau Gorgona se declenchait trop tot et tuait un heros de la ville).
- Photo `bait` : `_refresh_bait_snap` rafraichit aussi `souls`/`wounds`/`entrance` (une capacite de la fenetre, Zombie Prison, agit AVANT le leurre cote oracle alors que Godot a deja enchaine : s21-p4@518-527) ; la ville reste celle du leurre.
- `AdventurePhase_b` sans heros pour le joueur actif : le `pass` Godot est immediat, **sauf** si un SORT (ou une capacite de salle du joueur actif lui-meme : Dracolich Lair, s20-p2@677, s28-p3@329) est joue avant le prochain `NextStep` execute (`_window_has_spell` -> `_pass_idle`, au step de phase suivant) : Trepidation sur un autre joueur depend du joueur actif (`SpellEffects._trepidation`, `stackActivePlayer == tid` retire le heros de la cible) et l'oracle garde le lanceur actif jusqu'a `AdventurePhase_a` (s35-p2@231-238). Sans sort, un heros ajoute par une capacite (Zombie Prison) ne doit pas entrer : `ChooseNextActiveHero` a deja designe personne (s24-p4@266-272).
- Auto-DONE de la construction (`_build_and_done`) : pas de `passBuild` si le meme joueur construit encore avant le prochain `NextStep` execute (`_builds_again`) : l'IA joue Motivation (BMA050) apres sa 1re construction puis pose la 2e (s30-p4@305-314).
- `_close_forced` (tour supplementaire sans construction) ne ferme pas le tour Godot quand l'oracle enchaine un autre `ExtraBuildPhase` du meme joueur (Construction Zone puis niveau King Croak, s38-p3@98-99).
- **Transaction annulee** (`CANCELED`) : deux capacites en file designent le MEME heros a leur mise en file (Seducia niveau 2 + Mimic Vault, s26-p2@124-127 ; Gorgona + Mimic Vault, s36-p3@186-190) ; la 1re execute `RemoveHeroFromGame`, qui retire aussi les transactions en file ciblant ce heros (`GameBoard.cs:743 RemovePendingTransactionsByTarget`). Godot ouvre le 2e choix apres le 1er : le harnais le ferme sans effet (`pick-hero` / `kill-hero` dont la cible oracle est deja a une entree). Classe : IA oracle (les deux IA choisissent la meme cible).
- Tirages « au hasard » (`_involuntary_losses`) : les cartes designees par les decisions des deux fenetres precedentes (un `NextStep` execute les transactions decidees avant lui) ne sont pas des pertes involontaires (Draculord vole BMA055 puis Specter's Sanctum defausse au hasard BMA052 : s31-p2@185-188).
- Les decisions de declencheurs arrivent dans le journal AVANT le step qui les execute : une decision sans choix Godot correspondant est retenue (2 steps de phase) puis rejouee des qu'un choix du bon joueur s'ouvre (`_late`).
- Diagnostic : `godot ... ApkParity.tscn -- --traces=<dossier> --only=s5-p2 --dbg=480-498` imprime l'etat Godot (phase, joueur, pv/salle du heros, effets, choix ouvert, entrees) apres chaque step oracle de la plage ; `forced=<carte>` / `window` indiquent un tour de construction force / une fenetre de sorts ouverte, `-- --dbglog=N` affiche N lignes du journal Godot (3 par defaut), le choix ouvert porte le nom du boss/salle qui l'a cree (`pick-hero[Seducia]`).
- Un choix Godot dont le `bossName` est celui d'une AUTRE carte que le proprietaire de la decision oracle (Monstrous Monument + King Croak, meme carte visee) fait attendre la decision (`_late`).
- Controles non comparables (`apk.py`) : `build` au `NextStep executed:false` qui clot la construction (Godot a deja enchaine revelation/leurre/aventure), `adv` quand Godot est deja `over` ou que l'oracle a un heros a hp <= 0 en attente de `ProccessActiveHero` (Godot le retire et compte l'ame tout de suite).
- Les tirages « au hasard » (`forcedRandom`) ne proposent que les pertes a venir (`seq` >= step courant).

Une fenetre de pause d'aventure Godot (`post-damage`, `pre-exit`) = fenetre
de sorts de l'oracle, tous les joueurs « passent » ; un `spellBattleReady` fait passer le repondant
que Godot attend ; `AdventurePhase_c` = un `adventureNext`, sauf un step `detail.executed == false` (l'oracle sort de `NextStep()` sans phase quand un duel de sorts se termine, `GameBoard.cs:318`) qui n'est pas rejoue ; une `decision` oracle sans choix en attente
cote Godot est comptee dans `stats.decisionsSkipped` ; un choix Godot que l'oracle n'a pas resolu est
pris a l'option 0 (`AUTO-CHOICE`) pour ne pas figer la partie ; si Godot a deja fini le tour que l'oracle
deroule encore, plus aucun coup n'est joue (REFUS `Godot a deja termine ce tour`).

## Lire le rapport

`status` = `OK`, `REFUS@seq` ou `DIVERGE@seq` (le plus precoce des deux). Par trace :
`firstRefus`, `firstDivergence` (seq, phase, champ, valeur oracle, valeur Godot), `firstByField`
(premiere divergence de chaque groupe de champs sur toute la trace : sert a classer les causes, car
tout ce qui suit la premiere divergence est en cascade), `stats`, `matched/checks`.

## Decisions oracle ignorees (`stats.decisionsSkipped`)

Le total ne dit pas *quelles* decisions sont ignorees : `stats.skippedBy` les ventile par classe `site:decision:tCible`
(`tCible` = rang du fournisseur de cible dans la capacite, `BaseTargetProvider.UniqueID`) et `apk.py` l'agrege dans `report.json`
(`skippedBy`, `decisionsSkipped`, `spellTargetUnmatched`) et l'imprime sous le tableau. Par classe : `n` (comptages, une decision retenue
puis re-tentee compte plusieurs fois), `distinct` (seq differents), `replayed` (retenues puis finalement rejouees : elles restent
comptees ignorees), `cards` (`carte@action oracle parente`, `-` = declencheur/phase), `ex` (3 exemples seq/phase/joueur/carte). Sites :
`noChoice-*` / `otherPlayer-*` (aucun choix Godot ouvert / choix d'un autre joueur ; `-dropped` abandonnee, `-late` retenue dans `_late`,
`-deferred` dans `_deferred`), `openingDiscardMismatch`, `otherCardChoice`, `implicitTargetNoOption`, `implicitTargetConsumed`.
`-- --skip-ex=N` (option de `apk_parity.gd`, pas de `apk.py`) releve jusqu'a N exemples par classe (diagnostic : tous les cas = 99999).
Le comptage ne change ni le rejeu ni la projection (traces `gd-*.json` identiques a la base, hors ces champs).

**Pourquoi tant de decisions ignorees** : `TracingAI` (IA) enregistre une decision `resolveTarget` pour **chaque** fournisseur de cible
de chaque capacite, y compris `ThisRoom`/`BossOwner` (`NeedPlayerIteraction == false`) et les cas a candidat unique ; un humain
(`HumanPlayerInteraction`, `tryToAutoresolveTargets = true`, `SingleTargetProvider.TryToAutoresolve`) ne voit jamais ces decisions.
Quand l'IA remplit les fournisseurs d'une capacite d'un coup, la decision du 1er porte toutes les cibles et celle du 2e est vide.

Classement (a) benin, (b) choix Godot manquant, (c) bogue/artefact oracle. Mesure : defaut = graines 1-3 x 2/3 joueurs (432) ;
« s3 » = graines 3, 11, 40 x 2/3 joueurs (2211, dont s11-p3 et s40-p3 qui divergent deja pour d'autres causes).

| Classe | defaut | s3,11,40 | Verdict | Preuve |
|---|---|---|---|---|
| BMA020 Monster's Ballroom, `noChoice-dropped:t1/t2` | 266 | 2006 | (c) | Degats passifs (`RoomDamageEqualToCount` = `IPassiveDamageCommand`) : `Boss.GetPassiveDamage` cree et resout une `AbilityTransaction` a chaque calcul de degats, donc des decisions sans action ni phase (`@-`), comme Goblin Armory/Dizzygas (BMA015/029, deja exclus du compteur). s3-p2 : 133 x 2 ; s3-p2@128-129 |
| Cible non interactive (`BossOwner`, `ThisRoom`, `AllBoss`, `BossOpponents`, `HeroInThisRoom`) | 77 | 99 | (a) | `NeedPlayerIteraction = false`, autoresolue pour un humain. s1-p2@78 (BMA030 `ThisRoom`/`BossOwner`), s1-p3@53 (BMA022), s1-p3@377-378 (BMA003 t2) |
| Selection vide (2e fournisseur d'une capacite) | 31 | 34 | (a) | La decision t1 porte les cibles des deux fournisseurs, t2 est `chosen: []` : s1-p2@79, @116, @197 (BMA030, BMA051, BMA032) |
| Cible portee par `playSpell` (parent `playSpell`) | 26 | 32 | (a) | `_spell` choisit la variante de `playSpell` dont la cible recouvre la decision (`_refs`/`_intersects`) ; `spellTargetUnmatched` = 0 sur le defaut. s1-p2@115 (BMA051). 1 non apparie : s11-p3 (trace deja en echec) |
| Cible portee par `activateRoom` (BMA032 / BMA028 `AnotherRoom`) | 15 | 13 | (a) | `_ability` lit la salle visee dans les decisions imbriquees (`args[1]`). s1-p2@196 |
| Candidat unique autoresolu cote Godot | 5 | 9 | (a) | `TryToAutoresolve` (`num <= TargetsAmount`) : BMA011 en 2 joueurs (un seul adversaire, s1-p2@15, s3-p2@8), BMA014 avec 1 blessure (s2-p2@145 : `players.wounds = 1`), BMA024 avec 1 salle Monster en main (s11-p2@61, @99). Godot fait de meme (`_witchs_kitchen`, `_vampire_bordello`, `_specters_sanctum`) |
| Retenues puis rejouees (`replayed`) | 5 | 1 | (a) | BMA010 Open Grave t1 (`recover-card`, appariement exact : s2-p2@166 `DBGM`), BMA003/BMA008 t1 (`otherPlayer-deferred`) : le choix est bien rejoue, seul le premier passage compte |
| `openingDiscard` de Setup_a d'un autre joueur (`otherPlayer-deferred:discard`) | 3 | 6 | (a) | Rejouee des que le choix de ce joueur s'ouvre (`replayed` = n). s1-p2@2 |
| Cibles main perimees BMA013/BMA024 (`STALE-TARGET`) | 0 | 11 | (c) | Course de l'IA oracle (activation en file, main modifiee avant l'execution) : s11-p3@314, @428, @456 (BMA013) et s11-p2@32 (BMA024) ; voir « Limites assumees » |
| Succubus Spa sur son propre boss (BMA012) | 0 | 0 | - | Porte (IA-H47) : le siege IA se voit offrir l'option « soi-meme » (`chosen = [boss du joueur 1]`, s1-p3@60-61), la decision est appariee et mesuree (`target`) |
| **Total** | **432** | **2211** | | (b) : **aucun cas** |

Aucune classe (b) (choix que l'APK propose a un humain et que Godot resout seul) n'est prouvee sur ces traces. Limite de la preuve :
(a) « cible non interactive » repose sur le rang `tCible` -> fournisseur lu dans `data.json` (ordre des `Targets` des `Effects`) ; les
classes `otherCardChoice` (8 comptages, 3 decisions) n'ont jamais ete rejouees : BMA019/BMA022/BMA007 sont `BossOwner` (benin), BMA011
(s40-p3@222, 3 joueurs, trace deja en echec) designait un adversaire que Godot resolvait seul (filtre sur les porteurs de sort, supprime : le choix est maintenant ouvert sur tous les adversaires vivants).
**Seuil** : BMA020 est sorti de `decisionsSkipped` (compte a part : `stats.passiveSkipped`, `report.passiveSkipped`), sans changer le rejeu ;
nouveaux totaux : defaut **166** (+266 passives), wide **443** (445 avant le correctif de Specter's Sanctum, BMA011, qui propose maintenant tous les adversaires vivants : s4-p3 seq 151 et s7-p4 seq 465 sont rejoues), decks **163** (+28 passives), graines 3/11/40 : 205 (+2006). `apk.py` marque une
trace `SKIP` (statut non OK, code de sortie 1, raison dans `skipIssues` et en console) si une classe `skippedBy` n'est pas dans `KNOWN_SKIP`
(liste codee dans `apk.py`, 13 classes mesurees sur defaut + wide + decks), si `openingDiscardMismatch` apparait, ou si `spellTargetUnmatched` > 0.
Pas de plafond numerique par classe. Classes connues : `noChoice-dropped:resolveTarget:t1|t2|t3`, `noChoice-late:resolveTarget:t1|t2`,
`otherPlayer-deferred:discard`, `otherPlayer-deferred:resolveTarget:t1|t2`, `otherPlayer-late:resolveTarget:t1|t2`,
`implicitTargetNoOption:resolveTarget:t1|t2`, `otherCardChoice:resolveTarget:t2` (cibles `BossOwner`, benignes : 19 comptages sur wide).
**En attente** : `otherCardChoice:resolveTarget:t1` (wide 17, decks 2 ; BMA036 / BMA037 interactifs, BMA011 pour les restes) est signale
(`skipWarnings`, avertissement console, `WARN_SKIP_KEYS` dans `apk.py`) mais ne fait pas echouer, tant que la classification n'est pas tranchee ;
l'exemption est PAR CLE : toute autre cle `otherCardChoice:*` fait echouer la trace.

Depuis le 25 novembre 2026, les proprietaires passifs BMA015 (Goblin Armory) et BMA029 (Dizzygas Hallway) sont aussi ajoutes a `passiveSkipped` avant leur retour anticipe. Comme BMA020, ces nombres mesurent des requetes repetees de calcul des degats, pas des activations distinctes ni des choix de joueur. Les totaux historiques ci-dessus restent ceux des executions d'origine.

## Accord de l'IA (`--ai-agreement`, lot 1.2)

```bash
python tools/parity/apk.py --skip-gen --ai-agreement     # sur des traces deja generees (APK_PARITY_OUT=<dossier avec oracle-*.json>)
godot ... ApkParity.tscn -- --traces=<dossier> --ai-agreement [--ai-ex=N]     # N exemples de desaccord par type et par trace (6 par defaut)
```

A chaque decision de l'IA oracle (`TracingAI`), le rejeu demande a l'IA Godot (`AI.gd` : `AI.pick_move`, `AI.score_move`, `AI.select_opening_discards`)
ce qu'elle jouerait sur **le meme etat Godot, juste avant que le harnais applique le coup oracle**, et compare. Sortie : `report.json`
(`aiAgreement` global et, par trace, dans `traces[*].aiAgreement`) et un tableau console. Mesure pure : les requetes ne modifient rien
(`hash(G)` avant/apres, compteur `mutations` = 0 ; `legal_moves` copie deja `G` pour tester les capacites), le rejeu ne depend jamais du resultat ;
`report.json`, `gd-*.json` (hors cle `aiAgreement`), statuts et projections sont **identiques** avec et sans l'option (verifie sur les 18 traces ;
duree du rejeu +15 % environ). Sans l'option : aucun appel a l'IA, comportement inchange.

**Definition de l'accord** (par type ; « meme carte » = meme code, une autre copie ne compte pas comme desaccord ; le departage de Godot est celui de
`pick_move` : premier meilleur score) :

| Type | Point de mesure (harnais) | Accord si |
|---|---|---|
| `build` | `buildRoom` oracle, avant la pose | le meilleur `buildRoom` de Godot est la meme carte **et** le meme emplacement (pile recouverte, ou « nouvelle pile ») |
| `buildCard` | idem | la meme carte (emplacement ignore) |
| `buildSlot` | idem | etant donnee la carte de l'oracle, Godot choisit le meme emplacement parmi les coups de cette carte |
| `discard` | defausse d'ouverture (`Setup_a`) | `select_opening_discards` rend le meme multiensemble de 2 codes |
| `usableSet` (diagnostic) | chaque appel d'`UseAbility` de l'oracle (cle de tete `abilityChoices` de la trace), mesure juste avant le step suivant | cartes jouables de l'oracle (`CanPlayerPlayAbility`, avant les `CheckXXX`) == cartes de l'APK qui ont un coup legal `playSpell` / `activateRoom` chez Godot ; mesure la LEGALITE du moteur, pas l'IA. Seul BMA053 Teleportation (heros ACTIF) est retire des deux ensembles quand la fenetre APK n'existe pas chez Godot (oracle deja au joueur suivant, ou AdventurePhase_c apres la fin d'un heros ; `unavailable.usableSet:BMA053:window`) |
| `eligibleSet:spell` / `:activate` / `:pass` | idem | l'ensemble des capacites **eligibles** (un `CheckXXX` non nul, une entree par instance de carte) de l'IA Godot (`ApkAI.abilities`) == celui de l'oracle ; le suffixe est ce que l'oracle a tire (un sort, une capacite de salle, rien : ensemble vide) |
| `chosenInSet:spell` / `:activate` | idem, l'oracle a tire une capacite | la carte tiree par l'oracle est dans l'ensemble de Godot |
| `spellTarget` / `activateTarget` | idem, carte tiree dans l'ensemble de Godot | la cible preregle de Godot pour CETTE carte == celle de l'oracle (instances de cartes, par effet et par fournisseur de cible, `SetSelectedTargets`) ; `spellTargetShuffle` / `activateTargetShuffle` : cartes dont la cible vient d'un tirage (`Shuffle()` : BMA040, BMA047, BMA009), comptees a part |
| `target` | choix Godot ouvert, avant `resolveChoice` | meme indice, ou option equivalente (memes codes de cartes designees, meme joueur proprietaire, meme pile) ; les options non appariees ne comptent pas. Cible DETERMINISTE (`TriggerCalculator`, ou cibles preregles de la capacite tiree par l'IA) |
| `targetShuffle` | idem | idem, quand la cible vient d'un tirage : cle `shuffled` de la decision oracle (voir « etape 3 ») ou `shuf` de la reponse Godot (cibles preregles de `CheckBMA009`, `The Brothers Wise`) ; hors seuil, accord attendu ~ 1/n |
| `targetPass` | idem, l'oracle ne designe rien d'un choix facultatif (`optional`) | Godot ne designe rien non plus (`resolveChoice -1`) |
| `draw` | `chooseDraw` (Haunted Library) | meme pile (salles / sorts) |
| `pass` | `passBuild`/`pass` rejoue par le harnais parce que l'IA oracle n'a rien joue (salle initiale, tour de construction, tour supplementaire, repondant de Spell Battle) | `AI.pick_move` ne propose aucun coup actif (null, `passBuild`, `pass`, `adventureNext`) ; sous-classes `pass:setup|build|extra|respond`, et `passAlt:*` = ce que Godot jouerait a la place |

Colonnes : `n`, `agree`, `%` ; `forces` = un seul candidat distinct (accord automatique) ; `n>=2 cand.` = decisions avec au moins 2 candidats distincts
(le vrai taux de decision) ; `indiff.` = desaccords ou le coup oracle a **le meme score** que le choix Godot (l'IA Godot ne les distingue pas et prend le
premier). Un coup requete indisponible (aucun coup legal, choix deja ferme) va dans `unavailable`, hors `n`. Les repondants de Spell Battle dont le
joueur n'est pas celui que Godot attend ne sont pas comparables (`unavailable.pass:respond-order`) ; aucun cas sur les 18 traces.

**Nature de la mesure** : l'oracle joue avec **`FixedAI`** (`tools/apk-oracle/Program.cs:119`), pas avec `StatisticAI` : `SelectRoomToBuild`,
`SelectPositionToBuild` et `DiscardCards` y sont des **argmax deterministes** (salle : valeur `RoomCalculator.CalculateValue` avec modificateurs, egalite ->
degats decroissants puis ordre de la main ; emplacement : `DungeonSlotCalculator`, egalite -> degats du dessus croissants puis index ; defausse : les 2
valeurs les plus basses, tri stable). Seuls `SelectWhereToDrawFrom` (pioche Haunted Library), `SelectAbilityToUse` (capacite / sort, tirage
`RandomSelection` selon des probabilites) et les cibles de declencheurs passent par `StatisticAI`/`RandomAI` : ils sont aleatoires. L'accord point a point est
donc impossible pour `draw` ; pour les capacites (etape 2) on mesure les ENSEMBLES (`eligibleSet`, `chosenInSet`), voir plus bas. Une partie des cibles est aussi tiree (`Shuffle()` : `TriggerCalculator.cs` 363/401/615/621/643,
`AbilityCalculator.cs` 485/864/969 ; cartes piochees dans une defausse, sort au hasard...), ce qui borne `target` (typiquement `recover-card`) jusqu'a l'etape 3, qui les compte a part (`targetShuffle`).
Depuis l'etape 2 la trace porte, pour chaque appel a `SelectAbilityToUse`, l'ensemble des capacites eligibles (voir « Apres le lot 1.2, etape 2 »).

**Mesure initiale** (18 traces : defaut graines 1-3 x 2/3 joueurs + wide graines 4-7 x 2/3/4 joueurs, `BaseDeck`, 6/6 et 12/12 inchanges ; `AI.gd` non modifie) :

| Type | n | accord | % | forces | n>=2 cand. | accord | % | indiff. |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| build (carte + emplacement) | 444 | 306 | 68,9 | 19 | 425 | 287 | 67,5 | 33 |
| buildCard (carte seule) | 444 | 327 | 73,6 | 80 | 364 | 247 | 67,9 | 13 |
| buildSlot (emplacement, carte oracle) | 444 | 412 | 92,8 | 134 | 310 | 278 | 89,7 | 29 |
| discard (ouverture) | 51 | 4 | 7,8 | 0 | 51 | 4 | 7,8 | 0 |
| spell (jouer tel sort ou passer) | 102 | 85 | 83,3 | 0 | 102 | 85 | 83,3 | 2 |
| spellTarget (cible oracle) | 102 | 37 | 36,3 | 26 | 76 | 22 | 28,9 | 54 |
| activate (capacite de salle) | 142 | 70 | 49,3 | 0 | 142 | 70 | 49,3 | 11 |
| target (option d'un choix ouvert) | 210 | 82 | 39,0 | 10 | 200 | 72 | 36,0 | 126 |
| draw | 0 | 0 | - | 0 | 0 | 0 | - | 0 |
| pass (l'oracle ne joue rien) | 214 | 158 | 73,8 | 58 | 156 | 100 | 64,1 | 0 |

`draw` : `chooseDraw` n'apparait dans aucune de ces traces (BMA023 jamais distribuee, voir « Limites assumees ») ; chemin mesure mais non exerce. Defausses
forcees hors ouverture : l'oracle n'en trace aucune (`discard` n'existe qu'en `Setup_a`) ; celles des capacites passent par `resolveTarget` donc par `target`
(ex. `discard-spell[Dark Laboratory]`).

**Apres le lot 1.2, etape 1 (`ApkAI.gd` : valeur de salle, choix de la salle et de l'emplacement, abstention, defausse d'ouverture, probabilite de pioche)**
(memes 18 traces ; `APK_PARITY_OUT=tools/parity/out/ai1m/{default,wide}`, copies de `ai0` avec `--skip-gen`) :

| Type | n | avant | apres | % apres |
|---|---:|---:|---:|---:|
| build (carte + emplacement) | 444 | 306 | **444** | **100,0** |
| buildCard | 444 | 327 | **444** | **100,0** |
| buildSlot | 444 | 412 | **444** | **100,0** |
| discard (ouverture) | 51 | 4 | **51** | **100,0** |
| spell | 102 | 85 | 85 | 83,3 |
| spellTarget | 102 | 37 | 37 | 36,3 |
| activate | 142 | 70 | 70 | 49,3 |
| target | 210 | 82 | 84 | 40,0 (`_calculate_room_value` sans le +30 invente) |
| draw | 0 | 0 | 0 | - (non exerce) |
| pass | 214 | 158 | 168 | 78,5 (les 46 restants : capacites, etapes 2-3) |

**Seuil fixe : 100 % sur `build`, `buildCard`, `buildSlot` et `discard`** (0 desaccord, 0 indifference) ; les autres types restent a mesurer apres les
etapes 2 (sorts / capacites) et 3 (cibles). `draw` : la decision Godot tire desormais au sort (`rng <= p`, rng de la partie, comme `StatisticAI`) :
n = 0 sur ces traces, et un accord par tirage ne peut pas etre de 100 %. Les `pass:build` restants (21/34) sont des capacites que Godot activerait la ou
l'oracle ne joue rien (BMA032, BMA013, BMA030...), pas des constructions.

**Apres le lot 1.2, etape 2 (`ApkAI.gd` : sorts et capacites de salle, `AbilityCalculator.cs`)**

*Portage* : chaque `CheckXXX` est une fonction `_chk_XXX` de `ApkAI.gd` (commentaire `Fichier.cs:ligne`) : BMA040/047 (`_chk_040_047`), 041, 042, 043, 044, 045, 046,
048, 049, 050, 051, 052, 053, 054, 055, KSA013 ; salles BMA009, 013, 024, 025, 027, 028, 030, 032, 038, 039. `ApkAI.abilities(G, pid, moves, rng)` rend les
capacites eligibles (cartes de l'APK qui ont un coup legal ET un `CheckXXX` non nul, une entree par instance) avec leurs cibles preregles ;
`AI.pick_move` tire UNIFORMEMENT dans cet ensemble avec le RNG de la partie (`StatisticAI.RandomSelection`, toutes les valeurs valent 1,0), une seule fois par
fenetre de decision (BuildPhase_a, fenetre d'aventure, repondant de Spell Battle) puis construit. Une carte de l'APK sans `CheckXXX` n'est **jamais** jouee ; en Spell Battle
seuls BMA043 et BMA025 sont evalues. Les cartes wiki gardent `AiWiki.gd` / `TnlAbilities` / `RmbAbilities`.
Ecart assume : `CheckBMA040And047` (l.844-847) reprend la liste de salles **Trap** dans sa branche « heros actif » pour Giant Size aussi ; Godot garde le type de la carte
(une Trap n'est pas une cible legale de Giant Size : bogue du C#, pas une regle). Copies fideles de choix legaux mais etranges : All-Seeing Eye defausse d'abord Jeopardy,
puis Kobold Strike, puis un sort jouable ; Teleportation (BMA053) n'est jamais eligible (`Take(0)` : les PV apres le donjon ne peuvent pas etre <= 0 dans le slot 0).

*Changement de trace (oracle)* : `TracingAI.cs` branche un `TracingBrain` (FixedAI dont seul `SelectAbilityToUse` est recopie a l'identique de
`StatisticAI.cs:58-70` : memes appels `CalculateAbilityStatistics` puis un seul `NextDouble` pour la roulette) qui ajoute la cle de tete `abilityChoices` : par appel, `afterSeq`
(dernier `seq` attribue), joueur, tour, phase, `spellBattle`, `usable` (cartes jouables), `eligible` (carte + cibles preregles par effet et fournisseur) et `chosen`.
Aucun `seq` n'est consomme : **les 24 traces regenerees (defaut, wide, decks) sont identiques aux anciennes hors cette cle** (verifie, `steps`, `meta`, `result`... egaux).

*Mesure* (memes 18 traces, `APK_PARITY_OUT=tools/parity/out/ai2m/{default,wide}`, copies de `ai2` avec `--skip-gen` ; parite regeneree dans `ai2/{default,wide,decks}` : 6/6, 12/12, 6/6,
`decisionsSkipped` 166 / 443 / 163 inchanges) :

| Type | n | avant (etape 1) | apres | % apres |
|---|---:|---:|---:|---:|
| `eligibleSet:spell` (l'oracle a tire un sort) | 102 | - | 101 | 99,0 (**100** avec le bogue copie) |
| `eligibleSet:activate` (une capacite de salle) | 142 | - | 142 | **100,0** |
| `eligibleSet:pass` (l'oracle n'a rien d'eligible) | 7555 | - | 7550 | 99,9 (**100** avec le bogue copie) |
| `chosenInSet:spell` (ancien `spell` : 83,3 %) | 102 | 85 | 101 | 99,0 (**100** avec le bogue copie) |
| `chosenInSet:activate` (ancien `activate` : 49,3 %) | 142 | 70 | 142 | **100,0** |
| `spellTarget` (ancien : 36,3 %), hors `Shuffle` | 88 | 37 sur 102 | 88 | **100,0** |
| `spellTargetShuffle` (BMA040, BMA047) | 13 | - | 8 | 61,5 (tirage au hasard) |
| `activateTarget` (BMA013, 024, 027, 028, 030, 032, 038, 039) | 123 | - | 123 | **100,0** |
| `activateTargetShuffle` (BMA009) | 19 | - | 12 | 63,2 (tirage au hasard) |
| `pass` (l'oracle ne joue rien) | 214 | 168 (78,5 %) | 214 | **100,0** |
| `usableSet` (legalite du moteur, pas l'IA) | 7799 | - | 7065 | 90,6 a ce stade ; **100 %** apres la passe de legalite (voir plus bas) |

Le bogue de `CheckBMA040And047` (la branche « heros actif » reprend la liste des salles Trap pour Giant Size aussi) est PORTE dans le jeu (IA-H14 / IA-H71, `ApkAI.gd`, `SpellTargeting.gd`,
`SpellEffects.gd` : un siege IA peut viser une Trap avec Giant Size) ; l'ancienne option de mesure `--ai-copy-trap-bug` est supprimee, `eligibleSet` et `chosenInSet` sont a **100 %** partout sans option
(chiffres de la ligne ci-dessus : mesures avant le port, avec l'option).

*Desaccords restants (6 decisions sur 7799 ; tout le reste de la ligne = 0)* : cinq `eligibleSet:pass` et un `eligibleSet:spell` / `chosenInSet:spell`, tous BMA047 Giant Size :
s4-p4@116, @117, @244, @245, @246 (Godot propose Giant Size sur une Monster devant le heros ; l'oracle regarde ses salles Trap, il n'y en a pas devant le heros) et s5-p2@492
(l'oracle lance Giant Size sur une Trap, Godot le refuse : c'est le cas documente « Non reproduit » de `s5-p2@498`). Les cibles `Shuffle` (BMA040, BMA047, BMA009 : salle ou carte
de defausse tiree au hasard) ne sont pas reproductibles point a point : accord attendu ~ 1/n.

*Non mesure* (829 appels d'`UseAbility` sur 8628, `unavailable` du rapport) : 287 fenetres de Spell Battle ouvertes par une capacite de SALLE (l'oracle les ouvre ; Godot applique la
capacite tout de suite, sans pile : l'ensemble de l'oracle y est toujours vide) ; 369 + 69 fenetres d'aventure / de construction que Godot a deja enchainees (tour sans heros : un
humain n'a pas cette fenetre, voir « Limites assumees » ; `Godot a deja termine ce tour`) ; 63 pendant un choix ouvert de Godot, 41 apres la fin de partie Godot.

*Ecarts de LEGALITE du moteur reveles par `usableSet`* : corriges dans le moteur apres l'etape 3, voir « Passe de legalite du moteur » ci-dessous.

**Apres le lot 1.2, etape 3 (`ApkAI.gd` : cibles des declencheurs et des commandes, `TriggerCalculator.cs`)**

*Portage* : une fonction `_tr_XXX` par carte du switch de `TriggerCalculator` (commentaire `Fichier.cs:ligne`), aiguillee par `ApkAI.choose(G, pid, choix, rng, sel, memo)` d'apres le `bossName` du choix ouvert ;
`AI.pick_move` l'appelle des qu'un choix en attente est a ce joueur (`AI._score_choice` ne garde que les choix des cartes wiki : Healing Tank, Omega 42, `tnl-pick`). Cartes : Draculord
`CheckBMA001` (`steal-card`), Xyzax `CheckBMA002` (2 choix, liste memorisee), King Croak / Cleopatra `CheckBMA003/007` (`search-advanced`), Robobo `CheckBMA004` (c'est l'ADVERSAIRE qui
choisit), Cerebellus / Dark Laboratory `CheckBMA005/022` (`SelectSpellToDiscard`), Seducia `CheckBMA006`, Gorgona `CheckBMA008`, Open Grave `CheckBMA010`, Specter's Sanctum / Succubus Spa
`CheckBMA011/012`, Vampire Bordello `CheckBMA014`, Mimic Vault `CheckBMA036`, Monstrous Monument `CheckBMA037`, Hellcow / The Brothers Wise / Kaw'nee `CheclKSA002/003/004`. Les capacites de salle
que l'IA a TIREE (etape 2 : Dracolich Lair, Dark Altar, Witch's Kitchen, All-Seeing Eye, Torture Chamber, Zombie Prison) ouvrent leurs choix avec les cibles preregles (`AIPlayerInteraction.cs:45-74`,
`abilitySelected.GetSelectedTargets` avant `TriggerCalculator`) : `AI.remember` garde l'entree tiree par joueur. Un fournisseur SIMPLE (`SingleTargetProvider`) dont les cibles tiennent dans
`TargetsAmount` est pris tel quel (`StatisticsCalculator.cs:90-111`) : c'est l'auto-resolution du moteur Godot. Un `default:` du switch (Goblin Armory, Dizzygas...) rend une liste vide : rien n'est designe ;
quand le C# ne trouve rien (Seducia, Mimic Vault, King Croak sans salle batissable...) la reponse est l'abstention (`resolveChoice -1`) si le choix est facultatif, sinon l'ancien comportement (option 0).
Les deux piles de Godot rangent le SOMMET en dernier (`draw` = `pop_back`) alors que le C# enumere `DeckHeroes` / `DeckRooms` / `DeckSpells` du sommet au fond : `_cs_order` remet l'ordre du C#
pour les departages (Seducia a souls egaux : le heros du sommet de la pioche ; King Croak / Cleopatra a valeur egale).
Tirages (`Shuffle()` : un sort de Draculord, les 2 sorts de Xyzax, `SelectSpellToDiscard`, `CheckBMA009`, `CalculateSpellValue` de The Brothers Wise) : RNG de la partie Godot, signales (`shuf`).
Bogues du C# PORTES (IA-H37, IA-H47, IA-H63) : le cache `resolvingCard` / `targetIndex` / `selectedTargets` de `TriggerCalculator` (`ApkAI._tc_call`, memoire par partie et par siege `AI.memo_of`) rend des
cibles perimees (Mimic Vault et Open Grave aux activations suivantes de la meme salle, tout `CheckXXX` qui ne remet pas `resolvingCard` a null) ; Succubus Spa (`CheckBMA012`) range `player` avant
l'adversaire : le fournisseur `BossOpponent` recoit l'IA elle-meme au 1er appel (option « soi-meme » offerte aux sieges IA, `RoomAbilities._succubus_spa`) ; une liste vide, une cible qui n'est pas une option
ou une exception d'`InternalResolveTarget` = l'IA n'designe rien et `AbilityTransaction` abandonne (`resolveChoice -1`, offert aux sieges IA par `Match.legal_moves`, `usedThisTurn` rendu). Limite : une cible
perimee qui est une vraie carte HORS des options (p. ex. une salle de la defausse devenue sans objet) serait appliquee par le C# (`flag = true`, pas de revalidation) ; Godot abandonne. Copies fideles de choix
legaux mais etranges : Open Grave prend d'abord une salle NON batissable (`orderby` sur un booleen), Kaw'nee prend le heros de plus de PV de base (`Intersect` n'est jamais nul), Xyzax peut viser deux fois la
meme salle. Non porte : `CheckBMA033` Centipede Tunnel (carte jamais distribuee, `notInGameCards`) ; `CheckBMA017/019/021/031/034` (cible = soi-meme ou premier heros : le moteur les auto-resout).

*Changement de trace (oracle)* : `TracingAI.InternalResolveTarget` ajoute la cle `shuffled` a chaque decision `resolveTarget` : `RandomProvider.NumberOfCallsToNext` a change entre l'entree de l'appel et
l'appel du callback (donc un `Shuffle()` du `TriggerCalculator` a tire la cible ; les tirages des effets qui suivent le callback ne comptent pas). Comportement de l'oracle inchange : **les 24 traces
regenerees sont identiques aux anciennes hors cette cle** (verifie, y compris `steps`, `meta`, `result`).

*Mesure* (memes 18 traces, `APK_PARITY_OUT=tools/parity/out/ai3m/{default,wide}`, copies de `ai3` avec `--skip-gen` ; parite regeneree dans `ai3/{default,wide,decks}` : 6/6, 12/12, 6/6, `decisionsSkipped`
166 / 443 / 163 inchanges). Le type `target` se scinde en `target` (deterministe), `targetShuffle` (tirage, de l'oracle ou de la reponse Godot) et `targetPass` (l'oracle s'abstient d'un choix facultatif) :

| Type | n | avant (etape 2) | apres | % apres |
|---|---:|---:|---:|---:|
| `target` (cible deterministe) | 162 | 84 sur 210 (tous types confondus, 40,0 %) | 162 | **100,0** |
| `targetShuffle` (tirage `Shuffle()`) | 48 | (dans `target`) | 21 | 43,8 (tirage au hasard) |
| `targetPass` (abstention de Seducia) | 1 | - | 1 | **100,0** |

Sous-classes de `target` (toutes a 100 % : desaccords 0) : `dracolich-discard` + `recover-card[Dracolich Lair]` 38 + 38 (avant 18/38 et 6/38), `pick-opponent[Specter's Sanctum]` 16, `recover-card[Open Grave]` 10,
`destroy-room[Robobo]` 7, `pick-hero[Mimic Vault]` 6 et `[Seducia]` 6, `search-advanced[Cleopatra]` 5 et `[King Croak]` 4, `revive-hero[Zombie Prison]` 5, `pick-opponent[Torture Chamber]` 5, `discard-spell[Dark
Laboratory]` 4 et `[Cerebellus]` 2, `kitchen-discard[Witch's Kitchen]` 4, `recover-card[Monstrous Monument]` 4, `heal-wound[Vampire Bordello]` 3, `steal-card[Draculord]` 3, `kill-hero[Gorgona]` 2.
`targetShuffle` : `discard-spell[Dark Laboratory]` 6/17, `recover-card[Dark Altar]` 12/19 (`CheckBMA009` tire un sort au hasard ou joue pile ou face), `discard-spell[Cerebellus]` 2/3, `recover-card[Xyzax]` 1/6,
`steal-card[Draculord]` 0/3 : l'accord attendu d'un tirage uniforme parmi n sorts est 1/n. Diagnostic `shuffleOracleOnly:*` (tirage de l'oracle que Godot ne fait pas) : vide. Traces `--decks BaseDeck,PlayerChoice,HiddenHeros,ToolsHeroKind`
(copie `ai3m/decks`, hors seuil) : `target` 36/36 dont Kaw'nee 2/2, `targetShuffle` 4/12 (The Brothers Wise 1/1).
Aucune des 162 cibles deterministes ne desaccorde : le seuil du lot est donc **100 %** (voir « Seuil du lot 1.2 »).

**Seuil du lot 1.2 (fixe)** : 0 desaccord et 0 indifference sur `build`, `buildCard`, `buildSlot`, `discard`, `eligibleSet:activate`, `chosenInSet:activate`, `spellTarget`, `activateTarget`,
`target`, `targetPass`, `pass` et `usableSet` (code de sortie 1 de `apk.py --ai-agreement` au moindre ecart) ; >= 99 % sur `eligibleSet:*` et `chosenInSet:spell` (le bogue de `CheckBMA040And047` est porte : 100 % sans option). Hors seuil : les types
`...Shuffle` (tirages au hasard, accord attendu ~ 1/n), `draw` (non exerce).

**Passe de legalite du moteur (apres l'etape 3 ; `usableSet` 7065/7799 -> 7778/7778, 100 %)**

Ventilation avant (18 traces, `godotOnly` = coup legal chez Godot que `CanPlayerPlayAbility` interdit ; `oracleOnly` = 0 partout) : BMA030 557, BMA053 115, BMA050 80, BMA055 33, BMA032 3.
Chaque ecart etait un ecart de REGLE (un humain pouvait jouer le coup). Regles corrigees (le C# gagne ; `Ability.CheckConditions` = phase + conditions + chaque fournisseur de cibles a >= `MinTargetsAmount`) :

| Carte | Regle de l'APK | Moteur |
|---|---|---|
| BMA030 Jackpot Stash | `DuringPhase(Build)` = `BuildPhase_a` seule (`Conditions/DuringPhase.cs:19`) | `RoomAbilities.activate_room_ability` : refus hors `phase == build` |
| BMA053 Teleportation | `ActiveHeroInDungeon(Any, Owner)` : le heros `IsActiveHero` de la file d'entree du LANCEUR (`Targets/ActiveHeroInDungeon.cs:44`) ; actif des `ChooseNextActiveHero` (fin d'AdventurePhase_a) a la fin de son passage | `SpellTargeting.active_entrance_hero` + type de cible `hero-own-active` : le heros de `G.adventure`, ou le 1er heros libre de l'entree du joueur actif avant la traversee |
| BMA050 Motivation | `OpponnentDungeonSizeMoreThan(1)` verifiee a la legalite (`Conditions/OpponnentDungeonSizeMoreThan.cs`), `Boss.DungeonSize` hors salle en attente (`Boss.cs:135`) | `BossEngine.opponent_dungeon_larger` via `SpellTargeting.conditions_ok` (+ meme test dans l'effet) ; le garde-fou de `ApkAI._chk_050` est retire |
| BMA055 Zombie Attack | `HeroInScorekeep(Opponent, Dead, Any)` : `SoulsHeroes` seulement, les blesses sont `Alive` (`Targets/HeroInScorekeep.cs:50-57`) | `SpellTargeting` `opponent-soul` : plus de pile `wounds` (cibles et interface) |
| BMA032 Crushinator, BMA028 Boulder Ramp | `AnotherRoom` : slots C# d'index < `DungeonSize`, `IsActive`, autres que la salle (`Targets/AnotherRoom.cs`) ; une salle en attente EN QUEUE est hors `DungeonSize`, en plein donjon elle compte | `BossEngine.is_another_room_target` |
| Salle avancee | `DungeonSlot.CheckRoomCanBeBuilt` (l.84) : jamais par-dessus un slot en attente, avancee comprise | `BossEngine.can_build_room` ; le garde-fou de `ApkAI.can_build_anywhere` est retire |
| Toute salle de l'APK | `GameBoard.PlayRoomAbility` (l.817) exige `Boss.DungeonActiveRooms` (slot actif, hors `PendingToBeBuilt`) : ni salle posee ce tour, ni salle gelee | `RoomAbilities.activate_room_ability` (hors cartes wiki TNL/RMB/CRL, inchangees) ; le masque correspondant de `usableSet` et le filtre de `ApkAI.abilities` sont retires |

Goldens (`GODOT/tests/goldens.gd`, un par regle) : `_t_apk_jackpot_stash_build_phase_only`, `_t_apk_teleportation_targets_active_hero`, `_t_apk_motivation_needs_larger_opponent_dungeon`,
`_t_apk_zombie_attack_targets_dead_heroes_only`, `_t_apk_another_room_target`, `_t_apk_advanced_room_not_over_pending_slot`, `_t_apk_pending_or_frozen_room_cannot_activate`.

*Fenetres non comparables* : Godot fusionne deux fenetres APK (a/b : « heros suivant designe ») et n'en ouvre aucune pour un joueur sans heros. Pour BMA053 seul, quand l'oracle est deja au joueur actif
suivant ou dans AdventurePhase_c APRES la fin d'un heros (aucun heros actif), la carte est retiree des DEUX ensembles (44 cas, `unavailable.usableSet:BMA053:window`) ; les autres cartes de ces fenetres
restent comparees. 21 appels de plus sont `unavailable` (7799 -> 7778 ; +13 « Godot a deja passe en aventure », +8 pendant un choix ouvert) : une fenetre de sorts / d'aventure que seul un coup
devenu illegal (Motivation, Zombie Attack, Teleportation, Jackpot Stash) tenait ouverte se referme plus tot (`Match._open_build_window`, `_adventure_window_has_actions`), voir « Limites assumees ».

*Pas de changement pour Mimic Vault (BMA036) ni King Croak / Cleopatra (BMA003/007)* : `data.json` porte `CanAvoid = false` (`Ability.cs:51`) : `AbilityTransaction.PrepareResolveTargetActionsQueue` passe `CanAvoid` a
`ResolveTarget`, qui le transmet a `ShowCardSelector(..., canBeCanceled)` (`TargetResolverBaseSceneBehavior.cs:180-210`) : un HUMAIN ne peut pas annuler, la cible est obligatoire (malgre le « may » du texte) ;
le moteur est donc deja conforme (aucun « passer », voir le commentaire de `_search_advanced_choice`). Ce que fait l'IA de l'APK (liste vide -> `Cancel()`, `AbilityTransaction.cs:187-195`) est un
choix d'IA que `legal_moves` n'offre pas ; `ApkAI.choose` retombe sur l'option 0 (aucun cas dans les 18 traces : `target` 162/162). Seducia (BMA006), seule carte a avoir un choix `optional: true` alors que `CanAvoid` est faux (les `optional` restants correspondent a `CanAvoid` vrai : Centipede Tunnel, The Brothers Wise,
Kaw'nee ; Elicon n'ouvre aucun choix, `BossOwner` etant auto-resolu), est alignee : son choix porte `aiCancel` au lieu de `optional` ; `Match.legal_moves` n'offre « passer » (`resolveChoice -1`) qu'aux sieges IA
et au harnais d'oracle (`G.aiMayCancel`, pose par `ApkParityTrace`), jamais a un siege humain ; le rejeu de l'abstention de l'IA oracle (`targetPass`) est inchange. Golden `_t_apk_seducia_human_cannot_pass`.

*Effet de BMA053 Teleportation* : `MoveHeroToRelativeSlot(5)` (`Commands/MoveHeroToRelativeSlot.cs`) met le heros au slot C# `min(DungeonSize - 1, slot + 5)` = la 1re salle ; `ProccessActiveHero` fait ensuite `num--` si
`lastActiveHeroSlotIndex == -1` ou `== num` : depuis la 1re salle (ou avant l'entree) le heros avance d'un cran, sinon il retraverse le donjon depuis la 1re salle, PV conserves.
`Match._advance_adventure_room` consomme `effects.teleportHero`. Golden `_t_apk_teleportation_restarts_dungeon`. Aucune trace (oracle ou IA) ne joue la carte : la parite ne l'exerce pas.

Desaccords les plus frequents de la mesure initiale (sous-classe `type:carte` ou `target:type de choix[boss]`, desaccords/n sur les 18 traces) : `target:recover-card[Dracolich
Lair]` 32/38 et `[Dark Altar]` 18/19, `target:dracolich-discard` 20/38 (beaucoup d'indifferences : `_score_choice` rend 0 pour ces choix) ; `spellTarget`
BMA046 25/25, BMA047 7/7, BMA042 7/8 (Godot prend la premiere variante de cible, score identique) ; `activate:BMA013` 24/42, `BMA032` 16/29, `BMA009` 11/19
(Godot prefere un sort a score fixe 20 ou toute capacite a score 5 par defaut) ; `pass:build` 30/34 (l'oracle ne construit pas, Godot construirait 20 fois,
surtout BMA034/035/037 ; cause a instruire : position nulle, `CanBuildRoom` ou valeur nulle cote C#, ou activerait une capacite) ; `pass:respond` 25/179 (Godot contre-sortirait avec
BMA043 ou activerait All-Seeing Eye BMA025 la ou l'IA oracle laisse passer) ; `discard` 47/51 (sur les exemples, Godot defausse les sorts, l'oracle des salles).

Limites de la mesure : (1) les types sont evalues isolement (`build` parmi les `buildRoom`, `spell`/`activate` parmi les coups sans construction) :
l'ordre entre construire et jouer un sort, que l'oracle fixe en une liste (`AIPlayerInteraction.InternalDoPlayerActions`), n'est pas mesure ;
(2) les joueurs du harnais ne sont pas `isAI` : `legal_moves` est celui d'un humain (un siege IA du vrai jeu n'ouvre pas de Spell Battle hors de son tour, alors
que l'IA oracle consulte ses capacites a chaque fenetre) ; (3) l'etat est celui du rejeu : sort deja mis sur la pile ou capacite retenue avant une
construction (`_held`, `_held_pass`) peuvent differer legerement de celui que l'oracle a vu en precalculant sa liste ; (4) la main d'ouverture est dans l'ordre
des `options` oracle ; (5) non mesures : fenetres d'aventure (`_settle`) et de revelation (`_close_window`), cibles de `playRoomAbility` imbriquees
(BMA028/032 2e salle), `rearrange-dungeon` (KSA002), 2e carte de `recover-card` (Xyzax), cartes wiki.

## Tutoriel (`--tutorial`, lot L8, T-A07 / T-A31)

```bash
python tools/parity/apk.py --tutorial [--waves 1 2 3] [--tut-turns 4] [--ai-agreement]    # sortie : tools/parity/out/apk-tut
```

L'oracle joue `GameBoardExtensions.InitializeGameBoardTutorial` (graine 2832, pioches imposees, BMA003 contre BMA006) : le siege 2 est FixedAI (l'IA de tous les sieges IA de l'APK),
le siege 1 est un humain scripte (`tools/apk-oracle/TutorialHumanBrain.cs` : defausse BMA026 + BMA055, salles BMA034 / BMA016 / BMA027, capacite de BMA027, sort BMA041, comme GamePlayTutScene.cs).
Trois mesures : (1) rejeu de la trace par `ApkParity` (regles), (2) `TutParity.tscn` joue la MEME partie avec le vrai `GameManager.start_tutorial`, le meme humain scripte et l'IA du siege 2 (`AI.pick_move`),
puis compare les points de controle de debut de tour et du leurre et le journal des actions a l'oracle, (3) `--waves` : l'oracle est rejoue avec plusieurs graines de `WaveServices.Random` (decisions de StatisticAI)
et doit rendre la meme trace (la partie du tutoriel n'en depend pas). Non mesure : l'interface (voile, scenes, taps : `ui_smoke --only=tutorial`) et les tours apres `--tut-turns` ; au-dela la partie n'est plus scriptee.

## Limites assumees

- **Tirages au hasard** (Specter's Sanctum, Torture Chamber, Succubus Spa) : le harnais releve dans la trace les cartes qui
  quittent une main — ou changent de main — sans cause visible (`_involuntary_losses`) et les passe a Godot dans `G["forcedRandom"]`
  (crochet sans effet par defaut dans `RoomAbilities._discard_random_from` / `steal_random_card`). Pour Succubus Spa, l'absence de carte
  forcee = aucune carte n'a bouge (l'IA oracle a parfois designe son propre boss : transaction sans effet net) : pas de vol.
- `_sync_build(-1)` (l'oracle a clos la construction) force des `passBuild` mais s'arrete des que Godot ouvre un tour de
  construction supplementaire (`forcedBuild`) ou change de tour : c'est alors l'oracle qui pilote.
- Les melanges de reconstitution (pioche vide) ne sont pas reproductibles : l'ordre tire est inconnu du harnais, et `GameBoard.ReShuffleDiscardsPilesBackToDeck`
  remet les DEUX defausses (salles ET sorts) dans leurs pioches a la fois ; Godot fait pareil (`CardDB.draw_pile`, pioche de tour et pioches d'effet). Aucune
  des traces par defaut n'en declenche ; s16-p4@593 (Recycling Center sur pioche vide) reste en echec : cartes piochees au hasard, et la salle detruite
  entre dans la defausse AVANT le declencheur cote APK (transaction mise en file) alors que Godot pioche avant que l'appelant la defausse (1 carte d'ecart de pioche).
- **Courses et bogues de l'IA oracle** (pas des regles : un humain attend la fin de la Spell Battle) : l'IA enchaine, dans une seule liste d'actions
  precalculee (`AIPlayerInteraction.InternalDoPlayerActions`), une capacite/un sort PUIS une construction. `GameBoard.EnqueueAbilityTransaction`
  met l'effet en file ; il ne s'execute qu'au `NextStep` suivant (`GameBoard.NextStep`, `PendingAbilityTransactions`), apres la construction.
  Le harnais le reproduit (Godot applique tout de suite) : activation retenue (`_held`), cibles devenues absentes de la main
  (`_stale_hand_targets` : Dracolich Lair / Witch's Kitchen, defausse partielle puis exception C#), derniere « passe » d'un sort du
  constructeur retenue (`_held_pass` : Jeopardy joue puis salle posee sur l'ANCIENNE main). Autres bogues de l'IA (cibles invalides) : Mimic Vault /
  Open Grave avortes (`_abort_trigger`, `TriggerCalculator` renvoie des cibles deja calculees), Succubus Spa sur son propre boss, decisions de
  Goblin Armory / Dizzygas Hallway ignorees (`Boss.GetPassiveDamage` « resout » une transaction a chaque calcul de degats). **Non reproduit** :
  s5-p2@498 (Giant Size lance par l'IA sur une salle PIEGE, `AbilityCalculator.CheckBMA040And047` mele Trap/Monster ; le C# ne valide pas le type
  a l'execution, Godot le refuse). Fenetres `AdventurePhase_a/b` sans heros actif (tour sans heros, ou APRES la sortie du dernier heros) : le moteur Godot
  les ouvre aux IA (`Match.legal_moves`, `BoardUI._process`) ; s20-p2@677 et s28-p3@329 (Dracolich Lair apres le dernier heros) echouaient parce que le
  harnais passait ce joueur avant sa propre capacite : corrige (`_window_has_spell`, 2026-11-12). Un humain n'y a PAS de
  fenetre : `GameBoard.IsAdventureInteractionTurn` exige `ActiveHero != null` et `GamePlayBaseScene.CreateWaitAndMoveHeroToNextSlotTask`
  n'ouvre la barre de temps qu'avec un heros actif ; `CheckEndOfGame` ne tourne qu'en `EndOfTurnPhase` (Godot : `_check_end_or_next_turn`
  seulement quand l'aventure est finie, donc pas d'arret premature a 10 ames).
- **Graines 10-40 (hors du rapport par defaut)** : `apk.py --seeds 10 ... 40 --players 2 3 4` (93 traces) rejoue a **90/93** (76/93 avant la passe l11d, 69/93 avant l11c, 30/93 deux passes plus tot ; `--skip-gen` rejoue les traces deja generees d'un dossier copie). Corriges en l11c : Jeopardy / Kobold Strike / Centipede Tunnel / Kaw'nee ignorent les joueurs elimines
  (`InGamePlayersPriorized`), un Liger's Den par salle, pioche vide = remelange des deux defausses (`CardDB.draw_pile`), Bottomless Pit / Cave-In
  (`KillHero` / `KillHeroInRoom`) ne levent aucun declencheur de mort, destruction de la salle du heros au slot C# 4 sans pas « vide »,
  un heros ajoute a un joueur deja passe (Zombie Prison) attend le tour suivant (une seule ronde). Corriges en l11d (14 traces) :
  harnais (All-Seeing Eye immediat : s19-p4, s20-p4, s33-p2 ; fenetre de revelation non close par les passives : s23-p2 ; auto-DONE : s30-p4 ; `pass` differe : s35-p2 ; capacite recouverte : s36-p4 ; photo bait : s21-p4 ; `CANCELED` : s26-p2, s36-p3 ; `ExtraBuildPhase` enchaines : s38-p3 ; pertes au hasard : s31-p2) et **deux regles du moteur**
  prouvees par le C# : `Hero.NearestBossSlotIndex` est un entier stocke que la destruction d'un slot ne change pas (en index Godot il baisse de 1, `BossEngine.destroy_room` ; Minotaur's Maze apres Crushinator, s21-p2@518, golden `_t_maze_after_destroyed_nearer_room`) ;
  `SendBackToDungeonEntrance.Execute` fait `RestoreHealth()` (`DBMGameModel.Logic.Abilities.Commands/SendBackToDungeonEntrance.cs:62`) : Zombie Prison / Zombie Attack renvoient un heros mort a ses PV de BASE, +2 pour Zombie Attack seulement (`BossEngine.hero_base_hp`, s27-p3@562, golden `_t_zombie_restores_base_hp`).
  **Au 2026-11-12 : 93/93** (les trois echecs ci-dessous repassent ; s20-p2 et s28-p3 par la correction du harnais, s16-p4 depuis des corrections anterieures). Historique — trace — cause — classe — preuve :
  - **s16-p4** — Recycling Center (BMA031#96) declenche par la destruction de BMA021#74 (Crushinator BMA032#99, seq 582-589) sur pioche de salles VIDE : `ReShuffleDiscardsPilesBackToDeck` (`GameBoard.cs:1335-1347`, `Shuffle()` aleatoire dont l'ordre n'est pas dans la trace) — remelange non reproductible — seq 593 pioche 19 / defausse 0 (oracle) contre 18 / 1 (Godot), puis REFUS seq 609 `buildRoom(BMA030)` « carte absente de la main » (carte tiree du paquet remelange). Ecart d'ordre corrige : `DestroyRoom` defausse la salle AVANT le declencheur (`GameBoard.cs:840-851`), `BossEngine._on_other_room_destroyed` la defausse maintenant avant de piocher (pioche 19 / defausse 0 comme l'oracle) ; la trace reste non rejouable, car l'ordre du remelange est inconnu du harnais.
  - **s20-p2** — seq 677 : l'IA oracle active Dracolich Lair (BMA013#33, tour 4) dans la fenetre `AdventurePhase_a` APRES la sortie du dernier heros de son donjon ; Godot a deja enchaine le tour suivant (REFUS « Godot a deja termine ce tour », puis `decks.discardRooms` 6/5 a seq 686) — course de l'IA oracle (fenetre sans heros actif) — `GameBoard.IsAdventureInteractionTurn` exige `ActiveHero != null` (`GameBoard.cs:285-291`), `GamePlayBaseScene.CreateWaitAndMoveHeroToNextSlotTask` (`:924`) n'ouvre la barre de temps qu'avec un heros actif : un humain n'a pas cette fenetre ; `CheckEndOfGame` ne tourne qu'en `EndOfTurnPhase` (`GameBoard.cs:448`).
  - **s28-p3** — seq 329 : meme cause (Dracolich Lair BMA013 de P3 activee apres le dernier heros, partie deja close a 10 ames cote Godot : REFUS `activateRoom(BMA013)`, `godotPhase=end`) ; les 114 points de controle d'etat concordent, seul le REFUS fait echouer la trace — course de l'IA oracle, memes preuves.
  Regle appliquee a l'interface HUMAINE (pas au moteur) : `GameBoard` accepte ces actions (l'IA les joue via `DoPlayerActions`) mais `IsAdventureInteractionTurn` exige `ActiveHero != null` (`GameBoard.cs:285-293` ; `CardManagerComponent.RefreshCardsStatus:162`, `HumanPlayerInteraction:140`). `Match.legal_moves` reste donc inchange (IA Godot et rejeu de l'oracle : s20-p2 et s28-p3 restent des REFUS d'IA oracle) ; `BoardUI._my_moves` retire sorts, capacites de salle, `useHandRoom` et extras TNL/RMB des coups du joueur humain en aventure quand `Match.apk_active_hero()` est faux (ni heros actif, ni heros designe a l'entree du joueur actif, ni Spell Battle ouverte) : cartes grisees, pas de fenetre chronometree, pas de clic d'activation. Le heros retire de l'entree par Trepidation (fenetre pre-aventure de sa cible) reste « actif » pour l'APK jusqu'a `ProccessActiveHero` : `SpellEffects._trepidation` pose `G.apkSkippedHero` (efface a `_advance_adventure_player` / `_init_adventure_phase`), la fenetre reste donc ouverte (s36-p4@321-328). Goldens `_t_apk_active_hero_ui_gate` ; `ui_smoke.gd` compare l'interface a `board._my_moves`.
- Paquets supplementaires : voir « Paquets supplementaires ». Les traces `--decks` heritent des echecs du jeu de base (memes cartes de base), qui dominent le bruit : pour savoir si un echec releve d'un paquet, chercher le dernier evenement KSA/BMH (niveau gagne, T.P.K. joue, heros KSA a l'entree) avant la premiere divergence.
- `chooseDraw` (Haunted Library, BMA023) est rejoue par le harnais (choix Godot `draw-type`) mais ne figure dans aucune trace des graines 1-80 (BMA023 et BMA033 ne sont jamais distribuees : `CardInfoService.notInGameCards`, ecartees des pioches de `new_match`) : le chemin n'est couvert que par un golden. `undoBuildRoom` n'apparait pas non plus ; il serait un REFUS.
- Les decisions `resolveTarget` internes aux capacites (cibles d'IA) ne sont transmises que si Godot
  a un choix en attente correspondant ; l'appariement oracle->option est heuristique (`_refs`).

## Soak CRL012 / Mimic Vault (2026-11-25)

Le soak Godot a révélé une boucle de décision avec l’extension Crash Landing : CRL012 The Omega 42 rejouait l’effet de BMA036 Mimic Vault, puis l’IA refusait correctement le choix faute de héros tuable. Comme l’effet ne s’exécutait pas, `usedThisTurn` restait faux et l’IA retentait Omega avec les mêmes données. CRL012 n’existe pas dans l’APK 2.2.6 : ce cas ne constitue pas une divergence démontrée du jeu de base.

Correction dans `AI.gd` : mémoriser provisoirement l’UID de la salle choisie par Omega, puis, après un refus de Mimic, éviter cette cible pour le tour courant. Les autres cibles Omega restent choisissables; si aucune ne reste, l’IA choisit construction/passe. La mémoire expire avec la phase/le tour et `pick_move(commit=false)` ne la modifie pas. Le moteur de règles et `OncePerTurn` restent inchangés. Le golden `_t_ai_omega_mimic_refusal` couvre le contexte des choix `omega-refire` / `omega-discard`, le refus, une autre cible utile, l’absence de cible restante, l’expiration et l’absence de mutation en mode mesure.

Vérifications après correction :

- `Goldens.tscn` : **2 489 réussis, 0 échec** (`GOLDENS OK`).
- Soak ciblé, graine `4238441970`, 2 joueurs, `iod,crash-landing`, `--ship-all`, plafond 8 000 : fin normale en **285 pas**, tour 11, victoire du joueur 1 (`SOAK OK`).
- `git diff --check` : aucune erreur.
- `python tools/run_godot_tests.py` : plusieurs sous-suites ont passé, dont coverage, soaks de base/paquets et Crash Landing à 5–6 joueurs. Le contrôle suivant (`crash-landing,hidden-heroes,tools`, 5–6 joueurs, deux runs) est resté sans sortie et sans consommation CPU pendant plus de deux minutes; processus arrêté. **Runner complet incomplet**, ce n’est pas un résultat vert ni un échec attribué à CRL012.

## Accord Xyzax / Dark Laboratory (2026-11-25)

Sur `s32-p3@437`, Xyzax (BMA002) désigne BMA050 puis BMA045 dans la défausse de sorts. Dark Laboratory (BMA022) avait déjà ouvert son choix de défausse, mais l’effet BMA043 n’est résolu qu’à `seq 440`. Le C# fixe la sélection de Xyzax à l’activation (`TriggerCalculator.CheckBMA002`, ligne 398) et mémorise immédiatement la cible de Dark Laboratory (`CheckBMA022`, lignes 219–225). Le rejeu fermait la fenêtre de sorts à `seq 437`, appliquait BMA043 trop tôt, puis mesurait Xyzax sur la défausse modifiée.

Correction limitée au harnais `ApkParityTrace.gd` : pour cette décision précise (`resolveTarget`, `targetId=1`, deux cibles, propriétaire BMA002), conserver le choix Dark Laboratory en attente et mesurer une paire Xyzax synthétique sur la défausse pré-effet; restaurer aussitôt le choix en attente. La paire des deux prompts Godot est comptée comme une décision. Si la première cible oracle n’existe pas dans les options pré-effet, le rapport classe `targetShuffle:Xyzax:preDarkLabNoOption`; si la trace ne contient pas `n0`, il classe `targetShuffle:Xyzax:missingRngState`. Dans les deux cas, les deux prompts sont écartés ensemble de la mesure, et la décision Oracle est tout de même rejouée. Le moteur de règles et l’IA du jeu ne changent pas.

La trace historique d’octobre `out/base/s10_40/oracle-s32-p3.json` ne contenait pas le compteur de RNG `detail.n0` ni `discardBefore`; elle ne permettait donc pas de rejouer cette décision aléatoire au bon état RNG. Le garde-fou a été vérifié dessus : `missingRngState` vaut 1 et aucune paire Xyzax partielle n’est comptée. Cette trace diverge toutefois au contrôle d’état `seq 602` (120/181 contrôles, 37 refus); les résultats de parité ci-dessous proviennent donc de la trace instrumentée complète, conservée dans `tools/parity/out/xyzax-rng-audit-2026-11-25/oracle-s32-p3.json` (graine 32, `n0=133`, défausse pré-effet incluse). Commande de rejeu/rapport : `APK_PARITY_OUT=<ce dossier> python tools/parity/apk.py --skip-gen --ai-agreement --no-init-parity`.

Résultats de cette trace instrumentée : **183/183 contrôles d’état**, 0 refus, 0 divergence d’état; choix Xyzax **[BMA050, BMA045] = [BMA050, BMA045]**; `targetShuffle` **4/4**, dont `targetShuffle:recover-card[Xyzax]` **1/1**; mutations de l’état par les requêtes IA : **0**. Le relevé IA total est 1 411/1 412; l’unique autre différence est un choix récupéré dans Dark Altar à `seq 504`, signalé par le rapport comme indifférent. Le résultat Xyzax a été rejoué depuis le trace instrumenté après revue des deux garde-fous.
