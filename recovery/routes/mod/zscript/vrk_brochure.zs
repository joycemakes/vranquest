// HUD (dev19): the Arsenal brochure (DESIGN_HUD.md sections 00, 0 and 2). Jake's Punany Programme prospectus, laser
// printed as the toner runs out, Vran's biro on it. Key I (VrkHudHandler.InputProcess opens it with
// Menu.SetMenu('VrkArsenalMenu'); a menu, so the game pauses while it is open). I, Escape or a right click closes it;
// I again during the unfold skips it.
// The unfold (about a second): the folded leaflet flies up from the bottom spinning once, opens in three panels
// (ARS_FOLD), the spread settles (ARS_SPREAD) and the first page fades in.
// Tabs: ARSENAL (the how-to page first, then everything he carries in wheel order, then the rest, not yet found) and
// ITEMS (the story things; found once carried, kept as souvenirs). Pages turn with the mouse wheel, the arrow keys,
// A/D or the page corners. EQUIP (or E) takes it in hand and closes; DROP leaves it behind (fists never).
// Every size here comes from the screen and the dialogue size: no text is smaller than the dialogue.

class VrkArsenalMenu : GenericMenu
{
	const UNFOLD = 1000;
	int openMs, flipMs, flipDir, tab, page;
	bool skipped;
	Array<int> pages;            // entries of VrkHudArs for the tab; -1 = the how-to page
	Array<int> droppedHere;      // dropped while open (the game is paused: the drop happens when it closes)
	// hit boxes in screen pixels, set by the drawer
	double bx, by, bw, bh;       // the spread
	double tabX[4], tabY, tabW, tabH;      // DIARY (dev20): a third tab
	VrkDiaryView diary;      // DIARY (dev20): the diary tab (zscript/vrk_diary.zs)
	bool dyShalom4Sent;      // DIARY (b11): SHALOM_4 told to the diary once this opening
	double eqX, eqY, eqW, eqH, drX, drY, drW, drH, cnL, cnR, cnY, cnS;

	override void Init(Menu parent)
	{
		Super.Init(parent);
		DontDim = true;
		DontBlur = true;
		openMs = MSTime();
		MenuSound("vrkhud/paper");
		Build(0);
		Console.PrintfEx(PRINT_NONOTIFY, "VRKHUD brochure open (%d pages)", pages.Size());
	}

	void Build(int t)
	{
		t = clamp(t, 0, 3);
		tab = t;
		page = 0;
		pages.Clear();
        if (t == 3) { for (int i = 0; i < 12; i++) pages.Push(i); return; }
		if (t == 2) { if (diary == null) diary = new("VrkDiaryView"); page = diary.Fill(pages); return; }      // DIARY (dev20)
		if (t == 1)
		{
			for (int e = VrkHudArs.NARS; e < VrkHudArs.NALL; e++) if (!VrkHudArs.WeaponEntry(e)) pages.Push(e);
			return;
		}
		pages.Push(-1);
		let st = VrkHudHandler.St(players[consoleplayer].mo);
		if (st != null)
			for (int i = 0; i < st.order.Size(); i++)
			{
				int e = VrkHudArs.EntryOfName(st.order[i]);
				if (e >= 0 && pages.Find(e) == pages.Size()) pages.Push(e);
			}
		for (int e = 0; e < VrkHudArs.NARS; e++) if (pages.Find(e) == pages.Size()) pages.Push(e);
        if (pages.Find(VrkHudArs.PHONE) == pages.Size()) pages.Push(VrkHudArs.PHONE);
	}

