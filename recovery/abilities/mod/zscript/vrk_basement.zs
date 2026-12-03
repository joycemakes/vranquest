// The Doom pass (dev12; DESIGN_COMBAT.md section 3): the Basement (MAP12), where Vran learns magic. One teacher, one
// school, one place: Jake teaches, the Punany Programme is the school, Jake's basement is where it happens.
// A small room: the camp bed, the weights bench, the wall of printed emails, the training range with dummies that
// take hits and stand up again, Jake, the Programme sheet on the wall (E: every spell, its rank and kills to the next
// rank), and the door (E: the travel map, or on to the next level if the level before set one).
//
// Each visit (1 after The Gathering: Ember; 2 before Quebec: the cloak and the Oak Staff, then Storm; 3 before
// Toronto: The Word; 4 before Ottawa: the Archmage's robes, then The Correction):
//   Jake's opening (and his word on any spell that ranked up since the last visit), the ceremony if there is one,
//   then his drill on the dummies (VrkDrill: he names it, the key is on screen, it cannot be failed), then free
//   practice for as long as the player likes.
//
// FOR A LEVEL BUILDER
//   VrkBasement.Visit("MAP05");         // end your level into the Basement; its door then goes on to MAP05
//   VrkBasement.Visit("MAP05", 2);      // ... and force which visit it is (else it follows the story: vrk_done)
//   VrkDrill.Begin("ice");              // Jake's drill anywhere (Scandinavia's Ice Bolt): scenes 'dp_drill_<id>'
//                                       // and 'dp_drill_<id>_done' if they exist, else his generic lines; it grants
//                                       // the spell, puts it in his hand, and is done after three casts or hits.
//   VrkDrill.Running()                  // true while a drill is on
//
// The test arena DPARENA is here too (VrkDPArenaChapter): see its header.

class VrkBasement play
{
	static void Visit(String nextMap, int visit = 0)
	{
		let n = CVar.FindCVar("dp_next");
		if (n != null) n.SetString(nextMap);
		if (visit > 0) { let v = CVar.FindCVar("dp_visit"); if (v != null) v.SetInt(visit); }
		let bk = VrkSpells.BookMake(players[0].mo);     // B8: carried on the player into MAP12 (see VrkSpellBook.b8Next)
		if (bk != null) { bk.b8Next = nextMap; bk.b8Visit = visit; }
		Console.PrintfEx(PRINT_NONOTIFY, "VRKDP to the Basement (then %s)", nextMap);
		Level.ChangeLevel("MAP12", 0, CHANGELEVEL_NOINTERMISSION);
	}

	// which visit this is: forced by dp_visit, else from the story so far (vrk_done), never less than the last one
	static int WhichVisit(Actor p)
	{
		int forced = VrkDPHandler.CVarInt("dp_visit");
		if (forced > 0) return clamp(forced, 1, 4);
		let dc = CVar.FindCVar("vrk_done");
		String done = dc != null ? dc.GetString() : "";
		int v = 1;
		if (done.IndexOf("MAP11") >= 0) v = 2;
		if (done.IndexOf("MAP05") >= 0) v = 3;
		if (done.IndexOf("MAP06") >= 0) v = 4;
		let b = VrkSpells.Book(p);
		if (b != null) v = max(v, min(b.visits, 4));
		return v;
	}

	static String SpellFor(int visit)
	{
		static const String s[] = { "ember", "storm", "word", "correction" };
		return s[clamp(visit, 1, 4) - 1];
	}

	// the chapter for our maps (one hook line in VrkExt.Loaded)
	static VrkChapter ChapterFor(String map)
	{
		if (map ~== "MAP12") return new("VrkBasementChapter");
		if (map ~== "DPARENA") return new("VrkDPArenaChapter");
		return null;
	}
}

// ================================================================= Jake's drill (reusable in any level)
class VrkDrill play
{
	const P_SCENE = 0;      // Jake names the spell
	const P_WAIT = 1;       // waiting for that scene to end
	const P_LIVE = 2;       // the key on screen; cast it at the dummies
	const P_DONE_SCENE = 3;
	const P_OVER = 4;

	int spell;
	int phase;
	int tics;
	int casts0, hits0;
	bool scenes;

	static VrkDrill Begin(String id)
	{
		let h = VrkDPHandler.Get();
		int i = VrkSpells.IndexOf(id);
		if (h == null || i < 0) return null;
		let d = new("VrkDrill");
		d.spell = i;
		d.phase = P_SCENE;
		h.drill = d;
		Console.PrintfEx(PRINT_NONOTIFY, "VRKDP drill %s begins", id);
		return d;
	}

	static clearscope bool Running()
	{
		let h = VrkDPHandler.Get();
		return h != null && h.drill != null;
	}

