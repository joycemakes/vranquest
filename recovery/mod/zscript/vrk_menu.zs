// Menus with nothing left over from Doom: the red velvet curtain behind the main, episode, difficulty, load and save
// menus, the difficulty descriptions, and the controls / credits pages (F1, and from Options).

class VrkMenuArt ui
{
	static void Curtain(double dim = 0.0)
	{
		int sw = Screen.GetWidth(), sh = Screen.GetHeight();
		Screen.Dim(0, 1.0, 0, 0, sw, sh);
		TextureID t = TexMan.CheckForTexture("UICURTN", TexMan.Type_Any);
		if (t.IsValid())
		{
			// cover the screen, keeping the picture's shape
			double s = max(sw / 640.0, sh / 427.0);
			double w = 640 * s, h = 427 * s;
			Screen.DrawTexture(t, false, (sw - w) / 2, (sh - h) / 2, DTA_DestWidthF, w, DTA_DestHeightF, h);
		}
		if (dim > 0) Screen.Dim(0, dim, 0, 0, sw, sh);
	}

	// W A S D move through the menus as the arrow keys do (the owner, 1 December). Gives the menu key for a typed
	// letter, or -1. Called from OnUIEvent, before the menu's own one-letter shortcuts (so S is "down", not "Save").
	static int Wasd(UIEvent ev)
	{
		if (ev.type != UIEvent.Type_KeyDown && ev.type != UIEvent.Type_KeyRepeat) return -1;
		int ch = ev.KeyChar;
		if (ch >= 97 && ch <= 122) ch -= 32;
		if (ch == 87) return Menu.MKEY_Up;       // W
		if (ch == 83) return Menu.MKEY_Down;     // S
		if (ch == 65) return Menu.MKEY_Left;     // A
		if (ch == 68) return Menu.MKEY_Right;    // D
		return -1;
	}
}

class VrkListMenu : ListMenu
{
	override void Drawer()
	{
		VrkMenuArt.Curtain(0.15);
		Super.Drawer();
	}

	override bool OnUIEvent(UIEvent ev)
	{
		int k = VrkMenuArt.Wasd(ev);
		if (k >= 0) return MenuEvent(k, false);
		return Super.OnUIEvent(ev);
	}
}

class VrkSkillMenu : VrkListMenu
{
	int pressedChoice;
	int faceTics, animatedChoice;
	static const String skillNames[] = { "$VRK_SK1", "$VRK_SK2", "$VRK_SK3", "$VRK_SK4", "$VRK_SK5" };

	override void Init(Menu parent, ListMenuDescriptor desc)
	{
		Super.Init(parent, desc);
		pressedChoice = -1;
		animatedChoice = SelectedChoice();
		faceTics = 0;
	}

	override void Ticker()
	{
		Super.Ticker();
		int chosen = SelectedChoice();
		if (chosen != animatedChoice)
		{
			animatedChoice = chosen;
			faceTics = 0;
		}
		else faceTics = (faceTics + 1) % 210;
	}

	String Portrait(int choice, bool selected)
	{
		// Use the matching injury stage's grin, glances and determined expression.
		if (selected)
		{
			int phase = faceTics / 2;
			if (phase < 16) return String.Format("STFEVL%d", choice);
			if (phase >= 32 && phase < 46) return String.Format("STFST%d0", choice);
			if (phase >= 60 && phase < 74) return String.Format("STFST%d2", choice);
			if (phase >= 82 && phase < 94) return String.Format("STFKILL%d", choice);
		}
		return String.Format("STFST%d1", choice);
	}

	int ChoiceItem(int choice)
	{
		int count = 0;
		for (int i = 0; i < mDesc.mItems.Size(); i++)
		{
			if (!mDesc.mItems[i].Selectable()) continue;
			if (count++ == choice) return i;
		}
		return -1;
	}

