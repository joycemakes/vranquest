// dev28: the VranChat hotline (DESIGN_HOTLINE.md). On VranChat II people call in, Jake produces and works the
// soundboard, and Vran takes the questions. Here G takes the next call in Vran's line-up: the caller comes on the line
// for a while, does their thing, and hangs up. The callers who walk with him are in hot_allies.zs.
//
//   the line-up      JAKE, AUDREY, LEXIE and RIKKI
//   G                netevent vrkhot_call (keyconf.hot) -> TakeCall: the next ready caller after the last one taken
//   at most two      callers walking with him at once (Walks())
//   allies never die knocked out by enemies; Vran holds E beside them for 1.5 s (ReviveTick)
//   Audrey           the weekly check-in, once a level, only when it is quiet; a card with two answers: left click or Y
//                    a proper answer (30 Focus, a big bonus), right click or N a pat one (InputProcess -> vrkhot_answer)
//   kills            a caller on the field now and then says a line when Vran kills (WorldThingDied, through the
//                    combat barks' rule for silence, VrkBarks.CanSpeak)
//   the HUD          right edge: the hotline chip (next caller), the callers on the line, the incoming-call card (the
//                    phone picture VPHONE with the caller's face in its frame), Audrey's card, the revive prompt
//   tests            +set vrkhot_test N (RunTest); vrkhot_all 1 unlocks everyone; vrkhot_pick answers Audrey
// Everything is text: no new sound. No loop here can run on: every loop has a fixed bound.

class VrkHotHandler : EventHandler
{
	const C_JAKE = 0;
	const C_AUDREY = 1;
	const C_LEXIE = 2;
	const C_RIKKI = 3;
	const C_SOMMER = 4;
	const C_JEFF = 5;
	const NC = 6;
	const JAKE_CALL = 35 * 45;
	const JAKE_GAP = 35 * 60;
	const OTHER_CALL = 35 * 40;          // Lexie, Rikki
	const AUD_WALK = 35 * 15;
	const GOOD_COST = 30;
	const REVIVE_TICS = 52;          // 1.5 s holding E

	int myTic;
	int nextIdx;                     // where the line-up stands: the next press starts looking here
	int readyAt[6];                  // level.maptime each caller is ready again
	int usedHere[6];                 // calls taken in this level
	Array<VrkHotAlly> field;         // on the line and on the field
	bool noWeakUsed;                 // Punany has no weakness: once a level

	// the HUD's messages
	int cardC, cardTics;             // the incoming-call card
	String noteKey;
	int noteArg, noteTics;
	int flashKind, flashTics;
	int boardKind, boardTics;        // Jake's soundboard moment on the HUD: 1 We believe in you, 2 the air horn

	// Audrey's check-in: 0 none, 1 on hold (waiting for quiet), 2 asking (the card), 3 answered (walking with him)
	int audState;
	VrkHotAudrey aud;
	int audQ;                        // this level's question, 1..5
	int quietTics, audAskTics, audWalkTics;
	String pendKey;                  // a line said a moment later (her answer to his)
	Actor pendWho;
	int pendTics;

	// the revive
	VrkHotAlly revNear;              // a caller down within reach (the prompt)
	int revTics;

	// kills
	int killWait;

	// tests
	int testN, testT, testMark, testHold;

	static clearscope VrkHotHandler Get() { return VrkHotHandler(EventHandler.Find("VrkHotHandler")); }
	static clearscope bool Log() { let c = CVar.FindCVar("vrkhot_debug"); return c != null && c.GetBool(); }
	static clearscope String CVS(String n) { let c = CVar.FindCVar(n); return c != null ? c.GetString() : ""; }
	static clearscope int CVI(String n) { let c = CVar.FindCVar(n); return c != null ? c.GetInt() : 0; }

	// ================================================================= who is in the line-up
	static clearscope String CallerId(int c)
	{
		static const String ids[] = { "JAKE", "AUDREY", "LEXIE", "RIKKI", "SOMMER", "JEFF" };
		return ids[clamp(c, 0, 5)];
	}
	static clearscope String Face(int c)
	{
		static const String f[] = { "VFJAK0", "VAUDF1", "OALXF0", "OARKF0", "", "" };
		return f[clamp(c, 0, 5)];
	}
	// Four callers. Legacy indices remain reserved for save compatibility.
	static clearscope bool Built(int c) { return c >= 0 && c < 4; }
	// walks with him (counts towards the two on the field)
	static clearscope bool Walks(int c) { return c == C_JAKE || c == C_AUDREY || c == C_LEXIE || c == C_RIKKI; }

	static clearscope bool Reached(String map)
	{
		return CVS("vrk_reached").IndexOf(map) >= 0 || CVS("vrk_done").IndexOf(map) >= 0 || level.MapName ~== map;
	}

	// met: Audrey in the cinema (always, since there are no calls there); Jake in Scandinavia, the Basement or the duel
	static clearscope bool Unlocked(int c)
	{
		if (!Built(c)) return false;
		if (CVI("vrkhot_all") > 0) return true;
		switch (c)
		{
		case C_JAKE: return Reached("MAP03") || Reached("MAP12") || Reached("MAP11");
		case C_AUDREY: return true;
		case C_LEXIE:
		case C_RIKKI: return Reached("MAP09");
		case C_SOMMER: return Reached("MAP03");
		case C_JEFF: return CVS("vrkhot_jeff") == "spared";
		}
		return false;
	}

	// nobody is called into the level where they are already present
	static clearscope bool AllowedHere(int c)
	{
		if (!Built(c)) return false;
		String m = level.MapName;
		if (CVI("vrkhot_all") > 0) return true;
		switch (c)
		{
		case C_JAKE: return !(m ~== "MAP03" || m ~== "MAP11" || m ~== "MAP12");
		case C_AUDREY: return !(m ~== "MAP02");
		case C_LEXIE:
		case C_RIKKI: return !(m ~== "MAP09" || m ~== "MAP06" || m ~== "MAP07" || m ~== "MAP08");
		case C_SOMMER: return true;
		case C_JEFF: return !(m ~== "MAP05");
		}
		return true;
	}