	// ---- state of an entry
	Actor Me() { return players[consoleplayer].mo; }
	bool Owns(int e)
	{
		let p = Me();
		if (p == null || e < 0 || droppedHere.Find(e) < droppedHere.Size()) return false;
		if (e == 1) return p.FindInventory("VrkSparkFist", true) != null;
		String c = VrkHudArs.Cls(e);
		if (c.Length() == 0) return false;
		Class<Inventory> ci = (Class<Inventory>)(c);
		return ci != null && p.FindInventory(ci) != null;
	}
	bool Found(int e)
	{
		if (e < 0) return true;
		if (Owns(e)) return true;
		if (VrkHudHandler.CV("hud_seen") > 0) return true;
		let st = VrkHudHandler.St(Me());
		return st != null && (st.seen & (1 << e));
	}
	int KeyOf(int e)
	{
		let st = VrkHudHandler.St(Me());
		if (st == null || !Owns(e)) return -1;
		int i = e == 1 ? -1 : st.IndexOf(VrkHudArs.Cls(e));
		if (e == 1) { let sf = Me().FindInventory("VrkSparkFist", true); if (sf != null) i = st.IndexOf(sf.GetClassName()); }
		return (i >= 0 && i < 9) ? i + 1 : -1;
	}

	// ---- moving about
	void Turn(int dir)
	{
		int np = clamp(page + dir, 0, pages.Size() - 1);
		if (np == page) return;
		page = np;
		flipDir = dir;
		flipMs = MSTime();
		MenuSound("vrkhud/flip");
	}
	void SetTab(int t)
	{
		if (t == tab) return;
		Build(t);
		flipDir = 1;
		flipMs = MSTime();
		MenuSound("vrkhud/flip");
	}
	bool Unfolding() { return !skipped && MSTime() - openMs < UNFOLD; }
	void Shut()
	{
		MenuSound("vrkhud/paper");
		Console.PrintfEx(PRINT_NONOTIFY, "VRKHUD brochure closed");
		Close();
	}
	void Equip()
	{
		if (tab >= 2) return;      // DIARY (dev20); dev28 HOTLINE: and ALLIES
		int e = pages[page];
		if (e < 0 || !VrkHudArs.WeaponEntry(e) || !Owns(e)) return;
		EventHandler.SendNetworkEvent("vrkhud_equip", e);
		Shut();
	}
	void Drop()
	{
		if (tab >= 2) return;      // DIARY (dev20); dev28 HOTLINE: and ALLIES
		int e = pages[page];
		if (e < 0 || !VrkHudArs.WeaponEntry(e) || VrkHudArs.IsHands(e) || e == VrkHudArs.PHONE || !Owns(e)) return;
		EventHandler.SendNetworkEvent("vrkhud_drop", e);
		droppedHere.Push(e);
		MenuSound("vrkhud/flip");
	}

	override bool MenuEvent(int mkey, bool fromcontroller)
	{
		switch (mkey)
		{
		case MKEY_Back: Shut(); return true;
		case MKEY_Left: if (Unfolding()) skipped = true; Turn(-1); return true;
		case MKEY_Right: if (Unfolding()) skipped = true; Turn(1); return true;
		case MKEY_Up: SetTab(0); return true;
		case MKEY_Down: SetTab(1); return true;
		case MKEY_Enter: Equip(); return true;
		}
		return Super.MenuEvent(mkey, fromcontroller);
	}

	static bool Hit(double mx, double my, double x, double y, double w, double h) { return mx >= x && my >= y && mx < x + w && my < y + h; }

