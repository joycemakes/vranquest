// Part 6: Adviser to the Prime Minister. The quest of MAP07 (Parliament Hill) and MAP08 (the chamber), run by a map
// event handler (MAPINFO EventHandlers on those two maps only). VrkHandler (vrk_handler.zs) still plays every scene,
// speech box, narration caption, bark and knock-out; it calls in here through one-line hooks marked "P6:" (their
// names are unchanged from dev6, so the hooks stay as they are).
//
// dev13 rewrote the finale (DESIGN_FINALE.md): the desk is a web mini-game through the arcade bridge (Chris's rule
// of 2 December: no engine timing games), the scene plays on without it; the Hill is a war (the lawn, the rotunda, the hall before the Library doors, three of Rikki's doors held
// under fire); the chamber is the Whip, the Finance Critic, the House Leader and the Leader of the Opposition as the
// dark wizard in three stages. Arrival, the front desk, the mission, the bout (one round, fists only) and the roof
// stay. Test harness: p6_scene N with p6_auto 1 (see RunTest), p6_aim, p6_pick, p6_rate, p6_maxalive.

// One crowd fight: who comes, how many, from where, how many at once.
class VrkP6Arena play
{
	int id;
	String name;
	int total, maxAlive, wave, spawned, killed, group, alive, startTic, spawnWait;
	int pace;                   // trickle: one every pace x 6 tics
	Array<String> kinds;
	Array<Actor> spots;
	bool active, done, useWatch;
	VrkWatch watch;
	Vector2 lo, hi;

	clearscope int Left() const { return max(0, total - spawned) + alive; }
}

class VrkP6Handler : EventHandler
{
	// ---- stages: MAP07
	const S_HILL = 1;
	const S_LOBBY = 2;
	const S_OFFICE = 3;
	const S_TODESK = 4;
	const S_DESK = 5;
	const S_LAWN = 6;
	const S_TOROT = 7;
	const S_ROTUNDA = 8;
	const S_HALL = 9;
	const S_DOOR1 = 10;
	const S_TOLIB = 11;
	const S_LIBRARY = 12;
	const S_KEY2 = 13;
	const S_DOOR2 = 14;
	const S_KEY3 = 15;
	const S_DOOR3 = 16;
	const S_TOCHAMBER = 17;
	const S_CHASE = 18;
	// MAP08
	const S_QP = 20;
	const S_WHIP = 21;
	const S_CRITIC = 22;
	const S_HOUSE = 23;
	const S_BOSS1 = 24;
	const S_BOSS2 = 25;
	const S_BOSS3 = 26;
	const S_AFTER = 27;
	// MAP07 again
	const S_BOUT = 30;
	const S_ROOFGO = 31;
	const S_ROOF = 32;
	const S_ENDING = 33;
    const S_PMCARRY = 34;
    const S_PMTHROW = 35;
    const S_PMWIN = 36;

	// ---- doors (sector tags, tools/build_map_p6.py)
	const TAG_FRONT = 601;
	const TAG_OFFICE = 602;
	const TAG_ADVISER = 603;
	const TAG_WEST = 604;
	const TAG_DIV1 = 605;
	const TAG_DIV2 = 606;
	const TAG_DIV3 = 607;
	const TAG_STAIRS = 608;
	const TAG_ROOF = 609;
	const TAG_CHDOOR = 611;
	const TAG_LAWN1 = 612;
	const TAG_LAWN2 = 613;
	const TAG_ROTDOOR = 614;
	const TAG_DIV4 = 615;
	const TAG_CHAMBER = 620;

	// ---- screens drawn over everything (the level waits underneath)
	const SCR_NONE = 0;
	const SCR_CHOICE = 2;

	// ---- the desk: six papers (UI_PAPERSBIG cells: burrito, payrise, toothpicks, horns, buspass, beard)
	const D_SIGN = 0;
	const D_BEAM = 1;

	int stage;
	int tic;
	bool chamberMap;
	bool parliamentTuned;
	Name pending;
	VrkP6Rikki rikki;
	VrkP6Lexie lexie;
	VrkP6PM pm;
	VrkP6Wizard wiz;
	VrkP6Speaker speaker;
	VrkP6Bell bell;
	Actor receptionist;
	Actor desk;
	bool sleeve, pmIn;

	// ---- screens
	int scr;
	int chCur, chTics;

	// ---- the desk: the web mini-game running (VrkWebArcade), if any
	VrkWebArcade deskArc;

	// ---- arenas
	Array<VrkP6Arena> arenas;
	VrkP6Arena cur;             // the fight on now (or null)
	int arenaSeq;
	int logWait;

	// ---- Rikki's doors
	VrkP6Keypad hackPad;
	int hackProg, hackNeed, hackBarkWait, hackWorkBark;
	bool hackJostled;

	// ---- the chamber
	VrkP6Boss boss;              // the front bencher up now
	int bossDownTic;
	bool wizDownPending, clashPending;
	int clashTries;
	int chargeAt;                // stage three: when the next charge of the Correction comes
	bool unmade;
	int darkTics;

	// ---- the bout
	int boutHp;
	bool chaseCompleted;
    bool pmGuardsCalled, pmCarried, pmUseDown, pmOwnFreeze;
    int pmThrowTics, pmLandedAt;
    Array<VrkPMBoutGuard> pmGuards;

	// ---- effects
	int rippleTics, purityTics, flashTics, unmadeTics;
	bool lowSaid;

	// ---- checkpoint
	bool cpValid;
	int cpStage;
	Vector3 cpPos;
	double cpAngle;
	int deathsHere;

	// ---- test harness
	int testScene;
	int pickIdx;
	int autoWait;
	int lastStage;

	static clearscope VrkP6Handler Find()
	{
		return VrkP6Handler(EventHandler.Find("VrkP6Handler"));
	}

	// VrkHandler asks: is one of our full screens up (the player's keys are ours)?
	static clearscope bool Busy()
	{
		let h = Find();
		return h != null && (h.scr != SCR_NONE || h.deskArc != null);
	}

	static bool OnThisMap() { return Level.MapName ~== "MAP07" || Level.MapName ~== "MAP08"; }

	static clearscope Vector2 StillAnchor(String still, String who) { return VrkP6Scripts.StillAnchor(still, who); }

	PlayerPawn Hero() { return players[0].mo; }
	VrkHandler Main() { return VrkHandler.Get(); }

	// =====================================================================================================
	// level start
	// =====================================================================================================
	override void WorldLoaded(WorldEvent e)
	{
		chamberMap = Level.MapName ~== "MAP08";
		FindActors();
		if (e.IsSaveGame)
		{
			if (chamberMap && !parliamentTuned)
			{
				parliamentTuned = true;
				let savedHero = Hero();
				if (savedHero != null) GiveName("VrkCorrectionCharge",max(0,3-savedHero.CountInv("VrkCorrectionCharge")));
				for (int i=0;i<arenas.Size();i++)
				{
					arenas[i].total=max(arenas[i].spawned,arenas[i].total/2);
					arenas[i].maxAlive=min(arenas[i].maxAlive,8);
				}
				if (boss != null && boss.health > 0 && stage >= S_WHIP && stage <= S_HOUSE)
				{
					boss.A_SetHealth(max(1,boss.health*3/4)); boss.maxHp=max(1,boss.maxHp*3/4);
				}
				if (wiz != null && wiz.health > 0 && (stage == S_BOSS1 || stage == S_BOSS2))
				{
					wiz.A_SetHealth(max(1,wiz.health*2/3)); wiz.maxHp=max(1,wiz.maxHp*2/3);
				}
				Console.PrintfEx(PRINT_NONOTIFY,"VRKPARLIAMENT upgraded saved mission: three charges and shorter remaining fights");
			}
			return;
		}
		parliamentTuned = chamberMap;
		testScene = CVar.FindCVar("p6_scene").GetInt();
		let p = Hero();
		GiveKit(chamberMap);
		if (chamberMap)
		{
			stage = S_QP; pending = 'p6_qp';
			Door_Open(TAG_CHDOOR, 64);
			PutAtSpot(65);
			if (wiz != null) { let s = FindSpot(68); if (s != null) { wiz.SetOrigin(s.pos, false); wiz.angle = 270; } }
		}
		else if (p != null && p.CountInv("VrkP6ChamberDone") > 0)
		{
			// Returning from the chamber leads through security's pursuit into the last bout.
			stage = S_CHASE; pending = 'p6_pursuit';
			Door_Open(TAG_FRONT,64); Put(512,568,90);
		}
		else { stage = S_HILL; pending = 'p6_arrive'; }
		SaveCP();
	}

	void FindActors()
	{
		rikki = VrkP6Rikki(FindFirst("VrkP6Rikki"));
		lexie = VrkP6Lexie(FindFirst("VrkP6Lexie"));
		pm = VrkP6PM(FindFirst("VrkP6PM"));
		wiz = VrkP6Wizard(FindFirst("VrkP6Wizard"));
		speaker = VrkP6Speaker(FindFirst("VrkP6Speaker"));
		bell = VrkP6Bell(FindFirst("VrkP6Bell"));
		receptionist = FindFirst("VrkP6Receptionist");
		desk = FindFirst("VrkP6AdviserDesk");
	}

	static Actor FindFirst(Class<Actor> cls)
	{
		let it = ThinkerIterator.Create(cls);
		return Actor(it.Next());
	}

	Actor FindSpot(int kind)
	{
		let it = ThinkerIterator.Create("VrkSpot");
		Actor a;
		while ((a = Actor(it.Next())) != null) if (a.args[0] == kind) return a;
		return null;
	}

	// ---- the Archmage's kit, by name (the stand-ins in p6_standins.zs now, the core's classes after it merges)
	static const String KIT_WEAPONS[] = { "VrkPistol", "VrkShotgun", "VrkSMG", "VrkNailGun", "VrkRifle", "VrkKnife", "VrkCleaver",
		"VrkChainsaw", "VrkSpellSpark", "VrkSpellBeam", "VrkSpellIce", "VrkSpellEmber", "VrkSpellStorm", "VrkSpellWord", "VrkSpellCorrection" };

	void GiveName(String cls, int n)
	{
		let p = Hero();
		if (p == null || n <= 0) return;
		Class<Inventory> c = cls;
		if (c != null) p.GiveInventory(c, n);
	}

	void TakeName(String cls)
	{
		let p = Hero();
		if (p == null) return;
		Class<Inventory> c = cls;
		if (c != null) p.TakeInventory(c, 0x7fffffff);
	}

	// every spell and gun the story has given by Ottawa (the mortar is found on the lawn; the chamber has it already)
	void GiveKit(bool mortar)
	{
		let p = Hero();
		if (p == null || p.player == null) return;
		for (int i = 0; i < KIT_WEAPONS.Size(); i++) GiveName(KIT_WEAPONS[i], 1);
		if (mortar) { GiveName("VrkMortar", 1); GiveName("VrkFireworks", 8); }
		GiveName("VrkBullets", 150); GiveName("VrkShells", 30); GiveName("VrkNails", 100); GiveName("VrkFocus", 100);
		GiveName("VrkP6FocusRegen", 1);
		for (int i = 0; i < VrkSpells.N; i++) VrkSpells.Grant(p, VrkSpells.Id(i));   // b7: learned in the core's book too (the bar, Q, ranks)
		VrkHudHandler.TrimKit(p, 11, mortar);   // dev25: nine at most (16 things here opened "Leave one behind" at the first boss and the game waited for good); the mortar kept where it is given
		Weapon w = Weapon(p.FindInventory("VrkShotgun"));
		if (w != null) p.player.PendingWeapon = w;
	}

