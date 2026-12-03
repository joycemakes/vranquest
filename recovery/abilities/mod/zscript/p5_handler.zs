// Part 5, Truth to Power (dev5): the quest of MAP06 (Toronto: the street, the magazine tower, the Editor, the roof and the first Correction).
//
// Registered per map (mapinfo.p5: EventHandlers on MAP06 only; dev14: Quebec, MAP05, is the Ministry now, pq_*.zs). It drives the live scene player in
// VrkHandler (dialogue boxes, stills, cards, narration captions) without changing it: it loads its own steps into
// VrkHandler.sc and watches the steps run (the "do" events). On these maps it switches off the cinema's opening and
// its ep1-only tips. Test harness: +set p5_scene N (see RunTest), choices picked with +set p5_pick N.

class VrkP5Handler : EventHandler
{
	// ---- stages
	const ST_NONE = 0;
	const ST_STREET = 10;
	const ST_LOBBY = 11;
	const ST_F1 = 12;
	const ST_F2 = 13;
	const ST_F3 = 14;
	const ST_TOP = 15;
	const ST_ROOF = 16;
	const ST_DONE = 17;

	// ---- VrkP5Spot args[0] (tools/build_map_p5.py)
	const SP_LIFT = 6;
	const SP_STREET = 7;
	const SP_ROOF = 8;
	const SP_BAR = 12;
	const SP_SUSHI = 14;

	// ---- door tags (SHARED with tools/build_map_p5.py)
	const TAG_TURNSTILE = 600;
	const TAG_ROOFDOOR = 620;

	int stage;
	bool map5;
	VrkB7Arena b7arena;          // B7: the crowd pass (the depot along the train; each floor of the tower)
	String b7obj;
	int tic;
	int prevBtn;
	bool started;

	// scenes run on the live scene player
	Name myScene;
	Array<String> mySteps;
	int scScan;
	int wasKO;

	// what E does now
	Actor useTarget;
	String useKey;
	int useKind;

	// MAP06
	bool met, barDone, rackDone, thinkDone, broadcastUsed, cynicTold;
	int evidence;                    // bits: 1 memo, 2 expenses, 4 column
	int letterHits;
	VrkP5Keypad hacking;
	int hackBarkTics;
	int jostleBarkTics;
	bool jostled;
	int rippleTics;
	VrkP5Editor editor;
	VrkP5Lexie lexie;
	VrkP5Rikki rikki;
	VrkT6Tower t6;                   // T6 (dev29): Toronto's crowds, the two mid-bosses and the Editor's fight (t6_tower.zs)
	// test harness
	int testScene, testT, testHeld;

	static clearscope VrkP5Handler Get()
	{
		return VrkP5Handler(EventHandler.Find("VrkP5Handler"));
	}


	PlayerPawn Hero() { return players[0].mo; }

	static void Log(String s) { Console.PrintfEx(PRINT_NONOTIFY, "P5DBG %s", s); }

	// =====================================================================================================
	// start
	// =====================================================================================================
	override void WorldLoaded(WorldEvent e)
	{
		map5 = level.MapName ~== "MAP05";
		lexie = VrkP5Lexie(FindClass("VrkP5Lexie"));
		rikki = VrkP5Rikki(FindClass("VrkP5Rikki"));
		editor = VrkP5Editor(FindClass("VrkP5Editor"));
		AddUsables("VrkP5Lexie"); AddUsables("VrkP5Rack");
		AddUsables("VrkP5LiftPanel"); AddUsables("VrkP5Vending"); AddUsables("VrkP5FactChecker"); AddUsables("VrkP5Spot");
		if (t6 == null && !map5) t6 = VrkT6Tower.Make(self);      // T6
		if (e.IsSaveGame) return;
		CancelCinemaIntro();
		GiveWizard(1);
	}

	Array<Actor> usables;
	void AddUsables(Class<Actor> cls)
	{
		let it = ThinkerIterator.Create(cls);
		Actor a;
		while ((a = Actor(it.Next())) != null) if (!(a is "VrkP5Spot") || a.args[0] == SP_ROOF || a.args[0] == SP_SUSHI) usables.Push(a);
	}

	// The live VrkHandler starts the cinema's opening on every map; on these maps it is switched off before it shows.
	void CancelCinemaIntro()
	{
		let vh = VrkHandler.Get();
		if (vh == null) return;
		if (vh.scActive && vh.scId == 'intro')
		{
			vh.sc.Clear();
			vh.scPos = 0;
			vh.scActive = false;
			vh.scMode = 0;
			vh.scNar = "";
			vh.scStill = "";
			vh.scId = 'none';
			vh.NarStop();
			Level.SetFrozen(false);
			vh.HideHands(false);
		}
		vh.narQueue.Clear();
		// the cinema's tips speak of punching, throwing, Audrey and seats: not here (the food and view tips stay)
		static const String tips[] = { "TIP_PUNCH", "TIP_THROW", "TIP_JUMP", "TIP_TALK", "TIP_SEATS", "TIP_KEY",
			"TIP_EXIT", "TIP_BIN", "TIP_AUDREY", "V1_STREET", "V1_AUDREY", "V1_LOBBY", "V1_LADS", "V1_ESCAPE", "V1_BRAWL" };
		for (int i = 0; i < 15; i++) if (vh.narPlayed.Find(tips[i]) >= vh.narPlayed.Size()) vh.narPlayed.Push(tips[i]);
	}

	// The junior wizard's kit (a simple stand-in for dev3's powers): the staff, the Manifestation, the grey cloak.
	void GiveWizard(int robe)
	{
		let p = Hero();
		if (p == null) return;
		// T6 (dev29): no Oak Staff stand-in any more (the core's Mind Beam does its work, and its empty slot on the ring made
		// Toronto's second weapon pickup ask "LEAVE ONE BEHIND", which holds the world). The Manifestation stays.
		p.GiveInventory("VrkP5Manifest", 1);
		// T6 (dev29): his fists stay (the rule of dev25: every level starts with fists and the spells he has learned)
		if (p.FindInventory("VrkFist", true) == null) p.GiveInventory("VrkFist", 1);
		p.GiveInventory("VrkP5Robe", 1);
		let r = VrkP5Robe(p.FindInventory("VrkP5Robe"));
		if (r != null && r.kind < robe) r.kind = robe;
	}

	void Begin()
	{
		started = true;
		stage = ST_STREET; PlayScene('p5_toronto');
		S_ChangeMusic("VRMAP01");
		let vh = VrkHandler.Get();
		if (vh != null) vh.SaveCheckpoint();
	}

	// =====================================================================================================
	// scenes: our steps on the live scene player
	// =====================================================================================================
	void PlayScene(Name id)
	{
		let vh = VrkHandler.Get();
		if (vh == null) return;
		Array<String> s;
		VrkP5Scripts.Get(id, s);
		if (s.Size() == 0) return;
		if (vh.scActive) { Log(String.Format("scene %s asked for while %s is showing: skipped", id, vh.scId)); return; }
		// narration with no caption entry falls back to the words in a plain box (the LANGUAGE key is the id)
		for (int i = 0; i < s.Size(); i++)
			if (s[i].Left(4) == "nar " && !vh.NarHas(s[i].Mid(4))) s[i] = s[i].Mid(4);
		mySteps.Clear();
		vh.sc.Clear();
		for (int i = 0; i < s.Size(); i++) { mySteps.Push(s[i]); vh.sc.Push(s[i]); }
		if (!vh.NarBusy() && vh.narQueue.Size() > 0) { String q = vh.narQueue[0]; vh.narQueue.Delete(0); vh.NarStart(q, false); }
		vh.scId = id;
		vh.scPos = 0;
		vh.scActive = true;
		vh.scStill = "";
		vh.scMode = 0;
		vh.needRelease = true;
		vh.useHeld = 0;
		Level.SetFrozen(true);
		let p = Hero();
		if (p != null) p.vel = (0, 0, 0);
		vh.HideHands(true);
		myScene = id;
		scScan = 0;
		Log(String.Format("scene %s (%d steps)", id, s.Size()));
		vh.Advance();
		ScanEvents(vh);
	}

