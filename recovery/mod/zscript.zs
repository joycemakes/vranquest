version "4.14"

#include "zscript/vrk_player.zs"
#include "zscript/vrk_weapons.zs"
#include "zscript/vrk_items.zs"
#include "zscript/vrk_crowd.zs"
#include "zscript/vrk_audrey.zs"
#include "zscript/vrk_people.zs"
#include "zscript/vrk_scene.zs"
#include "zscript/vrk_handler.zs"
#include "zscript/vrk_watch.zs"
#include "zscript/vrk_arsenal.zs"     // DP: the Doom pass (dev12): guns, blades, ammunition, enemy fire
#include "zscript/vrk_spells.zs"      // DP: magic: Focus, the seven spells, ranks
#include "zscript/vrk_horde.zs"       // DP: arenas (VrkHorde) and the stand-in armed enemies
#include "zscript/vrk_dp.zs"          // DP: the handler, the status-bar part, the Chapters kit, tests
#include "zscript/vrk_basement.zs"    // DP: the Basement (MAP12), Jake's drill, the test arena (DPARENA)
#include "zscript/vrk_b7.zs"          // B7: the school in the story, the crowd pass's enemies (live builder 7)
#include "zscript/vrk_statusbar.zs"
#include "zscript/vrk_menu.zs"
#include "zscript/vrk_mini.zs"
#include "zscript/vrk_world.zs"
#include "zscript/vrk_ext.zs"
#include "zscript/vrk_home.zs"
#include "zscript/vrk_home_actors.zs"
#include "zscript/vrk_home_scenes.zs"
#include "zscript/vrk_arcade.zs"
#include "zscript/po_actors.zs"
#include "zscript/po_chapter.zs"
#include "zscript/po_scenes.zs"
#include "zscript/p4_actors.zs"
#include "zscript/p4_weapons.zs"
#include "zscript/p4_handler.zs"
#include "zscript/p5_actors.zs"
#include "zscript/p5_wizard.zs"
#include "zscript/p5_mini.zs"
#include "zscript/p5_scenes.zs"
#include "zscript/p5_handler.zs"
#include "zscript/pq_actors.zs"       // PQ: Part Five remade, Quebec (dev14)
#include "zscript/pq_bosses.zs"
#include "zscript/pq_handler.zs"
#include "zscript/p6_main.zs"
#include "zscript/pj_actors.zs"
#include "zscript/pj_jake.zs"
#include "zscript/pj_chapter.zs"
#include "zscript/p3_actors.zs"
#include "zscript/p3_creatures.zs"
#include "zscript/p3_wild.zs"
#include "zscript/p3_chapter.zs"
#include "zscript/p3_duel.zs"
#include "zscript/oa_companions.zs"
#include "zscript/oa_actors.zs"
#include "zscript/oa_handler.zs"
#include "zscript/oa_level.zs"
#include "zscript/oa_quizdata.zs"
#include "zscript/oa_quiz.zs"
#include "zscript/oa_mission.zs"
#include "zscript/oa_arms.zs"
#include "zscript/oa_guide.zs"
#include "zscript/vrk_b9.zs"
#include "zscript/d23_ui.zs"              // dev23: the drawn UI pictures (VrkUiPic)
#include "zscript/ktv_tv.zs"              // KTV: Kevin TV (dev18)
#include "zscript/vrk_hud.zs"         // HUD (dev19): one arsenal, the weapon ring, the new bar, the boss bar
#include "zscript/vrk_brochure.zs"    // HUD (dev19): the Arsenal brochure (key I)
#include "zscript/d21_house.zs"      // dev21: one house (MAP02, MAP04), the hint arrows, the Gathering's gore and police

#include "zscript/vrk_b22.zs"   // dev22: automatic travel map, hint arrows, Spark Fist arc, handwritten cards, Shalom 3 and 5
#include "zscript/d17_pipes.zs"    // dev17: boiling-water pipes along corridor walls
#include "zscript/cs24_motion.zs"   // CS24 (dev24): stop-motion cutscene shots
#include "zscript/cs31_shots.zs"
#include "zscript/vrk_diary.zs"       // DIARY (dev20): the diary and sticker book, the purity and sweat gauges, the craving
#include "zscript/vrk_barks.zs"     // dev25: the 132 combat barks (voice\BARKS_TO_APPROVE.md, approved and recorded)
#include "zscript/vrk_flavour.zs"   // dev25: FLAVOUR, things to press E on
#include "zscript/d34_test.zs"      // dev34: test driver for the drawn props and the late-night TV (idle unless d34_test)
#include "zscript/d33_notices.zs"
#include "zscript/vrk_disarm.zs"     // dev32: bosses who knock the weapon out of his hands
#include "zscript/t6_foes.zs"
#include "zscript/t6_bosses.zs"
#include "zscript/t6_tower.zs"
#include "zscript/hot_allies.zs"      // dev28: the VranChat hotline: the callers on the field
#include "zscript/hot_hotline.zs"     // dev28: the hotline: G, the line-up, Audrey's check-in, the HUD
#include "zscript/hot_page.zs"        // dev28: the brochure's ALLIES tab
#include "zscript/vrk_tally.zs"

#include "zscript/vrk_telekinesis.zs"

#include "zscript/vrk_rare.zs"
#include "zscript/vrk_idle.zs"
#include "zscript/vrk_tk_test.zs"

#include "zscript/vrk_enemy_supply.zs"

#include "zscript/vrk_enemy_tactics.zs"

#include "zscript/vrk_finishers.zs"
#include "zscript/vrk_achievements.zs"

#include "zscript/vrk_vents.zs"

#include "zscript/vrk_utility_items.zs"

#include "zscript/vrk_talk.zs"

#include "zscript/vrk_tk_aerial.zs"

#include "zscript/vrk_jake_phone.zs"

#include "zscript/vrk_atmosphere.zs"
#include "zscript/vrk_ski_resilience.zs"
#include "zscript/vrk_parliament_fire.zs"
#include "zscript/vrk_secret_rewards.zs"