	// the bout: bare knuckles. Everything else comes off and back on after.
	void TakeKit()
	{
		let p = Hero();
		if (p == null || p.player == null) return;
		for (int i = 0; i < KIT_WEAPONS.Size(); i++) TakeName(KIT_WEAPONS[i]);
		TakeName("VrkMortar");
		Weapon w = Weapon(p.FindInventory("VrkFist"));
		if (w != null) p.player.PendingWeapon = w;
	}

	void Put(double x, double y, double ang)
	{
		let p = Hero();
		if (p == null) return;
		p.SetOrigin((x, y, p.pos.z), false);
		p.SetZ(p.floorz);
		p.angle = ang;
		p.vel = (0, 0, 0);
		p.ClearInterpolation();
	}

	void PutAtSpot(int kind)
	{
		let s = FindSpot(kind);
		if (s != null) Put(s.pos.x, s.pos.y, s.angle);
	}

	void PlaceForBout()
	{
		PutAtSpot(60);
		let s = FindSpot(61);
		if (pm != null && s != null) { pm.SetOrigin(s.pos, false); pm.angle = s.angle; }
		if (rikki != null) rikki.Destroy();
		if (lexie != null) lexie.Destroy();
		TakeKit();
        VrkJakePhoneSystem.Grant(Hero());
	}

	// =====================================================================================================
	// arenas
	// =====================================================================================================
	VrkP6Arena NewArena(String name, int total, int maxAlive, int wave, int group, Vector2 lo, Vector2 hi)
	{
		let a = new("VrkP6Arena");
		a.id = 600 + (++arenaSeq);
		a.name = name;
		a.total = total;
		int cap = CVar.FindCVar("p6_maxalive").GetInt();
		a.maxAlive = min(24, cap > 0 ? cap : maxAlive);
		a.wave = wave;
		a.group = group;
		a.lo = lo; a.hi = hi;
		a.useWatch = true;
		a.pace = 2;
		a.watch = VrkWatch.Make("p6 " .. name);
		let it = ThinkerIterator.Create("VrkSpot");
		Actor s;
		while ((s = Actor(it.Next())) != null) if (s.args[0] == group) a.spots.Push(s);
		arenas.Push(a);
		return a;
	}

	void StartArena(VrkP6Arena a)
	{
		if (a == null) return;
		a.active = true;
		a.startTic = tic;
		cur = a;
		let p = Hero();
		if (p != null && p.CountInv("VrkCorrectionCharge") < 3)
			GiveName("VrkCorrectionCharge", 3-p.CountInv("VrkCorrectionCharge"));
		Console.PrintfEx(PRINT_NONOTIFY, "P6DBG arena %s starts: %d to kill, %d at once, %d spots", a.name, a.total, a.maxAlive, a.spots.Size());
	}

	int CountAlive(int id)
	{
		int n = 0;
		let it = ThinkerIterator.Create("VrkP6Foe");
		VrkP6Foe f;
		while ((f = VrkP6Foe(it.Next())) != null) if (f.fight == id && f.health > 0) n++;
		return n;
	}

	VrkP6Foe SpawnFoe(VrkP6Arena a, String cls, Vector3 at)
	{
		Class<Actor> c = cls;
		if (c == null) return null;
		let f = VrkP6Foe(Actor.Spawn(c, at));
		if (f == null) return null;
		if (!f.TestMobjLocation() || TexMan.GetName(f.floorpic) == "P6SPIKES") { f.ClearCounters(); f.Destroy(); return null; }
		f.SetZ(f.floorz);
		let p = Hero();
		f.fight = a != null ? a.id : 0;
		f.target = p;
		if (p != null) f.angle = f.AngleTo(p);
		f.SetStateLabel("See");
		Actor.Spawn("TeleportFog", f.pos);
		if (a != null) a.spawned++;
		return f;
	}

	bool SpawnOne(VrkP6Arena a)
	{
		let p = Hero();
		if (a.spots.Size() == 0 || a.kinds.Size() == 0 || p == null) return false;
		for (int t = 0; t < 6; t++)
		{
			Actor s = a.spots[random(0, a.spots.Size() - 1)];
			if (s == null || s.Distance2D(p) < 180) continue;
			Vector3 at = s.pos + (frandom(-20, 20), frandom(-20, 20), 0);
			if (SpawnFoe(a, a.kinds[random(0, a.kinds.Size() - 1)], at) != null) return true;
		}
		return false;
	}

	void ArenaTick(VrkP6Arena a)
	{
		if (a == null || !a.active || a.done) return;
		let p = Hero();
		let h = Main();
		bool busy = h == null || h.scActive || h.koKind != 0 || scr != SCR_NONE;
		if ((tic % 6) == 0)
		{
			a.alive = CountAlive(a.id);
			if (!busy && a.spawned < a.total && a.alive < a.maxAlive)
			{
				if (a.wave > 0)
				{
					if (a.alive <= 3)
						for (int k = 0; k < a.wave && a.spawned < a.total && a.alive < a.maxAlive; k++) if (SpawnOne(a)) a.alive++;
				}
				else if (--a.spawnWait <= 0)
				{
					if (SpawnOne(a)) a.alive++;
					a.spawnWait = a.pace;
				}
			}
			if (a.spawned >= a.total && a.alive == 0 && a.name != "unmaking") FinishArena(a);
		}
		if (a.useWatch && a.watch != null && !a.done)
		{
			int r = a.watch.FightTick(a.id, a.Left(), p, a.lo, a.hi, busy);
			if (r == VrkWatch.A_COMPLETE)
			{
				// the watchdog says it is over: anyone of this fight still up is finished off quietly
				let it = ThinkerIterator.Create("VrkP6Foe");
				VrkP6Foe f;
				Array<VrkP6Foe> rest;
				while ((f = VrkP6Foe(it.Next())) != null) if (f.fight == a.id && f.health > 0) rest.Push(f);
				for (int i = 0; i < rest.Size(); i++) rest[i].DamageMobj(null, null, rest[i].health + 100, 'Correction', DMG_FORCED);
				a.spawned = a.total;
				FinishArena(a);
			}
		}
		if (--logWait <= 0)
		{
			logWait = 35 * 5;
			Console.PrintfEx(PRINT_NONOTIFY, "P6DBG arena %s alive %d spawned %d/%d killed %d hp %d focus %d t %ds ms %d", a.name, a.alive,
				a.spawned, a.total, a.killed, p != null ? p.health : 0, p != null ? p.CountInv("VrkFocus") : 0, (tic - a.startTic) / 35, MSTime());
		}
	}

	void FinishArena(VrkP6Arena a)
	{
		if (a.done) return;
		a.done = true;
		a.active = false;
		Console.PrintfEx(PRINT_NONOTIFY, "P6DBG arena %s done: killed %d in %d s", a.name, a.killed, (tic - a.startTic) / 35);
		if (cur == a) cur = null;
		ArenaDone(a);
	}

	// a corpse gets up (the House Leader, stage three). Each corpse once.
	bool RaiseOne(Actor by, double range)
	{
		let p = Hero();
		VrkP6Foe best = null;
		double bd = range;
		let it = ThinkerIterator.Create("VrkP6Foe");
		VrkP6Foe f;
		while ((f = VrkP6Foe(it.Next())) != null)
		{
			if (f.health > 0 || f.risen || f.noRaise || f.bBoss || f is "VrkP6Scrum") continue;
			if (p != null && f.Distance2D(p) < 140) continue;
			double d = by.Distance2D(f);
			if (d < bd) { bd = d; best = f; }
		}
		if (best == null) return false;
		return RaiseCorpse(best);
	}

	bool RaiseCorpse(VrkP6Foe body)
	{
		if (body == null) return false;
		body.risen = true;
		String cls = body is "VrkP6ThrallW" ? "VrkP6ThrallW" : "VrkP6Thrall";
		VrkP6Arena a = cur;
		Vector3 at = body.pos;
		body.A_FadeOut(1.0);
		let f = SpawnFoe(a, cls, at);
		if (f == null) return false;
		f.risen = true;
		if (a != null) a.total++;
		for (int i = 0; i < 6; i++) { let s = Actor.Spawn("VrkP6Sparkle", at + (frandom(-10, 10), frandom(-10, 10), frandom(0, 50))); if (s != null) s.frame = 3; }
		return true;
	}

	// stage three: everything that has died in the room gets up once more (up to the crowd cap)
	int RaiseAll()
	{
		Array<VrkP6Foe> bodies;
		let it = ThinkerIterator.Create("VrkP6Foe");
		VrkP6Foe f;
		while ((f = VrkP6Foe(it.Next())) != null)
			if (f.health <= 0 && !f.risen && !f.noRaise && !f.bBoss && !(f is "VrkP6Scrum")) bodies.Push(f);
		int room = 6 - (cur != null ? CountAlive(cur.id) : 0);
		int n = 0;
		for (int i = 0; i < bodies.Size() && n < room; i++) if (RaiseCorpse(bodies[i])) n++;
		Console.PrintfEx(PRINT_NONOTIFY, "P6DBG the dead get up: %d of %d", n, bodies.Size());
		return n;
	}

	// =====================================================================================================
	// the quest, every tic
	// =====================================================================================================
	override void WorldTick()
	{
		tic++;
		let h = Main();
		let p = Hero();
		if (tic == 3)
		{
			if (testScene > 0) RunTest(testScene);
			else if (pending != 'none' && h != null) h.StartScene(pending);
		}
		if (deskArc != null) DeskTick();
		if (stage != lastStage) { Console.PrintfEx(PRINT_NONOTIFY, "P6DBG stage %d -> %d at tic %d", lastStage, stage, tic); lastStage = stage; }
		if (AutoOn()) TestTick();
		// the Archmage: his own figure in the views from outside
		if (p != null)
		{
			int vrnn = Actor.GetSpriteIndex("VRNN");
			if (p.sprite == vrnn) p.sprite = Actor.GetSpriteIndex("P6VA");
		}
		if (p != null && h != null && !h.scActive)
		{
			if (p.health < 30 && p.health > 0 && !lowSaid) { h.barkCooldown = 0; if (h.Bark("$P6_HEADINGAME", true)) lowSaid = true; }
			if (p.health >= 60) lowSaid = false;
		}
		if (rippleTics > 0) rippleTics--;
		if (purityTics > 0) purityTics--;
		if (flashTics > 0) flashTics--;
		if (unmadeTics > 0) unmadeTics--;
		if (hackBarkWait > 0) hackBarkWait--;
		if (h == null || p == null) return;
		if (scr != SCR_NONE)
		{
			if (!h.scActive) ScreenTick();
			return;
		}
		for (int i = 0; i < arenas.Size(); i++) ArenaTick(arenas[i]);
        if (h.scActive || h.koKind != 0) return;
        if (stage == S_BOUT && pm != null && pm.bruised && !pmGuardsCalled) PMHalfHealth();
        if (stage == S_PMCARRY || stage == S_PMTHROW) { PMEndingTick(p); return; }

		switch (stage)
		{
		case S_LOBBY:
			if (p.pos.y > 560 && p.pos.y < 896)
			{
				stage = S_OFFICE;
				SaveCP();
				h.StartScene('p6_front');
			}
			break;
		case S_OFFICE:
			if (p.pos.y > 930 && p.pos.y < 1232 && p.pos.x > 320 && p.pos.x < 704) h.StartScene('p6_mission');
			break;
		case S_LAWN:
			if (p.pos.x < 150 && p.pos.y > 640 && p.pos.y < 1840 && (cur == null || cur.name != "lawn"))
			{
				let a = NewArena("lawn", 20, 12, 6, 101, (-1440, 640), (160, 1840));   // BAL (dev25) 2: was NewArena("lawn", 30, 24, 10, ...)
				a.kinds.Push("VrkP6Riot");
				SaveCPAt(70);
				StartArena(a);
			}
			break;
		case S_TOROT:
			if (p.pos.y > 1900 && p.pos.x < 432)
			{
				Door_Close(TAG_DIV1, 32);
				stage = S_ROTUNDA;
				h.StartScene('p6_lexie');
			}
			break;
		case S_DOOR1:
		case S_DOOR2:
		case S_DOOR3:
			HackTick(p);
			break;
		case S_TOLIB:
			if (p.pos.x > 1240)
			{
				Door_Close(TAG_DIV2, 32);
				stage = S_LIBRARY;
				let a = NewArena("library", 24, 18, 0, 104, (1216, 1888), (1728, 2752));   // BAL (dev25) 3: was NewArena("library", 30, 18, ...)
				a.kinds.Push("VrkP6Thrall"); a.kinds.Push("VrkP6ThrallW"); a.kinds.Push("VrkP6Lobbyist"); a.kinds.Push("VrkP6Staffer");
				a.kinds.Push("VrkP6Thrall");
				SaveCPAt(73);
				StartArena(a);
			}
			break;
		case S_TOCHAMBER:
			if (p.pos.y > 3060)
			{
				stage = S_QP;
				Level.ChangeLevel("MAP08", 0, CHANGELEVEL_NOINTERMISSION);
			}
			break;
		case S_WHIP:
		case S_CRITIC:
		case S_HOUSE:
			FrontBenchTick();
			break;
		case S_BOSS2:
			if (wizDownPending && !clashPending) StartClash();
			break;
		case S_BOSS3:
			Stage3Tick(p);
			break;
		case S_ROOFGO:
			if (p.pos.y > 1530 && p.pos.z > 100)
			{
				stage = S_ROOF;
				SaveCP();
				let s = FindSpot(64);
				if (lexie == null && s != null) lexie = VrkP6Lexie(Actor.Spawn("VrkP6Lexie", s.pos));
				h.StartScene('p6_roof');
			}
			break;
		}
		if (stage == S_BOSS1 && wizDownPending) { wizDownPending = false; stage = S_BOSS2 + 100; h.StartScene('p6_gallery'); }
	}

