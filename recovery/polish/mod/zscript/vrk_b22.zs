// dev22 (2 December 2026, isolated builder): playtest five A2 (hint arrows), A3 (the travel map fully automatic),
// A4 (the Spark Fist's arc and damage), DESIGN_HUD.md 0b (handwritten cards), DESIGN_SHALOM.md lines 3 and 5.
//
//   VrkB22Route     the story chain (which level after which, and where each is on the travel map); a level that ends
//                   asks for the automatic map with VrkB22Route.Request(next) (VrkB7Story.ViaBasement does it for
//                   MAP04, MAP05, MAP06; the Basement's door does it). The map itself lives in VrkExt (vrk_ext.zs):
//                   it decides its route a few tics after it opens (a CVar set in the tic the level ended still reads
//                   its old value), draws it over 2 s with a glowing arrow, and goes after 3 s or on any key or click.
//   VrkB22Hint      after 10 s with no progress on a step, the shared arrow (VrkB9HintArrow, picture HINTARROW) over
//                   the thing to use or the place to go. Every level except The Blue Light (MAP02) and The Gathering
//                   (MAP04: dev21), and except those with their own arrow already (Scandinavia MAP03, On Air MAP09)
//                   and Quebec (MAP05: dev14).
//   VrkB22Spark     the Spark Fist: every spark punch that lands also zaps the one hit; the arc leaps to the nearest
//                   other enemy; a spark punch that misses arcs to an enemy just in front. One card when it arrives.
//   VrkB22Cards     a picture CARD_<LANGUAGE KEY> (only pictures checked word for word are packaged:
//                   tools/b22_cards.py) is drawn instead of the typed box for cards, choices and letter picks.
//   VrkB22          the event handler (mapinfo.b22): the hint timer, the Spark card, Jake's Shalom line in the
//                   Basement, any key on the automatic map, the Spark test (b22_test 1).
// Every loop here is a bounded for or one iterator pass; nothing can run on.

class VrkB22Route play
{
	// the level the story goes to after this one ("" at the end or for a level not in the chain)
	static clearscope String NextMap(String here)
	{
		if (here ~== "MAP01") return "MAP02";
		if (here ~== "MAP02") return "MAP09";
		if (here ~== "MAP09") return "MAP10";
		if (here ~== "MAP10") return "MAP03";
		if (here ~== "MAP03") return "MAP04";
		if (here ~== "MAP04") return "MAP11";
		if (here ~== "MAP11") return "MAP05";
		if (here ~== "MAP05") return "MAP06";
		if (here ~== "MAP06") return "MAP07";
		return "";
	}
	// the level before `next` in the chain (for the Basement, which is not on the map: the route starts there)
	static clearscope String PrevMap(String next)
	{
		static const String chain[] = { "MAP01", "MAP02", "MAP09", "MAP10", "MAP03", "MAP04", "MAP11", "MAP05", "MAP06", "MAP07" };
		for (int i = 1; i < 10; i++) if (chain[i] ~== next) return chain[i - 1];
		return "";
	}
	// where a level is on the travel map
	static clearscope String PlaceOf(String m)
	{
		if (m ~== "MAP01" || m ~== "MAP09") return "CITY";
		if (m ~== "MAP02" || m ~== "MAP04") return "PENINSULA";
		if (m ~== "MAP10") return "SURREYC";
		if (m ~== "MAP03" || m ~== "MAP11") return "SCANDI";
		if (m ~== "MAP05") return "QUEBEC";
		if (m ~== "MAP06") return "TORONTO";
		if (m ~== "MAP07" || m ~== "MAP08") return "OTTAWA";
		return "";
	}
	static clearscope bool Done(String m)
	{
		let dc = CVar.FindCVar("vrk_done");
		return dc != null && dc.GetString().IndexOf(m) >= 0;
	}

	// A level has ended and the story goes on to `next`: the automatic map takes him there (true), or nothing can show
	// it (no handler; b22_nomap 1) and the caller goes on as before (false).
	static bool Request(String next)
	{
		let off = CVar.FindCVar("b22_nomap");
		if (off != null && off.GetInt() > 0) return false;
		if (PlaceOf(next).Length() == 0) return false;
		let h = VrkHandler.Get();
		if (h == null || h.ext == null) return false;
		if (h.ext.b22Want.Length() > 0) return true;              // asked already
		h.ext.b22Want = next;
		h.ext.b22WantTics = 0;
		Console.PrintfEx(PRINT_NONOTIFY, "VRKB22 level end in %s: the automatic map to %s", level.MapName, next);
		return true;
	}

