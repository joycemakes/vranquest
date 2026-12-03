// Part Four, The Gathering (MAP04, dev11, 2 December 2026): the level, stage by stage (DESIGN_PART4_GATHERING.md), as
// an event handler loaded for MAP04 only (MAPINFO: EventHandlers = "VrkP4Handler").
//
// It borrows episode one's VrkHandler as the old Kitchen did: scenes, cards, speech boxes, narration captions, barks,
// checkpoints, knock-outs (death: back to the last checkpoint) and the mini-game kit are VrkHandler's. This handler
// fills VrkHandler's scene list with its own steps (P4Scripts, the same step language as VrkScripts), notices when a
// scene has ended, points the speech boxes at the household, and draws the objective and the E prompts.
//
// Stages: 0 home (plates, the fridge), 1 the knife, the Cook, 2 clear the house (four waves), 3 the garage (the
// Uncle), 4 the driveway (the Landlord; the Son goes out of the window if alive), 5 the escape (bag, gardens, the
// police, the bus stop). A checkpoint at the start of each, at the back door and at the street. The watchdog
// (VrkWatch, DESIGN_PLAYTEST4.md A1) watches every fight. The end card says how many of the house are dead.
//
// Test harness (+set p4_scene N, with +set vrk_autoadv N so scenes and mini-games answer themselves):
//   1 the start   2 the knife   3 clear the house   4 the garage   5 the driveway   6 the escape (bag)   7 the gardens
//   20 the whole level played by itself from the title card to END OF PART FOUR (god mode), 22..27 the same from
//   stage N-20. p4_spare 1 (default): the run leaves the Grandmother and the Son alone; 0: it kills them too.
//   Lines starting VRKP4 in the console say what happened.

class P4Scripts play
{
	static void Get(Name id, out Array<String> s)
	{
		s.Clear();
		if (id == 'p4intro')            { s.Push("card P4_CARD_TITLE"); s.Push("nar P4_HOME"); }
		else if (id == 'p4plate_aunt')  { s.Push("P4_AUNT_PLATE"); s.Push("mini hold P4SMILE P4_MINI_SMILE"); }
		else if (id == 'p4plate_uncle') { s.Push("P4_UNCLE_PLATE"); s.Push("mini hold P4SMILE P4_MINI_SMILE"); }
		else if (id == 'p4plate_cook')  { s.Push("P4_COOK_PLATE"); s.Push("mini hold P4SMILE P4_MINI_SMILE"); }
		else if (id == 'p4fridge')
		{
			// CS24 (dev24): a stop-motion cutscene (cs24_motion.zs). Was: still P4CSBUR, nar P4_FORTY, nostill,
			// card P4_CARD_QUIET (the same narration and card, in the same order).
			// the fridge door opens on his empty shelf
			s.Push("shot C24BUF1"); s.Push("frames 0 C24BUF1"); s.Push("pan 60 0.5 0.5 1.0 0.5 0.47 1.08");
			s.Push("wait 16");
			s.Push("frames 0 C24BUF2"); s.Push("blink FFFFFF 10"); s.Push("shake 6 4");
			s.Push("wait 34");
			// the counter, the platter; cut close on "With", a jolt on "toothpicks"
			// Forty(0) pieces.(1) With(2) toothpicks.(3)
			s.Push("shot C24BUW"); s.Push("frames 7 C24BUW"); s.Push("boil 2"); s.Push("pan 120 0.45 0.55 1.0 0.32 0.62 1.3");
			s.Push("keys FORTY TOOTHPICKS");
			s.Push("at w2 shot C24BUC1"); s.Push("at w2 frames 6 C24BUC1 C24BUC2"); s.Push("at w2 pan 60 0.5 0.5 1.05 0.5 0.45 1.2");
			s.Push("at w2 keys FORTY TOOTHPICKS"); s.Push("at w3 shake 10 7");
			s.Push("nar P4_FORTY");
			s.Push("wait 24");
			// his face in the fridge light; one twitch
			s.Push("shot C24BUV1"); s.Push("frames 0 C24BUV1/34 C24BUV2/5 C24BUV1/0"); s.Push("pan 70 0.5 0.45 1.0 0.5 0.42 1.08");
			s.Push("wait 64");
			s.Push("nostill"); s.Push("card P4_CARD_QUIET");
		}
		else if (id == 'p4lord')        { s.Push("P4_LORD_ARRIVE"); }
		else if (id == 'p4house')       { s.Push("card P4_CARD_HOUSE"); }
		else if (id == 'p4fence')       { s.Push("mini stop P4FENCE P4_MINI_FENCE"); }
		else if (id == 'p4bus')
		{
			// CS31 (dev31): in stop motion (cs24_motion.zs). Was: still P4CSBUS, nar P4_OVER, still P4PHONE, P4_V_STAY,
			// P4_JAKE_FREE, P4_V_PROG, P4_JAKE_NOW (then nostill and the two cards, unchanged). Same order.
			// the stop at night, doors shut, the police lights down the street red then blue; the doors open on "That";
			// him on "over"
			// Board(0) had(1) been(2) included.(3) That(4) was(5) over(6) now.(7)
			s.Push("shot C31NW1"); s.Push("frames 7 C31NW1 C31NW2"); s.Push("boil 2"); s.Push("pan 74 0.5 0.5 1.0 0.5 0.48 1.08");
			s.Push("keys BOARD INCLUDED OVER");
			s.Push("at w4 shot C31ND1"); s.Push("at w4 frames 0 C31ND1/6 C31ND2/0"); s.Push("at w4 pan 30 0.5 0.5 1.0 0.5 0.5 1.06");
			s.Push("at w4 keys BOARD INCLUDED OVER"); s.Push("at w4 shake 5 4");
			s.Push("at w6 shot C31NH1"); s.Push("at w6 frames 7 C31NH1 C31NH2"); s.Push("at w6 boil 2"); s.Push("at w6 pan 60 0.5 0.5 1.0 0.5 0.4 1.12");
			s.Push("at w6 keys BOARD INCLUDED OVER");
			s.Push("nar P4_OVER");
			s.Push("wait 24");
			// on the bus, the bag against his knee, the phone at his ear; Jake's face on the phone's screen when he speaks
			s.Push("shot C31NS1"); s.Push("frames 0 C31NS1"); s.Push("boil 2"); s.Push("pan 80 0.5 0.55 1.0 0.5 0.4 1.08");
			s.Push("P4_V_STAY");
			s.Push("shot C31PJ1"); s.Push("frames 0 C31PJ1"); s.Push("boil 2"); s.Push("pan 60 0.5 0.5 1.0 0.5 0.45 1.08");
			s.Push("P4_JAKE_FREE");
			s.Push("shot C31NS2"); s.Push("frames 0 C31NS2"); s.Push("boil 2"); s.Push("pan 60 0.5 0.5 1.0 0.55 0.45 1.06");
			s.Push("P4_V_PROG");
			s.Push("shot C31PJ2"); s.Push("frames 0 C31PJ2"); s.Push("boil 3"); s.Push("pan 40 0.5 0.5 1.0 0.5 0.42 1.12"); s.Push("shake 8 6"); s.Push("blink 401010 10");
			s.Push("P4_JAKE_NOW");
			s.Push("nostill"); s.Push("card P4_CARD_END"); s.Push("card P4_CARD_TRIALS");
		}
	}
}

