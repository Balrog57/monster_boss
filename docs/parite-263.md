# Comparaison APK 2.2.6 et Chromium

Sur les 263 références, 0/261 images comparées sont identiques en RVB. Les deux écrans d’achat sont remplacés par la sélection gratuite des joueurs et des extensions.

Les 149 contrôles historiques conservent leurs seuils dans image_diff.py. Les 112 comparaisons complémentaires incluent des états reconstitués. Les différences de cartes, de phase et de chronologie restent comprises dans les mesures. Une paire mesurée ne vaut pas validation.

La moyenne, la pire case de la grille 12 × 7 et les zones fixes du plateau donnent les écarts absolus de luminosité sur 255. La colonne % indique la surface au-delà de 16 niveaux. Chaque pixel différent sur au moins un canal RVB compte une fois. Aucun redimensionnement.

Seul le bouton RULES est exclu des mesures (x 988 à 1491, y 524 à 715 inclus) sur apk_orig/menu_main_single_multiplayer_options_store.png, apk_orig2/01_mainmenu.png, apk_orig2/menu2.png.

## Prises indépendantes

Les 261 paires utilisent 261 trames distinctes dans une exécution de Chromium. Elles produisent 251 images RVB distinctes. Un écran immobile peut donner des pixels identiques sur plusieurs trames. La colonne Trame indique le compteur de Godot.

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
| `gap_adv29` | 2 | 2 | 2 | 1 | 0 |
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
| `gap_done3` | 4 | 4 | 4 | 1 | 0 |
| `gap_adv23` | 2 | 2 | 2 | 2 | 0 |
| `tutorial_adventure_hero_and_damage` | 6 | 6 | 6 | 6 | 0 |
| `tutorial_hit_this_room` | 11 | 11 | 11 | 11 | 0 |

## King Croak

Les sept poses sont échantillonnées tous les 125 ms. Les cinq poses de référence sont fixées à partir de la silhouette du personnage dans les prises Android. Le plafond de 4,5 porte sur toute l’image. Ce test ne mesure pas la cadence réelle du navigateur.

| Prise Android | Pose web | Moyenne | Seuil respecté |
|---|---:|---:|---|
| cycle1New.png | 0 | 3.22 | oui |
| cycle2New.png | 2 | 3.12 | oui |
| cycle3New.png | 3 | 3.18 | oui |
| cycle4New.png | 6 | 3.20 | oui |
| cycle5New.png | 1 | 2.93 | oui |

## Amplitude des écarts RVB

Pour chaque pixel, le plus grand écart absolu des trois canaux détermine sa ligne. Toute valeur non nulle fait échouer la prise.

| Écart maximal | Pixels |
|---|---:|
| 0 | 408461851 |
| 1 | 25244680 |
| 2 à 16 | 60174113 |
| 17 à 255 | 47038652 |
| Total comparé | 540919296 |

## Inventaire