	// "do" steps that the scene player has passed (it ignores them itself)
	void ScanEvents(VrkHandler vh)
	{
		if (myScene == 'none') return;
		int upto = (vh.scActive && vh.scId == myScene) ? vh.scPos : mySteps.Size();
		while (scScan < upto && scScan < mySteps.Size())
		{
			String st = mySteps[scScan];
			scScan++;
			if (st.Left(3) == "do ") SceneEvent(st.Mid(3));
		}
	}

	void SceneEvent(String ev)
	{
		let p = Hero();
		Log(String.Format("event %s", ev));
		if (ev == "none") { }
		else if (ev == "follow") StartFollowing();
		else if (ev == "broadcast") Broadcast();
		else if (ev == "fight") EditorStart();
		else if (ev == "sitdown") { if (editor != null) editor.SitDown(); if (t6 != null) t6.EditorDown(); }   // T6
		else if (ev == "roof")
		{
			Door_Open(TAG_ROOFDOOR, 16);
			stage = ST_ROOF;
			let vh = VrkHandler.Get();
			if (vh != null) vh.SaveCheckpoint();
		}
		else if (ev == "ripple") rippleTics = 130;
		else if (ev == "masthead") Correction();
		else if (ev == "archmage")
		{
			let r = VrkP5Robe(p != null ? p.FindInventory("VrkP5Robe") : null);
			if (r != null) { r.kind = 2; r.Apply(); }
		}
	}

	void SceneEnded(Name id)
	{
		let p = Hero();
		let vh = VrkHandler.Get();
		Log(String.Format("scene ended %s", id));
		if (id == 'none') { }
		else if (id == 'p5_letter1' || id == 'p5_letter2' || id == 'p5_letter3')      // T6: the next phase (after the third, the horn)
		{
			if (t6 != null) t6.AfterLetter(id == 'p5_letter1' ? 1 : (id == 'p5_letter2' ? 2 : 3));
		}
		else if (id == 'p5_letter4') PlayScene('p5_down');
		else if (id == 'p5_editor') OpenMini(LetterPick('ed_who', "$P5_MG_WHO", "$P5_LT_EDITOR", VrkP5Mini.R_GOOD, "$P5_LT_LETTERS", VrkP5Mini.R_FAIR, "$P5_LT_READERS", VrkP5Mini.R_FAIR));
		else if (id == 'p5_bounce') EditorStart();
		else if (id == 'p5_edaim') EditorAimDone();      // dev23: the web beam page has answered (or timed out)
		else if (id == 'p5_sushigood' || id == 'p5_soup' || id == 'p5_sushifair') OpenMini(LetterPick('tip', "$P5_MG_TIP", "$P5_TIP_12", VrkP5Mini.R_FAIR, "$P5_TIP_15", VrkP5Mini.R_FAIR, "$P5_TIP_25", VrkP5Mini.R_GOOD));
		else if (id == 'p5_correction') FinishMap();
		else if (id == 'p5_meet' || id == 'p5_think') { }
	}

	void FinishMap()
	{
		stage = ST_DONE;
		let dc = CVar.FindCVar("vrk_done");
		if (dc != null && dc.GetString().IndexOf(level.MapName) < 0) dc.SetString(dc.GetString() .. level.MapName .. ",");
		Log(String.Format("map finished %s", level.MapName));
		if (VrkB7Story.ViaBasement(map5 ? "MAP06" : "MAP07")) return;   // B7: Basement visit 3 before Toronto, 4 before Ottawa
		Level.ExitLevel(0, false);
	}

	// =====================================================================================================
	// every tic
	// =====================================================================================================
	override void WorldTick()
	{
		tic++;
		let vh = VrkHandler.Get();
		let p = Hero();
		if (vh == null || p == null) return;
		if (tic <= 2) CancelCinemaIntro();
		HarnessPoll();
		if (!started && tic >= 2 && testScene == 0) Begin();

		// our scene: its events, its end, and speech boxes beside our own people
		if (myScene != 'none')
		{
			ScanEvents(vh);
			if (!vh.scActive || vh.scId != myScene)
			{
				Name id = myScene;
				myScene = 'none';
				if (id == 'p5_mini') MiniSkipped();
				else SceneEnded(id);
			}
		}
		if (vh.scActive && vh.scMode == 1 && vh.scActor == null && vh.scSpeaker.Length() > 0 && vh.scSpeaker != "VRAN")
			vh.scActor = SpeakerActor(vh.scSpeaker);
		if (mini != null) MiniTick(vh);

		// the robes
		let r = VrkP5Robe(p.FindInventory("VrkP5Robe"));
		if (r != null) r.Apply();

		// back on his feet after a knock-out (the live code restored the checkpoint)
		if (wasKO && vh.koKind == 0) OnRevive();
		wasKO = vh.koKind;

		if (rippleTics > 0) rippleTics--;
		if (hackBarkTics > 0) hackBarkTics--;
		if (jostleBarkTics > 0) jostleBarkTics--;
		if (testScene > 0) TestTick(p);
		if (clongTics > 0) clongTics--;
		if (p.health < 30 && p.health > 0 && !lowSaid && !vh.SceneOpen()) { if (Say("$P5_VRAN_HEADGAME", null, true)) lowSaid = true; }
		if (p.health >= 50) lowSaid = false;
		if (stage == ST_ROOF && !unbanDone && !vh.SceneOpen() && p.pos.z > 2150 && p.pos.y > 1264) { unbanDone = true; PlayScene('p5_unban'); }

		if (vh.SceneOpen() || vh.finishTimer > 0 || mini != null) { prevBtn = players[0].original_cmd.buttons; return; }

		int btn = players[0].original_cmd.buttons;
		bool held = (btn & BT_USE) != 0 || testHeld > 0;
		bool pressed = (btn & BT_USE) && !(prevBtn & BT_USE);
		prevBtn = btn;
		if (testHeld > 0) testHeld--;

		switch (stage)
		{
		case ST_STREET: StreetTick(p); break;
		}
		if (!map5 && t6 != null) t6.Tick(p);                  // T6: the floor's fight, boss, steps, arrow
		if (!map5) { KeypadTick(p, held); if (stage == ST_TOP) EditorTick(p); }
		FindUseTarget(p);
		if (pressed && useTarget != null) UseOn(useTarget, useKind);
	}

	void OnRevive()
	{
		S_ChangeMusic("VRMAP01");
		if (t6 != null) t6.OnRevive();                                   // T6: arenas restart by themselves; bosses and phases here
		else if (editor != null && editor.active) editor.Begin();
		Log(String.Format("revived at stage %d", stage));
	}

	// =====================================================================================================
	// what E does: talk to someone, read something, use a lift, ask Lexie for the Broadcast, think
	// =====================================================================================================
	const USE_TALK = 1;
	const USE_LIFT = 2;
	const USE_SHOW = 3;
	const USE_BROADCAST = 4;
	const USE_VEND = 5;
	const USE_THINK = 6;
	const USE_READ = 7;
	const USE_SUSHI = 8;

