// Part 2 (dev2): what VrkHandler hands over to. VrkHandler keeps the scene player, the speech boxes, the narration
// queue, barks and checkpoints; VrkExt adds, for every map:
//   - scene steps the episode-one player does not have: choose (a choice of answers), if / back / set (branches),
//     paper / write / unwrite (the writing desk: the letterhead with the words chosen so far), map / beam / reveal
//     (the travel map, a mind beam across it, a place appearing on it), rules (the house rules sheet)
//   - the travel map screen itself (a full-screen scene mode: the level is frozen while it is up)
//   - the chapter for the map being played (MAP02: VrkHomeChapter), which takes over the quest hooks
// VrkHandler calls in through one-line hooks (see dev2/MERGE.md). With no chapter (MAP01) nothing here changes
// episode one, except that its end card is followed by the travel map instead of the title screen.

class VrkChapter play
{
	VrkHandler h;
	VrkExt ext;

	virtual void Start(bool restored) {}
	virtual void Tick(PlayerPawn p) {}
	virtual void EveryTick() {}
	virtual bool SceneEvent(String ev) { return false; }
	virtual void SceneEnded(Name id) {}
	virtual Actor Talkable(PlayerPawn p) { return null; }
	virtual bool TalkTo(Actor who) { return false; }
	virtual clearscope String Objective() const { return ""; }
	virtual Actor Speaker(String who) { return null; }
	virtual bool KnockedOut(VrkCrowd c) { return false; }
	virtual clearscope String Prompt(Actor a) const { return ""; }
	virtual clearscope String RoomName(Vector2 at) const { return "?"; }
	virtual void RunTest(int n) {}
	virtual void TestTick(int t) {}
	virtual void Skip(int k) {}
	virtual ui void Render(RenderEvent e, int sw, int sh) {}
	virtual ui void DrawOverStill(String still, double px, double py, double pw, double ph) {}
}

class VrkExt play
{
	VrkHandler h;
	VrkWorld world;
	VrkChapter chapter;

	// ---- choices made in scenes (by name)
	Array<String> chNames;
	Array<int> chVals;
	// ---- the choose step
	Array<String> optKeys;
	String optName;
	int optCur;
	int optTics;
	int pickIdx;                 // test harness: the next digit of vrk_pick
	// ---- the writing desk
	String paper;                // "" none, "note", "letter"
	Array<String> written;       // LANGUAGE keys written on the paper so far
	// ---- the travel map
	const MAP_CHOOSE = 0;        // pick a place
	const MAP_BEAM = 2;          // a mind beam arcs from place to place
	const MAP_REVEAL = 3;        // a place appears
	int mapMode;
	bool mapIntro;               // the first time: only the Peninsula can be chosen
	bool autoNext;               // B8 (playtest five A3): the map shows the next level only; E or a click goes there
	// dev22 (A3 made fully automatic): the route draws itself, then the map goes by itself after 3 s (any key goes now)
	String b22Want;              // a level that ended asked for the map to this level (VrkB22Route.Request)
	int b22WantTics;
	bool b22Started;             // the map scene for b22Want has been started
	bool b22Pending;             // the map has just opened: decide the route in a few tics (vrk_done is read a tic late)
	bool b22Auto;                // the automatic map is up
	bool b22Gone;
	bool b22Skip;                // any key (VrkB22.InputProcess)
	String b22Map;               // the level it goes to
	int b22From, b22To;          // places on the map (b22From -1: none)
	int b22Tics;
	int b22PrevBtn, b22PrevMove;
	int mapPage;
	int mapCur;
	int mapHere;                 // where Vran is now (-1 nowhere on the map)
	int mapTics;
	String mapMsg;
	int mapMsgTics;
	Array<int> beamPts;
	int beamTics;
	bool beamDone;
	int revealIdx;
	String pendingMap;
	int moveCool;
	int prevDir;
	int prevBtnX;
	// ---- the house rules sheet
	Array<String> rules;
	int rulesNew;
	int rulesTics;

	const BEAM_LEG = 70;         // tics per leg of a beam
	const BEAM_LEAD = 24;        // the origin pulses before the beam leaves

	static VrkExt Create(VrkHandler h)
	{
		let x = new("VrkExt");
		x.h = h;
		x.mapHere = -1;
		return x;
	}

	// ---- level start. True: VrkHandler must not start episode one's own opening.
	bool Loaded(bool saved, bool reopen)
	{
		world = VrkWorld.Get();
		mapHere = VrkPlaces.ForMap(level.MapName);
		if (chapter == null && level.MapName ~== "MAP02")
		{
			chapter = new("VrkHomeChapter");
			chapter.h = h;
			chapter.ext = self;
		}
		if (chapter == null && level.MapName ~== "MAP10") { chapter = new("VrkPOChapter"); chapter.h = h; chapter.ext = self; }   // PO (dev8): the Passport Office
		if (chapter == null && level.MapName ~== "MAP03") { chapter = new("VrkP3Chapter"); chapter.h = h; chapter.ext = self; }   // P3: Undisclosed Location: Scandinavia
		if (chapter == null && level.MapName ~== "MAP11") { chapter = new("VrkP3DuelChapter"); chapter.h = h; chapter.ext = self; }   // P3: the duel (MAP11, same forest)
		if (chapter == null) { chapter = VrkBasement.ChapterFor(level.MapName); if (chapter != null) { chapter.h = h; chapter.ext = self; } }   // DP: the Basement (MAP12) and the test arena (DPARENA)
		if (chapter != null)
		{
			chapter.Start(saved || reopen);
			world.arriving = "";
			return true;
		}
		world.arriving = "";
		return reopen;                       // an area visited before (hub): it stays as it was left
	}

	// ---- test harness (VrkHandler.RunTest / TestTick hand over here first). True: handled.
	bool RunTest(int n)
	{
		if (chapter != null) { chapter.RunTest(n); return true; }
		if (n == 131 || n == 132)
		{
			Console.PrintfEx(PRINT_NONOTIFY, "VRKP2HUB in %s (reopened area keeps its state); test %d", level.MapName, n);
			return true;
		}
		return false;
	}

	bool TestTick(int t)
	{
		if (chapter != null) { chapter.TestTick(t); return true; }
		if (h.testScene == 131 && t == 40)
		{
			pendingMap = "MAP02";
			world.arriving = "PENINSULA";
			SceneEnded('travel');
			return true;
		}
		if (h.testScene == 132 && t == 30) { h.StartScene('p2after1'); return true; }
		return h.testScene == 131 || h.testScene == 132;
	}

	static bool TestOn() { let c = CVar.FindCVar("vrk_scene"); return c != null && c.GetInt() > 0; }

	// ---- choices
	clearscope int Choice(String n) const
	{
		int i = chNames.Find(n);
		return i < chNames.Size() ? chVals[i] : -1;
	}

	void SetChoice(String n, int v)
	{
		int i = chNames.Find(n);
		if (i < chNames.Size()) chVals[i] = v;
		else { chNames.Push(n); chVals.Push(v); }
		if (TestOn()) Console.PrintfEx(PRINT_NONOTIFY, "VRKP2 choice %s = %d", n, v);
	}