	// an arena is over: what opens next
	void ArenaDone(VrkP6Arena a)
	{
		let h = Main();
		if (a.name == "lawn")
		{
			stage = S_TOROT;
			Door_Open(TAG_LAWN2, 16);
			Door_Open(TAG_DIV1, 16);
			SaveCPAt(71);
			if (h != null) h.Bark("$P6_FLOW", true);
		}
		else if (a.name == "rotunda")
		{
			stage = S_HALL;
			Door_Open(TAG_ROTDOOR, 16);
			SaveCPAt(72);
		}
		else if (a.name == "library")
		{
			stage = S_KEY2;
			SaveCPAt(73);
		}
	}

	// =====================================================================================================
	// scenes: what their "do" steps do, and what happens when each one ends
	// =====================================================================================================
	void SceneEvent(String ev)
	{
		let h = Main();
		if (ev == "sleeve") sleeve = true;
		else if (ev == "pmin") pmIn = true;
		else if (ev == "speakerhide") { if (speaker != null) speaker.Hide(true); }
		else if (ev == "ripple") { rippleTics = 70; flashTics = 20; }
		else if (ev == "purity") purityTics = 105;
		else if (ev == "clashdone") ClashDone();
		else if (ev == "unmake") Unmake();
	}

	void SceneEnded(Name id)
	{
		let h = Main();
		let p = Hero();
		if (id == 'p6_arrive')
		{
			Door_Open(TAG_FRONT, 16);
			stage = S_LOBBY;
			SaveCP();
		}
		else if (id == 'p6_front')
		{
			Door_Open(TAG_OFFICE, 16);
			stage = S_OFFICE;
			if (rikki != null) rikki.following = true;
			if (lexie != null) lexie.following = true;
		}
		else if (id == 'p6_mission')
		{
			Door_Open(TAG_ADVISER, 16);
			stage = S_TODESK;
			SaveCP();
		}
		else if (id == 'p6_deskintro') DeskStart();
		else if (id == 'p6_deskdone0' || id == 'p6_deskdone1' || id == 'p6_deskdone2')
		{
			pmIn = false;
			stage = S_LAWN;
			Door_Open(TAG_WEST, 16);
			Door_Open(TAG_LAWN1, 16);
			if (rikki != null) { rikki.following = true; rikki.CatchUp(p); }
			if (lexie != null) { lexie.following = true; lexie.CatchUp(p); }
			SaveCP();
		}
		else if (id == 'p6_lexie')
		{
			let a = NewArena("rotunda", 24, 18, 0, 102, (48, 1872), (432, 2384));   // BAL (dev25) 3: was NewArena("rotunda", 30, 18, ...)
			a.kinds.Push("VrkP6Staffer"); a.kinds.Push("VrkP6Lobbyist"); a.kinds.Push("VrkP6Thrall"); a.kinds.Push("VrkP6ThrallW");
			SaveCPAt(71);
			StartArena(a);
		}
		// ---- the chamber
		else if (id == 'p6_qp') StartFront(S_WHIP);
		else if (id == 'p6_critic') StartFront(S_CRITIC);
		else if (id == 'p6_house') StartFront(S_HOUSE);
		else if (id == 'p6_boss')
		{
			stage = S_BOSS1;
			wizDownPending = false;
			let s = FindSpot(66);
			if (wiz != null && s != null) { wiz.SetOrigin(s.pos, false); wiz.Wake(1, StageHp(1)); boss = wiz; }
			SaveCPAt(65);
		}
		else if (id == 'p6_gallery')
		{
			stage = S_BOSS2;
			wizDownPending = false;
			clashPending = false;
			let s = FindSpot(68);
			if (wiz != null && s != null) { wiz.home = s.pos; wiz.SetOrigin(s.pos, false); wiz.Wake(2, StageHp(2)); }
			let a = NewArena("gallery", 8, 6, 0, 202, (64, 272), (960, 1600));
			a.kinds.Push("VrkP6Thrall"); a.kinds.Push("VrkP6ThrallW");
			a.useWatch = false;
			SaveCPAt(65);
			StartArena(a);
		}
		else if (id == 'p6_clash' || id == 'p6_clashauto') { }
		else if (id == 'p6_broken') StartStage3();
		else if (id == 'p6_never') { if (h != null) h.StartScene('p6_after'); }
		else if (id == 'p6_after')
		{
			if (p != null) p.GiveInventory("VrkP6ChamberDone", 1);
			Level.ChangeLevel("MAP07", 0, CHANGELEVEL_NOINTERMISSION);
		}
		// ---- MAP07 again
		else if (id == 'p6_pursuit')
		{
			chaseCompleted = true;
			Door_Open(TAG_FRONT, 64); Door_Open(TAG_OFFICE, 64); Door_Open(TAG_ADVISER, 64);
			PlaceForBout();
			stage = S_BOUT;
			SaveCP();
			if (h != null) h.StartScene('p6_chasebout');
		}
		else if (id == 'p6_bout' || id == 'p6_chasebout') StartBout();
        else if (id == 'p6_boutko') BeginPMCarry();
        else if (id == 'p6_windowwin') FinishGame();
		else if (id == 'p6_roof') OpenChoice();
		else if (id == 'p6_leave') { if (h != null) h.StartScene('p6_bye'); }
		else if (id == 'p6_take' || id == 'p6_bye') { if (h != null) h.StartScene('p6_last'); }
		else if (id == 'p6_last') FinishGame();
	}

	void FinishGame()
	{
		stage = S_ENDING;
		let dc = CVar.FindCVar("vrk_done");
		if (dc != null)
		{
			String completed = dc.GetString();
			if (completed.IndexOf("MAP07") < 0) completed = completed .. "MAP07,";
			let p = Hero();
			if (p != null && p.CountInv("VrkP6ChamberDone") > 0 && completed.IndexOf("MAP08") < 0)
				completed = completed .. "MAP08,";
			dc.SetString(completed);
		}
		Console.PrintfEx(PRINT_NONOTIFY, "P6DBG the end: credits shown, back to the title at=%d",level.maptime);
		Level.ExitLevel(0, false);
	}

	// =====================================================================================================
	// the chamber: the front bench one at a time, each with a crowd of thralls
	// =====================================================================================================
	static int StageHp(int s)
	{
		static const int base[] = { 1200, 800 };
		int sk = G_SkillPropertyInt(SKILLP_ACSReturn);
		double f = sk <= 1 ? 0.75 : (sk >= 3 ? 1.25 : 1.0);
		return int(base[clamp(s - 1, 0, 1)] * f);
	}

	void StartFront(int which)
	{
		stage = which;
		bossDownTic = 0;
		let s = FindSpot(which == S_HOUSE ? 204 : 203);
		String cls = which == S_WHIP ? "VrkP6Whip" : (which == S_CRITIC ? "VrkP6Critic" : "VrkP6HouseLeader");
		Vector3 at = s != null ? s.pos : (720, 960, 0);
		if (which == S_HOUSE) at = (512, 690, 0);
		int difficulty = clamp(G_SkillPropertyInt(SKILLP_ACSReturn),0,4);
		static const int crowds[] = {8,9,10,12,14};
		let a = NewArena(which == S_WHIP ? "whip" : (which == S_CRITIC ? "critic" : "house"), crowds[difficulty], 6+difficulty, 0, 201, (64, 272), (960, 1600));
		a.kinds.Push("VrkP6Thrall"); a.kinds.Push("VrkP6ThrallW");
		SaveCPAt(65);
		StartArena(a);
		Class<Actor> bc = cls;
		boss = VrkP6Boss(Actor.Spawn(bc, at));
		if (boss != null)
		{
			boss.A_SetHealth(max(1,boss.health*3/4));
			boss.maxHp = boss.health;
			boss.SetZ(boss.floorz);
			boss.fight = a.id;
			boss.target = Hero();
			boss.SetStateLabel("See");
			Actor.Spawn("TeleportFog", boss.pos);
			Console.PrintfEx(PRINT_NONOTIFY, "P6DBG %s comes in: health %d", cls, boss.health);
			VrkDiary.Watch("order");      // DIARY (b11): from the first bencher in, a knock-out spoils it
		}
	}

	void FrontBenchTick()
	{
		let h = Main();
		if (boss != null && boss.health > 0) return;
		// the bencher is down: no more come; when his crowd is down too, the next
		if (cur != null && cur.spawned < cur.total) { cur.total = cur.spawned; }
		if (bossDownTic == 0 && stage == S_HOUSE && boss != null) { VrkDiary.Award("MAP08", "order"); VrkDiary.Unwatch("order"); }   // DIARY (b11): the third of the front bench is dead
		if (bossDownTic == 0) bossDownTic = tic;
		if (cur != null && !cur.done) return;
		if (tic - bossDownTic < 35) return;
		if (stage == S_WHIP) { stage = S_CRITIC + 100; h.StartScene('p6_critic'); }
		else if (stage == S_CRITIC) { stage = S_HOUSE + 100; h.StartScene('p6_house'); }
		else if (stage == S_HOUSE) { stage = S_BOSS1 + 100; h.StartScene('p6_boss'); }
	}

	void BossHurt(VrkP6Foe who, int dmg, Name mod) {}

	void WizardDown(VrkP6Wizard w)
	{
		if (stage == S_BOSS1 || stage == S_BOSS2) wizDownPending = true;
	}

	// the two beams meet (his red beam out, the Mind Beam on him)
	void BeamsMeet(VrkP6Wizard w)
	{
		if (stage == S_BOSS2 && !clashPending) StartClash();
	}

