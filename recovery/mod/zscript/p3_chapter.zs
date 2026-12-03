// Part 3: Undisclosed Location: Scandinavia (MAP03), the Jake level (DESIGN_PARTS.md, "Part 3 in full").
// Vran arrives an ordinary man and leaves the junior wizard. Jake trains his body and does not believe in the rest;
// the forest does the rest. The place is a wide open tundra forest with the red cabin in the middle of it.
//
// VrkP3Chapter is the chapter for MAP03 (VrkExt creates it: one line there, marked P3). It extends VrkPJChapter, which
// holds what this level shares with the Punany Trials: Jake himself, his lines, the bears, the staff and the beam.
// The scenes are in VrkP3Scripts below; the words are in language.p3 (this level's) and language.pj (Jake's, shared).
//
// Test harness: +set vrk_scene 1301..1330 (see RunTest), vrk_step, vrk_pick, vrk_autoadv; +set pj_bot 1 plays
// scripted (runs the course, turns every lunge, presses on every flash).

class VrkP3Chapter : VrkPJChapter
{
	const P3_OUT_TAG = 300;        // every outdoor sector: night and morning change their light

	// VrkSpot args[0] on this map (tools/build_map_scandi.py checks the first and last)
	const SP_JAKE = 301;
	const SP_COURSE0 = 302;        // 302..305: where a fall puts him back (start, after the stumps, the log, the gorge)
	const SP_LANE0 = 306;
	const SP_LANE1 = 307;
	const SP_RING = 308;
	const SP_DOOR_OUT = 309;
	const SP_DOOR_IN = 310;
	const SP_BLOCK = 311;
	const SP_IN_JAKE = 312;
	const SP_IN_VRAN = 313;
	const SP_DEMON = 314;
	const SP_HIDE = 315;
	const SP_MORN_VRAN = 316;
	const SP_MORN_JAKE = 317;
	const SP_BEAR = 318;
	const SP_WOLV = 319;
	const SP_LEAVE = 320;
	const SP_DOME = 321;
	const SP_TOP = 322;
	const SP_START = 323;
	const SP_LOGPILE = 324;
	const SP_WOODS = 325;

	// the course, as tools/build_map_scandi.py lays it out (he runs it east to west)
	const BAND_Y0 = 512;
	const BAND_Y1 = 768;
	const X_START = 2368;          // east of this: the start
	const X_L1 = 1840;             // the bank after the stumps (1792..1840)
	const X_LOG1 = 1792;           // the log (1472..1792)
	const X_LOG0 = 1472;
	const X_GORGE1 = 1216;         // the gorge (1024..1216: a running jump)
	const X_GORGE0 = 1024;
	const X_NET = 960;             // the net (832..960), the top (640..832)
	const X_TOP = 832;

	// the beats, in order
	const S_CARD = 0;
	const S_ARRIVE = 1;
	const S_WALK = 2;
	const S_COURSE = 3;
	const S_RING = 4;
	const S_SPAR = 5;
	const S_DINNER = 6;
	const S_BURRITO = 7;
	const S_FIRE = 8;
	const S_NIGHT = 9;
	const S_DEMON = 10;
	const S_MORNING = 11;
	const S_BEARS = 12;
	const S_WOLV = 13;
	const S_DOME = 14;
	const S_BYE = 15;
	const S_END = 16;

	const HOLD_FULL = 70;          // two seconds of thinking about a burrito (it runs by itself once E is pressed)

	int stage;
	int testScene;
	VrkP3Board board;
	VrkP3Demon demon;
	Array<VrkPJBear> bears;
	VrkP3Wolverine wolverine;
	VrkP3Manifest manifest;
	Actor beacon;

	// the walk out to the course
	int walkSaid, walkWait;
	bool seenCabin;
	// the course
	int courseSeg;                 // 0 start, 1 over the stumps, 2 over the log, 3 over the gorge
	int stumpsOn;                  // stumps stood on since the start
	bool onStumpNow;
	bool didStumps, didLog, didGorge;
	bool overGorge;
	int fallTics;
	bool tipSaid;
	int skipWait;
	Vector3 safeNew, safeOld;      // where he last stood on good ground (a fall anywhere puts him back)
	int safeTics;
	// sparring
	int counterHint;
	int missesInRow;
	bool logThrown;
	// burrito
	int holdTics;
	int burritoDone;               // tics since the burrito appeared (0 not yet)
	bool craving;
	int fedTics;
	bool forceHold;                // test harness: hold E for him
	int holdPrompt;
	int doorPrompt;                // 0 none, 1 go in, 2 go out
	// the Punany Programme: Jake's pep talk outside the cabin, then his three steps one at a time
	const P_TALK = -1;             // he is talking (a scene is on, or about to be)
	const P_BREATHE = 1;
	const P_STAND = 2;
	const P_HIT = 3;
	const P_ICE = 4;               // Jake teaches the Ice Bolt: freeze the snowman, then break it
	const P_ARENA = 5;             // the pack at the cabin
	const BREATH_DRILL = 70;       // the first exercise is done after two seconds of breathing, all told
	const BREATH_EVERY = 7;        // breathing, a point of health comes back every seventh tic (five a second)
	int prog;                      // 0 not on, else P_*
	int progWait;
	bool progFaced;                // he is looking at Jake (for the cue)
	bool standMissed;
	int breathTics;                // all the breathing he has done (tics)
	int breathHurt;                // a blow stops his breathing for a second
	bool breathing;                // he is breathing now
	bool forceBreath;              // test harness: hold E for him
	int prevPunches;
	// the Doom pass: the Ice Bolt lesson, the two fights against a crowd, the wood shed
	VrkP3IceDummy dummy;
	VrkP3Pack pack;
	int arena;                     // 0 none, 1 the pack at the cabin (night), 2 the hunters (morning)
	int arenaWait;
	bool bigJoined;
	bool beamGood;                 // the Aim the beam on the demon went well: the hunters' first wave stands dazed
	int packSaid;
	bool shedSeen;
	bool wildOff;                  // the Duel: nothing comes out of the wild from the waves to the end (Bigfoot one-shots)
	// playtest five: the run tip, the burrito from anywhere in the room, and never being stuck
	int runTip;
	bool burThinking;
	int guideWas, guideTics, guideSay, guideUp;
	Vector3 guideAt;
	String guideText;
	Actor arrow;
	int failKey, fails;
	int helpN;
	int arenaHp;
	int shedHint;
	Array<Actor> wildOnes;
	// the demon
	int angerHint;
	int demonDeaths;
	bool demonFaced;
	int prevAttack, prevUse;
	// morning, bears, the wolverine
	int bearsSat;
	bool bearTopDone;
	int wolvTics;
	int beamHint;
	int domeWait, notRealWait, byeWait, domeHint;
	bool night;
	int fadeTics;
	Array<int> baseLight;
	// the wild
	int wildWait, wildLevel, wildWarned;
	bool bigfootSeen;
	VrkP3Bigfoot bigfoot;
	// test harness
	int botWp;

	// =================================================================================================== start
	override void Start(bool restored)
	{
		FindJake();
		board = VrkP3Board(h.FindClass("VrkP3Board"));
		if (restored) return;
		h.stage = 99;                                  // none of episode one's beats
		testScene = CVar.FindCVar("vrk_scene").GetInt();
		h.testScene = testScene;
		cueLevel = 2;
		let p = h.Hero();
		if (p != null) { safeNew = p.pos; safeOld = p.pos; }
		bigfoot = VrkP3Bigfoot(Actor.Spawn("VrkP3Bigfoot", (3600, 2600, 0)));
		if (bigfoot != null) bigfoot.SetZ(bigfoot.floorz);
		SpawnShed();
		if (testScene > 0) { Console.PrintfEx(PRINT_NONOTIFY, "P3DBG test scene %d", testScene); return; }
		SetStage(S_CARD);
		h.StartScene('p3_card');
	}

	// The wood shed, east of the cabin's front yard: Jake's chainsaw and its fuel, and a spare shotgun with shells for
	// anyone who has come here without one (DESIGN_COMBAT.md). Put down by the level, not the map, so both maps have it.
	void SpawnShed()
	{
		Vector2 at = (500, -330);
		let sh = Actor.Spawn("VrkP3Shed", (at.x, at.y, FloorAt(at)));
		static const String what[] = { "VrkChainsaw", "VrkFuel", "VrkFuel", "VrkShotgun", "VrkShells", "VrkShells", "VrkShells" };
		for (int i = 0; i < 7; i++)
		{
			Vector2 q = at + (-48 + i * 16, -66 - (i % 2) * 14);       // close together in front of it: one walk past takes the lot
			Class<Actor> cls = what[i];
			if (cls != null) Actor.Spawn(cls, (q.x, q.y, FloorAt(q)));
		}
	}

	void SetStage(int s)
	{
		stage = s;
		Console.PrintfEx(PRINT_NONOTIFY, "P3DBG stage %d", s);
	}

	Vector3 SpotPos(int kind, int nth = 0)
	{
		Actor s = h.FindSpot(kind, nth);
		return s != null ? s.pos : (0, 0, 0);
	}
	Vector2 SpotXY(int kind, int nth = 0) { Vector3 v = SpotPos(kind, nth); return v.xy; }

	Actor Nearest(Class<Actor> cls, Vector2 at)
	{
		let it = ThinkerIterator.Create(cls);
		Actor a, best = null;
		double bd = 1e9;
		while ((a = Actor(it.Next())) != null)
		{
			double d = (a.pos.xy - at).Length();
			if (d < bd) { bd = d; best = a; }
		}
		return best;
	}

	// =================================================================================================== talking
	override Actor Speaker(String who)
	{
		if (who == "JAKE") return jake;
		if (who == "DEMON") return demon;
		return null;
	}

	override Actor Talkable(PlayerPawn p)
	{
		if (onTop != null || prog != 0) return null;
		Array<Actor> c;
		if (jake != null && (jake.mode == VrkPJJake.M_IDLE || jake.mode == VrkPJJake.M_SIT || jake.mode == VrkPJJake.M_FOLLOW)
			&& stage != S_BURRITO) c.Push(jake);                       // (at the burrito E is for thinking, anywhere in the room)
		if (demon != null && (demon.phase == VrkP3Demon.D_SAD || demon.phase == VrkP3Demon.D_SHAME)) c.Push(demon);
		Actor best = null;
		double bd = 130;
		for (int i = 0; i < c.Size(); i++)
		{
			Actor a = c[i];
			double d = p.Distance2D(a) - a.radius;
			if (d > bd || abs(Actor.DeltaAngle(p.angle, p.AngleTo(a))) > 45 || !p.CheckSight(a)) continue;
			best = a; bd = d;
		}
		return best;
	}

	override bool TalkTo(Actor who)
	{
		if (who == null || h.scActive || h.koKind != 0) return false;
		if (who is "VrkPJJake")
		{
			if (stage == S_ARRIVE) { h.StartScene('p3_meet'); return true; }
			if (stage == S_MORNING && arena == 0) { h.StartScene('p3_morning'); return true; }
			// Any other time he says where the next thing is, and will take him there if asked (playtest five: "you
			// should always be able to go back to the cabin and speak to Jake and Jake will ... push you along").
			helpN = HelpLine();
			if (helpN > 0) { h.StartScene("p3_help" .. helpN); return true; }
			SayNow(PickKey("P3_JAKE_L"), who);                              // nothing to push him to: one of his own loose lines
			return true;
		}
		if (who is "VrkP3Demon")
		{
			let d = VrkP3Demon(who);
			if (d.phase == VrkP3Demon.D_SAD) { h.StartScene('p3_sad'); return true; }
			if (d.phase == VrkP3Demon.D_SHAME) { h.StartScene('p3_shame'); return true; }
		}
		return false;
	}

	override String Prompt(Actor a) const
	{
		if (a is "VrkP3Demon") return StringTable.Localize(VrkP3Demon(a).phase == VrkP3Demon.D_SHAME ? "$P3_PROMPT_SHAME" : "$P3_PROMPT_SIT");
		return "";
	}

	override String Objective() const
	{
		switch (stage)
		{
		case S_ARRIVE: return StringTable.Localize("$P3_OBJ_MEET");
		case S_WALK: return StringTable.Localize("$P3_OBJ_WALK");
		case S_COURSE:
			if (skipWait > 0) return StringTable.Localize("$P3_OBJ_COURSEALL");
			return StringTable.Localize("$P3_OBJ_COURSE");
		case S_RING: return StringTable.Localize("$P3_OBJ_RING");
		case S_SPAR: return StringTable.Localize("$P3_OBJ_SPAR");
		case S_DINNER: return StringTable.Localize("$P3_OBJ_DINNER");
		case S_BURRITO: return burritoDone ? "" : StringTable.Localize("$P3_OBJ_BURRITO");
		case S_NIGHT:
			if (prog == P_ARENA && pack != null) return String.Format(StringTable.Localize("$P3_OBJ_PACK"), pack.Left());
			return StringTable.Localize(prog != 0 ? "$P3_OBJ_PROG" : "$P3_OBJ_DEMONS");
		case S_DEMON:
			// what the fight is asking for, always on screen
			if (demon != null && demon.phase == VrkP3Demon.D_ANGER) return StringTable.Localize("$P3_OBJ_DEM_ANGER");
			if (demon != null && demon.phase == VrkP3Demon.D_SAD) return StringTable.Localize("$P3_OBJ_DEM_SAD");
			if (demon != null && demon.phase == VrkP3Demon.D_SHAME) return StringTable.Localize("$P3_OBJ_DEM_SHAME");
			return StringTable.Localize("$P3_OBJ_DEMONS");
		case S_MORNING:
			if (arena == 2 && pack != null) return String.Format(StringTable.Localize("$P3_OBJ_HUNTERS"), pack.Left());
			return StringTable.Localize("$P3_OBJ_MORNING");
		case S_BEARS: return String.Format(StringTable.Localize("$P3_OBJ_BEARS"), 3 - bearsSat);
		case S_DOME: return StringTable.Localize("$P3_OBJ_DOME");
		}
		return "";
	}

	override String RoomName(Vector2 at) const
	{
		if (at.y < -3200) return "Inside the cabin";
		if (at.x < -1920 && at.x > -3328 && at.y > 128 && at.y < 1536) return "The old pines";
		if (at.y > BAND_Y0 - 64 && at.y < 940 && at.x > 448 && at.x < 2560) return "Jake's course";
		if (abs(at.x) < 460 && at.y > 230 && at.y < 1050) return "The snow ring";
		if (abs(at.x) < 520 && at.y > -520 && at.y < 130) return "The cabin";
		return "The tundra";
	}

