// T6 (dev29): Toronto's crowd-and-boss pass (MAP06), floor by floor. Held by VrkP5Handler (field t6), which calls it
// at the places marked // T6 in p5_handler.zs; the story, the scenes, Lexie and Rikki, the pieces of the Letter, the
// keypads and the lifts stay the handler's.
//   Lobby       tower security comes down to meet him (14); then Rikki's turnstiles, the glass lift.
//   Floor 1     the newsroom (26), then the Chief Sub-Editor; the memo; Rikki's door; the lift.
//   Floor 2     Accounts (24; the shotgun lies by the lift), then the Comptroller; the expenses claim; door; lift.
//   Floor 3     the archive (36; Lexie's Broadcast sends the interns home); his old column; door; lift.
//   The top     the Editor in three phases, each ended by a line of the Letter (the beam); then the roof.
// Every arena is VrkB7Arena (a checkpoint, the shared watchdog, the mercy rule); every boss has a checkpoint and the boss
// watchdog (out of the room 5 s: back; 20 s with no hit: brought to him; the third time, or knocked out three times at
// the same boss or phase: passed). Every step with no fight says plainly what to do and where, shows the hint arrow
// after 10 s, says it again at 60 s and does it for him at 120 s. Prints T6DBG lines; t6_auto 1 walks the bot through.
// No loop here can run on: every search is one iterator or a fixed count.

class VrkT6Tower play
{
	const S_NONE = 0;
	const S_FIGHT = 1;
	const S_BOSS = 2;
	const S_FIND = 3;
	const S_DOOR = 4;
	const S_LIFT = 5;
	const S_ED = 6;
	const S_EDDONE = 7;

	VrkP5Handler h;
	int floor, step, stepTics;
	VrkB7Arena arena;
	String arenaObj;
	VrkT6Boss boss;
	Vector3 bossHome;
	Vector2 roomLo, roomHi;
	bool addsCalled;
	VrkHorde adds;
	int cpDeaths, deaths;
	int bwAway, bwQuiet, bwQuietFires, bwLastSum;
	// the Editor
	int edPhase;
	bool edBeam;
	int beamTries, beamWait;
	// on screen
	VrkB9HintArrow arrow;
	Actor arrowFor;
	bool cynicTold;
	// the test route (t6_auto 1)
	int botIdle, routeT;
	bool broadcastTried;

	static VrkT6Tower Make(VrkP5Handler h)
	{
		let t = new("VrkT6Tower");
		t.h = h;
		return t;
	}

	static VrkT6Tower Get()
	{
		let h = VrkP5Handler.Get();
		return h != null ? h.t6 : null;
	}

	static void Log(String s) { Console.PrintfEx(PRINT_NONOTIFY, "T6DBG %s", s); }

	PlayerPawn Hero() { return players[0].mo; }

	static clearscope double FloorX(int n) { return n >= 4 ? 6200 : 2000 + 1400 * (n - 1); }

	void SetStep(int s)
	{
		step = s;
		stepTics = 0;
		if (arrow != null) { arrow.Destroy(); arrow = null; }
		arrowFor = null;
		Log(String.Format("floor %d step %d", floor, s));
	}

	void Checkpoint()
	{
		let vh = VrkHandler.Get();
		if (vh != null) { vh.SaveCheckpoint(); vh.checkpointNote = 70; }
		cpDeaths = 0;
	}

	bool Say(String key, Actor who, bool important = true)
	{
		let vh = VrkHandler.Get();
		return vh != null && vh.Bark(key, important, who);
	}

	// =====================================================================================================
	// the floors
	// =====================================================================================================
	void EndFights()
	{
		if (arena != null) { arena.EndArena(); arena = null; }
		if (adds != null) { adds.StopAll(); adds = null; }
		if (boss != null && boss.health > 0) { boss.ClearCounters(); boss.Destroy(); }
		boss = null;
		VrkHudHandler.BossBar(null, "");
	}