class VrkP4Handler : EventHandler
{
	const S_HOME = 0;
	const S_KNIFE = 1;
	const S_COOK = 2;
	const S_CLEAR = 3;
	const S_GARAGE = 4;
	const S_DRIVE = 5;
	const S_LORD = 6;
	const S_SON = 7;
	const S_BAG = 8;
	const S_BUS = 9;
	const S_END = 10;

	const TAG_FRONT = 410;
	const TAG_KITGAR = 411;
	const TAG_GARAGE = 412;
	const TAG_BACK = 413;
	const WAVES = 4;
	const WAVE_SIZE = 6;          // four fight, two run for the doors

	VrkHandler h;
	int stage;
	int tic;
	bool tookOver;
	Name myScene;
	VrkP4Cook cook;
	VrkP4Uncle uncle;
	VrkP4Landlord lord;
	VrkP4Son son;
	VrkP4Gran gran;
	VrkP4Guest aunt;
	Actor fridge, knifeBlock, bag;

	int total, dead, fled;         // the people in the house: how many were there, are dead, got out
	Array<VrkP4Person> wave;
	int waveN, waveGap;
	bool plateAunt, plateUncle, plateCook;
	bool photosSaid, gardenCp, streetCp, sonFled;
	int fenceWait, fenceAt;
	int stageTimer, sonTimer;
	VrkWatch wd;

	String promptKey;
	Actor promptActor;
	int promptKind;
	int prevUse;
	int prevKo;

	// dev21: the hint arrow after 10 s, the last five running, screams, the police on foot, the postcard; the bot's run
	VrkD21Hinter hint;
	bool fleeOn, copsGarden, copsStreet, botRun;
	int screamWait;
	VrkD21Postcard postcard;
	String bannerKey;
	int bannerTics;

	int testScene, testTimer, autoStep, autoWait, autoTics, testDelay;
	Actor autoTarget;
	bool autoPlay;

	static clearscope VrkP4Handler Get() { return VrkP4Handler(EventHandler.Find("VrkP4Handler")); }
	PlayerPawn Hero() { return players[0].mo; }
	static void Log(String s) { Console.PrintfEx(PRINT_NONOTIFY, "VRKP4 %s", s); }

	// =====================================================================================================
	// the people: everyone in the house reports in when they appear, die or get out
	// =====================================================================================================
	void Arrived(Actor a)
	{
		if (a is "VrkP4Person" && VrkP4Person(a).counted) total++;
		else if (a is "VrkP4Gran") total++;
	}

	void Died(Actor a)
	{
		dead++;
		Log(String.Format("died %s (dead %d of %d, stage %d)", a.GetClassName(), dead, total, stage));
		if (a == cook) OnCookDead();
		else if (a == uncle) OnUncleDead();
		else if (a == lord) OnLordDead();
	}

	void GotOut(Actor a)
	{
		fled++;
		if (a == son) sonFled = true;
		Log(String.Format("got out %s (fled %d)", a.GetClassName(), fled));
		if (a is "VrkP4Person") VrkP4Person(a).fled = true;
		a.ClearCounters();
		a.Destroy();
	}

	int Attackers()
	{
		let it = ThinkerIterator.Create("VrkP4Person");
		VrkP4Person c;
		int n = 0;
		while ((c = VrkP4Person(it.Next())) != null) if (c.attackTics > 0 && c.health > 0) n++;
		return n;
	}

	clearscope bool Escaping() const { return stage >= S_BAG; }

	// =====================================================================================================
	// level start: VrkHandler has just started episode one's opening; on the first tic Part Four takes over
	// =====================================================================================================
	override void WorldLoaded(WorldEvent e)
	{
		myScene = 'none';
		if (e.IsSaveGame) { tookOver = true; h = VrkHandler.Get(); return; }
		testScene = CVar.FindCVar("p4_scene").GetInt();
		autoPlay = testScene >= 20 && testScene < 40;      // dev21: 41-44 are still views
		botRun = testScene == 30;          // dev21: the whole level with the test bot fighting (no god mode, no forced kills)
	}

	void FindActors()
	{
		let it = ThinkerIterator.Create("VrkP4Cook"); cook = VrkP4Cook(it.Next());
		it = ThinkerIterator.Create("VrkP4Uncle"); uncle = VrkP4Uncle(it.Next());
		it = ThinkerIterator.Create("VrkP4Son"); son = VrkP4Son(it.Next());
		it = ThinkerIterator.Create("VrkP4Gran"); gran = VrkP4Gran(it.Next());
		it = ThinkerIterator.Create("VrkP4Fridge"); fridge = Actor(it.Next());
		it = ThinkerIterator.Create("VrkP4KnifeBlock"); knifeBlock = Actor(it.Next());
		it = ThinkerIterator.Create("VrkP4Bag"); bag = Actor(it.Next());
		it = ThinkerIterator.Create("VrkD21Postcard"); postcard = VrkD21Postcard(it.Next());
		it = ThinkerIterator.Create("VrkP4Guest");
		VrkP4Guest g;
		while ((g = VrkP4Guest(it.Next())) != null) if (g.args[0] == 0 && g.pos.y < 640) { aunt = g; g.presenter = true; }
	}

	void TakeOver()
	{
		tookOver = true;
		h = VrkHandler.Get();
		FindActors();
		if (h == null) return;
		h.NarStop();
		h.sc.Clear();
		h.scActive = false;
		h.scMode = 0;
		h.scNar = "";
		h.scStill = "";
		h.scId = 'none';
		Level.SetFrozen(false);
		h.HideHands(false);
		h.stage = VrkHandler.ST_END;            // episode one's quest has nothing to do here
		static const String said[] = { "V1_STREET", "TIP_PUNCH", "TIP_JUMP", "TIP_TALK", "TIP_SEATS", "TIP_KEY", "TIP_EXIT", "TIP_BIN", "TIP_AUDREY" };
		for (int i = 0; i < said.Size(); i++) h.narPlayed.Push(said[i]);
		let p = Hero();
		if (p != null && p.FindInventory("VrkFist") == null && p.FindInventory("VrkSparkFist") == null) p.GiveInventory("VrkFist", 1);
		Log(String.Format("took over MAP04 (test %d) people in the house %d", testScene, total));
		if (autoPlay && !botRun && p != null && p.player != null) p.player.cheats |= CF_GODMODE;
		if (testScene > 0 && testScene != 1 && testScene != 20 && testScene != 30) { testDelay = 4; return; }   // after everyone has appeared
		PlayScene('p4intro');
	}