	// ---- scene steps. Returns -1 (not ours), 0 (done, carry on) or 1 (the scene waits).
	int Step(Array<String> w, bool silent)
	{
		String cmd = w[0];
		String a1 = w.Size() > 1 ? w[1] : "";
		if (cmd == "if")
		{
			if (w.Size() < 4 || Choice(a1) != w[2].ToInt()) return 0;
			String rest = w[3];
			for (int i = 4; i < w.Size(); i++) rest = rest .. " " .. w[i];
			return h.RunStep(rest, silent) ? 1 : 0;
		}
		if (cmd == "back") { if (!silent) h.scPos = max(0, h.scPos - a1.ToInt() - 1); return 0; }
		if (cmd == "set") { SetChoice(a1, w.Size() > 2 ? w[2].ToInt() : 0); return 0; }
		if (cmd == "paper")
		{
			if (a1 == "off") { paper = ""; h.scStill = ""; }
			else { paper = a1; written.Clear(); h.scStill = "UILETTR"; }
			return 0;
		}
		if (cmd == "write") { written.Push(a1); return 0; }
		if (cmd == "unwrite") { for (int i = 0; i < max(1, a1.ToInt()) && written.Size() > 0; i++) written.Pop(); return 0; }
		if (cmd == "choose")
		{
			optName = a1;
			optKeys.Clear();
			for (int i = 2; i < w.Size(); i++) optKeys.Push(w[i]);
			if (silent) { Picked(0); return 0; }
			optCur = 0;
			optTics = 0;
			h.scMode = 22;
			h.scTics = 0;
			return 1;
		}
		if (cmd == "map")
		{
			mapIntro = a1 == "intro";
			if (silent)
			{
				if (mapIntro) world.mapSeen = true;
				return 0;
			}
			OpenMap(MAP_CHOOSE);
			return 1;
		}
		if (cmd == "beam")
		{
			beamPts.Clear();
			for (int i = 1; i < w.Size(); i++) { int k = VrkPlaces.Find(w[i]); if (k >= 0) beamPts.Push(k); }
			int last = beamPts.Size() > 0 ? beamPts[beamPts.Size() - 1] : -1;
			if (silent || beamPts.Size() < 2) { if (last >= 0) world.Reveal(VrkPlaces.Id(last)); return 0; }
			mapIntro = false;
			OpenMap(MAP_BEAM);
			beamTics = 0;
			beamDone = false;
			mapPage = VrkPlaces.Page(beamPts[0]);
			mapCur = beamPts[0];
			return 1;
		}
		if (cmd == "reveal")
		{
			revealIdx = VrkPlaces.Find(a1);
			if (revealIdx < 0) return 0;
			world.Reveal(a1);
			if (silent) return 0;
			mapIntro = false;
			OpenMap(MAP_REVEAL);
			mapPage = VrkPlaces.Page(revealIdx);
			mapCur = revealIdx;
			return 1;
		}
		if (cmd == "rules")
		{
			if (silent) return 0;
			if (chapter != null) chapter.SceneEvent("buildrules");
			rulesTics = 0;
			h.scMode = 23;
			h.scTics = 0;
			return 1;
		}
		return -1;
	}

	void Picked(int k)
	{
		if (k < 0 || k >= optKeys.Size()) k = 0;
		SetChoice(optName, k);
		if (paper.Length() > 0) written.Push(optKeys[k]);
	}

	// ---- the travel map
	void OpenMap(int mode)
	{
		mapMode = mode;
		mapTics = 0;
		mapMsg = "";
		mapMsgTics = 0;
		moveCool = 10;
		prevDir = 0;
		pendingMap = "";
		h.scMode = 21;
		h.scTics = 0;
		h.scStill = "";
		if (mode == MAP_CHOOSE)
		{
			int start = mapIntro ? VrkPlaces.Find("CITY") : mapHere;
			if (start < 0) start = VrkPlaces.Find("PENINSULA");
			mapCur = start;
			mapPage = VrkPlaces.Page(start);
			if (mapIntro && !world.mapSeen)
			{
				world.mapSeen = true;
				h.NarStart("V2_HOME", false);
			}
			// dev22 (A3, Chris: "make it fully automated, or ... a glowing arrow"): the route to the next level draws
			// itself and the map goes there after 3 s; any key or click goes at once. Decided a few tics after opening
			// (VrkB22Route.Plan in EveryTick): the level's end sets vrk_done in this same tic and it reads old until the
			// next (the cause of MAP02's map picking PENINSULA). Other places are reached from Chapters.
			autoNext = false;
			b22Pending = true;
			b22Auto = false;
			b22Gone = false;
			b22Skip = false;
			b22Tics = 0;
			b22From = -1;
			b22PrevBtn = players[0].original_cmd.buttons;
			b22PrevMove = 1;
		}
		else { autoNext = false; b22Auto = false; b22Pending = false; }
	}

	clearscope bool Visible(int i) const
	{
		if (i < 0 || i >= VrkPlaces.COUNT) return false;
		if (!VrkPlaces.Hidden(i)) return true;
		return world != null && world.IsRevealed(VrkPlaces.Id(i));
	}

	// What choosing this place would do: 0 travel, 1 stay, 2 locked, 3 not built, 4 other page, 5 first time: not this one
	clearscope int PlaceState(int i) const
	{
		String id = VrkPlaces.Id(i);
		if (mapIntro) return id == "PENINSULA" ? 0 : 5;
		if (id == "LOWERMAIN") return 4;
		if (world == null || !world.IsOpen(id)) return 2;
		if (i == mapHere) return 1;
		if (VrkPlaces.Map(i).Length() == 0) return 3;
		return 0;
	}

	clearscope bool Lit(int i) const
	{
		int s = PlaceState(i);
		return s == 0 || s == 1 || s == 4 || s == 3;
	}

	void MoveCursor(int dir)
	{
		Vector2 d = dir == 1 ? (0, -1) : (dir == 2 ? (0, 1) : (dir == 3 ? (-1, 0) : (1, 0)));
		Vector2 at = (VrkPlaces.Px(mapCur), VrkPlaces.Py(mapCur));
		int best = -1;
		double bs = 1e9;
		for (int i = 0; i < VrkPlaces.COUNT; i++)
		{
			if (i == mapCur || VrkPlaces.Page(i) != mapPage || !Visible(i)) continue;
			Vector2 v = (VrkPlaces.Px(i), VrkPlaces.Py(i)) - at;
			double along = v dot d;
			if (along <= 2) continue;
			double perp = abs(v.x * d.y - v.y * d.x);
			if (perp > along * 2.2) continue;
			double score = along + perp * 1.6;
			if (score < bs) { bs = score; best = i; }
		}
		if (best >= 0) { mapCur = best; mapMsg = ""; }
	}

	void FlipPage()
	{
		mapPage = 1 - mapPage;
		int k = VrkPlaces.Find(mapPage == 1 ? "LOWERMAIN" : (mapHere >= 0 && VrkPlaces.Page(mapHere) == 0 ? VrkPlaces.Id(mapHere) : "PENINSULA"));
		if (mapIntro && mapPage == 0) k = VrkPlaces.Find("CITY");
		mapCur = k;
		mapMsg = "";
	}

	void SayOnMap(String key)
	{
		mapMsg = key;
		mapMsgTics = 0;
	}