	void StartClash()
	{
		let h = Main();
		if (h == null || h.scActive) return;
		clashPending = true;
		wizDownPending = false;
		if (wiz != null) wiz.beamTics = 0;
		int forced = CVar.FindCVar("p6_aim").GetInt();
		h.StartScene(AutoOn() && forced >= 0 ? 'p6_clashauto' : 'p6_clash');
	}

	void ClashDone()
	{
		let h = Main();
		int r = 0;
		if (h != null && h.ext != null) r = h.ext.Choice("aim");
		int forced = CVar.FindCVar("p6_aim").GetInt();
		if (AutoOn() && forced >= 0) r = forced;
		clashTries++;
		Console.PrintfEx(PRINT_NONOTIFY, "P6DBG beam against beam: result %d (try %d)", r, clashTries);
		if (r == 2 && clashTries == 1 && !(AutoOn() && forced >= 0)) VrkDiary.Award("MAP08", "unmade");      // DIARY (b11): the blue at the first try
		if (r >= 1 || clashTries >= 2)
		{
			// his staff breaks
			stage = S_BOSS3 + 100;
			if (h != null) h.StartScene('p6_broken');
			return;
		}
		// lost: he gets some of it back; the next time the beams meet it is won whatever happens
		clashPending = false;
		if (wiz != null) wiz.A_SetHealth(max(wiz.health, wiz.maxHp * 3 / 10));
	}

	void StartStage3()
	{
		stage = S_BOSS3;
		let s = FindSpot(68);
		if (wiz != null && s != null)
		{
			wiz.home = s.pos;
			wiz.SetOrigin(s.pos, false);
			wiz.Wake(3, 1000);
			for (int k = 0; k < 3; k++)
			{
				let w = VrkP6Ward(Actor.Spawn("VrkP6Ward", wiz.pos));
				if (w != null) { w.master = wiz; w.k = k; }
			}
		}
		// the chamber goes dark and red
		let si = level.CreateSectorTagIterator(TAG_CHAMBER);
		int sn;
		while ((sn = si.Next()) >= 0)
		{
			Sector sec = level.Sectors[sn];
			sec.SetLightLevel(96);
			sec.SetColor(Color(255, 255, 90, 70));
		}
		darkTics = 1;
		if (cur != null) { cur.total = cur.spawned; }
		let a = NewArena("unmaking", 0, 24, 0, 201, (64, 272), (960, 1600));
		a.useWatch = false;
		StartArena(a);
		let p = Hero();
		if (p != null)
		{
			TakeName("VrkCorrectionCharge");
			GiveName("VrkCorrectionCharge", 3);
			GiveName("VrkFocus", 100);
			Weapon w = Weapon(p.FindInventory("VrkSpellCorrection"));
			if (w != null && p.player != null) p.player.PendingWeapon = w;
		}
		chargeAt = 0;
		SaveCPAt(65);
	}

	void Stage3Tick(PlayerPawn p)
	{
		if (wiz == null || unmade) return;
		// the next charge: when the risen are nearly all down again, or after 25 seconds
		if (chargeAt > 0 && p.CountInv("VrkCorrectionCharge") < 1)
		{
			int up = cur != null ? CountAlive(cur.id) : 0;
			if (up <= 3 || tic >= chargeAt)
			{
				chargeAt = 0;
				GiveName("VrkCorrectionCharge", 1);
				let h = Main();
				if (h != null) h.checkpointNote = 70;
			}
		}
	}

	bool CorrectionAllowed(Actor caster)
	{
		if (caster == null || caster.CountInv("VrkCorrectionCharge") < 1) return false;
		if (stage == S_BOSS3) return wiz != null && wiz.health > 0 && !unmade && (caster.CheckSight(wiz) || AutoOn());
		return true;
	}

	void CorrectionCast(Actor caster)
	{
		rippleTics = 70;
		flashTics = 20;
		int n = VrkP6Foe.UnmakeInSight(caster);
		Console.PrintfEx(PRINT_NONOTIFY, "P6DBG the Correction: %d unmade", n);
		if (stage == S_BOSS3 && wiz != null && !unmade)
		{
			wiz.wards--;
			Console.PrintfEx(PRINT_NONOTIFY, "P6DBG a ward breaks: %d left", wiz.wards);
			if (wiz.wards <= 0)
			{
				unmade = true;
				let h = Main();
				if (h != null) h.StartScene('p6_never');
			}
			else
			{
				RaiseAll();
				chargeAt = tic + 35 * 8;
			}
		}
	}

	// the third Correction unmakes him; the thralls' eyes clear, those left alive sit down
	void Unmake()
	{
		unmadeTics = 90;
		flashTics = 25;
		if (wiz != null && wiz.health > 0)
		{
			wiz.mode = 4;
			wiz.bInvulnerable = false;
			wiz.scale = (0.62, 0.62);
			wiz.A_SetSize(22, 72);
			wiz.DamageMobj(null, Hero(), wiz.health + 100, 'Correction', DMG_FORCED);
		}
		let it = ThinkerIterator.Create("VrkP6Foe");
		VrkP6Foe f;
		Array<VrkP6Foe> sit;
		while ((f = VrkP6Foe(it.Next())) != null) if (f.health > 0) sit.Push(f);
		for (int i = 0; i < sit.Size(); i++)
		{
			f = sit[i];
			f.bFriendly = true;
			f.target = null;
			f.bShootable = false;
			f.Deactivate(null);
			f.fight = 0;
		}
		for (int i = 0; i < arenas.Size(); i++) { arenas[i].active = false; arenas[i].done = true; }
		cur = null;
		// the lights come back
		let si = level.CreateSectorTagIterator(TAG_CHAMBER);
		int sn;
		while ((sn = si.Next()) >= 0)
		{
			Sector sec = level.Sectors[sn];
			sec.SetLightLevel(184);
			sec.SetColor(Color(255, 0xE8, 0xFF, 0xE8));
		}
		stage = S_AFTER;
		Console.PrintfEx(PRINT_NONOTIFY, "P6DBG the Leader of the Opposition is unmade; %d thralls sit down", sit.Size());
	}

	// =====================================================================================================
	// talking: who E reaches now (VrkHandler.TalkableNow / TalkTo hand over to these)
	// =====================================================================================================
	Actor Talkable(PlayerPawn p)
	{
		Array<Actor> cands;
		if (stage == S_TODESK && desk != null) cands.Push(desk);
		let k = KeypadFor(stage);
		if (k != null) cands.Push(k);
		Actor best = null;
		double bd = 140;
		for (int i = 0; i < cands.Size(); i++)
		{
			Actor a = cands[i];
			double d = p.Distance2D(a) - a.radius;
			if (d > bd || abs(Actor.DeltaAngle(p.angle, p.AngleTo(a))) > 60) continue;
			best = a; bd = d;
		}
		return best;
	}

	VrkP6Keypad KeypadFor(int st)
	{
		int tag = st == S_HALL ? TAG_DIV2 : (st == S_KEY2 ? TAG_DIV3 : (st == S_KEY3 ? TAG_DIV4 : 0));
		if (tag == 0) return null;
		let it = ThinkerIterator.Create("VrkP6Keypad");
		VrkP6Keypad k;
		while ((k = VrkP6Keypad(it.Next())) != null) if (!k.open && k.args[2] == tag) return k;
		return null;
	}

	bool TalkTo(Actor who)
	{
		let h = Main();
		if (h == null || h.scActive || scr != SCR_NONE) return false;
		if (who == desk && stage == S_TODESK)
		{
			PutAtSpot(63);
			h.StartScene('p6_deskintro');
			return true;
		}
		if (who is "VrkP6Keypad") { StartHack(VrkP6Keypad(who)); return true; }
		return false;
	}

	clearscope String PromptFor(Actor a) const
	{
		if (a == null) return "";
		if (a is "VrkP6Keypad") return StringTable.Localize("$P6_PROMPT_HACK");
		if (a is "VrkP6AdviserDesk") return StringTable.Localize("$P6_PROMPT_DESK");
		return "";
	}

	Actor SpeakerFor(String who)
	{
		if (who == "TRUDEAU") return pm;
		if (who == "RIKKI") return rikki;
		if (who == "LEXIE") return lexie;
		if (who == "PRIME MINISTER'S OFFICE") return receptionist;
		if (who == "OPPOSITION LEADER") return wiz;
		if (who == "SPEAKER") { if (speaker != null) speaker.orderTics = 60; return speaker; }
		Class<Actor> cls = null;
		if (who == "STAFFER") cls = "VrkP6Staffer";
		else if (who == "LOBBYIST") cls = "VrkP6Lobbyist";
		else if (who == "SCRUM") cls = "VrkP6Scrum";
		if (cls == null) return null;
		let p = Hero();
		let it = ThinkerIterator.Create(cls);
		Actor a, best = null;
		double bd = 1e9;
		while ((a = Actor(it.Next())) != null)
		{
			if (a.health <= 0) continue;
			double d = p != null ? p.Distance2D(a) : 0;
			if (d < bd) { bd = d; best = a; }
		}
		return best;
	}

	clearscope String Objective() const
	{
		String k = "";
		if (hackPad != null && !hackPad.open) return StringTable.Localize("$P6_OBJ_HACK");
		if (cur != null && cur.active && cur.name != "gallery" && cur.name != "unmaking")
			return String.Format(StringTable.Localize("$P6_OBJ_FIGHT"), cur.Left() + ((boss != null && boss.health > 0) ? 1 : 0));
		switch (stage)
		{
		case S_HILL: k = "P6_OBJ_HILL"; break;
		case S_LOBBY: k = "P6_OBJ_LOBBY"; break;
		case S_OFFICE: k = "P6_OBJ_OFFICE"; break;
		case S_TODESK: k = "P6_OBJ_DESK"; break;
		case S_LAWN: k = "P6_OBJ_LAWN"; break;
		case S_TOROT: case S_TOLIB: case S_TOCHAMBER: k = "P6_OBJ_ON"; break;
		case S_HALL: case S_KEY2: case S_KEY3: k = "P6_OBJ_KEYPAD"; break;
		case S_DOOR1: case S_DOOR2: case S_DOOR3: k = "P6_OBJ_HACK"; break;
		case S_BOSS2: k = "P6_OBJ_GALLERY"; break;
		case S_BOSS3: return String.Format(StringTable.Localize("$P6_OBJ_CORRECT"), wiz != null ? max(0, wiz.wards) : 0);
		case S_BOUT: k = "P6_OBJ_BOUT"; break;
		case S_CHASE: k = "P6_OBJ_CHASE"; break;
        case S_PMCARRY: k = "P6_OBJ_CARRY"; break;
        case S_PMTHROW: k = "P6_OBJ_THROW"; break;
		case S_ROOFGO: k = "P6_OBJ_ROOF"; break;
		}
		return k.Length() ? StringTable.Localize("$" .. k) : "";
	}

	clearscope String RoomName(Vector2 at) const
	{
		if (chamberMap) return at.y < 260 ? "foyer" : (at.y > 1440 ? "gallery" : "chamber");
		if (at.x < 160 && at.y > 600) return "lawn";
		if (at.y < 512) return "hill";
		if (at.y < 896 && at.x > 250) return "front desk";
		if (at.x > 704 && at.y < 1232 && at.y > 900 && at.x < 920) return "adviser";
		if (at.y < 1232 && at.x > 320 && at.x < 704) return "office";
		if (at.y > 1500 && at.x > 320 && at.x < 840 && at.y < 1850) return "roof";
		if (at.x < 310 && at.y < 1860) return "corridor of portraits";
		if (at.x < 440) return "rotunda";
		if (at.x < 1210) return "hall of honour";
		if (at.y < 2760) return "library hall";
		return "foyer";
	}