	static clearscope bool Cinema() { return level.MapName ~== "MAP01"; }

	// the hotline works: not in the cinema, not during a scene, Vran standing
	clearscope bool LineOpen() const
	{
		if (Cinema() || gamestate != GS_LEVEL) return false;
		let p = players[0].mo;
		if (p == null || p.health <= 0) return false;
		let vh = VrkHandler.Get();
		if (vh == null || vh.SceneOpen() || vh.koKind != 0) return false;
		return true;
	}

	clearscope bool OnField(int c) const
	{
		for (int i = 0; i < field.Size(); i++) if (field[i] != null && !field[i].leaving && field[i].Who() == CallerId(c)) return true;
		return false;
	}
	clearscope int Walking() const
	{
		int n = 0;
		for (int i = 0; i < field.Size(); i++) if (field[i] != null && !field[i].leaving) n++;
		return n;
	}

	// 0 ready now, > 0 tics until ready, -1 not again in this level
	clearscope int WaitFor(int c) const
	{
		if (c == C_AUDREY || c == C_SOMMER || c == C_JEFF) return usedHere[c] > 0 ? -1 : 0;
		for (int i = 0; i < field.Size(); i++)
			if (field[i] != null && !field[i].leaving && field[i].Who() == CallerId(c)) return field[i].callTics + JAKE_GAP;
		return max(0, readyAt[c] - level.maptime);
	}

	clearscope bool Callable(int c) const { return Built(c) && Unlocked(c) && AllowedHere(c); }

	// the caller the next press would get (-1 nobody ready); wait: the shortest wait among the busy ones
	clearscope int, int NextReady() const
	{
		int best = 1 << 30;
		bool two = false;
		for (int k = 0; k < NC; k++)
		{
			int c = (nextIdx + k) % NC;
			if (!Callable(c)) continue;
			int w = WaitFor(c);
			if (w == 0)
			{
				if (Walks(c) && Walking() >= 2) { two = true; continue; }
				return c, 0;
			}
			if (w > 0) best = min(best, w);
		}
		return -1, two ? -2 : (best < (1 << 30) ? best : -1);
	}

	clearscope bool AnyCaller() const
	{
		for (int c = 0; c < NC; c++) if (Callable(c)) return true;
		return false;
	}

	// ================================================================= taking a call
	void Note(String key, int arg = 0) { noteKey = key; noteArg = arg; noteTics = 70; }
	void Flash(int kind) { flashKind = kind; flashTics = 14; }
	void Board(int kind) { boardKind = kind; boardTics = 50; }

	void TakeCall()
	{
		if (!LineOpen())
		{
			if (!Cinema()) Note("$HOT_NOTHERE");
			let vh = VrkHandler.Get();
			Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT call refused: no line here (map %s, scene %d, ko %d)", level.MapName, vh != null && vh.SceneOpen(), vh != null ? vh.koKind : -1);
			return;
		}
		int c, w;
		[c, w] = NextReady();
		if (c < 0)
		{
			if (w == -2) Note("$HOT_TWO");
			else if (w > 0) Note("$HOT_BUSY", (w + 34) / 35);
			else Note("$HOT_NOBODY");
			if (Log()) Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT call refused (%d)", w);
			return;
		}
		nextIdx = (c + 1) % NC;
		StartCall(c);
	}

	void StartCall(int c)
	{
		if (!Built(c)) return;
		let p = players[0].mo;
		if (p == null) return;
		usedHere[c]++;
		cardC = c;
		cardTics = 140;
		Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT call %s (map %s)", CallerId(c), level.MapName);
		if (c == C_JAKE || c == C_LEXIE || c == C_RIKKI)
		{
			static const String cls[] = { "VrkHotJake", "", "VrkHotLexie", "VrkHotRikki" };
			let a = VrkHotAlly(Actor.Spawn(cls[c], p.pos));
			if (a == null) return;
			a.angle = p.angle;
			// the side of him nobody else is on
			a.side = 90;
			for (int i = 0; i < field.Size(); i++) if (field[i] != null && !field[i].leaving && field[i].SideAngle() > 0) a.side = -90;
			a.Follow(true);
			a.callTics = c == C_JAKE ? JAKE_CALL : OTHER_CALL;
			a.callMax = a.callTics;
			let j = VrkHotJake(a);
			if (j != null) { j.boardWait = 35 * 3; if (testN == 8) j.boardTurn = 1; }      // test 8: the air horn first
			field.Push(a);
			a.HotSay(a.LineIn());
			return;
		}
		if (c == C_AUDREY)
		{
			audState = 1;
			quietTics = 0;
			audQ = 1 + (max(0, level.levelnum) % 5);
			int tq = CVI("vrkhot_q");
			if (tq >= 1 && tq <= 5) audQ = tq;
			if (Quiet(p)) AudArrive();
			else Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT Audrey on hold till it is quiet");
			return;
		}
	}

	// nobody after him: no enemy within 700 that has him as its target and can see him, and none within 300
	bool Quiet(Actor p)
	{
		let it = BlockThingsIterator.Create(p, 700);
		for (int n = 0; n < 256 && it.Next(); n++)
		{
			Actor a = it.thing;
			if (!VrkSpells.IsFoe(a) || a is "VrkDummy") continue;
			double d = p.Distance2D(a);
			if (d > 700) continue;
			if (d < 300 || (a.target == p && a.CheckSight(p))) return false;
		}
		return true;
	}

	// ================================================================= Audrey's check-in
	void AudArrive()
	{
		let p = players[0].mo;
		if (p == null) return;
		aud = VrkHotAudrey(Actor.Spawn("VrkHotAudrey", p.pos));
		if (aud == null) { audState = 0; return; }
		aud.angle = p.angle + 180;
		aud.Follow(true);
		aud.asking = true;
		aud.callTics = 35 * 600;            // the card has no clock; the walk afterwards sets her time
		field.Push(aud);
		audState = 2;
		audAskTics = 0;
		cardC = C_AUDREY;
		cardTics = 70;
		aud.HotSay("$HOT_AUD_IN");
		Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT Audrey arrives: question %d", audQ);
	}