	// =====================================================================================================
	// scenes: Part Four's steps in VrkHandler's own scene player
	// =====================================================================================================
	void PlayScene(Name id)
	{
		if (h == null) return;
		h.sc.Clear();
		P4Scripts.Get(id, h.sc);
		if (h.sc.Size() == 0) return;
		if (!h.NarBusy() && h.narQueue.Size() > 0) { String q = h.narQueue[0]; h.narQueue.Delete(0); h.NarStart(q, false); }
		h.scId = id;
		h.scPos = 0;
		h.scActive = true;
		h.scStill = "";
		h.scMode = 0;
		h.needRelease = true;
		h.useHeld = 0;
		Level.SetFrozen(true);
		let p = Hero();
		if (p != null) p.vel = (0, 0, 0);
		h.HideHands(true);
		myScene = id;
		Log(String.Format("scene %s (stage %d)", id, stage));
		h.Advance();
		FixSpeaker();
	}

	Actor SpeakerActor(String who)
	{
		if (who == "AUNT") return aunt;
		if (who == "THE UNCLE WITH THE TRUCK") return uncle;
		if (who == "COOK") return cook;
		if (who == "LANDLORD") return lord;
		if (who == "GRANDMOTHER") return gran;
		return null;
	}

	void FixSpeaker()
	{
		if (h == null || !h.scActive || h.scMode != 1 || h.scActor != null) return;
		if (h.scSpeaker.Length() == 0 || h.scSpeaker == "VRAN") return;
		h.scActor = SpeakerActor(h.scSpeaker);
	}

	bool Say(String key, Actor who = null, bool important = true)
	{
		if (h == null) return false;
		if (important) h.barkCooldown = 0;
		return h.Bark(key, important, who);
	}

	void SceneEnded(Name id)
	{
		let p = Hero();
		prevUse = BT_USE;
		int r = h.miniResult;
		Log(String.Format("scene ended %s (stage %d, mini %d)", id, stage, r));
		if (id == 'p4intro')
		{
			stage = S_HOME;
			Door_Open(TAG_FRONT, 64);
			h.SaveCheckpoint();
		}
		else if (id == 'p4plate_aunt') h.Narrate(r >= 2 ? "P4_AUNT_OK" : "P4_AUNT_NO");
		else if (id == 'p4plate_uncle') h.Narrate(r >= 2 ? "P4_UNCLE_OK" : "P4_UNCLE_NO");
		else if (id == 'p4plate_cook') h.Narrate(r >= 2 ? "P4_COOK_OK" : "P4_COOK_NO");
		else if (id == 'p4fridge')
		{
			stage = S_KNIFE;
			if (plateAunt && plateUncle && plateCook) VrkDiary.Award("MAP04", "forty");      // DIARY (dev20): three plates before the fridge
			h.SaveCheckpoint();
		}
		else if (id == 'p4lord')
		{
			stage = S_LORD;
			if (lord != null && p != null) lord.Wake(p);
			wd = VrkWatch.Make("p4 the Landlord");
			S_ChangeMusic("VRBOSS");
		}
		else if (id == 'p4house') StartEscape();
		else if (id == 'p4fence')
		{
			static const double fx[] = { 1408, 1808, 2208 };
			double x0 = fx[clamp(fenceAt, 0, 2)];
			if (r >= 1 && p != null) { Put(x0 + 60, p.pos.y, 0); Log(String.Format("fence %d vaulted", fenceAt + 1)); }
			else if (p != null) { Put(x0 - 96, p.pos.y, 0); fenceWait = 70; Log(String.Format("fence %d missed: costs time", fenceAt + 1)); }
		}
		else if (id == 'p4bus') Finish();
	}

	void Finish()
	{
		stage = S_END;
		Log(String.Format("END OF PART FOUR card shown: dead %d of %d in the house, %d got out", dead, total, fled));
		if (total > 0 && dead == total && fled == 0) VrkDiary.Award("MAP04", "thirty");      // DIARY (dev20): 30 of 30
		if (gran != null && gran.health > 0 && VrkDiary.Marked("graneat")) VrkDiary.Award("MAP04", "gran");      // DIARY (dev20): dev25 marks graneat
		let dc = CVar.FindCVar("vrk_done");
		if (dc != null)
		{
			String d = dc.GetString();
			if (d.IndexOf("MAP04") < 0) dc.SetString(d .. "MAP04,");
		}
		Console.PrintfEx(PRINT_NONOTIFY, "VRKB8 p4 finish: test %d auto %d done %s", testScene, autoPlay, dc != null ? dc.GetString() : "-");
		if (testScene == 0 || autoPlay) { if (!VrkB7Story.ViaBasement("MAP11")) Level.ExitLevel(0, false); }   // B7: Basement visit 1, then the Duel
	}

	// =====================================================================================================
	// stage by stage
	// =====================================================================================================
	void TakeKnife()
	{
		let p = Hero();
		if (p == null) return;
		p.GiveInventory("VrkKnife", 1);
		let w = Weapon(p.FindInventory("VrkKnife"));
		if (w != null && p.player != null) p.player.PendingWeapon = w;
		// the buffet goes over
		Actor best = null; double bd = 1e9;
		let it = ThinkerIterator.Create("VrkP4Buffet");
		Actor b;
		while ((b = Actor(it.Next())) != null) { double d = (b.pos.xy - (1216, 1060)).Length(); if (d < bd && b.health > 0) { bd = d; best = b; } }
		if (best != null) { best.DamageMobj(p, p, 1000, 'None'); best.A_StartSound("misc/gibbed", CHAN_AUTO); }
		Door_Close(TAG_FRONT, 64);
		stage = S_COOK;
		wd = VrkWatch.Make("p4 the Cook");
		S_ChangeMusic("VRBOSS");
		Log("took the knife; the table is over; the Cook");
		if (cook != null && cook.health > 0) { cook.Wake(p); Say("$P4_B_COOK", cook); }
		else OnCookDead();
	}

	void OnCookDead()
	{
		// WPN (dev25): the Cook no longer drops the cleaver (was Actor.Spawn("VrkCleaver", cook.pos + (0, 0, 12))): The
		// Gathering's weapons are the knife from the block and the Uncle's nail gun, two at most a level
		if (stage == S_COOK || stage < S_COOK)
		{
			stage = S_COOK;
			h.Narrate("P4_RECORD");
			stageTimer = 35 * 4;
			S_ChangeMusic("VRMAP01");
		}
	}

	void StartClear()
	{
		stage = S_CLEAR;
		h.SaveCheckpoint();
		waveN = 0;
		wd = VrkWatch.Make("p4 the house");
		S_ChangeMusic("VRBOSS");
		NextWave();
	}

