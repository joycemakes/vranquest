// VrkOAHandler: Lexie and Rikki in any map. Add it to a map's MAPINFO entry (EventHandlers = "VrkOAHandler") and
// place VrkRikki / VrkLexie and Rikki's keypads; nothing else is needed (see MERGE.md). It does:
//  - E on a keypad (or a camera, lift panel, vending machine, wall panel) Vran is facing: Rikki goes and does it;
//  - lines marked with the UDMF field user_rikki (seconds; user_rikkistages, user_rikkikind optional) get a keypad;
//  - the laptop on screen while she works (a small frame, a filling bar, STOPPED when somebody is on her);
//  - the Broadcast key (B, "netevent oa_broadcast") while Lexie is following and has not used it in this map;
//  - Notify(): one place where the hack and the Broadcast tell level scripts what happened (VrkOALevel listens).

class VrkOAHandler : EventHandler
{
	VrkRikkiKeypad aimKeypad;     // what E would ask Rikki to do now (the prompt shows while set)
	int prevButtons;
	int noRikkiTics;              // the "Rikki needs to be here" note
	Array<int> hackedIds;
	int broadcastNote;
	int fartTics;
	int prevFwd, prevSide;
	VrkRikki rikki;               // found every tic (the drawing reads these)
	VrkLexie lexie;

	static clearscope VrkOAHandler Get() { return VrkOAHandler(EventHandler.Find("VrkOAHandler")); }

	// ---- what happened (the level script, if any, hears it too)
	static void Notify(Name ev, Actor a, int n = 0)
	{
		let me = Get();
		if (me != null && ev == 'hacked' && a != null && a.args[4] != 0) me.hackedIds.Push(a.args[4]);
		let lv = VrkOALevel.Get();
		if (lv != null) lv.OnNotify(ev, a, n);
	}

	static clearscope bool HackedUI(int id)
	{
		let me = Get();
		if (me == null) return false;
		for (int i = 0; i < me.hackedIds.Size(); i++) if (me.hackedIds[i] == id) return true;
		return false;
	}

	static bool Hacked(int id)
	{
		let me = Get();
		return me != null && me.hackedIds.Find(id) < me.hackedIds.Size();
	}

	// ---- lines marked for Rikki: a keypad at the middle of the line, on its front side; the line's own special
	// runs when she is done (and can no longer be used by hand)
	override void WorldLoaded(WorldEvent e)
	{
		if (e.IsSaveGame || e.IsReopen) return;
		for (int i = 0; i < level.lines.Size(); i++)
		{
			Line ln = level.lines[i];
			int secs = level.GetUDMFInt(LevelLocals.UDMF_Line, i, "user_rikki");
			if (secs <= 0) continue;
			Vector2 mid = (ln.v1.p + ln.v2.p) / 2;
			Vector2 dir = ln.delta.Unit();
			Vector2 nrm = (dir.y, -dir.x);                  // the front side is on the right of v1 -> v2
			let k = VrkRikkiKeypad(Actor.Spawn("VrkRikkiKeypad", (mid.x + nrm.x * 6, mid.y + nrm.y * 6, 0)));
			if (k == null) continue;
			k.angle = atan2(nrm.y, nrm.x);
			k.args[1] = secs;
			k.args[2] = level.GetUDMFInt(LevelLocals.UDMF_Line, i, "user_rikkistages");
			k.args[3] = level.GetUDMFInt(LevelLocals.UDMF_Line, i, "user_rikkikind");
			k.args[4] = level.GetUDMFInt(LevelLocals.UDMF_Line, i, "user_rikkiid");
			k.fromLine = ln;
			k.lineSpecial = ln.special;
			for (int a = 0; a < 5; a++) k.lineArgs[a] = ln.args[a];
			ln.special = 0;
			k.SetZ(k.floorz + 36);
			k.UpdateLook();
		}
	}

	// ---- E: the keypad he is facing
	VrkRikkiKeypad Facing(PlayerPawn p)
	{
		VrkRikkiKeypad best = null;
		double bd = 110;
		let it = ThinkerIterator.Create("VrkRikkiKeypad");
		VrkRikkiKeypad k;
		while ((k = VrkRikkiKeypad(it.Next())) != null)
		{
			if (k.done || k.active) continue;
			double d = p.Distance2D(k) - k.radius;
			if (d > bd) continue;
			if (abs(Actor.DeltaAngle(p.angle, p.AngleTo(k))) > 45) continue;
			if (!p.CheckSight(k, SF_IGNOREVISIBILITY)) continue;
			best = k; bd = d;
		}
		return best;
	}