	override bool OnUIEvent(UIEvent ev)
	{
		int t = ev.Type;
		if (t == UIEvent.Type_KeyDown || t == UIEvent.Type_Char)
		{
			int c = ev.KeyChar;
			if (c >= 65 && c <= 90) c += 32;
			if (c == 105) { if (Unfolding()) skipped = true; else if (t == UIEvent.Type_KeyDown) Shut(); return true; }    // i
			if (c == 97) { Turn(-1); return true; }                         // a
			if (c == 100) { Turn(1); return true; }                         // d
			if (c == 101) { Equip(); return true; }                         // e
			if (c == 9) { SetTab((tab + 1) % 4); return true; }             // Tab (DIARY (dev20): three tabs)
			if (c == 106) { SetTab(2); return true; }      // DIARY (dev20): j, the diary
		}
		if (t == UIEvent.Type_WheelUp) { Turn(-1); return true; }
		if (t == UIEvent.Type_WheelDown) { Turn(1); return true; }
		if (t == UIEvent.Type_RButtonDown) { Shut(); return true; }
		if (t == UIEvent.Type_LButtonDown)
		{
			if (Unfolding()) { skipped = true; return true; }
			double mx = ev.MouseX, my = ev.MouseY;
			if (tab == 2 && diary != null && diary.Click(self, mx, my)) return true;      // DIARY (dev20): Play again, Save picture
			for (int k = 0; k < 4; k++) if (Hit(mx, my, tabX[k], tabY, tabW, tabH)) { SetTab(k); return true; }
			if (Hit(mx, my, cnL, cnY, cnS, cnS)) { Turn(-1); return true; }
			if (Hit(mx, my, cnR, cnY, cnS, cnS)) { Turn(1); return true; }
			if (eqW > 0 && Hit(mx, my, eqX, eqY, eqW, eqH)) { Equip(); return true; }
			if (drW > 0 && Hit(mx, my, drX, drY, drW, drH)) { Drop(); return true; }
			return true;
		}
		return Super.OnUIEvent(ev);
	}

	// ================================================================= drawing
	static void Tex(String name, double x, double y, double w, double h, double a = 1, double rot = 0, int desat = 0, Color tint = 0)
	{
		VrkHudHandler.Tex(name, x + w / 2, y + h / 2, w, h, a, rot, desat, tint);
	}

	override void Drawer()
	{
		int sw = Screen.GetWidth(), sh = Screen.GetHeight();
		int now = MSTime();
		double t = skipped ? 1.0 : clamp((now - openMs) / double(UNFOLD), 0, 1);
		Screen.Dim(0x000000, 0.65 * min(1.0, t * 4), 0, 0, sw, sh);
		// the open spread: 3:2, as big as fits
		bw = min(sw * 0.94, sh * 0.86 * 1.5);
		bh = bw / 1.5;
		bx = (sw - bw) / 2;
		by = (sh - bh) / 2 + sh * 0.03;
		double cx = sw / 2.0, cy = by + bh / 2;
		if (t < 0.35)
		{
			// the folded leaflet flies up from the bottom and spins once
			double k = t / 0.35, e = 1 - (1 - k) * (1 - k);
			double s = bh * (0.45 + 0.25 * e);
			Tex("HZFOLD0", cx - s * 0.75, sh + s - (sh + s - cy) * e - s / 2, s * 1.5, s, 1, 360 * e);
			return;
		}
		if (t < 0.85)
		{
			double k = (t - 0.35) / 0.5;
			int fr = clamp(1 + int(k * 3), 1, 3);
			double s = 0.7 + 0.3 * k;
			Tex("HZFOLD" .. fr, cx - bw * s / 2, cy - bh * s / 2, bw * s, bh * s);
			return;
		}
		double fa = t < 1 ? (t - 0.85) / 0.15 : 1.0;
		if (fa < 1) Tex("HZFOLD3", bx, by, bw, bh, 1 - fa);
		Tex(tab == 2 ? "DYBOOK" : "HZSPRD", bx, by, bw, bh, fa);      // DIARY (dev20): the diary (UI_DIARY) on its tab
		DrawTabs(fa);
		DrawPage(fa, now);
	}