	void NextWave()
	{
		let p = Hero();
		waveN++;
		waveGap = 0;
		wave.Clear();
		if (waveN == 1)
		{
			let it = ThinkerIterator.Create("VrkP4Guest");
			VrkP4Guest g;
			while ((g = VrkP4Guest(it.Next())) != null) if (g.health > 0) wave.Push(g);
			// the aunt who was out front comes in through the front door before it shut
			if (aunt != null && aunt.health > 0 && aunt.pos.y < 640) { aunt.SetOrigin((944, 720, 0), false); aunt.ClearInterpolation(); }
			for (int i = 0; i < wave.Size(); i++) VrkP4Guest(wave[i]).Woken(p);
		}
		else
		{
			static const double sx[] = { 480, 800, 500, 800, 480, 800, 480, 800, 944, 944, 640, 640 };
			static const double sy[] = { 1080, 1100, 1240, 1250, 700, 700, 940, 940, 1250, 700, 1120, 760 };
			int made = 0;
			for (int k = 0; k < 12 && made < WAVE_SIZE; k++)
			{
				int i = (k + waveN * 5) % 12;
				Vector2 at = (sx[i], sy[i]);
				if (p != null && (p.pos.xy - at).Length() < 280) continue;
				let g = VrkP4Guest(Actor.Spawn("VrkP4Guest", (at.x, at.y, 0)));
				if (g == null) continue;
				if (!g.TestMobjLocation()) { g.ClearCounters(); g.Destroy(); continue; }
				g.args[0] = D21Kind(at);                    // dev21: the relatives join the mix; no two in a room alike
				g.args[1] = made >= 4 ? 1 : 0;
				g.args[2] = 1;
				if (p != null) g.angle = g.AngleTo(p);
				wave.Push(g);
				made++;
			}
			if (waveN == 2) h.Narrate("P4_BOARD");
		}
		Log(String.Format("wave %d of %d: %d people", waveN, WAVES, wave.Size()));
	}

	int WaveLeft(bool fightersOnly = false)
	{
		int n = 0;
		for (int i = 0; i < wave.Size(); i++)
		{
			let c = wave[i];
			if (c == null || c.health <= 0 || c.fled) continue;
			if (fightersOnly && c.fight != VrkP4Person.F_WAVE) continue;
			n++;
		}
		return n;
	}

	// dev21: a look nobody else in that room (or near) has, from all eleven
	int D21Kind(Vector2 at)
	{
		int room = VrkP4Person.Room(at);
		Array<int> used;
		let it = ThinkerIterator.Create("VrkP4Guest");
		VrkP4Guest g;
		while ((g = VrkP4Guest(it.Next())) != null)
			if (g.health > 0 && g.setupDone && (VrkP4Person.Room(g.pos.xy) == room || (g.pos.xy - at).Length() < 400)) used.Push(g.kind);
		int start = random(0, VrkP4Guest.KINDS - 1);
		for (int k = 0; k < VrkP4Guest.KINDS; k++) { int c = (start + k) % VrkP4Guest.KINDS; if (used.Find(c) == used.Size()) return c; }
		return start;
	}

	// dev21 (F3): screams as people die; the last five of the house run and must be caught
	void D21Scream(Actor who)
	{
		if (screamWait > level.maptime || h == null) return;
		screamWait = level.maptime + 35 * 3;
		static const String k[] = { "$D21_P4_SCREAM1", "$D21_P4_SCREAM2", "$D21_P4_SCREAM3", "$D21_P4_SCREAM4" };
		VrkP4Person near = null; double bd = 1e9;
		let it = ThinkerIterator.Create("VrkP4Person");
		VrkP4Person c;
		while ((c = VrkP4Person(it.Next())) != null) if (c != who && c.health > 0 && who != null && c.Distance2D(who) < bd) { bd = c.Distance2D(who); near = c; }
		if (near != null && bd < 700) { Say(k[random(0, 3)], near, false); near.A_StartSound("grunt/sight", CHAN_VOICE, CHANF_DEFAULT, 1.0, 0.5); }
	}

	void D21Flee(PlayerPawn p)
	{
		fleeOn = true;
		int n = 0;
		for (int i = 0; i < wave.Size(); i++)
		{
			let g = VrkP4Guest(wave[i]);
			if (g == null || g.health <= 0 || g.fled) continue;
			g.fight = VrkP4Person.F_WAVE;
			g.Panic(p);
			n++;
		}
		bannerKey = "$D21_P4_FLEE"; bannerTics = 35 * 5;
		Log(String.Format("dev21: the last %d run; catch them", n));
	}

	void ClearTick(PlayerPawn p)
	{
		int left = WaveLeft();
		if (!fleeOn && waveN >= WAVES && left > 0 && left <= 5) D21Flee(p);
		if (left == 0)
		{
			if (waveN >= WAVES) { StartGarage(); return; }
			if (++waveGap >= 70) NextWave();
			return;
		}
		int act = wd.FightTick(VrkP4Person.F_WAVE, WaveLeft(true), p, (400, 640), (1616, 1296), Busy());
		if (act == VrkWatch.A_COMPLETE)          // b11 (CODE_REVIEW S2): was && !fleeOn, so a stuck runner held the house for ever
		{
			// nobody left who will fight: the rest run for it
			for (int i = 0; i < wave.Size(); i++) { let g = VrkP4Guest(wave[i]); if (g != null && g.health > 0) GotOut(g); }
		}
	}

	void StartGarage()
	{
		let p = Hero();
		stage = S_GARAGE;
		Door_Open(TAG_KITGAR, 32);
		h.SaveCheckpoint();
		Log("the garage");
		if (uncle == null || uncle.health <= 0) { Door_Open(TAG_GARAGE, 32); stage = S_DRIVE; S_ChangeMusic("VRMAP01"); return; }
		uncle.SetOrigin((1540, 760, 0), false);
		uncle.SetZ(uncle.floorz);
		uncle.angle = 180;
		uncle.ClearInterpolation();
		uncle.Wake(p);
		uncle.homePos = uncle.pos;
		wd = VrkWatch.Make("p4 the garage");
		Say("$P4_B_UNCLE", uncle);
	}

	void OnUncleDead()
	{
		if (uncle != null)
		{
			let n = Actor.Spawn("VrkP4NailPickup", uncle.pos + (0, 0, 12));
			if (n != null) n.vel = (frandom(-1, 1), frandom(-1, 1), 3);
		}
		if (stage == S_GARAGE)
		{
			Door_Open(TAG_GARAGE, 32);
			stage = S_DRIVE;
			S_ChangeMusic("VRMAP01");
		}
	}

	void StartLord()
	{
		lord = VrkP4Landlord(Actor.Spawn("VrkP4Landlord", (944, 588, 0)));
		if (lord != null) lord.angle = 270;
		Door_Open(TAG_FRONT, 64);
		h.SaveCheckpoint();
		PlayScene('p4lord');
	}

	void OnLordDead()
	{
		if (lord != null)
		{
			Say("$P4_LORD_DIE", lord);
			// WPN (dev25): no shotgun (was Actor.Spawn("VrkShotgun") and VrkShells here); nails for the Uncle's nail gun
			Actor s = null;
			if (VrkEnemySupply.Keep()) s = Actor.Spawn("VrkNails", lord.pos + (12, 0, 12));
			if (s != null) s.vel = (frandom(-1, 1), frandom(-1, 1), 3);
		}
		S_ChangeMusic("VRMAP01");
		if (son != null && son.health > 0)
		{
			son.Escape();
			stage = S_SON;
			sonTimer = 0;
			Log("the Son goes out of the window");
		}
		else { stage = S_SON; sonTimer = 35 * 3; }
	}