	// =================================================================================================== scenes
	override bool SceneEvent(String ev)
	{
		let p = h.Hero();
		if (ev == "lookboard")
		{
			if (p != null && board != null) { p.angle = p.AngleTo(board); p.pitch = -4; p.ClearInterpolation(); }
			return true;
		}
		if (ev == "craving") { craving = true; return true; }
		if (ev == "demonanswer")
		{
			if (ext.Choice("demon") == 1)
			{
				// the good answer costs effort (a stand-in for the purity gauge: ten health, never below twenty)
				if (p != null && p.health > 20) p.A_SetHealth(max(20, p.health - 10));
				Actor tree = Nearest("VrkP3BigPine", SpotXY(SP_HIDE));
				if (demon != null) demon.GoHide(tree);
				// something pale over the tree it has gone behind, so it can be found
				if (tree != null && beacon == null) beacon = Actor.Spawn("VrkP3Beacon", tree.pos + (0, 0, 96));
			}
			else if (demon != null) demon.BackToAnger();
			Console.PrintfEx(PRINT_NONOTIFY, "P3DBG answer %s", ext.Choice("demon") == 1 ? "good" : "pat");
			return true;
		}
		if (ev == "demonstars")
		{
			if (demon != null) demon.Done();
			if (beacon != null) { beacon.Destroy(); beacon = null; }
			return true;
		}
		if (ev == "cloak") { MakeWizard(); return true; }
		if (ev == "helpanswer")
		{
			if (ext.Choice("help") == 1) OpenWay(p, true);
			return true;
		}
		if (ev == "demonbeam")
		{
			// the demon's last moment was the level's story beam (Aim the beam): 2 good, 1 fair, 0 miss
			beamGood = ext.Choice("aim") >= 2;
			Console.PrintfEx(PRINT_NONOTIFY, "P3DBG Aim the beam on the demon: %d (%s)", ext.Choice("aim"), beamGood ? "good: the hunters' first wave will stand dazed" : "no bonus");
			return true;
		}
		if (ev == "done")
		{
			SetStage(S_END);
			let dc = CVar.FindCVar("vrk_done");
			if (dc != null && dc.GetString().IndexOf(level.MapName) < 0) dc.SetString(dc.GetString() .. level.MapName .. ",");
			if (VrkDiary.RunDeaths() < 3) VrkDiary.Award("MAP03", "alive");      // DIARY (dev20)
			if (ext.world != null) { ext.world.Open("VALLEY"); ext.world.Open("MOUNTAINS"); }
			LeaveAsWizard();
			Console.PrintfEx(PRINT_NONOTIFY, "P3DBG END OF PART 3");
			return true;
		}
		return false;
	}

	override void SceneEnded(Name id)
	{
		let p = h.Hero();
		if (id == 'p3_card')
		{
			SetStage(S_ARRIVE);
			h.SaveCheckpoint();
		}
		else if (id == 'p3_meet')
		{
			// he walks Vran out to the course
			SetStage(S_WALK);
			walkSaid = 0; walkWait = 35 * 3;
			if (jake != null)
			{
				// round the east end of the cabin, past the ring, and out along his lane (never straight: the pond)
				jake.Lead(SpotXY(SP_LANE0), 270);
				jake.Via((340, -190)); jake.Via((500, 300)); jake.Via(SpotXY(SP_LANE1));
			}
			h.SaveCheckpoint();
		}
		else if (id == 'p3_course')
		{
			SetStage(S_COURSE);
			ResetCourse();
			if (jake != null) jake.Pace(SpotXY(SP_LANE0), SpotXY(SP_LANE1));
			h.SaveCheckpoint();
		}
		else if (id == 'p3_spar')
		{
			SetStage(S_SPAR);
			StartSpar();
			counterHint = 35 * 30;
			h.SaveCheckpoint();
		}
		else if (id == 'p3_counter1') { if (jake != null && jake.fs == VrkPJJake.F_THROWN) jake.fsTics = max(jake.fsTics, jake.thrownTics - 30); }
		else if (id == 'p3_beef')
		{
			SetStage(S_BURRITO);
			craving = true;
		}
		else if (id == 'p3_manifest')
		{
			SetStage(S_FIRE);
			h.StartScene('p3_fire');
		}
		else if (id == 'p3_fire') { Nightfall(); StartProgramme(); }
		else if (id == 'p3_prog1') { prog = P_BREATHE; breathTics = 0; }
		else if (id == 'p3_prog2') { prog = P_STAND; standMissed = false; if (jake != null) jake.Drill(1); }
		else if (id == 'p3_prog3') { prog = P_HIT; if (jake != null) jake.Drill(2); }
		else if (id == 'p3_ice1') StartIceLesson();
		else if (id == 'p3_ice2') StartArena(1);
		else if (id == 'p3_prog4')
		{
			// Go. He walks west by himself; Jake stays at his door
			prog = 0;
			if (jake != null) jake.Idle();
			h.SaveCheckpoint();
			Console.PrintfEx(PRINT_NONOTIFY, "P3DBG the Punany Programme is done: go for a walk");
		}
		else if (id == 'p3_shame') Morning();
		else if (id == 'p3_morning') BearsCome();
		else if (id == 'p3_wolverine')
		{
			if (wolverine != null) wolverine.Go(SpotXY(SP_LEAVE) + (300, 0));
			domeWait = 50;
		}
		else if (id == 'p3_dome')
		{
			SetStage(S_DOME);
			if (jake != null)
			{
				// round to the front of the cabin, to stand in front of his mood board
				jake.WalkTo(SpotXY(SP_DOME), 270);
				jake.Via((340, 200)); jake.Via((340, -200));
			}
			domeHint = 35 * 14;
			h.SaveCheckpoint();
		}
		else if (id == 'p3_notreal') byeWait = 25;
	}

	// =================================================================================================== every tic
	override void EveryTick()
	{
		Super.EveryTick();
		if (fadeTics > 0) fadeTics--;
		if (fedTics > 0) fedTics--;
		if (angerHint > 0) angerHint--;
		if (shedHint > 0) shedHint--;
		if (runTip > 0) runTip--;
		if (guideSay > 0) guideSay--;
		if (skipWait > 0) skipWait--;
		D25BarTick();
	}

	// dev25 (dev3 2f-2h merged): Jake's bar is the shared one (VrkHudHandler.BossBar, dev19's UI_BOSSBAR), with his own
	// BossFrac() as the fill and the state word after his name; hidden in a scene. Replaces the stand-in DrawBossBar.
	bool d25Bar;
	virtual void D25BarTick() { D25BossBar(stage == S_SPAR && !h.scActive, "$P3_SPAR_NAME"); }
	void D25BossBar(bool on, String nameKey)
	{
		if (on && jake != null && jake.bossMax > 0)
		{
			String t = StringTable.Localize(nameKey);
			if (jake.bs == VrkPJJake.BS_STAGGER) t = t .. "  " .. StringTable.Localize("$DU_BOSS_DOWN");
			else if (jake.bs == VrkPJJake.BS_YIELD) t = t .. "  " .. StringTable.Localize("$DU_BOSS_YIELD");
			else if (jake.bs == VrkPJJake.BS_TALK || jake.bs == VrkPJJake.BS_RECOVER) t = t .. "  " .. StringTable.Localize("$DU_BOSS_OPEN");
			if (!d25Bar) { VrkHudHandler.BossBar(jake, t); d25Bar = true; }
			VrkHudHandler.BossBarFrac(jake.BossFrac(), t);
		}
		else if (d25Bar) { VrkHudHandler.BossBar(null, ""); d25Bar = false; }
	}

	override void Tick(PlayerPawn p)
	{
		PJTick(p);
		int btn = players[0].original_cmd.buttons;
		bool attackPressed = (btn & BT_ATTACK) && !prevAttack;
		bool usePressed = (btn & BT_USE) && !prevUse;
		prevAttack = btn & BT_ATTACK;
		prevUse = btn & BT_USE;
		bool fists = p.player != null && p.player.ReadyWeapon is "VrkFist";
		// a punch has just been thrown (the fist counts each one as it goes out, short click or held)
		int pc = h.jabs + h.hays + h.lunges + h.hammers;
		bool punched = pc != prevPunches;
		prevPunches = pc;
		FallTick(p);
		if (onTop != null) return;
		WildTick(p);

		switch (stage)
		{
		case S_ARRIVE:
			if (jake == null) break;
			if (!seenCabin && p.Distance2D(jake) < 1500 && p.CheckSight(jake)) { seenCabin = true; h.Narrate("P3_CABIN"); }
			if (p.Distance2D(jake) < 170 && p.CheckSight(jake)) h.StartScene('p3_meet');
			break;
		case S_WALK: WalkTick(p); break;
		case S_COURSE: CourseTick(p); break;
		case S_RING:
			if (RingDist(p) < 330 && p.pos.z < 24) h.StartScene('p3_spar');
			break;
		case S_SPAR:
			if (counterHint > 0) counterHint--;
			break;
		case S_BURRITO: BurritoTick(p, btn); break;
		case S_NIGHT:
			if (prog != 0) ProgTick(p, btn, punched);
			else if ((p.pos.xy - SpotXY(SP_DEMON)).Length() < 520) StartDemon();
			break;
		case S_DEMON: DemonTick(p, btn, punched && fists); break;
		case S_MORNING:
			if (arena == 2) { ArenaTick(p); break; }
			if (jake != null && p.Distance2D(jake) < 280 && p.CheckSight(jake)) h.StartScene('p3_morning');
			break;
		case S_BEARS:
			if (beamHint > 0) beamHint--;
			break;
		case S_WOLV: WolverineTick(); break;
		case S_DOME:
			if (domeHint > 0) domeHint--;
			break;
		}
		GuideTick(p);
		if (arenaWait > 0)
		{
			if (stage != S_MORNING) arenaWait = 0;
			else if (--arenaWait == 0) StartArena(2);
		}
		ShedTick(p);
		if (domeWait > 0 && --domeWait == 0) h.StartScene('p3_dome');
		if (notRealWait > 0 && --notRealWait == 0) h.StartScene('p3_notreal');
		if (byeWait > 0 && --byeWait == 0) { SetStage(S_BYE); h.StartScene('p3_bye'); }
		DoorTick(p, usePressed);
	}

	double RingDist(Actor p) { return (p.pos.xy - SpotXY(SP_RING)).Length(); }

	// ---- a fall anywhere (the pool, the pond, the gorge): a little health, and back on good ground
	void FallTick(PlayerPawn p)
	{
		bool ground = p.pos.z <= p.floorz + 1;
		if (ground && p.floorz >= -20 && p.pos.y > -3200)
		{
			if (++safeTics >= 35) { safeTics = 0; safeOld = safeNew; safeNew = p.pos; }
		}
		if (p.pos.y > -3200 && p.pos.z < -24 && ground)
		{
			if (++fallTics > 8)
			{
				fallTics = 0;
				int lose = min(4, p.health - 10);
				if (lose > 0) p.A_SetHealth(p.health - lose);
				if (p.player != null) p.player.damagecount = 12;
				Vector3 back = safeOld;
				double ang = p.angle;
				if (stage == S_COURSE && InBand(p.pos.xy, 80))
				{
					// down the gorge: it wants a running jump, and he has to be told which key runs (playtest five)
					if (p.pos.x > X_GORGE0 - 60 && p.pos.x < X_GORGE1 + 60) runTip = 35 * 8;
					back = SpotPos(SP_COURSE0 + courseSeg); ang = 180; ResetSeg();
				}
				h.Put(back.x, back.y, ang);
				p.vel = (0, 0, 0);
				safeNew = p.pos; safeOld = p.pos;
				fadeTics = 14;
				if (jake != null && jake.Distance2D(p) < 1200) JakeSays("P3_C_FALL", 35 * 5);
				Console.PrintfEx(PRINT_NONOTIFY, "P3DBG fell in: back to %.0f %.0f (course mark %d), health %d", back.x, back.y, courseSeg, p.health);
			}
		}
		else fallTics = 0;
	}

	bool InBand(Vector2 at, double pad = 0)
	{
		return at.y > BAND_Y0 - pad && at.y < BAND_Y1 + pad && at.x > 600 && at.x < 2520;
	}

	// ---- 1 to 2: Jake walks him out to the course, and talks
	void WalkTick(PlayerPawn p)
	{
		if (jake == null) return;
		double dj = p.Distance2D(jake);
		if (jake.waiting) JakeSays("PJ_HURRY", 35 * 8);
		else if (dj < 420 && --walkWait <= 0 && walkSaid < 6 && h.barkTics <= 0)
		{
			// what he has to say on the way, in order
			walkSaid++;
			walkWait = 35 * 5;
			Say("P3_WALK_" .. walkSaid, walkSaid == 3 ? null : Actor(jake));
		}
		Vector2 st = SpotXY(SP_START);
		if ((p.pos.xy - st).Length() < 150)
		{
			if (jake.Distance2D(p) > 500) jake.Place((st.x + 40, st.y + 250, 0), 270);        // he is there first, whatever happened
			h.StartScene('p3_course');
		}
	}

	// ---- 2. the course
	void ResetCourse()
	{
		courseSeg = 0;
		ResetSeg();
		didStumps = false; didLog = false; didGorge = false;
	}

	void ResetSeg()
	{
		stumpsOn = 0; onStumpNow = false; overGorge = false;
	}

	void CourseTick(PlayerPawn p)
	{
		double x = p.pos.x, y = p.pos.y;
		bool band = y > BAND_Y0 && y < BAND_Y1;
		bool ground = p.pos.z <= p.floorz + 1;
		String fl = TexMan.GetName(p.floorpic);
		if (!tipSaid && band && x < X_START + 140) { tipSaid = true; h.Narrate("P3_TIP_JUMP"); }
		// the stumps: stood on one after another
		bool stump = ground && band && fl ~== "P3STMPF" && x > X_L1 && x < X_START;
		if (stump && !onStumpNow)
		{
			stumpsOn++;
			if (stumpsOn == 2) JakeSays("P3_C_STUMP", 35 * 20);
		}
		onStumpNow = stump;
		if (ground && band && p.pos.z > -8)
		{
			// the bank after the stumps
			if (x > X_LOG1 && x < X_L1 && courseSeg < 1)
			{
				if (stumpsOn >= 3) { didStumps = true; courseSeg = 1; JakeSays("P3_C_BOURNE", 35 * 4); Mark(1); }
				else Skipped();
			}
			// on the log
			if (x > X_LOG0 + 100 && x < X_LOG1 - 100 && fl ~== "P3LOGF" && !didLog) { didLog = true; JakeSays("P3_C_LOG", 35 * 4, true); }
			// the run-up after the log
			if (x > X_GORGE1 && x < X_LOG0 && courseSeg < 2)
			{
				if (didLog && didStumps) { courseSeg = 2; Mark(2); runTip = 35 * 6; }
				else Skipped();
			}
			// over the gorge
			if (x > X_NET && x < X_GORGE0 && courseSeg < 3)
			{
				if (overGorge && courseSeg == 2) { didGorge = true; courseSeg = 3; JakeSays("P3_C_GORGE", 35 * 4); Mark(3); }
				else Skipped();
			}
		}
		if (band && x > X_GORGE0 && x < X_GORGE1 && p.pos.z > -6) overGorge = true;
		// the top of the net
		if (band && x < X_TOP && x > 640 && p.pos.z > 88 && ground)
		{
			if (didStumps && didLog && didGorge) CourseDone(p);
			else Skipped();
		}
	}

	void CourseDone(PlayerPawn p)
	{
		SetStage(S_RING);
		JakeSays("P3_C_TOP", 0);
		if (jake != null) { jake.WalkTo(SpotXY(SP_RING) + (-120, 60), 0); jake.Via(SpotXY(SP_LANE1)); }
		h.SaveCheckpoint();
		Console.PrintfEx(PRINT_NONOTIFY, "P3DBG the course is run: on top of the net, health %d", p.health);
	}