	void NewArena(String name, String obj, int cap)
	{
		if (arena != null) arena.EndArena();
		arena = VrkB7Arena.Make(name, roomLo, roomHi, cap);
		arenaObj = obj;
		Log(String.Format("arena %s", name));
	}

	// the lobby: as he comes in from the street
	void Lobby()
	{
		EndFights();
		floor = 0;
		roomLo = (0, 2576); roomHi = (640, 2896);
		SetStep(S_FIGHT);
		NewArena("the lobby", "$T6_OBJ_LOBBY", 8);
		arena.Add("VrkT6Security", 4).Add("VrkFoeTowerSec", 3).Add("VrkT6Intern", 4).Add("VrkT6Security", 3);
		arena.Spot((60, 2860)).Spot((580, 2860)).Spot((320, 2870)).Spot((60, 2720)).Spot((580, 2720));
		arena.gap = 50;
		arena.Begin();
	}

	// the lift has brought him to floor n (1..3), or the top (4)
	void OnFloor(int n)
	{
		EndFights();
		floor = n;
		double ox = FloorX(n);
		if (n >= 4) { roomLo = (6200, 0); roomHi = (7224, 992); SetStep(S_NONE); return; }   // the Editor starts after his scene
		roomLo = (ox, 0); roomHi = (ox + 1024, 864);         // the lift he came in by is part of the room
		SetStep(S_FIGHT);
		if (n == 1)
		{
			NewArena("the newsroom", "$T6_OBJ_F1", 10);
			arena.Add("VrkT6Intern", 8).Add("VrkT6SubEditor", 6).Add("VrkT6Writer", 6).Add("VrkFoeTowerSec", 3).Add("VrkT6SubEditor", 3);
			arena.Spot((ox + 60, 820)).Spot((ox + 964, 820)).Spot((ox + 60, 420)).Spot((ox + 964, 420)).Spot((ox + 512, 800)).Spot((ox + 260, 820)).Spot((ox + 764, 820));
			let vh = VrkHandler.Get();
			if (vh != null) vh.Narrate("B7_FLOOR");
		}
		else if (n == 2)
		{
			NewArena("Accounts", "$T6_OBJ_F2", 12);
			arena.Add("VrkT6FactChecker", 6).Add("VrkT6Writer", 6).Add("VrkT6Security", 5).Add("VrkFoeTowerSec", 3).Add("VrkT6FactChecker", 4);
			arena.Spot((ox + 60, 820)).Spot((ox + 964, 820)).Spot((ox + 60, 430)).Spot((ox + 964, 430)).Spot((ox + 512, 820)).Spot((ox + 512, 430));
			// the second of Toronto's two weapons: a shotgun on the security desk by the lift (the SMG is tower security's)
			let it = ThinkerIterator.Create("VrkShotgun");
			Inventory w; int k = 0; bool lying = false;
			while (k < 32 && (w = Inventory(it.Next())) != null) { k++; if (w.Owner == null) lying = true; }
			let p = Hero();
			if (!lying && p != null && p.FindInventory("VrkShotgun") == null)
			{
				let sg = Actor.Spawn("VrkShotgun", (ox + 640, 150, p.pos.z));
				if (sg != null) { sg.SetZ(sg.floorz); Log("the shotgun lies by the lift on floor 2"); }
			}
		}
		else
		{
			NewArena("the archive", "$T6_OBJ_F3", 14);
			arena.Add("VrkT6Intern", 8).Add("VrkT6FactChecker", 6).Add("VrkT6Intern", 6).Add("VrkT6SubEditor", 6).Add("VrkFoeTowerSec", 4).Add("VrkT6Security", 6);
			arena.Spot((ox + 60, 840)).Spot((ox + 964, 840)).Spot((ox + 60, 560)).Spot((ox + 964, 560)).Spot((ox + 512, 840)).Spot((ox + 900, 320)).Spot((ox + 120, 320));
			arena.gap = 50;
		}
		arena.Begin();
		broadcastTried = false;
	}

	void FightDone()
	{
		arena = null;
		if (floor == 1 || floor == 2) { StartBoss(floor); return; }
		ToFind();
	}