	void SelectPlace()
	{
		int i = mapCur;
		int st = PlaceState(i);
		if (TestOn()) Console.PrintfEx(PRINT_NONOTIFY, "VRKP2 map select %s state %d", VrkPlaces.Id(i), st);
		switch (st)
		{
		case 0:
			if (VrkPlaces.Map(i) ~== level.MapName) { h.Advance(); return; }     // the first time, already here
			pendingMap = VrkPlaces.Map(i);
			world.arriving = VrkPlaces.Id(i);
			h.Advance();
			return;
		case 1: h.Advance(); return;
		case 2: SayOnMap(VrkPlaces.LockKey(i)); return;
		case 3: SayOnMap("$VRK2_MAP_NOTBUILT"); return;
		case 4: FlipPage(); mapCur = VrkPlaces.Find(mapHere >= 0 ? VrkPlaces.Id(mapHere) : "PENINSULA"); return;
		case 5: SayOnMap(VrkPlaces.Id(i) == "CITY" ? "$VRK2_MAP_JUSTLEFT" : VrkPlaces.LockKey(i)); return;
		}
	}

	// Called by VrkHandler.SceneTick while a scene step of ours waits (scene modes 20 and up).
	int b9SpaceHeld;
	bool b9TabGo;
	void SceneInput(int btn, bool pressed)
	{
		int fm = players[0].original_cmd.forwardmove, sm = players[0].original_cmd.sidemove, yw = players[0].original_cmd.yaw;
		int dir = 0;
		if (fm > 0) dir = 1;
		else if (fm < 0) dir = 2;
		else if (sm < 0) dir = 3;
		else if (sm > 0) dir = 4;
		else if (yw >= 300) dir = 3;
		else if (yw <= -300) dir = 4;
		bool step = false;
		if (dir != 0 && (dir != prevDir || moveCool <= 0)) { step = true; moveCool = dir == prevDir ? 6 : 12; }
		prevDir = dir;
		bool jump = (btn & BT_JUMP) && !(prevBtnX & BT_JUMP);
		prevBtnX = btn;

		// test harness: pick by itself (vrk_autoadv > 0), digits of vrk_pick in turn for the choices
		int autoAdv = CVar.FindCVar("vrk_autoadv").GetInt();
		bool hold = CVar.FindCVar("vrk_hold").GetBool();
		bool autoGo = !hold && autoAdv > 0 && h.scTics >= autoAdv * 2;

		if (h.scMode == 22)
		{
			optTics++;
			if (step && (dir == 1 || dir == 3)) optCur = (optCur + optKeys.Size() - 1) % optKeys.Size();
			if (step && (dir == 2 || dir == 4)) optCur = (optCur + 1) % optKeys.Size();
			if (autoGo)
			{
				String digits = CVar.FindCVar("vrk_pick").GetString();
				optCur = pickIdx < int(digits.Length()) ? clamp(int(digits.ByteAt(pickIdx)) - 48, 0, optKeys.Size() - 1) : 0;
				pickIdx++;
				pressed = true;
			}
			if (pressed && optTics > 8) { Picked(optCur); h.Advance(); }
			return;
		}
		if (h.scMode == 23)
		{
			if ((pressed || autoGo) && rulesTics > RulesFullTics()) h.Advance();
			else if (pressed) rulesTics = RulesFullTics() + 1;
			return;
		}
		if (h.scMode != 21) return;
		if (mapMode == MAP_BEAM || mapMode == MAP_REVEAL)
		{
			bool done = mapMode == MAP_BEAM ? beamDone : mapTics > 70;
			if ((pressed || autoGo) && done) { h.Advance(); return; }
			if (pressed && mapMode == MAP_BEAM) beamTics = 99999;          // hurry it along
			return;
		}
		// dev22: the automatic map: any key, click or step goes now; the harness goes at once; nothing to pick
		if (b22Auto || b22Pending)
		{
			int mv = (fm != 0 || sm != 0) ? 1 : 0;
			bool any = pressed || b22Skip || b9TabGo || (btn & ~b22PrevBtn) != 0 || (mv == 1 && b22PrevMove == 0);
			b22PrevBtn = btn; b22PrevMove = mv; b22Skip = false; b9TabGo = false;
			if (b22Auto && mapTics > 10 && any) { B22Go("a key or click"); return; }
			{ let mw = CVar.FindCVar("b8_mapwait"); if (mw != null && mw.GetInt() > 0) autoGo = false; }
			if (b22Auto && autoGo && mapTics > 20) B22Go("the test harness");
			return;
		}
		// b9 (playtest six item 4): holding Space (jump) also goes to the next level, as E or a click do
		if (autoNext && (btn & BT_JUMP)) { if (++b9SpaceHeld >= 8 && mapTics > 10) pressed = true; } else b9SpaceHeld = 0;
		if (b9TabGo) { b9TabGo = false; if (autoNext && mapTics > 10) pressed = true; }   // b9: Tab leaves the map (VrkB9Input)
		if (step && !autoNext) MoveCursor(dir);
		if (jump && !mapIntro && !autoNext) FlipPage();
		{ let mw = CVar.FindCVar("b8_mapwait"); if (mw != null && mw.GetInt() > 0) autoGo = false; }   // B8: a real press only
		if (autoGo && mapTics > 20)
		{
			// the first time: go home; otherwise stay where he is
			mapCur = mapIntro ? VrkPlaces.Find("PENINSULA") : (mapHere >= 0 ? mapHere : VrkPlaces.Find("PENINSULA"));
			// live builder: after a finished level the harness follows the story chain (the travel map's objective)
			int nxi = mapIntro ? -1 : VrkPlaces.Find(NextId());
			if (nxi >= 0 && PlaceState(nxi) == 0) { mapCur = nxi; mapPage = VrkPlaces.Page(nxi); }
			pressed = true;
		}
		if (pressed && mapTics > 10) SelectPlace();
	}

	int RulesFullTics() { return 20 + rules.Size() * 12; }

	// every tic, scenes or not
	void EveryTick()
	{
		if (moveCool > 0) moveCool--;
		mapTics++;
		mapMsgTics++;
		rulesTics++;
		if (h.scActive && h.scMode == 21 && mapMode == MAP_BEAM && !beamDone)
		{
			beamTics++;
			int legs = beamPts.Size() - 1;
			int leg = clamp((beamTics - BEAM_LEAD) / BEAM_LEG, 0, legs - 1);
			if (beamTics >= BEAM_LEAD) mapPage = VrkPlaces.Page(beamPts[leg + 1]);
			if (beamTics >= BEAM_LEAD + legs * BEAM_LEG)
			{
				beamDone = true;
				beamTics = BEAM_LEAD + legs * BEAM_LEG;
				mapTics = 0;
				int last = beamPts[legs];
				world.Reveal(VrkPlaces.Id(last));
				mapPage = VrkPlaces.Page(last);
				mapCur = last;
			}
		}
		// dev22: the automatic travel map
		if (h.scActive && h.scMode == 21 && mapMode == MAP_CHOOSE)
		{
			if (b22Pending && mapTics >= 3) { b22Pending = false; VrkB22Route.Plan(self); }
			if (b22Auto && !b22Gone)
			{
				b22Tics++;
				let mw = CVar.FindCVar("b8_mapwait");
				if (b22Tics >= 105 && !(mw != null && mw.GetInt() > 0)) B22Go("three seconds");
			}
		}
		if (b22Want.Length() > 0 && !b22Started)
		{
			b22WantTics++;
			if (!h.scActive) { b22Started = true; h.StartScene('b22travel'); }
			else if (b22WantTics > 35 * 30)        // never stuck: a scene that will not end; go on as before
			{
				String m = b22Want; b22Want = ""; b22Started = true;
				Console.PrintfEx(PRINT_NONOTIFY, "VRKB22 the map could not open in 30 s: straight on to %s", m);
				if (!VrkB7Story.ViaBasementNow(m)) Level.ChangeLevel(m, 0, CHANGELEVEL_NOINTERMISSION);
			}
		}
		if (chapter != null) chapter.EveryTick();
	}