	void Mark(int seg) { Console.PrintfEx(PRINT_NONOTIFY, "P3DBG course mark %d", seg); }

	// He has gone round a part of it: You've got to finish your sentences.
	void Skipped()
	{
		if (skipWait > 0) return;
		skipWait = 35 * 9;
		JakeSays("P3_C_SKIP", 35 * 8, true);
	}

	// ---- 3. sparring: the lesson is the counter. Three clean ones end it; each is a little quicker than the last.
	void StartSpar(int keepHp = -1)
	{
		if (jake == null) return;
		// (2 December: no timed counter any more. Sparring is a small fight: Jake has a bar, Vran knocks the wind out
		// of him with ordinary punches and the charged haymaker. He goes down on one knee twice; the third time, it is
		// over.)
		jake.StartBoss(450, keepHp);
		jake.hitMul = 0.5;
		cueLevel = 0;
	}

	override void JakeStaggers(VrkPJJake j, int phase)
	{
		j.BossRelease();
		if (stage != S_SPAR) return;
		if (phase <= 0) h.StartScene('p3_counter1');                // I reverse judo chopped him. (real)
		else Say("P3_SPAR_AGAIN", j);
	}

	override void JakeYields(VrkPJJake j)
	{
		if (stage == S_SPAR) { JakeSays("PJ_COUNTERED", 0); j.EndBoss(); j.mode = VrkPJJake.M_IDLE; j.frame = 1; EndSpar(); }
	}

	override void JakeCountered(VrkPJJake j)
	{
		Super.JakeCountered(j);
		if (stage != S_SPAR) return;
		counterHint = 0;
		missesInRow = 0;
		// each one is a little quicker, with a little more round it
		j.canThrow = j.counters >= 1;
		j.canLeap = j.counters >= 2;
		JakeTune(j.counters);
		cueLevel = j.counters >= 2 ? 1 : 2;
		if (j.counters == 1) h.StartScene('p3_counter1');
		else if (j.counters == 2) { JakeSays("PJ_COUNTERED", 0); Say("P3_SPAR_AGAIN", j); }
		else JakeSays("PJ_COUNTERED", 0);
	}

	override void JakeLanded(VrkPJJake j, int kind)
	{
		Super.JakeLanded(j, kind);
		if (stage == S_SPAR && kind == 0) Missed();
	}

	override void JakeWhiffed(VrkPJJake j)
	{
		Super.JakeWhiffed(j);
		if (stage == S_SPAR) Missed();
	}

	// Three lunges in a row not turned: he says how it is done (in order, round and round).
	void Missed()
	{
		if (++missesInRow < 3) return;
		missesInRow = 0;
		counterHint = 35 * 12;
		JakeSays("P3_COACH", 0, true);
	}

	override void JakeThrew(VrkPJJake j, Actor shot)
	{
		if (shot is "VrkPJLogShot" && !logThrown) { logThrown = true; JakeSays("PJ_THROW", 0); }
	}

	void EndSpar()
	{
		SetStage(S_DINNER);
		if (jake != null)
		{
			jake.Idle();
			Vector3 d = SpotPos(SP_DOOR_OUT);
			jake.Lead((d.x - 90, d.y - 40), 0);
			jake.Via((340, 200)); jake.Via((340, -200));         // round the east end of the cabin to its door (the bear sleeps at the west end)
		}
		ClearThrown();
		cueLevel = 0;
		Say("P3_SPAR_END", jake);
		h.SaveCheckpoint();
	}

	void ClearThrown()
	{
		let it = ThinkerIterator.Create("VrkPJThrown");
		Actor s;
		Array<Actor> gone;
		while ((s = Actor(it.Next())) != null) gone.Push(s);
		for (int i = 0; i < gone.Size(); i++) gone[i].Destroy();
	}

	// ---- the cabin door (the inside is its own room)
	void DoorTick(PlayerPawn p, bool usePressed)
	{
		doorPrompt = 0;
		if (h.talkTarget != null) return;
		Vector3 o = SpotPos(SP_DOOR_OUT), i = SpotPos(SP_DOOR_IN);
		bool canIn = stage >= S_DINNER && stage <= S_FIRE;
		bool canOut = stage >= S_NIGHT;
		if (canIn && (p.pos.xy - o.xy).Length() < 100 && abs(Actor.DeltaAngle(p.angle, 90)) < 70) doorPrompt = 1;
		if (canOut && (p.pos.xy - i.xy).Length() < 100 && abs(Actor.DeltaAngle(p.angle, 270)) < 70) doorPrompt = 2;
		if (!usePressed || doorPrompt == 0) return;
		if (doorPrompt == 1) GoIn();
		else GoOut();
	}

	void GoIn()
	{
		Vector3 v = SpotPos(SP_IN_VRAN);
		h.Put(v.x, v.y, 90);
		fadeTics = 16;
		if (jake != null) jake.Place(SpotPos(SP_IN_JAKE), 315);
		if (stage == S_DINNER) h.StartScene('p3_beef');
	}

	void GoOut()
	{
		Vector3 v = SpotPos(SP_DOOR_OUT);
		h.Put(v.x, v.y - 30, 270);
		fadeTics = 16;
		let p = h.Hero();
		if (p != null) { safeNew = p.pos; safeOld = p.pos; }
	}

	// ---- 4. the first Manifestation: hold E at the chopping block; the beam gathers into a burrito
	void BurritoTick(PlayerPawn p, int btn)
	{
		holdPrompt = 0;
		if (burritoDone > 0)
		{
			burritoDone++;
			if (burritoDone == 30)
			{
				// the burrito, on the floor in front of the block
				Actor b = h.FindSpot(SP_BLOCK);
				if (manifest != null) { manifest.Destroy(); manifest = null; }
				if (b != null)
				{
					Vector2 to = (p.pos.xy - b.pos.xy).Unit();
					let bur = Actor.Spawn("VrkBurrito", (b.pos.x + to.x * 34, b.pos.y + to.y * 34, b.pos.z));
					if (bur != null) bur.bDropped = true;
				}
				landTics = 50;
				craving = false;
				fedTics = 35 * 3;
			}
			if (burritoDone == 50) h.StartScene('p3_manifest');
			return;
		}
		Actor blk = h.FindSpot(SP_BLOCK);
		if (blk == null) return;
		// Playtest five: "it should just be E wherever you are in the room". One press anywhere inside starts it and it
		// gathers on the block by itself (two seconds): no standing at the log, nothing to hold.
		bool inRoom = p.pos.y < -3200;
		if (inRoom) holdPrompt = 1;
		if (inRoom && ((btn & BT_USE) || forceHold)) burThinking = true;
		bool holding = burThinking;
		Vector3 top = blk.pos + (0, 0, 46);
		if (holding)
		{
			holdTics++;
			thinkTics = 3;
			if (manifest == null) manifest = VrkP3Manifest(Actor.Spawn("VrkP3Manifest", top));
			if ((holdTics % 3) == 0 && p.player != null)
				DrawBeam((p.pos.x, p.pos.y, p.player.viewz + 3) + (cos(p.angle), sin(p.angle), 0) * 16, top, 0.35);
		}
		else holdTics = max(0, holdTics - 2);
		if (manifest != null)
		{
			manifest.frame = min(2, holdTics * 3 / HOLD_FULL);
			manifest.alpha = 0.35 + 0.65 * holdTics / double(HOLD_FULL);
			if (holdTics == 0) { manifest.Destroy(); manifest = null; }
		}
		if (holdTics >= HOLD_FULL)
		{
			burritoDone = 1;
			holdPrompt = 0;
			if (manifest != null) { manifest.frame = 3; manifest.alpha = 1.0; manifest.A_SetScale(0.55); }
			h.flashTics = 18;
			p.A_StartSound("misc/teleport", CHAN_AUTO, CHANF_DEFAULT, 0.4);
		}
	}

	// ---- 5. night: the fire scene is over; Go for a walk, dude.
	void Nightfall()
	{
		SetStage(S_NIGHT);
		night = true;
		SetDaylight(false);
		ClearWild();                                   // the night is his own: nothing comes out of the wild until morning
		if (jake != null) { jake.Place(SpotPos(SP_IN_JAKE), 315); jake.Stand(315); }
		// something pale between the old pines, a long way off to the west: that is where the walk goes
		if (beacon == null) beacon = Actor.Spawn("VrkP3Beacon", SpotPos(SP_DEMON) + (0, 0, 40));
		fadeTics = 30;
		h.SaveCheckpoint();
	}

	// ---- 5b. the Punany Programme. Straight after the fire: outside the cabin, at night, Jake's pep talk, and his
	// three steps tried one at a time with the key on screen. None can be failed: the breath only has to be finished,
	// Jake comes again until he is faced, and he stands there until he is hit. They are the three things the demon
	// then asks for (VrkP3Demon).
	void StartProgramme()
	{
		GoOut();
		let p = h.Hero();
		if (p != null && jake != null) { jake.Place((p.pos.x, p.pos.y - 150, 0), 90); jake.Stand(90); }
		prog = P_TALK;
		progWait = 0;
		breathTics = 0;
		Console.PrintfEx(PRINT_NONOTIFY, "P3DBG the Punany Programme: the pep talk");
		h.StartScene('p3_prog1');
	}

	void ProgTick(PlayerPawn p, int btn, bool punched)
	{
		if (progWait > 0)
		{
			if (--progWait > 0) return;
			// the step is done: he says the next one
			int was = prog;
			prog = P_TALK;
			if (jake != null) jake.Stand(jake.AngleTo(p));
			if (was == P_BREATHE) h.StartScene('p3_prog2');
			else if (was == P_STAND) h.StartScene('p3_prog3');
			else if (was == P_HIT) h.StartScene('p3_ice1');
			else if (was == P_ICE) h.StartScene('p3_ice2');
			else h.StartScene('p3_prog4');
			return;
		}
		progFaced = jake != null && abs(Actor.DeltaAngle(p.angle, p.AngleTo(jake))) < 60;
		if (prog == P_BREATHE)
		{
			if (BreathTick(p, btn, true) && breathTics >= BREATH_DRILL)
			{
				if (p.health < 100) p.A_SetHealth(100);
				pjLastHealth = p.health;                        // (not something eaten: Jake has no line for it)
				breathing = false;
				progWait = 30;
				Console.PrintfEx(PRINT_NONOTIFY, "P3DBG drill 1 done: two seconds of breathing, health %d", p.health);
			}
		}
		else if (prog == P_HIT)
		{
			// a punch that only just missed him still counts
			if (punched && jake != null && p.Distance2D(jake) < 120 && progFaced) jake.DrillPunched();
		}
		else if (prog == P_ARENA) ArenaTick(p);
	}

	// ---- 5c. the Ice Bolt (the Doom pass: the first spell he casts on purpose, and Jake is the one who teaches it,
	// without believing in it). A snowman to freeze, then to break. It cannot be failed: the snowman waits.
	void StartIceLesson()
	{
		let p = h.Hero();
		prog = P_ICE;
		if (p == null) return;
		VrkSpells.Grant(p, "ice", true);                 // the shared spell (zscript/vrk_spells.zs)
		// the snowman: a little way off, to one side of Jake
		double a = jake != null ? p.AngleTo(jake) - 55 : p.angle;
		Vector2 at = p.pos.xy + (cos(a), sin(a)) * 230;
		dummy = VrkP3IceDummy(Actor.Spawn("VrkP3IceDummy", (at.x, at.y, FloorAt(at))));
		if (dummy != null) dummy.angle = dummy.AngleTo(p);
		if (jake != null) jake.Stand(jake.AngleTo(p));
		Console.PrintfEx(PRINT_NONOTIFY, "P3DBG the Ice Bolt lesson: freeze the snowman, then break it");
	}

	void DummyBroken(VrkP3IceDummy d)
	{
		if (prog != P_ICE) return;
		clongTics = 25;
		progWait = 45;
		Console.PrintfEx(PRINT_NONOTIFY, "P3DBG lesson: the snowman is broken");
	}

	// ---- the two fights against a crowd. 1: the pack at the cabin, at night, straight after the Ice Bolt lesson
	// (wild dogs and wolves, 20 of them in four waves). 2: the hunters in the morning, on the open ground between the
	// old pines and the cabin (20 of them with wolves and dogs, then Bigfoot). A checkpoint before each; a knock-out
	// starts that fight again from its first wave.
	void StartArena(int n, int fromWave = 0)
	{
		let p = h.Hero();
		arena = n;
		arenaHp = p != null ? p.health : 100;
		bigJoined = false;
		packSaid = 0;
		if (pack != null) pack.Halt();
		if (n == 1)
		{
			prog = P_ARENA;
			if (jake != null) jake.Idle();
			if (dummy != null) { dummy.Destroy(); dummy = null; }
			pack = VrkP3Pack.Start("the pack at the cabin", (-1500, -1700), (1500, 1300), 6);
			pack.Add("VrkP3WildDog:5").Add("VrkP3WildDog:3,VrkP3Wolf:3").Add("VrkP3WildDog:4,VrkP3Wolf:2").Add("VrkP3Wolf:3");
			pack.gap = 140;                               // four seconds between waves: time for a breath
			// Jake says where his chainsaw is (the shed is forty paces east of the door)
			if (fromWave == 0) { Say("P3_SHED_JAKE", jake); shedHint = 35 * 12; shedSeen = true; }
		}
		else
		{
			pack = VrkP3Pack.Start("the hunters", (-2700, -500), (300, 1800), 8);
			pack.Add("VrkP3Hunter:4").Add("VrkP3Wolf:4,VrkP3Hunter:3").Add("VrkP3Hunter:4,VrkP3WildDog:5");
			pack.gap = 105;
			if (beamGood) pack.holdFirst = 35 * 6;
			if (fromWave == 0) h.Narrate("P3_HUNTERS");
		}
		pack.SkipTo(fromWave);
		if (fromWave == 0) h.SaveCheckpoint();
	}

