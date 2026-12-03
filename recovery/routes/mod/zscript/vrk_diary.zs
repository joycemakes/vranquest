// DIARY (dev20): the diary and sticker book (DESIGN_PLAYTEST5.md A9 and I; the stickers and their conditions are
// STICKERS.md, approved by Chris on 2 December), the brochure's fourth tab, and the three status gauges from the original
// design (DESIGN.md: spiritual purity, sweat, the craving; build order step 4).
//
// The diary: the inside cover (the whole story: three stickers) and a page a level in story order, twelve (the Basement
// MAP12 and the Chamber MAP08 have their own). Each level page has its name, a drawn sticker for each one earned (an
// empty outline for the rest) with Vran's note under it, and three numbers: best score, deaths (the fewest knock-outs in
// a finished run) and best time (the Basement, a hub, shows dashes). Stickers are given by one line in the level's code
// at the moment the thing happens (VrkDiary.Award("MAPxx", "id"); Watch / Spoil / Mark for the conditions; MERGE.md).
// Progress is the CVar vrk_diary, printed as VRKPERSIST vrk_diary=... so the web page keeps it with the Chapters progress.
// A run starts when a page's level starts (a Chapters start, Play again, or walking in from the level before) and ends
// when the level is left by its normal exit to another page's map, or when the level marks itself done in vrk_done. The
// Hill (MAP07) is held while the Chamber (MAP08) is played in its middle and goes on afterwards.
//
// The gauges (VrkGaugeState, carried by Vran, so they go from level to level and into saved games):
//   spiritual purity 0..100 (starts at 50): up for the world's food (burrito 2, sushi 3, the rest 1), somewhere new (4),
//   good answers (the On Air quiz's oa_purity), a level won without cruelty (6, else 1); down for eating past full (2),
//   boredom (a minute standing still, then 1 every 15 s), hitting someone who is down, a friend or the Grandmother
//   (2 a blow, "for the pleasure of it"), and grandiosity (the finale's Take it: 40). The fuller it is, the further the
//   Mind Beam reaches (VrkDiaryHandler.BeamReach: 1000 to 2200 units, 1600 at 50 = as before; one hook in vrk_spells.zs).
//   sweat 0..100: thinking hard (Focus spent; twice as fast in On Air, the thick podcasting shirt) and taking blows;
//   dries slowly; a new level starts dry (he showered). Full: Vran says he wants a shower (VRK_V_RUDE8, recorded).
//   the craving: a thought bubble with one of the foods in the level; eating that one pays double (health and purity),
//   the bubble bursts into stars and a new craving comes a minute or two later.
// Drawn on the new HUD bar's dark margins (left: purity and sweat; right: the craving), or above the face when the
// screen is too narrow for margins (VrkGauges.Draw, one hook line in VrkHud.Draw).

// ===================================================================================================== the tables
// STICKERS.md (approved by Chris, 2 December): 12 pages and the inside cover, 48 stickers. Sticker k is a fixed index
// (below); its picture is the lump DYKkk, chosen by tools/build_diary_assets.py (a drawn cell, a reused cell, or a
// clean stand-in until UI_STICKERS3 is drawn).
class VrkDiary
{
	const NPAGES = 12;           // level pages 0..11
	const COVER = 12;            // the inside cover: the whole story
	const NSTK = 48;
	const SLOTS = 5;
	const BASEMENT = 6;

	static clearscope String PageMap(int pg)
	{
		static const String m[] = { "MAP01", "MAP02", "MAP09", "MAP10", "MAP03", "MAP04", "MAP12", "MAP11", "MAP05", "MAP06", "MAP07", "MAP08" };
		return (pg >= 0 && pg < NPAGES) ? m[pg] : "";
	}
	static clearscope int PageOf(String map)
	{
		String m = map.MakeUpper();
		for (int i = 0; i < NPAGES; i++) if (PageMap(i) == m) return i;
		return -1;
	}
	static clearscope bool NoNumbers(int pg) { return pg == BASEMENT || pg == COVER; }     // the Basement is a hub: dashes
	static clearscope int First(int pg)
	{
		static const int s[] = { 0, 4, 8, 12, 15, 19, 23, 26, 29, 34, 38, 42, 45 };
		return (pg >= 0 && pg <= COVER) ? s[pg] : 0;
	}
	static clearscope int Count(int pg)
	{
		static const int c[] = { 4, 4, 4, 3, 4, 4, 3, 3, 5, 4, 4, 3, 3 };
		return (pg >= 0 && pg <= COVER) ? c[pg] : 0;
	}
	static clearscope int Sticker(int pg, int slot) { return (slot >= 0 && slot < Count(pg)) ? First(pg) + slot : -1; }
	static clearscope int SlotOf(int pg, int k) { int s = k - First(pg); return (s >= 0 && s < Count(pg)) ? s : -1; }
	static clearscope int PageOfSticker(int k) { for (int pg = 0; pg <= COVER; pg++) if (SlotOf(pg, k) >= 0) return pg; return -1; }
	static clearscope String StickerId(int k)
	{
		static const String ids[] = {
			"scoop", "nobodyout", "reel", "nosign",                    // Now Showing
			"cleanbeam", "fob", "letter", "elevenrules",               // The Blue Light
			"quiz", "glass", "rikki", "notes",                         // On Air
			"queue", "passport", "nailgun",                            // The Passport Office
			"alive", "bear", "demon", "bigfoot",                       // Scandinavia
			"thirty", "gran", "forty", "outoflight",                   // The Gathering
			"emails", "range", "noticed",                              // The Basement
			"lunge", "redband", "weakness",                            // The Duel
			"number", "jeff", "tolerance", "countersigned", "approved", // Quebec
			"presses", "tower", "broadcast", "factcheck",              // Toronto
			"rikki2", "bout", "leaveit", "takeit",                     // The Hill
			"order", "unmade", "coldwhip",                             // The Chamber
			"ranked", "shalom", "nodeaths" };                          // the whole story (the cover)
		return (k >= 0 && k < NSTK) ? ids[k] : "";
	}
	// the outline's shape for a sticker not earned yet (the shape of its drawn cell)
	static clearscope bool Shield(int k)
	{
		static const int sh[] = { 0, 1, 0, 0,  0, 1, 0, 1,  0, 1, 1, 0,  0, 1, 1,  0, 0, 1, 0,  1, 0, 0, 1,  0, 1, 0,
			1, 0, 1,  0, 1, 1, 0, 0,  1, 0, 0, 0,  1, 0, 0, 1,  1, 0, 0,  1, 0, 0 };
		return k >= 0 && k < NSTK && sh[k] != 0;
	}
	static clearscope int IdIndex(String id)
	{
		// dev14's Quebec gives its stickers by LANGUAGE key (VrkPQHandler.Sticker)
		if (id == "$PQ_STK_NUMBER") id = "number";
		else if (id == "$PQ_STK_JEFF") id = "jeff";
		else if (id == "$PQ_STK_TOL") id = "tolerance";
		else if (id == "$PQ_STK_COUNTER") id = "countersigned";
		else if (id == "$PQ_STK_APPROVED") id = "approved";
		for (int k = 0; k < NSTK; k++) if (StickerId(k) == id) return k;
		return -1;
	}
	static clearscope String StickerName(int k) { return StringTable.Localize("$DY_S_" .. StickerId(k).MakeUpper()); }
	static clearscope String Note(int k) { return StringTable.Localize("$DY_N_" .. StickerId(k).MakeUpper()); }
	static clearscope String PageName(int pg) { return StringTable.Localize(String.Format("$DY_P%d", pg)); }
	// for the score only (seconds under it count): generous
	static clearscope int Par(int pg)
	{
		static const int p[] = { 480, 720, 900, 600, 900, 720, 600, 600, 900, 900, 900, 600 };
		return (pg >= 0 && pg < NPAGES) ? p[pg] : 600;
	}
	static clearscope String Clock(int s)
	{
		if (s < 0) return "-";
		if (s >= 3600) return String.Format("%d:%02d:%02d", s / 3600, (s / 60) % 60, s % 60);
		return String.Format("%d:%02d", s / 60, s % 60);
	}
	static clearscope int Bits(int m) { int n = 0; for (int i = 0; i < SLOTS; i++) if (m & (1 << i)) n++; return n; }
	// the nine weapons Ranked III counts (VrkHudArs entries 2..10), and their totals on the cover
	static clearscope int WeaponEntry(int i) { return 2 + i; }