	void FindUseTarget(PlayerPawn p)
	{
		useTarget = null; useKey = ""; useKind = 0;
		double best = 1e9;
		for (int ux = 0; ux < usables.Size(); ux++)
		{
			Actor a = usables[ux];
			if (a == null || a == p || abs(a.pos.z - p.pos.z) > 160) continue;
			int kind = 0; String key = "";
			if (a is "VrkP5Lexie" && !met) { kind = USE_TALK; key = "$P5_PROMPT_TALK"; }
			else if (a is "VrkP5Lexie" && met && stage == ST_F3 && !broadcastUsed) { kind = USE_BROADCAST; key = "$P5_PROMPT_BROADCAST"; }
			else if (a is "VrkP5Rack" && !rackDone) { kind = USE_READ; key = "$P5_PROMPT_READ"; }
			else if (a is "VrkP5LiftPanel") { kind = USE_LIFT; key = "$P5_PROMPT_LIFT"; }
			else if (a is "VrkP5Vending" && !VrkP5Vending(a).used && !tipMean && rikki != null && rikki.following) { kind = USE_VEND; key = "$P5_PROMPT_VEND"; }
			else if (a is "VrkP5FactChecker" && a.health > 0 && !VrkP5Crowd(a).curious && evidence != 0) { kind = USE_SHOW; key = "$P5_PROMPT_SHOW"; }
			else if (a is "VrkP5Spot" && a.args[0] == SP_SUSHI && !sushiDone) { kind = USE_SUSHI; key = "$P5_PROMPT_SUSHI"; }
			else if (a is "VrkP5Spot" && a.args[0] == SP_ROOF && stage == ST_ROOF && unbanDone) { kind = USE_THINK; key = "$P5_PROMPT_THINK"; }
			if (kind == 0) continue;
			double reach = kind == USE_THINK ? 220 : 120;
			double d = p.Distance2D(a) - a.radius;
			if (d > reach) continue;
			if (kind != USE_THINK && abs(Actor.DeltaAngle(p.angle, p.AngleTo(a))) > 45) continue;
			// dev23 (dev17 fix 8): the roof's E no longer needs him to face the masthead (north within 50 degrees); a player
			// looking anywhere else got no prompt and no hint. The 220-unit reach stays.
			if (d < best) { best = d; useTarget = a; useKey = key; useKind = kind; }
		}
		// T6: show one of the tower's fact-checkers something true (once he holds a piece of the Letter)
		if (t6 != null && EvidenceCount() > 0)
		{
			let f = t6.FactCheckerNear(p);
			if (f != null && p.Distance2D(f) - f.radius < best) { useTarget = f; useKey = "$P5_PROMPT_SHOW"; useKind = USE_SHOW; }
		}
	}

	void UseOn(Actor a, int kind)
	{
		let p = Hero();
		if (kind == USE_TALK)
		{
			if (a is "VrkP5Lexie") { met = true; PlayScene('p5_meet'); }
		}
		else if (kind == USE_READ) { rackDone = true; PlayScene('p5_rack'); }
		else if (kind == USE_LIFT) UseLift(a.args[0]);
		else if (kind == USE_VEND)
		{
			VrkP5Vending(a).used = true;
			let s = Actor.Spawn("VrkSushiRoll", a.pos + (cos(a.angle) * 40, sin(a.angle) * 40, 8));
			if (s != null) { s.bDropped = true; s.vel = (cos(a.angle) * 2, sin(a.angle) * 2, 2); }
			Say("$P5_RK_VEND", rikki, true);
		}
		else if (kind == USE_SHOW)
		{
			let c = VrkP5Crowd(a);
			if (c != null) c.MakeCurious();
			if (c != null && c.curious) VrkDiary.Award("MAP06", "factcheck");      // DIARY (b11)
			let f6 = VrkT6FactChecker(a);                                            // T6: the tower's fact-checkers
			if (f6 != null) { f6.MakeCurious(); VrkDiary.Award("MAP06", "factcheck"); }
			Log("fact-checker shown the evidence: curious");
		}
		else if (kind == USE_BROADCAST) { broadcastUsed = true; PlayScene('p5_broadcast'); }
		else if (kind == USE_THINK) { stage = ST_DONE; PlayScene('p5_correction'); }
		// dev23: Sushi Wednesday was an engine Flash timing game (the rule of 2 December): the scene plays on as if it went well
		else if (kind == USE_SUSHI) { sushiDone = true; if (p != null) p.GiveInventory("VrkSushiBoat", 1); PlayScene('p5_sushigood'); }
	}

	// A line in someone's own box during play (never stops it).
	bool Say(String key, Actor who, bool important = false)
	{
		let vh = VrkHandler.Get();
		return vh != null && vh.Bark(key, important, who);
	}

	void CrowdBark(VrkP5Crowd c, String key)
	{
		Say(key, c, false);
	}

	Actor SpeakerActor(String who)
	{
		if (who == "LEXIE") return lexie;
		if (who == "RIKKI") return rikki;
		if (who == "EDITOR") return editor;
		Class<Actor> cls = null;
		if (who == "SECURITY") cls = "VrkP5Security";
		else if (who == "SUB-EDITOR") cls = "VrkP5SubEditor";
		else if (who == "FACT-CHECKER") cls = "VrkP5FactChecker";
		if (cls == null) return null;
		let p = Hero();
		let it = ThinkerIterator.Create(cls);
		Actor a, best = null;
		double bd = 1e9;
		while ((a = Actor(it.Next())) != null)
		{
			double d = p != null ? p.Distance2D(a) : 0;
			if (d < bd) { bd = d; best = a; }
		}
		return best;
	}

	// =====================================================================================================
	// ---- the mini-games (p5_mini.zs): each runs as a held scene on the live player, so the world waits
	VrkP5Mini mini;
	int picksUsed;
	int letterWho, letterOpens, letterSigned;
	bool sushiDone, unbanDone, lowSaid, tipMean;
	int clongTics;

	void OpenMini(VrkP5Mini m)
	{
		let vh = VrkHandler.Get();
		if (vh == null || vh.scActive) return;
		mini = m;
		vh.sc.Clear(); vh.sc.Push("wait 999999");
		mySteps.Clear(); mySteps.Push("wait 999999");
		vh.scId = 'p5_mini'; vh.scPos = 0; vh.scActive = true; vh.scStill = ""; vh.scMode = 0; vh.needRelease = true; vh.useHeld = 0;
		Level.SetFrozen(true);
		vh.HideHands(true);
		myScene = 'p5_mini'; scScan = 0;
		m.prev = players[0].original_cmd.buttons;
		vh.Advance();
		Log(String.Format("mini-game %s (kind %d)", m.id, m.kind));
	}

	void MiniTick(VrkHandler vh)
	{
		if (mini == null || !mini.Tick()) return;
		let m = mini;
		mini = null;
		myScene = 'none';
		vh.EndScene();
		Log(String.Format("mini-game %s: result %d pick %d", m.id, m.result, m.sel));
		MiniDone(m);
	}

	// held Use skipped the mini-game: count it as a miss, the story goes on
	void MiniSkipped()
	{
		let m = mini;
		mini = null;
		if (m == null) return;
		m.result = VrkP5Mini.R_MISS;
		m.sel = 0;
		MiniDone(m);
	}

	VrkP5Mini LetterPick(Name id, String title, String a, int qa, String b, int qb, String c = "", int qc = 0)
	{
		let m = VrkP5Mini.Pick(id, title);
		m.Add("", a, qa); m.Add("", b, qb);
		if (c.Length() > 0) m.Add("", c, qc);
		return m;
	}

	VrkP5Mini Aim(Name id) { return VrkP5Mini.Make(VrkP5Mini.K_HOLD, id, "$P5_MG_AIM", "$P5_MG_AIM_HINT"); }