	void ArenaTick(PlayerPawn p)
	{
		if (pack == null) return;
		// the hunters' fight ends with Bigfoot: the one Bigfoot there is, called in from his round
		if (arena == 2 && !bigJoined && pack.wave >= pack.waveCls.Size() - 1 && pack.queue.Size() == 0 && pack.Up() <= 2)
		{
			bool placed = false;
			if (bigfoot == null || bigfoot.health <= 0) bigJoined = true;
			else placed = pack.Place(bigfoot, p, 700, 900) || pack.Place(bigfoot, p, 500, 1200);
			if (!bigJoined && !placed)
			{
				// he must come: any good ground eight hundred off will do
				for (int k = 0; k < 12 && !placed; k++)
				{
					Vector2 at = p.pos.xy + (cos(k * 30), sin(k * 30)) * 800;
					if (abs(at.x) > 3900 || abs(at.y) > 2900 || FloorAt(at) < -20) continue;
					bigfoot.SetOrigin((at.x, at.y, FloorAt(at)), false);
					placed = true;
				}
			}
			if (placed)
			{
				bigJoined = true;
				bigfoot.called = true; bigfoot.inPack = true;
				bigfoot.st = VrkP3Beast.W_PROWL; bigfoot.stTics = 0;
				pack.alive.Push(bigfoot);
				pack.total++;
				BigfootSeesHim(bigfoot);
				Console.PrintfEx(PRINT_NONOTIFY, "VRKHORDE the hunters: Bigfoot comes");
			}
		}
		pack.Tick(p, h.scActive || h.koKind != 0);
		// Breathe works here too (hold E and stand still); a blow stops it for a second
		if (p.health < arenaHp) breathHurt = 35;
		BreathTick(p, players[0].original_cmd.buttons, true);
		arenaHp = p.health;
		// Jake, watching from his door (his own words)
		if (arena == 1 && pack.killed >= packSaid + 7) { packSaid = pack.killed; JakeSays("P3_C_GORGE", 35 * 6); }
		if (!pack.Done()) return;
		Console.PrintfEx(PRINT_NONOTIFY, "P3DBG fight %d is over: health %d, ice kills %d (rank %d)", arena, p.health, VrkSpells.Kills(p, "ice"), VrkSpells.Rank(p, "ice"));
		pack = null;
		if (arena == 1) { arena = 0; prog = P_ARENA; progWait = 50; }       // then the last of the talk: Go.
		else arena = 0;
		h.SaveCheckpoint();
	}

	// the wood shed: said once, when he first comes near it with something still lying there
	void ShedTick(PlayerPawn p)
	{
		if (shedSeen || h.scActive || (p.pos.xy - (500, -330)).Length() > 260) return;
		shedSeen = true;
		shedHint = 35 * 7;
	}

	// Breathe: a real ability, not a game on a clock. While R is held and he stands still, a point of health comes back
	// five times a second (and, in the pines, the demon's anger runs down twice as fast). There is nothing to fill and
	// nothing to time: he can do it for as long as he likes. A blow stops it for a second. True while he is breathing.
	bool BreathTick(PlayerPawn p, int btn, bool allowed)
	{
		if (breathHurt > 0) breathHurt--;
		// (the key is the shared Breathe, R: the same hold that brings his Focus back, zscript/vrk_spells.zs)
		let book = VrkSpells.BookMake(p);
		breathing = allowed && breathHurt == 0 && ((book != null && book.breathing) || forceBreath) && p.vel.xy.Length() < 1.0;
		if (!breathing) return false;
		breathTics++;
		if ((breathTics % BREATH_EVERY) == 0 && p.health < 100) { p.A_SetHealth(p.health + 1); pjLastHealth = p.health; }
		return true;
	}

	override void DrillStood(VrkPJJake j, bool faced)
	{
		if (prog != P_STAND) return;
		Console.PrintfEx(PRINT_NONOTIFY, "P3DBG drill 2: Jake reached him, %s", faced ? "faced: stopped dead" : "not faced: again");
		if (faced) { clongTics = 25; progWait = 45; }
		else { standMissed = true; Say("P3_C_SKIP_2", j); }             // Just restart it then.
	}

	override void DrillTalks(VrkPJJake j)
	{
		if (prog == P_HIT) SayNow(PickKey("P3_JAKE_L"), j);              // he talks: one of his own loose lines
	}

	override void DrillOpen(VrkPJJake j) { h.barkTics = 0; }                // he has finished talking: his speech box goes

	override void DrillHit(VrkPJJake j, bool clean)
	{
		if (prog != P_HIT) return;
		Console.PrintfEx(PRINT_NONOTIFY, "P3DBG drill 3: he hit Jake %s", clean ? "in the opening" : "while he was talking: too early");
		if (clean) { SayNow(PickKey("PJ_TOOK"), j); progWait = 60; }     // Thank you.
		else
		{
			cueKind = 1; cueTics = 40;
			SayNow(PickKey("PJ_EARLY"), j);
			Say(PickKey("P3_JAKE_L"), j);                                // and he starts talking again
		}
	}

	void SetDaylight(bool day)
	{
		TextureID sky = TexMan.CheckForTexture(day ? "P3DSKY" : "P3NSKY", TexMan.Type_Any);
		level.ChangeSky(sky, sky);
		let it = level.CreateSectorTagIterator(P3_OUT_TAG);
		int s;
		int k = 0;
		bool first = baseLight.Size() == 0;
		while ((s = it.Next()) >= 0)
		{
			let sec = level.sectors[s];
			if (first) baseLight.Push(sec.lightlevel);
			int base = k < baseLight.Size() ? baseLight[k] : 192;
			sec.SetLightLevel(day ? base : base - 76);
			sec.SetColor(day ? Color(255, 0xF4, 0xF8, 0xFF) : Color(255, 0x8C, 0xC8, 0xC0));
			k++;
		}
	}

	// ---- 6. the inner demon
	void StartDemon()
	{
		let p = h.Hero();
		SetStage(S_DEMON);
		VrkDiary.Watch("demon");      // DIARY (b11): into the old pines; a knock-out from here spoils it
		if (beacon != null) { beacon.Destroy(); beacon = null; }
		Vector3 at = SpotPos(SP_DEMON);
		demon = VrkP3Demon(Actor.Spawn("VrkP3Demon", at));
		if (demon != null) { demon.angle = demon.AngleTo(p); demon.Ease(demonDeaths); }
		breathTics = 0;
		// he starts it in fair shape whatever the day did to him (a knock-out brings him back here as he is now)
		if (p != null && p.health < 80) p.A_SetHealth(80);
		h.SaveCheckpoint();
	}

	// The fight with his anger: breathe, stand, hit (the demon does the standing part itself: see VrkP3Demon).
	void DemonTick(PlayerPawn p, int btn, bool punched)
	{
		if (demon == null) return;
		bool anger = demon.phase == VrkP3Demon.D_ANGER;
		demonFaced = demon.Faced(p);
		if (BreathTick(p, btn, anger))
		{
			demon.tire++;                                  // breathing, its anger runs down twice as fast
			if ((breathTics % 35) == 0) Console.PrintfEx(PRINT_NONOTIFY, "P3DBG breathing: health %d, anger %d of %d", p.health, demon.tire, demon.calmFull);
		}
	}

	// what the demon tells the level
	void DemonTell(VrkP3Demon d) {}
	void DemonBit(VrkP3Demon d)
	{
		breathHurt = 35;                               // a bite stops his breathing for a second
		let p = h.Hero();
		Console.PrintfEx(PRINT_NONOTIFY, "P3DBG the demon bites: health %d", p != null ? p.health : 0);
	}
	void DemonBraced(VrkP3Demon d) { h.barkTics = 0; Console.PrintfEx(PRINT_NONOTIFY, "P3DBG stood through a rush: it is out of breath (anger %d of %d)", d.tire, d.calmFull); }
	void DemonStruck(VrkP3Demon d)
	{
		landTics = 30;
		clongTics = 25;
		Console.PrintfEx(PRINT_NONOTIFY, "P3DBG hit in the opening (anger %d of %d)", d.tire, d.calmFull);
	}
	void DemonSpent(VrkP3Demon d)
	{
		Console.PrintfEx(PRINT_NONOTIFY, "P3DBG the demon is spent after %d knock-outs: rushes %d, stood %d, hit %d, bitten %d, wrong punches %d, seconds of breathing in this fight %d",
			demonDeaths, d.nRush, d.nStood, d.nHit, d.nBite, d.nWrong, breathTics / 35);
		breathTics = 0;
	}

	// ---- 6 to 7: morning. He walks out of the trees as the junior wizard.
	void Morning()
	{
		let p = h.Hero();
		SetStage(S_MORNING);
		night = false;
		SetDaylight(true);
		if (demon != null) { demon.Destroy(); demon = null; }
		let sb = h.FindClass("VrkP3SleepBear");
		if (sb != null) sb.Destroy();
		Vector3 v = SpotPos(SP_MORN_VRAN);
		h.Put(v.x, v.y, 0);
		if (jake != null) { jake.Place(SpotPos(SP_MORN_JAKE), 180); jake.Idle(); }
		fadeTics = 40;
		if (p != null) { p.A_SetHealth(max(p.health, 100)); safeNew = p.pos; safeOld = p.pos; }
		beamHint = 35 * 14;
		h.SaveCheckpoint();
		arenaWait = 35 * 3;                            // he has three seconds of morning before the hunters
	}

	// ---- 7. the bears, the knock-down beam, the wolverine
	void BearsCome()
	{
		SetStage(S_BEARS);
		bears.Clear();
		bearsSat = 0;
		Vector2 rc = SpotXY(SP_RING);
		for (int i = 0; i < 3; i++)
		{
			Actor s = h.FindSpot(SP_BEAR, i);
			if (s == null) continue;
			let b = VrkPJBear(Actor.Spawn("VrkPJBear", s.pos));
			if (b == null) continue;
			b.angle = 270;
			b.enterSpeed = 5.0;
			b.goal = rc + ((i - 1) * 170, 200);
			b.pair = 1;
			bears.Push(b);
		}
		if (jake != null) jake.A_StartSound("misc/chat", CHAN_VOICE);         // he whistles
		beamHint = 35 * 14;
		h.SaveCheckpoint();
	}

	override void BearSat(VrkPJBear b, bool byBeam)
	{
		Super.BearSat(b, byBeam);
		bearsSat++;
		beamHint = 0;
		if (byBeam && bearsSat < 3) JakeSays("P3_BEARSAT", 35 * 3, true);
		Console.PrintfEx(PRINT_NONOTIFY, "P3DBG a bear sits (%d of 3)", bearsSat);
		if (bearsSat >= 3 && stage == S_BEARS) VrkDiary.Award("MAP03", "bear");      // DIARY (dev20)
		if (bearsSat >= 3 && stage == S_BEARS) WolverineComes();
	}

	// The bear on top happens once here: to the first bear that reaches him.
	override bool BearMayPin(VrkPJBear b)
	{
		if (stage != S_BEARS || bearTopDone) return false;
		bearTopDone = true;
		return true;
	}

	override void JakeBeamThrough(VrkPJJake j, Vector3 hit)
	{
		let p = h.Hero();
		if (stage == S_DOME && j.arrived)
		{
			if (notRealWait > 0 || byeWait > 0) return;
			if (p != null && p.pos.y < j.pos.y - 20 && abs(p.pos.x - j.pos.x) < 260)
			{
				// straight through him, and the mood board goes crooked
				if (board != null) board.KnockCrooked();
				notRealWait = 40;
				domeHint = 0;
				Console.PrintfEx(PRINT_NONOTIFY, "P3DBG the beam went straight through Jake; the mood board is crooked");
				return;
			}
			domeHint = 35 * 8;
		}
		Super.JakeBeamThrough(j, hit);
	}

	void WolverineComes()
	{
		SetStage(S_WOLV);
		wolvTics = 0;
		Actor s = h.FindSpot(SP_WOLV);
		if (s == null) return;
		wolverine = VrkP3Wolverine(Actor.Spawn("VrkP3Wolverine", s.pos));
		if (wolverine == null) return;
		Actor mid = bears.Size() > 1 ? Actor(bears[1]) : null;
		wolverine.lookAt = mid;
		Vector2 to = mid != null ? mid.pos.xy + (mid.pos.xy - s.pos.xy).Unit() * -130 : SpotXY(SP_RING);
		wolverine.goal = to;
	}

	void WolverineTick()
	{
		if (wolverine == null) return;
		if (wolverine.st == 1) wolvTics++;
		if (wolvTics == 50)
		{
			// the bears look at it, and they leave
			Vector2 lv = SpotXY(SP_LEAVE);
			for (int i = 0; i < bears.Size(); i++) if (bears[i] != null) bears[i].Leave(lv + (0, i * 40));
		}
		if (wolvTics == 120) { wolvTics = 121; h.StartScene('p3_wolverine'); }
	}

	// =================================================================================================== never stuck
	// (DESIGN_PLAYTEST5.md A1 and A2.) Every step of the level has somewhere to go or something to do. Ten seconds into a
	// step an arrow stands over it. After a minute with no progress the game says in big letters what to do. After two
	// minutes it opens the way: it does the step for him, or puts him where the step is. Asking Jake does the same at
	// once (his "Take me there"). A fight is not hurried by this: the pack has its own watchdog, the demon's anger
	// runs out by itself, and a third knock-out passes any of them.
	int GuideKey()
	{
		int k = stage * 1000 + prog * 37 + arena * 7 + courseSeg * 3 + bearsSat * 11 + (burritoDone > 0 ? 1 : 0);
		if (demon != null) k += (demon.phase + 1) * 131;
		if (jake != null) k += jake.counters * 17;
		if (pack != null) k += pack.Left() * 13 + pack.wave;
		return k;
	}

	// Where the step wants him (true: guideAt is a place) and the words for it (guideText, a LANGUAGE key or "").
	bool GuideFor(PlayerPawn p)
	{
		guideText = "";
		guideUp = 70;
		switch (stage)
		{
		case S_ARRIVE:
			if (jake == null) return false;
			guideAt = jake.pos; guideUp = 96; guideText = "P3_WAY_CABIN";
			return true;
		case S_WALK: guideAt = SpotPos(SP_START); guideText = "P3_WAY_COURSE"; return true;
		case S_COURSE:
			guideAt = courseSeg >= 3 ? SpotPos(SP_TOP) : SpotPos(SP_COURSE0 + courseSeg + 1);
			guideText = courseSeg == 2 ? "P3_WAY_GORGE" : "P3_WAY_COURSEON";
			return true;
		case S_RING: guideAt = SpotPos(SP_RING); guideText = "P3_WAY_RING"; return true;
		case S_SPAR: guideText = "P3_WAY_SPAR"; return false;
		case S_DINNER: guideAt = SpotPos(SP_DOOR_OUT); guideText = "P3_WAY_DINNER"; return true;
		case S_BURRITO: guideText = burritoDone > 0 ? "" : "P3_WAY_BURRITO"; return false;
		case S_NIGHT:
			if (prog == P_BREATHE) { guideText = "P3_WAY_BREATHE"; return false; }
			if (prog == P_STAND && jake != null) { guideAt = jake.pos; guideUp = 96; guideText = "P3_WAY_STAND"; return true; }
			if (prog == P_HIT && jake != null) { guideAt = jake.pos; guideUp = 96; guideText = "P3_WAY_HIT"; return true; }
			if (prog == P_ICE && dummy != null) { guideAt = dummy.pos; guideText = "P3_WAY_ICE"; return true; }
			if (prog == 0) { guideAt = SpotPos(SP_DEMON); guideUp = 40; guideText = "P3_WAY_PINES"; return true; }
			return false;
		case S_DEMON:
			if (demon == null || demon.phase == VrkP3Demon.D_ANGER || demon.phase == VrkP3Demon.D_DONE) return false;
			guideAt = demon.pos; guideUp = 80;
			guideText = demon.phase == VrkP3Demon.D_SAD ? "P3_WAY_SAD" : "P3_WAY_SHAME";
			return true;
		case S_MORNING:
			if (arena != 0 || arenaWait > 0 || jake == null) return false;
			guideAt = jake.pos; guideUp = 96; guideText = "P3_WAY_JAKE";
			return true;
		case S_BEARS:
			for (int i = 0; i < bears.Size(); i++)
			{
				if (bears[i] == null || !bears[i].Standing()) continue;
				guideAt = bears[i].pos; guideUp = 100; guideText = "P3_WAY_BEARS";
				return true;
			}
			return false;
		case S_DOME:
			if (jake == null || !jake.arrived) return false;
			{ Vector3 d = SpotPos(SP_DOME); guideAt = (d.x, d.y - 240, d.z); }
			guideUp = 30; guideText = "P3_WAY_DOME";
			return true;
		}
		return false;
	}