	// ---- the stored diary (CVar vrk_diary): a token a page, `<a..l><bits>[_<best score>_<fewest deaths>_<best s>]`,
	// and the cover `m<bits>_<shalom bits>_<9 weapon kill totals>`
	static clearscope String Raw() { let c = CVar.FindCVar("vrk_diary"); return c != null ? c.GetString() : ""; }
	static clearscope String Letter(int pg) { String l = "abcdefghijklm"; return l.Mid(clamp(pg, 0, COVER), 1); }
	static clearscope String TokenOf(String raw, int pg)
	{
		Array<String> toks;
		raw.Split(toks, ",", TOK_SKIPEMPTY);
		String lead = Letter(pg);
		for (int i = 0; i < toks.Size(); i++) if (toks[i].Left(1) == lead) return toks[i].Mid(1);
		return "";
	}
	static clearscope void ReadPage(String raw, int pg, out int mask, out int score, out int deaths, out int secs)
	{
		mask = 0; score = 0; deaths = -1; secs = -1;
		String t = TokenOf(raw, pg);
		if (t.Length() == 0) return;
		Array<String> f;
		t.Split(f, "_", TOK_KEEPEMPTY);
		if (f.Size() >= 1) mask = f[0].ToInt();
		if (pg != COVER && f.Size() >= 4) { score = f[1].ToInt(); deaths = f[2].ToInt(); secs = f[3].ToInt(); }
	}
	// the cover's fields: 0 sticker bits, 1 Shalom bits, 2..10 the nine weapons' kill totals
	static clearscope int CoverField(String raw, int fi)
	{
		String t = TokenOf(raw, COVER);
		Array<String> f;
		t.Split(f, "_", TOK_KEEPEMPTY);
		return fi < f.Size() ? f[fi].ToInt() : 0;
	}
	static clearscope String Token(int pg, int mask, int score, int deaths, int secs)
	{
		if (mask == 0 && secs < 0) return "";
		String t = Letter(pg) .. mask;
		if (secs >= 0) t = t .. String.Format("_%d_%d_%d", max(score, 0), max(deaths, 0), secs);
		return t;
	}
	// a page open to play again: finished or reached in the Chapters progress, anything in the diary, the level he is in,
	// the first page, or the page after a finished one
	static clearscope bool Open(int pg, String raw)
	{
		if (pg == COVER) return false;
		if (pg <= 0) return pg == 0;
		let dc = CVar.FindCVar("vrk_done"), rc = CVar.FindCVar("vrk_reached");
		String done = dc != null ? dc.GetString() : "", reached = rc != null ? rc.GetString() : "";
		String m = PageMap(pg);
		if (done.IndexOf(m) >= 0 || reached.IndexOf(m) >= 0 || done.IndexOf(PageMap(pg - 1)) >= 0) return true;
		if (PageOf(level.MapName) == pg) return true;
		int a, b, c, d;
		ReadPage(raw, pg, a, b, c, d);
		return a != 0 || d >= 0;
	}

	// ---- for the levels: one line each (MERGE.md part B and the table for dev25)
	static play void Award(String map, String id) { let h = VrkDiaryHandler.Get(); if (h != null) h.DoAward(map, id, true); }
	static play void AwardQuiet(String map, String id) { let h = VrkDiaryHandler.Get(); if (h != null) h.DoAward(map, id, false); }
	// this run can no longer earn the sticker (help given, a rule broken)
	static play void Spoil(String id) { let h = VrkDiaryHandler.Get(); if (h != null && h.spoiled.Find(id) == h.spoiled.Size()) { h.spoiled.Push(id); VrkDiaryHandler.Log("spoiled " .. id); } }
	// "no knock-out from A to B": Watch at A (from now a knock-out spoils it), Award at B
	static play void Watch(String id) { let h = VrkDiaryHandler.Get(); if (h != null && h.watched.Find(id) == h.watched.Size()) { h.watched.Push(id); VrkDiaryHandler.Log("watching " .. id); } }
	static play void Unwatch(String id) { let h = VrkDiaryHandler.Get(); if (h != null) { int i = h.watched.Find(id); if (i < h.watched.Size()) h.watched.Delete(i); } }
	// something seen this run that a later sticker asks for (e.g. "graneat": the Grandmother said Eat.)
	static play void Mark(String flag) { let h = VrkDiaryHandler.Get(); if (h != null && h.marks.Find(flag) == h.marks.Size()) { h.marks.Push(flag); VrkDiaryHandler.Log("mark " .. flag); } }
	static play bool Marked(String flag) { let h = VrkDiaryHandler.Get(); return h != null && h.marks.Find(flag) < h.marks.Size(); }
	// a count this run (e.g. "lunge" blows on Jake while open); returns the new count
	static play int Count1(String name) { let h = VrkDiaryHandler.Get(); return h != null ? h.Bump(name) : 0; }
	// the five Shalom moments (DESIGN_SHALOM.md), any runs: SHALOM_n shown
	static play void Shalom(int n) { let h = VrkDiaryHandler.Get(); if (h != null) h.ShalomSeen(n); }
	static play int RunDeaths() { let h = VrkDiaryHandler.Get(); return h != null ? h.runDeaths : 0; }
}

// ===================================================================================================== the gauges (carried)
class VrkGaugeState : Inventory
{
	int purity;              // 0..100
	double sweat;            // 0..100
	int crave;               // -1 none, else the food kind (VrkDiaryHandler.FoodKind)
	int craveTics, craveWait;
	int fedTics, fedKind;    // the burst when it is fed
	int popTics;             // a new craving pops in
	int flashP, flashS;      // a change to show: >0 up, <0 down (counts towards 0)
	bool started;

	Default
	{
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		+INVENTORY.UNCLEARABLE
	}
}

// ===================================================================================================== the handler
class VrkDiaryHandler : StaticEventHandler
{
	// the run: one visit to a page's level
	int runPage;
	int runTics, runDeaths, runKills, runMask, runCruel;
	bool runDone, jumping, wasKO, wasDead;
	Array<String> spoiled, watched, marks, cntNames;
	Array<int> cntVals;
	String doneAtStart, lastNext;
	int tic;
	// the Hill's run held while the Chamber (MAP08) is played in the middle of it
	int hPage, hTics, hDeaths, hKills, hMask, hCruel;
	Array<String> hSpoiled, hWatched, hMarks;
	// the cover's running weapon totals: the HUD's kill credits as last seen this level
	int lastK[9];
	// the gauges
	int lastFocus, idleTics, cruelCool, sweatDry;
	bool sweatSaid, boredSaid, cruelSaid, grandDone;
	bool keepSweat;	// b11 (CODE_REVIEW B11): the level was entered by a load or as the same run: the sweat stays
	// the diary as last written (a server CVar set from play takes effect a tic later, so two writes in one tic must not
	// read the CVar back)
	String dcache;
	bool dvalid;
	// tests
	int openSerial;
	ui int openSeen;