	// Someone has died (VrkHandler.OnKnockedOut hands over for every VrkCrowd): counted, and things drop.
	bool KnockedOut(VrkCrowd c)
	{
		if (c is "VrkP6PM") return true;
		let f = VrkP6Foe(c);
		if (f == null) return true;
		for (int i = 0; i < arenas.Size(); i++) if (arenas[i].id == f.fight) { arenas[i].killed++; break; }
		int roll = random(0, 99);
		String drop = "";
		if (f.bBoss) { DropAt(f, "VrkBurrito"); DropAt(f, "VrkFocusShard"); DropAt(f, "VrkFocusShard"); DropAt(f, "VrkShells"); return true; }
		if (roll < 22) drop = VrkB9Balance.SkillNow() <= 2 ? "VrkBurrito" : "VrkBurritoHalf";   // BAL (dev25) 5: was drop = "VrkBurritoHalf";
		else if (roll < 52) drop = "VrkFocusShard";
		else if (roll < 64) drop = "VrkShells";
		else if (roll < 76) drop = "VrkBullets";
		else if (roll < 79 && !chamberMap) drop = "VrkFireworks";
		if (drop.Length()) DropAt(f, drop);
		return true;
	}

	void DropAt(Actor at, String cls)
	{
		Class<Actor> c = cls;
		if (c == null) return;
		let d = Actor.Spawn(c, at.pos + (0, 0, 16));
		if (d != null) { d.vel = (frandom(-2, 2), frandom(-2, 2), 4); d.bDropped = true; }
	}

	// =====================================================================================================
	// checkpoints and deaths (VrkHandler.RestoreCheckpoint hands over). Full health and Focus at the checkpoint; after
	// two deaths at the same checkpoint the boss there loses a fifth of his health (each time).
	// =====================================================================================================
	void SaveCP()
	{
		let p = Hero();
		if (p == null) return;
		if (!cpValid || (cpPos - p.pos).Length() > 64) deathsHere = 0;
		cpValid = true;
		cpStage = stage;
		cpPos = p.pos;
		cpAngle = p.angle;
		let h = Main();
		if (h != null && tic > 5) h.checkpointNote = 70;
	}

	void SaveCPAt(int spotKind)
	{
		let s = FindSpot(spotKind);
		let p = Hero();
		if (s == null || p == null) { SaveCP(); return; }
		Vector3 at = (s.pos.xy, s.floorz);
		if (!cpValid || (cpPos - at).Length() > 64) deathsHere = 0;
		cpValid = true;
		cpStage = stage;
		cpPos = at;
		cpAngle = s.angle;
		let h = Main();
		if (h != null && tic > 5) h.checkpointNote = 70;
	}

	void Restore()
	{
		let p = Hero();
		let v = Vran(p);
		if (p == null) return;
		deathsHere++;
		Console.PrintfEx(PRINT_NONOTIFY, "P6DBG knocked out: back at the checkpoint (death %d here)", deathsHere);
		if (v != null) v.Revive(cpValid ? cpPos : p.pos, cpAngle, 100);
		// fix 3 Dec: a death after entering the Central Lobby revived him outside a door that had shut: reopen every door already passed
		if (stage >= S_LOBBY) Door_Open(TAG_FRONT, 64);
		if (stage >= S_OFFICE) Door_Open(TAG_OFFICE, 64);
		if (stage >= S_TODESK) Door_Open(TAG_ADVISER, 64);
		GiveName("VrkFocus", 100);
		// three seconds of grace, and nobody waiting on the checkpoint itself: those close are sent back to where
		// their crowd comes from (the boss too)
		p.GiveInventory("VrkP6Grace", 1);
		let it = ThinkerIterator.Create("VrkP6Foe");
		VrkP6Foe f;
		Array<VrkP6Foe> near;
		while ((f = VrkP6Foe(it.Next())) != null)
			if (f.health > 0 && !(f is "VrkP6Wizard") && !(f is "VrkP6HouseLeader") && f.Distance2D(p) < 420) near.Push(f);
		for (int i = 0; i < near.Size(); i++)
		{
			f = near[i];
			VrkP6Arena a = null;
			for (int k = 0; k < arenas.Size(); k++) if (arenas[k].id == f.fight) a = arenas[k];
			bool moved = false;
			if (a != null && a.spots.Size() > 0)
			{
				for (int t = 0; t < 6 && !moved; t++)
				{
					Actor s = a.spots[random(0, a.spots.Size() - 1)];
					if (s == null || s.Distance2D(p) < 420) continue;
					Vector3 old = f.pos;
					f.SetOrigin(s.pos + (frandom(-16, 16), frandom(-16, 16), 0), false);
					if (f.TestMobjLocation()) { moved = true; f.ClearInterpolation(); }
					else f.SetOrigin(old, false);
				}
			}
			if (!moved) { f.Thrust(24, p.AngleTo(f)); f.Stagger(30); }
		}
		Actor b = boss;
		if (stage == S_BOSS1 || stage == S_BOSS2) b = wiz;
		if (deathsHere >= 2 && b != null && b.health > 0)
		{
			let bb = VrkP6Boss(b);
			int mx = bb != null ? bb.maxHp : b.SpawnHealth();
			b.A_SetHealth(max(mx / 10, b.health - mx / 5));
			Console.PrintfEx(PRINT_NONOTIFY, "P6DBG two deaths here: the boss is down to %d", b.health);
		}
		if (hackPad != null && !hackPad.open && rikki != null) { rikki.working = true; }
		if (rikki != null && rikki.following && !rikki.working) rikki.CatchUp(p);
		if (lexie != null && lexie.following) lexie.CatchUp(p);
		if (stage == S_BOUT && pm != null)
		{
			let s = FindSpot(61);
			if (s != null) { pm.SetOrigin(s.pos, false); pm.angle = s.angle; }
			boutHp = BoutStrength(); pm.StartRound(boutHp); VrkJakePhoneSystem.BeginAttempt(Hero(), pm);
            pmGuardsCalled=false;
            for (int i=0;i<pmGuards.Size();i++) if (pmGuards[i]!=null) pmGuards[i].Destroy();
            pmGuards.Clear();
		}
        if (stage == S_PMCARRY && pm != null)
        {
            pmCarried=false; pmUseDown=false; pm.bNoGravity=false; pm.bInvisible=false; pm.vel=(0,0,0);
            if (pm.pos.x>1600)
            {
                pm.SetOrigin((1552,1312,0),false); pm.SetZ(pm.floorz); pm.ClearInterpolation();
            }
            pm.SetStateLabel("Landed"); PMStandDown();
        }
	}

	// =====================================================================================================
	// Rikki's doors: E at the keypad starts her; her bar fills while nobody is on her; the crowd comes the whole time
	// =====================================================================================================
	void StartHack(VrkP6Keypad k)
	{
		let h = Main();
		if (k == null || k.open || hackPad != null) return;
		if (rikki == null) return;
		hackPad = k;
		hackProg = 0;
		hackNeed = max(5, k.args[0]) * 35;
		rikki.following = true;
		rikki.working = true;
		let p = Hero();
		Vector2 toP = p != null ? (p.pos.xy - k.pos.xy).Unit() : (0, -1);
		rikki.workSpot = k.pos.xy + toP * 26;
		if (h != null) { h.barkCooldown = 0; h.Bark(k.args[2] == TAG_DIV2 ? "$P6_RK_ASK1" : "$P6_RK_ASK2", true, rikki); }
		hackWorkBark = 35 * 4;
		int grp = k.args[2] == TAG_DIV2 ? 103 : (k.args[2] == TAG_DIV3 ? 105 : 106);
		stage = k.args[2] == TAG_DIV2 ? S_DOOR1 : (k.args[2] == TAG_DIV3 ? S_DOOR2 : S_DOOR3);
		Vector2 lo = k.args[2] == TAG_DIV2 ? (48, 1872) : (1216, 1888);
		Vector2 hi = k.args[2] == TAG_DIV2 ? (1200, 2384) : (1664, 3024);
		// they keep coming, about one every one and a half seconds, until her bar is full (args[1]: the rough count)
		let a = NewArena("door" .. (stage == S_DOOR1 ? 1 : (stage == S_DOOR2 ? 2 : 3)), 99, 8, 0, grp, lo, hi);
		a.pace = max(4, hackNeed / max(1, k.args[1]) / 6);
		a.kinds.Push("VrkP6Thrall"); a.kinds.Push("VrkP6ThrallW"); a.kinds.Push("VrkP6Staffer");
		if (k.args[2] != TAG_DIV2) a.kinds.Push("VrkP6Lobbyist");
		a.useWatch = false;               // the door opens by Rikki's bar, not by the count
		SaveCP();
		StartArena(a);
	}

	void HackTick(PlayerPawn p)
	{
		if (hackPad == null || hackPad.open) return;
		let h = Main();
		hackJostled = false;
		Actor centre = rikki != null ? Actor(rikki) : Actor(hackPad);
		let it = BlockThingsIterator.Create(centre, 150);
		while (it.Next())
		{
			let f = VrkP6Foe(it.thing);
			if (f == null || f.health <= 0 || f.bFriendly) continue;
			if (rikki != null && f.Distance2D(rikki) < 80) VrkDiary.Spoil("rikki2");      // DIARY (b11): an enemy within 80 of Rikki during a hold
			if (f.Distance2D(centre) < 140) { hackJostled = true; break; }
		}
		if (hackJostled)
		{
			if (hackBarkWait == 0 && h != null && h.Bark(random(0, 1) ? "$P6_RK_JOST1" : "$P6_RK_JOST2", false, rikki)) hackBarkWait = 35 * 7;
			return;
		}
		hackProg++;
		if (--hackWorkBark <= 0)
		{
			hackWorkBark = 35 * 6;
			if (h != null) h.Bark("$P6_RK_WORK" .. random(1, 3), false, rikki);
		}
		if (hackProg < hackNeed) return;
		// open
		hackPad.open = true;
		Door_Open(hackPad.args[2], 16);
		if (rikki != null) rikki.working = false;
		if (h != null) { h.barkCooldown = 0; h.Bark(hackPad.args[2] == TAG_DIV4 ? "$P6_RK_DONE1" : "$P6_RK_DONE2", true, rikki); }
		Console.PrintfEx(PRINT_NONOTIFY, "P6DBG Rikki opens door %d after %d s", hackPad.args[2], (tic - (cur != null ? cur.startTic : tic)) / 35);
		int t = hackPad.args[2];
		hackPad = null;
		// the rest of that crowd keeps coming no more; those up stay up
		if (cur != null) { cur.total = cur.spawned; }
		if (t == TAG_DIV2) stage = S_TOLIB;
		else if (t == TAG_DIV3) { stage = S_KEY3; SaveCPAt(74); }
		else stage = S_TOCHAMBER;
		if (t != TAG_DIV2 && t != TAG_DIV3) VrkDiary.Award("MAP07", "rikki2");      // DIARY (b11): the third division door
		SaveCP();
	}

	// =====================================================================================================
	// the bout: one round, fists only, a cartoon knock-out. He is never shot.
	// =====================================================================================================
	static int BoutStrength()
	{
		int sk = G_SkillPropertyInt(SKILLP_ACSReturn);
		return VrkPJJake.BossMaxFor(sk);
	}

	void StartBout()
	{
		stage = S_BOUT;
        S_ChangeMusic("VRBOSS");
        pmGuardsCalled=false; pmCarried=false; pmUseDown=false;
        for (int i=0;i<pmGuards.Size();i++) if (pmGuards[i]!=null) pmGuards[i].Destroy();
        pmGuards.Clear();
		VrkDiary.Watch("bout");      // DIARY (b11): a knock-out in the bout spoils it
		TakeKit();
        VrkJakePhoneSystem.Grant(Hero());
		boutHp = BoutStrength();
		if (pm != null) { pm.StartRound(boutHp); VrkJakePhoneSystem.BeginAttempt(Hero(), pm); pm.blocked = false; }
		if (bell != null) bell.Ring();
		SaveCP();
	}