	void GuideTick(PlayerPawn p)
	{
		bool busy = h.scActive || h.koKind != 0 || onTop != null || progWait > 0;
		int k = GuideKey();
		if (k != guideWas) { guideWas = k; guideTics = 0; guideSay = 0; }
		else if (!busy) guideTics++;
		bool has = !busy && GuideFor(p);
		// the arrow: ten seconds into the step, over the thing or the place, unless he is standing at it
		bool want = has && guideTics > 35 * 10 && (p.pos.xy - guideAt.xy).Length() > 150;
		if (want)
		{
			if (arrow == null) arrow = Actor.Spawn("VrkP3Arrow", guideAt);
			if (arrow != null) arrow.SetOrigin((guideAt.x, guideAt.y, FloorAt(guideAt.xy) + guideUp), true);
		}
		else if (arrow != null) { arrow.Destroy(); arrow = null; }
		if (busy) return;
		if (guideText != "" && guideTics == 35 * 60)
		{
			guideSay = 35 * 10;
			Console.PrintfEx(PRINT_NONOTIFY, "VRKWATCH Scandinavia: a minute with no progress at stage %d (step %d): said what to do (%s)", stage, prog, guideText);
		}
		if (guideTics >= 35 * 120)
		{
			guideTics = 35 * 30;                                 // (and again a minute and a half later, if that did not do it)
			OpenWay(p, false);
		}
	}

	// Open the way. asked: Jake was asked to take him there (he is only moved to the step); otherwise two minutes have
	// gone by with no progress, and the step is done for him.
	void OpenWay(PlayerPawn p, bool asked)
	{
		Console.PrintfEx(PRINT_NONOTIFY, "VRKWATCH Scandinavia: %s at stage %d (step %d): the way is opened",
			asked ? "Jake was asked" : "two minutes with no progress", stage, prog);
		fadeTics = 14;
		switch (stage)
		{
		case S_ARRIVE: if (jake != null) h.Put(jake.pos.x, jake.pos.y - 150, 90); break;
		case S_WALK: { Vector3 st = SpotPos(SP_START); h.Put(st.x, st.y, 180); } break;
		case S_COURSE:
			// the part he is on is counted as done, and he is put on the mark after it
			if (courseSeg == 0) { didStumps = true; courseSeg = 1; }
			else if (courseSeg == 1) { didLog = true; courseSeg = 2; }
			else if (courseSeg == 2) { didGorge = true; courseSeg = 3; }
			else { didStumps = true; didLog = true; didGorge = true; { Vector3 r = SpotPos(SP_RING); h.Put(r.x + 300, r.y, 180); } CourseDone(p); break; }
			ResetSeg();
			{ Vector3 m = SpotPos(SP_COURSE0 + courseSeg); h.Put(m.x, m.y, 180); }
			break;
		case S_RING: { Vector3 r = SpotPos(SP_RING); h.Put(r.x + 200, r.y, 180); } break;
		case S_SPAR:
			if (!asked && jake != null && jake.mode == VrkPJJake.M_BOSS) { jake.bossHp = 0; jake.BossYield(); }
			break;
		case S_DINNER: GoIn(); break;
		case S_BURRITO: burThinking = true; break;
		case S_NIGHT:
			if (prog == P_BREATHE || prog == P_STAND || prog == P_HIT || prog == P_ICE) { if (!asked) progWait = 20; }
			else if (prog == 0) { Vector3 w = SpotPos(SP_DEMON); h.Put(w.x + 380, w.y, 180); }      // inside the 520 that starts it
			break;
		case S_DEMON:
			if (demon == null) break;
			if (asked || demon.phase == VrkP3Demon.D_ANGER) { h.Put(demon.pos.x + 220, demon.pos.y, 180); if (!asked) demon.tire = demon.calmFull; }
			else if (demon.phase == VrkP3Demon.D_SAD) h.StartScene('p3_sad');
			else if (demon.phase == VrkP3Demon.D_SHAME) h.StartScene('p3_shame');
			break;
		case S_MORNING: if (arena == 0 && jake != null) h.StartScene('p3_morning'); break;
		case S_BEARS:
			if (asked) { Vector3 r = SpotPos(SP_RING); h.Put(r.x, r.y - 200, 90); break; }
			for (int i = 0; i < bears.Size(); i++) if (bears[i] != null && bears[i].Standing()) { bears[i].SitDown(true); break; }
			break;
		case S_DOME:
			{ Vector3 d = SpotPos(SP_DOME); h.Put(d.x, d.y - 240, 90); }
			if (!asked) { if (board != null) board.KnockCrooked(); notRealWait = 40; domeHint = 0; }
			break;
		}
		let pp = h.Hero();
		if (pp != null) { safeNew = pp.pos; safeOld = pp.pos; }
	}

	// Which of Jake's pushing-on lines fits now (language.p3 P3_HELP_n; 0: none).
	int HelpLine()
	{
		switch (stage)
		{
		case S_WALK:
		case S_COURSE: return 1;
		case S_RING: return 2;
		case S_DINNER: return 3;
		case S_NIGHT: return prog == 0 ? 5 : 0;
		case S_DEMON:
			if (demon == null) return 0;
			return demon.phase == VrkP3Demon.D_ANGER ? 6 : (demon.phase == VrkP3Demon.D_SAD ? 7 : (demon.phase == VrkP3Demon.D_SHAME ? 8 : 0));
		case S_BEARS: return 9;
		case S_DOME: return 10;
		}
		return 0;
	}

	// =================================================================================================== the wild
	// How dangerous it is to stand here: 0 safe, 1 dogs and wolves, 2 hunters too, 3 the far edge (Bigfoot's ground).
	// It goes by the distance from the cabin (the cabin is at the origin of the map). The places the story sends him
	// are safe however far out they are: the way in from the south, Jake's course and lane, the old pines and the
	// way to them.
	int DangerAt(Vector2 at)
	{
		if (stage == S_NIGHT || stage == S_DEMON || wildOff) return 0;           // the night is his own (and the Duel's fight)
		if (at.y < -3200) return 0;                                              // inside the cabin
		if (abs(at.x) < 420 && at.y < 0) return 0;                               // the way in
		if (at.x > 448 && at.x < 2760 && at.y > 280 && at.y < 1150) return 0;    // the course and the lane
		if (at.x > -3400 && at.x < -448 && at.y > 100 && at.y < 1560) return 0;  // the old pines and the way to them
		double d = at.Length();
		if (d < 1750) return 0;
		if (d < 2500) return 1;
		if (d < 3300) return 2;
		return 3;
	}

	int BeastsUp()
	{
		int n = 0;
		let it = ThinkerIterator.Create("VrkP3Beast");
		VrkP3Beast b;
		while ((b = VrkP3Beast(it.Next())) != null) if (b.Up() && !b.inPack && !(b is "VrkP3Bigfoot")) n++;
		return n;
	}

	void WildTick(PlayerPawn p)
	{
		int lv = DangerAt(p.pos.xy);
		wildLevel = lv;
		if (wildWait > 0) wildWait--;
		if (lv == 0 || h.scActive || stage == S_CARD || stage >= S_BYE || arena != 0 || pack != null) return;
		if (wildWarned < lv)
		{
			// the first step into each ring of it
			wildWarned = lv;
			if (lv == 1) Say("P3_WILD_1");
			else if (lv == 2) Say("P3_WILD_2");
			if (jake != null && jake.Distance2D(p) < 1400 && lv == 1) JakeSays("P3_WILD_JAKE", 35 * 30);
		}
		if (wildWait > 0 || BeastsUp() > 0) return;
		wildWait = 35 * random(7, 11);
		// they come out of the wild: from further out than he is
		double outward = atan2(p.pos.y, p.pos.x) + random(-50, 50);
		static const String packs[] = { "VrkP3WildDog,VrkP3WildDog,VrkP3WildDog", "VrkP3Wolf,VrkP3Wolf",
			"VrkP3Hunter,VrkP3Hunter", "VrkP3Hunter,VrkP3Wolf,VrkP3Wolf", "VrkP3Hunter,VrkP3Hunter,VrkP3Hunter" };
		int k = lv == 1 ? random(0, 1) : (lv == 2 ? random(1, 3) : random(2, 4));
		Array<String> who;
		String pk = packs[k];
		pk.Split(who, ",");
		int made = 0;
		for (int i = 0; i < who.Size(); i++)
		{
			double a = outward + (i - 1) * 16;
			Vector2 at = p.pos.xy + (cos(a), sin(a)) * (820 + i * 50);
			if (at.x < -4000 || at.x > 4500 || at.y < -2980 || at.y > 3480) { a += 180; at = p.pos.xy + (cos(a), sin(a)) * (820 + i * 50); }
			if (FloorAt(at) < -20) continue;
			Class<Actor> cls = who[i];
			let b = Actor.Spawn(cls, (at.x, at.y, FloorAt(at)));
			if (b == null) continue;
			if (!b.TestMobjLocation()) { b.Destroy(); continue; }
			b.angle = b.AngleTo(p);
			made++;
		}
		Console.PrintfEx(PRINT_NONOTIFY, "P3DBG the wild (level %d): %d come (%s)", lv, made, pk);
	}

	void BeastCountered(VrkP3Beast b)
	{
		cueKind = 2; cueTics = 45;
		landTics = 30;
		Console.PrintfEx(PRINT_NONOTIFY, "P3DBG reverse judo chop on %s", b.GetTag());
	}
	void BeastDied(VrkP3Beast b)
	{
		if (b is "VrkP3Bigfoot") { clongTics = 40; Console.PrintfEx(PRINT_NONOTIFY, "P3DBG Bigfoot is dead"); }
	}
	void BigfootSeesHim(VrkP3Bigfoot b)
	{
		if (!bigfootSeen) { bigfootSeen = true; Say("P3_WILD_BIG"); }
		Console.PrintfEx(PRINT_NONOTIFY, "P3DBG Bigfoot has seen him");
	}

	// the staff's beam on one of them: it counts as a chop
	override bool BeamLanded(Actor who, Vector3 hit)
	{
		let b = VrkP3Beast(who);
		if (b == null) return false;
		b.vel.xy = (0, 0);
		b.Chopped();
		return true;
	}

	void ClearWild()
	{
		let it = ThinkerIterator.Create("VrkP3Beast");
		VrkP3Beast b;
		Array<VrkP3Beast> gone;
		while ((b = VrkP3Beast(it.Next())) != null) if (!(b is "VrkP3Bigfoot")) gone.Push(b);
		for (int i = 0; i < gone.Size(); i++) gone[i].Destroy();
		if (bigfoot != null && bigfoot.Up())
		{
			bigfoot.st = VrkP3Beast.W_PROWL; bigfoot.hunting = false; bigfoot.called = false; bigfoot.inPack = false; bigfoot.vel = (0, 0, 0);
			if (bigfoot.Distance2D(h.Hero()) < 1200) { Vector2 r = bigfoot.Round(bigfoot.wp); bigfoot.SetOrigin((r.x, r.y, FloorAt(r)), false); }
		}
		wildWait = 35 * 6;
	}

	// ---- after a knock-out, VrkHandler has put him back at the checkpoint: put the beat back too
	override void Restored()
	{
		let p = h.Hero();
		h.stage = 99;
		holdTics = 0;
		if (p != null) { safeNew = p.pos; safeOld = p.pos; }
		ClearThrown();
		int reached = pack != null ? max(0, pack.wave) : 0;
		if (pack != null) { pack.Halt(); pack = null; }
		ClearWild();
		if (arena != 0)
		{
			// the waves already beaten stay beaten: the fight starts again at the wave he had reached
			Console.PrintfEx(PRINT_NONOTIFY, "P3DBG knocked out in fight %d: it starts again at wave %d", arena, reached + 1);
			StartArena(arena, reached);
			breathTics = 0;
		}
		if (stage == S_SPAR && jake != null)
		{
			int keep = jake.bossHp;
			jake.Place(SpotPos(SP_RING) + (0, 220, 0), 270);
			StartSpar(keep);
			Say(PickKey("PJ_KO"), jake);
		}
		// "if you fail it like three times ... you can't just keep making me do this forever" (playtest five, A1): the
		// third knock-out at the same thing passes it
		int fk = stage * 100 + prog * 10 + arena;
		if (fk == failKey) fails++; else { failKey = fk; fails = 1; }
		bool pass = fails >= 3;
		if (pass)
		{
			fails = 0;
			Console.PrintfEx(PRINT_NONOTIFY, "VRKWATCH Scandinavia: knocked out a third time at stage %d (step %d, fight %d): it is passed", stage, prog, arena);
			if (pack != null) pack.Finish();
			if (stage == S_SPAR && jake != null) jake.bossHp = 1;
		}
		if (stage == S_DEMON && demon != null && demon.phase == VrkP3Demon.D_ANGER)
		{
			// the Programme working: it comes back with less anger in it (and, after two, slower to rush)
			demonDeaths++;
			demon.Again(SpotPos(SP_DEMON), demonDeaths);
			if (pass) demon.tire = demon.calmFull;
			breathTics = 0;
			if (demonDeaths == 1) Say("P3_PROG_6");                 // Jake said it would happen
			Console.PrintfEx(PRINT_NONOTIFY, "P3DBG knocked out by the demon (%d): it comes back with anger %d, shout %d, opening %d",
				demonDeaths, demon.calmFull, demon.tellLen, demon.windLen);
		}
		if (stage == S_BEARS)
		{
			for (int i = 0; i < bears.Size(); i++)
			{
				let b = bears[i];
				if (b == null || !b.Standing()) continue;
				Actor s = h.FindSpot(SP_BEAR, i);
				if (s != null) b.SetOrigin(s.pos, false);
				b.st = VrkPJBear.B_ENTER; b.stTics = 0;
			}
		}
	}