	void MiniDone(VrkP5Mini m)
	{
		let p = Hero();
		int G = VrkP5Mini.R_GOOD, F = VrkP5Mini.R_FAIR, X = VrkP5Mini.R_MISS;
		// ---- the Letter to the Editor (before the fight), then Aim the beam on every line read at him
		if (m.id == 'ed_who')
		{
			OpenMini(LetterPick('ed_opens', "$P5_MG_OPENS", "$P5_JEFF_ASK", G, "$P5_LT_SPECULATE", F, "$P5_JEFF_COMPLAIN", X));
			return;
		}
		if (m.id == 'ed_opens')
		{
			letterOpens = m.result;
			OpenMini(LetterPick('ed_signed', "$P5_MG_SIGNED", "$P5_LT_SIGN1", G, "$P5_LT_SIGN2", F, "$P5_LT_SIGN3", F));
			return;
		}
		if (m.id == 'ed_signed')
		{
			if (letterOpens == X) { if (p != null && p.health > 12) p.DamageMobj(null, null, 10, 'Melee'); PlayScene('p5_bounce'); }
			else EditorStart();
			return;
		}
		if (m.id == 'ed_aim')
		{
			if (editor == null) return;
			if (m.result == X) VrkDiary.Spoil("presses");      // DIARY (b11): a line came back below fair
			if (m.result == X) { editor.Reel(); Say("$P5_ED_2", editor, true); PlayScene('p5_fizzle'); return; }
			if (m.result == VrkP5Mini.R_OVER && p != null && p.health > 12) p.A_SetHealth(p.health - 8);
			letterHits++;
			editor.Reel();
			Log(String.Format("the Letter: line %d", letterHits));
			Name sc = 'p5_letter1';
			if (letterHits == 2) sc = 'p5_letter2';
			else if (letterHits == 3) sc = 'p5_letter3';
			else if (letterHits >= 4) sc = 'p5_letter4';
			PlayScene(sc);
			return;
		}
		// ---- Sushi Wednesday, then the tip
		if (m.id == 'sushi')
		{
			if (p != null)
			{
				if (m.result == G) p.GiveInventory("VrkSushiBoat", 1);
				else if (m.result == F) p.GiveInventory("VrkSushiRoll", 1);
			}
			PlayScene(m.result == G ? 'p5_sushigood' : (m.result == X ? 'p5_soup' : 'p5_sushifair'));
			return;
		}
		if (m.id == 'tip')
		{
			// tip karma: a big tip comes back as something free at the next place; a mean one comes back too
			if (m.sel == 2)
			{
				let b = Actor.Spawn("VrkBurritoGiant", (520, 2700, 0));
				if (b != null) b.SetZ(b.floorz);
				Say("$P5_VRAN_FLOW", null, true);
			}
			else if (m.sel == 0) tipMean = true;
			return;
		}
	}

	// =====================================================================================================
	// MAP06 (1): the street, Lexie and Rikki, the magazines
	// =====================================================================================================
	void StreetTick(PlayerPawn p)
	{
		Actor bar = FindSpot(SP_BAR);
		if (!barDone && bar != null && p.Distance2D(bar) < 260 && abs(Actor.DeltaAngle(p.angle, 180)) < 60)
		{
			barDone = true;
			PlayScene('p5_bar');
			return;
		}
		if (p.pos.y > 2576)
		{
			stage = ST_LOBBY;
			VrkDiary.Watch("tower");      // DIARY (b11): from the lobby a knock-out spoils it
			if (!met) { met = true; StartFollowing(); }
			let vh = VrkHandler.Get();
			if (vh != null) vh.SaveCheckpoint();
			if (t6 != null) t6.Lobby();                                      // T6: tower security comes down to meet him
		}
	}

	void StartFollowing()
	{
		let p = Hero();
		if (lexie != null) { lexie.following = true; }
		if (rikki != null) { rikki.following = true; }
		if (p != null && p.pos.y > 2576)
		{
			if (lexie != null) lexie.PlaceNear(p);
			if (rikki != null) rikki.PlaceNear(p, 40);
		}
	}

	// =====================================================================================================
	// MAP06 (2): Rikki's doors (a stand-in for dev7's hacking: hold E at the keypad; she kneels; the bar fills;
	// anyone hostile near her stops it until Vran clears them off)
	// =====================================================================================================
	bool HostileNear(Actor at, double r)
	{
		if (at == null) return false;
		let it = BlockThingsIterator.Create(at, r);
		while (it.Next())
		{
			let c = it.thing;                                                // T6: anyone hostile, not only the cinema's crowd
			if (c == null || !c.bIsMonster || c.health <= 0 || c.bFriendly || c.target == null || c is "VrkP5Editor") continue;
			if (at.Distance2D(c) < r) return true;
		}
		return false;
	}

	VrkP5Keypad KeypadNear(PlayerPawn p)
	{
		let it = ThinkerIterator.Create("VrkP5Keypad");
		VrkP5Keypad k, best = null;
		double bd = 130;
		while ((k = VrkP5Keypad(it.Next())) != null)
		{
			if (k.done) continue;
			double d = p.Distance2D(k);
			if (d < bd && abs(Actor.DeltaAngle(p.angle, p.AngleTo(k))) < 70) { bd = d; best = k; }
		}
		return best;
	}

	void AlertFloor(Actor at)
	{
		let p = Hero();
		let it = ThinkerIterator.Create("VrkP5Crowd");
		VrkP5Crowd c;
		while ((c = VrkP5Crowd(it.Next())) != null)
		{
			if (c.health <= 0 || c.goingHome || c is "VrkP5Editor" || c.Distance2D(at) > 1100 || abs(c.pos.z - at.pos.z) > 200) continue;
			if (c.target == null) { c.target = p; c.SetStateLabel("See"); }
		}
	}

	void KeypadTick(PlayerPawn p, bool held)
	{
		let k = KeypadNear(p);
		bool rikkiHere = rikki != null && rikki.following;
		if (k != null && held && rikkiHere)
		{
			if (!thinkDone) { thinkDone = true; PlayScene('p5_think'); return; }
			if (hacking != k)
			{
				hacking = k;
				rikki.kneeling = true;
				Vector2 at = k.pos.xy + (cos(k.angle + 180), sin(k.angle + 180)) * 28 + (cos(k.angle + 90), sin(k.angle + 90)) * 20;
				rikki.SetOrigin((at.x, at.y, rikki.pos.z), false);
				rikki.SetZ(rikki.floorz);
				rikki.angle = k.angle;
				rikki.ClearInterpolation();
				Say(random(0, 1) ? "$P5_RK_ASK1" : "$P5_RK_ASK2", rikki, true);
				hackBarkTics = 35 * 5;
				AlertFloor(k);
				Log(String.Format("keypad %d: Rikki starts (%d s x %d)", k.args[3], k.args[1], k.Stages()));
			}
			jostled = HostileNear(rikki, 110) || HostileNear(k, 110);
			if (t6 != null && !t6.KeypadAllowed()) jostled = true;             // T6: not while the floor's fight is on
			if (jostled)
			{
				if (jostleBarkTics == 0) { jostleBarkTics = 35 * 6; Say(random(0, 1) ? "$P5_RK_JOST1" : "$P5_RK_JOST2", rikki, true); }
				return;
			}
			k.progress++;
			if (hackBarkTics == 0)
			{
				hackBarkTics = 35 * 5;
				static const String work[] = { "$P5_RK_WORK1", "$P5_RK_WORK2", "$P5_RK_WORK3" };
				Say(work[random(0, 2)], rikki, false);
			}
			if (k.progress >= k.StageTics())
			{
				k.progress = 0;
				k.stagesDone++;
				if (k.stagesDone < k.Stages()) { Say("$P5_RK_JOST2", rikki, true); AlertFloor(k); return; }
				k.done = true;
				k.frame = 1;
				Door_Open(k.args[0], 24);
				rikki.kneeling = false;
				hacking = null;
				Say(random(0, 1) ? "$P5_RK_DONE1" : "$P5_RK_DONE2", rikki, true);
				Log(String.Format("keypad %d open (tag %d)", k.args[3], k.args[0]));
			}
			return;
		}
		// let go: the bar keeps its place; walk away and she gets up
		if (hacking != null && p.Distance2D(hacking) > 360)
		{
			if (rikki != null) rikki.kneeling = false;
			hacking = null;
		}
	}