	void ToFind()
	{
		if (floor == 0) { SetStep(S_DOOR); return; }
		SetStep(h.HasPiece(floor) ? S_DOOR : S_FIND);
	}

	// =====================================================================================================
	// the two mid-bosses
	// =====================================================================================================
	void StartBoss(int n)
	{
		double ox = FloorX(n);
		bossHome = (ox + 512, 760, Hero() != null ? Hero().pos.z : 0);
		if (n == 1) boss = VrkT6Boss(Actor.Spawn("VrkT6ChiefSub", bossHome));
		else boss = VrkT6Boss(Actor.Spawn("VrkT6Comptroller", bossHome));
		if (boss == null) { ToFind(); return; }
		boss.SetZ(boss.floorz);
		bossHome.z = boss.pos.z;
		boss.angle = 270;
		boss.target = Hero();
		boss.SetStateLabel("See");
		Actor.Spawn("VrkSpawnFlash", boss.pos);
		addsCalled = false;
		// food for the fight: a burrito in each near corner of the room
		double fz = boss.pos.z;
		Actor.Spawn("VrkBurrito", (ox + 80, 160, fz));
		Actor.Spawn("VrkBurrito", (ox + 944, 160, fz));
		SetStep(S_BOSS);
		Checkpoint();
		BossWatchReset();
		VrkHudHandler.BossBar(boss, boss.nameKey);
		Say(n == 1 ? "$T6_CS_HELLO" : "$T6_CM_HELLO", boss);
		Log(String.Format("boss %s (health %d)", boss.GetClassName(), boss.health));
	}

	void BossTick(PlayerPawn p)
	{
		if (boss == null || boss.health <= 0)
		{
			if (boss != null && VrkEnemySupply.Keep()) { let f = Actor.Spawn("VrkBurritoGiant", boss.pos + (0, 0, 16)); if (f != null) f.vel.z = 4; }   // what he dropped
			Log(String.Format("boss down on floor %d", floor));
			boss = null;
			Checkpoint();
			ToFind();
			return;
		}
		if (!addsCalled && boss.health < boss.SpawnHealth() / 2) CallAdds();
		if (BossWatch(p, boss, true))
		{
			VrkWatch.Say(String.Format("%s: beaten by the watchdog", boss.GetClassName()));
			boss.DamageMobj(null, null, boss.health + 10, 'Massacre', DMG_FORCED);
		}
	}

	// help at half health: interns for the Chief Sub-Editor, security for the Comptroller
	void CallAdds()
	{
		addsCalled = true;
		if (adds != null) adds.StopAll();
		adds = VrkHorde.Start(floor == 1 ? "the Chief Sub's interns" : "the Comptroller's security", roomLo, roomHi, 5);
		if (floor == 1) { adds.Add("VrkT6Intern", 4); Say("$T6_CS_INTERNS", boss); }
		else { adds.Add("VrkT6Security", 4); Say("$T6_CM_GUARDS", boss); }
		double ox = FloorX(floor);
		adds.Spot((ox + 60, 820)).Spot((ox + 964, 820)).Spot((ox + 60, 430)).Spot((ox + 964, 430));
	}

	// =====================================================================================================
	// the Editor: three phases, a line of the Letter after each
	// =====================================================================================================
	static clearscope int PhaseHP(int ph) { return ph <= 1 ? 800 : (ph == 2 ? 1000 : 1000); }

	void EditorStart()
	{
		let ed = h.editor;
		if (ed == null) return;
		if (edPhase <= 0) edPhase = 1;
		floor = 4;
		roomLo = (6200, 0); roomHi = (7224, 992);
		StartPhase();
	}