	clearscope bool Live() const { return phase == P_LIVE; }
	clearscope bool Finished() const { return phase == P_OVER; }

	Name SceneName(bool done)
	{
		String id = VrkSpells.Id(spell);
		Array<String> probe;
		VrkDPScripts.Get(Name("dp_drill_" .. id), probe);
		String base = probe.Size() > 0 ? "dp_drill_" .. id : "dp_drill_any";
		return Name(done ? base .. "_done" : base);
	}

	void Tick(PlayerPawn p)
	{
		let vh = VrkHandler.Get();
		bool canScene = vh != null && vh.ext != null;
		switch (phase)
		{
		case P_SCENE:
			if (canScene && vh.scActive) return;                     // something else is being said: wait
			if (canScene) vh.StartScene(SceneName(false));
			phase = P_WAIT;
			return;
		case P_WAIT:
			if (canScene && vh.scActive) return;
			{
				VrkSpells.Grant(p, VrkSpells.Id(spell), true);
				let b = VrkSpells.Book(p);
				casts0 = b != null ? b.casts[spell] : 0;
				hits0 = b != null ? b.hits[spell] : 0;
				let f = p.FindInventory("VrkFocus");
				if (f != null) f.Amount = f.MaxAmount;
				if (spell == 6 && b != null) b.corrections = max(b.corrections, 1);
				phase = P_LIVE;
				tics = 0;
				Console.PrintfEx(PRINT_NONOTIFY, "VRKDP drill %s live", VrkSpells.Id(spell));
			}
			return;
		case P_LIVE:
		{
			tics++;
			let b = VrkSpells.Book(p);
			int c = b != null ? b.casts[spell] - casts0 : 0;
			int hh = b != null ? b.hits[spell] - hits0 : 0;
			// it cannot be failed: three casts or three hits, or 25 seconds whatever happens
			bool firing = p.player != null && (p.player.cmd.buttons & BT_ATTACK);
			if (((c >= 3 || hh >= 3) && !firing && tics > 35) || tics > 35 * 25)
			{
				Console.PrintfEx(PRINT_NONOTIFY, "VRKDP drill %s done (casts %d, hits %d, %d s)", VrkSpells.Id(spell), c, hh, tics / 35);
				if (canScene) vh.StartScene(SceneName(true));
				phase = P_DONE_SCENE;
			}
			return;
		}
		case P_DONE_SCENE:
			if (canScene && vh.scActive) return;
			phase = P_OVER;
			return;
		}
	}

	// the prompt while it is live: the spell's name, the key, and how many of three
	ui void Render(int sw, int sh)
	{
		if (phase != P_LIVE) return;
		let p = players[consoleplayer].mo;
		let b = VrkSpells.Book(p);
		int c = b != null ? max(b.casts[spell] - casts0, b.hits[spell] - hits0) : 0;
		String title = VrkSpells.Title(spell).MakeUpper();
		String how = StringTable.Localize(spell == 0 ? "$DP_DRILL_KEY_SPARK" : (spell == 5 ? "$DP_DRILL_KEY_TK" : "$DP_DRILL_KEY"));
		String cnt = String.Format(StringTable.Localize("$DP_DRILL_COUNT"), min(c, 3));
		int sc = max(1, sh / 300);
		double y = sh * 0.16;
		Screen.Dim(0x000000, 0.5, 0, int(y - 6 * sc), sw, int(BigFont.GetHeight() * sc + NewSmallFont.GetHeight() * sc * 2 + 16 * sc));
		Screen.DrawText(BigFont, Font.CR_LIGHTBLUE, (sw - BigFont.StringWidth(title) * sc) / 2, y, title, DTA_ScaleX, sc, DTA_ScaleY, sc);
		y += BigFont.GetHeight() * sc + 2 * sc;
		Screen.DrawText(NewSmallFont, Font.CR_GOLD, (sw - NewSmallFont.StringWidth(how) * sc) / 2, y, how, DTA_ScaleX, sc, DTA_ScaleY, sc);
		y += NewSmallFont.GetHeight() * sc;
		Screen.DrawText(NewSmallFont, Font.CR_WHITE, (sw - NewSmallFont.StringWidth(cnt) * sc) / 2, y, cnt, DTA_ScaleX, sc, DTA_ScaleY, sc);
	}
}