	int SelectedChoice()
	{
		for (int i = 0; i < 5; i++) if (ChoiceItem(i) == mDesc.mSelectedItem) return i;
		return 2;
	}

	void CentreText(Font f, String text, double cx, double y, double height, double maxWidth, int colour)
	{
		double scale = min(height / f.GetHeight(), maxWidth / max(1, f.StringWidth(text)));
		Screen.DrawText(f, Font.CR_UNTRANSLATED, cx - f.StringWidth(text) * scale / 2, y, text,
			DTA_ScaleX, scale, DTA_ScaleY, scale, DTA_Color, VrkHudHandler.Col(colour));
	}

	override void Drawer()
	{
		VrkMenuArt.Curtain(0.82);
		int sw = Screen.GetWidth(), sh = Screen.GetHeight();
		int chosen = SelectedChoice();
		double left = sw * 0.035, step = sw * 0.93 / 5;
		CentreText(BigFont, "CHOOSE YOUR FATE", sw * 0.5, sh * 0.12, sh * 0.052, sw * 0.90, Font.CR_GOLD);
		Font f = NewSmallFont;
		for (int i = 0; i < 5; i++)
		{
			bool selected = i == chosen;
			double cx = left + step * (i + 0.5);
			// These are Vran's existing five health-stage portraits, from healthy to battered.
			TextureID face = TexMan.CheckForTexture(Portrait(i, selected), TexMan.Type_Any);
			if (face.IsValid())
			{
				Vector2 size = TexMan.GetScaledSize(face);
				double breath = selected ? sin(faceTics * 360.0 / 210) : 0;
				double scale = min(step * (selected ? 0.91 : 0.82) / size.x, sh * (selected ? 0.34 : 0.31) / size.y);
				scale *= 1 + breath * 0.012;
				Screen.DrawTexture(face, false, cx - size.x * scale / 2, sh * (0.60 - breath * 0.004) - size.y * scale,
					DTA_DestWidthF, size.x * scale, DTA_DestHeightF, size.y * scale,
					DTA_LeftOffset, 0, DTA_TopOffset, 0, DTA_Alpha, selected ? 1.0 : 0.72);
			}
			Screen.Dim(selected ? 0xE9BD68 : 0x603B24, selected ? 1.0 : 0.45,
				int(cx - step * 0.40), int(sh * 0.627), int(step * 0.80), max(2, int(sh * (selected ? 0.006 : 0.002))));
			double textScale = max(12, min(sh * 0.025, step * 0.12)) / f.GetHeight();
			BrokenLines lines = f.BreakLines(StringTable.Localize(skillNames[i]), int(step * 0.92 / textScale));
			for (int line = 0; line < lines.Count(); line++)
			{
				String text = lines.StringAt(line);
				Screen.DrawText(f, Font.CR_UNTRANSLATED, cx - f.StringWidth(text) * textScale / 2,
					sh * 0.67 + line * (f.GetHeight() + 3) * textScale, text,
					DTA_ScaleX, textScale, DTA_ScaleY, textScale,
					DTA_Color, VrkHudHandler.Col(selected ? Font.CR_GOLD : Font.CR_WHITE));
			}
		}
	}

	override bool MenuEvent(int mkey, bool fromcontroller)
	{
		if (mkey == MKEY_Left) return Super.MenuEvent(MKEY_Up, fromcontroller);
		if (mkey == MKEY_Right) return Super.MenuEvent(MKEY_Down, fromcontroller);
		// Native activation preserves each real skill and the hardest skill's confirmation.
		if (mkey == MKEY_Enter) Console.PrintfEx(PRINT_NONOTIFY, "VRKDIFFICULTY choose %d", SelectedChoice() + 1);
		return Super.MenuEvent(mkey, fromcontroller);
	}