	override void OnRegister() { runPage = -1; hPage = -1; SetOrder(1001); }

	static clearscope VrkDiaryHandler Get() { return VrkDiaryHandler(StaticEventHandler.Find("VrkDiaryHandler")); }
	static clearscope int CV(String n, int def = 0) { let c = CVar.FindCVar(n); return c != null ? c.GetInt() : def; }
	static clearscope VrkGaugeState Gs(Actor p) { return p != null ? VrkGaugeState(p.FindInventory("VrkGaugeState")) : null; }
	static void Log(String s) { Console.PrintfEx(PRINT_NONOTIFY, "VRKDIARY %s", s); }
	String PRaw() { if (!dvalid) { dcache = VrkDiary.Raw(); dvalid = true; } return dcache; }

	// ----------------------------------------------------------------------------- level start and end
	override void WorldLoaded(WorldEvent e)
	{
		tic = 0;
		dvalid = false;
		bool jumped = jumping;
		jumping = false;
		int pg = VrkDiary.PageOf(level.MapName);
		bool cont = runPage >= 0 && pg == runPage && !runDone && !jumped && (e.IsSaveGame || lastNext ~== level.MapName);
		keepSweat = cont || e.IsSaveGame;	// b11 (CODE_REVIEW B11)
		if (!e.IsSaveGame) grandDone = false;	// b11 (CODE_REVIEW B10)
		if (!cont && pg >= 0 && pg == hPage && !jumped && lastNext ~== level.MapName)
		{
			keepSweat = true;	// b11 (CODE_REVIEW B11): back on the Hill from the Chamber
			// back on the Hill from the Chamber: the Hill's run goes on where it was
			runPage = hPage; runTics = hTics; runDeaths = hDeaths; runKills = hKills; runMask = hMask; runCruel = hCruel;
			runDone = false;
			spoiled.Move(hSpoiled); watched.Move(hWatched); marks.Move(hMarks);
			hPage = -1;
			Log(String.Format("run goes on after the Chamber: page %d %s (%d s so far)", pg, level.MapName, runTics / 35));
		}
		else if (!cont)
		{
			runPage = pg;
			runTics = 0; runDeaths = 0; runKills = 0; runMask = 0; runCruel = 0;
			runDone = false;
			spoiled.Clear(); watched.Clear(); marks.Clear(); cntNames.Clear(); cntVals.Clear();
			if (pg == 0) watched.Push("nobodyout");                 // Now Showing: a knock-out of Vran spoils it
			if (jumped || pg != 11) hPage = -1;	// b11 (CODE_REVIEW B9): a held Hill run lasts only through the Chamber (page 11)
			if (pg >= 0) Log(String.Format("run starts: page %d %s%s", pg, level.MapName, jumped ? " (play again)" : ""));
		}
		else Log(String.Format("run goes on: page %d %s (%d s so far)", pg, level.MapName, runTics / 35));
		wasKO = false; wasDead = false;
		let dc = CVar.FindCVar("vrk_done");
		doneAtStart = dc != null ? dc.GetString() : "";
		lastNext = "";
		for (int i = 0; i < 9; i++) lastK[i] = -1;
		// the gauges
		sweatSaid = false; boredSaid = false; cruelSaid = false; idleTics = 0; sweatDry = 0;
		lastFocus = -1;
	}

	override void WorldUnloaded(WorldEvent e)
	{
		lastNext = e.NextMap;
		let escort = VrkTalk.Get(); if (escort != null && escort.skipping) { runPage = -1; return; }
		if (runPage < 0 || runDone || jumping || e.NextMap.Length() == 0) return;
		int np = VrkDiary.PageOf(e.NextMap);
		if (np == runPage) return;
		if (VrkDiary.PageMap(runPage) == "MAP07" && e.NextMap ~== "MAP08")
		{
			// the Hill is not over: it is held while the Chamber is played, and goes on when he comes back
			hPage = runPage; hTics = runTics; hDeaths = runDeaths; hKills = runKills; hMask = runMask; hCruel = runCruel;
			hSpoiled.Move(spoiled); hWatched.Move(watched); hMarks.Move(marks);
			Log("the Hill is held while the Chamber is played");
			runPage = -1;
			return;
		}
		Finish("left for " .. e.NextMap);
	}

	void RunDeath()
	{
		runDeaths++;
		for (int i = 0; i < watched.Size(); i++) VrkDiary.Spoil(watched[i]);
		Log(String.Format("a knock-out on page %d (%d this run)", runPage, runDeaths));
	}

	int Bump(String name)
	{
		int i = cntNames.Find(name);
		if (i == cntNames.Size()) { cntNames.Push(name); cntVals.Push(0); }
		cntVals[i]++;
		return cntVals[i];
	}

	void Finish(String why)
	{
		if (runPage < 0 || runDone) return;
		runDone = true;
		int pg = runPage;
		int secs = runTics / 35;
		int score = max(0, VrkDiary.Bits(runMask) * 100 + runKills * 10 + max(0, VrkDiary.Par(pg) - secs) - runDeaths * 50);
		int m, sc, de, se;
		VrkDiary.ReadPage(PRaw(), pg, m, sc, de, se);
		if (!VrkDiary.NoNumbers(pg))
		{
			sc = max(sc, score);
			de = de < 0 ? runDeaths : min(de, runDeaths);
			se = se < 0 ? secs : min(se, secs);
			WritePage(pg, m, sc, de, se);
		}
		Log(String.Format("page %d %s finished (%s): %d s, %d knock-outs, %d kills, stickers this run %d, score %d; best %d / %d / %d s",
			pg, VrkDiary.PageMap(pg), why, secs, runDeaths, runKills, VrkDiary.Bits(runMask), score, sc, de, se));
		// the cover: Ten Thousand, Easy = every level page but the Basement finished once with no knock-out
		int clean = 0;
		for (int i = 0; i < VrkDiary.NPAGES; i++)
		{
			if (i == VrkDiary.BASEMENT) continue;
			int a, b, c, d;
			VrkDiary.ReadPage(PRaw(), i, a, b, c, d);
			if (d >= 0 && c == 0) clean++;
		}
		if (clean >= VrkDiary.NPAGES - 1) DoAwardIdx(VrkDiary.COVER, VrkDiary.IdIndex("nodeaths"), true);
		// won without cruelty
		let p = players[0].mo;
		if (p != null) Purity(p, runCruel == 0 ? 6 : 1, runCruel == 0 ? "$GZ_R_CLEAN" : "$GZ_R_DONE", runCruel == 0);
	}

	// writes the whole store with one page (or the cover) changed; cover fields: shalom bits and the nine totals
	void WritePage(int pg, int mask, int score, int deaths, int secs, int shalom = -1, String kills = "")
	{
		String raw = PRaw();
		String res = "";
		for (int i = 0; i < VrkDiary.NPAGES; i++)
		{
			int m, sc, de, se;
			if (i == pg) { m = mask; sc = score; de = deaths; se = secs; }
			else VrkDiary.ReadPage(raw, i, m, sc, de, se);
			String t = VrkDiary.Token(i, m, sc, de, se);
			if (t.Length() == 0) continue;
			res = res.Length() > 0 ? res .. "," .. t : t;
		}
		// the cover
		int cm = pg == VrkDiary.COVER ? mask : VrkDiary.CoverField(raw, 0);
		int cs = shalom >= 0 ? shalom : VrkDiary.CoverField(raw, 1);
		String ck = kills;
		if (ck.Length() == 0) for (int i = 0; i < 9; i++) ck = ck .. "_" .. VrkDiary.CoverField(raw, 2 + i);
		String ct = String.Format("m%d_%d", cm, cs) .. ck;
		if (ct != "m0_0_0_0_0_0_0_0_0_0_0") res = res.Length() > 0 ? res .. "," .. ct : ct;
		if (res == raw) return;
		dcache = res; dvalid = true;
		let c = CVar.FindCVar("vrk_diary");
		if (c == null) return;
		c.SetString(res);
		Console.PrintfEx(PRINT_NONOTIFY, "VRKPERSIST vrk_diary=%s", res);
	}