	// =================================================================================================== drawing
	override void Render(RenderEvent e, int sw, int sh)
	{
		if (fadeTics > 0) Screen.Dim(0, min(1.0, fadeTics / 14.0), 0, 0, sw, sh);
		DrawPJ(e, sw, sh);
		if (onTop != null || h.scActive || h.koKind != 0 || automapactive) return;
		if (doorPrompt > 0) PromptBar(StringTable.Localize(doorPrompt == 1 ? "$P3_PROMPT_IN" : "$P3_PROMPT_OUT"), sw, sh, -1);
		if (holdPrompt > 0 && burritoDone == 0) PromptBar(StringTable.Localize("$P3_PROMPT_HOLD"), sw, sh, -1);       // (no bar: the burrito itself gathers on the block)
		if (stage == S_SPAR && counterHint > 0) Hint(StringTable.Localize("$P3_HINT_COUNTER"), sw, sh, min(1.0, counterHint / 20.0));
		// dev25: Jake's bar is the shared one now (D25BarTick)
		if ((stage == S_BEARS || stage == S_MORNING) && beamHint > 0) Hint(StringTable.Localize("$P3_HINT_BEAM"), sw, sh, min(1.0, beamHint / 20.0));
		if (stage == S_DEMON && angerHint > 0) Hint(StringTable.Localize("$P3_HINT_ANGER"), sw, sh, min(1.0, angerHint / 20.0));
		if (stage == S_NIGHT && prog == 0) Hint(StringTable.Localize("$P3_HINT_WEST"), sw, sh, 1.0);
		if (stage == S_NIGHT && prog > 0 && progWait == 0) DrawProgramme(sw, sh);
		if (stage == S_MORNING && arena == 2)
		{
			let pl = players[consoleplayer].mo;
			if (pl != null && (breathing || pl.health < 60)) CueBreathe(sw, sh, false);
		}
		if (stage == S_DEMON && demon != null && demon.phase == VrkP3Demon.D_ANGER) DrawAnger(sw, sh);
		if (stage == S_DEMON && demon != null && demon.phase != VrkP3Demon.D_DONE) DrawDemonBar(sw, sh);
		if (runTip > 0)
		{
			Font f = h.SpeechFont(sh);
			int sc = h.SpeechScale(sh);
			double a = min(1.0, runTip / 15.0);
			Centred(f, StringTable.Localize("$P3_TIP_RUN1"), sw, sh * 0.30, Color(255, 0xFF, 0xE0, 0x60), a, sc * 5);
			Centred(f, StringTable.Localize("$P3_TIP_RUN2"), sw, sh * 0.30 + f.GetHeight() * sc * 5.6, Color(255, 0xFF, 0xFF, 0xFF), a, sc * 2);
		}
		if (guideSay > 0 && guideText != "")
		{
			Font f = h.SpeechFont(sh);
			int sc = h.SpeechScale(sh);
			Centred(f, StringTable.Localize("$" .. guideText), sw, sh * 0.42, Color(255, 0xFF, 0xE0, 0x60), min(1.0, guideSay / 15.0), sc * 2);
		}
		if (stage == S_DOME && domeHint > 0 && domeHint < 35 * 9) Hint(StringTable.Localize("$P3_HINT_DOME"), sw, sh, min(1.0, domeHint / 20.0));
		if (wildLevel > 0 && stage != S_NIGHT) Hint(StringTable.Localize(wildLevel >= 3 ? "$P3_HINT_WILD3" : "$P3_HINT_WILD"), sw, sh, 1.0);
		if (craving || fedTics > 0) DrawCraving(sw, sh);
		if (shedHint > 0) Hint(StringTable.Localize("$P3_HINT_SHED"), sw, sh, min(1.0, shedHint / 20.0));
	}

	// Jake's three calls, each with its key under it: the same on screen in the drills and in the fight.
	ui void CueBreathe(int sw, int sh, bool call)
	{
		Font f = h.SpeechFont(sh);
		int sc = h.SpeechScale(sh);
		if (call) Centred(f, StringTable.Localize("$P3_CALL_BREATHE"), sw, sh * 0.20, Color(255, 0xB8, 0xDC, 0xFF), 1.0, sc * 3);
		PromptBar(StringTable.Localize("$P3_CUE_BREATHE"), sw, sh, -1);
		// (no bar and nothing to time: his breath shows as a slow pale wash while he is doing it)
		if (breathing) Screen.Dim(0xB8DCFF, 0.05 + 0.04 * sin(level.maptime * 5.0), 0, 0, sw, sh);
	}
	ui void CueStand(int sw, int sh, bool faced)
	{
		Font f = h.SpeechFont(sh);
		int sc = h.SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		// (high on the screen: the speech boxes of whoever is shouting come up in the middle)
		Centred(f, StringTable.Localize("$P3_CALL_STAND"), sw, sh * 0.20, Color(255, 0xF2, 0xC8, 0x5A), 1.0, sc * 3);
		if (faced) Centred(f, StringTable.Localize("$P3_CUE_STAND"), sw, sh * 0.20 + fh * 3.4, Color(255, 0xFF, 0xFF, 0xFF), 1.0, sc * 2);
		else Centred(f, StringTable.Localize("$P3_CUE_TURN"), sw, sh * 0.20 + fh * 3.4, Color(255, 0xF2, 0x50, 0x40), 1.0, sc * 2);
	}
	ui void CueWait(int sw, int sh)
	{
		Font f = h.SpeechFont(sh);
		int sc = h.SpeechScale(sh);
		Centred(f, StringTable.Localize("$P3_CUE_WAIT"), sw, sh * 0.12, Color(255, 0xC8, 0xC0, 0xB0), 1.0, sc * 2);
	}
	ui void CueNow(int sw, int sh)
	{
		Font f = h.SpeechFont(sh);
		int sc = h.SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		Centred(f, StringTable.Localize("$P3_CALL_NOW"), sw, sh * 0.19, Color(255, 0xFF, 0xFF, 0xFF), 1.0, sc * 4);
		Centred(f, StringTable.Localize("$P3_CUE_NOW"), sw, sh * 0.19 + fh * 4.5, Color(255, 0xFF, 0xFF, 0xFF), 1.0, sc * 2);
	}

	ui void CueIce(int sw, int sh, bool iced)
	{
		Font f = h.SpeechFont(sh);
		int sc = h.SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		Centred(f, StringTable.Localize(iced ? "$P3_CALL_BREAK" : "$P3_CALL_THROW"), sw, sh * 0.10, Color(255, 0xB8, 0xDC, 0xFF), 1.0, sc * 3);
		Centred(f, StringTable.Localize(iced ? "$P3_CUE_BREAK" : "$P3_CUE_THROW"), sw, sh * 0.10 + fh * 3.4, Color(255, 0xFF, 0xFF, 0xFF), 1.0, sc * 2);
	}

	ui void DrawProgramme(int sw, int sh)
	{
		if (prog == P_ICE && dummy != null) { CueIce(sw, sh, IsFrozen(dummy)); return; }
		if (prog == P_ARENA)
		{
			let pl = players[consoleplayer].mo;
			if (pl != null && (breathing || pl.health < 60)) CueBreathe(sw, sh, false);
			return;
		}
		if (prog == P_BREATHE) CueBreathe(sw, sh, true);
		else if (prog == P_STAND && jake != null && jake.mode == VrkPJJake.M_DRILL && jake.ds <= VrkPJJake.DR_RUN) CueStand(sw, sh, progFaced);
		else if (prog == P_HIT && jake != null && jake.mode == VrkPJJake.M_DRILL)
		{
			if (jake.ds == VrkPJJake.DR_TALK) CueWait(sw, sh);
			else if (jake.ds == VrkPJJake.DR_OPEN) CueNow(sw, sh);
		}
	}

	// The demon's bar, top middle (playtest five: "at the top ... some sort of health bar ... tell you the status"): its
	// state in words (angry, tiring, shouting, open, kneeling, hiding) and how much anger is left in it.
	ui void DrawDemonBar(int sw, int sh)
	{
		Font f = h.SpeechFont(sh);
		int sc = h.SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		double left = clamp(1.0 - demon.tire / double(max(1, demon.calmFull)), 0.0, 1.0);
		String key = "P3_BAR_ANGRY", face = "P3DBANG";
		Color bar = Color(255, 0xD0, 0x30, 0x28);
		if (demon.phase == VrkP3Demon.D_SAD) { key = "P3_BAR_KNEEL"; face = "P3DBKNL"; left = 0; }
		else if (demon.phase == VrkP3Demon.D_SHAME) { key = "P3_BAR_HIDE"; face = "P3DBKNL"; left = 0; }
		else if (demon.as == VrkP3Demon.A_WINDED || demon.as == VrkP3Demon.A_STAGGER) { key = "P3_BAR_OPEN"; face = "P3DBOPN"; bar = Color(255, 0xFF, 0xFF, 0xFF); }
		else if (demon.as == VrkP3Demon.A_TELL || demon.as == VrkP3Demon.A_RUSH) key = "P3_BAR_SHOUT";
		else if (left < 0.5) { key = "P3_BAR_TIRING"; face = "P3DBTIR"; bar = Color(255, 0xD8, 0x90, 0x30); }
		String t = StringTable.Localize("$" .. key);
		// the drawn frame (UI_DEMONBAR: a 318 x 40 picture: his face goes in the left panel, the bar in the long slot)
		TextureID frm = TexMan.CheckForTexture("P3DBFRM", TexMan.Type_Any);
		double w = floor(sw * 0.46), x = floor(sw * 0.41), y = floor(sh * 0.012), hh = floor(w * 40.0 / 318.0);   // (right of the objective box)
		if (frm.IsValid())
		{
			Screen.DrawTexture(frm, false, x, y, DTA_DestWidthF, w, DTA_DestHeightF, hh, DTA_TopOffset, 0, DTA_LeftOffset, 0);
			double k = w / 318.0;
			double bx = x + 126 * k, by = y + 14 * k, bw = 175 * k, bh = 12 * k;
			if (left > 0) Screen.Dim(bar, 1.0, int(bx), int(by), int(bw * left), int(bh));
			TextureID fc = TexMan.CheckForTexture(face, TexMan.Type_Any);
			if (fc.IsValid())
			{
				Vector2 fs = TexMan.GetScaledSize(fc);
				double fhgt = hh * 1.15, fwid = fhgt * fs.x / max(1.0, fs.y);
				Screen.DrawTexture(fc, false, x + 14 * k, y - hh * 0.075, DTA_DestWidthF, fwid, DTA_DestHeightF, fhgt, DTA_TopOffset, 0, DTA_LeftOffset, 0);
			}
			h.SpeechText(f, x + (w - f.StringWidth(t) * sc) / 2, y + hh + fh * 0.2, t, Color(255, 0xF2, 0xC8, 0x5A), 1.0, sc);
			return;
		}
		// (no picture: the plain bar)
		hh = floor(fh * 2.5);
		h.FlatBox(x, y, w, hh, true, 0.9);
		h.SpeechText(f, x + (w - f.StringWidth(t) * sc) / 2, y + fh * 0.25, t, Color(255, 0xF2, 0xC8, 0x5A), 1.0, sc);
		double bx = x + fh * 0.6, by = y + fh * 1.45, bw = w - fh * 1.2, bh = fh * 0.7;
		Screen.Dim(0x181420, 1.0, int(bx), int(by), int(bw), int(bh));
		if (left > 0) Screen.Dim(bar, 1.0, int(bx) + 2, int(by) + 2, int((bw - 4) * left), int(bh) - 4);
	}

	ui void DrawAnger(int sw, int sh)
	{
		let pl = players[consoleplayer].mo;
		if (pl == null) return;
		if (demon.as == VrkP3Demon.A_TELL || demon.as == VrkP3Demon.A_RUSH) CueStand(sw, sh, demonFaced);
		else if (demon.as == VrkP3Demon.A_PROWL && (breathing || pl.health < 70)) CueBreathe(sw, sh, pl.health < 45 && !breathing);
	}

	// A boss's bar across the top: his name, a word for his state, the thirds marked. (A stand-in until the shared
	// UI_BOSSBAR from dev19 is merged: then give it jake.BossFrac() and the name.)
	ui void DrawBossBar(int sw, int sh, String nameKey)
	{
		Font f = h.SpeechFont(sh);
		int sc = h.SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		double w = floor(sw * 0.5), x = floor((sw - w) / 2), y = floor(sh * 0.012), hh = floor(fh * 2.6);
		h.FlatBox(x, y, w, hh, true, 0.92);
		String name = StringTable.Localize(nameKey);
		String t = name;
		if (jake.bs == VrkPJJake.BS_STAGGER) t = name .. "  " .. StringTable.Localize("$DU_BOSS_DOWN");
		else if (jake.bs == VrkPJJake.BS_YIELD) t = name .. "  " .. StringTable.Localize("$DU_BOSS_YIELD");
		else if (jake.bs == VrkPJJake.BS_TALK || jake.bs == VrkPJJake.BS_RECOVER) t = name .. "  " .. StringTable.Localize("$DU_BOSS_OPEN");
		h.SpeechText(f, x + (w - f.StringWidth(t) * sc) / 2, y + fh * 0.25, t, Color(255, 0xF2, 0xC8, 0x5A), 1.0, sc);
		double bx = x + fh * 0.6, by = y + fh * 1.5, bw = w - fh * 1.2, bh = fh * 0.75;
		Screen.Dim(0x181420, 1.0, int(bx), int(by), int(bw), int(bh));
		double k = jake.BossFrac();
		Color c = jake.BossHittable() ? Color(255, 0xD0, 0x30, 0x28) : Color(255, 0x88, 0x88, 0x88);
		if (k > 0) Screen.Dim(c, 1.0, int(bx) + 2, int(by) + 2, int((bw - 4) * k), int(bh) - 4);
		for (int i = 1; i <= 2; i++) Screen.Dim(0xF2C85A, 1.0, int(bx + bw * i / 3.0), int(by), 2, int(bh));     // the thirds
	}

	// the craving: a thought bubble with a burrito in it, up and to the right of his face on the status bar
	ui void DrawCraving(int sw, int sh)
	{
		TextureID t = TexMan.CheckForTexture(craving ? "P3CRAV" : "P3CRAVF", TexMan.Type_Any);
		if (!t.IsValid()) return;
		Vector2 ts = TexMan.GetScaledSize(t);
		double hgt = sh * 0.13, wid = hgt * ts.x / ts.y;
		double a = craving ? 1.0 : min(1.0, fedTics / 20.0);
		double bob = craving ? sin(level.maptime * 6) * sh * 0.004 : 0;
		Screen.DrawTexture(t, false, sw / 2 + sh * 0.09, sh - h.ViewBottomFace(sh) - hgt * 0.75 + bob,
			DTA_DestWidthF, wid, DTA_DestHeightF, hgt, DTA_Alpha, a, DTA_TopOffset, 0, DTA_LeftOffset, 0);
	}