	void PMHit(int dmg) { if (pm != null) boutHp = max(0, pm.roundHp); }

    void RoundOver(VrkP6PM who)
    {
        if (stage != S_BOUT || who == null) return;
        if (bell != null) bell.Ring();
        who.KnockDown();
        VrkDiary.Award("MAP07","bout"); VrkDiary.Unwatch("bout");
        BeginPMCarry();
    }

    void PMHalfHealth()
    {
        if (pmGuardsCalled) return;
        pmGuardsCalled = true;
        static const int xs[] = {640,1080,1472};
        static const int ys[] = {1320,1424,1152};
        for (int i=0;i<3;i++)
        {
            let g = VrkPMBoutGuard(Actor.Spawn("VrkPMBoutGuard",(xs[i],ys[i],0)));
            if (g == null) continue;
            pmGuards.Push(g); g.target = Hero(); g.SetStateLabel("See");
            if (pm != null && pm.authorityRemoved) g.StandDown();
        }
        Console.PrintfEx(PRINT_NONOTIFY,"VRKPM guards arrived count=%d",pmGuards.Size());
    }
    void PMStandDown()
    {
        for (int i=0;i<pmGuards.Size();i++) if (pmGuards[i] != null && pmGuards[i].health>0) pmGuards[i].StandDown();
    }
    void BeginPMCarry()
    {
        stage = S_PMCARRY; pmCarried = false; pmUseDown = false;
        PMStandDown();
        if (pm != null) { pm.bShootable=false; pm.bSolid=false; pm.bFriendly=true; pm.bInvisible=false; pm.target=null; }
        SaveCP();
        Console.PrintfEx(PRINT_NONOTIFY,"VRKPM carry ready");
    }
    void DropPM()
    {
        pmCarried = false;
        if (pm != null)
        {
            pm.bNoGravity=false; pm.bInvisible=false; pm.vel=(0,0,0); pm.SetStateLabel("Down");
            if (pm.pos.x>1600)
            {
                // Letting go over the open window is still a physical fall, never an unreachable quest body.
                pm.vel=(2,0,1); pm.SetStateLabel("Thrown");
                stage=S_PMTHROW; pmThrowTics=0; pmLandedAt=0;
                Console.PrintfEx(PRINT_NONOTIFY,"VRKPM released over window");
            }
        }
    }
    void PMEndingTick(PlayerPawn p)
    {
        if (pm == null || p == null) return;
        bool use = (p.player.cmd.buttons & BT_USE) != 0;
        bool pressed = use && !pmUseDown; pmUseDown = use;
        if (stage == S_PMCARRY)
        {
            if (!pmCarried)
            {
                if (pressed && p.Distance2D(pm)<96 && p.CheckSight(pm,SF_IGNOREVISIBILITY))
                {
                    pmCarried=true; pm.bNoGravity=true; pm.bSolid=false; pm.vel=(0,0,0);
                    pm.bInvisible = p.player.camera == p;
                    pm.SetStateLabel("Carried");
                    Console.PrintfEx(PRINT_NONOTIFY,"VRKPM scruff grabbed");
                }
                return;
            }
            pm.bInvisible = p.player.camera == p;
            Vector2 ahead = p.pos.xy+(cos(p.angle),sin(p.angle))*42;
            Vector2 step = ahead-pm.pos.xy;
            if (step.Length()>128) { DropPM(); return; }
            if (step.Length()>1)
            {
                if (step.Length()>8) step=step.Unit()*8;
                pm.TryMove(pm.pos.xy+step,true);
            }
            pm.SetZ(clamp(p.pos.z+12+sin(level.maptime*15)*2,pm.floorz,max(pm.floorz,pm.ceilingz-pm.height)));
            pm.angle=p.angle+180+sin(level.maptime*11)*5;
            pm.A_PMArt((level.maptime/8)%2);
            p.vel.xy *= 0.9;
            if (pressed)
            {
                Vector2 window=(1576,1312);
                if (p.pos.x>=1570 && (p.pos.xy-window).Length()<72 && abs(Actor.DeltaAngle(p.angle,0))<30
                    && pm.pos.x>=1540 && pm.pos.y>=1266 && pm.pos.y<=1358 && p.CheckSight(pm,SF_IGNOREVISIBILITY))
                {
                    pmCarried=false; pm.bNoGravity=false; pm.bInvisible=false; pm.vel=(6,0,5);
                    pm.SetStateLabel("Thrown"); stage=S_PMTHROW; pmThrowTics=0; pmLandedAt=0;
                    Console.PrintfEx(PRINT_NONOTIFY,"VRKPM window throw x=%.1f y=%.1f z=%.1f",pm.pos.x,pm.pos.y,pm.pos.z);
                }
                else DropPM();
            }
        }
        else if (stage == S_PMTHROW)
        {
            pmThrowTics++;
            p.angle=p.AngleTo(pm);
            p.pitch=clamp(atan2(p.pos.z+p.player.viewheight-pm.pos.z-16,max(1,p.Distance2D(pm))),-20,75);
            if (pmLandedAt==0 && pm.pos.x>1616 && pm.floorz < -128 && pm.pos.z<=pm.floorz+2)
            {
                pm.vel=(0,0,0); pm.SetStateLabel("Landed"); pmLandedAt=pmThrowTics;
                Console.PrintfEx(PRINT_NONOTIFY,"VRKPM landed alive hp=%d x=%.1f y=%.1f z=%.1f",pm.health,pm.pos.x,pm.pos.y,pm.pos.z);
            }
            if (pmLandedAt>0 && pmThrowTics-pmLandedAt>=70)
            {
                pmOwnFreeze=false; stage=S_PMWIN;
                S_ChangeMusic("VREND");
                let h=Main(); if (h!=null) h.StartScene('p6_windowwin');
            }
            else if (pmThrowTics>210 && pmLandedAt==0)
            {
                pmOwnFreeze=false; DropPM(); stage=S_PMCARRY;
                if (pm.pos.x>1600)
                {
                    // Recovery only if the outside landing never resolved. Never strand the quest actor.
                    pm.SetOrigin((1552,1312,0),false); pm.SetZ(pm.floorz); pm.ClearInterpolation();
                }
                Console.PrintfEx(PRINT_NONOTIFY,"VRKPM throw obstructed, retry available");
            }
        }
    }

	// =====================================================================================================
	// the desk (DESIGN_FINALE.md 3, under Chris's mini-game rule of 2 December, BUILDERS.md): a web mini-game through the
	// arcade bridge, VrkWebArcade.Start("desk", ""). Its result only chooses the Prime Minister's line after it. With
	// p6_deskweb 0 (the default until web/engine/arcade/desk.html exists) no page is opened and the scene plays on.
	// The bridge gives up by itself if no page answers (VrkWebArcade.TIMEOUT), and then the level carries on too.
	// =====================================================================================================
	void DeskStart()
	{
		let h = Main();
		stage = S_DESK;
		let cv = CVar.FindCVar("p6_deskweb");
		if (cv != null && cv.GetInt() > 0 && VrkMini.UseArcade() && !AutoOn())
		{
			deskArc = VrkWebArcade.Start("desk", "");
			Console.PrintfEx(PRINT_NONOTIFY, "P6DBG the desk: the web mini-game is asked for");
			return;
		}
		Console.PrintfEx(PRINT_NONOTIFY, "P6DBG the desk: no web page (p6_deskweb 0): the scene plays on");
		if (h != null) h.StartScene('p6_deskdone2');
	}

	void DeskTick()
	{
		if (deskArc == null) return;
		String r = deskArc.Result();
		if (r == "") return;
		let h = Main();
		bool noPage = deskArc.timedOut || r == "fair";      // dev30: the page says only good or bad (miss); fair = no page answered
		Console.PrintfEx(PRINT_NONOTIFY, "P6DBG the desk: the web mini-game says %s%s", r, noPage ? " (no page: the scene plays on)" : "");
		deskArc = null;
		if (h != null) h.StartScene(noPage ? 'p6_deskdone2' : (r == "good" ? 'p6_deskdone0' : 'p6_deskdone1'));
	}

	void ScreenTick()
	{
		if (scr == SCR_CHOICE) chTics++;
	}

	// =====================================================================================================
	// the last choice on the roof: two big buttons
	// =====================================================================================================
	void OpenChoice()
	{
		chCur = 0;
		chTics = 0;
		scr = SCR_CHOICE;
		if (AutoOn()) Choose(NextPick(0));
	}

	int NextPick(int dflt)
	{
		String s = CVar.FindCVar("p6_pick").GetString();
		if (pickIdx < s.Length()) { int v = s.ByteAt(pickIdx) - 48; pickIdx++; return v; }
		return dflt;
	}

	void Choose(int k)
	{
		if (scr != SCR_CHOICE || k < 0 || k > 1) return;
		scr = SCR_NONE;
		VrkDiary.Award("MAP07", k == 0 ? "takeit" : "leaveit");      // DIARY (b11)
		let h = Main();
		if (h != null) h.StartScene(k == 0 ? 'p6_take' : 'p6_leave');
	}

	// keys from InputProcess (ui) arrive here as network events: 0 SIGN / Take it, 1 BEAM / Leave it
	override void NetworkProcess(ConsoleEvent e)
	{
        if (e.Name == "vrkpm_probe")
        {
            let p = Hero();
            if (p != null && pm != null)
                Console.PrintfEx(PRINT_NONOTIFY,"VRKPM probe stage=%d boxing=%d hp=%d max=%d actorhp=%d playerhp=%d cheats=%d dist=%.1f bearing=%.1f angle=%.1f x=%.1f y=%.1f pmx=%.1f pmy=%.1f bruised=%d",
                    stage,pm.boxing,pm.roundHp,pm.maxRoundHp,pm.health,p.health,p.player.cheats,p.Distance2D(pm),p.AngleTo(pm),p.angle,p.pos.x,p.pos.y,pm.pos.x,pm.pos.y,pm.bruised);
            return;
        }
		if (!(e.Name ~== "p6_key")) return;
		int k = e.Args[0];
		if (scr == SCR_CHOICE) Choose(k);
	}

	override bool InputProcess(InputEvent e)
	{
		if (scr == SCR_NONE || e.Type != InputEvent.Type_KeyDown) return false;
		let vh = VrkHandler.Get();
		if (vh != null && vh.scActive) return false;
		int k = -1;
		switch (e.KeyScan)
		{
		case InputEvent.Key_Mouse1: case InputEvent.Key_LeftArrow: case 0x1e: case 0x02: k = 0; break;     // left click, Left, A, 1
		case InputEvent.Key_Mouse2: case InputEvent.Key_RightArrow: case 0x20: case 0x03: k = 1; break;    // right click, Right, D, 2
		}
		if (k < 0) return false;
		EventHandler.SendNetworkEvent("p6_key", k);
		return true;
	}