	bool Blocked()
	{
		let h = VrkHandler.Get();
		if (h != null && (h.SceneOpen() || h.finishTimer > 0)) return true;
		let lv = VrkOALevel.Get();
		return lv != null && lv.ModalOpen();
	}

	override void WorldTick()
	{
		if (noRikkiTics > 0) noRikkiTics--;
		if (broadcastNote > 0) broadcastNote--;
		if (fartTics > 0) fartTics--;
		if (rikki == null || rikki.bDestroyed) rikki = VrkRikki.Find();
		if (lexie == null || lexie.bDestroyed) lexie = VrkLexie.Find();
		let p = players[0].mo;
		if (p == null) return;
		int btn = players[0].original_cmd.buttons;
		bool pressed = (btn & BT_USE) && !(prevButtons & BT_USE);
		prevButtons = btn;
		// Rikki's keypad: the move keys repeat the four symbols while he is beside her
		int fwd = players[0].original_cmd.forwardmove, side = players[0].original_cmd.sidemove;
		if (rikki != null && rikki.seqState == 2 && p.Distance2D(rikki) < 260)
		{
			if (fwd > 0 && prevFwd <= 0) rikki.SeqInput(0);
			else if (side > 0 && prevSide <= 0) rikki.SeqInput(1);
			else if (fwd < 0 && prevFwd >= 0) rikki.SeqInput(2);
			else if (side < 0 && prevSide >= 0) rikki.SeqInput(3);
		}
		prevFwd = fwd; prevSide = side;
		if (Blocked()) { aimKeypad = null; return; }
		aimKeypad = Facing(p);
		let lv = VrkOALevel.Get();
		if (lv != null && !lv.KeypadsAllowed()) aimKeypad = null;
		if (pressed && aimKeypad != null) AskRikki(aimKeypad);
	}

