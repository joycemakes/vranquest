// Part 6: every dialogue, cutscene and card of Adviser to the Prime Minister, in playing order, in the step language of
// vrk_scene.zs (VrkHandler plays them; VrkScripts.Get hands unknown ids to VrkP6Scripts.Get). The words are in
// language.p6. "do X" steps call VrkP6Handler.SceneEvent. dev13: the desk, the Hill and the Chamber rewritten
// (DESIGN_FINALE.md); arrival, the front desk, the mission, the bout and the roof as they were.

class VrkP6Scripts play
{
	// where each speaker's face is in each still (fractions of the picture); x < 0: not ours
	static clearscope Vector2 StillAnchor(String still, String who)
	{
		if (still == "P6CSOFF")
		{
			if (who == "TRUDEAU") return (0.80, 0.52);        // his talking head (drawn bottom right)
		}
		if (still == "P6DSKB")
		{
			if (who == "TRUDEAU") return (0.16, 0.22);
		}
		if (still == "P6CSQP" || still == "P6CSROB")
		{
			if (who == "SPEAKER") return (0.50, 0.22);
			if (who == "OPPOSITION LEADER") return (0.50, 0.35);
		}
		if (still == "P6CSAFT") { if (who == "SPEAKER") return (0.50, 0.30); }
		if (still == "P6CSBOU") { if (who == "TRUDEAU") return (0.66, 0.24); }
		if (still == "P6CSROF") { if (who == "LEXIE") return (0.30, 0.22); }
		if (still == "P6CSPMW") { if (who == "JAKE") return (0.80, 0.18); }
		if (still == "P6CSBUS") { if (who == "AUDREY") return (0.60, 0.30); }
		if (still.Left(2) == "P6" && who != "VRAN" && who.Length() > 0) return (0.5, 0.30);
		return (-1, -1);
	}