	void SonTick()
	{
		sonTimer++;
		bool done = son == null || son.health <= 0;
		if (!done && sonTimer > 35 * 20) { GotOut(son); done = true; }
		if (!done) return;
		if (sonTimer < 35 * 3) return;
		if (sonFled) h.Narrate("P4_SONGONE");
		stage = S_BAG;                     // (set again by StartEscape after the card)
		PlayScene('p4house');
	}

	void StartEscape()
	{
		stage = S_BAG;
		S_ChangeMusic("VRNIGHT");
		h.Narrate("P4_SIRENS");
		Door_Open(TAG_FRONT, 64);
		static const double cx[] = { 1150, 1900 };
		static const double lx[] = { 900, 2000 };
		for (int i = 0; i < 2; i++)
		{
			let c = Actor.Spawn("VrkP4Cruiser", (cx[i], 110, 0));
			if (c != null) c.angle = 90;
			let l = VrkP4Searchlight(Actor.Spawn("VrkP4Searchlight", (lx[i], 140, 1)));
			if (l != null) { l.master = c; l.centre = (lx[i], 140); l.sweep = (400, 90); l.speed = 1.2 - i * 0.15; l.phase = i * 90; }
		}
		h.SaveCheckpoint();
		Log("the escape: sirens, two cruisers, two searchlights");
	}

	void TakeBag()
	{
		let p = Hero();
		if (bag != null) bag.Destroy();
		bag = null;
		if (p != null) p.A_Print("$P4_GOT_BAG");
		stage = S_BUS;
		Door_Open(TAG_BACK, 32);
		Log("took the bag; the back door is open");
	}

	void BusTick(PlayerPawn p)
	{
		if (fenceWait > 0) fenceWait--;
		if (!gardenCp && p.pos.y > 1312 && p.pos.x > 1024 && p.pos.x < 1408)
		{
			gardenCp = true;
			h.SaveCheckpoint();
			Log("checkpoint: the back door");
			VrkDiary.Watch("outoflight");      // DIARY (b11): from the back door a knock-out spoils it
		}
		static const double fx[] = { 1408, 1808, 2208 };
		if (fenceWait <= 0 && p.pos.y > 1320 && p.pos.y < 1704 && p.pos.z < 8)
		{
			for (int k = 0; k < 3; k++)
			{
				if (p.pos.x > fx[k] - 48 && p.pos.x < fx[k] && abs(Actor.DeltaAngle(p.angle, 0)) < 60)
				{
					fenceAt = k;
					PlayScene('p4fence');
					return;
				}
			}
		}
		if (!streetCp && p.pos.x > 2224 && p.pos.y < 1312)
		{
			streetCp = true;
			h.SaveCheckpoint();
			Log("checkpoint: the street");
		}
		if ((p.pos.xy - (2340, 48)).Length() < 150)
		{
			if (gardenCp) VrkDiary.Award("MAP04", "outoflight");      // DIARY (b11): the night bus
			stage = S_END;
			PlayScene('p4bus');
		}
	}

	bool Busy() { return h.scActive || h.koKind != 0; }

	// =====================================================================================================
	// E: what is in front of him
	// =====================================================================================================
	bool Facing(PlayerPawn p, Actor a, double range, double tol)
	{
		if (a == null || a.bDestroyed) return false;
		double d = p.Distance2D(a) - a.radius;
		return d <= range && abs(Actor.DeltaAngle(p.angle, p.AngleTo(a))) < tol && p.CheckSight(a) && abs(p.pos.z - a.pos.z) < 64;
	}

	void PromptFor(PlayerPawn p)
	{
		promptKey = ""; promptActor = null; promptKind = 0;
		if (stage == S_HOME)
		{
			if (!plateAunt && aunt != null && aunt.health > 0 && aunt.bFriendly && Facing(p, aunt, 90, 35)) { promptKey = "$P4_PROMPT_PLATE"; promptActor = aunt; promptKind = 2; return; }
			if (!plateUncle && uncle != null && uncle.health > 0 && uncle.bFriendly && Facing(p, uncle, 90, 35)) { promptKey = "$P4_PROMPT_PLATE"; promptActor = uncle; promptKind = 3; return; }
			if (!plateCook && cook != null && cook.health > 0 && cook.bFriendly && Facing(p, cook, 90, 35)) { promptKey = "$P4_PROMPT_PLATE"; promptActor = cook; promptKind = 4; return; }
			if (Facing(p, fridge, 90, 45)) { promptKey = "$P4_PROMPT_FRIDGE"; promptActor = fridge; promptKind = 5; return; }
		}
		if (stage == S_KNIFE && Facing(p, knifeBlock, 90, 45)) { promptKey = "$P4_PROMPT_KNIFE"; promptActor = knifeBlock; promptKind = 6; return; }
		if (stage == S_BAG && Facing(p, bag, 90, 45)) { promptKey = "$P4_PROMPT_BAG"; promptActor = bag; promptKind = 7; return; }
		if (postcard != null && !postcard.bDestroyed && postcard.Facing(p)) { promptKey = "$D21_PROMPT_POSTCARD"; promptActor = postcard; promptKind = 9; return; }   // dev21: SHALOM_1
		if (stage >= S_BAG && !photosSaid && p.pos.x > 32 && p.pos.x < 400 && p.pos.y > 1250 && p.pos.z > 100           // dev21: his room upstairs
			&& (abs(Actor.DeltaAngle(p.angle, 90)) < 50 || abs(Actor.DeltaAngle(p.angle, 0)) < 40)) { promptKey = "$P4_PROMPT_PHOTOS"; promptKind = 8; return; }
		if (gran != null && gran.health > 0 && Facing(p, gran, 90, 30)) { promptKey = "$P4_PROMPT_GRAN"; promptActor = gran; promptKind = 1; return; }
	}

	void TalkTick(PlayerPawn p)
	{
		PromptFor(p);
		int btn = players[0].original_cmd.buttons;
		bool pressed = (btn & BT_USE) != 0 && (prevUse & BT_USE) == 0;
		prevUse = btn;
		if (promptKind != 0 && pressed) DoAction(promptKind, promptActor);
	}

	void DoAction(int kind, Actor a)
	{
		switch (kind)
		{
		case 1: Say("$P4_GRAN_EAT", gran); Log("the Grandmother: Eat."); VrkDiary.Mark("graneat"); break;   // DIARY (dev20 B2, wired by dev25)
		case 2: plateAunt = true; PlayScene('p4plate_aunt'); break;
		case 3: plateUncle = true; PlayScene('p4plate_uncle'); break;
		case 4: plateCook = true; PlayScene('p4plate_cook'); break;
		case 5: PlayScene('p4fridge'); break;
		case 6: TakeKnife(); break;
		case 7: TakeBag(); break;
		case 8: photosSaid = true; h.Narrate("P4_PHOTOS"); Log("the photographs"); break;
		case 9: if (postcard != null) postcard.Take(Hero()); postcard = null; break;
		}
	}