// ================================================================= the Basement's people and things
class VrkDPJake : Actor
{
	int shout;
	Default
	{
		Radius 16;
		Height 56;
		Mass 1000;
		+SOLID
		+DONTTHRUST
		+FORCEXYBILLBOARD
		+NOTARGET
		Scale 0.5;
		Tag "Jake";
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen() && shout <= 0) return;
		let p = players[0].mo;
		if (p != null && Distance2D(p) < 900) angle = AngleTo(p);
		if (shout > 0)
		{
			shout--;
			if (sprite != GetSpriteIndex("P3JK")) { sprite = GetSpriteIndex("P3JK"); frame = 6; }
		}
		else if (sprite != GetSpriteIndex("DPJT")) { sprite = GetSpriteIndex("DPJT"); frame = 0; }
	}
	States
	{
	Spawn:
		DPJT A -1;
		Stop;
	Shouting:
		P3JK G -1;
		Stop;
	}
}

// a training dummy: takes every hit, leans over when struck, is knocked to bits after enough, and stands up again
class VrkDummy : Actor
{
	int hitTics, downTics, taken;
	Default
	{
		Health 1000;
		Radius 14;
		Height 52;
		Mass 100000;
		+SHOOTABLE
		+SOLID
		+NOBLOOD
		+DONTTHRUST
		+FORCEXYBILLBOARD
		+NOTARGET
		Scale 0.5;
		Tag "$DP_TAG_DUMMY";
	}
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (downTics > 0) return 0;
		damage = min(damage, health - 1);
		if (damage <= 0) return 0;
		int r = Super.DamageMobj(inflictor, source, damage, mod, flags | DMG_THRUSTLESS, angle);
		taken += damage;
		hitTics = 8;
		if (taken >= 240) { downTics = 35 * 3; A_StartSound("dp/dummy_break", CHAN_BODY); }
		else A_StartSound("dp/dummy_hit", CHAN_BODY, CHANF_DEFAULT, 0.7);
		return r;
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen()) return;
		if (hitTics > 0) hitTics--;
		if (downTics > 0 && --downTics == 0) { taken = 0; A_SetHealth(1000); }
		frame = downTics > 0 ? 2 : (hitTics > 0 ? 1 : 0);
		vel.xy = (0, 0);
	}
	States
	{
	Spawn:
		DPDU A -1;
		Stop;
	}
}

// args[0]: 0 camp bed, 1 weights bench, 2 the wall of printed emails, 3 the Programme sheet (2 and 3 hang on a wall:
// put them one unit off it, facing into the room)
class VrkDPProp : Actor
{
	Default
	{
		Radius 20;
		Height 32;
		+FORCEXYBILLBOARD
		Scale 0.5;
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		int k = clamp(args[0], 0, 3);
		frame = k;
		if (k <= 1)
		{
			bSolid = true;
			A_SetSize(k == 0 ? 28 : 22, 30);
		}
		else
		{
			bForceXYBillboard = false;
			bWallSprite = true;
			bNoGravity = true;
			SetZ(floorz + (k == 2 ? 30 : 36));
			A_SetSize(20, 40);
			A_SetScale(k == 2 ? 0.75 : 0.55);
		}
	}
	States
	{
	Spawn:
		DPBP A -1;
		Stop;
	}
}

// what E on the door means (it stands in front of the door texture)
class VrkDPDoor : Actor
{
	Default
	{
		Radius 8;
		Height 56;
		+NOGRAVITY
	}
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}
}

// ================================================================= the Basement itself
class VrkBasementChapter : VrkChapter
{
	const S_ARRIVE = 0;
	const S_CEREMONY = 1;
	const S_DRILL = 2;
	const S_FREE = 3;

	int visit;
	String door8;          // B8: where the door goes (from the book at arrival; else the dp_next CVar)
	int step;
	VrkDPJake jake;
	Actor door, sheet, emails, bed, weights;
	bool sheetOpen;
	int sheetTics;
	int bt, btTics;

	static VrkBasementChapter Get()
	{
		let h = VrkHandler.Get();
		if (h == null || h.ext == null) return null;
		return VrkBasementChapter(h.ext.chapter);
	}

	override void Start(bool restored)
	{
		FindActors();
		if (restored) return;
		let p = h.Hero();
		visit = VrkBasement.WhichVisit(p);
		{ let fv = CVar.FindCVar("dp_visit"); if (fv != null && fv.GetInt() > 0) fv.SetInt(0); }   // B8: used once, so a later visit follows the story
		let bk = VrkSpells.Book(p);
		if (bk != null && bk.b8Visit > 0) { visit = clamp(bk.b8Visit, 1, 4); bk.b8Visit = 0; }       // B8: the level that sent him here said which
		if (bk != null && bk.b8Next.Length() > 0) { door8 = bk.b8Next; bk.b8Next = ""; }
		else door8 = CVar.FindCVar("dp_next").GetString();
		bt =VrkDPHandler.CVarInt("dp_bt");
		Console.PrintfEx(PRINT_NONOTIFY, "VRKDP basement visit %d (next %s)", visit, door8);
		step = S_ARRIVE;
		h.StartScene(Name("dp_b_arrive" .. visit));
	}