	static void Get(Name id, out Array<String> s)
	{
		s.Clear();
		if (id == 'p6_arrive')
		{
			s.Push("still P6CSARR");
			s.Push("nar P6_ARRIVE");
		}
		else if (id == 'p6_front')
		{
			s.Push("P6_FRONT_1");
			s.Push("P6_FRONT_2");
		}
		else if (id == 'p6_mission')
		{
			// CS_MISSION: the Prime Minister on the front of his desk, one loud sock showing; his portrait talks
			s.Push("still P6CSOFF");
			s.Push("P6_MISSION_1"); s.Push("P6_MISSION_2"); s.Push("P6_MISSION_3"); s.Push("P6_MISSION_4");
			s.Push("P6_MISSION_5"); s.Push("do sleeve"); s.Push("P6_MISSION_6");
		}
		// ---- the desk: the web mini-game (or nothing) between these two; p6_deskdone2 when no page ran
		else if (id == 'p6_deskintro')
		{
			s.Push("still P6DSKB");
			s.Push("P6_DESK_4");
		}
		else if (id == 'p6_deskdone0' || id == 'p6_deskdone1' || id == 'p6_deskdone2')
		{
			s.Push("still P6DSKB");
			s.Push("do pmin");
			s.Push("P6_DESK_1"); s.Push("P6_DESK_2"); s.Push("P6_DESK_3");
			if (id != 'p6_deskdone2') s.Push(id == 'p6_deskdone0' ? "P6_DESK_GOOD" : "P6_DESK_MIXED");
			s.Push("nostill");
			s.Push("card P6_CARD_WAR");
			s.Push("nar P6_WAR");
		}
		// ---- the Hill
		else if (id == 'p6_lexie')
		{
			s.Push("P6_LEXIE_1"); s.Push("P6_LEXIE_2");
		}
		// ---- the Chamber (MAP08)
		else if (id == 'p6_qp')
		{
			// CS24 (dev24): a stop-motion cutscene (cs24_motion.zs). Was: still P6CSQP, P6_SPEAKER, do speakerhide,
			// still P6CSROB, P6_OPP_ROBES, P6_ANGER, nostill, card P6_CARD_WHIP (the same lines and event, same order).
			// the chamber, sweeping in to the Speaker
			s.Push("shot C24QP"); s.Push("frames 8 C24QP"); s.Push("boil 2"); s.Push("pan 160 0.25 0.5 1.3 0.5 0.38 1.12");
			s.Push("P6_SPEAKER");
			s.Push("do speakerhide");
			// the robes: hands on the lapels; the jacket coming off; flung, the robes billow, the stone flares
			s.Push("shot C24RBA"); s.Push("frames 0 C24RBA"); s.Push("pan 34 0.5 0.45 1.0 0.47 0.32 1.18");
			s.Push("wait 30");
			s.Push("shot C24RB"); s.Push("frames 0 C24RB"); s.Push("pan 12 0.47 0.34 1.15 0.47 0.36 1.08"); s.Push("shake 6 5");
			s.Push("wait 12");
			s.Push("shot C24RBC"); s.Push("frames 6 C24RBC C24RBD"); s.Push("boil 2"); s.Push("blink 8A1010 20"); s.Push("shake 16 14");
			s.Push("pan 100 0.5 0.45 1.0 0.47 0.3 1.2");
			s.Push("P6_OPP_ROBES");
			// his face, close, while Vran answers
			s.Push("shot C24RBF1"); s.Push("frames 7 C24RBF1 C24RBF2"); s.Push("boil 2"); s.Push("pan 120 0.5 0.5 1.0 0.5 0.44 1.14");
			s.Push("P6_ANGER");
			s.Push("nostill");
			s.Push("card P6_CARD_WHIP");
		}
		else if (id == 'p6_critic') s.Push("card P6_CARD_CRITIC");
		else if (id == 'p6_house') s.Push("card P6_CARD_HOUSE");
		else if (id == 'p6_boss') s.Push("card P6_CARD_OPP");
		else if (id == 'p6_gallery') s.Push("card P6_CARD_GALLERY");
		else if (id == 'p6_clash')
		{
			// beam against beam: the level's story beam, played as the aiming mini-game (VrkMini.AimBeam)
			s.Push("flash");
			s.Push("aimbeam pm");
			s.Push("do clashdone");
		}
		else if (id == 'p6_clashauto') { s.Push("flash"); s.Push("do clashdone"); }
		else if (id == 'p6_broken')
		{
			s.Push("flash");
			s.Push("card P6_CARD_CORRECT");
		}
		else if (id == 'p6_never')
		{
			s.Push("P6_NEVER");
			s.Push("P6_THATIS");
			s.Push("do unmake");
		}
		else if (id == 'p6_after')
		{
			s.Push("card P6_CARD_CLEAR");
			// CS24 (dev24): was still P6CSAFT, P6_NOMEMBER. The wrecked chamber, smoke drifting, a slow push to the
			// chair; cut close to the Speaker under it as he speaks
			s.Push("shot C24AF1"); s.Push("frames 9 C24AF1 C24AF2"); s.Push("pan 200 0.5 0.4 1.0 0.58 0.58 1.3");
			s.Push("at t75 shot C24AFP"); s.Push("at t75 frames 8 C24AFP"); s.Push("at t75 boil 2"); s.Push("at t75 pan 120 0.5 0.5 1.0 0.48 0.52 1.1");
			s.Push("P6_NOMEMBER");
		}
		// ---- back in the office (MAP07): the usual way
		else if (id == 'p6_pursuit')
		{
			s.Push("card P6_CHASE_CASE");
			s.Push("P6_CHASE_POLICE1"); s.Push("P6_CHASE_POLICE2");
			s.Push("P6_CHASE_POLICE3"); s.Push("P6_CHASE_POLICE4");
			s.Push("P6_CHASE_POLICE5");
			s.Push("card P6_CHASE_HOWTO");
			s.Push("hallchase");
		}
		else if (id == 'p6_chasebout')
		{
			s.Push("still P6CSBOU"); s.Push("P6_CHASE_PM");
			s.Push("card P6_CHASE_COUNTER");
		}
		else if (id == 'p6_bout')
		{
			s.Push("still P6CSBOU");
			s.Push("P6_BOUT_1");
			s.Push("card P6_CARD_BOUT");
		}
        else if (id == 'p6_boutko') { s.Push("card P6_CARD_CARRY"); }
        else if (id == 'p6_windowwin')
        {
            s.Push("still PMVICTRY"); s.Push("wait 210"); s.Push("card P6_CARD_BOUTWIN");
            s.Push("card P6_CREDITS1"); s.Push("card P6_CREDITS2"); s.Push("card P6_CREDITS3"); s.Push("card P6_CREDITS4");
            s.Push("finalquote P6_CREDITS5"); s.Push("blackout 88");
        }
		// ---- the roof: the last choice
		else if (id == 'p6_roof')
		{
			s.Push("still P6CSROF");
			s.Push("card P6_CARD_ROOF");
			s.Push("still P6CSROF");
			s.Push("P6_SCARED");
			s.Push("SHALOM_5"); VrkDiary.Shalom(5);    // DIARY (dev20 B2, wired by dev25)                  // dev22 (DESIGN_SHALOM.md): before the last choice
		}
		else if (id == 'p6_take')
		{
			// CS31 (dev31): in stop motion (cs24_motion.zs). Was: do ripple, wait 50, still P6CSPMW, do purity, wait 60,
			// card P6_CARD_RENT, still P6CSPMW, P6_TAKE_JAKE, nar P6_PMWRIGHT. Same events, card, line and narration;
			// the ripple now plays over the office (CS_PMW_RIPPLE) and the empty caucus holds 40 tics at the end.
			// the ripple through the office: the window and panels bend (a pale blink as it fires)
			s.Push("shot C31PR1"); s.Push("frames 0 C31PR1"); s.Push("boil 2"); s.Push("pan 50 0.5 0.5 1.04 0.5 0.5 1.0"); s.Push("blink D8E8FF 5");
			s.Push("do ripple"); s.Push("wait 50");
			// the office, wide: snow at the windows, a slow push in
			s.Push("shot C31PW1"); s.Push("frames 8 C31PW1 C31PW2"); s.Push("boil 2"); s.Push("pan 100 0.5 0.5 1.0 0.48 0.45 1.08");
			s.Push("do purity"); s.Push("wait 60");
			s.Push("card P6_CARD_RENT");
			// the socks on the desk, wiggling, while Jake says it
			s.Push("shot C31PS1"); s.Push("frames 7 C31PS1 C31PS2"); s.Push("boil 2"); s.Push("pan 90 0.5 0.5 1.0 0.52 0.5 1.1");
			s.Push("P6_TAKE_JAKE");
			// push in on his face; cut to the old coffee ring on the desk on "ring"; the empty chairs on "caucus"
			// Prime(0) Minister(1) Wright.(2) It(3) had(4) a(5) ring.(6) It(7) also(8) had(9) a(10) caucus.(11)
			s.Push("shot C31PF1"); s.Push("frames 0 C31PF1"); s.Push("boil 2"); s.Push("pan 60 0.5 0.5 1.0 0.5 0.45 1.12");
			s.Push("keys WRIGHT RING CAUCUS");
			s.Push("at w2 shake 6 4");
			s.Push("at w6 shot C31PG1"); s.Push("at w6 frames 0 C31PG1"); s.Push("at w6 pan 30 0.5 0.5 1.0 0.48 0.55 1.08"); s.Push("at w6 keys WRIGHT RING CAUCUS");
			s.Push("at w6 blink FFE8A0 6");
			s.Push("at w11 shot C31PC1"); s.Push("at w11 frames 12 C31PC1 C31PC2"); s.Push("at w11 boil 2"); s.Push("at w11 shake 6 5");
			s.Push("at w11 keys WRIGHT RING CAUCUS"); s.Push("at w11 pan 60 0.5 0.5 1.0 0.5 0.5 1.06");
			s.Push("nar P6_PMWRIGHT");
			s.Push("wait 40");
		}
		else if (id == 'p6_leave')
		{
			s.Push("P6_LEAVE_1");
			s.Push("still P6CSHOM");
			s.Push("wait 70");
			s.Push("still P6CSBUS");
		}
		else if (id == 'p6_bye')
		{
			s.Push("still P6CSBUS");
			s.Push("P6_AUDREY_BYE");
		}
		else if (id == 'p6_last')
		{
			s.Push("nostill");
			s.Push("nar P6_LAST");
			s.Push("P6_THANKS");
			s.Push("card P6_CREDITS1"); s.Push("card P6_CREDITS2"); s.Push("card P6_CREDITS3"); s.Push("card P6_CREDITS4");
			s.Push("finalquote P6_CREDITS5"); s.Push("blackout 88");
		}
	}
}