	// =====================================================================================================
	// the tick
	// =====================================================================================================
	override void WorldTick()
	{
		tic++;
		if (!tookOver) { if (tic >= 1) TakeOver(); return; }
		if (h == null) { h = VrkHandler.Get(); if (h == null) return; FindActors(); }
		if (wd == null) wd = VrkWatch.Make("p4");
		let p = Hero();
		if (myScene != 'none' && !h.scActive)
		{
			Name id = myScene;
			myScene = 'none';
			SceneEnded(id);
		}
		FixSpeaker();
		if (prevKo != 0 && h.koKind == 0) Restored();
		prevKo = h.koKind;
		if (testDelay > 0 && --testDelay == 0) RunTest(testScene);
		if (p == null || Busy()) return;
		if (testScene > 0) TestTick(p);
		if (Busy()) return;
		TalkTick(p);
		D21Tick(p);
		switch (stage)
		{
		case S_HOME:
			if (fridge != null && p.Distance2D(fridge) < 100) PlayScene('p4fridge');
			break;
		case S_COOK:
			if (cook != null && cook.health > 0)
			{
				int act = wd.FightTick(VrkP4Person.F_COOK, 1, p, (1024, 880), (1408, 1296), false);
				if (act == VrkWatch.A_COMPLETE) cook.DamageMobj(null, null, 10000, 'None');
			}
			else if (stageTimer > 0 && --stageTimer == 0) StartClear();
			break;
		case S_CLEAR:
			ClearTick(p);
			break;
		case S_GARAGE:
			if (uncle != null && uncle.health > 0)
			{
				int act = wd.FightTick(VrkP4Person.F_UNCLE, 1, p, (1024, 640), (1616, 1296), false);
				if (act == VrkWatch.A_COMPLETE) uncle.DamageMobj(null, null, 10000, 'None');
			}
			break;
		case S_DRIVE:
			if (p.pos.y < 624 && p.pos.y > 256 && p.pos.x > 416 && p.pos.z < 8) StartLord();
			break;
		case S_LORD:
			if (lord != null && lord.health > 0)
			{
				int act = wd.FightTick(VrkP4Person.F_LORD, 1, p, (16, 0), (2016, 624), false);     // dev21: the drive round the west wing
				if (act == VrkWatch.A_COMPLETE) lord.DamageMobj(null, null, 10000, 'None');
			}
			break;
		case S_SON:
			SonTick();
			break;
		case S_BUS:
			BusTick(p);
			break;
		}
	}

	// dev21: the arrow over the next thing after ten seconds without progress (every step); the police on foot (F6)
	void D21Tick(PlayerPawn p)
	{
		if (hint == null) hint = VrkD21Hinter.Make();
		if (bannerTics > 0) bannerTics--;
		Actor t = null; Vector3 at = (0, 0, 0); bool usePlace = false;
		switch (stage)
		{
		case S_HOME:
			if (!plateAunt && aunt != null && aunt.health > 0 && aunt.bFriendly) t = aunt;
			else if (!plateUncle && uncle != null && uncle.health > 0 && uncle.bFriendly) t = uncle;
			else if (!plateCook && cook != null && cook.health > 0 && cook.bFriendly) t = cook;
			else t = fridge;
			break;
		case S_KNIFE: t = knifeBlock; break;
		case S_COOK: if (cook != null && cook.health > 0) t = cook; break;
		case S_CLEAR:
		{
			double bd = 1e9;
			for (int i = 0; i < wave.Size(); i++)
			{
				let c = wave[i];
				if (c == null || c.health <= 0 || c.fled) continue;
				double d = p.Distance2D(c);
				if (d < bd) { bd = d; t = c; }
			}
			break;
		}
		case S_GARAGE: if (uncle != null && uncle.health > 0) t = uncle; break;
		case S_DRIVE: at = (1328, 560, 0); usePlace = true; break;
		case S_LORD: t = lord; break;
		case S_SON: if (son != null && son.health > 0) t = son; break;
		case S_BAG: t = bag; break;
		case S_BUS:
		{
			static const double fx[] = { 1408, 1808, 2208 };
			usePlace = true;
			at = (2340, 90, 0);
			if (p.pos.y > 1312 && p.pos.x < 2208) { for (int k = 2; k >= 0; k--) if (p.pos.x < fx[k]) at = (fx[k] - 24, 1500, 0); }
			if (p.pos.y > 1312 && p.pos.x >= 2224) at = (2330, 700, 0);
			break;
		}
		}
		int step = stage * 1000 + dead + waveN * 100 + (photosSaid ? 1 : 0);
		hint.Tick(step, t, at, false, usePlace);
		// F6: police on foot: two from the alley when he is in the gardens, two more on the street
		if (stage == S_BUS && !copsGarden && p.pos.y > 1312 && p.pos.x > 1408) { copsGarden = true; D21Cops((2330, 1400), (2330, 1600)); }
		if (stage == S_BUS && !copsStreet && p.pos.x > 2224 && p.pos.y < 1100) { copsStreet = true; D21Cops((1900, 120), (1700, 200)); }
	}

	void D21Cops(Vector2 a, Vector2 b)
	{
		let p = Hero();
		for (int i = 0; i < 2; i++)
		{
			Vector2 at = i == 0 ? a : b;
			let c = Actor.Spawn("VrkD21Cop", (at.x, at.y, 0));
			if (c == null) continue;
			if (!c.TestMobjLocation()) { c.Destroy(); continue; }
			c.target = p; if (p != null) c.angle = c.AngleTo(p);
			c.SetStateLabel("See");
		}
		Say("$D21_P4_POLICE_SEE", null, true);
		Log(String.Format("dev21: the police come after him on foot at %.0f %.0f", a.x, a.y));
	}

	void Put(double x, double y, double ang)
	{
		let p = Hero();
		if (p == null) return;
		p.SetOrigin((x, y, p.pos.z), false);
		p.SetZ(p.CurSector.floorplane.ZAtPoint(p.pos.xy));
		p.angle = ang;
		p.pitch = 0;
		p.vel = (0, 0, 0);
		p.ClearInterpolation();
	}

	// back on his feet at the checkpoint: the dead stay dead; whoever was fighting him is healed and goes back to
	// where the fight began
	void Restored()
	{
		let p = Hero();
		Log(String.Format("back at the checkpoint (stage %d)", stage));
		if (wd != null) wd.Reset();
		Array<VrkP4Person> who;
		if (stage == S_COOK && cook != null) who.Push(cook);
		if (stage == S_CLEAR) for (int i = 0; i < wave.Size(); i++) who.Push(wave[i]);
		if (stage == S_GARAGE && uncle != null) who.Push(uncle);
		if (stage == S_LORD && lord != null) who.Push(lord);
		for (int i = 0; i < who.Size(); i++)
		{
			let c = who[i];
			if (c == null || c.health <= 0 || c.fled) continue;
			c.A_SetHealth(c.D21Full());        // dev21: the Landlord's health is by skill
			c.SetOrigin(c.homePos, false);
			c.ClearInterpolation();
			c.Woken(p);
		}
		let it = ThinkerIterator.Create("VrkP4EnemyNail");
		Actor t; Array<Actor> gone;
		while ((t = Actor(it.Next())) != null) gone.Push(t);
		for (int i = 0; i < gone.Size(); i++) gone[i].Destroy();
	}