	// ----------------------------------------------------------------------------- stickers
	void DoAward(String map, String id, bool loud)
	{
		int pg = VrkDiary.PageOf(map);
		if (pg < 0 || pg != VrkDiary.PageOf(level.MapName)) return;       // shared code running in another level
		int k = VrkDiary.IdIndex(id);
		if (k < 0) { Log("no such sticker " .. id); return; }
		DoAwardIdx(pg, k, loud);
	}

	void DoAwardIdx(int pg, int k, bool loud)
	{
		int slot = VrkDiary.SlotOf(pg, k);
		if (slot < 0) return;
		String id = VrkDiary.StickerId(k);
		if (pg != VrkDiary.COVER && spoiled.Find(id) < spoiled.Size()) { Log("not given (spoiled this run): " .. id); return; }
		if (runPage == pg)
		{
			if (runMask & (1 << slot)) return;
			runMask |= 1 << slot;
		}
		int m, sc, de, se;
		VrkDiary.ReadPage(PRaw(), pg, m, sc, de, se);
		bool fresh = !(m & (1 << slot));
		if (pg == VrkDiary.COVER && !fresh) return;
		WritePage(pg, m | (1 << slot), sc, de, se);
		Console.PrintfEx(PRINT_NONOTIFY, "VRKSTICKER %s %s (%s)", pg == VrkDiary.COVER ? "COVER" : VrkDiary.PageMap(pg), id, fresh ? "new" : "again");
		if (!loud) return;
		let dh = VrkDPHandler.Get();
		if (dh != null) dh.Announce(String.Format(StringTable.Localize(fresh ? "$DY_NEW" : "$DY_AGAIN"), VrkDiary.StickerName(k)), 105, false);
	}

	void ShalomSeen(int n)
	{
		if (n < 1 || n > 5) return;
		String raw = PRaw();
		int bits = VrkDiary.CoverField(raw, 1);
		if (bits & (1 << (n - 1))) return;
		bits |= 1 << (n - 1);
		WritePage(VrkDiary.COVER, VrkDiary.CoverField(raw, 0), 0, -1, -1, bits);
		Log(String.Format("Shalom %d seen (%d of 5)", n, VrkDiary.Bits(bits)));
		if (bits == 31) DoAwardIdx(VrkDiary.COVER, VrkDiary.IdIndex("shalom"), true);
	}

	// the cover's weapon totals (Ranked III) and the Basement's Range Day, both watched here (no level code)
	void CoverTick(PlayerPawn p)
	{
		let st = VrkHudHandler.St(p);
		bool moved = false;	// b11 (CODE_REVIEW B12): read the diary only when a kill credit has moved
		if (st != null) for (int j = 0; j < 9; j++) if (st.kills[VrkDiary.WeaponEntry(j)] != lastK[j]) moved = true;	// b11 (CODE_REVIEW B12)
		if (st != null && moved)	// b11 (CODE_REVIEW B12)
		{
			bool changed = false;
			int tot[9];
			String raw = PRaw();
			for (int i = 0; i < 9; i++)
			{
				int now = st.kills[VrkDiary.WeaponEntry(i)];
				tot[i] = VrkDiary.CoverField(raw, 2 + i);
				if (lastK[i] >= 0 && now > lastK[i]) { tot[i] += now - lastK[i]; changed = true; }
				lastK[i] = now;
			}
			if (changed)
			{
				String ks = "";
				int done = 0;
				for (int i = 0; i < 9; i++) { ks = ks .. "_" .. tot[i]; if (tot[i] >= 75) done++; }
				WritePage(VrkDiary.COVER, VrkDiary.CoverField(raw, 0), 0, -1, -1, -1, ks);
				if (done == 9) DoAwardIdx(VrkDiary.COVER, VrkDiary.IdIndex("ranked"), true);
			}
		}
		if (tic % 5 == 0 && level.MapName ~== "MAP12")
		{
			let it = ThinkerIterator.Create("VrkDummy");
			int n = 0, down = 0;
			for (let d = VrkDummy(it.Next()); d != null && n < 200; d = VrkDummy(it.Next())) { n++; if (d.downTics > 0) down++; }
			if (n >= 2 && down == n) DoAward("MAP12", "range", true);
		}
	}

	// ----------------------------------------------------------------------------- every tic
	override void WorldTick()
	{
		tic++;
		let p = players[0].mo;
		if (p == null || gamestate != GS_LEVEL) return;
		let gs = Gs(p);
		if (gs == null) { p.GiveInventory("VrkGaugeState", 1); gs = Gs(p); }
		if (gs != null && !gs.started) { gs.started = true; gs.purity = 50; gs.crave = -1; gs.craveWait = 35 * 20; }
		if (runPage >= 0 && !runDone)
		{
			runTics++;
			// knock-outs and deaths (not in the first tics: a level entered by ChangeLevel can show the old state once)
			let v = Vran(p);
			bool ko = v != null && v.knockedOut;
			bool dead = p.health <= 0 || (p.player != null && p.player.playerstate == PST_DEAD);
			if (tic > 5 && ko && !wasKO) RunDeath();
			else if (tic > 5 && dead && !wasDead && !ko) RunDeath();
			wasKO = ko;
			wasDead = dead;
			// the level marking itself done (the end card) ends the run there, before any closing scene
			if (tic % 10 == 0)
			{
				let dc = CVar.FindCVar("vrk_done");
				String d = dc != null ? dc.GetString() : "";
				String mn = level.MapName.MakeUpper();
				if (d != doneAtStart && d.IndexOf(mn) >= 0 && doneAtStart.IndexOf(mn) < 0) Finish("marked done");
			}
		}
		if (gs != null) GaugeTick(p, gs);
		CoverTick(p);
		TestTick(p, gs);
	}

	override void WorldThingDied(WorldEvent e)
	{
		if (e.Thing == null || !e.Thing.bIsMonster || e.Thing.bFriendly || e.Thing.player != null) return;
		let p = players[0].mo;
		let gs = Gs(p);
		if (gs != null) AddSweat(gs, 1.5);                         // and so is winning one
		if (runPage < 0 || runDone) return;
		runKills++;
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		let t = e.Thing;
		if (t == null || e.Damage <= 0) return;
		let p = players[0].mo;
		if (p == null) return;
		let gs = Gs(p);
		if (gs == null) return;
		if (t == p) { AddSweat(gs, e.Damage * 0.3); return; }      // a fight is hot work
		let src = e.DamageSource;
		if (src == null || src.player == null || cruelCool > 0) return;
		// for the pleasure of it: someone already down, a friend, the Grandmother
		bool down = false;
		let cr = VrkCrowd(t);
		if (cr != null && cr.flatTics > 0) down = true;
		bool cruel = down || t is "VrkAudrey" || t is "VrkP4Gran" || (t.bFriendly && t.player == null);
		if (!cruel) return;
		cruelCool = 35;
		runCruel++;
		Purity(p, -2, "$GZ_R_CRUEL", !cruelSaid);
		cruelSaid = true;
	}