	// The automatic map decides where it goes (called a few tics after it opened). False: this map is not the end of a
	// level (the bus stop in the middle of Part 2, a Chapters start in the Basement): the old map, unchanged.
	static bool Plan(VrkExt x)
	{
		String here = level.MapName;
		String next = "";
		if (x.mapIntro) next = "MAP02";
		else if (x.b22Want.Length() > 0) next = x.b22Want;
		else if (Done(here) || (here ~== "MAP02" && x.world != null && x.world.p2Done)) next = NextMap(here);
		if (next.Length() == 0)
		{
			Console.PrintfEx(PRINT_NONOTIFY, "VRKB22 the map in %s: no level finished, the map to choose from", here);
			return false;
		}
		String from = x.mapIntro ? "CITY" : PlaceOf(here);
		if (from.Length() == 0) from = PlaceOf(PrevMap(next));     // the Basement
		String to = PlaceOf(next);
		int ti = VrkPlaces.Find(to), fi = VrkPlaces.Find(from);
		if (ti < 0) return false;
		x.b22Map = next;
		x.b22To = ti;
		x.b22From = fi;
		x.b22Auto = true;
		x.b22Tics = 0;
		x.autoNext = true;
		x.mapCur = ti;
		x.mapPage = VrkPlaces.Page(ti);
		if (x.world != null) { x.world.Open(to); if (VrkPlaces.Hidden(ti)) x.world.Reveal(to); }
		Console.PrintfEx(PRINT_NONOTIFY, "VRKB22 the map: %s (%s) -> %s (%s); it goes by itself in 3 s", here, from, next, to);
		return true;
	}
}

// the scenes of dev22 (VrkExt.Script asks here first)
class VrkB22Scripts play
{
	static void Get(Name id, out Array<String> s)
	{
		if (id == 'b22travel') s.Push("map open");
		else if (id == 'b22spark') s.Push("card B22_CARD_SPARK");
		else if (id == 'b22shalom3') { s.Push("SHALOM_3_JAKE"); s.Push("SHALOM_3_VRAN"); }
		else if (id == 'b22cardtest') { s.Push("choose b22t VRK2_NOTE_A1 VRK2_NOTE_A2 VRK2_NOTE_A3"); s.Push("card VRK2_LET_WHO1"); s.Push("card B22_CARD_SPARK"); }   // test only (b22_test 2)
	}
}

// ================================================================= the Spark Fist (playtest five A4)
class VrkB22Spark play
{
	// a spark punch landed on `victim` (VrkSpells.SparkLanded, before its arcs): the spark goes into him as well
	static void Zap(Actor p, Actor victim)
	{
		if (p == null || victim == null || victim.health <= 0) return;
		Vector3 fist = VrkSpells.EyeOf(p) + (cos(p.angle) * 18, sin(p.angle) * 18, -12);
		VrkSpells.Bolt(fist, victim.pos + (0, 0, victim.height * 0.6), true);
		int d = random(6, 10);
		victim.DamageMobj(p, p, d, 'VrkSparkArc', DMG_THRUSTLESS);	// b11 (CODE_REVIEW B14): not a spark drill hit
		Console.PrintfEx(PRINT_NONOTIFY, "VRKB22 spark punch landed on %s: +%d spark", victim.GetClassName(), d);
	}
	static void Arced(Actor victim, int arcs)
	{
		Console.PrintfEx(PRINT_NONOTIFY, "VRKB22 spark arcs from %s: %d", victim != null ? victim.GetClassName() : 'none', arcs);
	}
	// a spark punch that hit nothing: the spark jumps to the nearest enemy just in front (within 170, 45 degrees)
	static void Missed(Actor p)
	{
		if (p == null) return;
		Actor best = null;
		double bd = 171;
		let it = BlockThingsIterator.Create(p, 170);
		while (it.Next())
		{
			Actor a = it.thing;
			if (!VrkSpells.IsFoe(a)) continue;
			double d = p.Distance2D(a);
			if (d >= bd) continue;
			if (abs(Actor.DeltaAngle(p.angle, p.AngleTo(a))) > 45 || !p.CheckSight(a)) continue;
			bd = d; best = a;
		}
		if (best == null) return;
		Vector3 fist = VrkSpells.EyeOf(p) + (cos(p.angle) * 18, sin(p.angle) * 18, -12);
		VrkSpells.Bolt(fist, best.pos + (0, 0, best.height * 0.6), false);
		int dmg = random(8, 12);
		best.DamageMobj(p, p, dmg, 'VrkSparkArc', DMG_THRUSTLESS);	// b11 (CODE_REVIEW B14): not a spark drill hit
		VrkSpells.Stun(best, 10);
		Console.PrintfEx(PRINT_NONOTIFY, "VRKB22 spark punch missed: the arc jumps to %s at %d for %d", best.GetClassName(), int(bd), dmg);
	}
	static bool Has(Actor p)
	{
		return p != null && (p.FindInventory("VrkSparkFist", true) != null);
	}
}