	bool AskRikki(VrkRikkiKeypad k)
	{
		let r = VrkRikki.Find();
		let p = players[0].mo;
		if (r == null || p == null || (!r.following && !r.Busy()) || r.Distance2D(p) > 900)
		{
			noRikkiTics = 70;
			return false;
		}
		let lv = VrkOALevel.Get();
		if (lv != null && !lv.MayAsk(k)) return false;
		return r.Ask(k);
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Player < 0 || e.Player >= MAXPLAYERS || !playeringame[e.Player]) return;
		if (e.Name ~== "oa_broadcast")
		{
			if (Blocked()) return;
			let lx = VrkLexie.Find();
			if (lx == null || !lx.following) return;
			if (lx.broadcastUsed) { broadcastNote = 70; return; }
			lx.Broadcast();
		}
	}

	// =================================================================================================================
	// drawing
	// =================================================================================================================
	ui Font OAFont() { Font f = Font.GetFont('vpx'); return f != null ? f : NewSmallFont; }
	ui int OAScale(int sh) { return max(1, int(min(sh, Screen.GetWidth() * 0.625) / 600.0 + 0.5)); }

	ui void Box(double x, double y, double w, double h, bool dark, double a)
	{
		Screen.Dim(0xB08A3E, a, int(x), int(y), int(w), int(h));
		Screen.Dim(dark ? 0x1C2448 : 0xFBF5E6, a, int(x) + 2, int(y) + 2, int(w) - 4, int(h) - 4);
	}

	ui void Text(Font f, double x, double y, String s, Color c, double a, int sc)
	{
		Screen.DrawText(f, Font.CR_UNTRANSLATED, floor(x), floor(y), s, DTA_Color, c, DTA_Alpha, a, DTA_ScaleX, sc, DTA_ScaleY, sc);
	}

	ui void Prompt(String key, int sw, int sh, bool dim = false)
	{
		String t = StringTable.Localize(key);
		Font f = OAFont();
		int sc = OAScale(sh);
		double fh = f.GetHeight() * sc;
		double w = f.StringWidth(t) * sc + fh * 1.2, h = floor(fh * 1.3);
		double x = floor((sw - w) / 2), y = floor(sh * 0.56);
		Box(x, y, w, h, true, 0.9);
		Text(f, x + fh * 0.6, y + (h - fh) / 2, t, dim ? Color(255, 0xB0, 0xA8, 0x98) : Color(255, 0xF2, 0xC8, 0x5A), 1.0, sc);
	}

	override void RenderOverlay(RenderEvent e)
	{
		int sw = Screen.GetWidth(), sh = Screen.GetHeight();
		let h = VrkHandler.Get();
		if (h != null && (h.scActive || h.koKind != 0 || h.finishTimer > 0)) return;
		if (automapactive) return;
		let lv = VrkOALevel.Get();
		bool modal = lv != null && lv.ModalOpen();
		if (!modal)
		{
			if (aimKeypad != null) Prompt(aimKeypad.done ? "$OA_PROMPT_DONE" : PromptFor(aimKeypad), sw, sh);
			else if (noRikkiTics > 0) Prompt("$OA_PROMPT_NORIKKI", sw, sh, true);
			if (broadcastNote > 0) Prompt("$OA_BROADCAST_USED", sw, sh, true);
		}
		DrawLaptop(sw, sh);
		DrawBroadcastHint(sw, sh);
		if (fartTics > 0) DrawFart(sw, sh);
	}

	// playtest five: a numbered panel says its number, and anything Rikki was pulled off says how much of it is left done
	ui String PromptFor(VrkRikkiKeypad k)
	{
		String t = StringTable.Localize("$OA_PROMPT_HACK");
		if (k.Kind() == 4 && VrkOALevel.Get() != null && k.args[4] >= 31 && k.args[4] <= 39) t = String.Format(StringTable.Localize("$OA_PROMPT_PANEL"), k.args[4] - 30);
		int pc = int(k.SavedFraction() * 100);
		if (pc > 0) t = String.Format("%s  (%d%% done)", t, pc);
		return t;
	}

	// The laptop: a small frame drawn by the game, lower right, with the bar filling; her face beside it.
	ui void DrawLaptop(int sw, int sh)
	{
		let r = rikki;
		if (r == null || !r.Working() || r.job == null) return;
		Font f = OAFont();
		int sc = OAScale(sh);
		double fh = f.GetHeight() * sc;
		double w = floor(sw * 0.21), hh = floor(w * 0.56);
		let vh = VrkHandler.Get();
		double bottom = vh != null ? vh.ViewBottom(sh) : sh * 0.84;
		double x = floor(sw - w - sw * 0.03), y = floor(bottom - hh * 1.45);
		double bz = max(3, w * 0.04);
		TextureID frm = TexMan.CheckForTexture("OAHFRM", TexMan.Type_Any);
		if (frm.IsValid())
		{
			// her laptop as drawn (UI_HACK), the screen darkened for the words and the bar
			double fw = w * 1.18, fh2 = fw * 40.0 / 54.0;
			Screen.DrawTexture(frm, false, x - w * 0.09, y - hh * 0.12, DTA_DestWidthF, fw, DTA_DestHeightF, fh2, DTA_TopOffset, 0, DTA_LeftOffset, 0);
			Screen.Dim(0x0C1418, 0.85, int(x + bz), int(y + bz), int(w - 2 * bz), int(hh - 2 * bz));
		}
		else
		{
			// the lid: dark grey bezel, the screen inside, the base under it
			Screen.Dim(0x2A2A30, 0.95, int(x), int(y), int(w), int(hh));
			Screen.Dim(0x0C1418, 1.0, int(x + bz), int(y + bz), int(w - 2 * bz), int(hh - 2 * bz));
			Screen.Dim(0x4A4A52, 0.95, int(x - w * 0.06), int(y + hh), int(w * 1.12), int(max(3, hh * 0.08)));
			// stickers on the lid's edge
			static const int stick[] = { 0xE85A8A, 0x5AC8E8, 0xF2C85A, 0x8AE85A };
			for (int i = 0; i < 4; i++) Screen.Dim(stick[i], 0.9, int(x + w * (0.08 + i * 0.07)), int(y + hh - bz * 0.8), int(bz * 1.4), int(bz * 0.6));
		}
		double ix = x + bz * 2, iw = w - bz * 4;
		String title = StringTable.Localize("$OA_HACK_RESET");
		if (r.job.Stages() > 1) title = String.Format(StringTable.Localize("$OA_HACK_STAGE"), r.stage, r.job.Stages());
		Text(f, ix, y + bz * 1.6, title, Color(255, 0x7C, 0xE8, 0x9A), 1.0, sc);
		// the bar
		double by = y + hh * 0.52, bh = max(6, hh * 0.16);
		Screen.Dim(0x203028, 1.0, int(ix), int(by), int(iw), int(bh));
		double frac = r.phase == 3 ? 1.0 : r.Fraction();
		bool stopped = r.Stopped();
		Screen.Dim(stopped ? 0xC84040 : 0x50E070, 1.0, int(ix + 1), int(by + 1), int(max(0, (iw - 2) * frac)), int(bh - 2));
		String st;
		if (r.jostleTics > 0) st = StringTable.Localize("$OA_HACK_STOPPED");
		else if (r.job.blockReason.Length() > 0) st = StringTable.Localize(r.job.blockReason);
		else st = String.Format("%d%%", int(frac * 100));
		Color sc2 = stopped ? Color(255, 0xFF, 0x70, 0x70) : Color(255, 0xC8, 0xF0, 0xD0);
		if (!stopped || (level.maptime / 10) % 2 == 0) Text(f, ix, by + bh + fh * 0.4, st, sc2, 1.0, sc);
		// the four symbols: shown one by one, then his turn to repeat them
		if (r.seqState == 1 || r.seqState == 2)
		{
			static const String sym[] = { "^", ">", "v", "<" };
			String lab = StringTable.Localize(r.seqState == 1 ? "$OA_SEQ_WATCH" : "$OA_SEQ_REPEAT");
			double sy = y + hh * 0.26;
			Text(f, ix + iw - f.StringWidth(lab) * sc, y + bz * 1.6, lab, Color(255, 0xF2, 0xC8, 0x5A), 1.0, sc);
			for (int i = 0; i < 4; i++)
			{
				int stp = max(1, r.seqShow);
				bool lit = r.seqState == 1 ? (r.seqTics / stp == i) : (i < r.seqPos);
				bool shown = r.seqState == 1 ? (r.seqTics / stp >= i) : (i < r.seqPos);
				String g = shown ? sym[r.seq[i]] : "_";
				Text(f, ix + i * fh * 1.6, sy, g, lit ? Color(255, 0xFF, 0xFF, 0x80) : Color(255, 0x70, 0xA0, 0x80), 1.0, sc * 2);
			}
		}
		// her face, to the left of the laptop
		TextureID t = TexMan.CheckForTexture("OARKF0", TexMan.Type_Any);
		if (t.IsValid())
		{
			double fs = hh * 0.48;
			Screen.DrawTexture(t, false, x - fs - w * 0.08, y + hh - fs, DTA_DestWidthF, fs, DTA_DestHeightF, fs, DTA_TopOffset, 0, DTA_LeftOffset, 0);
		}
	}

	// While Lexie is with him and has not used it here: a small reminder, lower left, above the status bar.
	ui void DrawBroadcastHint(int sw, int sh)
	{
		let lx = lexie;
		if (lx == null || !lx.CanBroadcast()) return;
		let lv = VrkOALevel.Get();
		if (lv != null && lv.ModalOpen()) return;
		Font f = OAFont();
		int sc = OAScale(sh);
		double fh = f.GetHeight() * sc;
		String t = StringTable.Localize("$OA_BROADCAST_READY");
		double w = f.StringWidth(t) * sc + fh * 3.2, h = floor(fh * 2.0);
		double x = floor(sw * 0.02), y = floor(sh * 0.62);
		Box(x, y, w, h, true, 0.75);
		TextureID ft = TexMan.CheckForTexture("OALXF0", TexMan.Type_Any);
		if (ft.IsValid()) Screen.DrawTexture(ft, false, x + 3, y + 3, DTA_DestWidthF, h - 6, DTA_DestHeightF, h - 6, DTA_TopOffset, 0, DTA_LeftOffset, 0);
		Text(f, x + h + fh * 0.3, y + (h - fh) / 2, t, Color(255, 0xF2, 0xC8, 0x5A), 1.0, sc);
	}

	ui void DrawFart(int sw, int sh)
	{
		String t = StringTable.Localize("$OA_FART");
		double s = max(2.0, sh / 120.0);
		double a = min(1.0, fartTics / 12.0);
		Screen.DrawText(NewSmallFont, Font.CR_GOLD, (sw - NewSmallFont.StringWidth(t) * s) / 2, sh * 0.30, t, DTA_ScaleX, s, DTA_ScaleY, s, DTA_Alpha, a);
	}
}