	// dev22: the automatic map goes to its level
	void B22Go(String why)
	{
		if (!b22Auto || b22Gone) return;
		b22Started = false;	// b11 (CODE_REVIEW B15): a later Request in this level may open the map again
		if (b22Map ~== level.MapName) { b22Gone = true; b22Want = ""; h.Advance(); return; }      // b11 (CODE_REVIEW S1): never travel to the map he is on
		b22Gone = true;
		pendingMap = b22Map;
		if (b22To >= 0) world.arriving = VrkPlaces.Id(b22To);
		b22Want = "";
		Console.PrintfEx(PRINT_NONOTIFY, "VRKB22 the map goes to %s (%s) after %d tics: %s", b22Map, world.arriving, b22Tics, why);
		h.Advance();
	}

	// dev22: the route from where he was to the next level, drawn over 2 s (70 tics), with a glowing arrow travelling
	// along it; a place on the other page starts from the Lower Mainland's dot (Canada page) or the top right corner.
	ui Vector2 RoutePoint(Vector2 p0, Vector2 p1, double t)
	{
		Vector2 d = p1 - p0;
		double len = d.Length();
		Vector2 n = len > 0 ? (d.y / len, -d.x / len) : (0, -1);
		if (n.y > 0) n = -n;
		Vector2 c = (p0 + p1) / 2 + n * len * 0.22;
		return p0 * (1 - t) * (1 - t) + c * 2 * t * (1 - t) + p1 * t * t;
	}
	ui void DrawRoute(double px, double py, double s, bool head)
	{
		if (b22To < 0 || VrkPlaces.Page(b22To) != mapPage) return;
		Vector2 p1 = (px + VrkPlaces.Px(b22To) * s, py + VrkPlaces.Py(b22To) * s);
		Vector2 p0;
		if (b22From >= 0 && VrkPlaces.Page(b22From) == mapPage && b22From != b22To) p0 = (px + VrkPlaces.Px(b22From) * s, py + VrkPlaces.Py(b22From) * s);
		else if (mapPage == 1) { int lm = VrkPlaces.Find("LOWERMAIN"); p0 = (px + VrkPlaces.Px(lm) * s, py + VrkPlaces.Py(lm) * s); }
		else p0 = (px + 630 * s, py + 12 * s);
		double t = clamp(b22Tics / 70.0, 0, 1);
		int segs = 40;
		Vector2 prev = p0;
		Vector2 hd = p0, hb = p0;
		for (int k = 1; k <= segs; k++)
		{
			double tk = k / double(segs);
			if (tk > t) tk = t;
			Vector2 q = RoutePoint(p0, p1, tk);
			if (!head)
			{
				if (k % 2 == 1 || t >= 1)                              // dashes while it draws, whole when it has arrived
				{
					Screen.DrawThickLine(prev.x, prev.y, q.x, q.y, 14 * s, Color(255, 0xFF, 0xB0, 0x30), 70);
					Screen.DrawThickLine(prev.x, prev.y, q.x, q.y, 5 * s, Color(255, 0xFF, 0xE0, 0x80), 230);
				}
			}
			hb = prev; hd = q;
			prev = q;
			if (tk >= t) break;
		}
		if (!head) return;
		// the arrow: a glowing dot and a chevron pointing along the route; when it has arrived it pulses on the place
		Vector2 dv = hd - hb;
		double dl = dv.Length();
		if (dl < 0.01) { dv = p1 - p0; dl = max(dv.Length(), 0.01); }
		dv = dv / dl;
		Vector2 nv = (-dv.y, dv.x);
		double pulse = 1.0 + 0.25 * sin(b22Tics * 14.0);
		TextureID g = TexMan.CheckForTexture("VMBORIG", TexMan.Type_Any);
		double gs = 30 * s * pulse;
		if (g.IsValid())
			Screen.DrawTexture(g, false, hd.x - gs * 0.75, hd.y - gs / 2, DTA_DestWidthF, gs * 1.5, DTA_DestHeightF, gs,
				DTA_LegacyRenderStyle, STYLE_Add, DTA_TopOffset, 0, DTA_LeftOffset, 0);
		double al = 14 * s * pulse;
		Vector2 tip = hd + dv * al * 0.6;
		Vector2 l = tip - dv * al + nv * al * 0.7, r = tip - dv * al - nv * al * 0.7;
		Screen.DrawThickLine(l.x, l.y, tip.x, tip.y, 9 * s, Color(255, 0xFF, 0x90, 0x20), 120);
		Screen.DrawThickLine(r.x, r.y, tip.x, tip.y, 9 * s, Color(255, 0xFF, 0x90, 0x20), 120);
		Screen.DrawThickLine(l.x, l.y, tip.x, tip.y, 4 * s, Color(255, 0xFF, 0xF4, 0xC0), 255);
		Screen.DrawThickLine(r.x, r.y, tip.x, tip.y, 4 * s, Color(255, 0xFF, 0xF4, 0xC0), 255);
		if (t >= 1)
		{
			TextureID st = TexMan.CheckForTexture("VMBARRV", TexMan.Type_Any);
			double k2 = 1.0 + ((b22Tics - 70) % 35) / 25.0, a2 = clamp(1.0 - ((b22Tics - 70) % 35) / 35.0, 0, 1);
			double sz = 40 * s * k2;
			if (st.IsValid())
				Screen.DrawTexture(st, false, p1.x - sz / 2, p1.y - sz / 2, DTA_DestWidthF, sz, DTA_DestHeightF, sz, DTA_Alpha, a2,
					DTA_LegacyRenderStyle, STYLE_Add, DTA_TopOffset, 0, DTA_LeftOffset, 0);
		}
	}

	bool SceneEnded(Name id)
	{
		if (pendingMap.Length() > 0)
		{
			String m = pendingMap;
			pendingMap = "";
			Console.PrintfEx(PRINT_NONOTIFY, "VRKP2 travel to %s (%s)", m, world.arriving);
			if (chapter != null) chapter.SceneEnded('travel');
			if (VrkB7Story.ViaBasementNow(m)) return true;   // B7: Jake's Basement first when the story says so (dev22: Now, the map has been shown)
			Level.ChangeLevel(m, 0, CHANGELEVEL_NOINTERMISSION);
			return true;
		}
		if (chapter != null) { chapter.SceneEnded(id); return true; }
		return false;
	}

	// Episode one's end card has gone: the travel map instead of the title screen.
	bool AfterFinish()
	{
		if (!(level.MapName ~== "MAP01")) return false;
		h.StartScene('p2after1');
		return true;
	}