	void StartPhase()
	{
		let ed = h.editor;
		if (ed == null) return;
		SetStep(S_ED);
		edBeam = false;
		int hp = PhaseHP(edPhase);
		if (cpDeaths >= 2) hp = int(hp * max(0.4, 1.0 - 0.2 * (cpDeaths / 2)));
		ed.StartPhase(edPhase, hp);
		VrkHudHandler.BossBar(ed, PhaseName());
		if (adds != null) { adds.StopAll(); adds = null; }
		if (edPhase == 2)
		{
			adds = VrkHorde.Start("the letters page", roomLo, roomHi, 6);
			adds.Add("VrkT6Writer", 5).Add("VrkT6Intern", 5);
		}
		else if (edPhase == 3)
		{
			adds = VrkHorde.Start("the Editor's security", roomLo, roomHi, 4);
			adds.Add("VrkT6Security", 3).Add("VrkFoeTowerSec", 2);
			Say("$T6_ED_SECURITY", ed);
		}
		if (adds != null) { adds.Spot((6260, 160)).Spot((7164, 160)).Spot((6260, 940)).Spot((7164, 940)); adds.gap = 120; }
		BossWatchReset();
		Log(String.Format("the Editor: phase %d (%d)", edPhase, hp));
	}

	clearscope String PhaseName() const
	{
		return edPhase <= 1 ? "$T6_BOSS_ED1" : (edPhase == 2 ? "$T6_BOSS_ED2" : "$T6_BOSS_ED3");
	}

	// his phase number is down: he reels, and the Letter is read at him (the beam)
	void EditorPhaseBeaten()
	{
		let ed = h.editor;
		if (ed == null || edBeam) return;
		ed.php = 0;
		ed.Reel();
		edBeam = true;
		beamTries = 0;
		beamWait = 0;
		ClearMarks();
		Log(String.Format("the Editor: phase %d beaten: the Letter", edPhase));
	}

	// a beam came back below fair: it is offered again; the third try always lands (A1)
	void BeamMissed() { edBeam = true; beamWait = 0; }

	// the line has been read (the scene p5_letterN has closed)
	void AfterLetter(int n)
	{
		Log(String.Format("after the Letter's line %d", n));
		if (n >= 3)
		{
			h.letterHits = 4;
			h.PlayScene('p5_letter4');
			return;
		}
		edPhase = n + 1;
		cpDeaths = 0;
		let vh = VrkHandler.Get();
		if (vh != null) { vh.SaveCheckpoint(); vh.checkpointNote = 70; }
		StartPhase();
	}

	void EditorDown()
	{
		if (adds != null) { adds.StopAll(); adds = null; }
		VrkHudHandler.BossBar(null, "");
		ClearMarks();
		SetStep(S_EDDONE);
	}

	void EditorTick(PlayerPawn p)
	{
		let ed = h.editor;
		if (ed == null || ed.bDestroyed)
		{
			// never stuck: he has gone (this should not happen); a new one at his desk takes the phase on
			VrkWatch.Say(String.Format("the Editor is gone in phase %d: a new one at his desk", edPhase));
			ed = VrkP5Editor(Actor.Spawn("VrkP5Editor", (6712, 700, p.pos.z)));
			if (ed == null) { EditorPhaseBeaten(); return; }
			ed.SetZ(ed.floorz);
			h.editor = ed;
			StartPhase();
			return;
		}
		if (ed.mode != 3 && ed.mode != 4) VrkHudHandler.BossBarFrac(ed.php / double(max(1, ed.phpMax)), PhaseName());
		if (stepTics % 350 == 0) Log(String.Format("the Editor: phase %d php %d mode %d sprite %s frame %d at %d,%d,%d (%d from him, sight %d, shootable %d friendly %d), his health %d",
			edPhase, ed.php, ed.mode, ed.sprite == ed.GetSpriteIndex("T6ED") ? "T6ED" : "P5ED", ed.frame, int(ed.pos.x), int(ed.pos.y), int(ed.pos.z), int(ed.Distance2D(p)), p.CheckSight(ed), ed.bShootable, ed.bFriendly, p.health));
		if (stepTics % 350 == 0) Log(String.Format("the Editor drawn? invisible %d alpha %.2f style %d scale %.2f flags dormant %d at %d,%d facing %d", ed.bInvisible, ed.alpha, ed.GetRenderStyle(), ed.scale.x, ed.bDormant, int(p.pos.x), int(p.pos.y), int(p.angle)));
		if (edBeam)
		{
			beamWait++;
			if (beamWait == 35)
			{
				beamTries++;
				edBeam = false;
				Log(String.Format("the beam, try %d", beamTries));
				h.EditorBeamT6(beamTries >= 3);
			}
			return;
		}
		if (ed.mode == 3 || ed.mode == 4) return;
		if (BossWatch(p, ed, false))
		{
			VrkWatch.Say(String.Format("the Editor, phase %d: passed by the watchdog", edPhase));
			EditorPhaseBeaten();
		}
	}