// shown once: carried on the player from level to level
class VrkB22SparkToken : Inventory
{
	Default
	{
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		+INVENTORY.UNCLEARABLE
		Inventory.MaxAmount 1;
	}
}

// ================================================================= hand-drawn cards (DESIGN_HUD.md 0b)
class VrkB22Cards ui
{
	// the picture for a LANGUAGE key ("$KEY" or "KEY"), if one was packaged
	static TextureID Tex(String key)
	{
		if (key.Length() > 0 && key.ByteAt(0) == 36) key = key.Mid(1);     // "$"
		TextureID t = TexMan.CheckForTexture("cards/CARD_" .. key .. ".png", TexMan.Type_Any);    // tools/b22_cards.py
		if (!t.IsValid()) t = TexMan.CheckForTexture("CARD_" .. key, TexMan.Type_Any);
		return t;
	}
	static bool Has(String key) { return Tex(key).IsValid(); }

	// the picture fitted inside the box (x, y, w, h), centred; false (nothing drawn) when there is none
	static bool DrawKey(String key, double x, double y, double w, double h, double alpha = 1.0)
	{
		TextureID t = Tex(key);
		if (!t.IsValid()) return false;
		Vector2 s = TexMan.GetScaledSize(t);
		if (s.x <= 0 || s.y <= 0) return false;
		double k = min(w / s.x, h / s.y);
		double dw = s.x * k, dh = s.y * k;
		Screen.DrawTexture(t, false, x + (w - dw) / 2, y + (h - dh) / 2, DTA_DestWidthF, dw, DTA_DestHeightF, dh, DTA_Alpha, alpha,
			DTA_TopOffset, 0, DTA_LeftOffset, 0);
		return true;
	}

	// a whole-screen card (the scene step "card KEY")
	static bool DrawSceneCard(String key, int sw, int sh, double alpha)
	{
		if (!Has(key)) return false;
		Screen.Dim(0, 1.0, 0, 0, sw, sh);
		return DrawKey(key, sw * 0.1, sh * 0.08, sw * 0.8, sh * 0.84, alpha);
	}

	// the choose step (VrkExt.DrawChoices): when any answer has its card, all the answers are shown as cards side by
	// side (an answer with no picture yet on a plain paper card with its words), the one picked framed in gold
	static bool DrawChoices(VrkExt x, int sw, int sh)
	{
		int n = x.optKeys.Size();
		if (n == 0) return false;
		bool any = false;
		for (int i = 0; i < n; i++) if (Has(x.optKeys[i])) { any = true; break; }
		if (!any) return false;
		let h = x.h;
		Font f = h.SpeechFont(sh);
		int sc = h.SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		double gap = sw * 0.025;
		double cw = min((sw * 0.92 - gap * (n - 1)) / n, sh * 0.30 * 1.5);
		double ch = cw / 1.5;
		double x0 = (sw - (cw * n + gap * (n - 1))) / 2;
		double y = sh - ch - fh * 2.6 - sh * 0.03;
		for (int i = 0; i < n; i++)
		{
			double cx = x0 + i * (cw + gap);
			bool cur = i == x.optCur;
			double b = cur ? max(4, fh * 0.3) : 2;
			TextureID pt = Tex(x.optKeys[i]);
			if (pt.IsValid())
			{
				// the torn paper itself (see-through round it): the one picked sits on a gold plate the size of the paper
				Vector2 ps = TexMan.GetScaledSize(pt);
				double k = min(cw / max(ps.x, 1), ch / max(ps.y, 1));
				double dw = ps.x * k, dh = ps.y * k, dx = cx + (cw - dw) / 2, dy = y + (ch - dh) / 2;
				if (cur) Screen.Dim(0xF2C85A, 0.85, int(dx - b), int(dy - b), int(dw + b * 2), int(dh + b * 2));
				DrawKey(x.optKeys[i], cx, y, cw, ch, cur ? 1.0 : 0.8);
			}
			else
			{
				Screen.Dim(cur ? 0xF2C85A : 0x3A2A18, 1.0, int(cx - b), int(y - b), int(cw + b * 2), int(ch + b * 2));
				Screen.Dim(0xFBF5E6, 1.0, int(cx), int(y), int(cw), int(ch));
				String t = StringTable.Localize("$" .. x.optKeys[i]);
				BrokenLines bl = f.BreakLines(t, int((cw - fh * 1.2) / sc));
				for (int k = 0; k < bl.Count(); k++)
					h.SpeechText(f, cx + fh * 0.6, y + fh * 0.6 + k * fh * 1.15, bl.StringAt(k), Color(255, 0x22, 0x26, 0x50), 1.0, sc);
			}
			if (cur) x.DrawBurrito(cx + cw / 2 - fh * 1.2, y - fh * 1.6, fh * 1.3);
		}
		String hint = StringTable.Localize("$VRK2_CHOOSE_HINT");
		h.SpeechText(f, (sw - f.StringWidth(hint) * sc) / 2, y + ch + fh * 0.9, hint, Color(255, 0xE0, 0xD8, 0xC8), 1.0, sc);
		return true;
	}
}