	void FindActors()
	{
		jake = VrkDPJake(h.FindClass("VrkDPJake"));
		door = h.FindClass("VrkDPDoor");
		let it = ThinkerIterator.Create("VrkDPProp");
		VrkDPProp pr;
		while ((pr = VrkDPProp(it.Next())) != null)
		{
			if (pr.args[0] == 0) bed = pr;
			else if (pr.args[0] == 1) weights = pr;
			else if (pr.args[0] == 2) emails = pr;
			else sheet = pr;
		}
	}

	override void SceneEnded(Name id)
	{
		let p = h.Hero();
		let b = VrkSpells.Book(p);
		String s = id;
		if (s.Left(11) == "dp_b_arrive")
		{
			if (visit == 2) { step = S_CEREMONY; h.StartScene('b8_b_cloakhave'); return; }   // B8: Part 3 gave the cloak in the forest: one line, then the Storm drill
			if (visit == 4 && (b == null || b.robe < 2)) { step = S_CEREMONY; h.StartScene('dp_b_robes'); return; }
			BeginDrill();
			return;
		}
		if (id == 'dp_b_cloak' || id == 'dp_b_robes' || id == 'b8_b_cloakhave') { BeginDrill(); return; }
	}

	void BeginDrill()
	{
		let p = h.Hero();
		String sp = VrkBasement.SpellFor(visit);
		step = S_DRILL;
		if (VrkSpells.Has(p, sp)) { Free(); return; }        // known already: straight to practice
		VrkDrill.Begin(sp);
	}

	void Free()
	{
		step = S_FREE;
		let b = VrkSpells.BookMake(h.Hero());
		if (b != null) b.visits = max(b.visits, visit);
		Console.PrintfEx(PRINT_NONOTIFY, "VRKDP basement visit %d: free practice", visit);
	}

	override void EveryTick()
	{
		if (jake != null && h.scActive && h.scSpeaker == "JAKE") jake.shout = 6;   // he shouts while he talks
	}

	override void Tick(PlayerPawn p)
	{
		if (step == S_DRILL && !VrkDrill.Running()) Free();
		if (sheetOpen)
		{
			sheetTics++;
			if (sheet == null || p.Distance2D(sheet) > 200 || sheetTics > 35 * 20) sheetOpen = false;
		}
		TestTick2(p);
	}

	// dp_bt (tests): 2 opens the Programme sheet once free; 3 then leaves by the door
	void TestTick2(PlayerPawn p)
	{
		if (bt <= 0 || step != S_FREE) return;
		btTics++;
		if (bt >= 2 && btTics == 30 && sheet != null)                 // stand in front of the sheet (the bot wanders)
		{
			let bc = CVar.FindCVar("dp_bot"); if (bc != null) bc.SetInt(0);
			p.SetOrigin((sheet.pos.x - 120, sheet.pos.y, p.floorz), false);
			p.angle = 0;
			p.pitch = 0;
		}
		if (bt >= 2 && btTics == 35 && sheet != null) { sheetOpen = true; sheetTics = 0; Console.PrintfEx(PRINT_NONOTIFY, "VRKDP test: the Programme sheet open"); }
		if (bt >= 3 && btTics == 35 * 4) { sheetOpen = false; Leave(); }
	}

	override Actor Talkable(PlayerPawn p)
	{
		Array<Actor> cands;
		cands.Push(jake); cands.Push(door); cands.Push(sheet); cands.Push(emails); cands.Push(bed); cands.Push(weights);
		Actor best = null;
		double bd = 1e9;
		for (int i = 0; i < cands.Size(); i++)
		{
			Actor a = cands[i];
			if (a == null) continue;
			double d = p.Distance2D(a) - a.radius;
			double reach = (a == sheet || a == emails) ? 150 : 110;
			if (d > reach || d > bd) continue;
			if (abs(Actor.DeltaAngle(p.angle, p.AngleTo(a))) > 45) continue;
			best = a; bd = d;
		}
		return best;
	}

	override bool TalkTo(Actor who)
	{
		if (who == null || h.scActive) return false;
		if (who == door) { Leave(); return true; }
		if (who == sheet) { sheetOpen = !sheetOpen; sheetTics = 0; return true; }
		if (who == emails) VrkDiary.Award("MAP12", "emails");      // DIARY (b11)
		if (who == emails) { h.ShowLook("$DP_LOOK_EMAILS"); return true; }
		if (who == bed) { h.ShowLook("$DP_LOOK_BED"); return true; }
		if (who == weights) { h.ShowLook("$DP_LOOK_WEIGHTS"); return true; }
		if (who == jake)
		{
			if (step == S_DRILL) return true;
			h.StartScene(Name("dp_b_jake" .. random(1, 4)));
			return true;
		}
		return false;
	}

