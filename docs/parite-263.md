# Comparaison APK 2.2.6 et Chromium

Sur les 263 références, 0/261 images comparées sont identiques en RVB. Les deux écrans d’achat sont remplacés par la sélection gratuite des joueurs et des extensions.

Les 149 contrôles historiques conservent leurs seuils dans image_diff.py. Les 112 comparaisons complémentaires incluent des états reconstitués. Plusieurs prises du tutoriel partagent le même état entre deux dialogues. Les différences de cartes, de phase et de chronologie restent comprises dans les mesures. Une paire mesurée ne vaut pas validation.

La moyenne, la pire case de la grille 12 × 7 et les zones fixes du plateau donnent les écarts absolus de luminosité sur 255. La colonne % indique la surface au-delà de 16 niveaux. Aucun masque ni redimensionnement. La dernière colonne compare tous les pixels en couleur.

## Réutilisation des captures

Les 261 paires utilisent 173 vues web distinctes. 34 vues servent à plusieurs références. Pour 31 de ces groupes, les pixels RVB des images Android diffèrent entre eux. Une seule vue ne peut donc pas reproduire tous ces instants à l’identique.

`build_room_placed_facedown_done_button` (2), `gap_adv23` (2), `gap_adv23_detail` (2), `gap_adv25` (2), `gap_adv29` (2), `gap_build1` (6), `gap_done1` (3), `gap_done2` (3), `gap_done3` (4), `menu_paused_resume_card_gallery_settings_quit_game` (2), `title_screen_after_gameover_ok_returns_here_no_score_panel` (3), `tut_hover_first` (2), `tutorial_adventure_hero_and_damage` (6), `tutorial_bait_lure` (2), `tutorial_bait_treasures` (2), `tutorial_boss_reveal` (2), `tutorial_build_extra_room` (4), `tutorial_build_first_room` (6), `tutorial_build_first_room_b` (3), `tutorial_build_third_room` (2), `tutorial_discard_first_pick` (3), `tutorial_discard_two_cards` (2), `tutorial_done_button` (2), `tutorial_drag_spell_to_hero` (6), `tutorial_hit_this_room` (11), `tutorial_intro_five_wounds` (2), `tutorial_intro_king_croak` (5), `tutorial_room_description` (6), `tutorial_room_draw` (6), `tutorial_soul_closer` (7), `tutorial_spell_on_stack` (5)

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