	// ----------------------------------------------------------------------------- the gauges
	static int BeamReach(Actor p)
	{
		let gs = Gs(p);
		int pu = gs != null && gs.started ? gs.purity : 50;
		return 1000 + pu * 12;
	}

	static void Purity(Actor p, int d, String why, bool loud)
	{
		let gs = Gs(p);
		if (gs == null || d == 0) return;
		int was = gs.purity;
		gs.purity = clamp(gs.purity + d, 0, 100);
		gs.flashP = d > 0 ? 35 : -35;
		Console.PrintfEx(PRINT_NONOTIFY, "VRKGAUGE purity %d -> %d (%s)", was, gs.purity, StringTable.Localize(why));
		if (!loud) return;
		let dh = VrkDPHandler.Get();
		if (dh != null) dh.Announce(String.Format(StringTable.Localize(d > 0 ? "$GZ_UP" : "$GZ_DOWN"), abs(d), StringTable.Localize(why)), 90, false);
	}

	void AddSweat(VrkGaugeState gs, double d)
	{
		double was = gs.sweat;
		gs.sweat = clamp(gs.sweat + d, 0, 100);
		if (int(gs.sweat / 10) != int(was / 10)) { gs.flashS = d > 0 ? 20 : -20; Console.PrintfEx(PRINT_NONOTIFY, "VRKGAUGE sweat %d", int(gs.sweat)); }
		sweatDry = 0;
	}

	// what kind of food a thing is: 0 burrito, 1 sushi, 2 tea, 3 coffee, 4 hash brown, 5 hot chocolate, 6 dill; -1 other
	static clearscope int FoodKind(Actor f)
	{
		if (f == null) return -1;
		if (f is "VrkBurritoHalf" || f is "VrkBurrito" || f is "VrkBurritoGiant") return 0;
		if (f is "VrkNigiri" || f is "VrkSushiRoll" || f is "VrkSushiBoat") return 1;
		if (f is "VrkTea" || f is "VrkP3Tea") return 2;
		if (f is "VrkCoffee" || f is "VrkP3Coffee" || f is "VrkPOCoffee") return 3;
		if (f is "VrkHashBrown") return 4;
		if (f is "VrkP3HotChoc") return 5;
		if (f is "VrkP3Dill") return 6;
		return -1;
	}

	// from VrkFood.TryPickup (one hook line in vrk_items.zs): he has just eaten it
	static void Ate(Actor toucher, Inventory food, int before)
	{
		if (toucher == null || toucher.player == null || food == null) return;
		let gs = Gs(toucher);
		if (gs == null) return;
		int kind = FoodKind(food);
		int gain = kind == 0 ? (food.Amount >= 15 ? 2 : 1) : (kind == 1 ? 3 : 1);      // half a burrito: one
		if (before >= 100) { Purity(toucher, -2, "$GZ_R_FULL", true); return; }        // eating past full costs him
		if (kind >= 0 && kind == gs.crave)
		{
			toucher.GiveBody(food.Amount, max(food.MaxAmount, 100));                  // feeding the craving pays double
			gs.fedTics = 70; gs.fedKind = kind;
			gs.crave = -1; gs.craveTics = 0; gs.craveWait = Random(35 * 60, 35 * 120);
			Console.PrintfEx(PRINT_NONOTIFY, "VRKGAUGE craving fed (%d): double", kind);
			Purity(toucher, gain * 2, "$GZ_R_CRAVE", true);
			return;
		}
		Purity(toucher, gain, "$GZ_R_FOOD", false);
	}

	void GaugeTick(PlayerPawn p, VrkGaugeState gs)
	{
		if (gs.flashP > 0) gs.flashP--; else if (gs.flashP < 0) gs.flashP++;
		if (gs.flashS > 0) gs.flashS--; else if (gs.flashS < 0) gs.flashS++;
		if (gs.fedTics > 0) gs.fedTics--;
		if (gs.popTics > 0) gs.popTics--;
		if (cruelCool > 0) cruelCool--;
		if (tic == 5 && runPage >= 0)
		{
			// somewhere new: the first time this level is played (not yet in the Chapters progress)
			if (doneAtStart.IndexOf(VrkDiary.PageMap(runPage)) < 0 && runTics <= 6 && !(level.MapName ~== "MAP08")) Purity(p, 4, "$GZ_R_NEW", false);
			if (!(level.MapName ~== "MAP08") && !keepSweat) gs.sweat = 0;            // a new level starts dry	// b11 (CODE_REVIEW B11)
		}
		let vh = VrkHandler.Get();
		bool scene = vh != null && vh.SceneOpen();
		// sweat: thinking hard in the thick shirt (Focus spent), twice as fast in On Air's podcasting shirt
		int f = VrkSpells.Focus(p);
		if (lastFocus >= 0 && f < lastFocus) AddSweat(gs, (lastFocus - f) * (level.MapName ~== "MAP09" ? 0.6 : 0.3));
		lastFocus = f;
		if (++sweatDry >= 35 * 5) { sweatDry = 0; if (gs.sweat > 0) AddSweat(gs, -1); }
		if (gs.sweat >= 100 && !sweatSaid && !scene)
		{
			sweatSaid = true;
			Console.PrintfEx(PRINT_NONOTIFY, "VRKGAUGE sweat full");
			if (vh != null) vh.Bark("$VRK_V_RUDE8", true, p);
		}
		// boredom: a minute standing still outside a scene, then a point every 15 seconds
		bool still = !scene && p.vel.xy.Length() < 0.5 && p.player != null && p.player.cmd.buttons == 0 && p.player.cmd.yaw == 0;
		idleTics = still ? idleTics + 1 : 0;
		if (idleTics >= 35 * 60 && (idleTics - 35 * 60) % (35 * 15) == 0) { Purity(p, -1, "$GZ_R_BORED", !boredSaid); boredSaid = true; }
		// good answers: the On Air quiz pays into oa_purity (dev7's stand-in); take it and clear it
		let oc = CVar.FindCVar("oa_purity");
		if (oc != null && oc.GetInt() > 0) { int v = oc.GetInt(); oc.SetInt(0); Purity(p, v, "$GZ_R_ANSWERS", true); }
		// grandiosity: the finale's Take it (its own scene drains its stand-in bar: purityTics)
		if (!grandDone && level.MapName ~== "MAP07")
		{
			let p6 = VrkP6Handler(EventHandler.Find("VrkP6Handler"));
			if (p6 != null && p6.purityTics > 0) { grandDone = true; Purity(p, -40, "$GZ_R_GRAND", false); }
		}
		CraveTick(p, gs);
	}

	void CraveTick(PlayerPawn p, VrkGaugeState gs)
	{
		if (gs.crave < 0)
		{
			if (++gs.craveTics < gs.craveWait) return;
			gs.craveTics = 0;
			int k = PickFood();
			if (k < 0) { gs.craveWait = 35 * 30; return; }
			gs.crave = k; gs.popTics = 35;
			Console.PrintfEx(PRINT_NONOTIFY, "VRKGAUGE craving %d", k);
			return;
		}
		// none of it left in this level: it fades and another comes later
		if (tic % 350 == 0 && !FoodHere(gs.crave)) { gs.crave = -1; gs.craveTics = 0; gs.craveWait = 35 * 20; }
	}