	override bool MouseEvent(int type, int x, int y)
	{
		double sw = Screen.GetWidth(), sh = Screen.GetHeight();
		double left = sw * 0.035, step = sw * 0.93 / 5;
		int choice = int(floor((x - left) / step));
		if (x < left || choice < 0 || choice >= 5 || y < sh * 0.18 || y > sh * 0.80)
		{
			if (type == MOUSE_Release) pressedChoice = -1;
			return false;
		}
		int item = ChoiceItem(choice);
		if (item < 0) return false;
		mDesc.mSelectedItem = item;
		if (type == MOUSE_Click) pressedChoice = choice;
		if (type == MOUSE_Release)
		{
			bool activate = pressedChoice == choice;
			pressedChoice = -1;
			if (activate) return MenuEvent(MKEY_Enter, true);
		}
		return true;
	}

	override bool OnUIEvent(UIEvent ev)
	{
		// Portrait hover works even with the engine's click-only menu preference.
		if (ev.Type == UIEvent.Type_MouseMove && MouseEvent(MOUSE_Move, ev.MouseX, ev.MouseY)) return true;
		if (ev.Type == UIEvent.Type_KeyDown && (ev.KeyChar == 32 || ev.KeyChar == 69 || ev.KeyChar == 101))
			return MenuEvent(MKEY_Enter, false);
		if (ev.Type == UIEvent.Type_KeyDown && ev.KeyChar >= 49 && ev.KeyChar <= 53)
		{
			int item = ChoiceItem(ev.KeyChar - 49);
			if (item >= 0) { mDesc.mSelectedItem = item; MenuSound("menu/cursor"); return true; }
		}
		return Super.OnUIEvent(ev);
	}
}

class VrkLoadMenu : LoadMenu
{
	override void Drawer()
	{
		VrkMenuArt.Curtain(0.45);
		Super.Drawer();
	}
}

class VrkSaveMenu : SaveMenu
{
	override void Drawer()
	{
		VrkMenuArt.Curtain(0.45);
		Super.Drawer();
	}
}

// Controls, credits, and the Freedoom licence notice, one page at a time.
class VrkHelpMenu : GenericMenu
{
	int page;

	override void Init(Menu parent)
	{
		Super.Init(parent);
		page = 0;
	}

	override void Drawer()
	{
		VrkMenuArt.Curtain(0.72);
		double vw = page == 2 ? 920 : 640, vh = vw * 0.625;
		String title, body;
		if (page == 0) { title = "$VRK_HELP_TITLE1"; body = "$VRK_HELP_CONTROLS"; }
		else if (page == 1) { title = "$VRK_HELP_TITLE2"; body = "$VRK_HELP_CREDITS"; }
		else { title = "Freedoom"; body = "$VRK_LICENCE"; }
		title = StringTable.Localize(title);
		body = StringTable.Localize(body);
		Screen.DrawText(BigFont, Font.CR_UNTRANSLATED, (vw / 2 - BigFont.StringWidth(title)) / 2, 14, title,
			DTA_VirtualWidthF, vw / 2, DTA_VirtualHeightF, vh / 2, DTA_KeepRatio, true);
		Font f = NewSmallFont;
		BrokenLines bl = f.BreakLines(body, int(vw - 60));
		int lh = f.GetHeight() + (page == 2 ? 0 : 3);
		double y = vh * 0.16;
		for (int i = 0; i < bl.Count(); i++)
		{
			Screen.DrawText(f, page == 2 ? Font.CR_GRAY : Font.CR_WHITE, 30, y, bl.StringAt(i),
				DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true);
			y += lh;
		}
		String nx = StringTable.Localize("$VRK_HELP_NEXT");
		Screen.DrawText(f, Font.CR_GOLD, (vw - f.StringWidth(nx)) / 2, vh - 22, nx,
			DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_KeepRatio, true);
	}