// ================================================================= the hint arrow's targets (playtest five A2)
class VrkB22Hint play
{
	// the levels this file looks after
	static bool Ours(String m)
	{
		return m ~== "MAP01" || m ~== "MAP10" || m ~== "MAP12" || m ~== "MAP11" || m ~== "MAP06" || m ~== "MAP07" || m ~== "MAP08";
	}

	// what counts as progress: the objective line and the stage (a change of either restarts the 10 s)
	static String Key(VrkHandler vh)
	{
		String m = level.MapName;
		String k = vh.ObjectiveText();
		if (m ~== "MAP01") k = k .. "|" .. vh.stage;
		else if (m ~== "MAP10") { let c = VrkPOChapter.Get(); if (c != null) k = k .. "|" .. c.stage .. "|" .. c.riotStep; }
		else if (m ~== "MAP12") { let c = VrkBasementChapter.Get(); if (c != null) k = k .. "|" .. c.step; }
		else if (m ~== "MAP06") { let c = VrkP5Handler.Get(); if (c != null) k = k .. "|" .. c.stage .. "|" .. (c.met ? 1 : 0) .. "|" .. c.evidence; }
		else if (m ~== "MAP07" || m ~== "MAP08") { let c = VrkP6Handler.Find(); if (c != null) k = k .. "|" .. c.stage; }
		let p = players[0].mo;
		if (p != null) k = k .. "|" .. p.CountInv("VrkScoop") .. "|" .. p.CountInv("VrkFireExitKey");
		return k;
	}

	// nothing to point at while the level itself is busy (a walk, the aim, a scene stage)
	static bool Busy()
	{
		String m = level.MapName;
		if (m ~== "MAP10") { let c = VrkPOChapter.Get(); return c == null || c.walking || c.aiming; }
		if (m ~== "MAP07" || m ~== "MAP08") { let c = VrkP6Handler.Find(); return c == null || c.stage >= 100; }
		if (m ~== "MAP06") { let c = VrkP5Handler.Get(); return c == null || c.map5; }
		return false;
	}

	// ---- the target: an actor (a) or a place (at, with has = true)
	static Actor Nearest(Class<Actor> cls, Vector3 from, int argi = -1, int argv = 0, bool loose = false, bool alive = false)
	{
		if (cls == null) return null;
		Actor best = null;
		double bd = 1e12;
		let it = ThinkerIterator.Create(cls);
		Actor a;
		while ((a = Actor(it.Next())) != null)
		{
			if (argi >= 0 && a.args[argi] != argv) continue;
			if (loose) { let inv = Inventory(a); if (inv != null && inv.Owner != null) continue; if (a.bInvisible && inv != null) continue; }
			if (alive && a.health <= 0) continue;
			double d = (a.pos - from).Length();
			if (d < bd) { bd = d; best = a; }
		}
		return best;
	}

	// the nearest enemy still standing (a fight)
	static Actor NearestFoe(Vector3 from, int fight = -1, double range = 2400)
	{
		Actor best = null;
		double bd = range;
		let it = ThinkerIterator.Create("VrkCrowd");
		VrkCrowd c;
		while ((c = VrkCrowd(it.Next())) != null)
		{
			if (c.health <= 0 || c.bFriendly || !c.bShootable) continue;
			if (fight >= 0 && c.fight != fight) continue;
			double d = (c.pos - from).Length();
			if (d < bd) { bd = d; best = c; }
		}
		if (best != null || fight >= 0) return best;
		// other enemies (the Duel's animals, the Doom pass's foes): monsters after him
		let it2 = ThinkerIterator.Create("Actor", Thinker.STAT_DEFAULT);
		Actor a;
		int seen = 0;
		while ((a = Actor(it2.Next())) != null && seen < 4000)
		{
			seen++;
			if (!a.bIsMonster || a.bFriendly || a.health <= 0 || !a.bShootable) continue;
			if (a.target == null || a.target.player == null) continue;
			double d = (a.pos - from).Length();
			if (d < bd) { bd = d; best = a; }
		}
		return best;
	}