	void Leave()
	{
		if (step < S_FREE)
		{
			h.barkCooldown = 0;
			h.Bark("$DP_J_NOTYET", true, jake);
			return;
		}
		let n = CVar.FindCVar("dp_next");
		String next = door8.Length() > 0 ? door8 : (n != null ? n.GetString() : "");    // B8: door8 first (set at arrival)
		let v = CVar.FindCVar("dp_visit");
		if (v != null) v.SetInt(0);
		if (next.Length() > 0)
		{
			door8 = "";
			if (n != null) n.SetString("");
			Console.PrintfEx(PRINT_NONOTIFY, "VRKDP basement door: on to %s", next);
			if (VrkB22Route.Request(next)) return;          // dev22: by the automatic travel map
			Level.ChangeLevel(next, 0, CHANGELEVEL_NOINTERMISSION);
			return;
		}
		Console.PrintfEx(PRINT_NONOTIFY, "VRKDP basement door: the travel map");
		h.StartScene('dp_b_leave');
	}

	override String Prompt(Actor a) const
	{
		if (a == null) return "";
		if (a is "VrkDPDoor") return StringTable.Localize("$DP_PROMPT_DOOR");
		if (a is "VrkDPJake") return StringTable.Localize("$VRK_PROMPT_TALK");
		if (a is "VrkDPProp")
		{
			static const String k[] = { "$DP_PROMPT_BED", "$DP_PROMPT_WEIGHTS", "$DP_PROMPT_EMAILS", "$DP_PROMPT_SHEET" };
			return StringTable.Localize(k[clamp(a.args[0], 0, 3)]);
		}
		return "";
	}

	override Actor Speaker(String who)
	{
		if (who == "JAKE") return jake;
		return null;
	}

	override bool SceneEvent(String ev)
	{
		let p = h.Hero();
		if (ev == "cloak")
		{
			let rb = VrkSpells.Book(p);
			bool had = rb != null && rb.robe >= 1;
			VrkSpells.SetRobe(p, 1);
			Console.PrintfEx(PRINT_NONOTIFY, had ? "VRKDP the cloak: he has it already (B8)" : "VRKDP the cloak and the Oak Staff");
			return true;
		}
		if (ev == "robes") { VrkSpells.SetRobe(p, 2); Console.PrintfEx(PRINT_NONOTIFY, "VRKDP the Archmage's robes"); return true; }
		if (ev == "jakeranks")
		{
			let b = VrkSpells.Book(p);
			VrkDiary.Award("MAP12", "noticed");      // DIARY (b11): only pushed after Jake remarked on a rank above rankJake (Ranks), before it is updated
			if (b != null) for (int i = 0; i < VrkSpells.N; i++) b.rankJake[i] = VrkSpells.RankFor(b.kills[i]);
			return true;
		}
		return false;
	}

	override String Objective() const
	{
		switch (step)
		{
		case S_ARRIVE:
		case S_CEREMONY: return StringTable.Localize("$DP_OBJ_JAKE");
		case S_DRILL: return StringTable.Localize("$DP_OBJ_DRILL");
		}
		return StringTable.Localize("$DP_OBJ_FREE");
	}

	override String RoomName(Vector2 at) const { return "Basement"; }