| APK | Capture web | Groupe | Moyenne | % | Pire case | Zones fixes | Pixels différents | Identique | Trame |
|---|---|---|---:|---:|---:|---:|---:|---|---:|
| apk_orig/ability_ai_played_room_ability_dracolich_lair_notice_top_right_green_timer.png | extra_000 | Complément | 10.92 | 14.58 | 84.69 | 8.30 | 708085 | non | 4523 |
| apk_orig/ability_bottomless_pit_activated_red_glow_room_zoom_hero_in_room_timer_t9.png | extra_001 | Historique | 7.65 | 11.46 | 28.98 | 3.01 | 698101 | non | 4539 |
| apk_orig/ability_opponent_dark_lab_card_lifted_has_played_a_room_ability_bubble.png | extra_002 | Complément | 7.05 | 10.92 | 43.25 | 3.28 | 692546 | non | 4555 |
| apk_orig/ability_two_room_abilities_zoom_jackpot_stash_recycling_center_pass_turn_behind.png | extra_003 | Complément | 12.71 | 17.90 | 61.64 | 7.62 | 836480 | non | 4571 |
| apk_orig/adv_boss_dead_rip_tombstone_hero_card_stack_town_left.png | adv_boss_dead_rip_tombstone_hero_card_stack_town_left | Historique | 6.73 | 9.97 | 24.53 | 3.86 | 605644 | non | 1037 |
| apk_orig/adv_drawn_spell_teleportation_zoom_center.png | extra_005 | Complément | 7.82 | 11.40 | 52.85 | 4.08 | 640860 | non | 4613 |
| apk_orig/adv_hero_enters_mimic_vault_enlarged_gold_glow.png | extra_006 | Complément | 7.70 | 9.41 | 112.37 | 3.30 | 523524 | non | 4629 |
| apk_orig/adv_hero_in_room_succubus_spa_enlarged.png | extra_007 | Complément | 5.96 | 8.10 | 67.92 | 3.22 | 481757 | non | 4646 |
| apk_orig/adv_hero_in_room_witchs_kitchen_enlarged_damage_heart.png | adv_hero_in_room_witchs_kitchen_enlarged_damage_heart | Historique | 12.24 | 15.20 | 62.77 | 3.92 | 571987 | non | 1771 |
| apk_orig/adv_hero_killed_bonus_spell_deck_draw_big_card_back_center.png | extra_009 | Complément | 10.02 | 14.45 | 59.12 | 7.97 | 680082 | non | 4677 |
| apk_orig/adv_hero_killed_soul_gained_souls_row_half_lit_hero_card_in_slot.png | extra_010 | Complément | 5.98 | 8.88 | 52.85 | 3.36 | 544129 | non | 4693 |
| apk_orig/adv_hero_queue_5_heroes_fanned_in_town_cleric_in_zombie_prison_minus1_top.png | extra_011 | Complément | 15.49 | 20.93 | 123.34 | 6.17 | 770968 | non | 4708 |
| apk_orig/adv_hero_reaches_boss_attack_faded_heart.png | extra_012 | Complément | 5.22 | 7.57 | 54.03 | 3.30 | 483561 | non | 4724 |
| apk_orig/adv_longpress_trepidation_zoom_clock_timer_icon_bar_opponent_side.png | lot6b_timebar_clock_slowed | Historique | 13.59 | 19.88 | 66.02 | 4.62 | 720788 | non | 4479 |
| apk_orig/adv_mage_enters_brainsucker_hive_heart_counter_2.png | extra_014 | Complément | 6.36 | 9.32 | 52.85 | 3.31 | 560975 | non | 4741 |
| apk_orig/adv_mage_in_brainsucker_hive_heart5_timer_bar_ours.png | extra_015 | Complément | 8.59 | 10.93 | 112.37 | 3.30 | 581716 | non | 4756 |
| apk_orig/adv_mage_in_dizzygas_hallway_spells_lit_gold_in_hand.png | extra_016 | Complément | 10.69 | 12.88 | 113.99 | 3.58 | 649366 | non | 4771 |
| apk_orig/adv_mage_killed_heart_icon_flies_to_top_bar_hero_still_on_card.png | extra_017 | Complément | 6.43 | 9.37 | 52.85 | 3.31 | 561944 | non | 4786 |
| apk_orig/adv_opponent_dungeon_attacked_boss_red_glow_hero_in_dark_lab_spells_grey.png | extra_018 | Complément | 11.26 | 16.67 | 54.61 | 3.52 | 710499 | non | 4801 |
| apk_orig/adv_opponent_fighter_in_dracolich_lair_heart2_epic_heroes_header.png | extra_019 | Complément | 14.55 | 18.30 | 114.51 | 3.52 | 723738 | non | 4818 |
| apk_orig/adv_opponent_hero_damage_minus1_heart_flying_top_center.png | extra_020 | Complément | 13.20 | 19.69 | 57.55 | 5.44 | 756684 | non | 4834 |
| apk_orig/adv_our_dungeon_timer_bar_spell_trepidation_lit_gold_in_hand.png | extra_021 | Complément | 9.33 | 11.90 | 112.37 | 3.30 | 588312 | non | 4850 |
| apk_orig/adv_room_damage_heart_minus1_floating_top_bar.png | extra_022 | Complément | 5.69 | 8.09 | 54.20 | 3.30 | 496991 | non | 4867 |
| apk_orig/adv_t10_cleric_reaches_boss_wound_taken_boss_wounds_x5.png | adv_t10_cleric_reaches_boss_wound_taken_boss_wounds_x5 | Historique | 7.57 | 10.95 | 51.42 | 3.86 | 627901 | non | 1026 |
| apk_orig/adv_t2_mage_in_witchs_kitchen_hero_hp7_fear_spell_lit_gold.png | extra_024 | Complément | 6.26 | 8.66 | 51.30 | 3.19 | 508154 | non | 4884 |
| apk_orig/adv_t3_cleric_in_our_succubus_spa_heart1_damage_minus1_opponent_timer.png | extra_025 | Complément | 9.61 | 11.31 | 84.69 | 3.24 | 593098 | non | 4900 |
| apk_orig/adv_t8_full_state_5_rooms_each_side_hero_in_dark_lab_heart7_souls_x6.png | lot6b_board_gear_entrance_queue | Historique | 7.85 | 11.71 | 30.38 | 3.15 | 716534 | non | 4311 |
| apk_orig/adv_thief_in_recycling_center_trap_room_heart5.png | extra_027 | Complément | 10.67 | 13.69 | 112.37 | 3.63 | 624062 | non | 4916 |
| apk_orig/adv_thief_in_witchs_kitchen_minus1_heart_flies_to_top_bar.png | extra_028 | Complément | 8.14 | 10.30 | 112.37 | 3.67 | 553358 | non | 4932 |
| apk_orig/adv_timer_bar_full_green_above_hero_card.png | adv_timer_bar_full_green_above_hero_card | Historique | 4.56 | 6.83 | 27.99 | 3.20 | 478893 | non | 925 |
| apk_orig/adv_timer_bar_nearly_empty.png | adv_timer_bar_nearly_empty | Historique | 4.54 | 6.79 | 27.82 | 3.20 | 478837 | non | 930 |
| apk_orig/adventure_phase_banner_start.png | adventure_phase_banner_start | Historique | 6.62 | 8.61 | 53.85 | 3.53 | 443688 | non | 1113 |
| apk_orig/adventure_waiting_timer_bar_over_dungeon.png | extra_032 | Complément | 11.04 | 13.87 | 112.39 | 3.17 | 567470 | non | 4949 |
| apk_orig/bait_phase_heroes_assigned_to_dungeons.png | bait_phase_heroes_assigned_to_dungeons | Historique | 5.01 | 7.45 | 25.57 | 3.16 | 501007 | non | 992 |
| apk_orig/bait_phase_t2_cleric_to_our_dungeon_fool_to_ai.png | extra_034 | Complément | 4.93 | 7.32 | 28.36 | 3.32 | 481713 | non | 4965 |
| apk_orig/bait_t3_heroes_assigned_new_rooms_in_both_dungeons.png | extra_035 | Complément | 8.09 | 11.90 | 44.63 | 3.32 | 550890 | non | 4981 |
| apk_orig/bait_t4_fighter_to_ai_mage_to_ours_heroes_fly_to_dungeons.png | extra_036 | Complément | 11.42 | 12.57 | 114.20 | 3.33 | 613050 | non | 4997 |
| apk_orig/bait_t5_room_deck_x0_rooms_revealed_heroes_dropping.png | extra_037 | Complément | 6.93 | 9.79 | 59.09 | 3.38 | 571827 | non | 5013 |
| apk_orig/build_card_selected_in_hand.png | extra_038 | Historique | 3.50 | 5.30 | 22.83 | 3.36 | 412119 | non | 5029 |
| apk_orig/build_dark_laboratory_played_deck_card_draw_prompt.png | extra_039 | Complément | 6.56 | 8.48 | 114.20 | 5.37 | 531277 | non | 5044 |
| apk_orig/build_done_button_green_after_playing_room_t4.png | take_040 | Historique | 9.84 | 13.18 | 114.20 | 3.63 | 620591 | non | 4498 |
| apk_orig/build_drag_card_valid_slot_highlight.png | extra_041 | Complément | 6.19 | 8.80 | 75.66 | 3.27 | 480930 | non | 5091 |
| apk_orig/build_drag_over_occupied_slot_stack_target.png | extra_042 | Complément | 6.76 | 9.46 | 45.21 | 3.42 | 493143 | non | 5138 |
| apk_orig/build_dragging_card_over_slot_midway.png | extra_043 | Historique | 4.60 | 6.72 | 44.40 | 3.26 | 444187 | non | 5183 |
| apk_orig/build_draw_prompt_deck_card.png | extra_044 | Complément | 3.11 | 4.73 | 27.68 | 3.25 | 407064 | non | 5199 |
| apk_orig/build_facedown_rooms_flying_in_both_dungeons.png | extra_045 | Complément | 6.60 | 10.00 | 54.78 | 6.48 | 556614 | non | 5214 |
| apk_orig/build_hand_dealing_anim.png | extra_046 | Complément | 10.48 | 14.52 | 63.23 | 6.36 | 519535 | non | 5229 |
| apk_orig/build_longpress_card_zoom_preview.png | extra_047 | Complément | 9.75 | 11.72 | 82.90 | 4.97 | 528657 | non | 5266 |
| apk_orig/build_pass_warning_bubble_you_can_build_a_room_still_want_to_pass.png | extra_048 | Complément | 9.94 | 13.71 | 70.61 | 3.40 | 573087 | non | 5283 |
| apk_orig/build_reveal_ai_recycling_center_dark_lab_in_our_dungeon_stack_peek.png | extra_049 | Complément | 10.02 | 14.25 | 57.21 | 7.09 | 603211 | non | 5300 |
| apk_orig/build_room_placed_facedown_done_button.png | build_room_placed_facedown_done_button | Historique | 11.04 | 14.53 | 92.30 | 3.50 | 575152 | non | 1529 |
| apk_orig/build_stacked_room_facedown_over_older_hand_3cards.png | extra_051 | Complément | 7.64 | 8.80 | 113.99 | 3.85 | 488439 | non | 5316 |
| apk_orig/build_t1_empty_dungeons_5_slot_outlines_room_deck_pile_in_opponent_row.png | build_t1_empty_dungeons_5_slot_outlines_room_deck_pile_in_opponent_row | Historique | 4.63 | 6.70 | 49.53 | 3.21 | 421440 | non | 751 |
| apk_orig/build_t1_first_room_placed_facedown_room_deck_back_done_button.png | build_t1_first_room_placed_facedown_room_deck_back_done_button | Historique | 4.56 | 6.82 | 60.73 | 3.20 | 453482 | non | 1366 |
| apk_orig/build_t2_first_room_revealed_succubus_spa_both_dungeons_2heroes_town_5card_hand.png | build_t2_first_room_revealed_succubus_spa_both_dungeons_2heroes_town_5card_hand | Historique | 6.50 | 9.51 | 43.65 | 3.94 | 480403 | non | 1496 |
| apk_orig/build_t2_hand_5cards_freeze_active_motivation_dim.png | extra_055 | Complément | 5.16 | 7.01 | 51.42 | 3.25 | 451317 | non | 5331 |
| apk_orig/build_t2_heroes_in_town_cards_left.png | extra_056 | Complément | 6.52 | 9.14 | 64.08 | 6.36 | 487593 | non | 5346 |
| apk_orig/build_t3_4heroes_in_town_stack_hand_4cards.png | extra_057 | Complément | 8.42 | 10.80 | 81.77 | 3.25 | 521641 | non | 5363 |
| apk_orig/build_t3_ai_built_bottomless_pit_third_room.png | extra_058 | Complément | 11.71 | 14.37 | 104.39 | 6.40 | 578032 | non | 5378 |
| apk_orig/build_t3_hand_5cards_3heroes_in_town_3_wide.png | extra_059 | Complément | 5.62 | 8.03 | 45.82 | 3.33 | 522298 | non | 5395 |
| apk_orig/build_t3_hand_5cards_mage_thief_cleric_in_town.png | build_t3_hand_5cards_mage_thief_cleric_in_town | Historique | 10.10 | 13.37 | 52.57 | 4.78 | 569103 | non | 762 |
| apk_orig/build_t3_third_room_placed_facedown_room_deck_back_over_slot_done_button.png | extra_061 | Complément | 5.55 | 8.02 | 45.82 | 3.47 | 546161 | non | 5412 |
| apk_orig/build_t4_hand_5_cards_all_advanced_greyscale_pass_turn_on_midline_boss_wound1.png | extra_062 | Complément | 7.61 | 9.76 | 86.84 | 3.34 | 575917 | non | 5428 |
| apk_orig/build_t4_hand_5cards_3heroes_in_town_fighter_mage_cleric.png | extra_063 | Complément | 6.05 | 8.82 | 47.20 | 3.41 | 542386 | non | 5445 |
| apk_orig/build_t4_hand_5cards_overlap_3heroes_left_wound1.png | extra_064 | Complément | 6.03 | 8.43 | 66.42 | 3.43 | 496006 | non | 5462 |
| apk_orig/build_t4_hand_hover_card_raised_unplayable_cards_grayscale_wounds2.png | extra_065 | Complément | 6.24 | 9.07 | 47.20 | 3.37 | 541563 | non | 5478 |
| apk_orig/build_t5_hand_6_cards_fan_3heroes_in_town_soul1.png | extra_066 | Complément | 8.44 | 11.34 | 114.20 | 3.56 | 622897 | non | 5494 |
| apk_orig/build_t5_hand_6_cards_wide_fan_playable_rooms_colored_spells_grey.png | build_t5_hand_6_cards_wide_fan_playable_rooms_colored_spells_grey | Historique | 11.92 | 15.79 | 62.71 | 5.48 | 635427 | non | 772 |
| apk_orig/build_t6_hand_7_cards_fan_epic_heroes_gold_cards_in_town.png | build_t6_hand_7_cards_fan_epic_heroes_gold_cards_in_town | Historique | 14.88 | 18.61 | 79.09 | 5.23 | 679255 | non | 782 |
| apk_orig/build_t6_pass_warning_bubble_with_4_epic_heroes_town_red_unplayable_card.png | extra_069 | Complément | 9.94 | 13.18 | 79.09 | 3.61 | 654802 | non | 5510 |
| apk_orig/build_t7_hand_8_cards_wide_fan_hero_column_overflow_scrolled.png | build_t7_hand_8_cards_wide_fan_hero_column_overflow_scrolled | Historique | 9.78 | 13.69 | 61.76 | 3.73 | 684731 | non | 798 |
| apk_orig/build_t7_pass_warning_bubble_8_card_hand_fan.png | build_t7_pass_warning_bubble_8_card_hand_fan | Historique | 9.60 | 13.09 | 61.76 | 3.76 | 681950 | non | 804 |
| apk_orig/discard_hand_7cards.png | discard_hand_7cards | Historique | 8.00 | 10.62 | 57.41 | 6.62 | 675102 | non | 734 |
| apk_orig/drag_advanced_room_monsters_ballroom_greyscale_zoom_cannot_place_empty_slot.png | extra_073 | Complément | 11.11 | 15.91 | 68.89 | 4.80 | 625717 | non | 5550 |
| apk_orig/drag_motivation_spell_with_boss_card_zoom_pinned.png | extra_074 | Complément | 8.54 | 12.45 | 46.06 | 3.69 | 694869 | non | 5614 |
| apk_orig/drag_neanderthal_cave_preview_overlapping_hand_t7.png | extra_075 | Complément | 15.19 | 21.19 | 61.76 | 5.14 | 802003 | non | 5652 |
| apk_orig/drag_trap_room_over_occupied_slot_stack.png | extra_076 | Complément | 7.49 | 10.62 | 46.68 | 3.60 | 547608 | non | 5703 |
| apk_orig/drag_trap_room_two_zoom_previews_dragged_plus_hovered.png | extra_077 | Complément | 10.88 | 15.73 | 56.07 | 5.05 | 800932 | non | 5730 |
| apk_orig/drag_witchs_kitchen_dragging_big_preview_over_dungeon.png | extra_078 | Complément | 5.70 | 8.16 | 47.20 | 3.72 | 599053 | non | 5767 |
| apk_orig/draw_card_center_zoom_preview.png | extra_079 | Complément | 3.09 | 4.80 | 20.85 | 2.89 | 436031 | non | 5812 |
| apk_orig/gameover_lose_frame_early.png | winner_enter | Complément | 3.41 | 7.56 | 18.49 | — | 938528 | non | 6614 |
| apk_orig/gameover_lose_opponent_is_the_winner_gold_crystals_ok_button.png | gameover_lose_opponent_is_the_winner_gold_crystals_ok_button | Historique | 3.37 | 7.45 | 18.49 | 1.05 | 931552 | non | 2108 |
| apk_orig/levelup_button_tap_shows_boss_card_zoom_with_levelup_text.png | levelup_button_tap_shows_boss_card_zoom_with_levelup_text | Historique | 10.88 | 14.86 | 71.37 | 3.99 | 698673 | non | 906 |
| apk_orig/longpress_bottomless_pit_trap_zoom_hand_6_cards_t5.png | extra_083 | Complément | 4.15 | 6.35 | 20.96 | 3.33 | 497478 | non | 5856 |
| apk_orig/longpress_dark_laboratory_zoom_from_hand.png | extra_084 | Complément | 6.56 | 9.21 | 45.12 | 3.70 | 591809 | non | 5894 |
| apk_orig/longpress_fear_spell_zoom_build_phase_unplayable_greyscale.png | extra_085 | Complément | 5.68 | 8.34 | 45.82 | 3.56 | 622620 | non | 5932 |
| apk_orig/longpress_motivation_spell_zoom_greyscale_unplayable_in_build_phase.png | extra_086 | Complément | 11.69 | 17.12 | 66.11 | 4.13 | 630662 | non | 5971 |
| apk_orig/longpress_neanderthal_cave_zoom_hand_7_cards_t6.png | extra_087 | Complément | 4.76 | 7.47 | 20.96 | 3.27 | 569136 | non | 6016 |
| apk_orig/longpress_spell_kobold_strike_zoom_in_adventure.png | extra_088 | Complément | 8.42 | 10.48 | 112.37 | 3.10 | 594329 | non | 6059 |
| apk_orig/longpress_succubus_spa_zoom_5_card_hand_small_scale.png | extra_089 | Complément | 4.61 | 6.70 | 37.12 | 3.80 | 506674 | non | 6097 |
| apk_orig/longpress_succubus_spa_zoom_from_6_card_hand_first_turn.png | longpress_succubus_spa_zoom_from_6_card_hand_first_turn_geste | Historique | 13.22 | 16.81 | 66.24 | 5.18 | 615434 | non | 4437 |
| apk_orig/longpress_teleportation_zoom_over_hand_dimmed.png | extra_091 | Complément | 15.33 | 22.81 | 61.45 | 7.53 | 798412 | non | 6136 |
| apk_orig/menu_3_4_players_blocked_full_game_needed_buy_now_popup.png | lot3_player_count_4_center | Remplacement | — | — | — | — | — | — | - |
| apk_orig/menu_card_gallery_boss_cards_grid_left_tabs.png | menu_card_gallery_boss_cards_grid_left_tabs | Historique | 1.28 | 1.68 | 9.11 | 2.36 | 554062 | non | 1087 |
| apk_orig/menu_main_single_multiplayer_options_store.png | menu_main_single_multiplayer_options_store | Historique | 0.17 | 0.33 | 2.16 | — | 11051 | non | 44 |
| apk_orig/menu_paused_resume_card_gallery_settings_quit_game.png | menu_paused_resume_card_gallery_settings_quit_game | Historique | 6.25 | 13.12 | 35.28 | 2.26 | 937244 | non | 1063 |
| apk_orig/menu_player_count_carousel_4_left_2_center_3_right.png | menu_player_count_carousel_4_left_2_center_3_right | Historique | 1.16 | 1.92 | 12.44 | — | 133172 | non | 3998 |
| apk_orig/menu_settings_music_sound_game_speed_toggles_back_arrow.png | menu_settings_music_sound_game_speed_toggles_back_arrow | Historique | 7.17 | 14.92 | 35.28 | 1.93 | 926984 | non | 1070 |
| apk_orig/notice_opponent_has_played_a_room_ability_mimic_vault_glow.png | notice_opponent_has_played_a_room_ability_mimic_vault_glow | Historique | 6.70 | 9.89 | 52.25 | 3.75 | 585457 | non | 974 |
| apk_orig/overlay_choose_spell_to_discard_dark_laboratory_with_boss_zoom.png | extra_099 | Complément | 10.53 | 13.90 | 80.07 | 5.04 | 871535 | non | 6190 |
| apk_orig/overlay_choose_spell_to_discard_two_drawn_spells_dim_backdrop.png | extra_100 | Complément | 8.34 | 11.09 | 80.45 | 5.23 | 761982 | non | 6216 |
| apk_orig/overlay_discard_spell_selected_gold_border_continue_diamond_button.png | extra_101 | Complément | 9.22 | 12.19 | 80.45 | 5.52 | 789282 | non | 6241 |
| apk_orig/reveal_rooms_flipped_faceup_after_done.png | reveal_rooms_flipped_faceup_after_done | Historique | 11.04 | 14.41 | 92.30 | 7.56 | 551812 | non | 1540 |
| apk_orig/spell_drag_midway_valid_targets_gold_border.png | extra_103 | Complément | 7.07 | 10.05 | 65.63 | 3.25 | 517573 | non | 6292 |
| apk_orig/spell_drag_over_target_room.png | extra_104 | Complément | 7.40 | 10.35 | 78.74 | 3.25 | 530250 | non | 6344 |
| apk_orig/spell_drag_preview_motivation_large.png | extra_105 | Complément | 12.10 | 17.12 | 53.73 | 3.66 | 676308 | non | 6381 |
| apk_orig/spell_freeze_resolved_target_room_frozen_ice.png | spell_freeze_resolved_target_room_frozen_ice | Historique | 3.99 | 5.96 | 22.89 | 3.39 | 444912 | non | 1006 |
| apk_orig/spell_resolved_hand_all_rooms_lit_extra_build.png | extra_107 | Complément | 5.80 | 8.47 | 45.12 | 3.40 | 512595 | non | 6396 |
| apk_orig/spell_stack_motivation_in_center_with_green_timer_bar.png | spell_stack_motivation_in_center_with_green_timer_bar | Historique | 4.70 | 7.37 | 18.77 | 3.74 | 535325 | non | 949 |
| apk_orig/spellbattle_has_played_a_spell_notice_top_right_exhaustion_stack.png | spellbattle_has_played_a_spell_notice_top_right_exhaustion_stack | Historique | 8.50 | 12.34 | 52.48 | 3.25 | 729469 | non | 955 |
| apk_orig/spellbattle_opponent_exhaustion_on_stack_center_timer_bar_counterspell_lit.png | extra_110 | Complément | 14.01 | 19.07 | 93.64 | 3.46 | 797641 | non | 6412 |
| apk_orig/stacked_rooms_older_card_peeks_header_strip.png | stacked_rooms_older_card_peeks_header_strip | Historique | 15.70 | 19.67 | 113.99 | 10.55 | 640323 | non | 900 |
| apk_orig/tap_own_dungeon_room_brainsucker_hive_zoom.png | extra_112 | Historique | 5.50 | 9.26 | 30.43 | 3.70 | 700583 | non | 6438 |
| apk_orig/title_screen_after_gameover_ok_returns_here_no_score_panel.png | title_screen_after_gameover_ok_returns_here_no_score_panel | Historique | 0.02 | 0.02 | 0.95 | — | 6147 | non | 31 |
| apk_orig/zoom_preview_advanced_room_dracolich.png | extra_114 | Complément | 10.31 | 12.43 | 113.99 | 2.95 | 565658 | non | 6483 |
| apk_orig2/00_launch.png | take_115 | Historique | 0.02 | 0.02 | 0.93 | — | 5596 | non | 30 |
| apk_orig2/01_mainmenu.png | take_116 | Historique | 0.17 | 0.33 | 2.16 | — | 11051 | non | 46 |
| apk_orig2/02_options.png | options_enter | Complément | 0.40 | 0.42 | 9.38 | — | 131559 | non | 6512 |
| apk_orig2/03_settings.png | menu_settings_music_sound_game_speed | Historique | 0.34 | 0.55 | 7.07 | — | 24743 | non | 138 |
| apk_orig2/04_back_options.png | take_119 | Historique | 0.78 | 1.36 | 9.38 | — | 211120 | non | 152 |
| apk_orig2/05_credits_t1.png | menu_credits_start | Historique | 0.28 | 0.10 | 4.55 | — | 978961 | non | 169 |
| apk_orig2/06_credits_t10.png | menu_credits_scrolled_10s | Historique | 1.35 | 1.99 | 8.98 | — | 1005205 | non | 173 |
| apk_orig2/07_credits_t20.png | menu_credits_scrolled_20s | Historique | 2.02 | 2.32 | 13.34 | — | 1010480 | non | 181 |
| apk_orig2/08_back.png | take_123 | Historique | 0.78 | 1.36 | 9.38 | — | 211120 | non | 203 |
| apk_orig2/10_tut_a.png | take_124 | Historique | 1.16 | 1.02 | 22.09 | — | 197709 | non | 2159 |
| apk_orig2/levelup_06.png | levelup_pre_choice | Complément | 8.38 | 13.04 | 50.79 | 5.63 | 685535 | non | 6545 |
| apk_orig2/levelup_07.png | levelup_band | Complément | 7.07 | 10.68 | 51.15 | 4.64 | 720750 | non | 6546 |
| apk_orig2/levelup_08.png | levelup_flight | Complément | 10.45 | 14.10 | 60.01 | 4.64 | 847817 | non | 6547 |
| apk_orig2/levelup_09.png | levelup_arrival | Complément | 12.74 | 16.55 | 70.83 | 9.89 | 936452 | non | 6548 |
| apk_orig2/levelup_10.png | levelup_full | Historique | 8.85 | 12.76 | 44.88 | 6.39 | 931717 | non | 6549 |
| apk_orig2/levelup_14.png | levelup_choice | Historique | 5.49 | 8.47 | 16.54 | 5.79 | 815443 | non | 6550 |
| apk_orig2/levelup_selected.png | levelup_selected | Historique | 6.32 | 9.77 | 30.25 | 5.56 | 833391 | non | 6558 |
| apk_orig2/lose_rip.png | gameover_lose_you_lose_tombstone | Historique | 5.02 | 12.24 | 19.24 | 2.70 | 839448 | non | 2139 |
| apk_orig2/menu2.png | take_133 | Historique | 0.17 | 0.33 | 2.16 | — | 11051 | non | 216 |
| apk_orig2/mp1.png | online_menu_worldwide_with_friends_change_user | Historique | 0.72 | 0.61 | 12.03 | — | 34685 | non | 333 |
| apk_orig2/mp_back.png | take_135 | Historique | 0.29 | 0.31 | 6.37 | — | 22212 | non | 561 |
| apk_orig2/mp_friends.png | online_with_friends_new_game_room_code | Historique | 0.29 | 0.31 | 6.37 | — | 22212 | non | 513 |
| apk_orig2/mp_newgame.png | online_expansions_free | Remplacement | — | — | — | — | — | — | - |
| apk_orig2/mp_ok.png | online_waiting_room_host_alone_start_with_bots | Historique | 2.62 | 2.84 | 53.15 | — | 619944 | non | 597 |
| apk_orig2/mp_roomcode.png | online_with_friends_room_code_entry_empty | Historique | 0.52 | 0.53 | 6.96 | — | 58170 | non | 541 |
| apk_orig2/pause.png | take_140 | Historique | 6.87 | 14.06 | 32.66 | 2.50 | 1177963 | non | 6585 |
| apk_orig2/quit1.png | quit_enter | Complément | 2.58 | 3.34 | 20.52 | — | 750043 | non | 6600 |
| apk_orig2/quit2.png | quit2 | Historique | 1.88 | 2.24 | 18.15 | 2.76 | 868209 | non | 4063 |
| apk_orig2/quit3.png | take_143 | Historique | 0.00 | 0.00 | 0.17 | — | 6250 | non | 217 |
| apk_orig2/tut_100.png | take_144 | Historique | 4.81 | 6.64 | 32.80 | — | 602867 | non | 3433 |
| apk_orig2/tut_101.png | take_145 | Complément | 4.03 | 6.17 | 25.68 | 2.99 | 447912 | non | 3440 |
| apk_orig2/tut_102.png | take_146 | Complément | 4.01 | 6.16 | 25.68 | 2.99 | 448169 | non | 3445 |
| apk_orig2/tut_103.png | take_147 | Historique | 1.42 | 2.00 | 10.89 | — | 465539 | non | 3498 |
| apk_orig2/tut_104.png | take_148 | Historique | 1.78 | 2.78 | 11.73 | — | 412874 | non | 3510 |
| apk_orig2/tut_105.png | take_149 | Historique | 1.75 | 2.71 | 11.73 | — | 410850 | non | 3514 |
| apk_orig2/tut_106.png | take_150 | Historique | 1.76 | 2.72 | 11.73 | — | 411842 | non | 3518 |
| apk_orig2/tut_107.png | take_151 | Historique | 1.76 | 2.74 | 11.73 | — | 413227 | non | 3522 |
| apk_orig2/tut_108.png | take_152 | Historique | 1.75 | 2.71 | 11.73 | — | 411465 | non | 3526 |
| apk_orig2/tut_109.png | take_153 | Historique | 1.77 | 2.76 | 11.73 | — | 413094 | non | 3530 |
| apk_orig2/tut_11.png | take_154 | Historique | 1.04 | 0.93 | 17.70 | — | 195216 | non | 2172 |
| apk_orig2/tut_110.png | take_155 | Historique | 3.34 | 4.34 | 35.18 | — | 360768 | non | 3544 |
| apk_orig2/tut_111.png | take_156 | Historique | 3.31 | 4.40 | 35.18 | — | 365620 | non | 3548 |
| apk_orig2/tut_112.png | take_157 | Historique | 3.33 | 4.42 | 35.18 | — | 365117 | non | 3552 |
| apk_orig2/tut_113.png | take_158 | Historique | 3.35 | 4.43 | 35.18 | — | 364808 | non | 3556 |
| apk_orig2/tut_114.png | take_159 | Historique | 3.34 | 4.43 | 35.18 | — | 365426 | non | 3560 |
| apk_orig2/tut_115.png | take_160 | Historique | 3.39 | 4.47 | 35.18 | — | 366031 | non | 3564 |
| apk_orig2/tut_116.png | take_161 | Complément | 2.00 | 2.69 | 19.27 | 2.37 | 344549 | non | 3574 |
| apk_orig2/tut_117.png | take_162 | Historique | 3.19 | 4.13 | 32.70 | — | 396133 | non | 3586 |
| apk_orig2/tut_118.png | take_163 | Historique | 3.16 | 4.07 | 32.70 | — | 393298 | non | 3590 |
| apk_orig2/tut_119.png | take_164 | Historique | 3.17 | 4.09 | 32.70 | — | 396004 | non | 3594 |
| apk_orig2/tut_12.png | tutorial_intro_arcadia | Historique | 3.28 | 2.88 | 41.29 | — | 250804 | non | 2183 |
| apk_orig2/tut_120.png | take_166 | Historique | 3.23 | 4.20 | 32.70 | — | 397968 | non | 3598 |
| apk_orig2/tut_121.png | take_167 | Historique | 3.17 | 4.08 | 32.70 | — | 395973 | non | 3602 |
| apk_orig2/tut_122.png | gap_adv28 | Complément | 3.47 | 5.36 | 25.68 | 3.68 | 429611 | non | 3604 |
| apk_orig2/tut_123.png | tutorial_spell_effect | Historique | 2.33 | 2.98 | 21.40 | — | 345710 | non | 3666 |
| apk_orig2/tut_124.png | take_170 | Complément | 3.98 | 5.97 | 44.33 | 3.16 | 416646 | non | 3668 |
| apk_orig2/tut_125.png | take_171 | Complément | 3.94 | 5.99 | 38.04 | 3.16 | 418055 | non | 3673 |
| apk_orig2/tut_126.png | tutorial_ai_wound | Historique | 2.33 | 2.77 | 18.98 | — | 397896 | non | 3774 |
| apk_orig2/tut_127.png | tut_draw_end | Complément | 2.69 | 4.16 | 19.04 | — | 419350 | non | 3808 |
| apk_orig2/tut_128.png | take_174 | Complément | 9.26 | 10.52 | 116.84 | 8.52 | 487804 | non | 3776 |
| apk_orig2/tut_129.png | take_175 | Complément | 9.26 | 10.52 | 116.84 | 8.55 | 487230 | non | 3781 |
| apk_orig2/tut_13.png | take_176 | Historique | 1.01 | 0.92 | 18.37 | — | 195529 | non | 2192 |
| apk_orig2/tut_14.png | take_177 | Historique | 2.48 | 2.19 | 28.95 | — | 227407 | non | 2199 |
| apk_orig2/tut_15.png | take_178 | Historique | 3.45 | 4.51 | 40.93 | — | 582551 | non | 2224 |
| apk_orig2/tut_16.png | tutorial_boss_reveal | Historique | 2.39 | 3.50 | 17.35 | — | 561946 | non | 2248 |
| apk_orig2/tut_17.png | take_180 | Historique | 1.28 | 1.13 | 25.00 | — | 199360 | non | 2250 |
| apk_orig2/tut_18.png | tutorial_intro_ten_souls | Historique | 1.56 | 1.77 | 27.54 | — | 276703 | non | 2270 |
| apk_orig2/tut_19.png | take_182 | Historique | 0.80 | 0.76 | 12.31 | — | 225325 | non | 2272 |
| apk_orig2/tut_20.png | take_183 | Historique | 1.57 | 1.42 | 13.04 | — | 238573 | non | 2285 |
| apk_orig2/tut_21.png | take_184 | Historique | 2.06 | 2.73 | 9.98 | — | 581588 | non | 2296 |
| apk_orig2/tut_22.png | take_185 | Historique | 3.15 | 3.66 | 37.02 | — | 606230 | non | 2309 |
| apk_orig2/tut_23.png | take_186 | Historique | 5.66 | 8.85 | 41.76 | — | 678625 | non | 2319 |
| apk_orig2/tut_24.png | take_187 | Historique | 4.83 | 7.47 | 26.76 | — | 654135 | non | 2328 |
| apk_orig2/tut_25.png | take_188 | Historique | 5.35 | 8.60 | 41.73 | — | 678874 | non | 2332 |
| apk_orig2/tut_26.png | tutorial_discard_continue | Historique | 4.73 | 7.47 | 19.02 | — | 658520 | non | 2346 |
| apk_orig2/tut_27.png | take_190 | Historique | 2.30 | 4.08 | 17.82 | — | 376047 | non | 2349 |
| apk_orig2/tut_28.png | take_191 | Historique | 3.03 | 4.67 | 22.59 | — | 390981 | non | 2384 |
| apk_orig2/tut_29.png | take_192 | Historique | 3.17 | 4.79 | 22.59 | — | 394495 | non | 2397 |
| apk_orig2/tut_30.png | take_193 | Complément | 2.79 | 4.64 | 15.50 | 3.51 | 398856 | non | 2409 |
| apk_orig2/tut_31.png | take_194 | Complément | 2.82 | 4.71 | 15.50 | 3.67 | 400215 | non | 2415 |
| apk_orig2/tut_32.png | take_195 | Complément | 2.84 | 4.73 | 15.50 | 3.79 | 403138 | non | 2422 |
| apk_orig2/tut_33.png | take_196 | Complément | 2.80 | 4.67 | 15.50 | 3.56 | 403010 | non | 2429 |
| apk_orig2/tut_34_drag.png | tut_after_discard | Complément | 1.48 | 1.51 | 5.85 | — | 546212 | non | 2347 |
| apk_orig2/tut_35.png | take_198 | Historique | 3.79 | 5.11 | 21.01 | — | 411629 | non | 2362 |
| apk_orig2/tut_36_drag.png | take_199 | Historique | 3.79 | 5.11 | 21.01 | — | 411606 | non | 2366 |
| apk_orig2/tut_37.png | take_200 | Historique | 3.79 | 5.10 | 21.23 | — | 411524 | non | 2370 |
| apk_orig2/tut_38.png | take_201 | Complément | 3.28 | 5.44 | 18.72 | 3.58 | 407633 | non | 2545 |
| apk_orig2/tut_39_drag.png | take_202 | Complément | 3.39 | 5.50 | 17.51 | — | 470482 | non | 2621 |
| apk_orig2/tut_40.png | take_203 | Historique | 3.71 | 5.03 | 21.01 | — | 411814 | non | 2374 |
| apk_orig2/tut_41_drag.png | take_204 | Complément | 3.29 | 5.33 | 17.22 | — | 467313 | non | 2637 |
| apk_orig2/tut_42.png | take_205 | Historique | 3.71 | 5.03 | 21.01 | — | 410364 | non | 2378 |
| apk_orig2/tut_43.png | take_206 | Historique | 3.70 | 5.02 | 21.01 | — | 410267 | non | 2382 |
| apk_orig2/tut_44.png | take_207 | Complément | 3.14 | 5.21 | 18.69 | 3.40 | 405578 | non | 2772 |
| apk_orig2/tut_45.png | take_208 | Historique | 1.76 | 2.64 | 11.99 | — | 376080 | non | 2848 |
| apk_orig2/tut_46.png | take_209 | Historique | 3.24 | 3.93 | 38.76 | — | 409053 | non | 2861 |
| apk_orig2/tut_47.png | take_210 | Complément | 3.08 | 5.20 | 15.50 | 3.64 | 433175 | non | 2873 |
| apk_orig2/tut_48.png | take_211 | Complément | 3.13 | 5.30 | 15.50 | 3.91 | 437149 | non | 2880 |
| apk_orig2/tut_49.png | take_212 | Complément | 3.12 | 5.28 | 15.50 | 3.86 | 436825 | non | 2887 |
| apk_orig2/tut_50.png | take_213 | Historique | 2.27 | 4.20 | 16.62 | — | 388493 | non | 2972 |
| apk_orig2/tut_51.png | take_214 | Historique | 2.92 | 4.69 | 20.81 | — | 401625 | non | 2973 |
| apk_orig2/tut_52.png | take_215 | Historique | 2.99 | 4.72 | 21.12 | — | 397583 | non | 2986 |
| apk_orig2/tut_53.png | take_216 | Historique | 3.07 | 4.80 | 21.12 | — | 398811 | non | 2990 |
| apk_orig2/tut_54.png | tutorial_done_extra | Historique | 1.78 | 2.62 | 20.69 | — | 334601 | non | 3004 |
| apk_orig2/tut_55.png | take_218 | Complément | 2.65 | 4.07 | 25.41 | 3.55 | 379643 | non | 3016 |
| apk_orig2/tut_56.png | take_219 | Complément | 2.66 | 4.11 | 25.41 | 3.64 | 381002 | non | 3023 |
| apk_orig2/tut_57.png | take_220 | Complément | 2.69 | 4.15 | 25.41 | 3.81 | 384028 | non | 3030 |
| apk_orig2/tut_58.png | tut_draw_flip | Complément | 4.29 | 6.89 | 44.87 | — | 488676 | non | 3109 |
| apk_orig2/tut_59.png | take_222 | Historique | 4.05 | 7.12 | 48.70 | — | 412733 | non | 3113 |
| apk_orig2/tut_60.png | take_223 | Historique | 4.62 | 7.46 | 37.24 | — | 436272 | non | 3126 |
| apk_orig2/tut_61.png | take_224 | Historique | 4.57 | 7.40 | 37.24 | — | 434711 | non | 3130 |
| apk_orig2/tut_62.png | take_225 | Historique | 4.54 | 7.38 | 37.24 | — | 434203 | non | 3134 |
| apk_orig2/tut_63.png | take_226 | Historique | 4.65 | 7.48 | 37.24 | — | 436692 | non | 3138 |
| apk_orig2/tut_64.png | take_227 | Historique | 4.59 | 7.43 | 37.24 | — | 435306 | non | 3142 |
| apk_orig2/tut_65.png | take_228 | Historique | 2.78 | 3.88 | 35.21 | — | 506296 | non | 3212 |
| apk_orig2/tut_66.png | take_229 | Historique | 3.67 | 4.72 | 35.21 | — | 528314 | non | 3229 |
| apk_orig2/tut_67.png | take_230 | Historique | 2.91 | 3.95 | 35.21 | — | 507269 | non | 3231 |
| apk_orig2/tut_68.png | take_231 | Historique | 3.92 | 4.86 | 35.21 | — | 532462 | non | 3244 |
| apk_orig2/tut_69.png | take_232 | Historique | 3.04 | 4.55 | 22.67 | — | 440950 | non | 3247 |
| apk_orig2/tut_70.png | take_233 | Historique | 3.31 | 4.80 | 22.67 | — | 438616 | non | 3260 |
| apk_orig2/tut_71.png | tutorial_done_third | Historique | 2.14 | 3.30 | 21.65 | — | 403409 | non | 3274 |
| apk_orig2/tut_72.png | take_235 | Complément | 3.55 | 5.51 | 30.40 | 3.28 | 449825 | non | 3276 |
| apk_orig2/tut_73.png | take_236 | Complément | 3.56 | 5.55 | 30.40 | 3.38 | 450701 | non | 3281 |
| apk_orig2/tut_74.png | take_237 | Complément | 3.58 | 5.60 | 30.40 | 3.50 | 453795 | non | 3286 |
| apk_orig2/tut_75.png | take_238 | Complément | 5.59 | 8.74 | 42.89 | 6.24 | 517211 | non | 3291 |
| apk_orig2/tut_76.png | take_239 | Complément | 5.00 | 7.67 | 34.16 | 6.74 | 466326 | non | 3324 |
| apk_orig2/tut_77.png | take_240 | Historique | 5.57 | 5.97 | 40.02 | — | 436945 | non | 3297 |
| apk_orig2/tut_78.png | take_241 | Historique | 5.11 | 5.59 | 40.02 | — | 430509 | non | 3306 |
| apk_orig2/tut_79.png | take_242 | Historique | 5.45 | 5.89 | 40.02 | — | 435359 | non | 3310 |
| apk_orig2/tut_80.png | take_243 | Historique | 5.18 | 5.64 | 40.02 | — | 430654 | non | 3314 |
| apk_orig2/tut_81.png | take_244 | Historique | 5.31 | 5.79 | 40.02 | — | 433632 | non | 3318 |
| apk_orig2/tut_82.png | take_245 | Historique | 5.54 | 5.95 | 40.02 | — | 436716 | non | 3322 |
| apk_orig2/tut_83.png | take_246 | Historique | 1.87 | 2.69 | 19.48 | — | 338361 | non | 3346 |
| apk_orig2/tut_84.png | take_247 | Historique | 3.44 | 4.92 | 28.81 | — | 418602 | non | 3358 |
| apk_orig2/tut_85.png | take_248 | Historique | 3.31 | 4.83 | 28.97 | — | 417764 | non | 3362 |
| apk_orig2/tut_86.png | take_249 | Historique | 3.51 | 4.96 | 28.86 | — | 419957 | non | 3366 |
| apk_orig2/tut_87.png | take_250 | Historique | 3.54 | 5.00 | 28.88 | — | 420423 | non | 3370 |
| apk_orig2/tut_88.png | take_251 | Historique | 3.50 | 4.94 | 28.88 | — | 419062 | non | 3374 |
| apk_orig2/tut_89.png | take_252 | Complément | 5.03 | 7.49 | 37.40 | 3.16 | 472971 | non | 3396 |
| apk_orig2/tut_90.png | take_253 | Historique | 3.39 | 4.88 | 28.88 | — | 418231 | non | 3378 |
| apk_orig2/tut_91.png | take_254 | Historique | 3.51 | 4.96 | 28.88 | — | 420588 | non | 3382 |
| apk_orig2/tut_92.png | take_255 | Historique | 3.48 | 4.94 | 28.88 | — | 419815 | non | 3386 |
| apk_orig2/tut_93.png | take_256 | Historique | 3.20 | 4.69 | 28.89 | — | 416490 | non | 3390 |
| apk_orig2/tut_94.png | take_257 | Historique | 3.51 | 4.97 | 28.89 | — | 420339 | non | 3394 |
| apk_orig2/tut_95.png | take_258 | Historique | 4.63 | 6.72 | 32.80 | — | 601222 | non | 3413 |
| apk_orig2/tut_96.png | take_259 | Historique | 4.99 | 6.98 | 32.80 | — | 605114 | non | 3417 |
| apk_orig2/tut_97.png | take_260 | Historique | 4.98 | 6.88 | 32.80 | — | 606848 | non | 3421 |
| apk_orig2/tut_98.png | take_261 | Historique | 4.97 | 6.75 | 32.80 | — | 606275 | non | 3425 |
| apk_orig2/tut_99.png | take_262 | Historique | 4.62 | 6.43 | 32.80 | — | 600895 | non | 3429 |