	// =====================================================================================================
	// what is drawn: the objective, the E prompt, and the count under the END card
	// =====================================================================================================
	clearscope String ObjectiveText() const
	{
		switch (stage)
		{
		case S_HOME: return StringTable.Localize("$P4_OBJ_FRIDGE");
		case S_KNIFE: return StringTable.Localize("$P4_OBJ_KNIFE");
		case S_COOK: return (cook != null && cook.health > 0) ? StringTable.Localize("$P4_OBJ_COOK") : "";
		case S_CLEAR:
		{
			int n = 0;
			for (int i = 0; i < wave.Size(); i++) if (wave[i] != null && wave[i].health > 0 && !wave[i].fled) n++;
			n += max(0, WAVES - waveN) * WAVE_SIZE;
			if (fleeOn) return String.Format(StringTable.Localize("$D21_OBJ_CATCH"), n);      // dev21 (F3)
			return String.Format(StringTable.Localize("$P4_OBJ_CLEAR_N"), n);
		}
		case S_GARAGE: return StringTable.Localize("$P4_OBJ_GARAGE");
		case S_DRIVE: return StringTable.Localize("$P4_OBJ_GARAGE");
		case S_LORD: return StringTable.Localize("$P4_OBJ_DRIVE");
		case S_SON: return (son != null && son.health > 0) ? StringTable.Localize("$P4_OBJ_SON") : "";
		case S_BAG: return StringTable.Localize("$P4_OBJ_BAG");
		case S_BUS: return StringTable.Localize("$P4_OBJ_BUS");
		}
		return "";
	}

	override void RenderOverlay(RenderEvent e)
	{
		if (h == null) return;
		int sw = Screen.GetWidth(), sh = Screen.GetHeight();
		if (h.scActive)
		{
			if (myScene == 'p4bus' && h.scMode == 2 && h.scText == StringTable.Localize("$P4_CARD_END")) DrawCount(sw, sh);
			return;
		}
		if (h.koKind != 0 || automapactive) return;
		VrkD21Banner.Draw(bannerKey, bannerTics, sw, sh);         // dev21
		DrawObjective(sw, sh);
		DrawPrompt(sw, sh);
	}

	ui void DrawCount(int sw, int sh)
	{
		String t = String.Format(StringTable.Localize("$P4_COUNT"), total, dead);
		Font f = h.SpeechFont(sh);
		int sc = h.SpeechScale(sh);
		double w = f.StringWidth(t) * sc;
		h.SpeechText(f, (sw - w) / 2, sh * 0.64, t, Color(255, 0xE8, 0xE0, 0xD0), 1.0, sc);
	}

	ui void DrawObjective(int sw, int sh)
	{
		String obj = ObjectiveText();
		if (obj.Length() == 0) return;
		double u = sh / 400.0, ts = max(1.0, sh / 360.0);
		Font f = NewSmallFont;
		BrokenLines bl = f.BreakLines(obj, int(sw * 0.36 / ts));
		double tw = 0;
		for (int i = 0; i < bl.Count(); i++) tw = max(tw, f.StringWidth(bl.StringAt(i)) * ts);
		double lh = (f.GetHeight() + 1) * ts, pad = 9 * u;
		double x = 8 * u, y = 26 * u, w = tw + 2 * pad, hh = bl.Count() * lh + 2 * pad;
		h.Panel("VBUBPL", x, y, w, hh, 7 * u, 0.95);
		for (int i = 0; i < bl.Count(); i++)
			Screen.DrawText(f, Font.CR_GOLD, x + pad, y + pad + i * lh, bl.StringAt(i), DTA_ScaleX, ts, DTA_ScaleY, ts);
	}

	ui void DrawPrompt(int sw, int sh)
	{
		if (promptKey.Length() == 0) return;
		String t = StringTable.Localize(promptKey);
		Font f = h.SpeechFont(sh);
		int sc = h.SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		double w = f.StringWidth(t) * sc + fh * 1.2, hh = floor(fh * 1.3);
		double x = floor((sw - w) / 2), y = floor(sh * 0.56);
		h.FlatBox(x, y, w, hh, true, 0.9);
		h.SpeechText(f, x + fh * 0.6, y + (hh - fh) / 2, t, Color(255, 0xF2, 0xC8, 0x5A), 1.0, sc);
	}

	// =====================================================================================================
	// test harness (+set p4_scene N). Does nothing unless it is set.
	// =====================================================================================================
	void Kill(Actor a) { if (a != null && a.health > 0) a.DamageMobj(null, null, 10000, 'None'); }

	void RunTest(int n)
	{
		// dev21: views of the one house for pictures (41 the Son's room, 42 his room, 43 the landing, 44 the living room)
		if (n >= 41 && n <= 44)
		{
			static const double vx[] = { 380, 380, 140, 500 };
			static const double vy[] = { 420, 1050, 660, 700 };
			static const double va[] = { 150, 130, 90, 50 };
			Put(vx[n - 41], vy[n - 41], va[n - 41]);
			if (n == 42) stage = S_BAG;
			Log(String.Format("dev21 view %d", n));
			return;
		}
		if (n == 30) n = 20;                    // dev21: the bot's run starts where 20 does
		int st = n >= 20 ? n - 20 : n - 1;      // 2 -> stage 1 ... 7 -> 6 (the gardens)
		static const int stages[] = { S_HOME, S_KNIFE, S_CLEAR, S_GARAGE, S_DRIVE, S_BAG, S_BUS };
		int want = stages[clamp(st, 0, 6)];
		Log(String.Format("running test scene %d: from stage %d", n, want));
		h.SaveCheckpoint();
		let p = Hero();
		Door_Open(TAG_FRONT, 64);
		if (want >= S_KNIFE) { stage = S_KNIFE; Put(1250, 1150, 180); }
		if (want >= S_CLEAR)
		{
			p.GiveInventory("VrkKnife", 1);
			stage = S_END; Kill(cook); stage = S_KNIFE;     // WPN (dev25): was p.GiveInventory("VrkCleaver", 1); the Cook leaves no cleaver now
		}
		if (want >= S_GARAGE)
		{
			stage = S_END;
			let it = ThinkerIterator.Create("VrkP4Guest"); VrkP4Guest g; Array<Actor> all;
			while ((g = VrkP4Guest(it.Next())) != null) all.Push(g);
			for (int i = 0; i < all.Size(); i++) Kill(all[i]);
		}
		if (want >= S_DRIVE) { Kill(uncle); p.GiveInventory("VrkNailGun", 1); Door_Open(TAG_KITGAR, 64); Door_Open(TAG_GARAGE, 64); }
		// WPN (dev25): was if (want >= S_BAG) p.GiveInventory("VrkShotgun", 1); the Landlord leaves no shotgun now
		switch (want)
		{
		case S_KNIFE: stage = S_KNIFE; break;
		case S_CLEAR: Put(944, 1000, 180); StartClear(); break;
		case S_GARAGE: Put(1220, 960, 270); StartGarage(); break;
		case S_DRIVE: stage = S_DRIVE; Put(1320, 700, 270); break;
		case S_BAG: Put(944, 900, 180); StartEscape(); break;
		case S_BUS: StartEscape(); TakeBag(); Put(1224, 1250, 90); break;
		}
	}