	void ClearMarks()
	{
		let it = ThinkerIterator.Create("VrkT6Mark");
		Array<Actor> gone; Actor a;
		while ((a = Actor(it.Next())) != null) gone.Push(a);
		for (int i = 0; i < gone.Size(); i++) gone[i].Destroy();
	}

	// =====================================================================================================
	// every tic (the handler calls it when no scene is up)
	// =====================================================================================================
	void Tick(PlayerPawn p)
	{
		stepTics++;
		switch (step)
		{
		case S_FIGHT: if (arena == null || arena.Done()) FightDone(); break;
		case S_BOSS: BossTick(p); break;
		case S_FIND: if (h.HasPiece(floor)) { Checkpoint(); SetStep(S_DOOR); } break;
		case S_DOOR: { let k = KeypadOf(floor); if (k == null || k.done) SetStep(S_LIFT); } break;
		case S_ED: EditorTick(p); break;
		}
		StepWatch(p);
		ArrowTick(p);
		if (CVar.FindCVar("t6_auto") != null && CVar.FindCVar("t6_auto").GetInt() > 0) Route(p);
	}

	// the knock-out is over and he is back at the checkpoint
	void OnRevive()
	{
		deaths++;
		cpDeaths++;
		ClearMarks();
		Log(String.Format("revived (deaths %d, here %d) floor %d step %d", deaths, cpDeaths, floor, step));
		if (step == S_BOSS && boss != null && boss.health > 0)
		{
			if (adds != null) { adds.StopAll(); adds = null; }
			addsCalled = false;
			if (cpDeaths >= 3)
			{
				VrkWatch.Say(String.Format("%s: knocked out three times here: passed", boss.GetClassName()));
				boss.DamageMobj(null, null, boss.health + 10, 'Massacre', DMG_FORCED);
				return;
			}
			boss.ResetFor(cpDeaths, bossHome);
			VrkHudHandler.BossBar(boss, boss.nameKey);
			BossWatchReset();
		}
		else if (step == S_ED && h.editor != null && !edBeam)
		{
			if (cpDeaths >= 3)
			{
				VrkWatch.Say(String.Format("the Editor, phase %d: knocked out three times here: passed", edPhase));
				EditorPhaseBeaten();
				return;
			}
			StartPhase();
		}
	}

	// =====================================================================================================
	// the boss watchdog (A1): out of the room 5 s: back; 20 s with no hit given or taken: brought to him (and a hint);
	// the third quiet spell: beaten
	// =====================================================================================================
	void BossWatchReset() { bwAway = 0; bwQuiet = 0; bwQuietFires = 0; bwLastSum = -1; }