	void DrawTabs(double a)
	{
		tabW = bw * 0.16; tabH = tabW * 0.3; tabY = by - tabH * 0.8;
		static const String tx[] = { "HZTAB0", "HZTAB2" };
		for (int k = 0; k < 2; k++)
		{
			tabX[k] = bx + bw * 0.05 + k * tabW * 1.08;
			Tex(tx[k], tabX[k], tabY + (k == tab ? 0 : tabH * 0.12), tabW, tabH, a * (k == tab ? 1 : 0.6));
		}
		tabX[2] = bx + bw * 0.05 + 2 * tabW * 1.08;      // DIARY (dev20): the DIARY tab
		VrkDiaryView.TabLabel(tabX[2], tabY, tabW, tabH, a, tab == 2);
        tabX[3] = bx + bw * 0.05 + 3 * tabW * 1.08;
        Screen.Dim(0xD7CEB6, a * 0.9, int(tabX[3]), int(tabY), int(tabW), int(tabH));
        Font af = VrkHudHandler.TFont(); double asc = min(tabH * 0.62 / af.GetHeight(), tabW * 0.85 / af.StringWidth("FEATS"));
        Ink("FEATS", tabX[3] + tabW / 2, tabY + tabH * 0.18, asc, Font.CR_BLACK, a, true);
	}

	void DrawPage(double a, int now)
	{
		double ds = VrkHudHandler.DScale(Screen.GetHeight());
		Font f = VrkHudHandler.TFont();
		double lh = f.GetHeight() * ds;
		// the flip: the page slides in from the side it was turned to
		double k = clamp((now - flipMs) / 220.0, 0, 1);
		double off = flipDir * (1 - k) * (1 - k) * bw * 0.06;
		a *= 0.3 + 0.7 * k;
		int e = pages[page];
		// corners and the page count
		cnS = bw * 0.075; cnY = by + bh - cnS; cnL = bx; cnR = bx + bw - cnS;
		if (page > 0) Tex("HZCRL", cnL, cnY, cnS, cnS, a);
		if (page < pages.Size() - 1) Tex("HZCRR", cnR, cnY, cnS, cnS, a);
		Ink(String.Format("%d / %d", page + 1, pages.Size()), bx + bw / 2, by + bh - lh * 1.4, ds, Font.CR_DARKGRAY, a, true);
		eqW = 0; drW = 0;
		if (tab == 3) { VrkAchievementPage.Draw(self, a, e); return; }
		if (tab == 2) { if (diary != null) diary.Draw(self, a, off, ds, now); return; }      // DIARY (dev20)
		if (e < 0) { HowTo(a, off, ds, f); return; }
		bool found = Found(e);
		// the picture: the left two panels
		double px = bx + bw * 0.05 + off, py = by + bh * 0.14, pw = bw * 0.56, ph = pw / 1.5;
		String plate = VrkHudArs.Plate(e);
		if (VrkHudArs.Id(e) == "beam" && TexMan.CheckForTexture("SITHVRAN", TexMan.Type_Any).IsValid()) plate = "SITHVRAN";
		if (found) Tex(plate, px, py, pw, ph, a);
		else
		{
			Tex(plate, px, py, pw, ph, a * 0.55, 0, 255, Color(200, 70, 70, 74));
			Tex("HZNOTF", px, py, pw, ph, a);
		}
		// the words: the right panel
		double tx = bx + bw * 0.655 + off, tw = bw * 0.31, y = by + bh * 0.13;
		if (found) { ds = EntryScale(e, tw, bh * 0.65, ds); lh = f.GetHeight() * ds; }
		String nm = found ? VrkHudArs.Name(e) : StringTable.Localize("$HUD_NOTYET");
		y = Para(nm.MakeUpper(), tx, y, tw, ds * 2, Font.CR_BLACK, a);
		if (!found)
		{
			y = Para(StringTable.Localize("$HUD_NOTYET_LINE"), tx, y + lh * 0.4, tw, ds, Font.CR_DARKGRAY, a);
			return;
		}
		if (VrkHudArs.Id(e) == "postcard" && !dyShalom4Sent) { dyShalom4Sent = true; if (!(VrkDiary.CoverField(VrkDiary.Raw(), 1) & 8)) EventHandler.SendNetworkEvent("vrkdiary_shalom", 4); }   // DIARY (b11): the postcard's ITEMS page shown
		if (VrkHudArs.WeaponEntry(e))
		{
			int key = KeyOf(e);
			String kl = key > 0 ? String.Format(StringTable.Localize("$HUD_KEYLINE"), key) : StringTable.Localize(Owns(e) ? "$HUD_KEYWHEEL" : "$HUD_NOTCARRIED");
			y = Para(kl, tx, y + lh * 0.2, tw, ds, Font.CR_DARKRED, a);
			y = Para(VrkHudArs.Text(e, "_FACTS"), tx, y + lh * 0.3, tw, ds, Font.CR_BLACK, a);
			let p = Me();
			int r = VrkHudHandler.RankOf(p, e), kl2 = VrkHudHandler.KillsOf(p, e);
			int nx = r >= 3 ? -1 : (r == 2 ? 75 : 25);
			String rl = nx > 0 ? String.Format(StringTable.Localize("$HUD_RANKLINE"), VrkHudArs.Roman(r), kl2, nx) : String.Format(StringTable.Localize("$HUD_RANKTOP"), kl2);
			y = Para(rl, tx, y + lh * 0.3, tw, ds, Font.CR_DARKGRAY, a);
			for (int i = 0; i < 3; i++) Tex(i < r ? "HZPIP1" : "HZPIP0", tx + i * lh * 1.1, y + lh * 0.1, lh * 0.9, lh * 0.9, a);
			y += lh * 1.2;
		}
		y = Para(VrkHudArs.Text(e, "_FOR"), tx, y + lh * 0.3, tw, ds, Font.CR_BLACK, a);
		// Vran's note in biro, in the margin under the picture
		Para(VrkHudArs.Text(e, "_VRAN"), px + pw * 0.04, py + ph + lh * 0.6, pw * 0.92, ds, Font.CR_BLUE, a, true);
		// EQUIP and DROP
		if (VrkHudArs.WeaponEntry(e) && Owns(e))
		{
			eqW = bw * 0.12; eqH = eqW * 0.38; eqX = tx; eqY = by + bh - eqH - bh * 0.13;
			Tex("HZEQP", eqX, eqY, eqW, eqH, a);
			if (!VrkHudArs.IsHands(e) && e != VrkHudArs.PHONE) { drW = eqW; drH = eqH; drX = eqX + eqW * 1.15; drY = eqY; Tex("HZDRP", drX, drY, drW, drH, a); }
			Para(StringTable.Localize("$HUD_EQUIPKEYS"), tx, eqY - lh * 1.2, tw, ds, Font.CR_DARKGRAY, a);   // b12: wrapped to the panel
		}
		else if (VrkHudArs.WeaponEntry(e) && droppedHere.Find(e) < droppedHere.Size())
			Para(StringTable.Localize("$HUD_LEFTBEHIND"), tx, by + bh * 0.78, tw, ds, Font.CR_DARKRED, a);
	}