	// =====================================================================================================
	// test harness: +set p6_scene N (and p6_auto 1 to play everything by itself)
	//   1 the whole game from the arrival (MAP07, MAP08, MAP07 again, either ending by p6_pick: 0 take, 1 leave)
	//   4 the desk   5 the lawn   6 the rotunda   7 the Hall of Honour and Rikki's first door   8 the library hall
	//   9 the foyer, Rikki's third door      MAP08: 10 Question Period on (the whole chamber)   11 the Whip
	//   12 the Finance Critic   13 the House Leader   14 the wizard on the floor   15 the gallery   16 the Correction
	//   MAP07: 17 the bout   18 the roof, Take it   19 the roof, Leave it
	// p6_auto 2: one desk paper the wrong way. p6_aim: the beam result (default 2; -1 plays the real aiming mini-game).
	// p6_rate: tics between the harness's shots (default 18; higher lets the crowds build up). p6_maxalive: the cap.
	// =====================================================================================================
	static bool AutoOn() { let c = CVar.FindCVar("p6_auto"); return c != null && c.GetInt() > 0; }

	void RunTest(int n)
	{
		let h = Main();
		let p = Hero();
		Console.PrintfEx(PRINT_NONOTIFY, "P6DBG test scene %d on %s", n, Level.MapName);
		CVar.FindCVar("p6_scene").SetInt(0);          // once: the next map plays on from here
		switch (n)
		{
		case 1: h.StartScene('p6_arrive'); break;
		case 4: stage = S_TODESK; Door_Open(TAG_ADVISER, 64); PutAtSpot(63); h.StartScene('p6_deskintro'); break;
		case 5: SceneEnded('p6_deskdone0'); PutAtSpot(70); break;
		case 6: stage = S_TOROT; Door_Open(TAG_DIV1, 64); Put(240, 1800, 90); FollowersOn(); break;
		case 7: stage = S_HALL; Door_Open(TAG_ROTDOOR, 64); PutAtSpot(72); FollowersOn(); break;
		case 8: stage = S_TOLIB; Door_Open(TAG_DIV2, 64); Put(1180, 2128, 0); FollowersOn(); break;
		case 9: stage = S_KEY3; Door_Open(TAG_DIV3, 64); PutAtSpot(74); FollowersOn(); break;
		// MAP08
		case 10: h.StartScene('p6_qp'); break;
		case 11: if (speaker != null) speaker.Hide(true); StartFront(S_WHIP); break;
		case 12: if (speaker != null) speaker.Hide(true); StartFront(S_CRITIC); break;
		case 13: if (speaker != null) speaker.Hide(true); StartFront(S_HOUSE); break;
		case 14: if (speaker != null) speaker.Hide(true); SceneEnded('p6_boss'); break;
		case 15: if (speaker != null) speaker.Hide(true); SceneEnded('p6_gallery'); break;
		case 16: if (speaker != null) speaker.Hide(true); StartStage3(); break;
		// MAP07 after the chamber
		case 17: if (p != null) p.GiveInventory("VrkP6ChamberDone", 1); PlaceForBout(); h.StartScene('p6_bout'); break;
		case 18: stage = S_ROOF; PutAtSpot(62); h.StartScene('p6_take'); break;
		case 19: stage = S_ROOF; PutAtSpot(62); h.StartScene('p6_leave'); break;
		}
	}

	void FollowersOn()
	{
		let p = Hero();
		if (rikki != null) { rikki.following = true; rikki.CatchUp(p); }
		if (lexie != null) { lexie.following = true; lexie.CatchUp(p); }
	}

	// The harness plays: it walks (teleports) to each trigger, presses E where E is needed, keeps Vran alive, and
	// shoots the nearest enemy every p6_rate tics (the one nearest Rikki first while she works).
	void TestTick()
	{
		let p = Hero();
		let h = Main();
		if (p == null || h == null) return;
		if (p.health < 50 && p.health > 0 && CVar.FindCVar("p6_auto").GetInt() < 3) p.A_SetHealth(100);   // p6_auto 3: no healing (to test deaths)
		if (h.scActive || scr != SCR_NONE || h.koKind != 0) return;
		if (autoWait > 0) { autoWait--; return; }
		int rate = CVar.FindCVar("p6_rate").GetInt();
		if (rate <= 0) rate = 18;
		switch (stage)
		{
		case S_LOBBY: Put(512, 700, 90); autoWait = 20; return;
		case S_OFFICE: Put(512, 1000, 90); autoWait = 20; return;
		case S_TODESK: TalkTo(desk); autoWait = 20; return;
		case S_LAWN: if (cur == null) { PutAtSpot(70); autoWait = 20; return; } break;
		case S_TOROT: if (cur == null || cur.done) { Put(240, 1950, 90); autoWait = 20; return; } break;
		case S_HALL: case S_KEY2: case S_KEY3:
			if (cur == null || cur.done)
			{
				let k = KeypadFor(stage);
				if (k != null) { Put(k.pos.x - 60, k.pos.y - 50, 45); StartHack(k); autoWait = 10; return; }
			}
			break;
		case S_TOLIB: Put(1300, 2128, 0); autoWait = 20; return;
		case S_TOCHAMBER: Put(1470, 3100, 90); autoWait = 20; return;
		case S_ROOFGO: Put(576, 1600, 90); autoWait = 20; return;
		case S_BOSS2:
			if (tic % 105 == 0 && !clashPending) BeamsMeet(wiz);
			break;
		case S_BOSS3:
			if (!unmade && p.CountInv("VrkCorrectionCharge") > 0 && (tic % 105) == 0)
			{
				p.TakeInventory("VrkCorrectionCharge", 1);
				PutAtSpot(65);
				if (wiz != null) p.angle = p.AngleTo(wiz);
				CorrectionCast(p);
			}
			break;
		case S_BOUT:
			if (pm != null && pm.boxing && !pm.resting && (tic % 35) == 0) pm.DamageMobj(p, p, 14, 'Melee');
			return;
		}
		if ((tic % rate) != 0) return;
		// shoot: a boss now and then, otherwise the nearest enemy (nearest Rikki while she works)
		Actor centre = (hackPad != null && rikki != null) ? Actor(rikki) : Actor(p);
		VrkP6Foe best = null;
		double bd = 1e9;
		let it = ThinkerIterator.Create("VrkP6Foe");
		VrkP6Foe f;
		while ((f = VrkP6Foe(it.Next())) != null)
		{
			if (f.health <= 0 || f.bFriendly || !f.bShootable || f.bDormant) continue;
			double d = centre.Distance2D(f);
			if (f.bBoss) d += 600;            // the crowd first, the boss when it is thin
			if (d < bd) { bd = d; best = f; }
		}
		if (best == null) return;
		p.angle = p.AngleTo(best);
		p.pitch = 0;
		if (best.bBoss) best.DamageMobj(p, p, best is "VrkP6Wizard" ? 90 : 70, 'Explosion', DMG_EXPLOSION);
		else best.DamageMobj(p, p, 40, 'Hitscan');
	}

	// =====================================================================================================
	// drawing (ui). VrkHandler.RenderOverlay calls DrawScreen first (true: the screen covers the view), DrawOverStill
	// over our cutscene stills, and DrawAfter last (effects and the fight's own read-outs on top of everything).
	// Text rule (DESIGN_FINALE.md): nothing smaller than the dialogue text (VrkHandler.SpeechScale on the 'vpx'
	// lettering); mini-game labels at least twice that.
	// =====================================================================================================
	ui void Frame(int sw, int sh, out double px, out double py, out double pw, out double ph)
	{
		if (double(sw) / sh > 1.5) { ph = sh; pw = sh * 1.5; px = (sw - pw) / 2; py = 0; }
		else { pw = sw; ph = sw / 1.5; px = 0; py = (sh - ph) / 2; }
	}

	ui Font VF() { Font f = Font.GetFont('vpx'); return f != null ? f : NewSmallFont; }

	ui int DlgScale(int sh)
	{
		let vh = VrkHandler.Get();
		return vh != null ? vh.SpeechScale(sh) : max(1, int(sh / 480.0 + 0.5));   // dev25: was /600 (the pixel font a little bigger)
	}

	ui double TextW(String s, int sc) { return VF().StringWidth(s) * sc; }

	ui void BigText(String s, double x, double y, int sc, Color c, double a = 1.0, bool centre = true)
	{
		Font f = VF();
		if (centre) x -= f.StringWidth(s) * sc / 2;
		Screen.DrawText(f, Font.CR_UNTRANSLATED, floor(x + sc), floor(y + sc), s, DTA_Color, Color(255, 0, 0, 0), DTA_Alpha, a * 0.8, DTA_ScaleX, sc, DTA_ScaleY, sc);
		Screen.DrawText(f, Font.CR_UNTRANSLATED, floor(x), floor(y), s, DTA_Color, c, DTA_Alpha, a, DTA_ScaleX, sc, DTA_ScaleY, sc);
	}

	ui bool DrawScreen(RenderEvent e, int sw, int sh)
	{
		if (scr == SCR_NONE) return false;
		double px, py, pw, ph;
		Frame(sw, sh, px, py, pw, ph);
		Screen.Dim(0, 1.0, 0, 0, sw, sh);
		if (scr == SCR_CHOICE) { DrawChoice(sw, sh, px, py, pw, ph); return true; }
		return false;
	}

	ui void DrawOverStill(String still, double px, double py, double pw, double ph)
	{
		let vh = VrkHandler.Get();
		if (still == "P6DSKB")
		{
			if (pmIn && vh != null)
				TalkingHead(px + pw * 0.03, py + ph * 0.04, pw * 0.22, vh.scSpeaker == "TRUDEAU" && !vh.LineDone(), 3);
		}
		else if (still == "P6CSOFF")
		{
			bool talking = vh != null && vh.scSpeaker == "TRUDEAU" && !vh.LineDone();
			TalkingHead(px + pw * 0.70, py + ph * 0.50, pw * 0.26, talking, sleeve ? 1 : 0);
		}
	}

	// A framed portrait whose mouth goes closed, half, open while its line is coming out.
	ui void TalkingHead(double x, double y, double w, bool talking, int idle)
	{
		static const int flap[] = { 0, 1, 2, 1, 2, 0, 1, 2 };
		int f = idle;
		if (talking) f = flap[(level.maptime / 3) % 8];
		double hgt = w * 0.99;
		double b = max(3.0, w * 0.05);
		Screen.Dim(0x6A4A18, 1.0, int(x - b), int(y - b), int(w + 2 * b), int(hgt + 2 * b));
		Screen.Dim(0xD9B25A, 1.0, int(x - b * 0.6), int(y - b * 0.6), int(w + b * 1.2), int(hgt + b * 1.2));
		Screen.Dim(0x2A1A12, 1.0, int(x), int(y), int(w), int(hgt));
		Pic("P6PF" .. f, x, y, w, hgt, 1.0);
	}

	ui void Pic(String name, double x, double y, double w, double h, double a)
	{
		TextureID t = TexMan.CheckForTexture(name, TexMan.Type_Any);
		if (!t.IsValid()) return;
		Screen.DrawTexture(t, false, x, y, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_Alpha, a, DTA_TopOffset, 0, DTA_LeftOffset, 0);
	}

	// a picture at its own proportions, fitted to a width
	ui double PicW(String name, double cx, double cy, double w, double a)
	{
		TextureID t = TexMan.CheckForTexture(name, TexMan.Type_Any);
		if (!t.IsValid()) return 0;
		Vector2 sz = TexMan.GetScaledSize(t);
		double h = w * sz.y / max(1.0, sz.x);
		Screen.DrawTexture(t, false, cx - w / 2, cy - h / 2, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_Alpha, a, DTA_TopOffset, 0, DTA_LeftOffset, 0);
		return h;
	}