	// a food kind that is lying about in this level (burritos and sushi twice as likely), or -1
	int PickFood()
	{
		int n[7];
		for (int i = 0; i < 7; i++) n[i] = 0;
		let it = ThinkerIterator.Create("VrkFood");
		Actor a;
		int guard = 0;
		for (a = Actor(it.Next()); a != null && guard < 4000; a = Actor(it.Next()))
		{
			guard++;
			let inv = Inventory(a);
			if (inv == null || inv.Owner != null || !inv.bSpecial) continue;
			int k = FoodKind(a);
			if (k >= 0) n[k]++;
		}
		int tot = 0;
		for (int i = 0; i < 7; i++) if (n[i] > 0) tot += i < 2 ? 2 : 1;
		if (tot == 0) return -1;
		int r = Random(0, tot - 1);
		for (int i = 0; i < 7; i++)
		{
			if (n[i] == 0) continue;
			r -= i < 2 ? 2 : 1;
			if (r < 0) return i;
		}
		return -1;
	}
	bool FoodHere(int kind)
	{
		let it = ThinkerIterator.Create("VrkFood");
		Actor a;
		int guard = 0;
		for (a = Actor(it.Next()); a != null && guard < 4000; a = Actor(it.Next()))
		{
			guard++;
			let inv = Inventory(a);
			if (inv != null && inv.Owner == null && inv.bSpecial && FoodKind(a) == kind) return true;
		}
		return false;
	}

	// ----------------------------------------------------------------------------- keys and the diary's buttons
	override bool InputProcess(InputEvent e)
	{
		if (e.Type != InputEvent.Type_KeyDown || gamestate != GS_LEVEL || players[consoleplayer].mo == null) return false;
		String bind = Bindings.GetBinding(e.KeyScan);
		if (e.KeyScan == 0x24 || bind ~== "vrk_diarykey")             // J: straight to the diary	// b11 (CODE_REVIEW B13)
		{
			let vh = VrkHandler.Get();
			if (vh == null || !vh.SceneOpen()) Menu.SetMenu('VrkDiaryBook');
			return true;
		}
		return false;
	}

	override void UiTick()
	{
		if (openSerial != openSeen && gamestate == GS_LEVEL && Menu.GetCurrentMenu() == null)
		{
			openSeen = openSerial;
			Menu.SetMenu('VrkDiaryBook');
		}
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Name == "vrkdiary_shalom") { ShalomSeen(e.Args[0]); return; }      // SHALOM_4 is shown in the brochure (ui)
		if (e.Name == "vrkdiary_replay")
		{
			int pg = e.Args[0];
			String m = VrkDiary.PageMap(pg);
			if (m.Length() == 0) return;
			Log(String.Format("play again: page %d %s", pg, m));
			jumping = true;
			// b11 (CODE_REVIEW B8): the reset keeps undroppable things, so take the kit mark, weapons and spells as TestKit does
			let kp = players[0].mo;	// b11 (CODE_REVIEW B8)
			if (kp != null)	// b11 (CODE_REVIEW B8)
			{
				let km = kp.FindInventory("VrkDPKitMark");	// b11 (CODE_REVIEW B8)
				if (km != null) { kp.RemoveInventory(km); km.Destroy(); }	// b11 (CODE_REVIEW B8)
				for (int k = 2; k < VrkHudArs.NARS; k++)	// b11 (CODE_REVIEW B8)
				{
					Class<Inventory> c = (Class<Inventory>)(VrkHudArs.Cls(k));	// b11 (CODE_REVIEW B8)
					let it = c != null ? kp.FindInventory(c) : null;	// b11 (CODE_REVIEW B8)
					if (it != null) { int si = VrkHudArs.SpellIdx(k); let b = VrkSpells.Book(kp); if (si >= 0 && b != null) b.learned[si] = 0; kp.RemoveInventory(it); it.Destroy(); }	// b11 (CODE_REVIEW B8)
				}
			}
			level.ChangeLevel(m, 0, CHANGELEVEL_RESETINVENTORY | CHANGELEVEL_RESETHEALTH | CHANGELEVEL_NOINTERMISSION, -1);
		}
	}

	// ----------------------------------------------------------------------------- test switches (cvarinfo.dy)
	void TestTick(PlayerPawn p, VrkGaugeState gs)
	{
		if (tic == 3)
		{
			int vp = CV("dy_purity", -1), vs = CV("dy_sweat", -1), vc = CV("dy_crave", -2);
			if (gs != null && vp >= 0) gs.purity = clamp(vp, 0, 100);
			if (gs != null && vs >= 0) gs.sweat = clamp(vs, 0, 100);
			if (gs != null && vc >= -1) { gs.crave = vc; gs.popTics = 35; gs.craveWait = 35 * 9999; }
		}
		int t = CV("dy_test");
		if (t > 0 && tic == 8)
		{
			let c = CVar.FindCVar("dy_test");
			if (c != null) c.SetInt(0);
			if (t == 1)
			{
				// a sample diary: some stickers and numbers on the first six pages
				let dc = CVar.FindCVar("vrk_diary");
				String sample = "a11_1420_0_402,b1_980_2_611,c5,d1_610_1_288,e9_1730_4_844,f2_400_3_700,g3,m0_7_61_12_75_30_5_0_0_9_2";
				if (dc != null) { dc.SetString(sample); dcache = sample; dvalid = true; Console.PrintfEx(PRINT_NONOTIFY, "VRKPERSIST vrk_diary=%s", sample); }
				Log("test: sample diary written");
			}
		}
		int ta = CV("dy_award"), tf = CV("dy_finish");
		if (ta > 0 && tic == ta && runPage >= 0)
		{
			for (int s = 0; s < VrkDiary.SLOTS; s++) { int k = VrkDiary.Sticker(runPage, s); if (k >= 0) DoAwardIdx(runPage, k, s == 0); }
			Log("test: every sticker of this page given");
			let ca = CVar.FindCVar("dy_award"); if (ca != null) ca.SetInt(0);
		}
		if (tf > 0 && tic == tf) { Finish("test"); let cf = CVar.FindCVar("dy_finish"); if (cf != null) cf.SetInt(0); }
		int o = CV("dy_open");
		if (o > 0 && tic == o) openSerial++;
		int fe = CV("dy_feed");
		if (fe > 0 && tic == fe && gs != null)
		{
			// eat the nearest food of the craving's kind where he stands (tests the double pay without walking)
			let it = ThinkerIterator.Create("VrkFood");
			Actor a;
			int guard = 0;
			for (a = Actor(it.Next()); a != null && guard < 4000; a = Actor(it.Next()))
			{
				guard++;
				let inv = Inventory(a);
				if (inv == null || inv.Owner != null || !inv.bSpecial || FoodKind(a) != gs.crave) continue;
				a.SetOrigin(p.pos, false);
				Log("test: the craved food moved to his feet");
				break;
			}
		}
	}
}

// ===================================================================================================== drawing the gauges
class VrkGauges ui
{
	// called from VrkHud.Draw (the new bar, outside the cinema): x0, y0 the bar's top left, u = bar height / 160
	static void Draw(Actor p, double x0, double y0, double barW, double barH, double u, int sw)
	{
		let gs = VrkDiaryHandler.Gs(p);
		if (gs == null || !gs.started) return;
		double gh = 128 * u, gy = y0 + 16 * u;
		double pw = gh / 3.0, sww = gh * 0.75, cw = gh * 1.03;
		double lx, sx, cx, cy;
		if (x0 >= pw + sww + 30 * u)
		{
			// the dark margins either side of the bar: purity and sweat on the left, the craving on the right
			sx = x0 - sww - 12 * u;
			lx = sx - pw - 8 * u;
			cx = x0 + barW + 12 * u;
			cy = gy;
		}
		else
		{
			// no margins (a narrow screen): small, standing on the bar above the face
			gh = 64 * u; gy = y0 - gh - 2 * u;
			pw = gh / 3.0; sww = gh * 0.75; cw = gh * 1.03;
			lx = x0 + 300 * u; sx = lx + pw + 4 * u; cx = sx + sww + 6 * u; cy = gy;
		}
		DrawPurity(gs, lx, gy, pw, gh);
		DrawSweat(gs, sx, gy, sww, gh);
		DrawCraving(gs, cx, cy, cw);
	}