	static Actor Target(VrkHandler vh, PlayerPawn p, VrkB22 res)     // a place goes in res.tgtAt / res.tgtHas (an out Vector3 aborts the VM: REGT_ADDROF)
	{
		res.tgtHas = false;
		res.tgtAt = (0, 0, 0);
		String m = level.MapName;
		Vector3 me = p.pos;
		if (m ~== "MAP01")
		{
			switch (vh.stage)
			{
			case VrkHandler.ST_MEET: return vh.audrey;
			case VrkHandler.ST_GOIN: return vh.FindClass("VrkMarge");
			case VrkHandler.ST_CONCOURSE: res.tgtHas = true; res.tgtAt = (512, 1100, 0); return null;
			case VrkHandler.ST_DEV: return vh.FindClass("VrkDev");
			case VrkHandler.ST_SCOOP:
				if (p.CountInv("VrkScoop") == 0) { let sc = Nearest("VrkScoop", me, -1, 0, true); if (sc != null) return sc; }
				return vh.FindClass("VrkDev");
			case VrkHandler.ST_SEATS: return vh.glowSeats;
			case VrkHandler.ST_BRAWL: return NearestFoe(me, VrkHandler.FIGHT_BRAWL);
			case VrkHandler.ST_DM: return vh.manager;
			case VrkHandler.ST_ESCAPE:
			{
				let k = Nearest("VrkFireExitKey", me, -1, 0, true);
				if (k != null) return k;
				if (!vh.throughFireExit) { let g = vh.FindClass("VrkExitGlow"); if (g != null) return g; res.tgtHas = true; res.tgtAt = (808, 2112, 0); return null; }
				res.tgtHas = true; res.tgtAt = (1600, 1792, 0); return null;
			}
			case VrkHandler.ST_S2: res.tgtHas = true; res.tgtAt = (2600, 1800, 0); return null;
			case VrkHandler.ST_ALLEY: return vh.busStop;
			}
			return null;
		}
		if (m ~== "MAP10")
		{
			let c = VrkPOChapter.Get();
			if (c == null) return null;
			switch (c.stage)
			{
			case VrkPOChapter.PS_QUEUE: return c.clerk;
			case VrkPOChapter.PS_AUTH: return c.photo;
			case VrkPOChapter.PS_NEXTDAY:
				if (c.riotStep == 1 || c.riotStep == 2) return NearestFoe(me);
				return c.clerk;
			case VrkPOChapter.PS_DONE: return c.post;
			}
			return null;
		}
		if (m ~== "MAP12")
		{
			let c = VrkBasementChapter.Get();
			if (c == null) return null;
			if (c.step == VrkBasementChapter.S_DRILL) return Nearest("VrkDummy", me);
			if (c.step == VrkBasementChapter.S_FREE) return c.door;
			return null;
		}
		if (m ~== "MAP06")
		{
			let c = VrkP5Handler.Get();
			if (c == null || c.map5) return null;
			int st = c.stage;
			if (st == VrkP5Handler.ST_STREET) { if (!c.met && c.lexie != null) return c.lexie; res.tgtHas = true; res.tgtAt = (320, 2600, 0); return null; }
			if (st == VrkP5Handler.ST_LOBBY)
			{
				let kp = OpenKeypad(me, 0);
				if (kp != null) return kp;
				return Nearest("VrkP5LiftPanel", me, 0, 1);
			}
			if (st >= VrkP5Handler.ST_F1 && st <= VrkP5Handler.ST_F3)
			{
				int n = st - VrkP5Handler.ST_F1 + 1;
				let ev = Nearest("VrkP5Evidence", me, 0, n - 1, true);
				if (ev != null) return ev;
				let kp = OpenKeypad(me, n);
				if (kp != null) return kp;
				return Nearest("VrkP5LiftPanel", me, 0, n + 1);
			}
			if (st == VrkP5Handler.ST_TOP) return c.editor;
			if (st == VrkP5Handler.ST_ROOF) { res.tgtHas = true; if (p.pos.z < 2150) res.tgtAt = (6328, 1000, 0); else res.tgtAt = (6712, 1600, 0); return null; }
			return null;
		}
		if (m ~== "MAP07" || m ~== "MAP08")
		{
			let c = VrkP6Handler.Find();
			if (c == null || c.stage >= 100) return null;
			int st = c.stage;
			int fight = c.cur != null ? c.cur.id : -1;
			switch (st)
			{
			case VrkP6Handler.S_LOBBY: return c.receptionist;
			case VrkP6Handler.S_OFFICE: res.tgtHas = true; res.tgtAt = (512, 1070, 0); return null;
			case VrkP6Handler.S_TODESK: return c.desk;
			case VrkP6Handler.S_LAWN:
				if (c.cur != null && c.cur.name == "lawn") return NearestFoe(me, fight);
				res.tgtHas = true; res.tgtAt = (100, 1024, 0); return null;
			case VrkP6Handler.S_TOROT: res.tgtHas = true; res.tgtAt = (240, 1950, 0); return null;
			case VrkP6Handler.S_ROTUNDA:
			case VrkP6Handler.S_LIBRARY: return fight >= 0 ? NearestFoe(me, fight) : null;
			case VrkP6Handler.S_HALL:
			case VrkP6Handler.S_KEY2:
			case VrkP6Handler.S_KEY3: return c.KeypadFor(st);
			case VrkP6Handler.S_DOOR1:
			case VrkP6Handler.S_DOOR2:
			case VrkP6Handler.S_DOOR3: return c.rikki;
			case VrkP6Handler.S_TOLIB: res.tgtHas = true; res.tgtAt = (1280, 2128, 0); return null;
			case VrkP6Handler.S_TOCHAMBER: res.tgtHas = true; res.tgtAt = (1472, 3080, 0); return null;
			case VrkP6Handler.S_WHIP:
			case VrkP6Handler.S_CRITIC:
			case VrkP6Handler.S_HOUSE:
				if (c.boss != null && c.boss.health > 0) return c.boss;
				return fight >= 0 ? NearestFoe(me, fight) : null;
			case VrkP6Handler.S_BOSS1:
			case VrkP6Handler.S_BOSS2:
			case VrkP6Handler.S_BOSS3: return c.wiz;
			case VrkP6Handler.S_BOUT: return c.pm;
			case VrkP6Handler.S_ROOFGO: res.tgtHas = true; if (p.pos.y < 1240) res.tgtAt = (512, 1240, 0); else res.tgtAt = (576, 1560, 0); return null;
			}
			return null;
		}
		if (m ~== "MAP11")
		{
			let foe = NearestFoe(me);
			// Visible enemies need no marker; keep the guide for a straggler hidden in the forest.
			return foe != null && !p.CheckSight(foe) ? foe : null;
		}
		return null;
	}