	override bool MenuEvent(int mkey, bool fromcontroller)
	{
		if (mkey == MKEY_Enter || mkey == MKEY_Right || mkey == MKEY_Down)
		{
			MenuSound("menu/choose");
			page++;
			if (page > 2) Close();
			return true;
		}
		if (mkey == MKEY_Left || mkey == MKEY_Up)
		{
			if (page > 0) { page--; MenuSound("menu/cursor"); }
			return true;
		}
		return Super.MenuEvent(mkey, fromcontroller);
	}

	override bool MouseEvent(int type, int x, int y)
	{
		if (type == MOUSE_Click) return MenuEvent(MKEY_Enter, true);
		return false;
	}

	override bool OnUIEvent(UIEvent ev)
	{
		int k = VrkMenuArt.Wasd(ev);
		if (k >= 0) return MenuEvent(k, false);
		return Super.OnUIEvent(ev);
	}
}

// Chapters (Options > Chapters): every level, in order. The first is always open, a finished one replays from its
// start, and one not reached yet is shown locked. Finished maps are kept in the vrk_done CVar (set at the end card).
class VrkChaptersMenu : OptionMenu
{
	// Every part, in story order: add a line to each table in the merge that brings a new map. A part is open when
	// the part before it has been finished or the part itself has been reached; otherwise it shows locked with its
	// one-line reason. Finished and reached maps are archived CVars (vrk_done, vrk_reached); VrkStaticHandler writes
	// gzdoom.ini as soon as either changes, which is what the web page keeps between sessions.
	// Story order. A part whose map is not in this build is left out. ends[] is the map whose finishing opens the next
	// part (Part 5 ends on MAP06; MAP08, the chamber, sits inside Part 6).
	static const String maps[] = { "MAP01", "MAP02", "MAP09", "MAP10", "MAP03", "MAP04", "MAP12", "MAP11", "MAP05", "MAP07" };   // b7: MAP12 the Basement
	static const String ends[] = { "MAP01", "MAP02", "MAP09", "MAP10", "MAP03", "MAP04", "MAP04", "MAP11", "MAP06", "MAP07" };   // the Basement opens with The Gathering done
	static const String names[] = { "$VRK_CH_MAP01", "$VRK_CH_MAP02", "$VRK_CH_MAP09", "$VRK_CH_MAP10", "$VRK_CH_MAP03",
		"$VRK_CH_MAP04", "$VRK_CH_MAP12", "$VRK_CH_MAP11", "$VRK_CH_MAP05", "$VRK_CH_MAP07" };
	// The maps merged into this build (Freedoom has a MAP01-MAP32 of its own, so MapExists cannot tell): add each merge.
	const MERGED = "MAP01,MAP02,MAP09,MAP10,MAP03,MAP04,MAP12,MAP11,MAP05,MAP07,";
	const ALL_MAPS ="MAP01,MAP02,MAP03,MAP04,MAP05,MAP06,MAP07,MAP08,MAP09,MAP10,MAP11,MAP12,";

	override void Init(Menu parent, OptionMenuDescriptor desc)
	{
		String done = CVar.FindCVar("vrk_done").GetString();
		String reached = CVar.FindCVar("vrk_reached").GetString();
		let skipCV = CVar.FindCVar("vrk_skipped"); String skipped = skipCV != null ? skipCV.GetString() : "";
		String merged = MERGED;      // a local copy: calling IndexOf on the constant itself aborted the web build's VM
		desc.mItems.Clear();
		desc.mItems.Push(new("OptionMenuItemStaticText").Init(" ", 0));
		int prev = -1;
		for (int i = 0; i < maps.Size(); i++)
		{
			if (merged.IndexOf(maps[i]) < 0) continue;
			bool finished = done.IndexOf(maps[i]) >= 0 || done.IndexOf(ends[i]) >= 0;
			bool open = prev < 0 || reached.IndexOf(maps[i]) >= 0 || done.IndexOf(ends[prev]) >= 0;
			String name = StringTable.Localize(names[i]);
			if (open)
			{
				String label = name .. StringTable.Localize(finished ? "$VRK_CH_FINISHED" : "$VRK_CH_PLAY");
				// "closemenu" after "map": choosing from the title menu used to leave the menu over the new map
				desc.mItems.Push(new("OptionMenuItemCommand").Init(label, "map " .. maps[i] .. "; closemenu", false, true));
			}
			else
			{
				desc.mItems.Push(new("OptionMenuItemStaticText").Init(name .. "   (locked)", 0));
			}
			String interior = maps[i] == "MAP05" ? "MAP06" : (maps[i] == "MAP07" ? "MAP08" : "");
			if (interior.Length() > 0 && (reached.IndexOf(interior) >= 0 || done.IndexOf(interior) >= 0))
			{
				String label = interior == "MAP06" ? "Toronto" : "The Chamber";
				if (skipped.IndexOf(interior) >= 0 && done.IndexOf(interior) < 0) label = label .. " (skipped by escort)";
				desc.mItems.Push(new("OptionMenuItemCommand").Init(label, "map " .. interior .. "; closemenu", false, true));
			}
			prev = i;
		}
		desc.mItems.Push(new("OptionMenuItemStaticText").Init(" ", 0));
		Super.Init(parent, desc);
	}