	// The lifts: up one floor (with Lexie and Rikki). Not before he has found what is on this floor.
	void UseLift(int dest)
	{
		let p = Hero();
		int have = (evidence & 1) + ((evidence >> 1) & 1) + ((evidence >> 2) & 1);
		if (have < dest - 1) { PlayScene('p5_notyet'); return; }
		Actor s = FindSpot(SP_LIFT, dest);
		if (s == null) return;
		Put(s.pos.x, s.pos.y, 90);
		if (lexie != null && lexie.following) lexie.PlaceNear(p);
		if (rikki != null && rikki.following) { rikki.kneeling = false; rikki.PlaceNear(p, 40); }
		hacking = null;
		stage = dest >= 4 ? ST_TOP : ST_F1 + dest - 1;
		let vh = VrkHandler.Get();
		if (vh != null) vh.SaveCheckpoint();
		Log(String.Format("lift to floor %d (stage %d)", dest, stage));
		if (t6 != null) t6.OnFloor(dest);                                                          // T6 (dev29): the floor's crowd and boss (was B7Floor)
		else if (stage >= ST_F1 && stage <= ST_F3) B7Floor(dest);                                // B7: tower security
		if (stage == ST_TOP) VrkDiary.Award("MAP06", "tower");      // DIARY (dev20)
		if (stage == ST_TOP) PlayScene('p5_editor');
	}

	// ---- B7 (DESIGN_COMBAT.md section 6): the tower is floor after floor of security with submachine guns (the SMG is first
	// found here: VrkFoeTowerSec). A checkpoint before each (VrkB7Arena). (dev14: the Quebec depot fight went with MAP05.)
	void B7Floor(int n)
	{
		if (b7arena != null) b7arena.EndArena();
		double ox = 2000 + 1400 * (n - 1);
		b7arena = VrkB7Arena.Make(String.Format("tower floor %d", n), (ox + 16, 112), (ox + 1008, 848), 24);
		if (n == 1) b7arena.Add("VrkFoeTowerSec", 4).Add("VrkFoeThug", 4).Add("VrkFoeTowerSec", 4);
		else if (n == 2) b7arena.Add("VrkFoeTowerSec", 6).Add("VrkFoeRiot", 4).Add("VrkFoeTowerSec", 4);
		else b7arena.Add("VrkFoeTowerSec", 6).Add("VrkFoeThug", 4).Add("VrkFoeTowerSec", 6);
		b7arena.Spot((ox + 60, 820)).Spot((ox + 964, 820)).Spot((ox + 60, 420)).Spot((ox + 964, 420)).Spot((ox + 300, 700)).Spot((ox + 724, 700));
		b7obj = "$B7_OBJ_FLOOR";
		b7arena.Begin();
		let vh = VrkHandler.Get();
		if (vh != null && n == 1) vh.Narrate("B7_FLOOR");
		Log(String.Format("B7: tower floor %d, security", n));
	}

	void OnEvidence(int kind)
	{
		evidence |= 1 << clamp(kind, 0, 2);
		Log(String.Format("evidence %d found (bits %d)", kind, evidence));
	}

	clearscope int EvidenceCount() const { return (evidence & 1) + ((evidence >> 1) & 1) + ((evidence >> 2) & 1); }

	// ---- Lexie's Broadcast: one Message to the whole building. The interns all go home; so does everyone else.
	void Broadcast()
	{
		let it = ThinkerIterator.Create("VrkP5Crowd");
		VrkP5Crowd c;
		Array<VrkP5Crowd> all;
		while ((c = VrkP5Crowd(it.Next())) != null) if (c.health > 0 && !(c is "VrkP5Editor")) all.Push(c);
		for (int i = 0; i < all.Size(); i++) all[i].GoHome();
		int n6 = t6 != null ? t6.Broadcast() : 0;                         // T6: and every one of the tower's interns
		if (all.Size() + n6 >= 12) VrkDiary.Award("MAP06", "broadcast");      // DIARY (b11)
		Log(String.Format("broadcast: %d went home", all.Size() + n6));
	}

	// =====================================================================================================
	// MAP06 (3): the Editor. The Letter is read at him, one line per piece found.
	// =====================================================================================================
	void EditorTick(PlayerPawn p)
	{
	}

	void EditorDeclaims(VrkP5Editor ed)
	{
		Say(random(0, 1) ? "$P5_ED_1" : "$P5_ED_2", ed, false);
	}

	bool EditorHit(VrkP5Editor ed)
	{
		if (ed.mode == 3 || ed.mode == 4 || !ed.active) return false;
		if (EvidenceCount() < 3)
		{
			Say("$P5_ED_2", ed, true);
			return false;
		}
		// T6: the Oak Staff's beam is one more hit in the fight; the Letter is read when a phase is beaten
		if (t6 != null) { if (!ed.CanBeHurt()) return false; ed.DamageMobj(Hero(), Hero(), 40, 'P5Beam', 0, 0); return true; }
		EditorBeam();
		return true;
	}

	// T6: the beam at the end of a phase (force: the third try, it lands whatever happens)
	void EditorBeamT6(bool force)
	{
		if (force) { EditorAimResult(VrkP5Mini.R_GOOD); return; }
		EditorBeam();
	}

	void EditorStart()
	{
		if (t6 != null) t6.EditorStart();
		else if (editor != null) editor.Begin();
	}

	clearscope bool HasPiece(int n) const { return n >= 1 && n <= 3 && (evidence & (1 << (n - 1))) != 0; }
	void OpenDoor(int tag) { Door_Open(tag, 24); }
	void RouteBroadcast() { if (!broadcastUsed && met) { broadcastUsed = true; PlayScene('p5_broadcast'); } }

	// dev23: the Letter's beam at the Editor is VrkMini.AimBeam, the web page only (BUILDERS.md, the rule of 2 December):
	// it was an engine hold-E timing game (VrkP5Mini K_HOLD). With the web page off the beam simply lands; a page that
	// never answers (VrkWebArcade's timeout) counts as fair, which also lands.
	void EditorBeam()
	{
		if (VrkMini.UseArcade()) { PlayScene('p5_edaim'); return; }
		EditorAimResult(VrkP5Mini.R_GOOD);
	}

	void EditorAimDone()
	{
		int r = 2;
		let vh = VrkHandler.Get();
		if (vh != null && vh.ext != null && vh.ext.Choice("aim") >= 0) r = vh.ext.Choice("aim");
		Log(String.Format("the Letter's beam (web page): %d", r));
		EditorAimResult(r <= 0 ? VrkP5Mini.R_MISS : (r == 1 ? VrkP5Mini.R_FAIR : VrkP5Mini.R_GOOD));
	}

	void EditorAimResult(int res)
	{
		let p = Hero();
		if (editor == null) return;
		if (res == VrkP5Mini.R_MISS) VrkDiary.Spoil("presses");      // DIARY (b11): a line came back below fair
		if (res == VrkP5Mini.R_MISS) { editor.Reel(); Say("$P5_ED_2", editor, true); PlayScene('p5_fizzle'); if (t6 != null) t6.BeamMissed(); return; }
		letterHits++;
		editor.Reel();
		Log(String.Format("the Letter: line %d", letterHits));
		Name sc = 'p5_letter1';
		if (letterHits == 2) sc = 'p5_letter2';
		else if (letterHits == 3) sc = 'p5_letter3';
		else if (letterHits >= 4) sc = 'p5_letter4';
		PlayScene(sc);
	}