	// Fit the entire right column above Equip/Drop, including dynamic controls and rank.
	double EntryScale(int e, double width, double height, double base)
	{
		Font f = VrkHudHandler.TFont();
		double sc = base;
		for (int attempt = 0; attempt < 12; attempt++)
		{
			double used = ParaHeight(VrkHudArs.Name(e).MakeUpper(), width, sc * 2);
			used += ParaHeight(VrkHudArs.Text(e, "_FOR"), width, sc);
			if (VrkHudArs.WeaponEntry(e))
			{
				int key = KeyOf(e);
				String controls = key > 0 ? String.Format(StringTable.Localize("$HUD_KEYLINE"), key)
					: StringTable.Localize(Owns(e) ? "$HUD_KEYWHEEL" : "$HUD_NOTCARRIED");
				used += ParaHeight(controls, width, sc);
				used += ParaHeight(VrkHudArs.Text(e, "_FACTS"), width, sc);
				let p = Me();
				int rank = VrkHudHandler.RankOf(p,e), kills = VrkHudHandler.KillsOf(p,e);
				String ranks = rank >= 3 ? String.Format(StringTable.Localize("$HUD_RANKTOP"),kills)
					: String.Format(StringTable.Localize("$HUD_RANKLINE"),VrkHudArs.Roman(rank),kills,rank == 2 ? 75 : 25);
				used += ParaHeight(ranks,width,sc);
				used += ParaHeight(StringTable.Localize("$HUD_EQUIPKEYS"),width,sc);
				used += f.GetHeight()*sc*3.8;
			}
			if (used <= height) return sc;
			sc *= 0.9;
		}
		return sc;
	}

