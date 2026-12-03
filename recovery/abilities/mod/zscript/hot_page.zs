// dev28: the ALLIES tab of the Arsenal brochure (key I, vrk_brochure.zs): the hotline's how-to page, then one page per
// caller in the line-up: the phone card, what they do, whether they can be called now, and Vran's note in biro.
// vrk_brochure.zs calls Fill, TabLabel and Draw (four marked lines, MERGE.md).

class VrkHotPage ui
{
	static int Fill(Array<int> pages)
	{
		pages.Push(-1);
		for (int c = 0; c < VrkHotHandler.NC; c++) if (VrkHotHandler.Built(c)) pages.Push(c);
		return 0;
	}

	static void TabLabel(double x, double y, double w, double h, double a, bool on)
	{
		VrkArsenalMenu.Tex("HZTAB3", x, y + (on ? 0 : h * 0.12), w, h, a * (on ? 1 : 0.6));
		double ds = VrkHudHandler.DScale(Screen.GetHeight());
		Font f = VrkHudHandler.TFont();
		double sc2 = min(ds, h * 0.5 / max(1, f.GetHeight()));
		VrkArsenalMenu.Ink(StringTable.Localize("$HOT_TAB"), x + w / 2, y + (on ? 0 : h * 0.12) + h * 0.52 - f.GetHeight() * sc2 / 2, sc2, Font.CR_BLACK, a * (on ? 1 : 0.7), true);
	}

	static String Status(int c)
	{
		if (!VrkHotHandler.Built(c)) return "";
		let h = VrkHotHandler.Get();
		if (!VrkHotHandler.Unlocked(c)) return StringTable.Localize("$HOT_LOCK_" .. VrkHotHandler.CallerId(c));
		if (!VrkHotHandler.AllowedHere(c)) return StringTable.Localize("$HOT_ST_NOTHERE");
		if (h == null) return "";
		if (h.OnField(c)) return StringTable.Localize("$HOT_ST_ON");
		int w = h.WaitFor(c);
		if (w < 0) return StringTable.Localize("$HOT_ST_USED");
		if (w > 0) return String.Format(StringTable.Localize("$HOT_ST_WAIT"), (w + 34) / 35);
		return StringTable.Localize("$HOT_ST_READY");
	}

	static void Draw(VrkArsenalMenu m, double a, double off, double ds, int c)
	{
		if (c >= 0 && !VrkHotHandler.Built(c)) c = -1;
		double bx = m.bx, by = m.by, bw = m.bw, bh = m.bh;
		Font f = VrkHudHandler.TFont();
		double lh = f.GetHeight() * ds;
		if (c < 0)
		{
			double x = bx + bw / 2 + off, y = by + bh * 0.14;
			VrkArsenalMenu.Ink(StringTable.Localize("$HOT_HOWTO_TITLE"), x, y, ds * 1.6, Font.CR_BLACK, a, true);
			double ty = y + lh * 2.4;
			static const String keys[] = { "$HOT_HOWTO_1", "$HOT_HOWTO_2", "$HOT_HOWTO_3", "$HOT_HOWTO_4" };
			for (int i = 0; i < 4; i++) ty = VrkArsenalMenu.Para(StringTable.Localize(keys[i]), bx + bw * 0.1 + off, ty, bw * 0.8, ds * 0.8, i == 3 ? Font.CR_DARKGRAY : Font.CR_BLACK, a, true) + lh * 0.3;
			if (ty < by + bh * 0.78) VrkArsenalMenu.Ink(StringTable.Localize("$HOT_HOWTO_VRAN"), x, by + bh * 0.80, ds * 0.8, Font.CR_BLUE, a, true);
			return;
		}
		// the phone card on the left
		double ch = bh * 0.56;
		double cw = ch * 286.0 / 360.0;
		double px = bx + bw * 0.08 + off, py = by + bh * 0.13;
		bool ok = VrkHotHandler.Unlocked(c);
		VrkHotHandler.DrawCallCard(c, px + cw, py, ch, a * (ok ? 1 : 0.5), false);
		// the words on the right
		double tx = bx + bw * 0.5 + off, tw = bw * 0.42, y = by + bh * 0.13;
		String id = VrkHotHandler.CallerId(c);
		y = VrkArsenalMenu.Para(StringTable.Localize("$HOT_NAME_" .. id), tx, y, tw, ds * 1.6, Font.CR_BLACK, a);
		y = VrkArsenalMenu.Para(StringTable.Localize("$HOT_ROLE_" .. id), tx, y + lh * 0.1, tw, ds * 0.85, Font.CR_DARKGRAY, a);
		y = VrkArsenalMenu.Para(Status(c), tx, y + lh * 0.25, tw, ds * 0.85, Font.CR_DARKRED, a);
		y = VrkArsenalMenu.Para(StringTable.Localize("$HOT_PAGE_" .. id), tx, y + lh * 0.35, tw, ds * 0.75, Font.CR_BLACK, a);
		VrkArsenalMenu.Para(StringTable.Localize("$HOT_NOTE_" .. id), bx + bw * 0.06 + off, py + ch + lh * 0.3, bw * 0.4, ds * 0.8, Font.CR_BLUE, a, true);
	}
}