	static Actor OpenKeypad(Vector3 me, int which)
	{
		VrkP5Keypad best = null;
		double bd = 1e12;
		let it = ThinkerIterator.Create("VrkP5Keypad");
		VrkP5Keypad k;
		while ((k = VrkP5Keypad(it.Next())) != null)
		{
			if (k.args[3] != which || k.done) continue;
			double d = (k.pos - me).Length();
			if (d < bd) { bd = d; best = k; }
		}
		return best;
	}
}

// ================================================================= the event handler (mapinfo.b22)
class VrkB22 : EventHandler
{
	// the hint
	String hintKey;
	int idle;
	VrkB9HintArrow arrow;
	Actor arrowOn;
	Vector3 arrowAt;
	Vector3 tgtAt;
	bool tgtHas;
	int shownCount;
	// the Spark card
	int sparkWait;
	// Shalom 3 (the Basement, visits after the first)
	int freeTics;
	bool shalomSaid;
	// tests
	int testTics;
	String lastText;

	const HINT_AFTER = 350;            // 10 s

	override void WorldTick()
	{
		let vh = VrkHandler.Get();
		let p = players[0].mo;
		if (vh == null || p == null) return;
		HintTick(vh, PlayerPawn(p));
		SparkCardTick(vh, p);
		ShalomTick(vh);
		// tests: a Shalom line on screen is printed once (the scene steps print nothing of their own)
		if (vh.scActive && vh.scMode == 1 && vh.scText != lastText) { lastText = vh.scText; if (lastText.IndexOf("Shalom") >= 0 || lastText.IndexOf("1964") >= 0) Console.PrintfEx(PRINT_NONOTIFY, "VRKB22 on screen (%s): %s", vh.scSpeaker, lastText); }
		TestTick(vh, p);
	}

	void DropArrow()
	{
		if (arrow != null) arrow.Destroy();
		arrow = null;
		arrowOn = null;
	}