	bool BossWatch(PlayerPawn p, Actor b, bool canMove)
	{
		if (b == null || p == null) return false;
		let vh = VrkHandler.Get();
		if ((vh != null && (vh.SceneOpen() || vh.koKind != 0)) || level.isFrozen()) return false;   // a scene, a knock-out, the weapon ring
		int sum = p.health + b.health;
		let ed = VrkP5Editor(b);
		if (ed != null) sum = p.health + ed.php;
		if (sum != bwLastSum) { if (bwLastSum >= 0 && bwQuiet > 35) bwQuietFires = 0; bwLastSum = sum; bwQuiet = 0; }
		else bwQuiet++;
		bool away = canMove && (!VrkWatch.InBox(b.pos.xy, roomLo, roomHi) || abs(b.pos.z - p.pos.z) > 128);
		bwAway = away ? bwAway + 1 : 0;
		if (bwAway >= 35 * 5)
		{
			bwAway = 0;
			if (VrkWatch.PlaceNear(b, p, roomLo, roomHi, 0)) { VrkWatch.Say(String.Format("%s left the room: brought back", b.GetClassName())); return false; }
			b.SetOrigin(bossHome, false);
			b.ClearInterpolation();
			VrkWatch.Say(String.Format("%s left the room: put back at its place", b.GetClassName()));
			return false;
		}
		if (bwQuiet >= 35 * 20)
		{
			bwQuiet = 0;
			bwQuietFires++;
			if (bwQuietFires >= 3) { VrkWatch.Say(String.Format("%s: 20 s with no hit a third time: beaten", b.GetClassName())); return true; }
			if (canMove && (b.Distance2D(p) > 500 || !b.CheckSight(p))) VrkWatch.PlaceNear(b, p, roomLo, roomHi, bwQuietFires);
			b.target = p;
			VrkWatch.Say(String.Format("%s: 20 s with no hit: brought to him", b.GetClassName()));
			String k = HintKey();
			if (k.Length() > 0) Say(k, null);
		}
		return false;
	}

	// a step with no fight and no progress: 60 s the hint again; 120 s it is done for him
	void StepWatch(PlayerPawn p)
	{
		if (step != S_FIND && step != S_DOOR && step != S_LIFT) return;
		if (stepTics == 35 * 60) { String k = HintKey(); if (k.Length() > 0) Say(k, null); VrkWatch.Say(String.Format("t6 floor %d step %d: 60 s: hint", floor, step)); }
		if (stepTics != 35 * 120) return;
		if (step == S_FIND)
		{
			let ev = PieceOf(floor);
			VrkWatch.Say(String.Format("t6 floor %d: 120 s: the piece of the Letter is put in his hands", floor));
			if (ev != null) { ev.SetOrigin(p.pos, false); ev.Touch(p); }
			if (!h.HasPiece(floor)) h.OnEvidence(floor - 1);
		}
		else if (step == S_DOOR)
		{
			let k = KeypadOf(floor);
			VrkWatch.Say(String.Format("t6 floor %d: 120 s: Rikki opens the door by herself", floor));
			if (k != null && !k.done) { k.done = true; k.frame = 1; h.OpenDoor(k.args[0]); }
		}
		else if (step == S_LIFT)
		{
			VrkWatch.Say(String.Format("t6 floor %d: 120 s: the lift takes him up", floor));
			h.UseLift(floor + 1);
		}
	}

	clearscope String HintKey() const
	{
		if (step == S_FIND) return floor == 1 ? "$T6_HINT_FIND1" : (floor == 2 ? "$T6_HINT_FIND2" : "$T6_HINT_FIND3");
		if (step == S_DOOR) return "$T6_HINT_DOOR";
		if (step == S_LIFT) return "$T6_HINT_LIFT";
		if (step == S_BOSS) return floor == 1 ? "$T6_HINT_CS" : "$T6_HINT_CM";
		if (step == S_ED) return edPhase <= 1 ? "$T6_HINT_ED1" : "$T6_HINT_ED2";
		return "";
	}

	// A2: the hint arrow, 10 s into a step with a thing to use or a place to go
	void ArrowTick(PlayerPawn p)
	{
		Actor want = null;
		if (stepTics >= 35 * 10)
		{
			if (step == S_FIND) want = PieceOf(floor);
			else if (step == S_DOOR) want = KeypadOf(floor);
			else if (step == S_LIFT) want = PanelOf(floor + 1);
		}
		if (want == arrowFor && (arrow != null || want == null)) return;
		if (arrow != null) { arrow.Destroy(); arrow = null; }
		arrowFor = want;
		if (want != null) arrow = VrkB9HintArrow.Over(want);
	}

	// =====================================================================================================
	// helpers and what the handler asks
	// =====================================================================================================
	VrkP5Keypad KeypadOf(int n)
	{
		let it = ThinkerIterator.Create("VrkP5Keypad");
		VrkP5Keypad k;
		while ((k = VrkP5Keypad(it.Next())) != null) if (k.args[3] == n) return k;
		return null;
	}