	void Script(Name id, out Array<String> s)
	{
        VrkBoutPhoneScripts.Get(id, s); if (s.Size() > 0) return;
		VrkTalkScripts.Get(id, s); if (s.Size() > 0) return;
		if (id == 'p2after1' || id == 'p2map') { s.Push("map intro"); return; }
		if (id == 'p2travel') { s.Push("map open"); return; }
		VrkB22Scripts.Get(id, s); if (s.Size() > 0) return;                                   // dev22: the automatic map, the Spark card, Shalom 3
		VrkDPScripts.Get(id, s); if (s.Size() > 0) return;                                    // DP: the Basement's scenes and Jake's drills
		VrkP3Scripts.Get(id, s); if (s.Size() > 0) return;                                  // P3: Undisclosed Location: Scandinavia
		VrkHomeScripts.Get(id, s);
		if (s.Size() == 0) VrkPOScripts.Get(id, s);                       // PO (dev8): the Passport Office
	}

	clearscope String PromptFor(Actor a) const
	{
		if (a == null || chapter == null) return "";
		return chapter.Prompt(a);
	}

	// =================================================================================================== drawing
	ui void PictureRect(int sw, int sh, out double px, out double py, out double pw, out double ph)
	{
		px = 0; py = 0; pw = sw; ph = sh;
		if (double(sw) / sh > 1.5) { ph = sh; pw = sh * 1.5; px = (sw - pw) / 2; }
		else { pw = sw; ph = sw / 1.5; py = (sh - ph) / 2; }
	}

	ui void DrawStill(String still, int sw, int sh)
	{
		double px, py, pw, ph;
		PictureRect(sw, sh, px, py, pw, ph);
		Screen.Dim(0, 1.0, 0, 0, sw, sh);
		TextureID tex = TexMan.CheckForTexture(still, TexMan.Type_Any);
		if (tex.IsValid()) Screen.DrawTexture(tex, false, px, py, DTA_DestWidthF, pw, DTA_DestHeightF, ph);
		DrawOverStill(still, px, py, pw, ph);
	}

	// Called by VrkHandler.DrawScene. True: the whole scene picture was drawn here.
	ui bool DrawScene(RenderEvent e, int sw, int sh)
	{
		int m = h.scMode;
		if (m == 21) { DrawMap(sw, sh); return true; }
		if (m == 22)
		{
			if (h.scStill.Length() > 0) DrawStill(h.scStill, sw, sh);
			DrawChoices(sw, sh);
			return true;
		}
		if (m == 23)
		{
			if (h.scStill.Length() > 0) DrawStill(h.scStill, sw, sh);
			else Screen.Dim(0, 0.55, 0, 0, sw, sh);
			DrawRules(sw, sh);
			return true;
		}
		return false;
	}

	// After a still is drawn: the words on the letterhead, and the chapter's own touches.
	ui void DrawOverStill(String still, double px, double py, double pw, double ph)
	{
		if (still == "UILETTR" && paper.Length() > 0) DrawPaper(px, py, pw, ph);
		if (chapter != null) chapter.DrawOverStill(still, px, py, pw, ph);
	}

	ui void DrawPaper(double px, double py, double pw, double ph)
	{
		int sh = Screen.GetHeight();
		Font f = h.SpeechFont(sh);
		int sc = max(h.SpeechScale(sh), int(ph / 330.0));        // b6: never smaller than the dialogue
		double fh = f.GetHeight() * sc;
		double x = px + pw * 0.075, y = py + ph * 0.345, maxw = pw * 0.85;
		double lh = max(fh * 1.25, ph * 0.054);
		Color ink = Color(255, 0x22, 0x26, 0x50);
		String hdr = StringTable.Localize(paper == "letter" ? "$VRK2_PAPER_LETTER" : "$VRK2_PAPER_NOTE");
		h.SpeechText(f, x, y - lh * 1.1, hdr, Color(255, 0x80, 0x60, 0x40), 1.0, sc);
		for (int i = 0; i < written.Size(); i++)
		{
			String t = StringTable.Localize("$" .. written[i]);
			BrokenLines bl = f.BreakLines(t, int(maxw / sc));
			for (int k = 0; k < bl.Count(); k++)
			{
				h.SpeechText(f, x + (k > 0 ? fh : 0), y, bl.StringAt(k), ink, 1.0, sc);
				y += lh;
			}
		}
		// the pen: a blinking caret where the next words go, while a choice is up
		if (h.scMode == 22 && (level.maptime / 12) % 2 == 0) Screen.Dim(0x222650, 1.0, int(x), int(y + fh * 0.1), int(sc * 2), int(fh));
	}

	ui void DrawChoices(int sw, int sh)
	{
		if (VrkB22Cards.DrawChoices(self, sw, sh)) return;          // dev22 (DESIGN_HUD 0b): the handwritten cards
		Font f = h.SpeechFont(sh);
		int sc = h.SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		double lh = floor(fh * 1.5);
		double pad = floor(fh * 0.8);
		double maxw = sw * 0.62;
		double tw = 0;
		Array<String> txt;
		for (int i = 0; i < optKeys.Size(); i++)
		{
			String t = StringTable.Localize("$" .. optKeys[i]);
			txt.Push(t);
			tw = max(tw, min(maxw, f.StringWidth(t) * sc));
		}
		String hint = StringTable.Localize("$VRK2_CHOOSE_HINT");
		tw = max(tw, f.StringWidth(hint) * sc);
		double cw = fh * 3.2;                       // room for the burrito
		double w = tw + cw + pad * 2, hgt = txt.Size() * lh + pad * 2 + lh;
		double x = floor((sw - w) / 2), y = floor(sh - hgt - sh * 0.06);
		h.FlatBox(x, y, w, hgt, true, 0.94);
		for (int i = 0; i < txt.Size(); i++)
		{
			bool cur = i == optCur;
			double ty = y + pad + i * lh;
			String t = txt[i];
			// long options are trimmed to the box
			while (f.StringWidth(t) * sc > maxw && t.Length() > 4) t = t.Left(t.Length() - 4) .. "...";
			h.SpeechText(f, x + pad + cw, ty, t, cur ? Color(255, 0xF2, 0xC8, 0x5A) : Color(255, 0xD8, 0xD0, 0xBC), 1.0, sc);
			if (cur) DrawBurrito(x + pad, ty - fh * 0.1, fh * 1.15);
		}
		h.SpeechText(f, x + pad, y + hgt - pad - fh, hint, Color(255, 0x90, 0x88, 0x78), 0.9, sc);
	}

	ui void DrawBurrito(double x, double y, double hgt)
	{
		TextureID t = TexMan.CheckForTexture((level.maptime / 10) % 2 ? "M_VCUR2" : "M_VCUR1", TexMan.Type_Any);
		if (!t.IsValid()) return;
		Vector2 s = TexMan.GetScaledSize(t);
		double w = hgt * s.x / s.y;
		Screen.DrawTexture(t, false, x, y, DTA_DestWidthF, w, DTA_DestHeightF, hgt, DTA_TopOffset, 0, DTA_LeftOffset, 0);
	}