	override String TraceExtra()
	{
		String s = String.Format("st %d seg %d f %d%d%d sat %d", stage, courseSeg, didStumps, didLog, didGorge, bearsSat);
		if (demon != null) s = s .. String.Format(" dm %.0f %.0f %d as %d %d tire %d/%d", demon.pos.x, demon.pos.y, demon.phase, demon.as, demon.asTics, demon.tire, demon.calmFull);
		s = s .. String.Format(" prog %d br %d scm %d opt %d dd %d", prog, breathTics, h.scActive ? h.scMode : 0, ext.optCur, demonDeaths);
		s = s .. String.Format(" mn %d", h.mini != null ? int(h.mini.needle * 100) : -1);
		{
			let pl = h.Hero();
			if (pl != null) s = s .. String.Format(" am %d %d %d hd %s own %d%d%d", pl.CountInv("VrkBullets"), pl.CountInv("VrkShells"), pl.CountInv("VrkFuel"),
				pl.player != null && pl.player.ReadyWeapon != null ? pl.player.ReadyWeapon.GetClassName() : 'none',
				pl.CountInv("VrkRifle"), pl.CountInv("VrkShotgun"), pl.CountInv("VrkChainsaw"));
		}
		if (jake != null && jake.mode == VrkPJJake.M_DRILL) s = s .. String.Format(" dr %d %d", jake.ds, jake.dsTics);
		for (int i = 0; i < bears.Size(); i++) if (bears[i] != null && bears[i].Standing()) s = s .. String.Format(" b %.0f %.0f", bears[i].pos.x, bears[i].pos.y);
		s = s .. String.Format(" wl %d ar %d left %d ice %d", wildLevel, arena != 0 || prog == P_ARENA, pack != null ? pack.Left() : 0, dummy != null ? (IsFrozen(dummy) ? 2 : 1) : 0);
		if (dummy != null) s = s .. String.Format(" du %.0f %.0f", dummy.pos.x, dummy.pos.y);
		let it = ThinkerIterator.Create("VrkP3Beast");
		VrkP3Beast w;
		VrkP3Beast nearB = null;
		while ((w = VrkP3Beast(it.Next())) != null) if (w.Up() && (nearB == null || w.Distance2D(h.Hero()) < nearB.Distance2D(h.Hero()))) nearB = w;
		if (nearB != null && nearB.Distance2D(h.Hero()) < 2000) s = s .. String.Format(" w %.0f %.0f %d %d %d", nearB.pos.x, nearB.pos.y, nearB.st, nearB.health, IsFrozen(nearB));
		return s;
	}

	// =================================================================================================== cheats menu
	override void Skip(int k)
	{
		if (h.scActive) h.SkipScene();
		RunTest(1300 + k);
	}

	// =================================================================================================== test harness
	// +set vrk_scene N:
	//  1301 the card            1302 walk up: the meeting      1303 the course (vrk_step 0..3: from that mark)
	//  1304 into the ring: sparring (vrk_step: counters already made)   1305 at the door: dinner   1306 dinner, the block
	//  1307 by the fire         1308 night: the walk west, the demon    1309 the demon sits: the question
	//  1310 shame: behind the tree   1311 the cloak, then morning       1312 morning: Jake, the bears
	//  1313 do me               1314 goodbye and the end       1315 the cloak from outside (vrk_step 1/2: view)
	//  1316 fall in the pool    1317 the way in, from the start         1318 the walk out with Jake
	//  1319 the whole course from its start   1320 the block, ready to hold   1321 the bear on top
	//  1322 the open tundra from the north    1330 the whole level, scripted (needs vrk_autoadv and pj_bot)
	//  1325 the Punany Programme: the pep talk and the three drills (pj_bot 1 does them; vrk_step 1: gets each wrong once)
	//  1308/1309 with pj_bot 1, the demon: vrk_step 0 does the Programme, 1 also punches at the wrong time, 2 turns his
	//  back and never hits (he is knocked out: the Programme working), 3 only stands and breathes
	override void RunTest(int n)
	{
		let p = h.Hero();
		let v = Vran(p);
		testScene = n;
		int step = CVar.FindCVar("vrk_step").GetInt();
		Console.PrintfEx(PRINT_NONOTIFY, "P3DBG running test scene %d step %d", n, step);
		h.stage = 99;
		Vector3 rc = SpotPos(SP_RING);
		switch (n)
		{
		case 1301: SetStage(S_CARD); h.StartScene('p3_card'); break;
		case 1302: SetStage(S_ARRIVE); h.Put(-110, -520, 90); break;
		case 1303:
		case 1319:
			SetStage(S_COURSE); ResetCourse();
			if (jake) { jake.Place(SpotPos(SP_LANE0), 270); jake.Pace(SpotXY(SP_LANE0), SpotXY(SP_LANE1)); }
			if (n == 1303)
			{
				courseSeg = clamp(step, 0, 3);
				didStumps = courseSeg >= 1; didLog = courseSeg >= 2; didGorge = courseSeg >= 3;
				static const int st0[] = { 0, 5, 7, 10 };
				botWp = st0[courseSeg];
			}
			{ Vector3 s = SpotPos(SP_COURSE0 + courseSeg); h.Put(s.x, s.y, 180); }
			break;
		case 1304:
			SetStage(S_RING);
			if (jake) { jake.Place(rc + (-120, 60, 0), 0); jake.counters = clamp(step, 0, 2); }
			h.Put(rc.x + 300, rc.y, 180);
			break;
		case 1305: SetStage(S_DINNER); if (jake) jake.Idle(); { Vector3 d = SpotPos(SP_DOOR_OUT); h.Put(d.x, d.y - 10, 90); } break;
		case 1306: SetStage(S_DINNER); GoIn(); break;
		case 1307: SetStage(S_FIRE); GoIn(); h.StartScene('p3_fire'); break;
		case 1308: Nightfall(); { Vector3 w = SpotPos(SP_WOODS); h.Put(w.x + (step == 1 ? 1400 : 0), w.y, 180); } break;
		case 1309:
			Nightfall(); { Vector3 d = SpotPos(SP_DEMON); h.Put(d.x + 120, d.y, 180); StartDemon(); }
			if (demon) demon.tire = demon.calmFull;
			break;
		case 1310:
			Nightfall(); { Vector3 d = SpotPos(SP_DEMON); h.Put(d.x, d.y, 135); StartDemon(); }
			if (demon) demon.GoHide(Nearest("VrkP3BigPine", SpotXY(SP_HIDE)));
			break;
		case 1311:
			Nightfall(); { Vector3 d = SpotPos(SP_HIDE); h.Put(d.x + 160, d.y - 160, 135); StartDemon(); }
			if (demon) { demon.GoHide(Nearest("VrkP3BigPine", SpotXY(SP_HIDE))); Vector3 d = SpotPos(SP_HIDE); demon.SetOrigin((d.x - 40, d.y + 40, 0), false); }
			h.StartScene('p3_shame');
			break;
		case 1312: MakeWizard(); Morning(); if (step == 1) { Vector3 j = SpotPos(SP_MORN_JAKE); h.Put(j.x - 240, j.y, 0); } break;
		case 1313:
			MakeWizard(); Morning(); SetStage(S_DOME);
			if (jake) { jake.Place(SpotPos(SP_DOME), 270); jake.Stand(270); jake.arrived = true; }
			{ Vector3 d = SpotPos(SP_DOME); h.Put(d.x, d.y - 260, 90); }
			break;
		case 1314:
			MakeWizard(); SetStage(S_BYE);
			if (jake) { jake.Place(SpotPos(SP_DOME), 270); jake.Stand(270); }
			{ Vector3 d = SpotPos(SP_DOME); h.Put(d.x, d.y - 200, 90); }
			h.StartScene('p3_bye');
			break;
		case 1315:
			MakeWizard(); SetStage(S_MORNING); h.Put(rc.x, rc.y + 200, 270);
			if (v) { v.CycleView(); if (step == 2) v.CycleView(); }
			break;
		case 1316:
			SetStage(S_COURSE); ResetCourse();
			if (jake) { jake.Place(SpotPos(SP_LANE0), 270); jake.Pace(SpotXY(SP_LANE0), SpotXY(SP_LANE1)); }
			h.Put(2330, 700, 180);
			break;
		case 1317: SetStage(S_ARRIVE); break;
		case 1318: SetStage(S_ARRIVE); h.Put(-110, -380, 90); h.StartScene('p3_meet'); break;
		case 1320:
			SetStage(S_BURRITO); GoIn(); h.SkipScene(); SetStage(S_BURRITO);
			{ Vector3 b = SpotPos(SP_BLOCK); h.Put(b.x - 70, b.y - 40, 30); }
			break;
		case 1321:
			MakeWizard(); Morning(); BearsCome(); h.Put(rc.x, rc.y, 90);
			if (bears.Size() > 0) { bears[0].SetOrigin((rc.x, rc.y + 70, 0), false); bears[0].st = VrkPJBear.B_COME; }
			break;
		case 1322: SetStage(S_ARRIVE); h.Put(0, 3000, 270); break;
		case 1325: SetStage(S_FIRE); GoIn(); Nightfall(); StartProgramme(); break;
		case 1326:                                                                                          // the Ice Bolt lesson, then the pack (vrk_step 1: straight to the pack)
			SetStage(S_FIRE); GoIn(); Nightfall(); GoOut();
			if (jake) { jake.Place((p.pos.x, p.pos.y - 150, 0), 90); jake.Stand(90); }
			if (step == 1) { VrkSpells.Grant(p, "ice", true); StartArena(1); }
			else { prog = P_TALK; h.StartScene('p3_ice1'); }
			break;
		case 1327:                                                                                          // morning: the hunters, then Bigfoot (vrk_step 1: after a good Aim the beam)
			MakeWizard(); VrkSpells.Grant(p, "ice"); beamGood = step == 1; Morning();
			break;
		case 1328: SetStage(S_DINNER); if (jake) jake.Idle(); h.Put(500, -520, 90); break;                 // at the wood shed
		case 1329:                                                                                          // never stuck: a step left alone (vrk_step = the stage to stand in: 9 night, 10 the demon sat down, 12 the bears)
			if (step == 12) { MakeWizard(); Morning(); arenaWait = 0; BearsCome(); h.Put(rc.x, rc.y - 500, 90); }
			else if (step == 10) { Nightfall(); { Vector3 d = SpotPos(SP_DEMON); h.Put(d.x + 600, d.y, 180); StartDemon(); } if (demon) demon.tire = demon.calmFull; }
			else { Nightfall(); GoOut(); if (jake) { jake.Place((p.pos.x, p.pos.y - 150, 0), 90); jake.Idle(); } }
			break;
		case 1323: SetStage(S_DINNER); if (jake) jake.Idle(); h.Put(0, 1900 + step * 500, 90); break;      // the wild: north of the ring (vrk_step 0..3: further out)
		case 1324:                                                                                          // Bigfoot, close
			SetStage(S_DINNER); if (jake) jake.Idle(); h.Put(0, 2700, 90);
			if (bigfoot) { bigfoot.SetOrigin((0, 3200, 0), false); bigfoot.SetZ(bigfoot.floorz); }
			if (step == 1) MakeWizard();
			break;
		case 1330:
			// the whole level; vrk_step picks it up later: 6 from the end of the sparring, 9 from nightfall, 11 from morning
			botWp = 0;
			if (step == 6) { h.Put(rc.x + 200, rc.y, 180); if (jake) { jake.Place(rc + (-120, 60, 0), 0); jake.counters = 3; } EndSpar(); }
			else if (step == 9) { GoIn(); Nightfall(); StartProgramme(); }
			else if (step == 11) { MakeWizard(); Morning(); }
			else { SetStage(S_CARD); h.StartScene('p3_card'); }
			break;
		}
	}

	int frWait;
	bool standMissed2;
	override void TestTick(int t)
	{
		let p = h.Hero();
		if (p == null) return;
		bool bot = Bot();
		if (t % 175 == 0)
			Console.PrintfEx(PRINT_NONOTIFY, "P3DBG t %d stage %d health %d pos %.0f %.0f %.0f seg %d counters %d sat %d scene %s wiz %d room %s",
				t, stage, p.health, p.pos.x, p.pos.y, p.pos.z, courseSeg, jake ? jake.counters : -1, bearsSat, h.scId, wizard, RoomName(p.pos.xy));
		if (!bot || h.scActive || onTop != null) return;
		if (frWait > 0) { frWait--; return; }
		if (testScene == 1323 || testScene == 1324)
		{
			// the scripted player in the wild: faces the nearest one and chops as it comes in (vrk_step 9: never chops)
			let it = ThinkerIterator.Create("VrkP3Beast");
			VrkP3Beast b, near = null;
			while ((b = VrkP3Beast(it.Next())) != null) if (b.Up() && (near == null || p.Distance2D(b) < p.Distance2D(near))) near = b;
			if (near != null && p.Distance2D(near) < 900) BotFight(p, near, t);
			return;
		}
		bool full = testScene == 1330;
		// a fight against a crowd: the scripted player turns to the nearest and uses what he has
		if (pack != null && (arena != 0 || prog == P_ARENA))
		{
			VrkP3Beast nb = null;
			for (int i = 0; i < pack.alive.Size(); i++)
			{
				let b = VrkP3Beast(pack.alive[i]);
				if (b != null && b.health > 0 && (nb == null || p.Distance2D(b) < p.Distance2D(nb))) nb = b;
			}
			if (nb != null) BotFight(p, nb, t);
			return;
		}
		if (stage == S_NIGHT && prog == P_ICE && dummy != null)
		{
			// the lesson: a bolt at the snowman, then the fists
			AimAt(p, dummy, 28);
			if (!IsFrozen(dummy)) { if ((t % 40) == 0) h.FirePlayerWeapon("VrkSpellIce", "Fire"); }
			else
			{
				if (p.Distance2D(dummy) > 60) BotWalk(p, dummy.pos.xy, 9, 50);
				if ((t % 14) == 0) BotPunch();
			}
			return;
		}
		switch (stage)
		{
		case S_ARRIVE:
			if (full && jake) { BotWalk(p, jake.pos.xy, 12); }
			break;
		case S_WALK:
			if ((full || testScene == 1318) && jake)
			{
				if (!jake.arrived) BotWalk(p, jake.pos.xy, 12, 170);
				else BotWalk(p, SpotXY(SP_START), 11, 100);
			}
			break;
		case S_COURSE:
			if (full || testScene == 1303 || testScene == 1319) CourseBot(p);
			break;
		case S_RING:
			if (full || testScene == 1303 || testScene == 1319) BotWalk(p, SpotXY(SP_RING) + (300, 0), 10, 60);
			break;
		case S_SPAR:
			if (jake)
			{
				p.angle = p.AngleTo(jake);
				// the scripted player walks in and punches
				if (p.Distance2D(jake) > 70) BotWalk(p, jake.pos.xy, 9, 60);
				if ((t % 14) == 0 && p.Distance2D(jake) < 110) BotPunch();
			}
			break;
		case S_DINNER:
			if (full && jake)
			{
				Vector3 d = SpotPos(SP_DOOR_OUT);
				if (!jake.arrived) BotWalk(p, jake.pos.xy, 12, 170);
				else if ((p.pos.xy - d.xy).Length() > 60) BotWalk(p, d.xy, 12, 40);
				else { p.angle = 90; GoIn(); }
			}
			break;
		case S_BURRITO:
			if (burritoDone == 0 && (full || testScene == 1306 || testScene == 1320))
			{
				Actor b = h.FindSpot(SP_BLOCK);
				if (b) { h.Put(b.pos.x - 70, b.pos.y - 40, p.AngleTo(b)); p.angle = p.AngleTo(b); forceHold = true; }
			}
			else forceHold = false;
			break;
		case S_NIGHT:
			if (prog != 0)
			{
				// the scripted player does the drills (vrk_step 1: looks away from the first rush, and hits early once)
				int wrong = CVar.FindCVar("vrk_step").GetInt() == 1;
				forceBreath = prog == P_BREATHE;
				if (jake == null || jake.mode != VrkPJJake.M_DRILL) break;
				p.angle = p.AngleTo(jake);
				if (prog == P_STAND && wrong && !standMissed) p.angle += 180;
				if (prog == P_HIT && jake.ds == VrkPJJake.DR_OPEN && (t % 20) == 0) BotPunch();
				if (prog == P_HIT && wrong && !standMissed2 && jake.ds == VrkPJJake.DR_TALK && jake.dsTics == 30) { standMissed2 = true; BotPunch(); }
				break;
			}
			forceBreath = false;
			if (full && p.pos.y < -3200) { GoOut(); frWait = 20; break; }
			if (full || testScene == 1308 || testScene == 1325) { BotWalk(p, SpotXY(SP_DEMON), 14, 300); }
			break;
		case S_DEMON:
			if (demon == null) break;
			p.angle = p.AngleTo(demon);
			if (demon.phase == VrkP3Demon.D_ANGER)
			{
				// the scripted player does the Programme: faces it, breathes when he is low, hits in the opening
				// (vrk_step 1: punches at the wrong time as well; 2: turns his back and never hits; 3: only stands and breathes)
				int stp = CVar.FindCVar("vrk_step").GetInt();
				forceBreath = (p.health < 60 || stp == 3) && demon.as == VrkP3Demon.A_PROWL && stp != 2;
				if (stp == 2) p.angle += 180;
				else if (stp != 3 && demon.as != VrkP3Demon.A_TELL && demon.as != VrkP3Demon.A_RUSH)
				{
					if (p.Distance2D(demon) > 70) BotWalk(p, demon.pos.xy, 9, 60);
					if ((t % 12) == 0 && p.Distance2D(demon) < 110) BotPunch();
				}
				if (stp == 1 && (t % 70) == 0) BotPunch();
			}
			else if (demon.phase == VrkP3Demon.D_SAD || demon.phase == VrkP3Demon.D_SHAME)
			{
				forceBreath = false;
				if (p.Distance2D(demon) > 100) BotWalk(p, demon.pos.xy, 8, 60);
				else
				{
					// the harness picks by the digits of vrk_pick (it can use up several a choice): all ones is the good answer
					// (vrk_step 4: the pat answer once first, to see it go back to anger)
					String digits = "";
					for (int i = 0; i < 400; i++) digits = digits .. ((CVar.FindCVar("vrk_step").GetInt() == 4 && ext.pickIdx == 0) ? "0" : "1");
					CVar.FindCVar("vrk_pick").SetString(digits);
					TalkTo(demon); frWait = 10;
				}
			}
			break;
		case S_MORNING:
			if (jake && (full || testScene == 1312)) BotWalk(p, jake.pos.xy, 12, 200);
			break;
		case S_BEARS:
			if ((t % 40) == 0)
			{
				for (int i = 0; i < bears.Size(); i++)
				{
					let b = bears[i];
					if (b == null || !b.Standing() || p.Distance2D(b) > 900) continue;
					AimAt(p, b, 30);
					h.FirePlayerWeapon("VrkPJStaff", "Fire");
					break;
				}
			}
			break;
		case S_DOME:
			if (jake && jake.arrived)
			{
				Vector3 d = SpotPos(SP_DOME);
				if ((p.pos.xy - (d.x, d.y - 240)).Length() > 60) BotWalk(p, (d.x, d.y - 240), 12, 40);
				else if ((t % 60) == 30) { AimAt(p, jake, 30); h.FirePlayerWeapon("VrkPJStaff", "Fire"); }
			}
			else if (jake && full) BotWalk(p, jake.pos.xy, 10, 260);
			break;
		}
	}