	Actor PanelOf(int dest)
	{
		let it = ThinkerIterator.Create("VrkP5LiftPanel");
		Actor a;
		while ((a = Actor(it.Next())) != null) if (a.args[0] == dest) return a;
		return null;
	}

	Inventory PieceOf(int n)
	{
		let it = ThinkerIterator.Create("VrkP5Evidence");
		Inventory a;
		while ((a = Inventory(it.Next())) != null) if (a.Owner == null && a.args[0] == n - 1) return a;
		return null;
	}

	// Rikki may work only when the floor's fight is over
	clearscope bool KeypadAllowed() const { return step != S_FIGHT && step != S_BOSS; }

	clearscope bool HoldsThisFloorsPiece() const
	{
		return h != null && floor >= 1 && floor <= 3 && h.HasPiece(floor);
	}

	void CynicBeam(Actor fc)
	{
		if (!cynicTold) { cynicTold = true; let vh = VrkHandler.Get(); if (vh != null) vh.Narrate("P5_N_CYNIC"); Say("$T6_N_CYNIC", null); }
		Say("$P5_FACT_1", fc, false);
	}

	// Lexie's Broadcast: every intern goes home (and the arena counts them off)
	int Broadcast()
	{
		let it = ThinkerIterator.Create("VrkT6Intern");
		Array<VrkT6Intern> all;
		VrkT6Intern c;
		while ((c = VrkT6Intern(it.Next())) != null) if (c.health > 0 && !c.goingHome) all.Push(c);
		for (int i = 0; i < all.Size(); i++) all[i].GoHome();
		Log(String.Format("broadcast: %d interns went home", all.Size()));
		return all.Size();
	}

	VrkT6FactChecker FactCheckerNear(PlayerPawn p)
	{
		let it = BlockThingsIterator.Create(p, 160);
		VrkT6FactChecker best = null;
		double bd = 140;
		while (it.Next())
		{
			let f = VrkT6FactChecker(it.thing);
			if (f == null || f.health <= 0 || f.curious) continue;
			double d = p.Distance2D(f) - f.radius;
			if (d < bd && abs(Actor.DeltaAngle(p.angle, p.AngleTo(f))) < 45) { bd = d; best = f; }
		}
		return best;
	}

	// =====================================================================================================
	// the plaque and the words at the top
	// =====================================================================================================
	clearscope String ObjectiveText() const
	{
		switch (step)
		{
		case S_FIGHT: return String.Format(StringTable.Localize(arenaObj), arena != null ? arena.Left() : 0);
		case S_BOSS: return StringTable.Localize(floor == 1 ? "$T6_OBJ_CS" : "$T6_OBJ_CM");
		case S_FIND: return StringTable.Localize(floor == 1 ? "$T6_OBJ_FIND1" : (floor == 2 ? "$T6_OBJ_FIND2" : "$T6_OBJ_FIND3"));
		case S_DOOR: return StringTable.Localize(floor == 0 ? "$T6_OBJ_TURNSTILE" : "$T6_OBJ_DOOR");
		case S_LIFT: return StringTable.Localize(floor == 0 ? "$T6_OBJ_LIFT0" : (floor == 3 ? "$T6_OBJ_LIFTTOP" : "$T6_OBJ_LIFT"));
		case S_ED:
			if (edBeam || (h.editor != null && h.editor.mode == 3)) return StringTable.Localize("$T6_OBJ_EDBEAM");
			return StringTable.Localize(edPhase <= 1 ? "$T6_OBJ_ED1" : (edPhase == 2 ? "$T6_OBJ_ED2" : "$T6_OBJ_ED3"));
		}
		return "";
	}