	void HowTo(double a, double off, double ds, Font f)
	{
		// b12 (QA2 HIGH): every line wrapped to the paper (the pixel font is wider than the old one); the four lines
		// shrink a step at a time until they fit above Vran's note
		double lh = f.GetHeight() * ds;
		double x0 = bx + bw * 0.08 + off, w = bw * 0.84, top = by + bh * 0.13, bottom = by + bh * 0.76;
		static const String keys[] = { "$HUD_TUT_1", "$HUD_TUT_2", "$HUD_TUT_3", "$HUD_HOWTO_4" };
		double sc = ds * 2;
		for (int tries = 0; tries < 6; tries++)
		{
			double hgt = ParaHeight(StringTable.Localize("$HUD_HOWTO_TITLE"), w, sc) + lh * 1.2;
			for (int i = 0; i < 4; i++) hgt += ParaHeight(StringTable.Localize(keys[i]), w, sc) + lh * 0.7;
			if (top + hgt <= bottom) break;
			sc = max(ds, sc * 0.85);
		}
		double y = Para(StringTable.Localize("$HUD_HOWTO_TITLE"), x0, top, w, sc, Font.CR_BLACK, a, true) + lh * 1.2;
		for (int i = 0; i < 4; i++) y = Para(StringTable.Localize(keys[i]), x0, y, w, sc, i < 3 ? Font.CR_BLACK : Font.CR_DARKGRAY, a, true) + lh * 0.7;
		Para(StringTable.Localize("$HUD_HOWTO_VRAN"), x0, max(y, by + bh * 0.80), w, ds, Font.CR_BLUE, a, true);
	}

	// one line of print (centred or from the left)
	static void Ink(String s, double x, double y, double sc, int col, double a, bool centre)
	{
		Font f = VrkHudHandler.TFont();
		double w = f.StringWidth(s) * sc;
		Screen.DrawText(f, Font.CR_UNTRANSLATED, centre ? x - w / 2 : x, y, s, DTA_ScaleX, sc, DTA_ScaleY, sc, DTA_Alpha, a, DTA_Color, VrkHudHandler.Col(col));
	}
	// b12: how tall Para would draw it
	static double ParaHeight(String s, double w, double sc)
	{
		Font f = VrkHudHandler.TFont();
		BrokenLines bl = f.BreakLines(s, int(w / sc));
		return bl.Count() * f.GetHeight() * sc * 1.08;
	}
	// a wrapped paragraph; returns the y under it
	static double Para(String s, double x, double y, double w, double sc, int col, double a, bool centre = false)
	{
		Font f = VrkHudHandler.TFont();
		BrokenLines bl = f.BreakLines(s, int(w / sc));
		double lh = f.GetHeight() * sc * 1.08;
		for (int i = 0; i < bl.Count(); i++)
		{
			String ln = bl.StringAt(i);
			double lx = centre ? x + (w - f.StringWidth(ln) * sc) / 2 : x;
			Screen.DrawText(f, Font.CR_UNTRANSLATED, lx, y, ln, DTA_ScaleX, sc, DTA_ScaleY, sc, DTA_Alpha, a, DTA_Color, VrkHudHandler.Col(col));
			y += lh;
		}
		return y;
	}
}