	clearscope bool CanGood() const
	{
		let p = players[0].mo;
		return p != null && VrkSpells.Focus(p) >= GOOD_COST;
	}

	void Answer(int k)
	{
		if (audState != 2 || aud == null) return;
		let p = players[0].mo;
		if (p == null) return;
		let vh = VrkHandler.Get();
		if (k == 0 && !CanGood()) { Note("$HOT_AUD_NOFOCUS"); return; }
		aud.asking = false;
		audState = 3;
		audWalkTics = AUD_WALK;
		if (k == 0)
		{
			let f = p.FindInventory("VrkFocus");
			if (f != null) f.Amount = max(0, f.Amount - GOOD_COST);
			p.GiveBody(40, 150);
			p.GiveInventory("VrkHotSteady", 1);
			if (vh != null) { vh.VranSay("$HOT_AUD_G" .. audQ); vh.vbarkTics = 35 * 5; }
			pendKey = audQ == 2 ? "$HOT_AUD_GOODR2" : (audQ == 5 ? "$HOT_AUD_GOODR5" : "$HOT_AUD_GOODR1");
			Flash(1);
		}
		else
		{
			p.GiveBody(10, 100);
			if (vh != null) vh.VranSay("$HOT_AUD_PAT");
			pendKey = "$HOT_AUD_PATR";
		}
		pendWho = aud;
		pendTics = k == 0 ? 35 * 5 : 35 * 2;
		Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT Audrey answered %s: health %d focus %d", k == 0 ? "properly" : "fine", p.health, VrkSpells.Focus(p));
	}

	void AudTick(PlayerPawn p)
	{
		if (audState == 1)
		{
			if (Quiet(p)) quietTics++; else quietTics = 0;
			if (quietTics >= 105 && LineOpen()) AudArrive();
			return;
		}
		if (aud == null || aud.bDestroyed) { if (audState >= 2) audState = 0; aud = null; return; }
		if (audState == 2)
		{
			audAskTics++;
			if (aud.down) { aud.asking = false; audState = 3; audWalkTics = AUD_WALK; return; }
			int pick = CVI("vrkhot_pick");
			if (pick >= 0 && audAskTics == 70) Answer(pick);
			// he walked off: she puts fine
			else if (p.Distance2D(aud) > 900)
			{
				aud.asking = false;
				audState = 3;
				audWalkTics = 35 * 2;
				aud.HotSay("$HOT_AUD_AWAY");
			}
			return;
		}
		if (audState == 3 && --audWalkTics <= 0)
		{
			aud.HangUp("$HOT_AUD_OUT");
			audState = 0;
		}
	}

	// ================================================================= the revive: hold E beside a caller who is down
	void ReviveTick(PlayerPawn p)
	{
		revNear = null;
		double bd = 110;
		for (int i = 0; i < field.Size(); i++)
		{
			let a = field[i];
			if (a == null || !a.down || a.leaving) continue;
			double d = p.Distance2D(a);
			if (d < bd && abs(a.pos.z - p.pos.z) < 64) { bd = d; revNear = a; }
		}
		bool use = (players[0].cmd.buttons & BT_USE) != 0;
		if (revNear != null && use)
		{
			if (++revTics >= REVIVE_TICS) { revNear.GetUp(); revNear = null; revTics = 0; }
		}
		else revTics = 0;
	}

	// ================================================================= every tic
	override void WorldTick()
	{
		ClearRetiredCalls();
		myTic++;
		if (noteTics > 0) noteTics--;
		if (cardTics > 0) cardTics--;
		if (flashTics > 0) flashTics--;
		if (boardTics > 0) boardTics--;
		if (killWait > 0) killWait--;
		let p = players[0].mo;
		if (p == null) return;
		// the field: who has gone, whose call is over
		for (int i = field.Size() - 1; i >= 0; i--)
		{
			let a = field[i];
			if (a == null || a.bDestroyed) { field.Delete(i); continue; }
			if (a.leaving || a == aud) continue;
			if (a.callTics <= 0)
			{
				int c = CallIndex(a);
				if (c >= 0) readyAt[c] = level.maptime + JAKE_GAP;
				a.HangUp(a.LineOut());
			}
		}
		if (p.health <= 0) return;
		AudTick(p);
		ReviveTick(p);
		if (pendTics > 0 && --pendTics == 0 && pendWho != null)
		{
			let al = VrkHotAlly(pendWho);
			if (al != null && !al.down && !al.leaving) al.HotSay(pendKey);
			else if (pendWho.player != null)
			{
				let vh = VrkHandler.Get();
				if (vh != null) { vh.VranSay(pendKey); vh.vbarkTics = 35 * 4; }
			}
		}
		if (testN > 0) TestTick(p);
	}

	static clearscope int CallIndex(Actor a)
	{
		let al = VrkHotAlly(a);
		if (al == null) return -1;
		String w = al.Who();
		for (int c = 0; c < 6; c++) if (CallerId(c) == w) return c;
		return -1;
	}

	void ClearRetiredCalls()
	{
		if (!Built(cardC)) cardTics = 0;
		if (pendKey.IndexOf("$HOT_SOM") == 0 || pendKey.IndexOf("$HOT_JEFF") == 0)
		{ pendKey = ""; pendTics = 0; pendWho = null; }
		if (nextIdx < 0 || nextIdx >= 4) nextIdx = 0;
	}

	override void WorldLoaded(WorldEvent e)
	{
		ClearRetiredCalls();
		if (e.IsSaveGame) return;
		testN = CVI("vrkhot_test");
		if (testN == 2 || testN == 4) nextIdx = C_AUDREY;      // these tests begin with Audrey
		if (testN == 5) nextIdx = C_LEXIE;
		if (testN == 7) nextIdx = C_SOMMER;
		if (testN > 0) Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT test %d on %s", testN, level.MapName);
	}