	// The scripted player in a fight: the rifle or the shotgun if he has shots for them, else an Ice Bolt and then a
	// blow on whatever is frozen, else the staff's thought or the fists (and the chop as it leaps).
	void BotFight(PlayerPawn p, VrkP3Beast b, int t)
	{
		AimAt(p, b, b.height * 0.5);
		double d = p.Distance2D(b);
		if (CVar.FindCVar("vrk_step").GetInt() == 9) return;                      // never fights (to lose)
		// he keeps moving across a rifle's line, as anyone would; hurt, he goes for whatever food is lying near
		if (b.hasRifle && d > 150) p.vel.xy = (cos(p.angle + 90), sin(p.angle + 90)) * (((t / 50) % 2) ? 7.0 : -7.0);
		if (p.health < 60)
		{
			let fi = BlockThingsIterator.Create(p, 500);
			Actor food = null;
			int seen = 0;
			while (fi.Next() && seen < 60) { seen++; if (fi.thing is "VrkFood" && (food == null || p.Distance2D(fi.thing) < p.Distance2D(food))) food = fi.thing; }
			if (food != null) p.vel.xy = (food.pos.xy - p.pos.xy).Unit() * 9;
		}
		if ((t % 8) != 0) return;
		if (b.st == VrkP3Beast.W_LEAP && d < 125) { BotSwing(p); pressTic = level.maptime; return; }
		if (IsFrozen(b) && d < 80) { BotSwing(p); return; }
		if (p.CountInv("VrkShells") > 0 && p.FindInventory("VrkShotgun") && d < 400) { p.A_SelectWeapon("VrkShotgun"); if ((t % 48) == 0) h.FirePlayerWeapon("VrkShotgun", "Fire"); return; }
		if (p.CountInv("VrkBullets") > 0 && p.FindInventory("VrkRifle")) { p.A_SelectWeapon("VrkRifle"); if ((t % 48) == 0) h.FirePlayerWeapon("VrkRifle", "Fire"); return; }
		if (p.FindInventory("VrkSpellIce") && !IsFrozen(b)) { p.A_SelectWeapon("VrkSpellIce"); if ((t % 24) == 0) h.FirePlayerWeapon("VrkSpellIce", "Fire"); return; }
		if (wizard) { p.A_SelectWeapon("VrkPJStaff"); if ((t % 40) == 0) h.FirePlayerWeapon("VrkPJStaff", "Fire"); return; }
		if (d > 70) BotWalk(p, b.pos.xy, 9, 60);
		if ((t % 16) == 0) BotPunch();
	}

	void BotSwing(PlayerPawn p)
	{
		if (wizard) { p.A_SelectWeapon("VrkPJStaff"); h.FirePlayerWeapon("VrkPJStaff", "AltFire"); }
		else BotPunch();
	}

	void AimAt(PlayerPawn p, Actor a, double z)
	{
		p.angle = p.AngleTo(a);
		double dz = (a.pos.z + z) - (p.player ? p.player.viewz : p.pos.z + 41);
		p.pitch = -atan2(dz, max(1.0, p.Distance2D(a)));
	}

	// walk the scripted player toward a point (round trees: a nudge sideways when he is not getting anywhere)
	Vector2 botLast; int botStuck;
	void BotWalk(PlayerPawn p, Vector2 to, double spd, double stopAt = 60)
	{
		Vector2 d = to - p.pos.xy;
		if (d.Length() < stopAt) return;
		p.angle = atan2(d.y, d.x);
		Vector2 dir = d.Unit();
		if ((p.pos.xy - botLast).Length() < 2) botStuck++; else botStuck = max(0, botStuck - 1);
		botLast = p.pos.xy;
		if (botStuck > 6) dir = (-dir.y, dir.x);
		if (botStuck > 40) botStuck = 0;
		p.vel.xy = dir * spd;
	}

	// A scripted player for the course: from mark to mark at walking pace, jumping at the edges.
	void CourseBot(PlayerPawn p)
	{
		// start, four stumps, the bank, the log's two ends, the run-up, the gorge's lip, the far side, the net, the top
		static const double wx[] = { 2400, 2284, 2164, 2044, 1924, 1816, 1770, 1500, 1440, 1236, 992, 928, 864, 792 };
		static const double wy[] = { 640, 632, 672, 616, 660, 640, 640, 640, 640, 640, 640, 640, 640, 640 };
		static const int jmp[] = { 0, 96, 96, 96, 96, 96, 0, 0, 0, 0, 250, 60, 60, 60 };    // jump this far from the mark
		if (botWp >= 14) return;
		// after a fall, carry on from the mark after where he was put back
		if (fadeTics == 13)
		{
			static const int segStart[] = { 0, 5, 7, 10 };
			botWp = segStart[clamp(courseSeg, 0, 3)];
		}
		Vector2 to = (wx[botWp], wy[botWp]);
		Vector2 d = to - p.pos.xy;
		bool onGround = p.pos.z <= p.floorz + 0.5;
		bool passed = onGround && botWp >= 10 && p.pos.x < wx[botWp] + 8 && abs(d.y) < 90;    // landed beyond the mark
		if ((d.Length() < 26 && (onGround || jmp[botWp] == 0)) || passed)
		{
			botWp++;
			Console.PrintfEx(PRINT_NONOTIFY, "P3BOT reached mark %d at %.0f %.0f z %.0f", botWp, p.pos.x, p.pos.y, p.pos.z);
			return;
		}
		p.angle = atan2(d.y, d.x);
		if (!onGround)
		{
			if (botWp >= 11) p.vel.xy = d.Unit() * 4;      // up the net: he keeps pushing forward in the air, as a player does
			return;
		}
		// a jump: from the stated distance, at the speed that lands him on the mark (about 16 tics in the air)
		if (jmp[botWp] > 0 && d.Length() <= jmp[botWp] && d.Length() > 30)
		{
			p.vel.xy = d.Unit() * (d.Length() / 16.0);
			p.vel.z = 8;
			return;
		}
		p.vel.xy = d.Unit() * min(8.3, max(4.0, d.Length()));
	}
}

// ---------------------------------------------------------------------------------------------------------------
// The scenes of Part 3, in playing order (same step language as VrkScripts in vrk_scene.zs).
class VrkP3Scripts play
{
	static void Get(Name id, out Array<String> s)
	{
		VrkP3DuelScripts.Get(id, s);                   // the duel in the same forest (MAP11): zscript/p3_duel.zs
		if (s.Size() > 0) return;
		// Jake pushing him on (talked to at any time): his line for where the next thing is, then the offer
		for (int hn = 1; hn <= 10; hn++)
		{
			Name helpId = "p3_help" .. hn;
			if (id != helpId) continue;
			s.Push("P3_HELP_" .. hn);
			s.Push("choose help P3_OPT_OK P3_OPT_TAKEME");
			s.Push("do helpanswer");
			return;
		}
		if (id == 'p3_card')
		{
			s.Push("card P3_CARD");
			s.Push("nar P3_WHERE");
		}
		else if (id == 'p3_meet')
		{
			s.Push("P3_MEET_1"); s.Push("P3_MEET_2"); s.Push("P3_MEET_3"); s.Push("P3_MEET_4");
			s.Push("do lookboard");
			s.Push("P3_MEET_5"); s.Push("P3_MEET_6"); s.Push("P3_MEET_7");
			s.Push("P3_MEET_8");
			s.Push("P3_SKI_TRAIN_IN"); s.Push("card P3_CARD_SKI_TRAIN");
			s.Push("skisession training"); s.Push("P3_SKI_TRAIN_OUT");
		}
		else if (id == 'p3_course') { s.Push("P3_COURSE_1"); s.Push("P3_COURSE_CHOP"); }
		else if (id == 'p3_spar') { s.Push("P3_SPAR_1"); s.Push("P3_SPAR_2"); }
		else if (id == 'p3_counter1') { s.Push("P3_SPAR_C1"); s.Push("P3_SPAR_C2"); }
		else if (id == 'p3_beef')
		{
			s.Push("P3_BEEF_1"); s.Push("nar P3_NOBURRITO"); s.Push("do craving");
		}
		else if (id == 'p3_manifest')
		{
			s.Push("P3_MAN_1"); s.Push("P3_MAN_2"); s.Push("P3_MAN_3"); s.Push("nar P3_POCKET");
		}
		else if (id == 'p3_fire')
		{
			s.Push("still P3CSFIRE");
			for (int i = 1; i <= 10; i++) s.Push("P3_FIRE_" .. i);
			s.Push("P3_FIRE_12"); s.Push("P3_FIRE_13");                       // DESIGN_ADDITIONS: Jake, more
			s.Push("P3_FIRE_11");
		}
		else if (id == 'p3_prog1')
		{
			s.Push("P3_PROG_1"); s.Push("P3_PROG_R1"); s.Push("P3_PROG_2");
			s.Push("P3_SKI_PROVE_IN"); s.Push("card P3_CARD_SKI_PROVE");
			s.Push("skisession proving"); s.Push("P3_SKI_PROVE_OUT");
			s.Push("P3_PROG_3");
		}
		else if (id == 'p3_prog2') s.Push("P3_PROG_4");
		else if (id == 'p3_prog3') { s.Push("P3_PROG_5"); s.Push("P3_PROG_R2"); }
		else if (id == 'p3_prog4') { s.Push("P3_PROG_6"); s.Push("P3_PROG_W"); s.Push("P3_PROG_R3"); s.Push("P3_PROG_7"); }
		else if (id == 'p3_ice1') { s.Push("P3_ICE_1"); s.Push("P3_ICE_2"); s.Push("P3_ICE_3"); s.Push("P3_ICE_4"); }
		else if (id == 'p3_ice2') { s.Push("P3_ICE_5"); s.Push("P3_ICE_6"); s.Push("P3_ICE_7"); }
		else if (id == 'p3_sad')
		{
			// (the lines of 'p3_help1' to 'p3_help10' are below this)
			s.Push("P3_DEM_SAD"); s.Push("P3_DONTBE");
			s.Push("choose demon P3_OPT_PAT P3_OPT_GOOD");
			s.Push("if demon 0 P3_DEM_PAT");
			s.Push("if demon 1 P3_DEM_GOOD");
			s.Push("do demonanswer");
		}
		else if (id == 'p3_shame')
		{
			s.Push("P3_SHAME_1"); s.Push("P3_SHAME_2");
			// The demon's last moment is this level's story beam (DESIGN_COMBAT.md section 5). It is not played as a game
			// yet: the web page (the beam game) has no hole for the demon, and nothing drawn by the engine may stand in
			// for it (the owner's rule of 2 December). When the page has one, put these two steps here:
			//     s.Push("aimbeam demon"); s.Push("do demonbeam");
			s.Push("do demonstars"); s.Push("wait 45");
			s.Push("still P3CSCLK"); s.Push("do cloak"); s.Push("nar P3_CLOAK");
		}
		else if (id == 'p3_morning') { s.Push("P3_MORN_1"); s.Push("P3_MORN_2"); s.Push("P3_MORN_3"); }
		else if (id == 'p3_wolverine') s.Push("P3_WOLV");
		else if (id == 'p3_dome') s.Push("P3_DOME");
		else if (id == 'p3_notreal') { s.Push("P3_NOTREAL"); s.Push("nar P3_CYNIC"); }
		else if (id == 'p3_bye')
		{
			for (int i = 1; i <= 5; i++) s.Push("P3_BYE_" .. i);
			s.Push("P3_SKI_ESCAPE_IN"); s.Push("card P3_CARD_SKI_ESCAPE");
			s.Push("skisession escape"); s.Push("P3_SKI_ESCAPE_OUT");
			s.Push("card P3_CARD_MAP");
			s.Push("card P3_CARD_END");
			s.Push("do done");
			s.Push("map open");
		}
	}
}