	static void Pic(String name, double x, double y, double w, double h, double a = 1, int clipTop = -1, bool add = false)
	{
		TextureID t = TexMan.CheckForTexture(name, TexMan.Type_Any);
		if (!t.IsValid()) return;
		Screen.DrawTexture(t, false, x, y, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_Alpha, a, DTA_ClipTop, clipTop < 0 ? 0 : clipTop,
			DTA_LegacyRenderStyle, add ? STYLE_Add : STYLE_Translucent, DTA_LeftOffset, 0, DTA_TopOffset, 0);
	}

	static void DrawPurity(VrkGaugeState gs, double x, double y, double w, double h)
	{
		double f = clamp(gs.purity / 100.0, 0, 1);
		Pic("GZPUR0", x, y, w, h);
		// the glass runs from 17 % to 80 % of the picture: the light fills it from the bottom
		double top = y + h * (0.17 + 0.63 * (1 - f));
		if (f > 0) Pic("GZPUR1", x, y, w, h, 1, int(top));
		if (gs.flashP > 0) Pic("GZPUR1", x, y, w, h, gs.flashP / 35.0 * 0.8, int(top), true);
		else if (gs.flashP < 0) Screen.Dim(0xC02020, -gs.flashP / 35.0 * 0.45, int(x + w * 0.3), int(y + h * 0.17), int(w * 0.4), int(h * 0.63));
	}

	static void DrawSweat(VrkGaugeState gs, double x, double y, double w, double h)
	{
		double f = clamp(gs.sweat / 100.0, 0, 1);
		Pic("GZSWT0", x, y, w, h);
		if (f > 0.01) Pic("GZSWT1", x, y, w, h, f);
		if (gs.flashS > 0) Pic("GZSWT1", x, y, w, h, gs.flashS / 20.0 * 0.5, -1, true);
	}

	static void DrawCraving(VrkGaugeState gs, double x, double y, double w)
	{
		double h = w * 0.97;
		if (gs.crave >= 0)
		{
			// pops in: a quick grow
			double k = gs.popTics > 0 ? 1 - gs.popTics / 35.0 : 1;
			double s = 0.6 + 0.4 * (1 - (1 - k) * (1 - k));
			double ww = w * s, hh = h * s, xx = x + (w - ww) / 2, yy = y + (h - hh) / 2;
			Pic("GZCRV0", xx, yy, ww, hh);
			double fs = ww * 0.46;
			Pic("GZF" .. gs.crave, xx + ww * 0.54 - fs / 2, yy + hh * 0.43 - fs / 2, fs, fs);
		}
		else if (gs.fedTics > 0)
		{
			double a = gs.fedTics / 70.0;
			double s = 1 + (1 - a) * 0.3;
			double ww = w * s, hh = h * s;
			Pic("GZCRV1", x + (w - ww) / 2, y + (h - hh) / 2, ww, hh, a);
			double fs = w * 0.4 * a;
			if (fs > 1) Pic("GZF" .. gs.fedKind, x + w / 2 - fs / 2, y + h / 2 - fs / 2, fs, fs, a);
		}
	}
}

// ===================================================================================================== the diary tab
// Drawn by VrkArsenalMenu (vrk_brochure.zs) when its third tab is open: the open diary (DYBOOK, UI_DIARY) instead of the
// brochure's spread. First the inside cover (the whole story: three stickers, the totals, the nine weapon tallies and the
// Shalom count), then a page a level: on the left the level's name, the three numbers and the two stamps (Play again,
// Save picture); on the right its stickers, each with its name and, once earned, Vran's note in biro. A page turning
// sweeps a loose page (DYPAGE, UI_DIARYPAGE) across.
class VrkDiaryView ui
{
	int mask[13], score[13], deaths[13], secs[13];
	bool open[13];
	int shalom, kills[9];
	int shotMs, savedMs;
	bool shotSaid;
	double plX, plY, plW, plH, svX, svY, svW, svH;

	// the pages for the brochure's list (the cover, then 0..11), and the one to open on: the level he is in, else the cover
	int Fill(out Array<int> pages)
	{
		String raw = VrkDiary.Raw();
		pages.Push(VrkDiary.COVER);
		for (int i = 0; i <= VrkDiary.COVER; i++)
		{
			if (i < VrkDiary.COVER) pages.Push(i);
			VrkDiary.ReadPage(raw, i, mask[i], score[i], deaths[i], secs[i]);
			open[i] = VrkDiary.Open(i, raw);
		}
		shalom = VrkDiary.CoverField(raw, 1);
		for (int i = 0; i < 9; i++) kills[i] = VrkDiary.CoverField(raw, 2 + i);
		int here = VrkDiary.PageOf(level.MapName);
		Console.PrintfEx(PRINT_NONOTIFY, "VRKDIARY diary open on page %d (%s)", here, raw);
		return here >= 0 ? here + 1 : 0;
	}

	static void TabLabel(double x, double y, double w, double h, double a, bool on)
	{
		VrkArsenalMenu.Tex("HZTAB3", x, y + (on ? 0 : h * 0.12), w, h, a * (on ? 1 : 0.6));
		double ds = VrkHudHandler.DScale(Screen.GetHeight());
		Font f = VrkHudHandler.TFont();
		double sc2 = min(ds, h * 0.5 / max(1, f.GetHeight()));
		VrkArsenalMenu.Ink(StringTable.Localize("$DY_TAB"), x + w / 2, y + (on ? 0 : h * 0.12) + h * 0.52 - f.GetHeight() * sc2 / 2, sc2, Font.CR_BLACK, a * (on ? 1 : 0.7), true);
	}

	bool Shooting(int now) { return shotMs > 0 && now - shotMs < 700; }

