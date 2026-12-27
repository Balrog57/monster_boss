# Comparaison APK 2.2.6 et Chromium

Sur les 263 références, 0/261 images comparées sont identiques en RVB. Les deux écrans d’achat sont remplacés par la sélection gratuite des joueurs et des extensions.

Les 149 contrôles historiques conservent leurs seuils dans image_diff.py. Les 112 comparaisons complémentaires incluent des états reconstitués. Les différences de cartes, de phase et de chronologie restent comprises dans les mesures. Une paire mesurée ne vaut pas validation.

La moyenne, la pire case de la grille 12 × 7 et les zones fixes du plateau donnent les écarts absolus de luminosité sur 255. La colonne % indique la surface au-delà de 16 niveaux. Aucun masque ni redimensionnement. La colonne Identique compare tous les pixels en couleur.

## Prises indépendantes

Les 261 paires utilisent 261 trames distinctes dans une exécution de Chromium. Elles produisent 255 images RVB distinctes. Un écran immobile peut donner des pixels identiques sur plusieurs trames. La colonne Trame indique le compteur de Godot.

## Groupes auparavant associés à une seule prise

Les colonnes RVB comptent les contenus distincts de chaque côté. La dernière colonne compte les paires identiques pixel par pixel.

| Ancienne prise | Références | RVB Android | Trames web | RVB web | Identiques |
|---|---:|---:|---:|---:|---:|
| `build_room_placed_facedown_done_button` | 2 | 2 | 2 | 2 | 0 |
| `menu_main_single_multiplayer_options_store` | 3 | 1 | 3 | 1 | 0 |
| `menu_paused_resume_card_gallery_settings_quit_game` | 2 | 2 | 2 | 2 | 0 |
| `title_screen_after_gameover_ok_returns_here_no_score_panel` | 3 | 3 | 3 | 3 | 0 |
| `menu_options` | 2 | 1 | 2 | 1 | 0 |
| `tutorial_intro_five_wounds` | 2 | 2 | 2 | 2 | 0 |
| `online_with_friends_new_game_room_code` | 2 | 1 | 2 | 1 | 0 |
| `tutorial_room_description` | 6 | 6 | 6 | 6 | 0 |
| `gap_adv23_detail` | 2 | 2 | 2 | 2 | 0 |
| `tutorial_soul_closer` | 7 | 7 | 7 | 7 | 0 |
| `tutorial_intro_king_croak` | 5 | 5 | 5 | 5 | 0 |
| `tutorial_drag_spell_to_hero` | 6 | 6 | 6 | 6 | 0 |
| `tutorial_spell_on_stack` | 5 | 5 | 5 | 5 | 0 |
| `gap_adv29` | 2 | 2 | 2 | 2 | 0 |
| `gap_adv25` | 2 | 2 | 2 | 2 | 0 |
| `tutorial_boss_reveal` | 2 | 2 | 2 | 2 | 0 |
| `tutorial_discard_two_cards` | 2 | 2 | 2 | 2 | 0 |
| `tutorial_discard_first_pick` | 3 | 3 | 3 | 3 | 0 |
| `tutorial_build_first_room_b` | 3 | 3 | 3 | 3 | 0 |
| `gap_build1` | 6 | 6 | 6 | 6 | 0 |
| `tutorial_build_first_room` | 6 | 6 | 6 | 6 | 0 |
| `tut_hover_first` | 2 | 2 | 2 | 2 | 0 |
| `tutorial_done_button` | 2 | 2 | 2 | 2 | 0 |
| `gap_done1` | 3 | 3 | 3 | 3 | 0 |
| `tutorial_build_extra_room` | 4 | 4 | 4 | 4 | 0 |
| `gap_done2` | 3 | 3 | 3 | 3 | 0 |
| `tutorial_room_draw` | 6 | 6 | 6 | 6 | 0 |
| `tutorial_bait_treasures` | 2 | 2 | 2 | 2 | 0 |
| `tutorial_bait_lure` | 2 | 2 | 2 | 2 | 0 |
| `tutorial_build_third_room` | 2 | 2 | 2 | 2 | 0 |
| `gap_done3` | 4 | 4 | 4 | 4 | 0 |
| `gap_adv23` | 2 | 2 | 2 | 2 | 0 |
| `tutorial_adventure_hero_and_damage` | 6 | 6 | 6 | 6 | 0 |
| `tutorial_hit_this_room` | 11 | 11 | 11 | 11 | 0 |

## King Croak

Les sept poses sont échantillonnées tous les 125 ms. Les cinq poses de référence sont fixées à partir de la silhouette du personnage dans les prises Android. Le plafond de 4,5 porte sur toute l’image. Ce test ne mesure pas la cadence réelle du navigateur.

| Prise Android | Pose web | Moyenne | Seuil respecté |
|---|---:|---:|---|
| cycle1New.png | 0 | 3.37 | oui |
| cycle2New.png | 2 | 3.27 | oui |
| cycle3New.png | 3 | 3.33 | oui |
| cycle4New.png | 6 | 3.35 | oui |
| cycle5New.png | 1 | 3.08 | oui |

## Inventaire