	// the Programme sheet: every spell, its rank and the kills to the next
	override void Render(RenderEvent e, int sw, int sh)
	{
		if (!sheetOpen) return;
		let p = players[consoleplayer].mo;
		let b = VrkSpells.Book(p);
		int sc = max(1, sh / 320);
		Font f = NewSmallFont;
		double lh = f.GetHeight() * sc + 4 * sc;
		double w = min(sw * 0.86, 420.0 * sc), hh = lh * 11;
		double x = (sw - w) / 2, y = (sh - hh) / 2 - sh * 0.05;
		Screen.Dim(0xF4F1E6, 0.96, int(x), int(y), int(w), int(hh));
		Screen.Dim(0x000000, 0.9, int(x), int(y), int(w), 3 * sc);
		String title = StringTable.Localize("$DP_SHEET_TITLE");
		Screen.DrawText(BigFont, Font.CR_BLACK, x + (w - BigFont.StringWidth(title) * sc) / 2, y + 6 * sc, title, DTA_ScaleX, sc, DTA_ScaleY, sc);
		double ty = y + BigFont.GetHeight() * sc + 14 * sc;
		double c1 = x + 10 * sc, c2 = x + w * 0.42, c3 = x + w * 0.58, c4 = x + w * 0.74;
		Screen.DrawText(f, Font.CR_DARKGRAY, c1, ty, StringTable.Localize("$DP_SHEET_SPELL"), DTA_ScaleX, sc, DTA_ScaleY, sc);
		Screen.DrawText(f, Font.CR_DARKGRAY, c2, ty, StringTable.Localize("$DP_SHEET_RANK"), DTA_ScaleX, sc, DTA_ScaleY, sc);
		Screen.DrawText(f, Font.CR_DARKGRAY, c3, ty, StringTable.Localize("$DP_SHEET_KILLS"), DTA_ScaleX, sc, DTA_ScaleY, sc);
		Screen.DrawText(f, Font.CR_DARKGRAY, c4, ty, StringTable.Localize("$DP_SHEET_NEXT"), DTA_ScaleX, sc, DTA_ScaleY, sc);
		ty += lh;
		for (int i = 0; i < VrkSpells.N; i++)
		{
			bool known = b != null && b.learned[i];
			int k = b != null ? b.kills[i] : 0;
			int r = VrkSpells.RankFor(k);
			int col = known ? Font.CR_BLACK : Font.CR_GRAY;
			Screen.DrawText(f, col, c1, ty, VrkSpells.Title(i), DTA_ScaleX, sc, DTA_ScaleY, sc);
			if (known)
			{
				Screen.DrawText(f, Font.CR_DARKRED, c2, ty, VrkSpells.Roman(r), DTA_ScaleX, sc, DTA_ScaleY, sc);
				Screen.DrawText(f, col, c3, ty, String.Format("%d", k), DTA_ScaleX, sc, DTA_ScaleY, sc);
				int nx = VrkSpells.NextAt(k);
				String nt = i == 6 ? StringTable.Localize("$DP_SHEET_ONCE") : (nx > 0 ? String.Format(StringTable.Localize("$DP_SHEET_TOGO"), nx - k) : StringTable.Localize("$DP_SHEET_TOP"));
				Screen.DrawText(f, col, c4, ty, nt, DTA_ScaleX, sc, DTA_ScaleY, sc);
			}
			else Screen.DrawText(f, Font.CR_GRAY, c2, ty, StringTable.Localize("$DP_SHEET_LATER"), DTA_ScaleX, sc, DTA_ScaleY, sc);
			ty += lh;
		}
		String foot = StringTable.Localize("$DP_SHEET_FOOT");
		Screen.DrawText(f, Font.CR_DARKGRAY, x + (w - f.StringWidth(foot) * sc) / 2, y + hh - lh, foot, DTA_ScaleX, sc, DTA_ScaleY, sc);
	}
}

// ================================================================= the test arena (DPARENA)
// A plain 2048-square room. Walking in (or +map DPARENA) gives everything and starts an endless arena: a horde of
// dp_total (30) at most dp_alive (24) alive, then another five seconds after. CVars for tests:
//   dp_test 1  dp_weap N: the harness bot fights with one weapon (0..8 the guns in key order, 9 the Spark Fist,
//              10..15 Beam, Ice, Ember, Storm, Word, Correction); dp_rank R sets the spells' rank
//   dp_test 2  the sweep: every gun, then every spell at rank I, II and III, dp_seg seconds each (default 15), with
//              a horde kept topped up at dp_alive, printing VRKDP seg ... lines and (with dp_perf 1) frame rates
// In every test he is in god mode and Focus is free (dp_freefocus), so the bot never stops to wait.
class VrkDPArenaChapter : VrkChapter
{
	VrkHorde horde;
	int test, restTics, segTics, seg, segKills0, segCasts0;
	Array<int> segW, segR;

	override void Start(bool restored)
	{
		let p = h.Hero();
		test = VrkDPHandler.CVarInt("dp_test");
		VrkDPHandler.GiveAll(p);
		if (test > 0)
		{
			let god = CVar.FindCVar("vrk_c_god");                  // the cheats menu's god mode (VrkHandler.CheatTick sets it every tic)
			if (god != null) god.SetBool(true);
			let ff = CVar.FindCVar("dp_freefocus");
			if (ff != null) ff.SetInt(1);
			let bot = CVar.FindCVar("dp_bot");
			if (bot != null) bot.SetInt(1);
		}
		if (test == 2)
		{
			for (int i = 0; i < 9; i++) { segW.Push(i); segR.Push(1); }
			for (int s = 9; s <= 15; s++) for (int r = 1; r <= 3; r++) { segW.Push(s); segR.Push(r); }
			seg = -1;
			int first = VrkDPHandler.CVarInt("dp_segstart");          // tests: begin the sweep at this segment
			for (int k = 0; k < first && segW.Size() > 1; k++) { segW.Delete(0); segR.Delete(0); }
			NextSeg(p);
		}
		else if (test == 1) Use(p, VrkDPHandler.CVarInt("dp_weap"), max(1, VrkDPHandler.CVarInt("dp_rank")));
		NewHorde(test == 2 ? 99999 : 0);
		Console.PrintfEx(PRINT_NONOTIFY, "VRKDP arena test %d", test);
	}