	void HintTick(VrkHandler vh, PlayerPawn p)
	{
		String m = level.MapName;
		if (!VrkB22Hint.Ours(m)) return;
		{
			let ec = CVar.FindCVar("b22_endtest");
			if (ec != null && ec.GetInt() > 0 && level.maptime % 175 == 0)
				Console.PrintfEx(PRINT_NONOTIFY, "VRKB22 hintdbg %s scene %d busy %d idle %d key [%s]", m, vh.scActive, VrkB22Hint.Busy(), idle, hintKey);
		}
		if (vh.scActive || p.health <= 0 || VrkB22Hint.Busy()) { idle = 0; DropArrow(); return; }
		String k = VrkB22Hint.Key(vh);
		if (k != hintKey) { hintKey = k; idle = 0; DropArrow(); return; }
		idle++;
		if (idle < HINT_AFTER || (idle - HINT_AFTER) % 35 != 0) return;      // look again once a second
		// a level's own arrow is up (the Duty Manager's key, dev21's): leave it to that one
		let it = ThinkerIterator.Create("VrkB9HintArrow");
		Actor o;
		int others = 0;
		while ((o = Actor(it.Next())) != null) if (o != arrow) others++;
		if (others > 0) { DropArrow(); return; }
		Actor t = VrkB22Hint.Target(vh, p, self);
		Vector3 at = tgtAt;
		bool has = tgtHas;
		if (t != null && t.health <= 0 && t.bIsMonster) t = null;
		if (t == null && !has) { DropArrow(); return; }
		if (t != null)
		{
			if (arrow != null && arrowOn == t) return;
			DropArrow();
			arrow = VrkB9HintArrow.Over(t);
			arrowOn = t;
		}
		else
		{
			if (at.z == 0) { Sector s = level.PointInSector(at.xy); if (s != null) at.z = s.floorplane.ZatPoint(at.xy); }
			if ((p.pos.xy - at.xy).Length() < 96) { DropArrow(); return; }       // he is there
			if (arrow != null && arrowOn == null && (arrowAt - at).Length() < 1) return;
			DropArrow();
			arrow = VrkB9HintArrow.At(at);
			arrowAt = at;
		}
		shownCount++;
		String what = String.Format("(%d, %d)", int(at.x), int(at.y));
		if (t != null) what = t.GetClassName();
		Console.PrintfEx(PRINT_NONOTIFY, "VRKB22 hint arrow over %s after %d s without progress (%s)", what, idle / 35, m);
	}

	// the Spark Fist explained once, when it first turns up (the cinema; or a Chapters start that gives it)
	void SparkCardTick(VrkHandler vh, Actor p)
	{
		if (p.FindInventory("VrkB22SparkToken") != null) return;
		if (!VrkB22Spark.Has(p)) { sparkWait = 0; return; }
		if (vh.scActive) { sparkWait = 0; return; }
		if (++sparkWait < 20) return;
		p.GiveInventory("VrkB22SparkToken", 1);
		Console.PrintfEx(PRINT_NONOTIFY, "VRKB22 the Spark Fist card");
		vh.StartScene('b22spark');
	}

	// DESIGN_SHALOM.md SHALOM_3: in the Basement on a visit after the first, once Jake is idle (free practice, 15 s)
	void ShalomTick(VrkHandler vh)
	{
		if (shalomSaid || !(level.MapName ~== "MAP12")) return;
		let c = VrkBasementChapter.Get();
		if (c == null || c.step != VrkBasementChapter.S_FREE || c.visit < 2 || vh.scActive) { if (c == null || c.step != VrkBasementChapter.S_FREE) freeTics = 0; return; }
		if (++freeTics < 35 * 15) return;
		shalomSaid = true;
		Console.PrintfEx(PRINT_NONOTIFY, "VRKB22 SHALOM_3 (Basement visit %d)", c.visit);
		vh.StartScene('b22shalom3');
		VrkDiary.Shalom(3);                                               // DIARY (dev20 B2, wired by dev25)
	}