	void TestTick(PlayerPawn p)
	{
		testTimer++;
		if (testTimer % 350 == 0)
			Log(String.Format("status t=%d stage %d wave %d health %d dead %d of %d fled %d", testTimer, stage, waveN, p.health, dead, total, fled));
		if (testTimer % 350 == 0 && stage == S_CLEAR)
			for (int i = 0; i < wave.Size(); i++)
			{
				let c = wave[i];
				if (c == null || c.health <= 0) continue;
				Log(String.Format("  %d %s fight %d hp %d at %d,%d dist %d sight %d friendly %d dormant %d atk %d cd %d tgt %d state %s",
					i, c.GetClassName(), c.fight, c.health, c.pos.x, c.pos.y, p.Distance2D(c), c.CheckSight(p), c.bFriendly, c.bDormant,
					c.attackTics, c.attackCooldown, c.target == p, c.CurState.DistanceTo(c.ResolveState("Spawn")) > 0 ? "x" : "spawn"));
			}
		if (!autoPlay) return;
		if (autoWait > 0) { autoWait--; return; }
		bool spare = CVar.FindCVar("p4_spare").GetInt() != 0;
		switch (stage)
		{
		case S_HOME:
			if (autoStep == 0 && aunt != null && aunt.health > 0) { PutFacing(aunt, 70); DoAction(2, aunt); }
			else if (autoStep == 1 && uncle != null) { PutFacing(uncle, 70); DoAction(3, uncle); }
			else if (autoStep == 2 && cook != null) { PutFacing(cook, 70); DoAction(4, cook); }
			else if (autoStep == 3 && gran != null) { PutFacing(gran, 70); DoAction(1, gran); }
			else if (autoStep >= 4 && fridge != null) { PutFacing(fridge, 40); DoAction(5, fridge); }
			autoStep++;
			autoWait = 40;
			break;
		case S_KNIFE:
			if (knifeBlock != null) { PutFacing(knifeBlock, 50); DoAction(6, knifeBlock); }
			autoWait = 20;
			break;
		case S_COOK: if (cook != null && cook.health > 0) AutoFight(p, cook); break;
		case S_CLEAR:
		{
			Actor best = null; double bd = 1e9;
			for (int i = 0; i < wave.Size(); i++)
			{
				let c = wave[i];
				if (c == null || c.health <= 0 || c.fled) continue;
				double d = p.Distance2D(c);
				if (d < bd) { bd = d; best = c; }
			}
			if (!spare && gran != null && gran.health > 0 && waveN >= 2) best = gran;
			if (best != null) AutoFight(p, best);
			break;
		}
		case S_GARAGE: if (uncle != null && uncle.health > 0) AutoFight(p, uncle); break;
		case S_DRIVE: Put(1320, 560, 270); autoWait = 20; break;
		case S_LORD: if (lord != null && lord.health > 0) AutoFight(p, lord); break;
		case S_SON: if (!spare && son != null && son.health > 0) AutoFight(p, son); break;
		case S_BAG:
			if (!photosSaid) { Put(200, 1300, 90); DoAction(8, null); autoWait = 60; }     // dev21: his room upstairs
			else if (bag != null) { PutFacing(bag, 50); DoAction(7, bag); autoWait = 30; }
			break;
		case S_BUS:
		{
			static const double fx[] = { 1408, 1808, 2208 };
			if (p.pos.x < 1408 && !gardenCp) { Put(1300, 1500, 0); autoWait = 20; break; }
			for (int k = 0; k < 3; k++)
			{
				if (p.pos.x < fx[k] && p.pos.y > 1312) { Put(fx[k] - 30, 1500, 0); autoWait = 30; return; }
			}
			if (p.pos.y > 700) { Put(2330, 600, 270); autoWait = 40; }
			else { Put(2340, 180, 270); autoWait = 40; }
			break;
		}
		}
	}

	// dev21: the bot's run: when the one to fight has been out of his sight (another room, upstairs) for 12 s, put him
	// in that room at a gun's distance. Never ends a fight and never hurts anyone.
	void BotNudge(PlayerPawn p, Actor a)
	{
		if (a != autoTarget) { autoTarget = a; autoTics = 0; }
		if (a == null || a.health <= 0) return;
		if (p.CheckSight(a) && p.Distance2D(a) < 900) { autoTics = 0; return; }
		if (++autoTics < 35 * 12) return;
		autoTics = 0;
		PutFacing(a, 260);
		Log(String.Format("bot run: walked him over to %s", a.GetClassName()));
	}

	void PutFacing(Actor a, double dist)
	{
		let p = Hero();
		if (a == null || p == null) return;
		Vector2 dir = p.pos.xy - a.pos.xy;
		double len = dir.Length();
		dir = len > 1 ? dir / len : (1, 0);
		for (int k = 0; k < 8; k++)
		{
			double ang = atan2(dir.y, dir.x) + k * 45;
			Vector2 at = a.pos.xy + (cos(ang), sin(ang)) * (dist + a.radius);
			Sector s = Level.PointInSector(at);
			if (s == null || abs(s.floorplane.ZAtPoint(at) - a.floorz) > 24) continue;
			Vector3 old = p.pos;
			p.SetOrigin((at.x, at.y, s.floorplane.ZAtPoint(at)), false);
			if (p.TestMobjLocation() && p.CheckSight(a)) { p.angle = p.AngleTo(a); p.pitch = 0; p.vel = (0, 0, 0); p.ClearInterpolation(); return; }
			p.SetOrigin(old, false);
		}
	}

	// the harness's fight: stand by whoever is next, face them and use the best weapon he has; after seven seconds
	// on one person it gives up and ends them (so the run never stalls), and says so
	void AutoFight(PlayerPawn p, Actor a)
	{
		if (botRun) { BotNudge(p, a); return; }        // dev21: the test bot (dp_bot 1) fights; the harness only walks him over
		if (a != autoTarget) { autoTarget = a; autoTics = 0; }
		autoTics++;
		if (autoTics > 35 * 7) { Log(String.Format("harness: forced %s", a.GetClassName())); Kill(a); autoTics = 0; return; }
		if (autoTics % 18 != 1) return;
		Class<Weapon> wc = "VrkFist";
		double dist = 40;
		if (p.FindInventory("VrkKnife")) wc = "VrkKnife";
		if (p.FindInventory("VrkCleaver")) wc = "VrkCleaver";
		if ((a is "VrkP4Uncle" || a is "VrkP4Landlord") && p.CountInv("VrkNails") > 0) { wc = "VrkNailGun"; dist = 200; }
		if (a is "VrkP4Landlord" && p.CountInv("VrkShells") > 0 && p.FindInventory("VrkShotgun")) { wc = "VrkShotgun"; dist = 120; }
		PutFacing(a, dist);
		p.pitch = 0;
		h.FirePlayerWeapon(wc);
	}
}