	void Draw(VrkArsenalMenu m, double a, double off, double ds, int now)
	{
		int pg = m.pages[m.page];
		double bx = m.bx, by = m.by, bw = m.bw, bh = m.bh;
		Font f = VrkHudHandler.TFont();
		double lh = f.GetHeight() * ds;
		bool shot = Shooting(now);
		plW = 0; svW = 0;
		// ---- the left page
		double lx = bx + bw * 0.125 + off, lw = bw * 0.31, y = by + bh * 0.12;
		y = VrkArsenalMenu.Para(VrkDiary.PageName(pg), lx, y, lw, ds * 1.6, Font.CR_BLACK, a, true);
		int n = VrkDiary.Count(pg), got = VrkDiary.Bits(mask[pg]);
		y = VrkArsenalMenu.Para(String.Format(StringTable.Localize("$DY_COUNT"), got, n), lx, y + lh * 0.3, lw, ds, Font.CR_DARKRED, a, true);
		y += lh * 0.5;
		int tg = 0, tn = 0, td = 0, ts = 0;
		for (int i = 0; i <= VrkDiary.COVER; i++) { tg += VrkDiary.Bits(mask[i]); tn += VrkDiary.Count(i); if (i < VrkDiary.COVER && secs[i] >= 0) { td += deaths[i]; ts += secs[i]; } }
		if (pg == VrkDiary.COVER)
		{
			y = VrkArsenalMenu.Para(String.Format(StringTable.Localize("$DY_COVER_TOTALS"), tg, tn, td, VrkDiary.Clock(ts)), lx, y, lw, ds, Font.CR_BLACK, a);
			y = VrkArsenalMenu.Para(StringTable.Localize("$DY_COVER_RANKS"), lx, y + lh * 0.4, lw, ds, Font.CR_DARKRED, a);
			for (int i = 0; i < 9; i++)
			{
				String wn = VrkHudArs.Name(VrkDiary.WeaponEntry(i));
				double cx = lx + (i % 2) * lw * 0.5, cy = y + (i / 2) * lh * 1.05;
				VrkArsenalMenu.Ink(String.Format("%s %d/75", wn, min(kills[i], 75)), cx, cy, ds * 0.8, kills[i] >= 75 ? Font.CR_DARKGREEN : Font.CR_BLACK, a, false);
			}
			y += 5 * lh * 1.05;
			y = VrkArsenalMenu.Para(String.Format(StringTable.Localize("$DY_COVER_SHALOM"), VrkDiary.Bits(shalom)), lx, y + lh * 0.3, lw, ds, Font.CR_BLUE, a);
		}
		else if (VrkDiary.NoNumbers(pg))
		{
			y = VrkArsenalMenu.Para(String.Format(StringTable.Localize("$DY_BESTSCORE_S"), "-"), lx, y, lw, ds, Font.CR_DARKGRAY, a);
			y = VrkArsenalMenu.Para(String.Format(StringTable.Localize("$DY_DEATHS_S"), "-"), lx, y + lh * 0.2, lw, ds, Font.CR_DARKGRAY, a);
			y = VrkArsenalMenu.Para(String.Format(StringTable.Localize("$DY_BESTTIME"), "-"), lx, y + lh * 0.2, lw, ds, Font.CR_DARKGRAY, a);
		}
		else if (secs[pg] >= 0)
		{
			y = VrkArsenalMenu.Para(String.Format(StringTable.Localize("$DY_BESTSCORE"), score[pg]), lx, y, lw, ds, Font.CR_BLACK, a);
			y = VrkArsenalMenu.Para(String.Format(StringTable.Localize("$DY_DEATHS"), deaths[pg]), lx, y + lh * 0.2, lw, ds, Font.CR_BLACK, a);
			y = VrkArsenalMenu.Para(String.Format(StringTable.Localize("$DY_BESTTIME"), VrkDiary.Clock(secs[pg])), lx, y + lh * 0.2, lw, ds, Font.CR_BLACK, a);
		}
		else y = VrkArsenalMenu.Para(StringTable.Localize(open[pg] ? "$DY_NOTYET" : "$DY_LOCKED"), lx, y, lw, ds, Font.CR_DARKGRAY, a);
		if (shot)
		{
			// the picture to share: the game's name and the player's totals instead of the stamps
			if (!shotSaid)
			{
				shotSaid = true;
				Console.PrintfEx(PRINT_NONOTIFY, "VRKDIARYSHOT vranquest-diary-%s", pg == VrkDiary.COVER ? "cover" : VrkDiary.PageMap(pg).MakeLower());
			}
			double fy = max(by + bh * 0.62, y + lh * 0.8);
			VrkArsenalMenu.Ink(StringTable.Localize("$DY_SHOT_NAME"), lx + lw / 2, fy, ds * 2, Font.CR_DARKRED, a, true);
			double fy2 = fy + lh * 2.1;
			if (pg != VrkDiary.COVER) fy2 = VrkArsenalMenu.Para(String.Format(StringTable.Localize("$DY_SHOT_TOTALS"), tg, tn, td, VrkDiary.Clock(ts)), lx, fy2, lw, ds, Font.CR_BLACK, a, true);
			VrkArsenalMenu.Ink(StringTable.Localize("$DY_SHOT_SITE"), lx + lw / 2, fy2 + lh * 0.4, ds, Font.CR_BLUE, a, true);
		}
		else
		{
			plW = lw * 0.48; plH = plW * 0.32; plX = lx; plY = by + bh * 0.74;
			svW = plW; svH = plH; svX = lx + lw - svW; svY = plY;
			if (pg != VrkDiary.COVER) VrkArsenalMenu.Tex("DYPLAY", plX, plY, plW, plH, a * (open[pg] ? 1 : 0.3));
			VrkArsenalMenu.Tex("DYSAVE", svX, svY, svW, svH, a);
			if (!open[pg] || pg == VrkDiary.COVER) plW = 0;
			if (savedMs > 0 && now - savedMs < 3500)
				VrkArsenalMenu.Para(StringTable.Localize("$DY_SAVED"), lx, plY - lh * 2.4, lw, ds, Font.CR_BLUE, a, true);
		}
		// ---- the right page: a row a sticker, the sticker on the left, its name and Vran's note beside it
		double rx = bx + bw * 0.54 + off, rw = bw * 0.30, ry = by + bh * 0.11, rh = bh * 0.75;
		double rowH = min(rh / max(n, 1), bw * 0.16);
		double s = min(rowH * 0.8, bw * 0.085);
		double ts2 = ds * 0.8;                                      // the dialogue size (DScale is a step over it)
		for (int slot = 0; slot < n; slot++)
		{
			int k = VrkDiary.Sticker(pg, slot);
			double cy = ry + slot * rowH;
			bool have = (mask[pg] & (1 << slot)) != 0;
			if (have) VrkHudHandler.Tex(String.Format("DYK%02d", k), rx + s / 2, cy + s / 2, s, s, a, ((k * 37) % 11 - 5) * 1.2);
			else VrkHudHandler.Tex(VrkDiary.Shield(k) ? "DYSOS" : "DYSOR", rx + s / 2, cy + s / 2, s, s, a * 0.75);
			double tx = rx + s * 1.15, tw = rw - s * 1.15;
			double ty = VrkArsenalMenu.Para(VrkDiary.StickerName(k), tx, cy, tw, ts2, have ? Font.CR_BLACK : Font.CR_DARKGRAY, a);
			if (have) VrkArsenalMenu.Para(VrkDiary.Note(k), tx, ty, tw, ts2, Font.CR_BLUE, a);
		}
		// ---- the page turning: a loose page sweeps over from the gutter
		double fk = clamp((now - m.flipMs) / 260.0, 0, 1);
		if (fk < 1 && m.flipDir != 0)
		{
			double pw = bw * 0.34 * (1 - fk);
			double gx = bx + bw * 0.5;
			if (m.flipDir > 0) VrkArsenalMenu.Tex("DYPAGE", gx, by + bh * 0.08, pw, bh * 0.8, 1 - fk * 0.6);
			else VrkArsenalMenu.Tex("DYPAGE", gx - pw, by + bh * 0.08, pw, bh * 0.8, 1 - fk * 0.6);
		}
	}

	// a click on the diary's page: true when it was one of the stamps
	bool Click(VrkArsenalMenu m, double mx, double my)
	{
		int pg = m.pages[m.page];
		if (plW > 0 && VrkArsenalMenu.Hit(mx, my, plX, plY, plW, plH))
		{
			Console.PrintfEx(PRINT_NONOTIFY, "VRKDIARY play again pressed: page %d", pg);
			EventHandler.SendNetworkEvent("vrkdiary_replay", pg);
			m.Shut();
			return true;
		}
		if (svW > 0 && VrkArsenalMenu.Hit(mx, my, svX, svY, svW, svH))
		{
			shotMs = MSTime(); savedMs = shotMs + 700; shotSaid = false;
			Console.PrintfEx(PRINT_NONOTIFY, "VRKDIARY save picture pressed: page %d", pg);
			return true;
		}
		return false;
	}
}

// J: the brochure opened straight at the diary
class VrkDiaryBook : VrkArsenalMenu
{
	override void Init(Menu parent)
	{
		Super.Init(parent);
		Build(2);
	}
}