	// a caller on the field says a line now and then when Vran kills something
	override void WorldThingDied(WorldEvent e)
	{
		Actor v = e.Thing;
		let p = players[0].mo;
		if (v != null && v is "VrkPQJeff")
		{
			let jc = CVar.FindCVar("vrkhot_jeff");
			if (jc != null) jc.SetString("dead");
			Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT Jeff was killed: no call from him");
			return;
		}
		if (v == null || p == null || v == p || !v.bIsMonster || v.bFriendly || killWait > 0 || field.Size() == 0) return;
		let ls = VrkDPStatus(v.FindInventory("VrkDPStatus"));
		Actor k = (ls != null && ls.lastSrc != null) ? ls.lastSrc : VrkDPHandler.Killer(e.Inflictor);
		if (k != p && VrkDPHandler.SpellForType(v.DamageTypeReceived) < 0) return;
		if (random(0, 99) >= 22) return;
		let vb = VrkBarks(EventHandler.Find("VrkBarks"));
		if (vb != null && !vb.CanSpeak()) return;
		for (int i = 0; i < field.Size(); i++)
		{
			let a = field[i];
			if (a == null || a.down || a.leaving || p.Distance2D(a) > 900) continue;
			if (a is "VrkHotAudrey" && VrkHotAudrey(a).asking) continue;
			String key = a.KillKey();
			if (a.HotSay(key)) killWait = 35 * 6;
			return;
		}
	}