	void NewHorde(int total)
	{
		int n = total > 0 ? total : max(1, VrkDPHandler.CVarInt("dp_total"));
		int cap = clamp(VrkDPHandler.CVarInt("dp_alive"), 1, 24);
		horde = VrkHorde.Start("test arena", (64, 64), (1984, 1984), cap);
		horde.gap = test == 2 ? 0 : 70;
		horde.spawnEvery = 3;
		// a mixed crowd in small waves: thugs mostly, pistols, submachine guns, riot police
		int left = n;
		for (int k = 0; left > 0 && k < 4000; k++)
		{
			static const String cls[] = { "VrkFoeThug", "VrkFoeThug", "VrkFoePistol", "VrkFoeThug", "VrkFoeSMG", "VrkFoeRiot" };
			int m = min(left, 5);
			horde.Add((Class<Actor>)(cls[k % 6]), m);
			left -= m;
		}
	}

	// put weapon code w in his hand at rank r (spells), full ammunition
	void Use(PlayerPawn p, int w, int r)
	{
		VrkDPHandler.GiveAll(p);
		VrkDPHandler.SetRanks(p, r);
		Class<Weapon> wc;
		if (w <= 8) wc = (Class<Weapon>)(VrkArsenal.WeaponClass(w));
		else if (w == 9) wc = "VrkSparkFist";
		else wc = (Class<Weapon>)(VrkSpells.ClassOf(clamp(w - 9, 1, 6)));
		let inv = p.FindInventory(wc, true);
		if (inv != null && p.player != null)
		{
			p.player.PendingWeapon = Weapon(inv);
			if (p.player.ReadyWeapon == null) p.BringUpWeapon();
		}
		let b = VrkSpells.Book(p);
		if (b != null && w >= 10) b.lastSpell = w - 9;
	}

	static String WName(int w)
	{
		if (w <= 8) return VrkArsenal.WeaponClass(w);
		if (w == 9) return "VrkSparkFist";
		return VrkSpells.ClassOf(clamp(w - 9, 1, 6));
	}

	void NextSeg(PlayerPawn p)
	{
		let b = VrkSpells.Book(p);
		int kills = horde != null ? horde.killed : 0;
		if (seg >= 0)
		{
			int w = segW[seg];
			int casts = 0;
			if (b != null) for (int i = 0; i < VrkSpells.N; i++) casts += b.casts[i];
			Console.PrintfEx(PRINT_NONOTIFY, "VRKDP seg %d %s rank %d: kills %d, casts %d, alive now %d", seg, WName(w), segR[seg], kills - segKills0, casts - segCasts0, horde != null ? horde.Alive() : 0);
		}
		seg++;
		if (seg >= segW.Size()) { Console.PrintfEx(PRINT_NONOTIFY, "VRKDP sweep finished"); test = 99; return; }
		Use(p, segW[seg], segR[seg]);
		segTics = 0;
		segKills0 = kills;
		segCasts0 = 0;
		if (b != null) for (int i = 0; i < VrkSpells.N; i++) segCasts0 += b.casts[i];
		let dh = VrkDPHandler.Get();
		if (dh != null) dh.segName = WName(segW[seg]) .. "/" .. segR[seg];
		Console.PrintfEx(PRINT_NONOTIFY, "VRKDP seg %d start %s rank %d", seg, WName(segW[seg]), segR[seg]);
	}

	override void Tick(PlayerPawn p)
	{
		if (test == 2)
		{
			if (++segTics >= 35 * max(3, VrkDPHandler.CVarInt("dp_seg"))) NextSeg(p);
			let w = p.player != null ? p.player.ReadyWeapon : null;
			if (w != null && w.Ammo1 != null && !(w is "VrkSpell")) w.Ammo1.Amount = w.Ammo1.MaxAmount;   // the sweep never runs dry
		}
		if (horde != null && horde.Done())
		{
			if (++restTics > 35 * 5) { restTics = 0; NewHorde(0); }
		}
	}

	override String Objective() const
	{
		if (horde == null) return "";
		return String.Format(StringTable.Localize("$DP_OBJ_ARENA"), horde.Left());
	}
	override String RoomName(Vector2 at) const { return "Arena"; }
}