| APK | Capture web | Groupe | Moyenne | % | Pire case | Zones fixes | Identique | Trame |
|---|---|---|---:|---:|---:|---:|---|---:|
| apk_orig/ability_ai_played_room_ability_dracolich_lair_notice_top_right_green_timer.png | extra_000 | Complément | 14.21 | 18.97 | 82.29 | 8.82 | non | 5185 |
| apk_orig/ability_bottomless_pit_activated_red_glow_room_zoom_hero_in_room_timer_t9.png | extra_001 | Historique | 10.47 | 15.15 | 39.93 | 3.53 | non | 5202 |
| apk_orig/ability_opponent_dark_lab_card_lifted_has_played_a_room_ability_bubble.png | extra_002 | Complément | 8.58 | 12.50 | 43.21 | 3.29 | non | 5219 |
| apk_orig/ability_two_room_abilities_zoom_jackpot_stash_recycling_center_pass_turn_behind.png | extra_003 | Complément | 13.28 | 18.21 | 72.12 | 7.63 | non | 5236 |
| apk_orig/adv_boss_dead_rip_tombstone_hero_card_stack_town_left.png | adv_boss_dead_rip_tombstone_hero_card_stack_town_left | Historique | 16.62 | 20.54 | 76.37 | 5.64 | non | 1259 |
| apk_orig/adv_drawn_spell_teleportation_zoom_center.png | extra_005 | Complément | 8.29 | 11.97 | 51.91 | 4.17 | non | 5288 |
| apk_orig/adv_hero_enters_mimic_vault_enlarged_gold_glow.png | extra_006 | Complément | 7.88 | 9.61 | 109.89 | 3.31 | non | 5306 |
| apk_orig/adv_hero_in_room_succubus_spa_enlarged.png | extra_007 | Complément | 6.14 | 8.24 | 75.07 | 3.23 | non | 5323 |
| apk_orig/adv_hero_in_room_witchs_kitchen_enlarged_damage_heart.png | adv_hero_in_room_witchs_kitchen_enlarged_damage_heart | Historique | 12.23 | 15.15 | 62.77 | 3.93 | non | 2097 |
| apk_orig/adv_hero_killed_bonus_spell_deck_draw_big_card_back_center.png | extra_009 | Complément | 9.97 | 14.30 | 57.07 | 7.33 | non | 5356 |
| apk_orig/adv_hero_killed_soul_gained_souls_row_half_lit_hero_card_in_slot.png | extra_010 | Complément | 6.35 | 9.29 | 51.49 | 3.38 | non | 5373 |
| apk_orig/adv_hero_queue_5_heroes_fanned_in_town_cleric_in_zombie_prison_minus1_top.png | extra_011 | Complément | 15.40 | 20.88 | 119.39 | 6.18 | non | 5389 |
| apk_orig/adv_hero_reaches_boss_attack_faded_heart.png | extra_012 | Complément | 5.48 | 7.82 | 52.04 | 3.31 | non | 5405 |
| apk_orig/adv_longpress_trepidation_zoom_clock_timer_icon_bar_opponent_side.png | lot6b_timebar_clock_slowed | Historique | 13.90 | 20.14 | 66.33 | 4.60 | non | 5138 |
| apk_orig/adv_mage_enters_brainsucker_hive_heart_counter_2.png | extra_014 | Complément | 6.73 | 9.72 | 51.49 | 3.33 | non | 5421 |
| apk_orig/adv_mage_in_brainsucker_hive_heart5_timer_bar_ours.png | extra_015 | Complément | 8.85 | 11.24 | 109.89 | 3.31 | non | 5438 |
| apk_orig/adv_mage_in_dizzygas_hallway_spells_lit_gold_in_hand.png | extra_016 | Complément | 11.31 | 13.57 | 108.56 | 3.60 | non | 5455 |
| apk_orig/adv_mage_killed_heart_icon_flies_to_top_bar_hero_still_on_card.png | extra_017 | Complément | 6.80 | 9.76 | 51.49 | 3.33 | non | 5471 |
| apk_orig/adv_opponent_dungeon_attacked_boss_red_glow_hero_in_dark_lab_spells_grey.png | extra_018 | Complément | 12.02 | 17.17 | 53.44 | 3.53 | non | 5488 |
| apk_orig/adv_opponent_fighter_in_dracolich_lair_heart2_epic_heroes_header.png | extra_019 | Complément | 15.07 | 18.77 | 114.51 | 3.53 | non | 5505 |
| apk_orig/adv_opponent_hero_damage_minus1_heart_flying_top_center.png | extra_020 | Complément | 14.05 | 20.48 | 57.56 | 5.35 | non | 5521 |
| apk_orig/adv_our_dungeon_timer_bar_spell_trepidation_lit_gold_in_hand.png | extra_021 | Complément | 9.59 | 12.20 | 109.89 | 3.31 | non | 5538 |
| apk_orig/adv_room_damage_heart_minus1_floating_top_bar.png | extra_022 | Complément | 5.94 | 8.32 | 52.20 | 3.31 | non | 5556 |
| apk_orig/adv_t10_cleric_reaches_boss_wound_taken_boss_wounds_x5.png | adv_t10_cleric_reaches_boss_wound_taken_boss_wounds_x5 | Historique | 15.98 | 20.44 | 73.11 | 5.63 | non | 1248 |
| apk_orig/adv_t2_mage_in_witchs_kitchen_hero_hp7_fear_spell_lit_gold.png | extra_024 | Complément | 6.55 | 8.99 | 59.41 | 3.20 | non | 5574 |
| apk_orig/adv_t3_cleric_in_our_succubus_spa_heart1_damage_minus1_opponent_timer.png | extra_025 | Complément | 9.95 | 11.75 | 82.29 | 3.25 | non | 5591 |
| apk_orig/adv_t8_full_state_5_rooms_each_side_hero_in_dark_lab_heart7_souls_x6.png | lot6b_board_gear_entrance_queue | Historique | 21.80 | 27.93 | 71.52 | 12.20 | non | 4965 |
| apk_orig/adv_thief_in_recycling_center_trap_room_heart5.png | extra_027 | Complément | 10.91 | 13.99 | 109.89 | 3.64 | non | 5608 |
| apk_orig/adv_thief_in_witchs_kitchen_minus1_heart_flies_to_top_bar.png | extra_028 | Complément | 8.37 | 10.58 | 109.89 | 3.62 | non | 5625 |
| apk_orig/adv_timer_bar_full_green_above_hero_card.png | adv_timer_bar_full_green_above_hero_card | Historique | 17.16 | 19.39 | 112.40 | 4.71 | non | 1147 |
| apk_orig/adv_timer_bar_nearly_empty.png | adv_timer_bar_nearly_empty | Historique | 17.12 | 19.37 | 112.40 | 4.71 | non | 1152 |
| apk_orig/adventure_phase_banner_start.png | adventure_phase_banner_start | Historique | 7.20 | 9.07 | 53.84 | 3.54 | non | 1339 |
| apk_orig/adventure_waiting_timer_bar_over_dungeon.png | extra_032 | Complément | 11.15 | 14.03 | 109.88 | 3.18 | non | 5641 |
| apk_orig/bait_phase_heroes_assigned_to_dungeons.png | bait_phase_heroes_assigned_to_dungeons | Historique | 12.19 | 15.40 | 62.75 | 5.83 | non | 1213 |
| apk_orig/bait_phase_t2_cleric_to_our_dungeon_fool_to_ai.png | extra_034 | Complément | 5.23 | 7.58 | 41.36 | 3.34 | non | 5659 |
| apk_orig/bait_t3_heroes_assigned_new_rooms_in_both_dungeons.png | extra_035 | Complément | 8.43 | 12.23 | 44.61 | 3.33 | non | 5675 |
| apk_orig/bait_t4_fighter_to_ai_mage_to_ours_heroes_fly_to_dungeons.png | extra_036 | Complément | 11.48 | 12.63 | 114.19 | 3.35 | non | 5692 |
| apk_orig/bait_t5_room_deck_x0_rooms_revealed_heroes_dropping.png | extra_037 | Complément | 7.29 | 10.06 | 64.11 | 3.39 | non | 5709 |
| apk_orig/build_card_selected_in_hand.png | extra_038 | Historique | 3.46 | 5.21 | 22.20 | 3.38 | non | 5727 |
| apk_orig/build_dark_laboratory_played_deck_card_draw_prompt.png | extra_039 | Complément | 7.37 | 9.38 | 114.19 | 5.38 | non | 5744 |
| apk_orig/build_done_button_green_after_playing_room_t4.png | take_040 | Historique | 10.44 | 13.81 | 114.19 | 3.64 | non | 5157 |
| apk_orig/build_drag_card_valid_slot_highlight.png | extra_041 | Complément | 6.19 | 8.76 | 75.61 | 3.28 | non | 5805 |
| apk_orig/build_drag_over_occupied_slot_stack_target.png | extra_042 | Complément | 7.35 | 9.98 | 45.03 | 3.43 | non | 5864 |
| apk_orig/build_dragging_card_over_slot_midway.png | extra_043 | Historique | 4.59 | 6.67 | 44.33 | 3.27 | non | 5923 |
| apk_orig/build_draw_prompt_deck_card.png | extra_044 | Complément | 3.05 | 4.59 | 27.66 | 3.26 | non | 5940 |
| apk_orig/build_facedown_rooms_flying_in_both_dungeons.png | extra_045 | Complément | 7.16 | 10.46 | 54.78 | 6.50 | non | 5957 |
| apk_orig/build_hand_dealing_anim.png | extra_046 | Complément | 10.47 | 14.47 | 63.24 | 6.37 | non | 5974 |
| apk_orig/build_longpress_card_zoom_preview.png | extra_047 | Complément | 9.69 | 11.59 | 83.00 | 4.98 | non | 6018 |
| apk_orig/build_pass_warning_bubble_you_can_build_a_room_still_want_to_pass.png | extra_048 | Complément | 10.82 | 14.56 | 70.48 | 3.41 | non | 6035 |
| apk_orig/build_reveal_ai_recycling_center_dark_lab_in_our_dungeon_stack_peek.png | extra_049 | Complément | 10.91 | 15.11 | 57.50 | 7.11 | non | 6052 |
| apk_orig/build_room_placed_facedown_done_button.png | build_room_placed_facedown_done_button | Historique | 10.95 | 14.38 | 93.81 | 3.52 | non | 1808 |
| apk_orig/build_stacked_room_facedown_over_older_hand_3cards.png | extra_051 | Complément | 8.03 | 9.19 | 108.56 | 3.86 | non | 6069 |
| apk_orig/build_t1_empty_dungeons_5_slot_outlines_room_deck_pile_in_opponent_row.png | build_t1_empty_dungeons_5_slot_outlines_room_deck_pile_in_opponent_row | Historique | 4.59 | 6.59 | 49.51 | 3.22 | non | 956 |
| apk_orig/build_t1_first_room_placed_facedown_room_deck_back_done_button.png | build_t1_first_room_placed_facedown_room_deck_back_done_button | Historique | 4.57 | 6.81 | 60.69 | 3.21 | non | 1628 |
| apk_orig/build_t2_first_room_revealed_succubus_spa_both_dungeons_2heroes_town_5card_hand.png | build_t2_first_room_revealed_succubus_spa_both_dungeons_2heroes_town_5card_hand | Historique | 7.06 | 10.03 | 43.55 | 3.95 | non | 1773 |
| apk_orig/build_t2_hand_5cards_freeze_active_motivation_dim.png | extra_055 | Complément | 5.56 | 7.35 | 59.52 | 3.26 | non | 6086 |
| apk_orig/build_t2_heroes_in_town_cards_left.png | extra_056 | Complément | 6.72 | 9.23 | 68.67 | 6.37 | non | 6103 |
| apk_orig/build_t3_4heroes_in_town_stack_hand_4cards.png | extra_057 | Complément | 8.61 | 10.79 | 83.66 | 3.26 | non | 6120 |
| apk_orig/build_t3_ai_built_bottomless_pit_third_room.png | extra_058 | Complément | 12.04 | 14.68 | 104.39 | 6.41 | non | 6138 |
| apk_orig/build_t3_hand_5cards_3heroes_in_town_3_wide.png | extra_059 | Complément | 6.59 | 9.08 | 59.33 | 3.35 | non | 6156 |
| apk_orig/build_t3_hand_5cards_mage_thief_cleric_in_town.png | build_t3_hand_5cards_mage_thief_cleric_in_town | Historique | 10.98 | 14.23 | 57.50 | 4.79 | non | 967 |
| apk_orig/build_t3_third_room_placed_facedown_room_deck_back_over_slot_done_button.png | extra_061 | Complément | 6.53 | 9.09 | 59.33 | 3.49 | non | 6173 |
| apk_orig/build_t4_hand_5_cards_all_advanced_greyscale_pass_turn_on_midline_boss_wound1.png | extra_062 | Complément | 8.27 | 10.48 | 86.83 | 3.35 | non | 6190 |
| apk_orig/build_t4_hand_5cards_3heroes_in_town_fighter_mage_cleric.png | extra_063 | Complément | 6.98 | 9.77 | 59.76 | 3.43 | non | 6207 |
| apk_orig/build_t4_hand_5cards_overlap_3heroes_left_wound1.png | extra_064 | Complément | 6.84 | 9.19 | 74.93 | 3.44 | non | 6224 |
| apk_orig/build_t4_hand_hover_card_raised_unplayable_cards_grayscale_wounds2.png | extra_065 | Complément | 7.14 | 10.00 | 59.76 | 3.39 | non | 6241 |
| apk_orig/build_t5_hand_6_cards_fan_3heroes_in_town_soul1.png | extra_066 | Complément | 9.14 | 12.09 | 114.19 | 3.57 | non | 6258 |
| apk_orig/build_t5_hand_6_cards_wide_fan_playable_rooms_colored_spells_grey.png | build_t5_hand_6_cards_wide_fan_playable_rooms_colored_spells_grey | Historique | 12.88 | 16.81 | 62.69 | 5.49 | non | 979 |
| apk_orig/build_t6_hand_7_cards_fan_epic_heroes_gold_cards_in_town.png | build_t6_hand_7_cards_fan_epic_heroes_gold_cards_in_town | Historique | 15.23 | 18.78 | 81.79 | 5.25 | non | 990 |
| apk_orig/build_t6_pass_warning_bubble_with_4_epic_heroes_town_red_unplayable_card.png | extra_069 | Complément | 10.31 | 13.36 | 81.79 | 3.62 | non | 6275 |
| apk_orig/build_t7_hand_8_cards_wide_fan_hero_column_overflow_scrolled.png | build_t7_hand_8_cards_wide_fan_hero_column_overflow_scrolled | Historique | 16.31 | 20.38 | 67.34 | 5.83 | non | 1007 |
| apk_orig/build_t7_pass_warning_bubble_8_card_hand_fan.png | build_t7_pass_warning_bubble_8_card_hand_fan | Historique | 16.59 | 20.41 | 67.34 | 5.86 | non | 1013 |
| apk_orig/discard_hand_7cards.png | discard_hand_7cards | Historique | 8.57 | 10.60 | 57.22 | 6.60 | non | 938 |
| apk_orig/drag_advanced_room_monsters_ballroom_greyscale_zoom_cannot_place_empty_slot.png | extra_073 | Complément | 11.11 | 15.88 | 68.72 | 4.80 | non | 6318 |
| apk_orig/drag_motivation_spell_with_boss_card_zoom_pinned.png | extra_074 | Complément | 9.41 | 13.25 | 57.50 | 3.70 | non | 6387 |
| apk_orig/drag_neanderthal_cave_preview_overlapping_hand_t7.png | extra_075 | Complément | 15.68 | 21.38 | 72.12 | 5.16 | non | 6425 |
| apk_orig/drag_trap_room_over_occupied_slot_stack.png | extra_076 | Complément | 8.39 | 11.50 | 57.50 | 3.62 | non | 6481 |
| apk_orig/drag_trap_room_two_zoom_previews_dragged_plus_hovered.png | extra_077 | Complément | 15.50 | 21.75 | 58.88 | 5.36 | non | 6509 |
| apk_orig/drag_witchs_kitchen_dragging_big_preview_over_dungeon.png | extra_078 | Complément | 6.68 | 9.19 | 59.76 | 3.75 | non | 6549 |
| apk_orig/draw_card_center_zoom_preview.png | extra_079 | Complément | 4.91 | 7.70 | 30.03 | 3.74 | non | 6597 |
| apk_orig/gameover_lose_frame_early.png | winner_enter | Complément | 10.38 | 21.83 | 48.45 | — | non | 7560 |
| apk_orig/gameover_lose_opponent_is_the_winner_gold_crystals_ok_button.png | gameover_lose_opponent_is_the_winner_gold_crystals_ok_button | Historique | 10.69 | 21.91 | 48.45 | 4.12 | non | 2478 |
| apk_orig/levelup_button_tap_shows_boss_card_zoom_with_levelup_text.png | levelup_button_tap_shows_boss_card_zoom_with_levelup_text | Historique | 11.73 | 15.66 | 71.36 | 4.00 | non | 1127 |
| apk_orig/longpress_bottomless_pit_trap_zoom_hand_6_cards_t5.png | extra_083 | Complément | 5.63 | 8.59 | 34.03 | 3.68 | non | 6646 |
| apk_orig/longpress_dark_laboratory_zoom_from_hand.png | extra_084 | Complément | 7.56 | 10.29 | 57.50 | 3.78 | non | 6688 |
| apk_orig/longpress_fear_spell_zoom_build_phase_unplayable_greyscale.png | extra_085 | Complément | 6.48 | 9.03 | 59.33 | 3.57 | non | 6731 |
| apk_orig/longpress_motivation_spell_zoom_greyscale_unplayable_in_build_phase.png | extra_086 | Complément | 11.66 | 17.05 | 66.08 | 4.13 | non | 6775 |
| apk_orig/longpress_neanderthal_cave_zoom_hand_7_cards_t6.png | extra_087 | Complément | 6.78 | 10.34 | 31.40 | 3.90 | non | 6824 |
| apk_orig/longpress_spell_kobold_strike_zoom_in_adventure.png | extra_088 | Complément | 9.55 | 12.22 | 109.89 | 3.48 | non | 6871 |
| apk_orig/longpress_succubus_spa_zoom_5_card_hand_small_scale.png | extra_089 | Complément | 4.84 | 7.11 | 37.65 | 3.95 | non | 6914 |
| apk_orig/longpress_succubus_spa_zoom_from_6_card_hand_first_turn.png | longpress_succubus_spa_zoom_from_6_card_hand_first_turn_geste | Historique | 13.18 | 16.73 | 65.98 | 5.17 | non | 5093 |
| apk_orig/longpress_teleportation_zoom_over_hand_dimmed.png | extra_091 | Complément | 15.92 | 23.33 | 59.73 | 7.44 | non | 6952 |
| apk_orig/menu_3_4_players_blocked_full_game_needed_buy_now_popup.png | lot3_player_count_4_center | Remplacement | — | — | — | — | — | - |
| apk_orig/menu_card_gallery_boss_cards_grid_left_tabs.png | menu_card_gallery_boss_cards_grid_left_tabs | Historique | 8.35 | 10.46 | 48.98 | 9.80 | non | 1313 |
| apk_orig/menu_main_single_multiplayer_options_store.png | menu_main_single_multiplayer_options_store | Historique | 1.20 | 1.16 | 12.06 | — | non | 77 |
| apk_orig/menu_paused_resume_card_gallery_settings_quit_game.png | menu_paused_resume_card_gallery_settings_quit_game | Historique | 6.32 | 13.13 | 35.48 | 2.37 | non | 1287 |
| apk_orig/menu_player_count_carousel_4_left_2_center_3_right.png | menu_player_count_carousel_4_left_2_center_3_right | Historique | 1.33 | 2.17 | 12.42 | — | non | 4617 |
| apk_orig/menu_settings_music_sound_game_speed_toggles_back_arrow.png | menu_settings_music_sound_game_speed_toggles_back_arrow | Historique | 7.25 | 14.92 | 35.48 | 2.05 | non | 1294 |
| apk_orig/notice_opponent_has_played_a_room_ability_mimic_vault_glow.png | notice_opponent_has_played_a_room_ability_mimic_vault_glow | Historique | 16.68 | 19.06 | 122.72 | 8.17 | non | 1199 |
| apk_orig/overlay_choose_spell_to_discard_dark_laboratory_with_boss_zoom.png | extra_099 | Complément | 12.66 | 15.62 | 86.56 | 5.21 | non | 7008 |
| apk_orig/overlay_choose_spell_to_discard_two_drawn_spells_dim_backdrop.png | extra_100 | Complément | 9.73 | 11.71 | 83.72 | 5.45 | non | 7034 |
| apk_orig/overlay_discard_spell_selected_gold_border_continue_diamond_button.png | extra_101 | Complément | 10.54 | 12.89 | 83.72 | 5.73 | non | 7061 |
| apk_orig/reveal_rooms_flipped_faceup_after_done.png | reveal_rooms_flipped_faceup_after_done | Historique | 10.86 | 14.21 | 93.81 | 7.57 | non | 1819 |
| apk_orig/spell_drag_midway_valid_targets_gold_border.png | extra_103 | Complément | 7.63 | 10.50 | 65.28 | 3.26 | non | 7117 |
| apk_orig/spell_drag_over_target_room.png | extra_104 | Complément | 7.96 | 10.81 | 78.63 | 3.26 | non | 7173 |
| apk_orig/spell_drag_preview_motivation_large.png | extra_105 | Complément | 12.93 | 17.81 | 57.50 | 3.65 | non | 7213 |
| apk_orig/spell_freeze_resolved_target_room_frozen_ice.png | spell_freeze_resolved_target_room_frozen_ice | Historique | 13.77 | 15.38 | 88.85 | 4.08 | non | 1227 |
| apk_orig/spell_resolved_hand_all_rooms_lit_extra_build.png | extra_107 | Complément | 6.69 | 9.35 | 57.50 | 3.41 | non | 7230 |
| apk_orig/spell_stack_motivation_in_center_with_green_timer_bar.png | spell_stack_motivation_in_center_with_green_timer_bar | Historique | 16.80 | 19.85 | 114.19 | 5.27 | non | 1172 |
| apk_orig/spellbattle_has_played_a_spell_notice_top_right_exhaustion_stack.png | spellbattle_has_played_a_spell_notice_top_right_exhaustion_stack | Historique | 12.97 | 17.68 | 69.29 | 3.98 | non | 1178 |
| apk_orig/spellbattle_opponent_exhaustion_on_stack_center_timer_bar_counterspell_lit.png | extra_110 | Complément | 16.04 | 21.79 | 92.27 | 4.13 | non | 7246 |
| apk_orig/stacked_rooms_older_card_peeks_header_strip.png | stacked_rooms_older_card_peeks_header_strip | Historique | 16.08 | 20.05 | 108.56 | 10.56 | non | 1121 |
| apk_orig/tap_own_dungeon_room_brainsucker_hive_zoom.png | extra_112 | Historique | 10.76 | 16.21 | 34.78 | 4.05 | non | 7274 |
| apk_orig/title_screen_after_gameover_ok_returns_here_no_score_panel.png | title_screen_after_gameover_ok_returns_here_no_score_panel | Historique | 0.18 | 0.44 | 3.74 | — | non | 58 |
| apk_orig/zoom_preview_advanced_room_dracolich.png | extra_114 | Complément | 12.64 | 15.97 | 108.56 | 4.07 | non | 7325 |
| apk_orig2/00_launch.png | take_115 | Historique | 0.18 | 0.43 | 3.70 | — | non | 44 |
| apk_orig2/01_mainmenu.png | take_116 | Historique | 1.20 | 1.16 | 12.06 | — | non | 79 |
| apk_orig2/02_options.png | options_enter | Complément | 0.56 | 0.64 | 9.47 | — | non | 7363 |
| apk_orig2/03_settings.png | menu_settings_music_sound_game_speed | Historique | 0.52 | 0.81 | 7.07 | — | non | 204 |
| apk_orig2/04_back_options.png | take_119 | Historique | 0.93 | 1.59 | 9.47 | — | non | 220 |
| apk_orig2/05_credits_t1.png | menu_credits_start | Historique | 0.37 | 0.20 | 4.77 | — | non | 242 |
| apk_orig2/06_credits_t10.png | menu_credits_scrolled_10s | Historique | 1.44 | 2.08 | 8.97 | — | non | 246 |
| apk_orig2/07_credits_t20.png | menu_credits_scrolled_20s | Historique | 2.10 | 2.41 | 13.36 | — | non | 254 |
| apk_orig2/08_back.png | take_123 | Historique | 0.93 | 1.59 | 9.47 | — | non | 280 |
| apk_orig2/10_tut_a.png | take_124 | Historique | 1.31 | 1.02 | 22.10 | — | non | 2543 |
| apk_orig2/levelup_06.png | levelup_pre_choice | Complément | 9.47 | 13.96 | 50.56 | 5.64 | non | 7405 |
| apk_orig2/levelup_07.png | levelup_band | Complément | 9.06 | 11.10 | 50.04 | 5.26 | non | 7414 |
| apk_orig2/levelup_08.png | levelup_flight | Complément | 13.43 | 16.16 | 70.54 | 5.66 | non | 7425 |
| apk_orig2/levelup_09.png | levelup_arrival | Complément | 14.82 | 17.86 | 81.43 | 12.34 | non | 7432 |
| apk_orig2/levelup_10.png | levelup_full | Historique | 10.84 | 14.18 | 51.25 | 6.31 | non | 7447 |
| apk_orig2/levelup_14.png | levelup_choice | Historique | 7.89 | 10.41 | 39.75 | 5.77 | non | 7494 |
| apk_orig2/levelup_selected.png | levelup_selected | Historique | 8.61 | 11.65 | 45.59 | 5.55 | non | 7502 |
| apk_orig2/lose_rip.png | gameover_lose_you_lose_tombstone | Historique | 5.10 | 12.23 | 19.27 | 2.82 | non | 2515 |
| apk_orig2/menu2.png | take_133 | Historique | 1.20 | 1.16 | 12.06 | — | non | 297 |
| apk_orig2/mp1.png | online_menu_worldwide_with_friends_change_user | Historique | 0.79 | 0.71 | 12.05 | — | non | 451 |
| apk_orig2/mp_back.png | take_135 | Historique | 0.37 | 0.41 | 6.37 | — | non | 730 |
| apk_orig2/mp_friends.png | online_with_friends_new_game_room_code | Historique | 0.37 | 0.41 | 6.37 | — | non | 671 |
| apk_orig2/mp_newgame.png | online_expansions_free | Remplacement | — | — | — | — | — | - |
| apk_orig2/mp_ok.png | online_waiting_room_host_alone_start_with_bots | Historique | 2.71 | 2.95 | 53.15 | — | non | 775 |
| apk_orig2/mp_roomcode.png | online_with_friends_room_code_entry_empty | Historique | 0.60 | 0.63 | 6.96 | — | non | 705 |
| apk_orig2/pause.png | take_140 | Historique | 6.86 | 14.04 | 33.36 | 2.42 | non | 7530 |
| apk_orig2/quit1.png | quit_enter | Complément | 22.45 | 34.63 | 104.01 | — | non | 7544 |
| apk_orig2/quit2.png | quit2 | Historique | 11.19 | 26.07 | 35.71 | 4.45 | non | 4691 |
| apk_orig2/quit3.png | take_143 | Historique | 0.27 | 0.43 | 6.84 | — | non | 308 |
| apk_orig2/tut_100.png | take_144 | Historique | 5.11 | 7.11 | 32.87 | — | non | 4021 |
| apk_orig2/tut_101.png | take_145 | Complément | 12.30 | 19.48 | 55.18 | 5.14 | non | 4023 |
| apk_orig2/tut_102.png | take_146 | Complément | 12.26 | 19.50 | 55.18 | 5.14 | non | 4028 |
| apk_orig2/tut_103.png | take_147 | Historique | 4.76 | 4.60 | 17.13 | — | non | 4094 |
| apk_orig2/tut_104.png | take_148 | Historique | 1.87 | 2.82 | 11.73 | — | non | 4106 |
| apk_orig2/tut_105.png | take_149 | Historique | 1.84 | 2.75 | 11.73 | — | non | 4110 |
| apk_orig2/tut_106.png | take_150 | Historique | 1.84 | 2.76 | 11.73 | — | non | 4114 |
| apk_orig2/tut_107.png | take_151 | Historique | 1.86 | 2.79 | 11.73 | — | non | 4118 |
| apk_orig2/tut_108.png | take_152 | Historique | 1.84 | 2.76 | 11.73 | — | non | 4122 |
| apk_orig2/tut_109.png | take_153 | Historique | 1.86 | 2.79 | 11.73 | — | non | 4126 |
| apk_orig2/tut_11.png | take_154 | Historique | 1.19 | 0.93 | 17.70 | — | non | 2556 |
| apk_orig2/tut_110.png | take_155 | Historique | 3.42 | 4.35 | 34.43 | — | non | 4140 |
| apk_orig2/tut_111.png | take_156 | Historique | 3.39 | 4.41 | 34.43 | — | non | 4144 |
| apk_orig2/tut_112.png | take_157 | Historique | 3.41 | 4.43 | 34.43 | — | non | 4148 |
| apk_orig2/tut_113.png | take_158 | Historique | 3.43 | 4.44 | 34.43 | — | non | 4153 |
| apk_orig2/tut_114.png | take_159 | Historique | 3.42 | 4.44 | 34.43 | — | non | 4158 |
| apk_orig2/tut_115.png | take_160 | Historique | 3.47 | 4.48 | 34.43 | — | non | 4163 |
| apk_orig2/tut_116.png | take_161 | Complément | 15.04 | 22.24 | 40.66 | 14.20 | non | 4173 |
| apk_orig2/tut_117.png | take_162 | Historique | 3.32 | 4.25 | 32.71 | — | non | 4185 |
| apk_orig2/tut_118.png | take_163 | Historique | 3.30 | 4.20 | 32.71 | — | non | 4190 |
| apk_orig2/tut_119.png | take_164 | Historique | 3.30 | 4.20 | 32.71 | — | non | 4195 |
| apk_orig2/tut_12.png | tutorial_intro_arcadia | Historique | 3.43 | 2.88 | 41.30 | — | non | 2567 |
| apk_orig2/tut_120.png | take_166 | Historique | 3.36 | 4.31 | 32.71 | — | non | 4200 |
| apk_orig2/tut_121.png | take_167 | Historique | 3.30 | 4.19 | 32.71 | — | non | 4205 |
| apk_orig2/tut_122.png | gap_adv28 | Complément | 3.58 | 5.55 | 26.18 | 3.80 | non | 4207 |
| apk_orig2/tut_123.png | tutorial_spell_effect | Historique | 2.44 | 3.04 | 21.42 | — | non | 4269 |
| apk_orig2/tut_124.png | take_170 | Complément | 4.07 | 6.11 | 44.33 | 3.22 | non | 4271 |
| apk_orig2/tut_125.png | take_171 | Complément | 4.04 | 6.13 | 38.04 | 3.22 | non | 4276 |
| apk_orig2/tut_126.png | tutorial_ai_wound | Historique | 2.43 | 2.82 | 18.99 | — | non | 4377 |
| apk_orig2/tut_127.png | tut_draw_end | Complément | 4.57 | 7.19 | 30.03 | — | non | 4414 |
| apk_orig2/tut_128.png | take_174 | Complément | 9.36 | 10.70 | 116.84 | 8.55 | non | 4379 |
| apk_orig2/tut_129.png | take_175 | Complément | 9.35 | 10.68 | 116.84 | 8.58 | non | 4384 |
| apk_orig2/tut_13.png | take_176 | Historique | 1.15 | 0.92 | 18.38 | — | non | 2576 |
| apk_orig2/tut_14.png | take_177 | Historique | 2.63 | 2.19 | 28.96 | — | non | 2584 |
| apk_orig2/tut_15.png | take_178 | Historique | 6.74 | 10.74 | 70.11 | — | non | 2682 |
| apk_orig2/tut_16.png | tutorial_boss_reveal | Historique | 2.40 | 3.49 | 17.32 | — | non | 2761 |
| apk_orig2/tut_17.png | take_180 | Historique | 1.60 | 1.13 | 25.00 | — | non | 2763 |
| apk_orig2/tut_18.png | tutorial_intro_ten_souls | Historique | 1.91 | 1.79 | 27.56 | — | non | 2783 |
| apk_orig2/tut_19.png | take_182 | Historique | 1.19 | 0.89 | 12.31 | — | non | 2785 |
| apk_orig2/tut_20.png | take_183 | Historique | 1.95 | 1.55 | 13.05 | — | non | 2798 |
| apk_orig2/tut_21.png | take_184 | Historique | 2.22 | 2.55 | 9.82 | — | non | 2809 |
| apk_orig2/tut_22.png | take_185 | Historique | 3.32 | 3.49 | 37.03 | — | non | 2822 |
| apk_orig2/tut_23.png | take_186 | Historique | 5.97 | 8.58 | 43.55 | — | non | 2832 |
| apk_orig2/tut_24.png | take_187 | Historique | 5.13 | 7.17 | 26.29 | — | non | 2841 |
| apk_orig2/tut_25.png | take_188 | Historique | 5.65 | 8.32 | 43.53 | — | non | 2846 |
| apk_orig2/tut_26.png | tutorial_discard_continue | Historique | 5.01 | 7.17 | 18.33 | — | non | 2860 |
| apk_orig2/tut_27.png | take_190 | Historique | 2.35 | 4.02 | 17.88 | — | non | 2863 |
| apk_orig2/tut_28.png | take_191 | Historique | 3.08 | 4.61 | 22.69 | — | non | 2901 |
| apk_orig2/tut_29.png | take_192 | Historique | 3.22 | 4.72 | 22.69 | — | non | 2914 |
| apk_orig2/tut_30.png | take_193 | Complément | 2.78 | 4.56 | 15.49 | 3.57 | non | 2928 |
| apk_orig2/tut_31.png | take_194 | Complément | 2.80 | 4.61 | 15.49 | 3.67 | non | 2936 |
| apk_orig2/tut_32.png | take_195 | Complément | 2.82 | 4.64 | 15.49 | 3.83 | non | 2944 |
| apk_orig2/tut_33.png | take_196 | Complément | 2.79 | 4.61 | 15.49 | 3.62 | non | 2952 |
| apk_orig2/tut_34_drag.png | tut_after_discard | Complément | 8.87 | 10.51 | 53.79 | — | non | 2861 |
| apk_orig2/tut_35.png | take_198 | Historique | 3.85 | 5.06 | 21.01 | — | non | 2876 |
| apk_orig2/tut_36_drag.png | take_199 | Historique | 3.85 | 5.06 | 21.01 | — | non | 2880 |
| apk_orig2/tut_37.png | take_200 | Historique | 3.84 | 5.06 | 21.23 | — | non | 2885 |
| apk_orig2/tut_38.png | take_201 | Complément | 3.27 | 5.35 | 18.16 | 3.60 | non | 3093 |
| apk_orig2/tut_39_drag.png | take_202 | Complément | 6.88 | 11.10 | 50.05 | — | non | 3191 |
| apk_orig2/tut_40.png | take_203 | Historique | 3.77 | 4.98 | 21.01 | — | non | 2890 |
| apk_orig2/tut_41_drag.png | take_204 | Complément | 3.13 | 4.94 | 16.55 | — | non | 3227 |
| apk_orig2/tut_42.png | take_205 | Historique | 3.77 | 4.99 | 21.01 | — | non | 2895 |
| apk_orig2/tut_43.png | take_206 | Historique | 3.76 | 4.98 | 21.01 | — | non | 2899 |
| apk_orig2/tut_44.png | take_207 | Complément | 3.13 | 5.13 | 17.98 | 3.41 | non | 3380 |
| apk_orig2/tut_45.png | take_208 | Historique | 1.81 | 2.61 | 11.99 | — | non | 3464 |
| apk_orig2/tut_46.png | take_209 | Historique | 3.29 | 3.90 | 38.77 | — | non | 3477 |
| apk_orig2/tut_47.png | take_210 | Complément | 3.06 | 5.10 | 15.49 | 3.65 | non | 3490 |
| apk_orig2/tut_48.png | take_211 | Complément | 3.10 | 5.19 | 15.49 | 3.89 | non | 3497 |
| apk_orig2/tut_49.png | take_212 | Complément | 3.10 | 5.18 | 15.49 | 3.89 | non | 3504 |
| apk_orig2/tut_50.png | take_213 | Historique | 2.32 | 4.15 | 16.57 | — | non | 3593 |
| apk_orig2/tut_51.png | take_214 | Historique | 2.97 | 4.63 | 20.87 | — | non | 3594 |
| apk_orig2/tut_52.png | take_215 | Historique | 3.03 | 4.67 | 21.19 | — | non | 3607 |
| apk_orig2/tut_53.png | take_216 | Historique | 3.12 | 4.75 | 21.19 | — | non | 3611 |
| apk_orig2/tut_54.png | tutorial_done_extra | Historique | 1.85 | 2.60 | 20.69 | — | non | 3625 |
| apk_orig2/tut_55.png | take_218 | Complément | 2.63 | 3.99 | 25.41 | 3.57 | non | 3639 |
| apk_orig2/tut_56.png | take_219 | Complément | 2.66 | 4.06 | 25.41 | 3.74 | non | 3647 |
| apk_orig2/tut_57.png | take_220 | Complément | 2.66 | 4.02 | 25.41 | 3.77 | non | 3654 |
| apk_orig2/tut_58.png | tut_draw_flip | Complément | 4.78 | 7.71 | 44.81 | — | non | 3753 |
| apk_orig2/tut_59.png | take_222 | Historique | 7.09 | 10.97 | 59.08 | — | non | 3757 |
| apk_orig2/tut_60.png | take_223 | Historique | 8.21 | 12.01 | 59.08 | — | non | 3770 |
| apk_orig2/tut_61.png | take_224 | Historique | 8.16 | 11.95 | 59.08 | — | non | 3774 |
| apk_orig2/tut_62.png | take_225 | Historique | 8.13 | 11.93 | 59.08 | — | non | 3778 |
| apk_orig2/tut_63.png | take_226 | Historique | 8.24 | 12.03 | 59.08 | — | non | 3782 |
| apk_orig2/tut_64.png | take_227 | Historique | 8.19 | 12.00 | 59.08 | — | non | 3786 |
| apk_orig2/tut_65.png | take_228 | Historique | 3.64 | 4.80 | 35.21 | — | non | 3789 |
| apk_orig2/tut_66.png | take_229 | Historique | 4.54 | 5.66 | 35.21 | — | non | 3806 |
| apk_orig2/tut_67.png | take_230 | Historique | 3.78 | 4.89 | 35.21 | — | non | 3808 |
| apk_orig2/tut_68.png | take_231 | Historique | 4.79 | 5.79 | 35.21 | — | non | 3821 |
| apk_orig2/tut_69.png | take_232 | Historique | 3.39 | 5.19 | 22.57 | — | non | 3824 |
| apk_orig2/tut_70.png | take_233 | Historique | 3.66 | 5.43 | 22.57 | — | non | 3837 |
| apk_orig2/tut_71.png | tutorial_done_third | Historique | 2.50 | 3.94 | 21.66 | — | non | 3851 |
| apk_orig2/tut_72.png | take_235 | Complément | 4.42 | 6.52 | 32.70 | 3.32 | non | 3853 |
| apk_orig2/tut_73.png | take_236 | Complément | 4.45 | 6.59 | 32.70 | 3.42 | non | 3858 |
| apk_orig2/tut_74.png | take_237 | Complément | 4.46 | 6.62 | 32.70 | 3.53 | non | 3863 |
| apk_orig2/tut_75.png | take_238 | Complément | 6.45 | 9.75 | 43.58 | 6.28 | non | 3868 |
| apk_orig2/tut_76.png | take_239 | Complément | 5.08 | 7.81 | 33.90 | 6.77 | non | 3903 |
| apk_orig2/tut_77.png | take_240 | Historique | 5.67 | 6.01 | 40.03 | — | non | 3874 |
| apk_orig2/tut_78.png | take_241 | Historique | 5.21 | 5.64 | 40.03 | — | non | 3883 |
| apk_orig2/tut_79.png | take_242 | Historique | 5.54 | 5.93 | 40.03 | — | non | 3887 |
| apk_orig2/tut_80.png | take_243 | Historique | 5.27 | 5.68 | 40.03 | — | non | 3892 |
| apk_orig2/tut_81.png | take_244 | Historique | 5.41 | 5.82 | 40.03 | — | non | 3897 |
| apk_orig2/tut_82.png | take_245 | Historique | 5.64 | 5.98 | 40.03 | — | non | 3901 |
| apk_orig2/tut_83.png | take_246 | Historique | 5.64 | 6.05 | 30.36 | — | non | 3925 |
| apk_orig2/tut_84.png | take_247 | Historique | 3.54 | 4.93 | 29.35 | — | non | 3937 |
| apk_orig2/tut_85.png | take_248 | Historique | 3.40 | 4.83 | 29.02 | — | non | 3942 |
| apk_orig2/tut_86.png | take_249 | Historique | 3.60 | 4.97 | 28.81 | — | non | 3947 |
| apk_orig2/tut_87.png | take_250 | Historique | 3.62 | 5.00 | 28.85 | — | non | 3952 |
| apk_orig2/tut_88.png | take_251 | Historique | 3.60 | 4.97 | 29.03 | — | non | 3957 |
| apk_orig2/tut_89.png | take_252 | Complément | 5.11 | 7.60 | 37.63 | 3.19 | non | 3984 |
| apk_orig2/tut_90.png | take_253 | Historique | 3.48 | 4.89 | 28.71 | — | non | 3962 |
| apk_orig2/tut_91.png | take_254 | Historique | 3.60 | 4.98 | 28.94 | — | non | 3967 |
| apk_orig2/tut_92.png | take_255 | Historique | 3.57 | 4.95 | 29.02 | — | non | 3972 |
| apk_orig2/tut_93.png | take_256 | Historique | 3.29 | 4.70 | 29.02 | — | non | 3977 |
| apk_orig2/tut_94.png | take_257 | Historique | 3.60 | 4.97 | 28.97 | — | non | 3982 |
| apk_orig2/tut_95.png | take_258 | Historique | 4.91 | 7.12 | 32.87 | — | non | 4001 |
| apk_orig2/tut_96.png | take_259 | Historique | 5.30 | 7.51 | 32.98 | — | non | 4005 |
| apk_orig2/tut_97.png | take_260 | Historique | 5.28 | 7.44 | 33.26 | — | non | 4009 |
| apk_orig2/tut_98.png | take_261 | Historique | 5.27 | 7.32 | 32.87 | — | non | 4013 |
| apk_orig2/tut_99.png | take_262 | Historique | 4.92 | 6.92 | 32.87 | — | non | 4017 |