	ui void DrawRules(int sw, int sh)
	{
		Font f = h.SpeechFont(sh);
		int sc = h.SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		double lh = floor(fh * 1.3);
		double w = min(sw * 0.7, fh * 34), hgt = (rules.Size() + 3) * lh;
		hgt = min(hgt, sh * 0.92);
		double x = floor((sw - w) / 2), y = floor((sh - hgt) / 2);
		h.FlatBox(x, y, w, hgt, false, 0.97);
		String title = StringTable.Localize("$VRK2_RULES_TITLE");
		h.SpeechText(f, x + (w - f.StringWidth(title) * sc) / 2, y + lh * 0.6, title, Color(255, 0x3A, 0x2A, 0x18), 1.0, sc);
		int shown = clamp((rulesTics - 10) / 12 + 1, 0, rules.Size());
		int first = rules.Size() - rulesNew;
		int maxLines = int((hgt - lh * 2.5) / lh);
		int from = max(0, shown - maxLines);
		for (int i = from; i < shown; i++)
		{
			bool isNew = i >= first;
			h.SpeechText(f, x + fh * 1.5, y + lh * (2.0 + i - from), rules[i], isNew ? Color(255, 0xA0, 0x18, 0x18) : Color(255, 0x4A, 0x40, 0x38), 1.0, sc);
		}
	}

	ui void DrawMap(int sw, int sh)
	{
		double px, py, pw, ph;
		PictureRect(sw, sh, px, py, pw, ph);
		Screen.Dim(0, 1.0, 0, 0, sw, sh);
		TextureID tex = TexMan.CheckForTexture(mapPage == 0 ? "VMAPLOW" : "VMAPCAN", TexMan.Type_Any);
		if (tex.IsValid()) Screen.DrawTexture(tex, false, px, py, DTA_DestWidthF, pw, DTA_DestHeightF, ph);
		double s = pw / 640.0;
		Font f = h.SpeechFont(sh);
		int sc = h.SpeechScale(sh);
		double fh = f.GetHeight() * sc;

		// the title plate
		String title = StringTable.Localize(mapPage == 0 ? "$VRK2_MAP_LOWER" : "$VRK2_MAP_CANADA");
		double tw = f.StringWidth(title) * sc * 2;
		h.FlatBox(px + pw * 0.5 - tw / 2 - fh, py + 6 * s, tw + fh * 2, fh * 2 + 8, true, 0.88);
		h.SpeechText(f, px + pw * 0.5 - tw / 2, py + 6 * s + 4, title, Color(255, 0xF2, 0xC8, 0x5A), 1.0, sc * 2);

		// the off-map corner for places beyond the edge
		if (mapPage == 1 && Visible(VrkPlaces.Find("SCANDI")))
			Screen.Dim(0x0A0E20, 0.7, int(px + 548 * s), int(py + 4 * s), int(88 * s), int(66 * s));

		// the beam under the icons
		if (mapMode == MAP_BEAM) DrawBeams(px, py, s);
		if (b22Auto) DrawRoute(px, py, s, false);                     // dev22: the route to the next level

		double isz = 34 * s;
		for (int i = 0; i < VrkPlaces.COUNT; i++)
		{
			if (VrkPlaces.Page(i) != mapPage || !Visible(i)) continue;
			// a revealed place fades in when its beam lands (or when it is revealed)
			double a = 1.0;
			if (mapMode == MAP_BEAM && beamPts.Size() > 0 && i == beamPts[beamPts.Size() - 1] && !beamDone) continue;
			if ((mapMode == MAP_BEAM || mapMode == MAP_REVEAL) && i == mapCur) a = clamp(mapTics / 30.0, 0, 1);
			DrawPlace(i, px + VrkPlaces.Px(i) * s, py + VrkPlaces.Py(i) * s, isz, a, f, sc, fh, px + pw);
		}

		// arrival star over a place that has just appeared
		if ((mapMode == MAP_BEAM && beamDone) || mapMode == MAP_REVEAL)
		{
			TextureID st = TexMan.CheckForTexture("VMBARRV", TexMan.Type_Any);
			if (st.IsValid() && mapTics < 60)
			{
				double k = 1.0 + mapTics / 20.0, al = clamp(1.0 - mapTics / 60.0, 0, 1);
				double sz = 40 * s * k;
				Screen.DrawTexture(st, false, px + VrkPlaces.Px(mapCur) * s - sz / 2, py + VrkPlaces.Py(mapCur) * s - sz / 2,
					DTA_DestWidthF, sz, DTA_DestHeightF, sz, DTA_Alpha, al, DTA_LegacyRenderStyle, STYLE_Add, DTA_TopOffset, 0, DTA_LeftOffset, 0);
			}
		}

		if (b22Auto) DrawRoute(px, py, s, true);                      // dev22: its glowing arrow, over the icons
		// the burrito cursor (choosing only)
		if (mapMode == MAP_CHOOSE && !b22Auto && !b22Pending && mapCur >= 0 && VrkPlaces.Page(mapCur) == mapPage)
		{
			double bob = sin(mapTics * 12.0) * 3 * s;
			double ch = 20 * s;
			DrawBurrito(px + VrkPlaces.Px(mapCur) * s - isz / 2 - ch * 2.35 + bob, py + VrkPlaces.Py(mapCur) * s - ch / 2, ch);
		}

		// the maps are in his own hand (his first job was drawing mining maps): the signature in the corner
		String sig = StringTable.Localize("$VRK2_SIGNATURE");
		h.SpeechText(f, px + pw - f.StringWidth(sig) * sc - fh * 0.8, py + fh * 0.6, sig, Color(255, 0x3A, 0x2A, 0x18), 0.85, sc);

		// the panel at the bottom: where the cursor is, and what choosing it would do
		DrawMapPanel(sw, sh, f, sc, fh);
	}

	ui void DrawPlace(int i, double cx, double cy, double isz, double a, Font f, int sc, double fh, double labelMaxX)
	{
		bool lit = Lit(i);
		bool never = VrkPlaces.Id(i) == "WESTVA" || VrkPlaces.Id(i) == "MELBOURNE";
		TextureID t = TexMan.CheckForTexture(VrkPlaces.IconLump(i), TexMan.Type_Any);
		if (i == mapHere && mapMode == MAP_CHOOSE)
		{
			TextureID o = TexMan.CheckForTexture("VMBORIG", TexMan.Type_Any);
			double k = 1.35 + 0.15 * sin(mapTics * 8.0);
			if (o.IsValid())
				Screen.DrawTexture(o, false, cx - isz * k * 0.75, cy - isz * k / 2, DTA_DestWidthF, isz * k * 1.5, DTA_DestHeightF, isz * k,
					DTA_Alpha, a * 0.8, DTA_LegacyRenderStyle, STYLE_Add, DTA_TopOffset, 0, DTA_LeftOffset, 0);
		}
		if (t.IsValid())
		{
			if (lit)
				Screen.DrawTexture(t, false, cx - isz / 2, cy - isz / 2, DTA_DestWidthF, isz, DTA_DestHeightF, isz, DTA_Alpha, a,
					DTA_TopOffset, 0, DTA_LeftOffset, 0);
			else
				Screen.DrawTexture(t, false, cx - isz / 2, cy - isz / 2, DTA_DestWidthF, isz, DTA_DestHeightF, isz, DTA_Alpha, a * 0.85,
					DTA_Desaturate, 255, DTA_ColorOverlay, Color(110, 20, 20, 30), DTA_TopOffset, 0, DTA_LeftOffset, 0);
		}
		if (!lit)
		{
			TextureID pl = TexMan.CheckForTexture("VMILOCK", TexMan.Type_Any);
			double ps = isz * 0.5;
			if (pl.IsValid())
				Screen.DrawTexture(pl, false, cx + isz * 0.12, cy + isz * 0.05, DTA_DestWidthF, ps, DTA_DestHeightF, ps, DTA_Alpha, a,
					DTA_Desaturate, never ? 255 : 0, DTA_TopOffset, 0, DTA_LeftOffset, 0);
		}
		// the name, drawn by the game, on a small dark plate under the icon
		String n = StringTable.Localize(VrkPlaces.NameKey(i));
		double nw = f.StringWidth(n) * sc;
		double nx = floor(cx - nw / 2), ny = floor(cy + isz / 2 + 2);
		nx = min(nx, labelMaxX - nw - 4);                       // names near the right edge stay on the picture
		Screen.Dim(0x0A0A14, 0.62 * a, int(nx - 3), int(ny - 1), int(nw + 6), int(fh + 2));
		Color c = lit ? Color(255, 0xFB, 0xF0, 0xD0) : Color(255, 0x98, 0x98, 0x98);
		if (i == mapCur && mapMode == MAP_CHOOSE) c = Color(255, 0xF2, 0xC8, 0x5A);
		h.SpeechText(f, nx, ny, n, c, a, sc);
	}