	// ---- the beam landed (or missed)
	void OnBeam(Actor src, Actor victim)
	{
		if (victim == null) return;
		let c = VrkP5Crowd(victim);
		if (c != null)
		{
			bool did = c.OnBeam(src);
			if (!did && c.cynic && !c.curious && c.health > 0)
			{
				if (!cynicTold) { cynicTold = true; let vh = VrkHandler.Get(); if (vh != null) vh.Narrate("P5_N_CYNIC"); }
				Say("$P5_FACT_1", c, false);
			}
			Log(String.Format("beam on %s: %s", c.GetClassName(), did ? "down" : "nothing"));
			return;
		}
		let cc = VrkCrowd(victim);
		if (cc != null && cc.health > 0) cc.DamageMobj(src, src, cc.health + 1000, 'P5Beam', DMG_FORCED);
	}

	void OnManifest()
	{
		Log("manifested a burrito");
	}

	void OnKnockedOut(VrkP5Crowd c)
	{
		if (random(0, 2) == 0 && VrkEnemySupply.Keep())
		{
			let f = Actor.Spawn("VrkBurritoHalf", c.pos + (0, 0, 16));
			if (f != null) { f.vel = (frandom(-2, 2), frandom(-2, 2), 4); f.bDropped = true; }
		}
		let vh = VrkHandler.Get();
		if (random(0, 3) == 0) clongTics = 30;
		else if (vh != null && random(0, 2) == 0) vh.VranBark("KO");
	}

	// =====================================================================================================
	// MAP06 (4): the roof. The first Correction: the masthead has a different name, and always had.
	// =====================================================================================================
	void Correction()
	{
		TextureID a = TexMan.CheckForTexture("P5MASTA", TexMan.Type_Any);
		TextureID b = TexMan.CheckForTexture("P5MASTB", TexMan.Type_Any);
		int n = 0;
		for (int i = 0; i < level.Lines.Size(); i++)
		{
			Line ln = level.Lines[i];
			for (int sd = 0; sd < 2; sd++)
			{
				Side s = ln.sidedef[sd];
				if (s == null) continue;
				for (int part = 0; part < 3; part++)
					if (s.GetTexture(part) == a) { s.SetTexture(part, b); n++; }
			}
		}
		let it = ThinkerIterator.Create("VrkP5Magazine");
		Actor m;
		while ((m = Actor(it.Next())) != null) { m.frame = 1; n++; }
		it = ThinkerIterator.Create("VrkP5Masthead");
		while ((m = Actor(it.Next())) != null) { m.frame = 1; n++; }
		Log(String.Format("correction: %d things changed", n));
	}

	// =====================================================================================================
	// helpers
	// =====================================================================================================
	Actor FindSpot(int kind, int idx = -1)
	{
		let it = ThinkerIterator.Create("VrkP5Spot");
		Actor a;
		while ((a = Actor(it.Next())) != null)
			if (a.args[0] == kind && (idx < 0 || a.args[1] == idx)) return a;
		return null;
	}