	// b12 (QA2 HIGH: about 12 px over the logo): the page drawn by itself in the pixel font, a line about 1/28 of the
	// screen high, on a dark panel in the lower middle, clear of the logo; the mouse goes by the same rows.
	double rowY0, rowH, rowX0, rowW;
	override void Drawer()
	{
		int sw = Screen.GetWidth(), sh = Screen.GetHeight();
		VrkMenuArt.Curtain(0.0);
		Font f = VrkHudHandler.TFont();
		double sc = max(1.0, (sh / 28.0) / max(1, f.GetHeight()));
		rowH = f.GetHeight() * sc * 1.25;
		int n = mDesc.mItems.Size();
		double tsc = sc * 1.4;
		rowW = sw * 0.70; rowX0 = (sw - rowW) / 2;
		double panelH = f.GetHeight() * tsc * 1.6 + rowH * n + rowH;
		double py = max(sh * 0.30, sh - panelH - sh * 0.06);
		Screen.Dim(0, 0.72, int(rowX0 - sw * 0.02), int(py), int(rowW + sw * 0.04), int(panelH));
		String title = StringTable.Localize("$VRK_M_CHAPTERS");
		VrkHudHandler.TextC(title, sw * 0.5, py + rowH * 0.4, tsc, Font.CR_GOLD);
		rowY0 = py + rowH * 0.4 + f.GetHeight() * tsc * 1.6;
		for (int i = 0; i < n; i++)
		{
			let it = OptionMenuItem(mDesc.mItems[i]);
			if (it == null) continue;
			String s = StringTable.Localize(it.mLabel);
			if (s.Length() == 0 || s == " ") continue;
			bool sel = i == mDesc.mSelectedItem;
			int col = !it.Selectable() ? Font.CR_DARKGRAY : (sel ? Font.CR_GOLD : Font.CR_WHITE);
			double w = f.StringWidth(s) * sc;
			double s2 = w > rowW ? sc * rowW / w : sc;
			w = f.StringWidth(s) * s2;
			double y = rowY0 + i * rowH;
			if (sel) Screen.Dim(Color(255, 200, 160, 60), 0.25, int(rowX0), int(y - rowH * 0.1), int(rowW), int(rowH));
			VrkHudHandler.TextC(s, sw * 0.5, y, s2, col);
		}
	}

	override bool MouseEvent(int type, int x, int y)
	{
		if (rowH <= 0) return Super.MouseEvent(type, x, y);
		int i = int(floor((y - rowY0 + rowH * 0.1) / rowH));
		if (x < rowX0 || x > rowX0 + rowW || i < 0 || i >= mDesc.mItems.Size() || !mDesc.mItems[i].Selectable()) return true;
		mDesc.mSelectedItem = i;
		if (type == MOUSE_Release) mDesc.mItems[i].Activate();
		return true;
	}