| APK | Capture web | Groupe | Moyenne | % | Pire case | Zones fixes | Identique |
|---|---|---|---:|---:|---:|---:|---|
| apk_orig/ability_ai_played_room_ability_dracolich_lair_notice_top_right_green_timer.png | extra_000 | Complément | 14.21 | 18.97 | 82.29 | 8.82 | non |
| apk_orig/ability_bottomless_pit_activated_red_glow_room_zoom_hero_in_room_timer_t9.png | ability_bottomless_pit_activated_red_glow_room_zoom_hero_in_room_timer_t9 | Historique | 21.47 | 30.42 | 67.35 | 8.58 | non |
| apk_orig/ability_opponent_dark_lab_card_lifted_has_played_a_room_ability_bubble.png | extra_002 | Complément | 17.94 | 23.47 | 82.70 | 7.07 | non |
| apk_orig/ability_two_room_abilities_zoom_jackpot_stash_recycling_center_pass_turn_behind.png | extra_003 | Complément | 13.28 | 18.21 | 72.12 | 7.63 | non |
| apk_orig/adv_boss_dead_rip_tombstone_hero_card_stack_town_left.png | adv_boss_dead_rip_tombstone_hero_card_stack_town_left | Historique | 16.62 | 20.54 | 76.22 | 5.64 | non |
| apk_orig/adv_drawn_spell_teleportation_zoom_center.png | extra_005 | Complément | 8.30 | 11.98 | 51.92 | 4.17 | non |
| apk_orig/adv_hero_enters_mimic_vault_enlarged_gold_glow.png | extra_006 | Complément | 7.88 | 9.61 | 109.89 | 3.31 | non |
| apk_orig/adv_hero_in_room_succubus_spa_enlarged.png | extra_007 | Complément | 6.14 | 8.24 | 75.07 | 3.23 | non |
| apk_orig/adv_hero_in_room_witchs_kitchen_enlarged_damage_heart.png | adv_hero_in_room_witchs_kitchen_enlarged_damage_heart | Historique | 12.23 | 15.16 | 62.77 | 3.93 | non |
| apk_orig/adv_hero_killed_bonus_spell_deck_draw_big_card_back_center.png | extra_009 | Complément | 10.16 | 14.59 | 59.46 | 7.75 | non |
| apk_orig/adv_hero_killed_soul_gained_souls_row_half_lit_hero_card_in_slot.png | extra_010 | Complément | 6.34 | 9.28 | 51.49 | 3.38 | non |
| apk_orig/adv_hero_queue_5_heroes_fanned_in_town_cleric_in_zombie_prison_minus1_top.png | extra_011 | Complément | 15.40 | 20.88 | 119.39 | 6.18 | non |
| apk_orig/adv_hero_reaches_boss_attack_faded_heart.png | extra_012 | Complément | 5.48 | 7.82 | 52.04 | 3.31 | non |
| apk_orig/adv_longpress_trepidation_zoom_clock_timer_icon_bar_opponent_side.png | lot6b_timebar_clock_slowed | Historique | 13.90 | 20.13 | 66.38 | 4.60 | non |
| apk_orig/adv_mage_enters_brainsucker_hive_heart_counter_2.png | extra_014 | Complément | 6.72 | 9.71 | 51.49 | 3.33 | non |
| apk_orig/adv_mage_in_brainsucker_hive_heart5_timer_bar_ours.png | extra_015 | Complément | 8.85 | 11.24 | 109.89 | 3.31 | non |
| apk_orig/adv_mage_in_dizzygas_hallway_spells_lit_gold_in_hand.png | extra_016 | Complément | 11.31 | 13.57 | 108.56 | 3.60 | non |
| apk_orig/adv_mage_killed_heart_icon_flies_to_top_bar_hero_still_on_card.png | extra_017 | Complément | 6.79 | 9.76 | 51.49 | 3.33 | non |
| apk_orig/adv_opponent_dungeon_attacked_boss_red_glow_hero_in_dark_lab_spells_grey.png | extra_018 | Complément | 12.02 | 17.17 | 53.44 | 3.53 | non |
| apk_orig/adv_opponent_fighter_in_dracolich_lair_heart2_epic_heroes_header.png | extra_019 | Complément | 15.07 | 18.77 | 114.51 | 3.53 | non |
| apk_orig/adv_opponent_hero_damage_minus1_heart_flying_top_center.png | extra_020 | Complément | 14.05 | 20.48 | 57.56 | 5.35 | non |
| apk_orig/adv_our_dungeon_timer_bar_spell_trepidation_lit_gold_in_hand.png | extra_021 | Complément | 9.59 | 12.20 | 109.89 | 3.31 | non |
| apk_orig/adv_room_damage_heart_minus1_floating_top_bar.png | extra_022 | Complément | 5.94 | 8.33 | 52.20 | 3.31 | non |
| apk_orig/adv_t10_cleric_reaches_boss_wound_taken_boss_wounds_x5.png | adv_t10_cleric_reaches_boss_wound_taken_boss_wounds_x5 | Historique | 15.97 | 20.42 | 73.11 | 5.63 | non |
| apk_orig/adv_t2_mage_in_witchs_kitchen_hero_hp7_fear_spell_lit_gold.png | extra_024 | Complément | 6.55 | 8.99 | 59.41 | 3.20 | non |
| apk_orig/adv_t3_cleric_in_our_succubus_spa_heart1_damage_minus1_opponent_timer.png | extra_025 | Complément | 9.96 | 11.76 | 82.29 | 3.25 | non |
| apk_orig/adv_t8_full_state_5_rooms_each_side_hero_in_dark_lab_heart7_souls_x6.png | lot6b_board_gear_entrance_queue | Historique | 21.80 | 27.93 | 71.52 | 12.20 | non |
| apk_orig/adv_thief_in_recycling_center_trap_room_heart5.png | extra_027 | Complément | 10.91 | 13.99 | 109.89 | 3.64 | non |
| apk_orig/adv_thief_in_witchs_kitchen_minus1_heart_flies_to_top_bar.png | extra_028 | Complément | 8.38 | 10.59 | 109.89 | 3.67 | non |
| apk_orig/adv_timer_bar_full_green_above_hero_card.png | adv_timer_bar_full_green_above_hero_card | Historique | 17.17 | 19.41 | 112.40 | 4.71 | non |
| apk_orig/adv_timer_bar_nearly_empty.png | adv_timer_bar_nearly_empty | Historique | 17.13 | 19.38 | 112.40 | 4.71 | non |
| apk_orig/adventure_phase_banner_start.png | adventure_phase_banner_start | Historique | 7.20 | 9.07 | 53.84 | 3.54 | non |
| apk_orig/adventure_waiting_timer_bar_over_dungeon.png | extra_032 | Complément | 11.15 | 14.03 | 109.88 | 3.18 | non |
| apk_orig/bait_phase_heroes_assigned_to_dungeons.png | bait_phase_heroes_assigned_to_dungeons | Historique | 12.19 | 15.38 | 62.75 | 5.83 | non |
| apk_orig/bait_phase_t2_cleric_to_our_dungeon_fool_to_ai.png | extra_034 | Complément | 5.23 | 7.58 | 41.36 | 3.34 | non |
| apk_orig/bait_t3_heroes_assigned_new_rooms_in_both_dungeons.png | extra_035 | Complément | 8.43 | 12.23 | 44.61 | 3.33 | non |
| apk_orig/bait_t4_fighter_to_ai_mage_to_ours_heroes_fly_to_dungeons.png | extra_036 | Complément | 11.48 | 12.63 | 114.19 | 3.35 | non |
| apk_orig/bait_t5_room_deck_x0_rooms_revealed_heroes_dropping.png | extra_037 | Complément | 7.29 | 10.06 | 64.11 | 3.39 | non |
| apk_orig/build_card_selected_in_hand.png | build_card_selected_in_hand | Historique | 21.60 | 25.83 | 122.20 | 4.84 | non |
| apk_orig/build_dark_laboratory_played_deck_card_draw_prompt.png | extra_039 | Complément | 17.48 | 22.25 | 93.66 | 9.82 | non |
| apk_orig/build_done_button_green_after_playing_room_t4.png | build_room_placed_facedown_done_button | Historique | 12.60 | 16.03 | 114.19 | 4.14 | non |
| apk_orig/build_drag_card_valid_slot_highlight.png | extra_041 | Complément | 7.11 | 11.07 | 64.11 | 3.28 | non |
| apk_orig/build_drag_over_occupied_slot_stack_target.png | extra_042 | Complément | 10.85 | 13.55 | 72.66 | 3.49 | non |
| apk_orig/build_dragging_card_over_slot_midway.png | build_dragging_card_over_slot_midway | Historique | 22.52 | 27.25 | 122.20 | 4.74 | non |
| apk_orig/build_draw_prompt_deck_card.png | extra_044 | Complément | 3.05 | 4.59 | 27.66 | 3.26 | non |
| apk_orig/build_facedown_rooms_flying_in_both_dungeons.png | extra_045 | Complément | 10.13 | 13.57 | 75.08 | 6.13 | non |
| apk_orig/build_hand_dealing_anim.png | extra_046 | Complément | 10.47 | 14.47 | 63.24 | 6.37 | non |
| apk_orig/build_longpress_card_zoom_preview.png | extra_047 | Complément | 9.75 | 11.66 | 83.00 | 5.01 | non |
| apk_orig/build_pass_warning_bubble_you_can_build_a_room_still_want_to_pass.png | extra_048 | Complément | 10.82 | 14.56 | 70.48 | 3.41 | non |
| apk_orig/build_reveal_ai_recycling_center_dark_lab_in_our_dungeon_stack_peek.png | extra_049 | Complément | 10.91 | 15.11 | 57.50 | 7.11 | non |
| apk_orig/build_room_placed_facedown_done_button.png | build_room_placed_facedown_done_button | Historique | 10.95 | 14.38 | 93.81 | 3.52 | non |
| apk_orig/build_stacked_room_facedown_over_older_hand_3cards.png | extra_051 | Complément | 8.03 | 9.19 | 108.56 | 3.86 | non |
| apk_orig/build_t1_empty_dungeons_5_slot_outlines_room_deck_pile_in_opponent_row.png | build_t1_empty_dungeons_5_slot_outlines_room_deck_pile_in_opponent_row | Historique | 4.59 | 6.59 | 49.51 | 3.22 | non |
| apk_orig/build_t1_first_room_placed_facedown_room_deck_back_done_button.png | build_t1_first_room_placed_facedown_room_deck_back_done_button | Historique | 4.57 | 6.80 | 60.71 | 3.21 | non |
| apk_orig/build_t2_first_room_revealed_succubus_spa_both_dungeons_2heroes_town_5card_hand.png | build_t2_first_room_revealed_succubus_spa_both_dungeons_2heroes_town_5card_hand | Historique | 7.06 | 10.03 | 43.55 | 3.95 | non |
| apk_orig/build_t2_hand_5cards_freeze_active_motivation_dim.png | extra_055 | Complément | 5.63 | 7.52 | 59.52 | 3.26 | non |
| apk_orig/build_t2_heroes_in_town_cards_left.png | extra_056 | Complément | 6.79 | 9.33 | 68.67 | 6.37 | non |
| apk_orig/build_t3_4heroes_in_town_stack_hand_4cards.png | extra_057 | Complément | 8.61 | 10.79 | 83.66 | 3.26 | non |
| apk_orig/build_t3_ai_built_bottomless_pit_third_room.png | extra_058 | Complément | 12.04 | 14.68 | 104.39 | 6.41 | non |
| apk_orig/build_t3_hand_5cards_3heroes_in_town_3_wide.png | extra_059 | Complément | 6.59 | 9.08 | 59.33 | 3.35 | non |
| apk_orig/build_t3_hand_5cards_mage_thief_cleric_in_town.png | build_t3_hand_5cards_mage_thief_cleric_in_town | Historique | 10.98 | 14.23 | 57.50 | 4.79 | non |
| apk_orig/build_t3_third_room_placed_facedown_room_deck_back_over_slot_done_button.png | extra_061 | Complément | 6.53 | 9.09 | 59.33 | 3.49 | non |
| apk_orig/build_t4_hand_5_cards_all_advanced_greyscale_pass_turn_on_midline_boss_wound1.png | extra_062 | Complément | 8.27 | 10.48 | 86.83 | 3.35 | non |
| apk_orig/build_t4_hand_5cards_3heroes_in_town_fighter_mage_cleric.png | extra_063 | Complément | 6.98 | 9.77 | 59.76 | 3.43 | non |
| apk_orig/build_t4_hand_5cards_overlap_3heroes_left_wound1.png | extra_064 | Complément | 6.84 | 9.19 | 74.93 | 3.44 | non |
| apk_orig/build_t4_hand_hover_card_raised_unplayable_cards_grayscale_wounds2.png | extra_065 | Complément | 7.14 | 10.00 | 59.76 | 3.39 | non |
| apk_orig/build_t5_hand_6_cards_fan_3heroes_in_town_soul1.png | extra_066 | Complément | 9.13 | 12.09 | 114.19 | 3.57 | non |
| apk_orig/build_t5_hand_6_cards_wide_fan_playable_rooms_colored_spells_grey.png | build_t5_hand_6_cards_wide_fan_playable_rooms_colored_spells_grey | Historique | 12.88 | 16.81 | 62.69 | 5.49 | non |
| apk_orig/build_t6_hand_7_cards_fan_epic_heroes_gold_cards_in_town.png | build_t6_hand_7_cards_fan_epic_heroes_gold_cards_in_town | Historique | 15.23 | 18.78 | 81.79 | 5.25 | non |
| apk_orig/build_t6_pass_warning_bubble_with_4_epic_heroes_town_red_unplayable_card.png | extra_069 | Complément | 10.31 | 13.36 | 81.79 | 3.62 | non |
| apk_orig/build_t7_hand_8_cards_wide_fan_hero_column_overflow_scrolled.png | build_t7_hand_8_cards_wide_fan_hero_column_overflow_scrolled | Historique | 16.31 | 20.38 | 67.34 | 5.83 | non |
| apk_orig/build_t7_pass_warning_bubble_8_card_hand_fan.png | build_t7_pass_warning_bubble_8_card_hand_fan | Historique | 16.59 | 20.41 | 67.34 | 5.86 | non |
| apk_orig/discard_hand_7cards.png | discard_hand_7cards | Historique | 8.57 | 10.60 | 57.22 | 6.60 | non |
| apk_orig/drag_advanced_room_monsters_ballroom_greyscale_zoom_cannot_place_empty_slot.png | extra_073 | Complément | 18.65 | 22.52 | 122.20 | 5.36 | non |
| apk_orig/drag_motivation_spell_with_boss_card_zoom_pinned.png | extra_074 | Complément | 10.60 | 15.07 | 59.91 | 3.49 | non |
| apk_orig/drag_neanderthal_cave_preview_overlapping_hand_t7.png | extra_075 | Complément | 18.00 | 23.17 | 109.27 | 6.57 | non |
| apk_orig/drag_trap_room_over_occupied_slot_stack.png | extra_076 | Complément | 11.29 | 15.48 | 69.59 | 3.41 | non |
| apk_orig/drag_trap_room_two_zoom_previews_dragged_plus_hovered.png | extra_077 | Complément | 15.50 | 21.76 | 58.87 | 5.36 | non |
| apk_orig/drag_witchs_kitchen_dragging_big_preview_over_dungeon.png | extra_078 | Complément | 6.66 | 9.17 | 59.76 | 3.75 | non |
| apk_orig/draw_card_center_zoom_preview.png | extra_079 | Complément | 11.14 | 12.91 | 114.48 | 9.87 | non |
| apk_orig/gameover_lose_frame_early.png | winner_enter | Complément | 10.38 | 21.82 | 48.45 | — | non |
| apk_orig/gameover_lose_opponent_is_the_winner_gold_crystals_ok_button.png | gameover_lose_opponent_is_the_winner_gold_crystals_ok_button | Historique | 10.41 | 21.78 | 48.45 | 4.13 | non |
| apk_orig/levelup_button_tap_shows_boss_card_zoom_with_levelup_text.png | levelup_button_tap_shows_boss_card_zoom_with_levelup_text | Historique | 11.73 | 15.66 | 71.36 | 4.00 | non |
| apk_orig/longpress_bottomless_pit_trap_zoom_hand_6_cards_t5.png | extra_083 | Complément | 17.45 | 24.09 | 109.89 | 9.71 | non |
| apk_orig/longpress_dark_laboratory_zoom_from_hand.png | extra_084 | Complément | 7.53 | 10.22 | 57.50 | 3.76 | non |
| apk_orig/longpress_fear_spell_zoom_build_phase_unplayable_greyscale.png | extra_085 | Complément | 6.48 | 9.02 | 59.33 | 3.57 | non |
| apk_orig/longpress_motivation_spell_zoom_greyscale_unplayable_in_build_phase.png | extra_086 | Complément | 11.66 | 17.05 | 66.09 | 4.13 | non |
| apk_orig/longpress_neanderthal_cave_zoom_hand_7_cards_t6.png | extra_087 | Complément | 17.86 | 24.26 | 110.74 | 11.61 | non |
| apk_orig/longpress_spell_kobold_strike_zoom_in_adventure.png | extra_088 | Complément | 9.54 | 12.21 | 109.89 | 3.48 | non |
| apk_orig/longpress_succubus_spa_zoom_5_card_hand_small_scale.png | extra_089 | Complément | 4.69 | 6.83 | 37.22 | 3.87 | non |
| apk_orig/longpress_succubus_spa_zoom_from_6_card_hand_first_turn.png | longpress_succubus_spa_zoom_from_6_card_hand_first_turn_geste | Historique | 13.18 | 16.72 | 65.95 | 5.17 | non |
| apk_orig/longpress_teleportation_zoom_over_hand_dimmed.png | extra_091 | Complément | 15.93 | 23.34 | 59.73 | 7.44 | non |
| apk_orig/menu_3_4_players_blocked_full_game_needed_buy_now_popup.png | lot3_player_count_4_center | Remplacement | — | — | — | — | — |
| apk_orig/menu_card_gallery_boss_cards_grid_left_tabs.png | menu_card_gallery_boss_cards_grid_left_tabs | Historique | 8.35 | 10.46 | 48.98 | 9.80 | non |
| apk_orig/menu_main_single_multiplayer_options_store.png | menu_main_single_multiplayer_options_store | Historique | 1.20 | 1.16 | 12.06 | — | non |
| apk_orig/menu_paused_resume_card_gallery_settings_quit_game.png | menu_paused_resume_card_gallery_settings_quit_game | Historique | 6.32 | 13.13 | 35.48 | 2.37 | non |
| apk_orig/menu_player_count_carousel_4_left_2_center_3_right.png | menu_player_count_carousel_4_left_2_center_3_right | Historique | 1.33 | 2.17 | 12.42 | — | non |
| apk_orig/menu_settings_music_sound_game_speed_toggles_back_arrow.png | menu_settings_music_sound_game_speed_toggles_back_arrow | Historique | 7.25 | 14.92 | 35.48 | 2.05 | non |
| apk_orig/notice_opponent_has_played_a_room_ability_mimic_vault_glow.png | notice_opponent_has_played_a_room_ability_mimic_vault_glow | Historique | 16.68 | 19.06 | 122.72 | 8.17 | non |
| apk_orig/overlay_choose_spell_to_discard_dark_laboratory_with_boss_zoom.png | extra_099 | Complément | 22.37 | 25.07 | 115.33 | 5.13 | non |
| apk_orig/overlay_choose_spell_to_discard_two_drawn_spells_dim_backdrop.png | extra_100 | Complément | 7.98 | 10.73 | 41.39 | 5.37 | non |
| apk_orig/overlay_discard_spell_selected_gold_border_continue_diamond_button.png | extra_101 | Complément | 8.79 | 11.92 | 41.39 | 5.65 | non |
| apk_orig/reveal_rooms_flipped_faceup_after_done.png | reveal_rooms_flipped_faceup_after_done | Historique | 10.94 | 14.24 | 93.81 | 7.57 | non |
| apk_orig/spell_drag_midway_valid_targets_gold_border.png | extra_103 | Complément | 12.30 | 16.90 | 66.03 | 3.26 | non |
| apk_orig/spell_drag_over_target_room.png | extra_104 | Complément | 12.98 | 17.79 | 65.92 | 3.26 | non |
| apk_orig/spell_drag_preview_motivation_large.png | extra_105 | Complément | 12.93 | 17.82 | 57.50 | 3.65 | non |
| apk_orig/spell_freeze_resolved_target_room_frozen_ice.png | spell_freeze_resolved_target_room_frozen_ice | Historique | 13.77 | 15.38 | 88.85 | 4.08 | non |
| apk_orig/spell_resolved_hand_all_rooms_lit_extra_build.png | extra_107 | Complément | 6.69 | 9.35 | 57.50 | 3.41 | non |
| apk_orig/spell_stack_motivation_in_center_with_green_timer_bar.png | spell_stack_motivation_in_center_with_green_timer_bar | Historique | 16.80 | 19.86 | 114.19 | 5.27 | non |
| apk_orig/spellbattle_has_played_a_spell_notice_top_right_exhaustion_stack.png | spellbattle_has_played_a_spell_notice_top_right_exhaustion_stack | Historique | 12.97 | 17.68 | 69.29 | 3.98 | non |
| apk_orig/spellbattle_opponent_exhaustion_on_stack_center_timer_bar_counterspell_lit.png | extra_110 | Complément | 16.04 | 21.79 | 92.27 | 4.13 | non |
| apk_orig/stacked_rooms_older_card_peeks_header_strip.png | stacked_rooms_older_card_peeks_header_strip | Historique | 16.08 | 20.05 | 108.56 | 10.56 | non |
| apk_orig/tap_own_dungeon_room_brainsucker_hive_zoom.png | tap_own_dungeon_room_brainsucker_hive_zoom_geste | Historique | 18.20 | 23.00 | 83.64 | 6.19 | non |
| apk_orig/title_screen_after_gameover_ok_returns_here_no_score_panel.png | title_screen_after_gameover_ok_returns_here_no_score_panel | Historique | 0.18 | 0.44 | 3.74 | — | non |
| apk_orig/zoom_preview_advanced_room_dracolich.png | extra_114 | Complément | 12.64 | 15.98 | 108.56 | 4.07 | non |
| apk_orig2/00_launch.png | title_screen_after_gameover_ok_returns_here_no_score_panel | Historique | 0.17 | 0.43 | 3.42 | — | non |
| apk_orig2/01_mainmenu.png | menu_main_single_multiplayer_options_store | Historique | 1.20 | 1.16 | 12.06 | — | non |
| apk_orig2/02_options.png | options_enter | Complément | 0.56 | 0.64 | 9.47 | — | non |
| apk_orig2/03_settings.png | menu_settings_music_sound_game_speed | Historique | 0.52 | 0.81 | 7.07 | — | non |
| apk_orig2/04_back_options.png | menu_options | Historique | 0.93 | 1.59 | 9.47 | — | non |
| apk_orig2/05_credits_t1.png | menu_credits_start | Historique | 0.37 | 0.20 | 4.77 | — | non |
| apk_orig2/06_credits_t10.png | menu_credits_scrolled_10s | Historique | 1.44 | 2.08 | 8.97 | — | non |
| apk_orig2/07_credits_t20.png | menu_credits_scrolled_20s | Historique | 2.10 | 2.41 | 13.36 | — | non |
| apk_orig2/08_back.png | menu_options | Historique | 0.93 | 1.59 | 9.47 | — | non |
| apk_orig2/10_tut_a.png | tutorial_intro_five_wounds | Historique | 3.98 | 3.23 | 30.84 | — | non |
| apk_orig2/levelup_06.png | levelup_pre_choice | Complément | 11.17 | 16.24 | 56.82 | 5.72 | non |
| apk_orig2/levelup_07.png | levelup_band | Complément | 10.19 | 12.65 | 58.23 | 5.34 | non |
| apk_orig2/levelup_08.png | levelup_flight | Complément | 14.13 | 17.51 | 57.78 | 5.33 | non |
| apk_orig2/levelup_09.png | levelup_arrival | Complément | 19.72 | 23.05 | 81.02 | 12.01 | non |
| apk_orig2/levelup_10.png | levelup_draculord_banner_full | Historique | 23.10 | 26.88 | 117.93 | 11.41 | non |
| apk_orig2/levelup_14.png | levelup_draculord_choice_after_banner | Historique | 21.43 | 24.90 | 117.93 | 10.99 | non |
| apk_orig2/levelup_selected.png | levelup_draculord_card_selected_continue | Historique | 21.86 | 25.62 | 117.93 | 11.20 | non |
| apk_orig2/lose_rip.png | gameover_lose_you_lose_tombstone | Historique | 5.10 | 12.23 | 19.27 | 2.82 | non |
| apk_orig2/menu2.png | menu_main_single_multiplayer_options_store | Historique | 1.20 | 1.16 | 12.06 | — | non |
| apk_orig2/mp1.png | online_menu_worldwide_with_friends_change_user | Historique | 0.79 | 0.71 | 12.05 | — | non |
| apk_orig2/mp_back.png | online_with_friends_new_game_room_code | Historique | 0.37 | 0.41 | 6.37 | — | non |
| apk_orig2/mp_friends.png | online_with_friends_new_game_room_code | Historique | 0.37 | 0.41 | 6.37 | — | non |
| apk_orig2/mp_newgame.png | online_expansions_free | Remplacement | — | — | — | — | — |
| apk_orig2/mp_ok.png | online_waiting_room_host_alone_start_with_bots | Historique | 2.71 | 2.95 | 53.15 | — | non |
| apk_orig2/mp_roomcode.png | online_with_friends_room_code_entry_empty | Historique | 0.60 | 0.63 | 6.96 | — | non |
| apk_orig2/pause.png | menu_paused_resume_card_gallery_settings_quit_game | Historique | 11.22 | 27.39 | 35.71 | 3.40 | non |
| apk_orig2/quit1.png | quit_enter | Complément | 22.35 | 34.43 | 103.30 | — | non |
| apk_orig2/quit2.png | quit2 | Historique | 11.19 | 26.07 | 35.71 | 4.45 | non |
| apk_orig2/quit3.png | title_screen_after_gameover_ok_returns_here_no_score_panel | Historique | 0.23 | 0.43 | 5.63 | — | non |
| apk_orig2/tut_100.png | tutorial_room_description | Historique | 4.96 | 7.20 | 32.87 | — | non |
| apk_orig2/tut_101.png | gap_adv23_detail | Complément | 12.59 | 19.80 | 55.18 | 5.14 | non |
| apk_orig2/tut_102.png | gap_adv23_detail | Complément | 12.55 | 19.81 | 55.18 | 5.14 | non |
| apk_orig2/tut_103.png | tutorial_soul_closer | Historique | 5.30 | 5.07 | 32.81 | — | non |
| apk_orig2/tut_104.png | tutorial_soul_closer | Historique | 2.41 | 3.36 | 25.73 | — | non |
| apk_orig2/tut_105.png | tutorial_soul_closer | Historique | 2.11 | 3.11 | 14.50 | — | non |
| apk_orig2/tut_106.png | tutorial_soul_closer | Historique | 2.33 | 3.28 | 22.57 | — | non |
| apk_orig2/tut_107.png | tutorial_soul_closer | Historique | 2.10 | 3.08 | 13.93 | — | non |
| apk_orig2/tut_108.png | tutorial_soul_closer | Historique | 2.26 | 3.24 | 19.93 | — | non |
| apk_orig2/tut_109.png | tutorial_soul_closer | Historique | 2.37 | 3.31 | 23.76 | — | non |
| apk_orig2/tut_11.png | tutorial_intro_king_croak | Historique | 3.52 | 2.81 | 26.94 | — | non |
| apk_orig2/tut_110.png | tutorial_drag_spell_to_hero | Historique | 3.42 | 4.35 | 34.43 | — | non |
| apk_orig2/tut_111.png | tutorial_drag_spell_to_hero | Historique | 3.47 | 4.48 | 34.43 | — | non |
| apk_orig2/tut_112.png | tutorial_drag_spell_to_hero | Historique | 3.49 | 4.49 | 34.43 | — | non |
| apk_orig2/tut_113.png | tutorial_drag_spell_to_hero | Historique | 3.47 | 4.47 | 34.43 | — | non |
| apk_orig2/tut_114.png | tutorial_drag_spell_to_hero | Historique | 3.49 | 4.50 | 34.43 | — | non |
| apk_orig2/tut_115.png | tutorial_drag_spell_to_hero | Historique | 3.49 | 4.49 | 34.43 | — | non |
| apk_orig2/tut_116.png | gap_adv27 | Complément | 22.84 | 37.75 | 63.19 | 18.91 | non |
| apk_orig2/tut_117.png | tutorial_spell_on_stack | Historique | 3.84 | 4.79 | 40.79 | — | non |
| apk_orig2/tut_118.png | tutorial_spell_on_stack | Historique | 3.65 | 4.62 | 32.71 | — | non |
| apk_orig2/tut_119.png | tutorial_spell_on_stack | Historique | 3.84 | 4.79 | 40.83 | — | non |
| apk_orig2/tut_12.png | tutorial_intro_arcadia | Historique | 3.43 | 2.88 | 41.30 | — | non |
| apk_orig2/tut_120.png | tutorial_spell_on_stack | Historique | 3.71 | 4.67 | 32.71 | — | non |
| apk_orig2/tut_121.png | tutorial_spell_on_stack | Historique | 3.84 | 4.80 | 40.75 | — | non |
| apk_orig2/tut_122.png | gap_adv28 | Complément | 3.59 | 5.55 | 26.18 | 3.81 | non |
| apk_orig2/tut_123.png | tutorial_spell_effect | Historique | 2.44 | 3.03 | 21.42 | — | non |
| apk_orig2/tut_124.png | gap_adv29 | Complément | 4.07 | 6.09 | 44.33 | 3.19 | non |
| apk_orig2/tut_125.png | gap_adv29 | Complément | 4.03 | 6.11 | 38.04 | 3.19 | non |
| apk_orig2/tut_126.png | tutorial_ai_wound | Historique | 2.43 | 2.83 | 18.99 | — | non |
| apk_orig2/tut_127.png | tut_draw_end | Complément | 4.57 | 7.18 | 30.03 | — | non |
| apk_orig2/tut_128.png | gap_adv25 | Complément | 9.36 | 10.70 | 116.84 | 8.55 | non |
| apk_orig2/tut_129.png | gap_adv25 | Complément | 9.37 | 10.71 | 116.84 | 8.57 | non |
| apk_orig2/tut_13.png | tutorial_intro_king_croak | Historique | 3.48 | 2.79 | 27.06 | — | non |
| apk_orig2/tut_14.png | tutorial_intro_king_croak | Historique | 3.73 | 2.87 | 40.03 | — | non |
| apk_orig2/tut_15.png | tutorial_boss_reveal | Historique | 7.25 | 10.03 | 72.76 | — | non |
| apk_orig2/tut_16.png | tutorial_boss_reveal | Historique | 2.40 | 3.49 | 17.32 | — | non |
| apk_orig2/tut_17.png | tutorial_intro_king_croak | Historique | 3.56 | 2.89 | 27.02 | — | non |
| apk_orig2/tut_18.png | tutorial_intro_ten_souls | Historique | 5.19 | 5.26 | 58.95 | — | non |
| apk_orig2/tut_19.png | tutorial_intro_king_croak | Historique | 4.25 | 3.62 | 31.91 | — | non |
| apk_orig2/tut_20.png | tutorial_intro_five_wounds | Historique | 5.38 | 5.18 | 58.95 | — | non |
| apk_orig2/tut_21.png | tutorial_discard_two_cards | Historique | 3.73 | 3.63 | 46.29 | — | non |
| apk_orig2/tut_22.png | tutorial_discard_two_cards | Historique | 3.54 | 3.71 | 37.03 | — | non |
| apk_orig2/tut_23.png | tutorial_discard_first_pick | Historique | 5.79 | 8.42 | 43.52 | — | non |
| apk_orig2/tut_24.png | tutorial_discard_first_pick | Historique | 5.13 | 7.16 | 26.29 | — | non |
| apk_orig2/tut_25.png | tutorial_discard_first_pick | Historique | 5.64 | 8.31 | 43.53 | — | non |
| apk_orig2/tut_26.png | tutorial_discard_continue | Historique | 5.01 | 7.16 | 18.33 | — | non |
| apk_orig2/tut_27.png | tutorial_build_first_room_b | Historique | 3.38 | 4.71 | 23.34 | — | non |
| apk_orig2/tut_28.png | tutorial_build_first_room_b | Historique | 3.25 | 4.69 | 22.69 | — | non |
| apk_orig2/tut_29.png | tutorial_build_first_room_b | Historique | 3.28 | 4.79 | 22.69 | — | non |
| apk_orig2/tut_30.png | gap_build1 | Complément | 2.74 | 4.51 | 15.49 | 3.32 | non |
| apk_orig2/tut_31.png | gap_build1 | Complément | 2.75 | 4.53 | 15.49 | 3.37 | non |
| apk_orig2/tut_32.png | gap_build1 | Complément | 2.78 | 4.60 | 15.49 | 3.57 | non |
| apk_orig2/tut_33.png | gap_build1 | Complément | 2.75 | 4.51 | 15.49 | 3.36 | non |
| apk_orig2/tut_34_drag.png | tut_after_discard | Complément | 8.87 | 10.51 | 53.79 | — | non |
| apk_orig2/tut_35.png | tutorial_build_first_room | Historique | 3.84 | 5.05 | 21.01 | — | non |
| apk_orig2/tut_36_drag.png | tutorial_build_first_room | Historique | 3.84 | 5.05 | 21.01 | — | non |
| apk_orig2/tut_37.png | tutorial_build_first_room | Historique | 3.83 | 5.04 | 21.11 | — | non |
| apk_orig2/tut_38.png | gap_build1 | Complément | 3.22 | 5.26 | 18.16 | 3.32 | non |
| apk_orig2/tut_39_drag.png | tut_hover_first | Complément | 3.20 | 5.08 | 16.36 | — | non |
| apk_orig2/tut_40.png | tutorial_build_first_room | Historique | 3.85 | 5.06 | 21.01 | — | non |
| apk_orig2/tut_41_drag.png | tut_hover_first | Complément | 3.21 | 5.11 | 16.46 | — | non |
| apk_orig2/tut_42.png | tutorial_build_first_room | Historique | 3.82 | 5.03 | 21.01 | — | non |
| apk_orig2/tut_43.png | tutorial_build_first_room | Historique | 3.80 | 5.02 | 21.01 | — | non |
| apk_orig2/tut_44.png | gap_build1 | Complément | 3.19 | 5.23 | 18.09 | 3.32 | non |
| apk_orig2/tut_45.png | tutorial_done_button | Historique | 3.32 | 3.74 | 30.39 | — | non |
| apk_orig2/tut_46.png | tutorial_done_button | Historique | 3.00 | 3.61 | 38.77 | — | non |
| apk_orig2/tut_47.png | gap_done1 | Complément | 3.02 | 5.07 | 15.49 | 3.42 | non |
| apk_orig2/tut_48.png | gap_done1 | Complément | 3.04 | 5.12 | 15.49 | 3.52 | non |
| apk_orig2/tut_49.png | gap_done1 | Complément | 3.01 | 5.03 | 15.49 | 3.33 | non |
| apk_orig2/tut_50.png | tutorial_build_extra_room | Historique | 3.13 | 4.71 | 21.83 | — | non |
| apk_orig2/tut_51.png | tutorial_build_extra_room | Historique | 3.14 | 4.79 | 21.18 | — | non |
| apk_orig2/tut_52.png | tutorial_build_extra_room | Historique | 3.06 | 4.70 | 21.19 | — | non |
| apk_orig2/tut_53.png | tutorial_build_extra_room | Historique | 3.11 | 4.74 | 21.19 | — | non |
| apk_orig2/tut_54.png | tutorial_done_extra | Historique | 1.85 | 2.60 | 20.69 | — | non |
| apk_orig2/tut_55.png | gap_done2 | Complément | 2.59 | 3.94 | 25.41 | 3.31 | non |
| apk_orig2/tut_56.png | gap_done2 | Complément | 2.60 | 3.96 | 25.41 | 3.39 | non |
| apk_orig2/tut_57.png | gap_done2 | Complément | 2.63 | 4.02 | 25.41 | 3.55 | non |
| apk_orig2/tut_58.png | tut_draw_flip | Complément | 4.82 | 7.74 | 44.81 | — | non |
| apk_orig2/tut_59.png | tutorial_room_draw | Historique | 8.15 | 11.82 | 59.08 | — | non |
| apk_orig2/tut_60.png | tutorial_room_draw | Historique | 8.17 | 11.96 | 59.08 | — | non |
| apk_orig2/tut_61.png | tutorial_room_draw | Historique | 8.11 | 11.91 | 59.08 | — | non |
| apk_orig2/tut_62.png | tutorial_room_draw | Historique | 7.95 | 11.78 | 59.08 | — | non |
| apk_orig2/tut_63.png | tutorial_room_draw | Historique | 8.08 | 11.89 | 59.08 | — | non |
| apk_orig2/tut_64.png | tutorial_room_draw | Historique | 7.87 | 11.68 | 59.08 | — | non |
| apk_orig2/tut_65.png | tutorial_bait_treasures | Historique | 5.49 | 6.43 | 37.86 | — | non |
| apk_orig2/tut_66.png | tutorial_bait_treasures | Historique | 4.39 | 5.53 | 35.21 | — | non |
| apk_orig2/tut_67.png | tutorial_bait_lure | Historique | 4.95 | 5.82 | 37.86 | — | non |
| apk_orig2/tut_68.png | tutorial_bait_lure | Historique | 4.79 | 5.79 | 35.21 | — | non |
| apk_orig2/tut_69.png | tutorial_build_third_room | Historique | 3.73 | 5.44 | 22.57 | — | non |
| apk_orig2/tut_70.png | tutorial_build_third_room | Historique | 3.65 | 5.41 | 22.57 | — | non |
| apk_orig2/tut_71.png | tutorial_done_third | Historique | 2.50 | 3.95 | 21.66 | — | non |
| apk_orig2/tut_72.png | gap_done3 | Complément | 4.42 | 6.53 | 32.70 | 3.31 | non |
| apk_orig2/tut_73.png | gap_done3 | Complément | 4.44 | 6.56 | 32.70 | 3.41 | non |
| apk_orig2/tut_74.png | gap_done3 | Complément | 4.45 | 6.62 | 32.70 | 3.52 | non |
| apk_orig2/tut_75.png | gap_done3 | Complément | 6.46 | 9.75 | 43.39 | 6.27 | non |
| apk_orig2/tut_76.png | gap_adv23 | Complément | 5.15 | 7.92 | 33.90 | 6.77 | non |
| apk_orig2/tut_77.png | tutorial_adventure_hero_and_damage | Historique | 5.08 | 5.47 | 40.03 | — | non |
| apk_orig2/tut_78.png | tutorial_adventure_hero_and_damage | Historique | 5.36 | 5.79 | 40.03 | — | non |
| apk_orig2/tut_79.png | tutorial_adventure_hero_and_damage | Historique | 5.50 | 5.90 | 40.03 | — | non |
| apk_orig2/tut_80.png | tutorial_adventure_hero_and_damage | Historique | 5.63 | 5.96 | 40.03 | — | non |
| apk_orig2/tut_81.png | tutorial_adventure_hero_and_damage | Historique | 5.65 | 5.99 | 40.03 | — | non |
| apk_orig2/tut_82.png | tutorial_adventure_hero_and_damage | Historique | 5.68 | 6.03 | 40.03 | — | non |
| apk_orig2/tut_83.png | tutorial_hit_this_room | Historique | 6.22 | 6.59 | 31.23 | — | non |
| apk_orig2/tut_84.png | tutorial_hit_this_room | Historique | 3.33 | 4.74 | 29.54 | — | non |
| apk_orig2/tut_85.png | tutorial_hit_this_room | Historique | 3.19 | 4.61 | 29.54 | — | non |
| apk_orig2/tut_86.png | tutorial_hit_this_room | Historique | 3.17 | 4.59 | 29.54 | — | non |
| apk_orig2/tut_87.png | tutorial_hit_this_room | Historique | 3.19 | 4.62 | 29.54 | — | non |
| apk_orig2/tut_88.png | tutorial_hit_this_room | Historique | 3.23 | 4.64 | 29.54 | — | non |
| apk_orig2/tut_89.png | gap_adv23 | Complément | 5.10 | 7.57 | 38.22 | 3.19 | non |
| apk_orig2/tut_90.png | tutorial_hit_this_room | Historique | 3.53 | 4.92 | 29.54 | — | non |
| apk_orig2/tut_91.png | tutorial_hit_this_room | Historique | 3.48 | 4.89 | 29.54 | — | non |
| apk_orig2/tut_92.png | tutorial_hit_this_room | Historique | 3.41 | 4.83 | 29.54 | — | non |
| apk_orig2/tut_93.png | tutorial_hit_this_room | Historique | 3.33 | 4.74 | 29.54 | — | non |
| apk_orig2/tut_94.png | tutorial_hit_this_room | Historique | 3.21 | 4.63 | 29.54 | — | non |
| apk_orig2/tut_95.png | tutorial_room_description | Historique | 4.80 | 7.01 | 32.87 | — | non |
| apk_orig2/tut_96.png | tutorial_room_description | Historique | 5.35 | 7.55 | 37.93 | — | non |
| apk_orig2/tut_97.png | tutorial_room_description | Historique | 5.22 | 7.44 | 32.87 | — | non |
| apk_orig2/tut_98.png | tutorial_room_description | Historique | 5.26 | 7.46 | 34.35 | — | non |
| apk_orig2/tut_99.png | tutorial_room_description | Historique | 5.31 | 7.52 | 36.86 | — | non |