	ui Vector2 BeamPoint(Vector2 p0, Vector2 p1, double t, double wob)
	{
		Vector2 d = p1 - p0;
		double len = d.Length();
		Vector2 n = len > 0 ? (d.y / len, -d.x / len) : (0, -1);
		if (n.y > 0) n = -n;                                     // the arc bows upwards on the picture
		Vector2 c = (p0 + p1) / 2 + n * len * 0.32;
		Vector2 q = p0 * (1 - t) * (1 - t) + c * 2 * t * (1 - t) + p1 * t * t;
		return q + n * wob * sin(t * 1500.0 + mapTics * 25.0);
	}

	// The legs drawn so far: pale blue, white at the core, slightly wobbly, like a thought.
	ui void DrawBeams(double px, double py, double s)
	{
		int legs = beamPts.Size() - 1;
		if (legs < 1) return;
		int lowerMain = VrkPlaces.Find("LOWERMAIN");
		TextureID org = TexMan.CheckForTexture("VMBORIG", TexMan.Type_Any);
		// the origin pulses first
		int p0i = beamPts[0];
		if (VrkPlaces.Page(p0i) == mapPage && org.IsValid())
		{
			double k = 1.2 + 0.3 * sin(mapTics * 10.0);
			double sz = 40 * s * k;
			Screen.DrawTexture(org, false, px + VrkPlaces.Px(p0i) * s - sz * 0.75, py + VrkPlaces.Py(p0i) * s - sz / 2,
				DTA_DestWidthF, sz * 1.5, DTA_DestHeightF, sz, DTA_LegacyRenderStyle, STYLE_Add, DTA_TopOffset, 0, DTA_LeftOffset, 0);
		}
		for (int l = 0; l < legs; l++)
		{
			int a = beamPts[l], b = beamPts[l + 1];
			if (VrkPlaces.Page(b) != mapPage) continue;
			if (VrkPlaces.Page(a) != VrkPlaces.Page(b)) a = lowerMain;      // from the Lower Mainland's dot on the far map
			double t = clamp((beamTics - BEAM_LEAD - l * BEAM_LEG) / double(BEAM_LEG), 0, 1);
			if (t <= 0) continue;
			Vector2 p0 = (px + VrkPlaces.Px(a) * s, py + VrkPlaces.Py(a) * s);
			Vector2 p1 = (px + VrkPlaces.Px(b) * s, py + VrkPlaces.Py(b) * s);
			int n = 48;
			Vector2 prev = BeamPoint(p0, p1, 0, 1.2 * s);
			for (int k = 1; k <= n; k++)
			{
				double tk = k / double(n);
				if (tk > t) tk = t;
				Vector2 q = BeamPoint(p0, p1, tk, 1.2 * s);
				Screen.DrawThickLine(prev.x, prev.y, q.x, q.y, 16 * s, Color(255, 0x5C, 0xA0, 0xFF), 60);
				Screen.DrawThickLine(prev.x, prev.y, q.x, q.y, 8 * s, Color(255, 0x90, 0xC8, 0xFF), 150);
				Screen.DrawThickLine(prev.x, prev.y, q.x, q.y, 2.5 * s, Color(255, 0xFF, 0xFF, 0xFF), 255);
				prev = q;
				if (tk >= t) break;
			}
			// the head of the beam, turned along its path, until it lands
			if (t < 1)
			{
				TextureID hd = TexMan.CheckForTexture("VMBHEAD", TexMan.Type_Any);
				Vector2 q2 = BeamPoint(p0, p1, max(0, t - 0.02), 0);
				Vector2 dv = prev - q2;
				double ang = -atan2(dv.y, dv.x);
				if (hd.IsValid())
				{
					double hw = 46 * s, hh = hw * 40 / 60;
					Screen.DrawTexture(hd, false, prev.x, prev.y, DTA_DestWidthF, hw, DTA_DestHeightF, hh, DTA_Rotate, ang,
						DTA_LeftOffsetF, hw * 0.86, DTA_TopOffsetF, hh / 2, DTA_LegacyRenderStyle, STYLE_Add);
				}
			}
		}
	}