	override bool OnUIEvent(UIEvent ev)
	{
		int k = VrkMenuArt.Wasd(ev);
		if (k >= 0) return MenuEvent(k, false);
		return Super.OnUIEvent(ev);
	}
}

class VrkPhraseMenu : OptionMenu
{
	String phrase, feedback;

	override bool TranslateKeyboardEvents() { return false; }

	void SubmitPhrase()
	{
		String code = phrase;
		code.Replace(" ", "");
		code.Replace("'", "");
		code.Replace(".", "");
		if (code ~== "vrangod")
		{
			CVar.FindCVar("vrk_awards_blocked").SetInt(1);
            let god = CVar.FindCVar("vrk_c_god");
			bool enable = !god.GetBool();
			god.SetBool(enable);
			feedback = enable ? "God mode on." : "God mode off.";
		}
		else if (code ~== "vranworld" || code ~== "mindbeams")
		{
			CVar.FindCVar("vrk_awards_blocked").SetInt(1);
            CVar.FindCVar("vrk_reached").SetString(VrkChaptersMenu.ALL_MAPS);
			feedback = "Every level is open in Chapters.";
		}
		else
		{
			feedback = "Unknown phrase. Try again.";
		}
		Console.PrintfEx(PRINT_NONOTIFY, "VRKCHEATS %s", feedback);
		phrase = "";
	}

	override bool OnUIEvent(UIEvent ev)
	{
		if (ev.Type == UIEvent.Type_KeyDown || ev.Type == UIEvent.Type_KeyRepeat)
		{
			int c = ev.KeyChar;
			if (c == 27) { Close(); return true; }
			if (c == 13) { if (ev.Type == UIEvent.Type_KeyDown && phrase.Length() > 0) SubmitPhrase(); return true; }
			if (c == 8) { if (phrase.Length() > 0) phrase = phrase.Left(phrase.Length() - 1); return true; }
			if (c >= 32 && c <= 126)
			{
				if (phrase.Length() < 52) phrase = phrase .. String.Format("%c", c);
				feedback = "";
				return true;
			}
		}
		if (ev.Type == UIEvent.Type_Char) return true;
		return Super.OnUIEvent(ev);
	}

	override void Drawer()
	{
		VrkMenuArt.Curtain(0.63);
		int w = Screen.GetWidth(), h = Screen.GetHeight();
		let f = VrkHudHandler.TFont();
		double scale = max(1., h / (28. * f.GetHeight()));
		double x = w * 0.12, panelW = w * 0.76;
		double pad = w * 0.025, row = f.GetHeight() * scale;
		double y = (h - 7.2 * row) * 0.5;
		Screen.Dim(0, 0.8, int(x), int(y), int(panelW), int(7.2 * row));
		VrkHudHandler.TextC("Cheats", w * 0.5, y + row * 0.55, scale * 1.3, Font.CR_GOLD);
		VrkHudHandler.TextC("Type a cheat code and press Enter.", w * 0.5, y + row * 2.25, scale, Font.CR_WHITE);
		Screen.Dim(Color(255, 90, 73, 52), 0.8, int(x + pad), int(y + row * 3.55), int(panelW - 2 * pad), int(row * 1.65));
		String entry = phrase .. "_";
		double entryScale = min(scale, (panelW - 3 * pad) / max(1, f.StringWidth(entry)));
		Screen.DrawText(f, Font.CR_UNTRANSLATED, x + pad * 1.4, y + row * 3.87, entry, DTA_ScaleX, entryScale, DTA_ScaleY, entryScale, DTA_Color, VrkHudHandler.Col(Font.CR_WHITE));
		String note = feedback.Length() > 0 ? feedback : "Esc to return";
		VrkHudHandler.TextC(note, w * 0.5, y + row * 5.8, scale, Font.CR_GOLD);
	}
}