	Actor FindClass(Class<Actor> cls)
	{
		let it = ThinkerIterator.Create(cls);
		return Actor(it.Next());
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

	// =====================================================================================================
	// the objective plaque, the E prompt, Rikki's laptop, the horn, the ripple, the choice
	// =====================================================================================================
	clearscope String ObjectiveText() const
	{
		if (t6 != null) { String s6 = t6.ObjectiveText(); if (s6.Length() > 0) return s6; }                    // T6
		if (b7arena != null && !b7arena.Done()) return String.Format(StringTable.Localize(b7obj), b7arena.Left());   // B7
		switch (stage)
		{
		case ST_STREET: return StringTable.Localize(met ? "$T6_OBJ_GOIN" : "$P5_OBJ_STREET");
		case ST_LOBBY: return StringTable.Localize("$P5_OBJ_LOBBY");
		case ST_F1: return StringTable.Localize((evidence & 1) ? "$P5_OBJ_UP" : "$P5_OBJ_F1");
		case ST_F2: return StringTable.Localize((evidence & 2) ? "$P5_OBJ_UP" : "$P5_OBJ_F2");
		case ST_F3: return StringTable.Localize((evidence & 4) ? "$P5_OBJ_UP" : "$P5_OBJ_F3");
		case ST_TOP: return String.Format(StringTable.Localize("$P5_OBJ_EDITOR"), 4 - letterHits);
		case ST_ROOF: return StringTable.Localize("$T6_OBJ_ROOF");
		}
		return "";
	}

	override void RenderOverlay(RenderEvent e)
	{
		let vh = VrkHandler.Get();
		if (vh == null) return;
		int sw = Screen.GetWidth(), sh = Screen.GetHeight();
		if (rippleTics > 0) DrawRipple(sw, sh);
		if (clongTics > 0 && !vh.scActive)
		{
			String cl = StringTable.Localize("$P5_CLONG");
			double cs = max(1.0, sh / 160.0);
			// dev23: the drawn CLONG (UI_CLONG) when it is in the build
			double ch = sh * 0.16, cw = ch * VrkUiPic.Aspect("UICLONG");
			if (!VrkUiPic.Draw("UICLONG", (sw - cw) / 2, sh * 0.3 - ch * 0.2, cw, ch, min(1.0, clongTics / 10.0)))
			Screen.DrawText(BigFont, Font.CR_YELLOW, (sw - BigFont.StringWidth(cl) * cs) / 2, sh * 0.3, cl, DTA_ScaleX, cs, DTA_ScaleY, cs, DTA_Alpha, min(1.0, clongTics / 10.0));
		}
		if (vh.koKind != 0 || vh.finishTimer > 0) return;
		if (mini != null) { mini.Draw(vh, sw, sh); return; }
		if (vh.scActive) return;
		DrawObjective(vh, sw, sh);
		if (t6 != null) { String wk = t6.WeakText(); if (wk.Length() > 0) DrawCentre(vh, wk, sw, sh, 0.22, Color(255, 255, 90, 60)); }   // T6: the tells
		if (hacking != null) DrawLaptop(vh, sw, sh);
		else if (useTarget != null) DrawPrompt(vh, StringTable.Localize(useKey), sw, sh);
		else if (!map5 && rikki != null && rikki.following)
		{
			let p = players[consoleplayer].mo;
			// the keypad prompt (the work is done while E is held)
			let it = ThinkerIterator.Create("VrkP5Keypad");
			VrkP5Keypad k;
			while (p != null && (k = VrkP5Keypad(it.Next())) != null)
				if (!k.done && p.Distance2D(k) < 130) { DrawPrompt(vh, StringTable.Localize("$P5_PROMPT_HACK"), sw, sh); break; }
		}
		DrawBeamPip(sw, sh);
	}

	ui void DrawObjective(VrkHandler vh, int sw, int sh)
	{
		String obj = ObjectiveText();
		if (obj.Length() == 0 || automapactive) return;
		double u = sh / 400.0, ts = max(1.0, sh / 360.0);
		Font f = NewSmallFont;
		BrokenLines bl = f.BreakLines(obj, int(sw * 0.36 / ts));
		double tw = 0;
		for (int i = 0; i < bl.Count(); i++) tw = max(tw, f.StringWidth(bl.StringAt(i)) * ts);
		double lh = (f.GetHeight() + 1) * ts, pad = 9 * u;
		double x = 8 * u, y = 26 * u, w = tw + 2 * pad, h = bl.Count() * lh + 2 * pad;
		vh.Panel("VBUBPL", x, y, w, h, 7 * u, 0.95);
		for (int i = 0; i < bl.Count(); i++)
			Screen.DrawText(f, Font.CR_GOLD, x + pad, y + pad + i * lh, bl.StringAt(i), DTA_ScaleX, ts, DTA_ScaleY, ts);
		// the Letter: the pieces found (MAP06)
		if (!map5 && stage >= ST_LOBBY)
		{
			String l = String.Format(StringTable.Localize("$P5_LETTER_COUNT"), EvidenceCount());
			Screen.DrawText(f, Font.CR_CREAM, x + pad, y + h + 4 * u, l, DTA_ScaleX, ts, DTA_ScaleY, ts);
		}
	}

	// T6: a line of words in the middle of the screen (a boss's tell, or when he can be hit)
	ui void DrawCentre(VrkHandler vh, String t, int sw, int sh, double yf, Color c)
	{
		Font f = vh.SpeechFont(sh);
		int sc = vh.SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		double w = f.StringWidth(t) * sc + fh * 1.2, h = floor(fh * 1.3);
		double x = floor((sw - w) / 2), y = floor(sh * yf);
		vh.FlatBox(x, y, w, h, true, 0.75);
		vh.SpeechText(f, x + fh * 0.6, y + (h - fh) / 2, t, c, 1.0, sc);
	}

	ui void DrawPrompt(VrkHandler vh, String t, int sw, int sh)
	{
		if (automapactive) return;
		Font f = vh.SpeechFont(sh);
		int sc = vh.SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		double w = f.StringWidth(t) * sc + fh * 1.2, h = floor(fh * 1.3);
		double x = floor((sw - w) / 2), y = floor(sh * 0.56);
		vh.FlatBox(x, y, w, h, true, 0.9);
		vh.SpeechText(f, x + fh * 0.6, y + (h - fh) / 2, t, Color(255, 0xF2, 0xC8, 0x5A), 1.0, sc);
	}

	// Rikki's laptop: a small laptop frame with the bar (drawn by the game, as the design asks)
	ui void DrawLaptop(VrkHandler vh, int sw, int sh)
	{
		let k = hacking;
		double u = sh / 400.0;
		double w = 150 * u, h = 64 * u, x = (sw - w) / 2, y = sh * 0.40;
		// dev23: Rikki's laptop as drawn (UI_HACK frame, as On Air uses it): its screen lies over the old box
		double lw = w / 0.84, lh = lw / VrkUiPic.Aspect("UIHACKF");
		if (VrkUiPic.Draw("UIHACKF", x - lw * 0.08, y - lh * 0.1, lw, lh, 0.97)) Screen.Dim(0x0C1420, 0.85, int(x), int(y), int(w), int(h));
		else
		{
		Screen.Dim(0x2A2A30, 0.95, int(x - 6 * u), int(y - 6 * u), int(w + 12 * u), int(h + 12 * u));
		Screen.Dim(0x0C1420, 1.0, int(x), int(y), int(w), int(h));
		Screen.Dim(0x2A2A30, 0.95, int(x - 14 * u), int(y + h + 6 * u), int(w + 28 * u), int(6 * u));
		}
		double f = k.StageTics() > 0 ? double(k.progress) / k.StageTics() : 0;
		Screen.Dim(0x203040, 1.0, int(x + 10 * u), int(y + 34 * u), int(w - 20 * u), int(12 * u));
		Screen.Dim(jostled ? 0xC04030 : 0x40D070, 1.0, int(x + 10 * u), int(y + 34 * u), int((w - 20 * u) * f), int(12 * u));
		Font fn = NewSmallFont;
		double ts = max(1.0, sh / 400.0);
		String t = String.Format(StringTable.Localize(jostled ? "$P5_HACK_STOPPED" : "$P5_HACK_WORKING"), k.stagesDone + 1, k.Stages());
		Screen.DrawText(fn, jostled ? Font.CR_RED : Font.CR_GREEN, x + 10 * u, y + 10 * u, t, DTA_ScaleX, ts, DTA_ScaleY, ts);
		String hold = StringTable.Localize("$P5_HACK_HOLD");
		Screen.DrawText(fn, Font.CR_GOLD, (sw - fn.StringWidth(hold) * ts) / 2, y + h + 16 * u, hold, DTA_ScaleX, ts, DTA_ScaleY, ts);
	}

	// The Correction: a ripple across the whole screen
	ui void DrawRipple(int sw, int sh)
	{
		double t = (130 - rippleTics) / 130.0;
		double a = sin(t * 180);
		for (int i = 0; i < 40; i++)
		{
			double y = sh * i / 40.0;
			double off = sin(i * 25 + level.maptime * 18) * sw * 0.02 * a;
			Screen.Dim(i % 2 ? 0xB8DCFF : 0xFFFFFF, 0.12 * a, int(off), int(y), sw, int(sh / 40.0) + 1);
		}
		int fr = clamp(int(t * 4), 0, 3) + 1;
		TextureID tex = TexMan.CheckForTexture("P5COR" .. fr, TexMan.Type_Any);
		if (tex.IsValid())
		{
			double s = sh * (0.3 + t * 1.8);
			Screen.DrawTexture(tex, false, (sw - s) / 2, (sh - s) / 2, DTA_DestWidthF, s, DTA_DestHeightF, s, DTA_Alpha, a * 0.85,
				DTA_LegacyRenderStyle, STYLE_Add);
		}
	}

	// a small pale-blue pip over the status bar: the beam is ready (full) or recharging
	ui void DrawBeamPip(int sw, int sh)
	{
		let p = players[consoleplayer].mo;
		if (p == null || automapactive) return;
		let st = VrkP5Staff(p.FindInventory("VrkP5Staff"));
		if (st == null || p.player == null || p.player.ReadyWeapon != st) return;
		double u = sh / 400.0;
		double w = 60 * u, h = 5 * u, x = sw - w - 12 * u, y = sh * 0.80 - 40 * u;
		double f = 1.0 - clamp(st.cooldown / 42.0, 0, 1);
		// dev23: the drawn lens (UI_BEAMPIP: dark while it recharges, glowing when ready), the fill under it
		double ps = 24 * u;
		if (VrkUiPic.Draw(f >= 1 ? "UIBPIP1" : "UIBPIP0", sw - ps - 12 * u, y - ps * 0.5, ps, ps))
		{
			if (f < 1) Screen.Dim(0x506080, 1.0, int(sw - ps - 12 * u), int(y + ps * 0.55), int(ps * f), int(2 * u));
			return;
		}
		Screen.Dim(0x101828, 0.8, int(x - u), int(y - u), int(w + 2 * u), int(h + 2 * u));
		Screen.Dim(f >= 1 ? 0xB8DCFF : 0x506080, 1.0, int(x), int(y), int(w * f), int(h));
	}

	// =====================================================================================================
	// test harness (+set p5_scene N after +wait 20; +set p5_pick N picks a choice; +set vrk_autoadv 20 moves lines on)
	// =====================================================================================================
	void HarnessPoll()
	{
		let cv = CVar.FindCVar("p5_scene");
		int n = cv != null ? cv.GetInt() : 0;
		if (n > 0 && n != testScene)
		{
			testScene = n; testT = 0;
			RunTest(n);
		}
	}

	void Hold(int tics) { testHeld = tics; }

	void Fire(Class<Weapon> wc, StateLabel st = "Fire")
	{
		let vh = VrkHandler.Get();
		if (vh != null) vh.FirePlayerWeapon(wc, st);
	}

	void Face(Actor a)
	{
		let p = Hero();
		if (p == null || a == null) return;
		p.angle = p.AngleTo(a);
		p.pitch = 0;
	}

	void RunTest(int n)
	{
		let p = Hero();
		let vh = VrkHandler.Get();
		if (vh != null && vh.scActive) vh.SkipScene();
		myScene = 'none';
		Log(String.Format("test scene %d on %s", n, level.MapName));
		started = true;
		switch (n)
		{
		// ---- MAP06
		case 20: started = false; break;
		case 21: stage = ST_STREET; Put(200, 1088, 180); break;                              // the bar window
		case 22: stage = ST_STREET; Put(260, 2360, 90); break;                               // Lexie and Rikki (E)
		case 23: met = true; stage = ST_LOBBY; thinkDone = (vh != null && CVar.FindCVar("p5_step").GetInt() == 1); Put(420, 2800, 90); StartFollowing(); break;
		case 24: met = true; StartFollowing(); UseLift(1); break;                            // floor 1
		case 25: met = true; evidence = 1; thinkDone = true; StartFollowing(); UseLift(2); break;   // floor 2: a fact-checker
		case 26: met = true; evidence = 3; thinkDone = true; StartFollowing(); UseLift(3); break;   // floor 3: the Broadcast
		case 27: met = true; evidence = 7; thinkDone = true; StartFollowing(); UseLift(4); break;   // the Editor
		case 28: met = true; evidence = 7; StartFollowing(); stage = ST_ROOF; Door_Open(TAG_ROOFDOOR, 64);
			{ Actor s = FindSpot(SP_ROOF); if (s) Put(s.pos.x, s.pos.y - 60, 90); } break;   // the roof
		case 29: met = true; evidence = 7; thinkDone = true; StartFollowing(); UseLift(4); break;   // the Editor, beamed by the harness
		case 31: stage = ST_STREET; met = true; StartFollowing(); Put(540, 1408, 0); break;    // Sushi Wednesday, then the tip
		case 32: met = true; thinkDone = true; stage = ST_LOBBY; ClearClass("VrkP5Security"); Put(420, 2800, 90); StartFollowing(); break;   // the turnstile, nobody about
		// T6 (dev29): with +set t6_auto 1 (and dp_bot 1) the route walks him through; 40 the whole level from the street
		case 40: Begin(); break;
		case 41: met = true; StartFollowing(); UseLift(1); break;                                         // floor 1: newsroom, Chief Sub
		case 42: met = true; evidence = 1; thinkDone = true; StartFollowing(); UseLift(2); break;           // floor 2: Accounts, Comptroller
		case 43: met = true; evidence = 3; thinkDone = true; StartFollowing(); UseLift(3); break;           // floor 3: the archive
		case 44: met = true; evidence = 7; thinkDone = true; StartFollowing(); UseLift(4); break;           // the Editor
		case 45: met = true; thinkDone = true; stage = ST_LOBBY; Put(320, 2640, 90); StartFollowing(); if (t6 != null) t6.Lobby(); break;   // the lobby
		}
		if (testScene != 20 && vh != null) vh.SaveCheckpoint();
	}

	void TestTick(PlayerPawn p)
	{
		testT++;
		int t = testT;
		let vh = VrkHandler.Get();
		switch (testScene)
		{
		case 21:
			if (t == 300) Log(String.Format("bar line said %d", barDone));
			break;
		case 22:
			if (t == 20) { Face(lexie); if (lexie) UseOn(lexie, USE_TALK); }
			break;
		case 23:
			if (t > 10 && t < 2000 && (t % 8) == 0) { let k = KeypadNear(p); if (k) Face(k); Hold(10); }
			if (t == 400) Log(String.Format("turnstile after 400 tics: hacking %d", hacking != null));
			break;
		case 25:
			if (t == 40) { Actor fc = FindClass("VrkP5FactChecker"); if (fc) { Put(fc.pos.x, fc.pos.y - 300, 90); Face(fc); fc.bDormant = true; } }
			if (t == 50) Fire("VrkP5Staff");
			if (t == 110) { Actor fc = FindClass("VrkP5FactChecker"); Log(String.Format("cynic test: fact-checker health %d after the beam", fc ? fc.health : -1));
				if (fc) { Put(fc.pos.x, fc.pos.y - 90, 90); Face(fc); FindUseTarget(p); if (useTarget) UseOn(useTarget, useKind); } }
			if (t == 160) { Actor fc = FindClass("VrkP5FactChecker"); if (fc) { Face(fc); Fire("VrkP5Staff"); } }
			if (t == 220) { Actor fc = FindClass("VrkP5FactChecker"); Log(String.Format("cynic test: after showing, health %d", fc ? fc.health : -1)); }
			break;
		case 26:
			if (t == 40) { if (lexie) { Put(lexie.pos.x - 80, lexie.pos.y, 0); Face(lexie); FindUseTarget(p); if (useTarget) UseOn(useTarget, useKind); } }
			break;
		case 29:
			if (editor != null && editor.active && editor.Exposed() && (t % 20) == 0 && !(vh && vh.scActive))
			{
				Face(editor); p.pitch = 0;
				let st = VrkP5Staff(p.FindInventory("VrkP5Staff"));
				if (st) st.cooldown = 0;
				Fire("VrkP5Staff");
			}
			if ((t % 350) == 0) Log(String.Format("editor test: hits %d mode %d health %d", letterHits, editor ? editor.mode : -1, p.health));
			break;
		case 28:
			if (t == 260) { FindUseTarget(p); if (useTarget) UseOn(useTarget, useKind); else Log("roof: no think prompt"); }
			break;
		case 31:
			if (t == 20) { FindUseTarget(p); if (useTarget) UseOn(useTarget, useKind); else Log("sushi: no prompt"); }
			if (t == 400) Log(String.Format("sushi and tip done: health %d sushiDone %d tipMean %d", p.health, sushiDone, tipMean));
			break;
		case 40: case 41: case 42: case 43: case 44: case 45:
			T6RouteTick(p, t);
			break;
		case 32:
			if (t > 10 && t < 600 && (t % 8) == 0) { let k = KeypadNear(p); if (k) Face(k); Hold(10); }
			if (t == 400) { let k = VrkP5Keypad(FindClass("VrkP5Keypad")); Log(String.Format("turnstile: done %d", k ? k.done : -1)); }
			break;
		}
	}

	// T6: the route's own steps outside the tower's floors: the street (Lexie, then in), the roof (E at the masthead)
	void T6RouteTick(PlayerPawn p, int t)
	{
		let vh = VrkHandler.Get();
		if (vh == null || vh.SceneOpen() || mini != null) return;
		if (stage == ST_STREET && t > 60)
		{
			if (!met && lexie != null && (t % 70) == 0) { Put(lexie.pos.x, lexie.pos.y - 90, 90); Face(lexie); met = true; PlayScene('p5_meet'); }
			else if (met && !rackDone && (t % 70) == 35)
			{
				let rk = FindClass("VrkP5Rack");
				if (rk != null) { Put(rk.pos.x - 70, rk.pos.y, 0); Face(rk); UseOn(rk, USE_READ); }
				else rackDone = true;
			}
			else if (met && rackDone && (t % 70) == 35) Put(320, 2640, 90);
		}
		if (stage == ST_ROOF && (t % 70) == 0)
		{
			Actor s = FindSpot(SP_ROOF);
			if (s != null && !unbanDone) Put(s.pos.x, s.pos.y - 60, 90);
			else if (unbanDone) { FindUseTarget(p); if (useKind == USE_THINK) UseOn(useTarget, useKind); else Log("route: roof, no think prompt"); }
		}
	}

	void ClearClass(Class<Actor> cls)
	{
		let it = ThinkerIterator.Create(cls);
		Array<Actor> gone; Actor a;
		while ((a = Actor(it.Next())) != null) gone.Push(a);
		for (int i = 0; i < gone.Size(); i++) { gone[i].ClearCounters(); gone[i].Destroy(); }
	}

	Actor SpawnNearP(Class<Actor> cls, double dist)
	{
		let p = Hero();
		let a = Actor.Spawn(cls, p.pos + (cos(p.angle) * dist, sin(p.angle) * dist, 0));
		if (a != null) a.SetZ(a.floorz);
		return a;
	}

	int CountNear(Class<Actor> cls, double r)
	{
		let p = Hero();
		int n = 0;
		let it = ThinkerIterator.Create(cls);
		Actor a;
		while ((a = Actor(it.Next())) != null) if (p.Distance2D(a) < r) n++;
		return n;
	}
}