	ui void DrawMapPanel(int sw, int sh, Font f, int sc, double fh)
	{
		String l1 = "", l2 = "";
		Color c2 = Color(255, 0xD8, 0xD0, 0xBC);
		if (mapMode == MAP_CHOOSE && mapCur >= 0)
		{
			if (b22Pending) return;                                     // dev22: deciding (3 tics)
			l1 = StringTable.Localize(VrkPlaces.NameKey(mapCur));
			int st = PlaceState(mapCur);
			if (mapMsg.Length() > 0 && mapMsgTics < 35 * 4) { l2 = StringTable.Localize(mapMsg); c2 = Color(255, 0xFF, 0xB0, 0x80); }
			else if (st == 0) l2 = StringTable.Localize("$VRK2_MAP_GO");
			else if (st == 1) l2 = StringTable.Localize("$VRK2_MAP_STAY");
			else if (st == 2) { l2 = StringTable.Localize(VrkPlaces.LockKey(mapCur)); c2 = Color(255, 0xA8, 0xA8, 0xA8); }
			else if (st == 3) l2 = StringTable.Localize("$VRK2_MAP_NOTBUILT");
			else if (st == 4) l2 = StringTable.Localize("$VRK2_MAP_BACK");
			else if (st == 5) { l2 = StringTable.Localize(VrkPlaces.Id(mapCur) == "CITY" ? "$VRK2_MAP_JUSTLEFT" : VrkPlaces.LockKey(mapCur)); c2 = Color(255, 0xA8, 0xA8, 0xA8); }
			if (b22Auto) { l2 = StringTable.Localize("$B22_MAP_ONTO"); c2 = Color(255, 0xE0, 0xD8, 0xC8); }
		}
		else if (mapMode == MAP_BEAM)
		{
			l1 = StringTable.Localize("$VRK2_MAP_BEAMING");
			if (beamDone) l2 = StringTable.Localize("$VRK2_MAP_APPEARED") .. " " .. StringTable.Localize(VrkPlaces.NameKey(mapCur)) .. ".";
		}
		else if (mapMode == MAP_REVEAL)
		{
			l1 = StringTable.Localize(VrkPlaces.NameKey(mapCur));
			l2 = StringTable.Localize("$VRK2_MAP_APPEARED") .. " " .. StringTable.Localize("$VRK2_MAP_OFFEDGE");
		}
		if (l1.Length() == 0) return;
		double w = max(f.StringWidth(l1) * sc * 2, f.StringWidth(l2) * sc) + fh * 3;
		w = min(w, sw * 0.94);
		double hgt = fh * 4.6;
		double x = floor((sw - w) / 2), y = floor(sh - hgt - fh * 2.4);
		if (mapMode == MAP_CHOOSE && !b22Auto)                   // b6: clear of the keys line, now twice the size (dev22: none on the automatic map)
		{
			String kk = StringTable.Localize(autoNext ? "$B8_MAP_NEXT" : (mapIntro ? "$VRK2_MAP_KEYS1" : "$VRK2_MAP_KEYS"));
			int kn = f.BreakLines(kk, int(sw * 0.94 / (sc * 2))).Count();
			y = floor(sh - hgt - fh * 0.8 - f.GetHeight() * sc * 2 * (kn + 0.4));
		}
		if (h.NarBusy()) y = floor(sh * 0.13);                // the caption is at the bottom while he narrates
		h.FlatBox(x, y, w, hgt, true, 0.9);
		h.SpeechText(f, x + (w - f.StringWidth(l1) * sc * 2) / 2, y + fh * 0.5, l1, Color(255, 0xF2, 0xC8, 0x5A), 1.0, sc * 2);
		if (l2.Length() > 0) h.SpeechText(f, x + (w - f.StringWidth(l2) * sc) / 2, y + fh * 3.0, l2, c2, 1.0, sc);
		// the keys, small, top right
		if (mapMode == MAP_CHOOSE && !b22Auto)
		{
			// b6: the keys and the where-next hint are key prompts: twice the dialogue size, wrapped to the screen
			int sc2 = sc * 2;
			double fh2 = f.GetHeight() * sc2;
			String k = StringTable.Localize(autoNext ? "$B8_MAP_NEXT" : (mapIntro ? "$VRK2_MAP_KEYS1" : "$VRK2_MAP_KEYS"));
			BrokenLines kl = f.BreakLines(k, int(sw * 0.94 / sc2));
			double kw = 0;
			for (int i = 0; i < kl.Count(); i++) kw = max(kw, f.StringWidth(kl.StringAt(i)) * sc2);
			// the keys along the bottom edge of the picture
			double ky = sh - fh2 * (kl.Count() + 0.3);
			Screen.Dim(0, 0.6, int((sw - kw) / 2 - fh * 0.5), int(ky - fh * 0.3), int(kw + fh), int(fh2 * kl.Count() + fh * 0.5));
			for (int i = 0; i < kl.Count(); i++)
				h.SpeechText(f, (sw - f.StringWidth(kl.StringAt(i)) * sc2) / 2, ky + i * fh2, kl.StringAt(i), Color(255, 0xE0, 0xD8, 0xC8), 1.0, sc2);
			// live builder: where to go next, when the level he came from has just been finished
			String nx = NextHint();
			if (nx.Length() > 0)
			{
				BrokenLines nl = f.BreakLines(nx, int(sw * 0.9 / sc2));
				double nw = 0;
				for (int i = 0; i < nl.Count(); i++) nw = max(nw, f.StringWidth(nl.StringAt(i)) * sc2);
				nw = min(nw + fh * 2, sw * 0.96);
				double ny = floor(sh * 0.135);
				h.FlatBox(floor((sw - nw) / 2), ny, nw, fh2 * nl.Count() + fh * 0.8, true, 0.9);
				for (int i = 0; i < nl.Count(); i++)
					h.SpeechText(f, floor((sw - f.StringWidth(nl.StringAt(i)) * sc2) / 2), ny + fh * 0.4 + i * fh2, nl.StringAt(i), Color(255, 0xFF, 0xE0, 0x90), 1.0, sc2);
			}
		}
	}

	// live builder: a one-line objective on the travel map naming where to go next, shown only when the level the map
	// was opened from is finished (in vrk_done). Follows the story chain.
	clearscope String NextHint() const
	{
		let dc = CVar.FindCVar("vrk_done");
		String done = dc != null ? dc.GetString() : "";
		String here = level.MapName;
		// b9: the level that has just ended counts as done (a CVar set this tic still reads its old value: after END OF
		// PART 3 the map came up on Scandinavia, locked, with no next place)
		if (here.Length() == 0) return "";
		String id = NextId();
		if (id.Length() == 0) return "";
		int i = VrkPlaces.Find(id);
		String k = "$VRK_NEXT_" .. (id == "PENINSULA" ? "HOME" : (id == "CITY" ? "CITY" : id));
		if (i >= 0 && VrkPlaces.Page(i) != mapPage && id != "SURREYC") k = k .. "1";
		return StringTable.Localize(k);
	}

	// the place the story goes to after the level this map was opened from ("" if that level is not finished)
	clearscope String NextId() const
	{
		let dc = CVar.FindCVar("vrk_done");
		String done = dc != null ? dc.GetString() : "";
		String here = level.MapName;
		// b9: the level that has just ended counts as done (a CVar set this tic still reads its old value: after END OF
		// PART 3 the map came up on Scandinavia, locked, with no next place)
		if (here.Length() == 0) return "";
		if (here ~== "MAP01" || here ~== "MAP03") return "PENINSULA";
		if (here ~== "MAP02") return done.IndexOf("MAP09") < 0 ? "CITY" : "SURREYC";
		if (here ~== "MAP09") return "SURREYC";
		if (here ~== "MAP10") return "SCANDI";
		if (here ~== "MAP11") return "QUEBEC";
		return "";
	}

	// over the game (no scene): the chapter's own touches
	ui void Render(RenderEvent e, int sw, int sh)
	{
		if (chapter != null) chapter.Render(e, sw, sh);
	}

	// Where a speaker's face is in the Part 2 stills (x, y as fractions of the picture); x < 0: not ours.
	static clearscope Vector2 StillAnchor(String still, String who)
	{
		Vector2 po = VrkPOScripts.StillAnchor(still, who); if (po.x >= 0) return po;   // PO (dev8)
		if (still == "CSHOME") { if (who == "VRAN") return (0.40, 0.20); if (who == "COOK") return (0.93, 0.30); return (0.90, 0.35); }
		if (still == "CSBLUE") { if (who == "VRAN") return (0.22, 0.10); return (0.5, 0.3); }
		if (still == "VPHONE") { if (who == "JAKE") return (0.36, 0.20); if (who == "VRAN") return (0.5, 1.05); }
		if (still == "UILETTR") { if (who == "VRAN") return (0.5, 1.05); }
		return (-1, -1);
	}
}