// ================================================================= the scenes (words in language.dp)
class VrkDPScripts play
{
	static void Get(Name id, out Array<String> s)
	{
		// ---- arriving: Jake's opening, his word on any spell that ranked up since the last visit
		if (id == 'dp_b_arrive1')
		{
			s.Push("card DP_CARD_VISIT1");
			s.Push("DP_J_HELLO1");
			s.Push("DP_J_HELLO2");
			s.Push("DP_J_HELLO3");
			s.Push("DP_V_HELLO");
			s.Push("DP_J_HELLO4");
			Ranks(s);
		}
		else if (id == 'dp_b_arrive2') { s.Push("card DP_CARD_VISIT2"); s.Push("DP_J_V2_1"); s.Push("DP_J_V2_2"); Ranks(s); }
		else if (id == 'dp_b_arrive3') { s.Push("card DP_CARD_VISIT3"); s.Push("DP_J_V3_1"); s.Push("DP_J_V3_2"); Ranks(s); }
		else if (id == 'dp_b_arrive4') { s.Push("card DP_CARD_VISIT4"); s.Push("DP_J_V4_1"); s.Push("DP_J_V4_2"); Ranks(s); }
		// ---- the junior wizard's cloak and the Oak Staff (before Quebec)
		else if (id == 'dp_b_cloak')
		{
			s.Push("still DPCSCLK");
			s.Push("DP_J_CLOAK1");
			s.Push("DP_J_CLOAK2");
			s.Push("DP_J_CLOAK3");
			s.Push("DP_V_CLOAK");
			s.Push("DP_J_CLOAK4");
			s.Push("nostill");
			s.Push("do cloak");
			s.Push("nar DP_CLOAK");
		}
		// ---- B8: visit 2 when he already has the cloak and the Oak Staff from the forest (Part 3); "do cloak" only
		//      makes sure of them (SetRobe never lowers, gives nothing twice) for a save that missed Part 3's gift
		else if (id == 'b8_b_cloakhave') { s.Push("B8_J_CLOAKHAVE"); s.Push("do cloak"); }
		// ---- the Archmage's robes (the last visit, before Ottawa)
		else if (id == 'dp_b_robes')
		{
			s.Push("DP_J_ROBES1");
			s.Push("DP_J_ROBES2");
			s.Push("do robes");
			s.Push("DP_V_ROBES");
			s.Push("DP_J_ROBES3");
			s.Push("DP_J_ROBES4");
		}
		// ---- the drills
		else if (id == 'dp_drill_ember') { s.Push("DP_J_EMBER1"); s.Push("DP_J_EMBER2"); }   // b12: "Q, then fire" (EMBER3) no longer said: DP_DRILL_KEY shows the keys
		else if (id == 'dp_drill_ember_done') { s.Push("DP_J_EMBER4"); s.Push("DP_J_EMBER5"); }
		else if (id == 'dp_drill_storm') { s.Push("DP_J_STORM1"); s.Push("DP_J_STORM2"); }   // b12: STORM3 ("Q, fire") cut
		else if (id == 'dp_drill_storm_done') { s.Push("DP_J_STORM4"); s.Push("DP_J_STORM5"); }
		else if (id == 'dp_drill_word') { s.Push("DP_J_WORD1"); s.Push("DP_J_WORD2"); }   // b12: WORD3 ("Q, fire") cut
		else if (id == 'dp_drill_word_done') { s.Push("DP_J_WORD4"); s.Push("DP_J_WORD5"); }
		else if (id == 'dp_drill_correction') { s.Push("DP_J_CORR1"); s.Push("DP_J_CORR2"); }   // b12: CORR3 ("Q, fire") cut
		else if (id == 'dp_drill_correction_done') { s.Push("DP_J_CORR4"); s.Push("DP_J_CORR5"); }
		else if (id == 'dp_drill_any') { s.Push("DP_J_ANY1"); }   // b12: ANY2 ("Q, then fire") cut
		else if (id == 'dp_drill_any_done') s.Push("DP_J_ANY3");
		// ---- talking to him in free practice
		else if (id == 'dp_b_jake1') s.Push("DP_J_TALK1");
		else if (id == 'dp_b_jake2') s.Push("DP_J_TALK2");
		else if (id == 'dp_b_jake3') s.Push("DP_J_TALK3");
		else if (id == 'dp_b_jake4') { s.Push("DP_J_TALK4"); Ranks(s); }
		else if (id == 'dp_b_leave') s.Push("map open");
	}

	// one line for each spell whose rank has gone up since Jake last saw him
	static void Ranks(out Array<String> s)
	{
		let p = players[0].mo;
		let b = VrkSpells.Book(p);
		if (b == null) return;
		bool any = false;
		for (int i = 0; i < VrkSpells.N; i++)
		{
			if (!b.learned[i]) continue;
			int r = VrkSpells.RankFor(b.kills[i]);
			if (r < 2 || r <= b.rankJake[i]) continue;
			s.Push("DP_J_RANK_" .. VrkSpells.Id(i).MakeUpper() .. "_" .. r);
			any = true;
		}
		if (any) s.Push("do jakeranks");
	}
}