	// ---- the last choice: two big buttons over the roof
	ui void DrawChoice(int sw, int sh, double px, double py, double pw, double ph)
	{
		Pic("P6CSROF", px, py, pw, ph, 0.55);
		int big = 2 * DlgScale(sh) + 1;
		int dlg = DlgScale(sh);
		Font f = VF();
		BrokenLines tl = f.BreakLines(StringTable.Localize("$P6_CHOICE_LAST"), int(pw * 0.8 / big));
		double lh = f.GetHeight() * big * 1.15;
		for (int i = 0; i < tl.Count(); i++) BigText(tl.StringAt(i), px + pw * 0.5, py + ph * 0.18 + i * lh, big, Color(255, 0xF0, 0xD0, 0x70));
		let vh = VrkHandler.Get();
		for (int k = 0; k < 2; k++)
		{
			String t = StringTable.Localize(k == 0 ? "$P6_CHOICE_TAKE" : "$P6_CHOICE_LEAVE");
			double bw = pw * 0.36, bh = f.GetHeight() * big * 2.4;
			double bx = px + pw * (k == 0 ? 0.27 : 0.73) - bw / 2, by = py + ph * 0.58;
			if (vh != null) vh.FlatBox(bx, by, bw, bh, k == 1, 0.95);
			BigText(t, bx + bw / 2, by + (bh - f.GetHeight() * big) / 2, big, k == 0 ? Color(255, 0x30, 0x24, 0x18) : Color(255, 0xFB, 0xF5, 0xE6), 1.0);
			BigText(StringTable.Localize(k == 0 ? "$P6_DESK_KSIGN" : "$P6_DESK_KBEAM"), bx + bw / 2, by + bh + 6, dlg, Color(255, 0xFB, 0xF5, 0xE6));
		}
	}

	ui void DrawAfter(RenderEvent e, int sw, int sh)
	{
		let vh = VrkHandler.Get();
		bool scene = vh != null && vh.scActive;
		int dlg = DlgScale(sh) + 1;                      // the fight's read-outs: a step above the dialogue lettering
		Font f = VF();
		double fh = f.GetHeight() * dlg;
		// stage three: the room dark and red
		if (stage == S_BOSS3 && !scene) Screen.Dim(0x600000, 0.18, 0, 0, sw, sh);
		// Rikki at the keypad: her bar, and the number on the door (2x lettering)
		if (hackPad != null && !hackPad.open && !scene)
		{
			double frac = clamp(hackProg / double(max(1, hackNeed)), 0.0, 1.0);
			int pct = int(frac * 100);
			double w = sw * 0.27, hgt = fh * 0.65, x = sw * 0.70, y = (vh != null ? vh.ViewBottom(sh) : sh * 0.84) - fh * 1.4;
			Screen.Dim(0x101014, 0.9, int(x - 4), int(y - fh * 1.5 - 4), int(w + 8), int(hgt + fh * 1.5 + 8));
			Screen.Dim(hackJostled ? 0xC04030 : 0x40D070, 1.0, int(x), int(y), int(w * frac), int(hgt));
			// dev23: Rikki's laptop as drawn (UI_HACK frame) at the left end of her bar
			double lh = hgt + fh * 1.5 + 8, lw = lh * VrkUiPic.Aspect("UIHACKF");
			VrkUiPic.Draw("UIHACKF", x - 8 - lw, y - fh * 1.5 - 4, lw, lh, 0.97);
			String what = hackJostled ? StringTable.Localize("$P6_HACK_STOPPED") : String.Format("%s %d%%", StringTable.Localize("$P6_HACK_RIKKI"), pct);
			BigText(what, x + w / 2, y - fh * 1.3, dlg, hackJostled ? Color(255, 255, 110, 90) : Color(255, 140, 255, 160));
			Vector2 at; bool front;
			[at, front] = vh.Project(e, hackPad.pos + (0, 0, 70), sw, sh);
			if (front) BigText(String.Format("%d%%", pct), at.x, at.y - fh * 2, dlg * 2, Color(255, 120, 255, 140));
		}
        if (stage == S_BOUT && pm != null && pm.boxing && !pm.resting && !scene)
        {
            double mw = sw*0.54, mx = sw*0.405, my = sh*0.11, ms = mw/320.0;
            int scale = max(1,int(sh/600.0)); double line = f.GetHeight()*scale;
            VrkUiPic.Draw("PMMETER",mx,my,mw,48*ms,0.98);
            String title = pm.authorityRemoved ? "JUSTIN - NO LONGER PRIME MINISTER" : (pm.bruised ? "BRUISED" : "");
            if (title.Length()>0) BigText(title,mx+mw/2,my-line*1.5,scale,Color(255,240,208,112));
            if (pm.authorityRemoved)
            {
                Screen.Dim(0x21150C,1.0,int(mx+80*ms),int(my+10*ms),int(160*ms),int(13*ms));
                BigText("JUSTIN",mx+mw/2,my+16.5*ms-line/2,scale,Color(255,240,208,112));
            }
            double tx = mx+48*ms, ty = my+27*ms, tw = 224*ms, th = 6*ms;
            Screen.Dim(0x201818,0.95,int(tx),int(ty),int(tw),int(th));
            Screen.Dim(pm.bruised ? 0xB74B3D : 0xC59B45,1.0,int(tx),int(ty),int(tw*clamp(pm.roundHp/double(max(1,pm.maxRoundHp)),0.0,1.0)),int(th));
            BigText(String.Format("%d / %d",max(0,pm.roundHp),max(1,pm.maxRoundHp)),mx+mw/2,ty+(th-line)/2,scale,Color(255,251,245,230));
            BigText("FISTS: RELEASE CLICK TO PUNCH",mx+mw/2,my+48*ms+4,scale,Color(255,251,245,230));
            String timing = level.maptime < pm.exposedUntil ? "COUNTER NOW: DOUBLE DAMAGE" :
                (pm.pos.z > pm.floorz+8 ? "FLYING KICK: KEEP MOVING" : "SIDESTEP THE LEAP. HIT AS HE LANDS.");
            BigText(timing,mx+mw/2,my+48*ms+line*1.3+4,scale,Color(255,240,208,112));
        }
        if (stage == S_PMCARRY && !scene)
        {
            String instruction = pmCarried ? "BRING HIM TO THE WINDOW. E: THROW / RELEASE" : "E NEAR JUSTIN: GRAB HIS SCRUFF";
            BigText(instruction,sw*0.5,sh*0.21,max(1,int(sh/600.0)),Color(255,240,208,112));
            if (pmCarried && pm != null && players[consoleplayer].camera == players[consoleplayer].mo)
            {
                String pic=(pm.authorityRemoved ? "PMSCRC" : "PMSCRF") .. ((level.maptime/6)%4);
                VrkUiPic.Draw(pic,sw*0.22,sh*0.36,sw*0.56,sh*0.5,1.0);
            }
        }
		// a boss bar at the top: the name, the health; in stage three his wards
		Actor b = boss;
		if ((stage >= S_BOSS1 && stage <= S_BOSS3) || (stage >= S_BOSS1 + 100 && stage <= S_BOSS3 + 100)) b = wiz;
		let bb = VrkP6Boss(b);
		if (bb != null && bb.health > 0 && !bb.bDormant && !scene && bb.bossKey.Length() > 0)
		{
			double w = sw * 0.54, x = sw * 0.405, y = sh * 0.035 + fh * 1.4;       // clear of the objective plaque (top left)
			String bossLabel = StringTable.Localize(bb.bossKey);
			double bossScale = min(double(dlg), w / max(1, f.StringWidth(bossLabel)));
			Screen.DrawText(f, Font.CR_UNTRANSLATED, x + (w - f.StringWidth(bossLabel) * bossScale) / 2, y - fh * 1.4, bossLabel, DTA_ScaleX, bossScale, DTA_ScaleY, bossScale, DTA_Color, Color(255, 0xF0, 0xD0, 0x70));
			Screen.Dim(0x100808, 0.9, int(x - 3), int(y - 3), int(w + 6), int(fh * 0.8 + 6));
			if (stage == S_BOSS3 && wiz != null)
			{
				for (int k = 0; k < 3; k++)
				{
					double cw = (w - 20) / 3;
					Screen.Dim(k < wiz.wards ? 0xD02020 : 0x302020, 1.0, int(x + k * (cw + 10)), int(y), int(cw), int(fh * 0.8));
				}
			}
			else Screen.Dim(0xC01818, 1.0, int(x), int(y), int(w * clamp(bb.health / double(max(1, bb.maxHp)), 0.0, 1.0)), int(fh * 0.8));
		}
		// the stand-in status panel (only while the stand-ins are in: the core has its own status bar)
		String standinName = "VrkP6FocusRegen";
		Class<Actor> standin = standinName;
		let p = players[consoleplayer].mo;
		if (standin != null && p != null && !scene && scr == SCR_NONE && stage != S_BOUT && (vh == null || vh.koKind == 0))
		{
			double bottom = vh != null ? vh.ViewBottom(sh) : sh;
			double x = sw - fh * 0.8;
			double y = bottom - fh * 3.6;
			let w = p.player != null ? p.player.ReadyWeapon : null;
			if (w != null)
			{
				String t = w.GetTag();
				Inventory am = w.Ammo1;
				if (am != null) t = t .. "  " .. am.Amount;
				BigText(t, x - TextW(t, dlg), y, dlg, Color(255, 0xFB, 0xF5, 0xE6), 1.0, false);
			}
			int focus = p.CountInv("VrkFocus");
			double bw = sw * 0.18, bx = x - bw;
			Screen.Dim(0x101018, 0.85, int(bx - 2), int(y + fh * 1.3 - 2), int(bw + 4), int(fh * 0.7 + 4));
			Screen.Dim(0x5AA0FF, 1.0, int(bx), int(y + fh * 1.3), int(bw * focus / 100.0), int(fh * 0.7));
			String ft = String.Format("FOCUS %d   CORRECTION %d", focus, p.CountInv("VrkCorrectionCharge"));
			BigText(ft, x - TextW(ft, dlg), y + fh * 2.2, dlg, Color(255, 0xB8, 0xDC, 0xFF), 1.0, false);
		}
		// the Correction: a ripple across the whole screen
		if (rippleTics > 0)
		{
			double t = 1.0 - rippleTics / 70.0;
			for (int k = 0; k < 3; k++)
			{
				double tt = t - k * 0.18;
				if (tt <= 0) continue;
				double r = tt * max(sw, sh) * 1.2;
				Pic("P6RP" .. (k % 4), sw / 2 - r / 2, sh / 2 - r / 2, r, r, (1.0 - tt) * 0.9);
			}
			Screen.Dim(0xB8DCFF, 0.25 * (1.0 - t), 0, 0, sw, sh);
		}
		// the unmaking: a tear in the air, black and dark red
		if (unmadeTics > 0)
		{
			int k = clamp((90 - unmadeTics) / 12, 0, 3);
			double s = min(sw, sh) * (0.4 + (90 - unmadeTics) / 90.0);
			Pic("P6UN" .. k, sw / 2 - s / 2, sh / 2 - s / 2, s, s, min(1.0, unmadeTics / 30.0));
		}
		if (flashTics > 0) Screen.Dim(0xB8DCFF, flashTics / 25.0, 0, 0, sw, sh);
		// stand-in for dev2's purity gauge: it empties
		if (purityTics > 0)
		{
			double w = fh, h = sh * 0.5, x = sw - w - fh, y = sh * 0.2;
			double frac = clamp((purityTics - 20) / 85.0, 0.0, 1.0);
			Screen.Dim(0x101018, 0.9, int(x - 3), int(y - 3), int(w + 6), int(h + 6));
			Screen.Dim(0xE8F4FF, 1.0, int(x), int(y + h * (1 - frac)), int(w), int(h * frac));
			BigText(StringTable.Localize("$P6_PURITY"), x + w / 2 - TextW(StringTable.Localize("$P6_PURITY"), dlg) / 2 - fh, y + h + fh * 0.5, dlg, Color(255, 0xFB, 0xF5, 0xE6), 1.0, false);
		}
	}
}