	// ================================================================= keys
	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Player != 0 || !playeringame[0]) return;
		if (e.Name ~== "vrkhot_call") TakeCall();
		else if (e.Name ~== "vrkhot_answer") Answer(e.Args[0]);
	}

	// while Audrey's card is up: left click or Y a proper answer, right click or N a pat one
	override bool InputProcess(InputEvent e)
	{
		if (audState != 2 || e.Type != InputEvent.Type_KeyDown || menuactive != Menu.Off) return false;
		let vh = VrkHandler.Get();
		if (vh != null && vh.SceneOpen()) return false;
		int k = -1;
		if (e.KeyScan == InputEvent.Key_Mouse1 || e.KeyScan == 0x15) k = 0;
		else if (e.KeyScan == InputEvent.Key_Mouse2 || e.KeyScan == 0x31) k = 1;
		if (k < 0) return false;
		EventHandler.SendNetworkEvent("vrkhot_answer", k);
		return true;
	}

	// ================================================================= tests: +set vrkhot_test N (with vrkhot_all 1)
	//   1  DPARENA: Jake at 4 s, a fight; he punches, the soundboard, the beef and no weakness when Vran is low
	//   2  DPARENA: the arena cleared at 3 s, Audrey called at 4 s (quiet: she comes and asks; vrkhot_pick answers or
	//      the player clicks), Jake at 30 s, a second G at 31 s (Audrey and Jake: two on the field)
	//   3  DPARENA: Jake at 4 s, knocked out at 10 s, Vran put beside him; hold E (the harness's HANG_SCRIPT) revives
	//   4  DPARENA: Audrey called in a fight (on hold), the arena cleared at 15 s: she comes when it is quiet
	void TestTick(PlayerPawn p)
	{
		testT++;
		if (testN == 1)
		{
			if (testT >= 35 * 4 && testT <= 35 * 12 && testT % 35 == 0 && field.Size() == 0) TakeCall();
			if (testT == 35 * 14) { p.A_SetHealth(35); Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT test: Vran set to 35 health"); }
			if (testT == 35 * 22) { p.A_SetHealth(25); Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT test: Vran set to 25 health"); }
			if (testT % 35 == 0) TestLog(p);
		}
		else if (testN == 2)
		{
			if (testMark == 0 && testT % 35 == 0) ClearFoes(p);
			if (testT >= 35 * 4 && testT % 35 == 0 && usedHere[C_AUDREY] == 0) TakeCall();
			if (audState == 2 && aud != null && audAskTics == 2) { p.angle = p.AngleTo(aud); p.pitch = 0; }      // look at her for the picture
			if (testMark == 0 && audState == 3) { testMark = testT; Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT test: answered, Jake in 3 s"); }
			if (testMark > 0 && testT == testMark + 35 * 3) TakeCall();
			if (testMark > 0 && testT == testMark + 35 * 4) TakeCall();
			if (testT % 35 == 0) TestLog(p);
		}
		else if (testN == 3)
		{
			if (testT >= 35 * 4 && testT % 35 == 0 && field.Size() == 0 && testMark == 0) TakeCall();
			if (testMark == 0 && field.Size() > 0) testMark = testT;
			if (testMark > 0 && testT == testMark + 35 * 6)
			{
				for (int i = 0; i < field.Size(); i++) if (field[i] != null && !field[i].down)
				{
					field[i].GoDown();
					p.SetOrigin(field[i].pos + (40, 0, 0), false);
					p.angle = p.AngleTo(field[i]);
					break;
				}
				ClearFoes(p);
			}
			if (testMark > 0 && testT > testMark + 35 * 6 && testT % 35 == 0) ClearFoes(p);
			if (testT % 35 == 0) TestLog(p);
		}
		else if (testN == 5)
		{
			// phase 2: Lexie and Rikki on the field in a fight; Lexie knocked out at +14 s and Vran put beside her;
			// Sommer at +22 s, Jeff at +30 s
			if (testMark == 0 && testT >= 35 * 4 && testT % 35 == 0) TakeCall();
			if (testMark == 0 && Walking() >= 2) { testMark = testT; Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT test: Lexie and Rikki on the field"); }
			if (testMark > 0 && testT == testMark + 35 * 14)
			{
				for (int i = 0; i < field.Size(); i++) if (field[i] is "VrkHotLexie" && !field[i].down)
				{
					field[i].GoDown();
					p.SetOrigin(field[i].pos + (40, 0, 0), false);
					p.angle = p.AngleTo(field[i]);
					p.pitch = 30;
				}
			}
			if (testMark > 0 && (testT == testMark + 35 * 22 || testT == testMark + 35 * 30)) TakeCall();
			if (testT % 35 == 0) TestLog(p);
		}
		else if (testN == 8)
		{
			// the player presses G himself (the harness's real key); every soundboard moment and call card held 6 s on screen
			// so a picture can catch it
			if (boardTics > 30) testHold = 0;                                   // a new soundboard moment
			if (boardTics > 0 && testHold < 35 * 10) { testHold++; if (boardTics < 30) boardTics = 30; }
			if (cardTics > 0 && cardTics < 30 && testT < 35 * 30) cardTics = 30;
			if (testT % 175 == 0) TestLog(p);
		}
		else if (testN == 7)
		{
			// Sommer at 5 s, Jeff at 20 s; each card held on screen for the pictures
			if (testT >= 35 * 5 && testT < 35 * 20 && usedHere[C_SOMMER] == 0 && testT % 35 == 0) TakeCall();
			if (testT >= 35 * 20 && usedHere[C_JEFF] == 0 && testT % 35 == 0) { nextIdx = C_JEFF; TakeCall(); }
			if (testT < 35 * 45 && (usedHere[C_SOMMER] > 0 || usedHere[C_JEFF] > 0)) cardTics = max(cardTics, 20);
			if (testT % 175 == 0) TestLog(p);
		}
		else if (testN == 6)
		{
			// Jeff's condition: MAP05 left with him alive (then DPARENA logs vrkhot_jeff); vrkhot_pick 9: killed first
			if (testT == 35 * 4 && level.MapName ~== "MAP05" && CVI("vrkhot_pick") == 9)
			{
				let ji = ThinkerIterator.Create("VrkPQJeff");
				Actor j = Actor(ji.Next());
				if (j != null) j.DamageMobj(p, p, 999, 'Melee');
			}
			if (testT == 35 * 8 && level.MapName ~== "MAP05") level.ChangeLevel("DPARENA", 0, CHANGELEVEL_NOINTERMISSION);
			if (testT == 35 * 3 && !(level.MapName ~== "MAP05")) Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT test: vrkhot_jeff is '%s', Jeff callable %d", CVS("vrkhot_jeff"), Unlocked(C_JEFF));
		}
		else if (testN == 4)
		{
			if (testT >= 35 * 4 && testT % 35 == 0 && usedHere[C_AUDREY] == 0) TakeCall();
			if (testMark == 0 && usedHere[C_AUDREY] > 0) testMark = testT;
			if (testMark > 0 && testT >= testMark + 35 * 8 && testT % 35 == 0) ClearFoes(p);
			if (testT % 35 == 0) TestLog(p);
		}
	}

	void ClearFoes(Actor p)
	{
		int n = 0;
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		for (int k = 0; k < 4000 && (a = Actor(it.Next())) != null; k++)
		{
			if (!VrkSpells.IsFoe(a) || a is "VrkDummy") continue;
			a.Destroy();
			n++;
		}
		if (n > 0) Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT test: cleared %d enemies", n);
	}

	void TestLog(PlayerPawn p)
	{
		String s = String.Format("VRKHOT t%d health %d focus %d audrey %d field", testT / 35, p.health, VrkSpells.Focus(p), audState);
		for (int i = 0; i < field.Size(); i++) if (field[i] != null)
			s = s .. String.Format(" %s(hp %d call %d%s%s d%.0f)", field[i].Who(), field[i].hp, field[i].callTics / 35, field[i].down ? " DOWN" : "", field[i].leaving ? " gone" : "", p.Distance2D(field[i]));
		if (p.FindInventory("VrkHotNoWeakness")) s = s .. " NOWEAK";
		if (p.FindInventory("VrkHotSteady")) s = s .. " STEADY";
		if (revNear != null) s = s .. String.Format(" revive %d", revTics);
		Console.PrintfEx(PRINT_NONOTIFY, "%s", s);
	}

	// ================================================================= the HUD
	override void RenderOverlay(RenderEvent e)
	{
		if (Cinema() || gamestate != GS_LEVEL || automapactive) return;
		let vh = VrkHandler.Get();
		if (vh == null || vh.SceneOpen()) return;
		int sw = Screen.GetWidth(), sh = Screen.GetHeight();
		if (flashTics > 0)
		{
			Color fc = flashKind == 2 ? Color(255, 255, 255, 255) : Color(255, 0xF2, 0xC8, 0x5A);
			Screen.Dim(fc, 0.18 * flashTics / 14.0, 0, 0, sw, sh);
		}
		if (!AnyCaller() && field.Size() == 0) return;
		double ds = VrkHudHandler.DScale(sh);
		Font f = VrkHudHandler.TFont();
		double lh = f.GetHeight() * ds;
		DrawChip(sw, sh, ds, f, lh);
		if (cardTics > 0) DrawCallCard(cardC, sw * 0.985, sh * 0.05, sh * 0.42, min(1.0, cardTics / 15.0), true);
		if (boardTics > 0) DrawBoard(sw, sh, ds, f);
		if (audState == 2) DrawQuestion(sw, sh, ds, f, lh);
		if (revNear != null) DrawRevive(sw, sh, ds, f, lh);
	}

	static ui void Txt(String s, double x, double y, double sc, Color c, double a = 1, bool right = false)
	{
		Font f = VrkHudHandler.TFont();
		double w = f.StringWidth(s) * sc;
		if (right) x -= w;
		double o = max(1, sc * 0.6);
		Screen.DrawText(f, Font.CR_UNTRANSLATED, x + o, y + o, s, DTA_ScaleX, sc, DTA_ScaleY, sc, DTA_Alpha, a * 0.85, DTA_Color, Color(255, 0, 0, 0));
		Screen.DrawText(f, Font.CR_UNTRANSLATED, x, y, s, DTA_ScaleX, sc, DTA_ScaleY, sc, DTA_Alpha, a, DTA_Color, c);
	}

	static ui void Pic(String name, double x, double y, double w, double h, double a = 1, int desat = 0, Color fill = 0)
	{
		TextureID t = TexMan.CheckForTexture(name, TexMan.Type_Any);
		if (!t.IsValid()) return;
		if (fill != 0) Screen.DrawTexture(t, false, x, y, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_Alpha, a, DTA_FillColor, fill, DTA_TopOffset, 0, DTA_LeftOffset, 0);
		else Screen.DrawTexture(t, false, x, y, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_Alpha, a, DTA_Desaturate, desat, DTA_TopOffset, 0, DTA_LeftOffset, 0);
	}

	static ui bool HasPic(String name) { return TexMan.CheckForTexture(name, TexMan.Type_Any).IsValid(); }

	// the caller's face: their portrait; Sommer's emblem (she is never drawn as a person) and Jeff on the phone from the
	// batch 25 pictures (HOTSOMR, HOTJEF0/1, tools/build_hot_assets.py); without those, the stand-ins: Jeff cropped from
	// his Quebec desk picture, Sommer a plain silhouette. talk: Jeff talking (the live call) rather than listening.
	static ui void FaceBox(int c, double x, double y, double w, double h, double a, bool talk = true)
	{
		String fc = Face(c);
		if (fc.Length() > 0 && HasPic(fc)) { Pic(fc, x, y, w, h, a); return; }
		if (c == C_SOMMER && HasPic("HOTSOMR")) { Pic("HOTSOMR", x, y, w, h, a); return; }
		if (c == C_JEFF && HasPic("HOTJEF1"))
		{
			Screen.Dim(0x4A5A6E, a, int(x), int(y), int(w), int(h));
			Pic(talk ? "HOTJEF1" : "HOTJEF0", x, y, w, h, a);
			return;
		}
		if (c == C_JEFF)
		{
			Screen.Dim(0x4A5A6E, a, int(x), int(y), int(w), int(h));
			TextureID jt = TexMan.CheckForTexture("PQJFB0", TexMan.Type_Any);
			if (jt.IsValid())
			{
				Vector2 js = TexMan.GetScaledSize(jt);
				Screen.DrawTexture(jt, false, x, y, DTA_SrcX, js.x * 0.08, DTA_SrcY, 0, DTA_SrcWidth, js.x * 0.84, DTA_SrcHeight, js.y * 0.5,
					DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_Alpha, a, DTA_TopOffset, 0, DTA_LeftOffset, 0);
			}
			return;
		}
		Screen.Dim(0x4A2E6A, a, int(x), int(y), int(w), int(h));
		Pic("OARKF0", x, y, w, h, a, 0, Color(255, 0x12, 0x0C, 0x1C));
	}

	// the incoming call: the handset (HOTPHONE, batch 25: an empty screen with a frame; stand-in: VPHONE cropped to the
	// handset) with the caller's face put in its frame and the name above it. xr is the right edge.
	static ui void DrawCallCard(int c, double xr, double y, double h, double a, bool live)
	{
		bool drawn = HasPic("HOTPHONE");
		double w, nx0, nx1, ny0, ny1, fx0, fx1, fy0, fy1, oy;
		if (drawn)
		{
			// fractions of HOTPHONE (298 x 480): the name strip, the frame, the strip under the buttons
			w = h * 298.0 / 480.0;
			nx0 = 0.17; nx1 = 0.72; ny0 = 0.112; ny1 = 0.185;
			fx0 = 0.255; fx1 = 0.655; fy0 = 0.188; fy1 = 0.427;
			oy = 0.685;
		}
		else
		{
			w = h * 286.0 / 360.0;
			nx0 = 0.29; nx1 = 0.78; ny0 = 0.125; ny1 = 0.245;
			fx0 = 0.235; fx1 = 0.745; fy0 = 0.242; fy1 = 0.632;
			oy = 0.79;
		}
		double x = xr - w;
		if (drawn) Pic("HOTPHONE", x, y, w, h, a);
		else
		{
			TextureID t = TexMan.CheckForTexture("VPHONE", TexMan.Type_Any);
			if (t.IsValid())
			{
				Vector2 s = TexMan.GetScaledSize(t);
				Screen.DrawTexture(t, false, x, y, DTA_SrcX, s.x * 192 / 640, DTA_SrcY, s.y * 2 / 427, DTA_SrcWidth, s.x * 286 / 640, DTA_SrcHeight, s.y * 360 / 427,
					DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_Alpha, a, DTA_TopOffset, 0, DTA_LeftOffset, 0);
			}
			else Screen.Dim(0x16203A, a, int(x), int(y), int(w), int(h));
			Screen.Dim(0x162033, a, int(x + w * nx0), int(y + h * ny0), int(w * (nx1 - nx0)), int(h * (ny1 - ny0)));
		}
		double fx = x + w * fx0, fy = y + h * fy0, fw = w * (fx1 - fx0), fh = h * (fy1 - fy0);
		Screen.Dim(0x9AA4B4, a, int(fx - 2), int(fy - 2), int(fw + 4), int(fh + 4));
		FaceBox(c, fx, fy, fw, fh, a, live);
		double ds = VrkHudHandler.DScale(Screen.GetHeight());
		Font f = VrkHudHandler.TFont();
		String nm = StringTable.Localize("$HOT_NAME_" .. CallerId(c));
		double ncx = x + w * (nx0 + nx1) / 2;
		double sc = min(ds * 1.4, w * (nx1 - nx0) * 0.92 / max(1, f.StringWidth(nm)));
		Txt(nm, ncx - f.StringWidth(nm) * sc / 2, y + h * (ny0 + ny1) / 2 - f.GetHeight() * sc / 2, sc, Color(255, 250, 250, 250), a);
		if (live)
		{
			if (c == C_SOMMER || c == C_JEFF)
			{
				// what the call does, under the phone at the dialogue size
				String what = StringTable.Localize(c == C_SOMMER ? "$HOT_SOM_CARD" : "$HOT_JEFF_CARD");
				double s3 = ds * 0.9, tw3 = f.StringWidth(what) * s3, lh3 = f.GetHeight() * s3;
				Screen.Dim(0x0A0E1A, a * 0.8, int(xr - tw3 - lh3), int(y + h + lh3 * 0.2), int(tw3 + lh3), int(lh3 * 1.4));
				Txt(what, xr - lh3 * 0.5, y + h + lh3 * 0.4, s3, VrkHudHandler.Col(Font.CR_GOLD), a, true);
			}
			String on = StringTable.Localize("$HOT_ONAIR");
			double s2 = min(ds, w * 0.6 / max(1, f.StringWidth(on)));
			double scx = x + w * 0.45;
			Screen.Dim(0x0A0E1A, a * 0.85, int(scx - w * 0.33), int(y + h * oy), int(w * 0.66), int(f.GetHeight() * s2 * 1.5));
			Txt(on, scx - f.StringWidth(on) * s2 / 2, y + h * oy + f.GetHeight() * s2 * 0.25, s2, VrkHudHandler.Col(Font.CR_GOLD), a);
		}
	}

	// Jake's soundboard moment: the handset with what he played on its screen (and the air horn's blast over it)
	ui void DrawBoard(int sw, int sh, double ds, Font f)
	{
		double a = min(1.0, boardTics / 10.0);
		double h = sh * 0.32, w = h * 298.0 / 480.0;
		double xr = sw - sh * 0.02 - ds * f.GetHeight() * 11, x = xr - w, y = sh * 0.22;
		if (HasPic("HOTPHONE")) Pic("HOTPHONE", x, y, w, h, a);
		else Screen.Dim(0x16203A, a, int(x), int(y), int(w), int(h));
		// what he played, on the handset's screen (the words split at | in the language file)
		Array<String> ln;
		String played = StringTable.Localize(boardKind == 2 ? "$HOT_SB_HORN" : "$HOT_SB_BELIEVE");
		played.Split(ln, "|");
		double sx0 = x + w * 0.17, sx1 = x + w * 0.73, widest = 1;
		for (int i = 0; i < ln.Size(); i++) widest = max(widest, f.StringWidth(ln[i]));
		double s = min(ds * 1.2, (sx1 - sx0) * 0.92 / widest), lh = f.GetHeight() * s;
		double top = y + h * 0.30 - ln.Size() * lh * 0.55;
		for (int i = 0; i < ln.Size(); i++) Txt(ln[i], (sx0 + sx1) / 2 - f.StringWidth(ln[i]) * s / 2, top + i * lh * 1.1, s, VrkHudHandler.Col(Font.CR_GOLD), a);
		String tt = StringTable.Localize("$HOT_SB_TITLE");
		double st = ds * 0.8;
		Txt(tt, x + w * 0.45 - f.StringWidth(tt) * st / 2, y - f.GetHeight() * st * 1.2, st, Color(255, 236, 228, 210), a);
		if (boardKind == 2)
		{
			// the air horn's blast over the handset (FX_AIRHORN, four frames)
			static const String fx[] = { "HOTAA0", "HOTAB0", "HOTAC0", "HOTAD0" };
			int k = (level.maptime / 5) % 4;
			double bs = w * 1.3;
			if (HasPic(fx[k])) Pic(fx[k], x + w * 0.45 - bs / 2, y + h * 0.30 - bs / 2, bs, bs, a * 0.9);
		}
	}
	// right edge: the hotline (who is next), the callers on the line, the bonuses running
	ui void DrawChip(int sw, int sh, double ds, Font f, double lh)
	{
		double xr = sw - sh * 0.02;
		double y = sh * (cardTics > 0 ? ((cardC == C_SOMMER || cardC == C_JEFF) ? 0.55 : 0.49) : 0.30);
		let p = players[consoleplayer].mo;
		// the title and the next caller
		String title = StringTable.Localize("$HOT_KEY") .. "  " .. StringTable.Localize("$HOT_SHOW");
		String line;
		Color lc = Color(255, 236, 228, 210);
		if (!LineOpen()) line = StringTable.Localize("$HOT_NOTHERE");
		else if (audState == 1) line = StringTable.Localize("$HOT_NAME_AUDREY") .. ": " .. StringTable.Localize("$HOT_HOLD");
		else
		{
			int c, w;
			[c, w] = NextReady();
			if (c >= 0) line = String.Format(StringTable.Localize("$HOT_NEXT"), StringTable.Localize("$HOT_NAME_" .. CallerId(c)));
			else if (w == -2) line = StringTable.Localize("$HOT_TWO");
			else if (w > 0) { line = String.Format(StringTable.Localize("$HOT_BUSY"), (w + 34) / 35); lc = Color(255, 170, 170, 170); }
			else line = StringTable.Localize("$HOT_NOBODY");
		}
		if (noteTics > 0) { line = String.Format(StringTable.Localize(noteKey), noteArg); lc = Color(255, 255, 150, 110); }
		double tw = max(f.StringWidth(title), f.StringWidth(line)) * ds;
		double pad = lh * 0.4;
		Screen.Dim(0x0A0E1A, 0.62, int(xr - tw - pad * 2), int(y - pad * 0.6), int(tw + pad * 2), int(lh * 2.3 + pad));
		Txt(title, xr - pad, y, ds, VrkHudHandler.Col(Font.CR_GOLD), 1, true);
		Txt(line, xr - pad, y + lh * 1.15, ds, lc, 1, true);
		y += lh * 2.3 + pad * 1.4;
		// the callers on the line
		double fs = lh * 2.2;
		for (int i = 0; i < field.Size(); i++)
		{
			let a = field[i];
			if (a == null || a.leaving) continue;
			int c = CallIndex(a);
			double bw = max(lh * 9, f.StringWidth(StringTable.Localize("$HOT_DOWN")) * ds * 0.8 + fs + pad * 3);
			double bx = xr - bw;
			Screen.Dim(a.down ? 0x3A0E0E : 0x0A0E1A, 0.62, int(bx), int(y), int(bw), int(fs + pad));
			FaceBox(c, bx + pad * 0.5, y + pad * 0.5, fs, fs, 1);
			double tx = bx + fs + pad;
			Txt(StringTable.Localize("$HOT_NAME_" .. CallerId(c)), tx, y + pad * 0.4, ds * 0.9, Color(255, 250, 240, 220));
			if (a.down) Txt(StringTable.Localize("$HOT_DOWN"), tx, y + pad * 0.4 + lh, ds * 0.8, Color(255, 255, 120, 100));
			else
			{
				double barw = bx + bw - tx - pad, by = y + pad * 0.4 + lh * 1.1;
				double hpf = clamp(double(a.hp) / max(1, a.maxHp), 0, 1);
				Screen.Dim(0x202020, 0.9, int(tx), int(by), int(barw), int(lh * 0.35));
				Screen.Dim(0x3E9E5A, 1.0, int(tx), int(by), int(barw * hpf), int(lh * 0.35));
				if (!(a is "VrkHotAudrey" && VrkHotAudrey(a).asking))
				{
					double cf = clamp(double(a.callTics) / max(1, a.callMax), 0, 1);
					if (a == aud && audState == 3) cf = clamp(double(audWalkTics) / AUD_WALK, 0, 1);
					Screen.Dim(0x202020, 0.9, int(tx), int(by + lh * 0.5), int(barw), int(lh * 0.25));
					Screen.Dim(0xD9B25A, 1.0, int(tx), int(by + lh * 0.5), int(barw * cf), int(lh * 0.25));
				}
			}
			y += fs + pad * 1.6;
		}
		// the bonuses running on him
		if (p != null)
		{
			let nw = VrkHotNoWeakness(p.FindInventory("VrkHotNoWeakness"));
			if (nw != null) { Txt(String.Format(StringTable.Localize("$HOT_NOWEAK"), (nw.left + 34) / 35), xr - pad, y, ds, VrkHudHandler.Col(Font.CR_GOLD), 1, true); y += lh * 1.2; }
			for (int i = 0; i < field.Size(); i++)
			{
				let rk = VrkHotRikki(field[i]);
				if (rk != null && rk.jamLeft > 0) { Txt(String.Format(StringTable.Localize("$HOT_JAMMED"), (rk.jamLeft + 34) / 35), xr - pad, y, ds, Color(255, 124, 240, 255), 1, true); y += lh * 1.2; }
			}
			let st = VrkHotSteady(p.FindInventory("VrkHotSteady"));
			if (st != null) { Txt(String.Format(StringTable.Localize("$HOT_STEADY"), (st.left + 34) / 35), xr - pad, y, ds, Color(255, 140, 220, 160), 1, true); }
		}
	}

	// Audrey's card: her question and the two answers, low in the middle
	ui void DrawQuestion(int sw, int sh, double ds, Font f, double lh)
	{
		String q = StringTable.Localize("$HOT_AUD_Q" .. audQ);
		int c0 = q.IndexOf(": ");
		if (c0 > 0) q = q.Mid(c0 + 2);
		double w = min(sw * 0.5, sh * 1.0), pad = lh * 0.6;
		BrokenLines bl = f.BreakLines(q, int((w - pad * 2) / ds));
		bool good0 = CanGood();
		double h = pad * 2 + bl.Count() * lh * 1.1 + lh * (good0 ? 2.3 : 3.3);
		double x = max(sh * 0.02, min((sw - w) / 2, sw - sh * 0.02 - lh * 10.5 - w));     // clear of the callers' panel on the right
		let vh = VrkHandler.Get();
		double vb = min(vh != null ? vh.ViewBottom(sh) : sh, sh * 0.80);      // above the bar (the new bar is not the engine's status bar)
		double y = vb - h - lh * 0.5;
		Screen.Dim(0x0A0E1A, 0.82, int(x), int(y), int(w), int(h));
		Screen.Dim(0xD9B25A, 1.0, int(x), int(y), int(w), int(max(2, lh * 0.12)));
		// her face on the left edge
		double fsz = lh * 3.2;
		Pic("VAUDF1", x - fsz * 0.35, y - fsz * 0.45, fsz, fsz);
		Txt(StringTable.Localize("$HOT_NAME_AUDREY"), x + fsz * 0.75, y - lh * 0.9, ds, VrkHudHandler.Col(Font.CR_GOLD));
		double ty = y + pad;
		for (int i = 0; i < bl.Count(); i++) { Txt(bl.StringAt(i), x + pad, ty, ds, Color(255, 244, 234, 210)); ty += lh * 1.1; }
		ty += lh * 0.5;
		bool good = CanGood();
		Color gc = good ? Color(255, 140, 220, 160) : Color(255, 110, 110, 110);
		Txt(StringTable.Localize("$HOT_AUD_GOODKEY"), x + pad, ty, ds, gc);
		Txt(StringTable.Localize("$HOT_AUD_PATKEY"), x + w - pad, ty, ds, Color(255, 236, 228, 210), 1, true);
		if (!good) Screen.Dim(0x6E6E6E, 1.0, int(x + pad), int(ty + lh * 0.45), int(f.StringWidth(StringTable.Localize("$HOT_AUD_GOODKEY")) * ds), int(max(1, lh * 0.1)));
		ty += lh * 1.3;
		Txt(StringTable.Localize("$HOT_AUD_KEYS"), x + pad, ty, ds * 0.8, Color(255, 170, 170, 170));
		if (!good) Txt(StringTable.Localize("$HOT_AUD_NOFOCUS"), x + pad, ty + lh, ds * 0.8, Color(255, 255, 150, 110));
	}

	ui void DrawRevive(int sw, int sh, double ds, Font f, double lh)
	{
		String s = String.Format(StringTable.Localize("$HOT_REVIVE"), StringTable.Localize("$HOT_NAME_" .. CallerId(CallIndex(revNear))));
		double w = f.StringWidth(s) * ds, x = (sw - w) / 2, y = sh * 0.58;
		Screen.Dim(0x0A0E1A, 0.7, int(x - lh), int(y - lh * 0.4), int(w + lh * 2), int(lh * 2.2));
		Txt(s, x, y, ds, Color(255, 250, 240, 220));
		double fr = clamp(double(revTics) / REVIVE_TICS, 0, 1);
		Screen.Dim(0x202020, 0.9, int(x), int(y + lh * 1.15), int(w), int(lh * 0.3));
		Screen.Dim(0x3E9E5A, 1.0, int(x), int(y + lh * 1.15), int(w * fr), int(lh * 0.3));
	}
}