	// b22_endtest 1 (the chain test): god, every scene moved on (except the travel map, which goes by itself), and 8 s
	// into each level it is ended the way the level's own end does it; 2: god and scenes only
	int endTics;
	bool ended;
	void EndTestTick(VrkHandler vh, Actor p)
	{
		let ec = CVar.FindCVar("b22_endtest");
		int mode = ec != null ? ec.GetInt() : 0;
		if (mode <= 0) return;
		endTics++;
		if (p.player != null) p.player.cheats |= CF_GODMODE;
		if (vh.scActive)
		{
			if (vh.scMode == 21)                    // the travel map: the choosing map goes by itself; a beam or reveal is moved on
			{
				if (vh.ext != null && vh.ext.mapMode != VrkExt.MAP_CHOOSE && endTics % 35 == 0) vh.Advance();
				return;
			}
			if (vh.scMode >= 20) { if (endTics % 35 == 0) vh.SkipScene(); return; }
			if (endTics % 35 == 0) { if (vh.scMode >= 1 && vh.scMode <= 4) vh.Advance(); else vh.SkipScene(); }
			return;
		}
		if (mode != 1 || ended || endTics < 35 * 8) return;
		ended = true;
		String m = level.MapName;
		let dc = CVar.FindCVar("vrk_done");
		if (dc != null && dc.GetString().IndexOf(m) < 0 && !(m ~== "MAP12")) dc.SetString(dc.GetString() .. m .. ",");
		Console.PrintfEx(PRINT_NONOTIFY, "VRKB22 endtest: ending %s the way it ends", m);
		if (m ~== "MAP01") vh.StartScene('p2after1');
		else if (m ~== "MAP02") { if (vh.ext != null && vh.ext.world != null) vh.ext.world.p2Done = true; vh.StartScene('p2travel'); }
		else if (m ~== "MAP09") Level.ExitLevel(0, false);
		else if (m ~== "MAP10" || m ~== "MAP03" || m ~== "MAP11") vh.StartScene('p2travel');
		else if (m ~== "MAP04") { if (!VrkB7Story.ViaBasement("MAP11")) Level.ExitLevel(0, false); }
		else if (m ~== "MAP05") { if (!VrkB7Story.ViaBasement("MAP06")) Level.ExitLevel(0, false); }
		else if (m ~== "MAP06") { if (!VrkB7Story.ViaBasement("MAP07")) Level.ExitLevel(0, false); }
		else if (m ~== "MAP12") { let c = VrkBasementChapter.Get(); if (c != null) { if (c.step < VrkBasementChapter.S_FREE) c.Free(); c.Leave(); } }
		else if (m ~== "MAP07") Console.PrintfEx(PRINT_NONOTIFY, "VRKB22 endtest: the finale (MAP07) reached: the chain is complete");
	}

	// b22_test 1: the Spark Fist in his hand and three dummies (one in front, two beside it) for a test with real clicks
	void TestTick(VrkHandler vh, Actor p)
	{
		EndTestTick(vh, p);
		let tc = CVar.FindCVar("b22_test");
		int tm = tc != null ? tc.GetInt() : 0;
		if (tm == 2 || tm == 3)
		{
			testTics++;
			if (tm == 2) p.GiveInventory("VrkB22SparkToken", 1);         // the Spark card would sit in front of the test
			// 2: the handwritten cards (a choice of three notes, then a card); 3: the Basement straight to free practice
			if (tm == 2 && testTics == 35 * 4) { if (vh.scActive) testTics--; else { Console.PrintfEx(PRINT_NONOTIFY, "VRKB22 test: the card scene"); vh.StartScene('b22cardtest'); } }
			if (tm == 3 && testTics == 35 * 5) { let c = VrkBasementChapter.Get(); if (c != null) { c.Free(); Console.PrintfEx(PRINT_NONOTIFY, "VRKB22 test: the Basement, visit %d, free practice", c.visit); } }
			return;
		}
		if (tm != 1) return;
		testTics++;
		if (testTics == 35 * 3 || (testTics > 35 * 3 && testTics % (35 * 20) == 0))
		{
			if (vh.scActive) { testTics--; return; }
			if (p.FindInventory("VrkSparkFist", true) == null) p.GiveInventory("VrkSpellSpark", 1);
			let w = p.FindInventory("VrkSparkFist", true);
			if (w != null) p.player.PendingWeapon = Weapon(w);
			p.GiveInventory("VrkB22SparkToken", 1);
			for (int i = 0; i < 3; i++)
			{
				double a = p.angle + (i == 0 ? 0 : (i == 1 ? 25 : -30));
				double d = i == 0 ? 52 : 120;
				Vector3 at = p.pos + (cos(a) * d, sin(a) * d, 0);
				let dm = Actor.Spawn("VrkDummy", at);
				if (dm != null) { dm.angle = dm.AngleTo(p); }
			}
			Name rw = p.player.ReadyWeapon != null ? p.player.ReadyWeapon.GetClassName() : 'none';
			Console.PrintfEx(PRINT_NONOTIFY, "VRKB22 test: spark fist (%s in hand), three dummies in front of him in %s", rw, level.MapName);
		}
	}

	// any key or mouse button while the automatic travel map is up: go now
	override bool InputProcess(InputEvent e)
	{
		if (e.Type != InputEvent.Type_KeyDown) return false;
		let vh = VrkHandler.Get();
		if (vh == null || vh.ext == null || !vh.scActive || vh.scMode != 21 || !vh.ext.b22Auto) return false;
		SendNetworkEvent("b22_skip");
		return false;
	}
	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Name != "b22_skip") return;
		let vh = VrkHandler.Get();
		if (vh != null && vh.ext != null) vh.ext.b22Skip = true;
	}
}