	clearscope String WeakText() const
	{
		if (step == S_BOSS && boss != null && boss.health > 0)
		{
			if (boss.IsOpen()) return StringTable.Localize(floor == 1 ? "$T6_WEAK_CS" : "$T6_WEAK_CM");
			if (boss.tellKind == 2) return StringTable.Localize(floor == 1 ? "$T6_TELL_CS" : "$T6_TELL_CM");
		}
		if (step == S_ED && h.editor != null && !edBeam)
		{
			let ed = h.editor;
			int tk = ed.CurTell();
			if (tk == 3 || ed.mode == 7) return StringTable.Localize("$T6_TELL_SPIKE");
			if (tk == 2) return StringTable.Localize("$T6_TELL_STRIKE");
			if (tk == 1) return StringTable.Localize("$T6_TELL_FAN");
			if (edPhase <= 1 && ed.mode == 2) return StringTable.Localize("$T6_WEAK_ED");
		}
		return "";
	}

	// =====================================================================================================
	// the test route (t6_auto 1, with dp_bot 1 doing the fighting): walks him between the fights as a player would,
	// presses E where a player would, holds E at the keypads. The fights themselves are the bot's.
	// =====================================================================================================
	void Route(PlayerPawn p)
	{
		routeT++;
		if (p.player == null) return;
		if (step == S_FIND && (stepTics == 40 || stepTics == 70))
		{
			let ev = PieceOf(floor);
			if (ev != null && stepTics == 40) { h.Put(ev.pos.x, ev.pos.y - 40, 90); p.vel.xy = (0, 6); Log("route: to the piece of the Letter"); }
			else if (ev != null) { ev.Touch(p); Log("route: walked onto the piece of the Letter"); }      // the last step onto it
		}
		else if (step == S_DOOR && stepTics >= 40)
		{
			let k = KeypadOf(floor);
			if (k != null && !k.done)
			{
				if (stepTics == 40 || p.Distance2D(k) > 120) { h.Put(k.pos.x - 40, k.pos.y - 70, 60); }
				p.angle = p.AngleTo(k);
				h.Hold(10);
			}
		}
		else if (step == S_LIFT && stepTics == 40)
		{
			let l = PanelOf(floor + 1);
			if (l != null) { h.Put(l.pos.x, l.pos.y - 60, 90); Log("route: E at the lift"); h.UseLift(floor + 1); }
		}
		else if (step == S_ED && h.editor != null && h.editor.CanBeHurt())
		{
			let ed = h.editor;
			// the bot's look stops at the masthead in phase 1: the route aims at him while he is out, as a player would
			if (edPhase <= 1 && stepTics % 70 == 0) { Vector2 at = ed.pos.xy + (ed.pos.xy - (6712, 560)).Unit() * 200; h.Put(clamp(at.x, 6260, 7164), clamp(at.y, 160, 930), 0); }
			p.angle = p.AngleTo(ed);
			double dz = (ed.pos.z + ed.height * 0.6) - (p.pos.z + p.player.viewheight);
			p.pitch = clamp(-atan2(dz, max(1.0, p.Distance2D(ed))), -40, 40);
			if ((level.maptime % 14) < 12) p.player.cmd.buttons |= BT_ATTACK;
		}
		// the Broadcast, once the archive fight is going
		if (floor == 3 && step == S_FIGHT && !broadcastTried && stepTics > 35 * 12 && h.lexie != null && !h.broadcastUsed)
		{
			broadcastTried = true;
			h.Put(h.lexie.pos.x - 70, h.lexie.pos.y, 0);
			p.angle = p.AngleTo(h.lexie);
			h.RouteBroadcast();
			Log("route: Lexie's Broadcast");
		}
		// a fight with nobody in sight: to the middle of the room
		if (step == S_FIGHT || step == S_BOSS || step == S_ED)
		{
			bool seen = false;
			let it = BlockThingsIterator.Create(p, 1400);
			while (it.Next()) { if (VrkSpells.IsFoe(it.thing) && p.CheckSight(it.thing)) { seen = true; break; } }
			botIdle = seen ? 0 : botIdle + 1;
			if (botIdle >= 35 * 4)
			{
				botIdle = 0;
				Vector2 mid = (roomLo + roomHi) / 2;
				h.Put(mid.x, mid.y - 120, p.angle + 90);
				Log("route: nobody in sight, to the middle of the room");
			}
		}
	}
}
