// HUD (dev19, 2 December 2026; DESIGN_HUD.md sections 00, 0 and 1): one arsenal, the weapon ring, the new bar.
//
// THE LIST. Everything he owns (fists, blades, guns, spells) is one list in the order he got it (VrkHudState.order,
// class names). At most nine: a tenth opens the ring with "Leave one behind". Fists (and the Spark Fist) never drop.
// Throwables are the cinema's and never join the list. In Now Showing (MAP01) none of this runs: the old bar and keys.
//
// KEYS (VrkHudHandler.InputProcess, by key and by binding, so the player's own bindings work too):
//   mouse wheel (weapnext/weapprev)  step through the list; a small ring shows and fades a second later
//   1..9 (slot N)                    the socket with that number (list order; 1 at the top of the ring)
//   Q tapped (under 0.25 s)          back to the thing used last
//   Q held                           the full ring, the world slowed; point with the mouse and let go of Q
//   I                                the Arsenal brochure (zscript/vrk_brochure.zs)
// RANKS for everything: spells keep VrkSpellBook's; every other weapon counts its kills here (II at 25, III at 75):
// II fires faster (its firing frames run about a third quicker), III hits harder (x1.25) and carries 50 % more.
// SHARED BOSS BAR (any level): VrkHudHandler.BossBar(actor, "$LANGUAGE_KEY or text") shows it across the top of the
// screen; BossBar(null) hides it; it fades by itself a second after the boss dies.
// No loop here can run on: every loop is over the list (at most a few dozen) or a fixed count.

// ================================================================= the table of everything
class VrkHudArs
{
	const NARS = 17;        // weapons and spells (brochure ARSENAL)
	const NALL = 28;
    const PHONE = 27;        // + the six story items (brochure ITEMS); b10: + the postcard from Taipei (SHALOM_4)

	static clearscope String Id(int i)
	{
		static const String a[] = { "fists", "sparkfist", "knife", "cleaver", "chainsaw", "nailgun", "pistol", "shotgun",
			"rifle", "smg", "mortar", "beam", "ice", "ember", "storm", "word", "correction",
			"fob", "note", "letter", "pass", "binbag", "burrito", "postcard", "decoy", "gloves", "backstage", "jakephone" };
		return a[clamp(i, 0, NALL - 1)];
	}
	static clearscope String Cls(int i)
	{
		static const String a[] = { "VrkFist", "VrkSparkFist", "VrkKnife", "VrkCleaver", "VrkChainsaw", "VrkNailGun",
			"VrkPistol", "VrkShotgun", "VrkRifle", "VrkSMG", "VrkMortar", "VrkSpellBeam", "VrkSpellIce", "VrkSpellEmber",
			"VrkSpellStorm", "VrkSpellWord", "VrkSpellCorrection", "VrkCarFob", "VrkNoteBag", "", "VrkOAPass", "", "", "VrkPostcard", "VrkPocketDecoy", "PowerVrkInsulated", "VrkBackstagePass", "VrkJakePhone" };
		return a[clamp(i, 0, NALL - 1)];
	}
	// VrkSpells index for a spell entry, else -1
	static clearscope int SpellIdx(int i)
	{
		if (i == 1) return 0;
		if (i >= 11 && i <= 16) return i - 10;
		return -1;
	}
	static clearscope bool IsHands(int i) { return i == 0 || i == 1; }
	// the order the story gives them (KitFor), so things given in the same moment line up as in the story
	static clearscope int StoryRank(int i)
	{
		static const int r[] = { 0, 1, 8, 9, 6, 3, 4, 10, 5, 14, 16, 2, 7, 11, 12, 13, 15 };
		return (i >= 0 && i < NARS) ? r[i] : 50;
	}
	static clearscope int EntryOf(Weapon w)
	{
		if (w == null) return -1;
        if (w is "VrkJakePhone") return PHONE;
		if (w.GetClass() == "VrkFist") return 0;
		if (w is "VrkSparkFist") return 1;
		for (int i = 2; i < NARS; i++) if (w.GetClassName() == Cls(i)) return i;
		return -1;
	}
	static clearscope int EntryOfName(String cls)
	{
        if (cls == "VrkJakePhone") return PHONE;
		for (int i = 0; i < NARS; i++) if (Cls(i) == cls) return i;
		if (cls == "VrkSpellSpark") return 1;
		return -1;
	}
	static clearscope bool WeaponEntry(int i) { return (i >= 0 && i < NARS) || i == PHONE; }
	static clearscope String Icon(int i) { if (i == PHONE) return "HZJPH"; return String.Format("HZI%02d", i); }
	static clearscope String Plate(int i) { if (i == PHONE) return "HZJPP"; if (i==24) return "UTDCRD"; if (i==25) return "UTINSG"; if (i==26) return "UTBKPS"; return String.Format("HZP%02d", i); }
	static clearscope String Text(int i, String part) { return StringTable.Localize("$HUD_A_" .. Id(i).MakeUpper() .. part); }
	static clearscope String Name(int i) { return Text(i, ""); }
	static clearscope String Roman(int r) { return r >= 3 ? "III" : (r == 2 ? "II" : "I"); }
	static clearscope int RankFor(int k) { return k >= 75 ? 3 : (k >= 25 ? 2 : 1); }
}

// ================================================================= what he carries, his ranks, the tutorial
class VrkHudState : Inventory
{
	Array<String> order;     // class names of the weapons and spells he has, in the order he got them
	String cur, last;        // the one in hand and the one before it (Q tapped)
	int kills[17];
	int rankShown[17];
	int forgot;              // bits by entry: spells he dropped (learned again free in the Basement, rank kept)
	int lent;                // bits by entry: spells handed back for one fight (do not count to nine; gone next level)
	int seen;                // bits by entry: everything he has ever had (the brochure's "found")
	int tut;                 // the tutorial: 0 not yet, 1..3 the step, 9 done
	int tutTics;

	Default
	{
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		+INVENTORY.UNCLEARABLE
	}

	// rank III: everything but spells hits a quarter harder
	override void ModifyDamage(int damage, Name damageType, out int newdamage, bool passive, Actor inflictor, Actor source, int flags)
	{
		if (passive || Owner == null || Owner.player == null || damage <= 0) return;
		let w = Owner.player.ReadyWeapon;
		int e = VrkHudArs.EntryOf(w);
		if (e < 0 || e >= VrkHudArs.NARS || VrkHudArs.SpellIdx(e) >= 0 || VrkDPHandler.SpellForType(damageType) >= 0) return;
		if (VrkHudArs.RankFor(kills[e]) >= 3) newdamage = int(newdamage * 1.25 + 0.5);
	}

	clearscope int Count() const
	{
		int n = 0;
		for (int i = 0; i < order.Size(); i++)
		{
			int e = VrkHudArs.EntryOfName(order[i]);
			if (e >= 0 && (lent & (1 << e))) continue;
			n++;
		}
		return n;
	}
	clearscope int IndexOf(String cls) const
	{
		for (int i = 0; i < order.Size(); i++) if (order[i] == cls) return i;
		return -1;
	}
}

// ================================================================= the handler: list, keys, ring, ranks, tutorial
class VrkHudHandler : EventHandler
{
	const MAXN = 9;
	// play
	String overCls;          // a tenth thing he just got: the ring asks which to leave behind
	int overTics;
	bool slowWanted, frozeIt, frozePlayer;
	int myTic;
	Inventory declined;      // the thing left on the floor: not offered again until he walks away from it
	Actor bossA;
	String bossName;
	int bossMax, bossGone;
	double bossFrac;            // dev25: >= 0 = the level gives the fill itself (BossBarFrac: a boss with health of his own, e.g. Jake); -1 = from the actor's health
	// ui
	ui int mode;             // 0 none, 1 small (wheel or number), 2 held (Q), 3 leave one behind
	ui int target;           // the socket the ring turns to
	ui double disp;          // the ring's turn now (in sockets, eased towards target)
	ui double stripDisp;     // the bar's strip, the same
	ui int lastMs, openMs, shownMs, closeMs, qAt;
	ui bool qDown, closing, lastWasFull;
	ui double px, py;        // the pointer (mouse movement while the ring is held)
	ui int tutShownStep;
    ui bool arsenalTipSent;

	override void OnRegister() { SetOrder(1000); }      // drawn after every other handler, so the ring is on top

	static clearscope VrkHudHandler Get() { return VrkHudHandler(EventHandler.Find("VrkHudHandler")); }
	static clearscope VrkHudState St(Actor p) { return p != null ? VrkHudState(p.FindInventory("VrkHudState")) : null; }
	static clearscope bool Cinema() { return level.MapName ~== "MAP01"; }
	static clearscope int CV(String n) { let c = CVar.FindCVar(n); return c != null ? c.GetInt() : 0; }

	// ---- the rank of anything (spells from the spell book)
	static clearscope int RankOf(Actor p, int e)
	{
		int si = VrkHudArs.SpellIdx(e);
		if (si >= 0) return VrkSpells.RankI(p, si);
		let st = St(p);
		return (st != null && e >= 0 && e < VrkHudArs.NARS) ? VrkHudArs.RankFor(st.kills[e]) : 1;
	}
	static clearscope int KillsOf(Actor p, int e)
	{
		int si = VrkHudArs.SpellIdx(e);
		if (si >= 0) { let b = VrkSpells.Book(p); return b != null ? b.kills[si] : 0; }
		let st = St(p);
		return (st != null && e >= 0 && e < VrkHudArs.NARS) ? st.kills[e] : 0;
	}
	// can he use it right now (rounds, Focus)?
	static clearscope bool Usable(Actor p, Weapon w)
	{
		if (w == null) return false;
		let sp = VrkSpell(w);
		if (sp != null)
		{
			int i = sp.SpellIndex();
			if (i == 6) return VrkSpells.CorrectionCount(p) > 0 || (VrkP6Handler.Find() == null && VrkDPHandler.FreeFocus());
			return VrkSpells.Focus(p) >= VrkSpells.CostOf(p, i) || VrkDPHandler.FreeFocus();
		}
		if (w.Ammo1 == null || w.bAmmo_Optional) return true;
		return w.Ammo1.Amount >= max(1, w.AmmoUse1);
	}
	// rounds or Focus cost, as shown on the strip and the ring
	static clearscope String Rounds(Actor p, Weapon w)
	{
		if (w == null) return "";
        if (w is "VrkJakePhone") { let call = VrkJakeCallState(p.FindInventory("VrkJakeCallState")); return call != null && call.used ? "USED" : "1 CALL"; }
		let sp = VrkSpell(w);
		if (sp != null)
		{
			int i = sp.SpellIndex();
			if (i == 6) return String.Format("x%d", VrkSpells.CorrectionCount(p));
			return String.Format(StringTable.Localize("$HUD_FOCUSCOST"), VrkSpells.CostOf(p, i));
		}
		if (w.Ammo1 == null) return "";
		return w.Ammo1.Amount .. "/" .. w.Ammo1.MaxAmount;
	}

	// ================================================================= play: keep the list
	static VrkHudState Make(Actor p)
	{
		let st = St(p);
		if (st == null && p != null) { p.GiveInventory("VrkHudState", 1); st = St(p); }
		return st;
	}

	static bool Listable(Weapon w)
	{
		return w != null && !(w is "VrkThrowWeapon") && w.GetClass() != "VrkSpell" && !w.bPowered_Up;
	}

	void UpdateList(PlayerPawn p, VrkHudState st)
	{
		// gone: out of the list (the Spark Fist takes the plain fists' place, even while the old fists are still in hand)
		bool spark = p.FindInventory("VrkSparkFist", true) != null;
		for (int i = st.order.Size() - 1; i >= 0; i--)
		{
			Class<Inventory> c = (Class<Inventory>)(st.order[i]);
			if (c != null && p.FindInventory(c) != null && !(spark && st.order[i] == "VrkFist")) continue;
			if (st.order[i] == "VrkFist")
			{
				let sf = p.FindInventory("VrkSparkFist", true);
				if (sf != null && st.IndexOf(sf.GetClassName()) < 0) { st.order[i] = sf.GetClassName(); continue; }
			}
			st.order.Delete(i);
		}
		// new: added in story order
		Array<Weapon> fresh;
		for (let it = p.Inv; it != null; it = it.Inv)
		{
			let w = Weapon(it);
			if (!Listable(w) || st.IndexOf(w.GetClassName()) >= 0 || (spark && w.GetClass() == "VrkFist")) continue;
			fresh.Push(w);
		}
		for (int k = 0; k < fresh.Size(); k++)
		{
			int best = k;
			for (int j = k + 1; j < fresh.Size(); j++)
				if (VrkHudArs.StoryRank(VrkHudArs.EntryOf(fresh[j])) < VrkHudArs.StoryRank(VrkHudArs.EntryOf(fresh[best]))) best = j;
			if (best != k) { let t = fresh[k]; fresh[k] = fresh[best]; fresh[best] = t; }
			st.order.Push(fresh[k].GetClassName());
			int e = VrkHudArs.EntryOf(fresh[k]);
			if (e >= 0) { st.seen |= 1 << e; st.forgot &= ~(1 << e); }
			Console.PrintfEx(PRINT_NONOTIFY, "VRKHUD list + %s (%d things)", fresh[k].GetClassName(), st.order.Size());
		}
	}

	override void WorldLoaded(WorldEvent e)
	{
		myTic = 0;
		overCls = "";
		bossA = null;
		let p = players[0].mo;
		if (p == null) return;
		let st = St(p);
		if (st != null && st.lent && !e.IsSaveGame)              // b11 (CODE_REVIEW S3): kept on a save load, and can be taught again
		{
			// spells handed back for a fight go again with the level
			for (int i = 0; i < VrkHudArs.NARS; i++) if (st.lent & (1 << i)) Forget(p, st, i, true);
			st.lent = 0;
		}
	}

	override void WorldUnloaded(WorldEvent e) { Freeze(false, false); }

	override void WorldTick()
	{
		myTic++;
		let p = players[0].mo;
		if (p == null || p.player == null) return;
		let st = Make(p);
		if (st == null) return;
		if (myTic == 3) TestKit(p, st);
		UpdateList(p, st);
		Souvenirs(p, st);
		BossTick();
		if (Cinema()) { Freeze(false, false); return; }
		TrackHand(p, st);
		RankTick(p, st);
		OverTick(p, st);
		Basement(p, st);
		TutorialTick(p, st);
		bool slow = slowWanted || overCls.Length() > 0;
		// b10 (coordinator, 19:12): the tutorial never holds the world for long: frozen only for the first 10 s of its
		// first step; after that the world runs and the prompts stay on screen until done
		bool halt = st.tut == 1 && st.tutTics < 35 * 10;
		Freeze(halt || (slow && myTic % 5 != 0), halt || slow);
	}

	// the world slowed or stopped behind the ring and the tutorial; the player held still. Undone only if we did it.
	void Freeze(bool world, bool player)
	{
		if (world != frozeIt) { level.setFrozen(world); frozeIt = world; }
		let pl = players[0].mo != null ? players[0].mo.player : null;
		if (pl != null && player != frozePlayer)
		{
			if (player) pl.cheats |= CF_FROZEN; else pl.cheats &= ~CF_FROZEN;
			frozePlayer = player;
		}
	}

	void TrackHand(PlayerPawn p, VrkHudState st)
	{
		let w = p.player.ReadyWeapon;
		// throwables are the cinema's: never in hand outside it
		if (w != null && w is "VrkThrowWeapon" && st.order.Size() > 0 && (p.player.PendingWeapon == WP_NOCHANGE || p.player.PendingWeapon == null))
			SelectCls(p, st.order[0]);
		if (w == null || !Listable(w)) return;
		String c = w.GetClassName();
		if (c != st.cur)
		{
			if (st.cur.Length() > 0) st.last = st.cur;
			st.cur = c;
		}
	}

	static void SelectCls(PlayerPawn p, String cls)
	{
		Class<Inventory> c = (Class<Inventory>)(cls);
		if (c == null) return;
		let w = Weapon(p.FindInventory(c));
		if (w == null || p.player == null) return;
		if (p.player.ReadyWeapon == w) { p.player.PendingWeapon = WP_NOCHANGE; return; }
		p.player.PendingWeapon = w;
		let sp = VrkSpell(w);
		let b = VrkSpells.Book(p);
		if (sp != null && b != null) b.lastSpell = sp.SpellIndex();
	}

	// ---- ranks for the weapons that are not spells
	void RankTick(PlayerPawn p, VrkHudState st)
	{
		let w = p.player.ReadyWeapon;
		int e = VrkHudArs.EntryOf(w);
		if (e >= 0 && e < VrkHudArs.NARS && VrkHudArs.SpellIdx(e) < 0 && VrkHudArs.RankFor(st.kills[e]) >= 2 && myTic % 3 == 0)
		{
			let psp = p.player.FindPSprite(PSP_WEAPON);
			State rdy = w.FindState("Ready");
			if (psp != null && psp.CurState != null && psp.Tics > 1 && rdy != null && !Actor.InStateSequence(psp.CurState, rdy)) psp.Tics--;
		}
		if (myTic % 35 == 0)
		{
			for (int i = 0; i < st.order.Size(); i++)
			{
				Class<Inventory> c = (Class<Inventory>)(st.order[i]);
				let g = Weapon(c != null ? p.FindInventory(c) : null);
				int ge = VrkHudArs.EntryOf(g);
				if (g == null || g.Ammo1 == null || ge < 0 || ge >= VrkHudArs.NARS || VrkHudArs.SpellIdx(ge) >= 0 || VrkHudArs.RankFor(st.kills[ge]) < 3) continue;
				int want = g.Ammo1.Default.MaxAmount * 3 / 2;
				if (g.Ammo1.MaxAmount < want) g.Ammo1.MaxAmount = want;
			}
		}
	}

	override void WorldThingDied(WorldEvent ev)
	{
		Actor v = ev.Thing;
		let p = players[0].mo;
		if (v == null || !v.bIsMonster || p == null || p.player == null || Cinema()) return;
		let ls = VrkDPStatus(v.FindInventory("VrkDPStatus"));
		Actor k = (ls != null && ls.lastSrc != null) ? ls.lastSrc : VrkDPHandler.Killer(ev.Inflictor);
		if (k != p) return;
		Name t = v.DamageTypeReceived;
		if (VrkDPHandler.SpellForType(t) >= 0) return;                     // a spell: the spell book counts it
		let w = p.player.ReadyWeapon;
		if (w is "VrkSparkFist" && t == 'Melee') return;                    // the Spark Fist is a spell's rank
		int e = VrkHudArs.EntryOf(w);
		if (t == 'Fireworks') e = 10;
		if (e < 0 || e >= VrkHudArs.NARS || VrkHudArs.SpellIdx(e) >= 0) return;
		let st = St(p);
		if (st == null) return;
		int before = VrkHudArs.RankFor(st.kills[e]);
		st.kills[e]++;
		int after = VrkHudArs.RankFor(st.kills[e]);
		if (after > before && after > st.rankShown[e])
		{
			st.rankShown[e] = after;
			let dh = VrkDPHandler.Get();
			if (dh != null) dh.Announce(VrkHudArs.Name(e) .. " " .. VrkHudArs.Roman(after), 105, true);
			Console.PrintfEx(PRINT_NONOTIFY, "VRKHUD rank %s %d (kills %d)", VrkHudArs.Id(e), after, st.kills[e]);
		}
	}

	// ---- at most nine
	void OverTick(PlayerPawn p, VrkHudState st)
	{
		if (declined != null && (declined.Owner != null || p.Distance3D(declined) > 140)) declined = null;
		if (overCls.Length() > 0)
		{
			overTics++;
			if (st.IndexOf(overCls) < 0) { overCls = ""; slowWanted = false; }
			return;
		}
		if (myTic < 8 || st.Count() <= MAXN || level.MapName ~== "DPARENA") return;
		// the newest is the tenth: which one stays behind?
		for (int i = st.order.Size() - 1; i >= 0; i--)
		{
			int e = VrkHudArs.EntryOfName(st.order[i]);
			if (e >= 0 && (st.lent & (1 << e))) continue;
			overCls = st.order[i];
			break;
		}
		overTics = 0;
		Console.PrintfEx(PRINT_NONOTIFY, "VRKHUD a tenth: %s (leave one behind)", overCls);
	}

	// drop: a gun or blade lands in front of him (picked up again later with its rank); a spell is forgotten
	void DropCls(PlayerPawn p, VrkHudState st, String cls, bool fromOver)
	{
		Class<Inventory> c = (Class<Inventory>)(cls);
		let w = Weapon(c != null ? p.FindInventory(c) : null);
		if (w == null) return;
		int e = VrkHudArs.EntryOf(w);
		if (e == VrkHudArs.PHONE || (e >= 0 && VrkHudArs.IsHands(e))) return;                       // fists never drop
		if (VrkHudArs.SpellIdx(e) >= 0) { Forget(p, st, e, true); return; }
		if (p.player.ReadyWeapon == w && st.order.Size() > 1) SelectCls(p, st.order[0] == cls ? st.order[1] : st.order[0]);
		w.bUndroppable = false;
		w.bUntossable = false;
		let dropped = p.DropInventory(w);
		w.bUndroppable = true;
		w.bUntossable = true;
		if (dropped != null)
		{
			dropped.bDropped = false;                                      // not swept up as loose ammunition (b9)
			if (fromOver && cls == overCls) declined = dropped;
		}
		Console.PrintfEx(PRINT_NONOTIFY, "VRKHUD dropped %s", cls);
	}

	void Forget(PlayerPawn p, VrkHudState st, int e, bool remember)
	{
		int si = VrkHudArs.SpellIdx(e);
		let b = VrkSpells.Book(p);
		if (b != null && si >= 0) b.learned[si] = 0;
		Class<Inventory> c = (Class<Inventory>)(VrkHudArs.Cls(e));
		let w = c != null ? p.FindInventory(c) : null;
		if (w != null)
		{
			if (p.player != null && p.player.ReadyWeapon == w && st.order.Size() > 0) SelectCls(p, st.order[0]);
			p.RemoveInventory(w);
			w.Destroy();
		}
		if (remember) st.forgot |= 1 << e;
		Console.PrintfEx(PRINT_NONOTIFY, "VRKHUD forgot %s", VrkHudArs.Id(e));
	}

	// the Basement: forgotten spells come back for nothing (rank kept), while there is room; a fight that needs a
	// forgotten spell gets it back for that fight with a line from Jake
	void Basement(PlayerPawn p, VrkHudState st)
	{
		if (!st.forgot) return;
		if (level.MapName ~== "MAP12" && myTic == 175)
		{
			for (int e = 11; e <= 16; e++)
			{
				if (!(st.forgot & (1 << e)) || st.Count() >= MAXN) continue;
				VrkSpells.Grant(p, VrkSpells.Id(VrkHudArs.SpellIdx(e)));
				st.forgot &= ~(1 << e);
				let dh = VrkDPHandler.Get();
				if (dh != null) dh.Announce(String.Format(StringTable.Localize("$HUD_RELEARNED"), VrkHudArs.Name(e)), 140, false);
			}
		}
		// the finale's Correction: its charges are handed out for the fight
		if ((st.forgot & (1 << 16)) && p.CountInv("VrkCorrectionCharge") > 0) Lend(p, st, 16);
	}

	void Lend(PlayerPawn p, VrkHudState st, int e)
	{
		VrkSpells.Grant(p, VrkSpells.Id(VrkHudArs.SpellIdx(e)));
		st.forgot &= ~(1 << e);
		st.lent |= 1 << e;
		let dh = VrkDPHandler.Get();
		if (dh != null) dh.Announce(StringTable.Localize("$HUD_JAKE_LEND"), 175, false);
		let vh = VrkHandler.Get();
		if (vh != null) vh.VoiceLine("HUD_JAKE_LEND", "JAKE");          // his recorded clip (voice\out\lines\HUD_JAKE_LEND.ogg)
		Console.PrintfEx(PRINT_NONOTIFY, "VRKHUD lent %s for this fight", VrkHudArs.Id(e));
	}
	// for levels: hand a forgotten spell back for this fight (true if it was forgotten)
	static bool NeedSpell(Actor p, String id)
	{
		let h = Get();
		let st = St(p);
		let pp = PlayerPawn(p);
		int e = VrkHudArs.EntryOfName(VrkSpells.ClassOf(VrkSpells.IndexOf(id)));
		if (h == null || st == null || pp == null || e < 0 || !(st.forgot & (1 << e))) return false;
		h.Lend(pp, st, e);
		return true;
	}

	// a picked-up thing he has just left on the floor is not offered again until he walks away (vrk_arsenal.zs asks)
	static bool Refuse(Inventory item, Actor toucher)
	{
		let h = Get();
		return h != null && item != null && h.declined == item && toucher != null && toucher.player != null;
	}

	// ---- the brochure's souvenirs: story things count as found once carried (or once the story is past them)
	void Souvenirs(PlayerPawn p, VrkHudState st)
	{
		if (myTic % 17) return;
		for (int i = VrkHudArs.NARS; i < VrkHudArs.NALL; i++)
		{
			String c = VrkHudArs.Cls(i);
			Class<Inventory> ci = (Class<Inventory>)(c);
			if (c.Length() > 0 && ci != null && p.FindInventory(ci) != null) st.seen |= 1 << i;
		}
		int s = VrkDPHandler.StoryStep(level.MapName);
		if (s > 1) st.seen |= (1 << 17) | (1 << 18);         // the fob and the note: The Blue Light
		if (s > 2) st.seen |= 1 << 20;                        // the pass: On Air
		if (s > 3) st.seen |= 1 << 19;                        // the Letter, stamped: the Passport Office
		if (s > 5) st.seen |= 1 << 21;                        // the bin bag: after The Gathering
		if (s > 2) st.seen |= 1 << 23;                        // b10: the postcard from Taipei, kept from his Blue Light bedroom (dev21 gives VrkPostcard)
		st.seen |= (1 << 22) | 1;                             // half a burrito, and his fists
	}

	// ---- the Chapters kit: never more than nine; the nine the story wants most at that point (vrk_dp.zs KitFor)
	static void TrimKit(PlayerPawn p, int s, bool keepMortar = false)   // dev25: keepMortar (the finale's GiveKit): the mortar stays, the SMG goes
	{
		static const int want[] = {
			0x1F8, 0x1FB, 0x1FB, 0x1FB, 0x1FB, 0x1FB,            // steps 0-5: KitFor gives no more than nine
			(1 << 1) | (1 << 11) | (1 << 12) | (1 << 7) | (1 << 6) | (1 << 4) | (1 << 8) | (1 << 3) | (1 << 5),
			(1 << 1) | (1 << 11) | (1 << 12) | (1 << 13) | (1 << 7) | (1 << 6) | (1 << 4) | (1 << 8) | (1 << 3),
			(1 << 1) | (1 << 11) | (1 << 12) | (1 << 13) | (1 << 14) | (1 << 7) | (1 << 6) | (1 << 4) | (1 << 8),
			(1 << 1) | (1 << 11) | (1 << 12) | (1 << 13) | (1 << 14) | (1 << 15) | (1 << 7) | (1 << 6) | (1 << 4),
			(1 << 1) | (1 << 11) | (1 << 12) | (1 << 13) | (1 << 14) | (1 << 15) | (1 << 16) | (1 << 7) | (1 << 9),
			(1 << 1) | (1 << 11) | (1 << 12) | (1 << 13) | (1 << 14) | (1 << 15) | (1 << 16) | (1 << 7) | (1 << 9) };
		if (s < 6) return;
		int m = want[min(s, 11)];
		if (keepMortar) m = (m & ~(1 << 9)) | (1 << 10);
		if (level.MapName ~== "MAP11") m &= ~(1 << 3);   // dev25 (dev20's finding): the Duel hands him Jake's staff, so a Chapters start leaves room for it (the cleaver stays home); no "Leave one behind" at once
		int n = 0;
		for (int e = 2; e < VrkHudArs.NARS; e++)
		{
			Class<Inventory> c = (Class<Inventory>)(VrkHudArs.Cls(e));
			let it = c != null ? p.FindInventory(c) : null;
			if (it == null || (m & (1 << e))) continue;
			int si = VrkHudArs.SpellIdx(e);
			let b = VrkSpells.Book(p);
			if (si >= 0 && b != null) b.learned[si] = 0;
			p.RemoveInventory(it);
			it.Destroy();
			n++;
		}
		Console.PrintfEx(PRINT_NONOTIFY, "VRKHUD kit for story step %d kept to nine (%d left out)", s, n);
	}

	// hud_give N (test): exactly the first N things in story order (N up to 10: the tenth asks to leave one behind)
	void TestKit(PlayerPawn p, VrkHudState st)
	{
		int n = CV("hud_give");
		if (n <= 0) return;
		static const int byStory[] = { 0, 1, 11, 5, 6, 8, 4, 12, 2, 3, 7, 13, 14, 15, 9, 16, 10 };
		for (int e = 2; e < VrkHudArs.NARS; e++)
		{
			Class<Inventory> c = (Class<Inventory>)(VrkHudArs.Cls(e));
			let it = c != null ? p.FindInventory(c) : null;
			if (it != null) { int si = VrkHudArs.SpellIdx(e); let b = VrkSpells.Book(p); if (si >= 0 && b != null) b.learned[si] = 0; p.RemoveInventory(it); it.Destroy(); }
		}
		int got = 1;                                                   // the fists (or the Spark Fist) are always there
		for (int k = 1; k < 17 && got < n; k++)
		{
			int e = byStory[k];
			int si = VrkHudArs.SpellIdx(e);
			if (e == 1) { VrkSpells.Grant(p, "spark"); continue; }
			if (si >= 0) VrkSpells.Grant(p, VrkSpells.Id(si));
			else { VrkDPHandler.Give(p, VrkHudArs.Cls(e), "", 0); }
			got++;
		}
		static const String am[] = { "VrkNails", "VrkBullets", "VrkShells", "VrkFireworks", "VrkFuel" };
		for (int i = 0; i < 5; i++) VrkDPHandler.Give(p, "", am[i], 60);
		if (CV("hud_rank") > 0) for (int e = 0; e < VrkHudArs.NARS; e++) st.kills[e] = CV("hud_rank") >= 3 ? 75 : (CV("hud_rank") == 2 ? 25 : 24);
		Console.PrintfEx(PRINT_NONOTIFY, "VRKHUD test kit: %d things", n);
	}

	// ---- the tutorial: the first time he owns two things
	void TutorialTick(PlayerPawn p, VrkHudState st)
	{
		if (st.tut == 9) return;
		if (st.tut == 0)
		{
			if (TutSaved()) { st.tut = 9; return; }
			let vh = VrkHandler.Get();
			let dh = VrkDPHandler.Get();
			if (dh != null && (dh.drill != null || dh.annTics > 0)) return;      // not over Jake's drill or an announcement
			if (st.Count() < 2 || myTic < 70 || level.MapName ~== "DPARENA" || p.health <= 0 || overCls.Length() > 0 || (vh != null && vh.SceneOpen())) return;
			st.tut = 1;
			st.tutTics = 0;
			Console.PrintfEx(PRINT_NONOTIFY, "VRKHUD tutorial begins (%d things)", st.Count());
			return;
		}
		st.tutTics++;
		if (st.tut == 3 && st.tutTics > 35 * 7) TutDone(st);
	}

	static bool TutSaved()
	{
		if (CV("vrk_hudtut") > 0) return true;
		let dc = CVar.FindCVar("vrk_done");
		return dc != null && dc.GetString().IndexOf("HUDTUT") >= 0;
	}

	void TutDone(VrkHudState st)
	{
		st.tut = 9;
		let c = CVar.FindCVar("vrk_hudtut");
		if (c != null) c.SetInt(1);
		// kept with the Chapters progress: script.js hands back only vrk_done and vrk_reached, so the mark rides in
		// vrk_done as the word HUDTUT (every reader of vrk_done looks for map names with IndexOf, so it is harmless)
		let dc = CVar.FindCVar("vrk_done");
		if (dc != null && dc.GetString().IndexOf("HUDTUT") < 0)
		{
			dc.SetString(dc.GetString().Length() > 0 ? dc.GetString() .. ",HUDTUT" : "HUDTUT");
			Console.PrintfEx(PRINT_NONOTIFY, "VRKPERSIST vrk_done=%s", dc.GetString());
		}
		Console.PrintfEx(PRINT_NONOTIFY, "VRKHUD tutorial done");
	}

	// ---- the shared boss bar
	static void BossBar(Actor boss, String name)
	{
		let h = Get();
		if (h == null) return;
		h.bossA = boss;
		h.bossName = name;
		h.bossMax = boss != null ? max(1, boss.health) : 1;
		h.bossGone = 0;
		h.bossFrac = -1;
	}
	// dev25: a boss whose real health is his own number (Jake: never killed): the level sets the fill (0..1) and the words each tic
	static void BossBarFrac(double frac, String name)
	{
		let h = Get();
		if (h == null || h.bossA == null) return;
		h.bossFrac = clamp(frac, 0, 1);
		if (name.Length() > 0) h.bossName = name;
	}
	void BossTick()
	{
		if (bossA == null) return;
		if (bossA.health <= 0 && ++bossGone > 50) bossA = null;
	}

	// ================================================================= the keys arrive here
	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Player != 0 || !playeringame[0]) return;
		let p = players[0].mo;
		let st = St(p);
		if (p == null || st == null || Cinema()) return;
		if (e.Name == "vrkhud_sel")
		{
			int i = e.Args[0];
			if (i >= 0 && i < st.order.Size()) SelectCls(p, st.order[i]);
		}
		else if (e.Name == "vrkhud_quick")
		{
			if (st.last.Length() > 0 && st.IndexOf(st.last) >= 0) SelectCls(p, st.last);
		}
		else if (e.Name == "vrkhud_slow") slowWanted = e.Args[0] != 0;
		else if (e.Name == "vrkhud_leave")
		{
			// args: the list index to leave behind, or -1 to leave the new one on the floor
			if (overCls.Length() == 0) return;
			String drop = (e.Args[0] >= 0 && e.Args[0] < st.order.Size()) ? st.order[e.Args[0]] : overCls;
			int de = VrkHudArs.EntryOfName(drop);
			if (de >= 0 && VrkHudArs.IsHands(de)) return;
			String keep = overCls;
			DropCls(p, st, drop, true);
			overCls = "";
			slowWanted = false;
			if (drop != keep) SelectCls(p, keep);
		}
		else if (e.Name == "vrkhud_drop")              // the brochure's DROP (args: entry)
		{
			int de = e.Args[0];
			if (de >= 0 && de < VrkHudArs.NARS && !VrkHudArs.IsHands(de)) DropCls(p, st, VrkHudArs.Cls(de), false);
		}
		else if (e.Name == "vrkhud_equip")             // the brochure's EQUIP (args: entry)
		{
			int de = e.Args[0];
			if (de == 1) { let sf = p.FindInventory("VrkSparkFist", true); if (sf != null) SelectCls(p, sf.GetClassName()); }
			else if (VrkHudArs.WeaponEntry(de)) SelectCls(p, VrkHudArs.Cls(de));
		}
		else if (e.Name == "vrkhud_tut")
		{
			// args: what he just did (1 the held ring let go, 2 Q tapped, 3 wheel or number)
			if (st.tut >= 1 && st.tut <= 3 && e.Args[0] == st.tut)
			{
				Console.PrintfEx(PRINT_NONOTIFY, "VRKHUD tutorial step %d done", st.tut);
				if (st.tut == 3) TutDone(st); else { st.tut++; st.tutTics = 0; }
			}
		}
	}

	// ================================================================= ui: keys
	ui VrkHudState UiSt() { return St(players[consoleplayer].mo); }

	ui int HandIndex(VrkHudState st)
	{
		let pl = players[consoleplayer];
		Weapon w = (pl.PendingWeapon != null && pl.PendingWeapon != WP_NOCHANGE) ? pl.PendingWeapon : pl.ReadyWeapon;
		int i = w != null ? st.IndexOf(w.GetClassName()) : -1;
		return max(i, 0);
	}

	override bool InputProcess(InputEvent e)
	{
        let phoneMenu = VrkJakePhoneSystem(EventHandler.Find("VrkJakePhoneSystem"));
        if (phoneMenu != null && phoneMenu.choosing) return false;
        // I also opens the brochure in the cinema when no scene is running.
        if (Cinema() && players[consoleplayer].mo != null && gamestate == GS_LEVEL && e.Type == InputEvent.Type_KeyDown
            && (e.KeyScan == 0x17 || Bindings.GetBinding(e.KeyScan) ~== "vrk_arsenal"))
        {
            let openingScene = VrkHandler.Get();
            if (openingScene == null || !openingScene.SceneOpen()) Menu.SetMenu('VrkArsenalMenu');
            return true;
        }
		if (Cinema() || players[consoleplayer].mo == null || gamestate != GS_LEVEL) return false;
		let p6 = VrkP6Handler(EventHandler.Find("VrkP6Handler"));
		if (p6 != null && p6.scr != 0 && mode == 0) return false;       // the finale's Take it / Leave it uses 1, 2 and clicks
		let st = UiSt();
		if (st == null) return false;
		bool down = e.Type == InputEvent.Type_KeyDown, up = e.Type == InputEvent.Type_KeyUp;
		int k = e.KeyScan;
		String bind = (down || up) ? Bindings.GetBinding(k) : "";
		let vh = VrkHandler.Get();
		bool scene = vh != null && vh.SceneOpen();
		int n = st.order.Size();

		// the pointer, while the ring is held or asks which to leave
		if (e.Type == InputEvent.Type_Mouse && (mode == 2 || mode == 3))
		{
			px += e.MouseX;
			py += e.MouseY;
			double l = sqrt(px * px + py * py);
			if (l > 400) { px *= 400 / l; py *= 400 / l; }
			return true;
		}
		// leave one behind: click or a number chooses, right click or Escape leaves the new one
		if (mode == 3 && down)
		{
			int sl = (k >= 0x02 && k <= 0x0a) ? k - 1 : -1;
			if (k == InputEvent.Key_Mouse1 || k == 0x12 || k == 0x1c || sl > 0)
			{
				int h = sl > 0 ? sl - 1 : Hover(st);
				int he = (h >= 0 && h < n) ? VrkHudArs.EntryOfName(st.order[h]) : -1;
				if (h >= 0 && h < n && !(he >= 0 && VrkHudArs.IsHands(he))) { SendNetworkEvent("vrkhud_leave", h); CloseRing(); }
				return true;
			}
			if (k == InputEvent.Key_Mouse2 || k == InputEvent.Key_Escape) { SendNetworkEvent("vrkhud_leave", -1); CloseRing(); return true; }
		}
		// I: the brochure
		if (down && (k == 0x17 || bind ~== "vrk_arsenal"))
		{
			if (!scene && mode != 3) Menu.SetMenu('VrkArsenalMenu');
			return true;
		}
		// Q: held = the ring, tapped = back to the last one
		if ((down || up) && (k == 0x10 || bind ~== "dp_spellnext"))
		{
			if (down && !qDown) { qDown = true; qAt = MSTime(); }
			else if (up && qDown)
			{
				qDown = false;
				if (mode == 2) ReleaseRing(st);
				else if (mode != 3 && !scene && int(MSTime()) - qAt < 250)
				{
					SendNetworkEvent("vrkhud_quick");
					SendNetworkEvent("vrkhud_tut", 2);
					int li = st.IndexOf(st.last);
					if (li >= 0) ShowSmall(li);
				}
			}
			return true;
		}
		// the mouse wheel steps through the list
		if (down && (k == InputEvent.Key_MWheelUp || k == InputEvent.Key_MWheelDown || bind ~== "weapnext" || bind ~== "weapprev"))
		{
			if (scene || n == 0 || mode == 3) return true;
			int dir = (k == InputEvent.Key_MWheelDown || bind ~== "weapnext") ? 1 : -1;
			int from = (mode == 1 || mode == 2) ? target : HandIndex(st);
			int to = (from + dir + n * 4) % n;
			if (mode == 2) { target = to; px = 0; py = 0; return true; }
			ShowSmall(to);
			SendNetworkEvent("vrkhud_sel", to);
			SendNetworkEvent("vrkhud_tut", 3);
			return true;
		}
		// 1..9: that socket
		int slot = -1;
		if (k >= 0x02 && k <= 0x0b) slot = (k - 1) % 10;
		else if (bind.Length() == 6 && bind.Left(5) ~== "slot ") slot = bind.Mid(5).ToInt();
		if (down && slot >= 0)
		{
			if (scene || slot == 0 || slot > n) return true;
			ShowSmall(slot - 1);
			SendNetworkEvent("vrkhud_sel", slot - 1);
			SendNetworkEvent("vrkhud_tut", 3);
			return true;
		}
		return false;
	}

	ui void ShowSmall(int to)
	{
		if (mode == 0 || closing) { disp = HandIndex(UiSt()); openMs = MSTime(); lastWasFull = false; }
		target = to;
		mode = 1;
		closing = false;
		shownMs = MSTime();
	}

	ui void ReleaseRing(VrkHudState st)
	{
		int h = Hover(st);
		if (h >= 0 && h != HandIndex(st)) SendNetworkEvent("vrkhud_sel", h);
		if (h >= 0) target = h;
		SendNetworkEvent("vrkhud_slow", 0);
		SendNetworkEvent("vrkhud_tut", 1);
		CloseRing();
	}

	ui void CloseRing()
	{
		lastWasFull = mode >= 2;
		closing = true;
		closeMs = MSTime();
		mode = 0;
	}

	// which socket the pointer is on (-1: the middle, keep what he has)
	ui int Hover(VrkHudState st)
	{
		int n = min(st.order.Size(), MAXN);
		if (n <= 0) return -1;
		if (sqrt(px * px + py * py) < 60) return mode == 3 ? -1 : HandIndex(st);
		double a = atan2(px, py);                              // 0 at the top, clockwise
		int i = int(floor(a / (360.0 / n) + 0.5));
		return (i % n + n) % n;
	}

	override void UiTick()
	{
		if (Cinema()) { mode = 0; closing = false; return; }
		let st = UiSt();
		if (st == null) return;
		int now = MSTime();
		let vh = VrkHandler.Get();
		bool scene = vh != null && vh.SceneOpen();
        if (!arsenalTipSent && level.MapName == "MAP02" && level.maptime > 350 && !scene && menuactive == Menu.Off &&
            players[consoleplayer].mo != null && players[consoleplayer].mo.health > 0 && players[consoleplayer].ReadyWeapon != null)
        {
            Console.PrintfEx(PRINT_NONOTIFY,"VRKCONTROL arsenal-ready MAP02");
            arsenalTipSent = true;
        }
		if (overCls.Length() > 0 && mode != 3 && !scene)
		{
			mode = 3; closing = false; openMs = now; px = 0; py = 0; disp = HandIndex(st);
		}
		if (mode == 3 && overCls.Length() == 0) CloseRing();
		if (qDown && mode < 2 && !scene && now - qAt >= 250 && st.order.Size() > 0)
		{
			mode = 2; closing = false; openMs = now; px = 0; py = 0;
			disp = HandIndex(st); target = int(disp);
			SendNetworkEvent("vrkhud_slow", 1);
		}
		if (mode == 2 && scene) { SendNetworkEvent("vrkhud_slow", 0); CloseRing(); }
		if (mode == 1 && now - shownMs > 1000) CloseRing();
		if (closing && now - closeMs > 220) closing = false;
	}

	// ================================================================= ui: the ring
	override void RenderOverlay(RenderEvent e)
	{
		if (Cinema()) return;
		let st = UiSt();
		if (st == null) return;
		int sw = Screen.GetWidth(), sh = Screen.GetHeight();
		int now = MSTime();
		double dt = lastMs > 0 ? clamp((now - lastMs) / 1000.0, 0, 0.1) : 0;
		lastMs = now;
		DrawBoss(sw, sh);
		int n = min(st.order.Size(), MAXN);
		// ease the turn of the ring (and the strip) along the short way round
		if (n > 0)
		{
			int hv = (mode == 2 || mode == 3) ? Hover(st) : target;
			int want = hv >= 0 ? hv : HandIndex(st);                 // the lit segment eases to the choice
			if (mode == 0 && !closing) want = HandIndex(st);
			disp = Ease(disp, want, n, dt, 14);
			stripDisp = Ease(stripDisp, HandIndex(st), max(n, 1), dt, 16);
		}
		if (mode != 0 || closing) DrawRing(st, n, sw, sh, now);
		if (st.tut >= 1 && st.tut <= 3) DrawTutorial(st, sw, sh, now);
	}

	ui int HandIndexOrTarget(VrkHudState st) { return mode == 2 ? HandIndex(st) : HandIndex(st); }

	static ui double Ease(double cur, int want, int n, double dt, double rate)
	{
		double d = want - cur;
		for (int g = 0; g < 4 && d > n / 2.0; g++) d -= n;          // at most twice: cur stays within a turn of want
		for (int g = 0; g < 4 && d < -n / 2.0; g++) d += n;
		cur += d * (1 - exp(-dt * rate));
		if (abs(d) < 0.002) cur = want;
		if (cur < 0) cur += n;
		if (cur >= n) cur -= n;
		return cur;
	}

	static ui void Tex(String name, double cx, double cy, double w, double h, double alpha = 1, double rot = 0, int desat = 0, Color tint = 0)
	{
		TextureID t = TexMan.CheckForTexture(name, TexMan.Type_Any);
		if (!t.IsValid()) return;
		Vector2 s = TexMan.GetScaledSize(t);
		Screen.DrawTexture(t, false, cx, cy, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_Alpha, alpha, DTA_Rotate, rot,
			DTA_LeftOffsetF, s.x / 2, DTA_TopOffsetF, s.y / 2, DTA_Desaturate, desat, DTA_ColorOverlay, tint);
	}

	// the handwriting font (fonts/vhand, tools/make_hand_font.py) when it is in the pk3, else the dialogue's own pixel font
	static ui Font TFont() { Font f = Font.GetFont('vpx'); return f != null ? f : NewSmallFont; }   // dev25 (Chris, 20:35): no Caveat; the pixel font
	// the dialogue size as a scale for our font: text drawn at DScale(sh) * k is k times the dialogue height, never less
	static ui double DScale(int sh) { let vh = VrkHandler.Get(); double px = vh != null ? vh.DialoguePx(sh) : 16.0 * max(1, sh / 600); return 1.25 * px / max(1, TFont().GetHeight()); }      // a step over the dialogue (coordinator, 2 December)

	static ui void TextC(String s, double cx, double y, double sc, int col, double alpha = 1)
	{
		Font f = TFont();
		double w = f.StringWidth(s) * sc;
		double o = max(1, sc * 0.6);
		Screen.DrawText(f, Font.CR_UNTRANSLATED, cx - w / 2 + o, y + o, s, DTA_ScaleX, sc, DTA_ScaleY, sc, DTA_Alpha, alpha * 0.85, DTA_Color, Color(255, 0, 0, 0));
		Screen.DrawText(f, Font.CR_UNTRANSLATED, cx - w / 2, y, s, DTA_ScaleX, sc, DTA_ScaleY, sc, DTA_Alpha, alpha, DTA_Color, Col(col));
	}
	static ui Color Col(int cr)
	{
		switch (cr)
		{
		case Font.CR_GOLD: return Color(255, 236, 190, 96);
		case Font.CR_YELLOW: return Color(255, 255, 236, 120);
		case Font.CR_LIGHTBLUE: return Color(255, 140, 196, 255);
		case Font.CR_RED: return Color(255, 255, 96, 76);
		case Font.CR_DARKRED: return Color(255, 130, 24, 20);
		case Font.CR_DARKGRAY: return Color(255, 110, 106, 100);
		case Font.CR_DARKGREEN: return Color(255, 110, 190, 110);
		case Font.CR_BLACK: return Color(255, 24, 22, 20);
		case Font.CR_BLUE: return Color(255, 36, 58, 160);
		}
		return Color(255, 246, 240, 226);
	}
	static ui double BarTop(int sh)
	{
		double res = StatusBar != null ? sh - StatusBar.GetTopOfStatusbar() : 0;
		return sh - max(res, sh * 0.13);
	}

	ui void DrawRing(VrkHudState st, int n, int sw, int sh, int now)
	{
		if (n <= 0) return;
		let p = players[consoleplayer].mo;
		bool full = (mode == 2 || mode == 3) || (closing && lastWasFull);
		// open: scale and fade in 0.15 s; close: 0.22 s out; the small ring fades after a second
		double a = closing ? 1 - clamp((now - closeMs) / 220.0, 0, 1) : clamp((now - openMs) / 150.0, 0, 1);
		a = a * a * (3 - 2 * a);
		if (a <= 0) return;
		double size = (full ? 0.66 : 0.40) * sh * (0.85 + 0.15 * a);
		double cx = sw / 2.0, cy = full ? sh * 0.47 : sh * 0.42;
		double ds = DScale(sh);
		if (full) Screen.Dim(0x000000, 0.86 * a, 0, 0, sw, int(BarTop(sh)));        // everything but the bar goes dark
		double step = 360.0 / n;
		// sockets stay put: 1 at the top (12 o'clock), then clockwise, the same order as keys 1 to 9 and the bar
		Tex("HZD" .. n, cx, cy, size, size, a);
		int hov = mode == 2 ? Hover(st) : (mode == 3 ? Hover(st) : target);
		double hovAng = disp * step;
		if (hov >= 0) Tex("HZS" .. n, cx, cy, size, size, a * (mode == 3 ? 0.8 : 1), -hovAng, 0, mode == 3 ? Color(120, 200, 0, 0) : Color(0, 0, 0, 0));
		double R = size * 0.37, s0 = size * 0.17;      // measured on the drawn HUD_WHEEL9: ring 0.24-0.5 of the size
		for (int i = 0; i < n; i++)
		{
			Class<Inventory> c = (Class<Inventory>)(st.order[i]);
			let w = Weapon(c != null ? p.FindInventory(c) : null);
			int ent = VrkHudArs.EntryOf(w);
			double ang = i * step;
			double x = cx + R * sin(ang), y = cy - R * cos(ang);
			bool on = i == hov;
			double s = s0 * (on ? 1.22 : 0.98);
			bool ok = Usable(p, w);
			String ic = ent >= 0 ? VrkHudArs.Icon(ent) : "";
			if (on) Tex(ic.Length() ? ic : "HZIEMP", x, y, s * 1.18, s * 1.18, a * 0.35, 0, 0, Color(255, 255, 220, 120));
			if (ic.Length()) Tex(ic, x, y, s, s, a * (ok ? 1 : 0.5), 0, ok ? 0 : 200);
			else if (w != null) DrawWeaponIcon(w, x, y, s, a);
			if (mode == 3 && ent >= 0 && VrkHudArs.IsHands(ent)) TextC("X", x, y - TFont().GetHeight() * ds / 2, ds, Font.CR_DARKGRAY, a);
			// the rank pips under each, the number by each
			int r = RankOf(p, ent);
			for (int k = 0; k < 3; k++) Tex(k < r ? "HZPIP1" : "HZPIP0", x + (k - 1) * s * 0.2, y + s * 0.52, s * 0.18, s * 0.18, a);
			double la = ang + min(step * 0.3, 24.0), lrad = size * 0.455;      // on the outer wood, beside each socket (the plate covers the inner rim)
			double lx = cx + lrad * sin(la), ly = cy - lrad * cos(la);
			double lr = TFont().GetHeight() * ds * 0.62;
			Tex("HZPIP0", lx, ly, lr * 2, lr * 2, a);
			TextC(String.Format("%d", i + 1), lx, ly - TFont().GetHeight() * ds * 0.55, ds, on ? Font.CR_YELLOW : Font.CR_WHITE, a);
		}
		// the centre plate: rounds or Focus cost, rank pips; the name above, the line under
		double pr = size * 0.52;
		Tex("HZWC", cx, cy, pr, pr, a);
		Tex("HZWP", cx + pr * 0.42 * sin(hovAng), cy - pr * 0.42 * cos(hovAng), pr * 0.14, pr * 0.21, a, -hovAng);
		double big = full ? ds * 2 : ds;
		Font f = TFont();
		if (mode == 3)
		{
			Class<Inventory> nc = (Class<Inventory>)(overCls);
			let nw = Weapon(nc != null ? p.FindInventory(nc) : null);
			int ne = VrkHudArs.EntryOf(nw);
			if (ne >= 0) Tex(VrkHudArs.Icon(ne), cx, cy - pr * 0.12, pr * 0.42, pr * 0.42, a);
			TextC(StringTable.Localize("$HUD_LEAVE"), cx, cy - size / 2 - f.GetHeight() * big * 1.3, big, Font.CR_RED, a);
			String hn = (hov >= 0 && hov < n) ? WName(p, st.order[hov]) : StringTable.Localize("$HUD_LEAVE_NEW");
			BrokenLines hl = f.BreakLines(hn, int(pr * 0.8 / ds));
			for (int k = 0; k < hl.Count() && k < 2; k++) TextC(hl.StringAt(k), cx, cy + pr * 0.18 + k * f.GetHeight() * ds, ds, Font.CR_GOLD, a);
			TextC(StringTable.Localize("$HUD_LEAVE_HOW"), cx, cy + size / 2 + f.GetHeight() * (ds * 0.6 + big), ds, Font.CR_WHITE, a);
			return;
		}
		int shown = (hov >= 0 && hov < n) ? hov : HandIndex(st);
		Class<Inventory> sc = (Class<Inventory>)(st.order[shown]);
		let sw2 = Weapon(sc != null ? p.FindInventory(sc) : null);
		int se = VrkHudArs.EntryOf(sw2);
		String nm = WName(p, st.order[shown]);
		String rd = Rounds(p, sw2);
		String d = (full && se >= 0) ? VrkHudArs.Text(se, "_FOR") : "";
		// everything on the brass plate, centred as one block: the name (twice dialogue size), rounds or Focus cost,
		// the rank pips, and on the full ring the one-line description
		double pw = pr * 0.80;
		double sm = full ? ds : ds * 0.8;
		BrokenLines nlines = f.BreakLines(nm, int(pw / big));
		BrokenLines dlines = f.BreakLines(d, int(pw / sm));
		double lhB = f.GetHeight() * big, lhS = f.GetHeight() * sm, pip = pr * 0.11;
		int nd = min(dlines.Count(), 3);
		double blockH = nlines.Count() * lhB + (rd.Length() ? lhB * 0.9 : 0) + pip * 1.4 + nd * lhS;
		for (int g = 0; g < 3 && nd > 0 && blockH > pr * 0.86; g++) { nd--; blockH -= lhS; }
		double y = cy - blockH / 2;
		for (int k = 0; k < nlines.Count() && k < 2; k++) { TextC(nlines.StringAt(k), cx, y, big, Font.CR_GOLD, a); y += lhB; }
		if (rd.Length()) { TextC(rd, cx, y, big * 0.85, VrkSpell(sw2) != null ? Font.CR_LIGHTBLUE : Font.CR_WHITE, a); y += lhB * 0.9; }
		int sr = RankOf(p, se);
		for (int k = 0; k < 3; k++) Tex(k < sr ? "HZPIP1" : "HZPIP0", cx + (k - 1) * pip * 1.25, y + pip * 0.6, pip, pip, a);
		y += pip * 1.4;
		for (int k = 0; k < nd; k++) { TextC(dlines.StringAt(k), cx, y, sm, Font.CR_WHITE, a); y += lhS; }
	}

	static ui String WName(Actor p, String cls)
	{
		int e = VrkHudArs.EntryOfName(cls);
		if (e >= 0) return VrkHudArs.Name(e);
		Class<Inventory> c = (Class<Inventory>)(cls);
		let it = c != null ? p.FindInventory(c) : null;
		return it != null ? it.GetTag() : cls;
	}

	static ui void DrawWeaponIcon(Weapon w, double x, double y, double s, double a)
	{
		if (w is "VrkPJStaff") { Tex("HZOAK", x, y, s, s, a); return; }
		Tex("HZIEMP", x, y, s, s, a);
		TextureID t = w.Icon;
		if (!t.IsValid()) return;
		Vector2 ts = TexMan.GetScaledSize(t);
		double k = s * 0.6 / max(max(ts.x, ts.y), 1);
		Screen.DrawTexture(t, false, x - ts.x * k / 2, y - ts.y * k / 2, DTA_DestWidthF, ts.x * k, DTA_DestHeightF, ts.y * k, DTA_Alpha, a,
			DTA_LeftOffset, 0, DTA_TopOffset, 0);
	}

	// ---- the tutorial card
	ui void DrawTutorial(VrkHudState st, int sw, int sh, int now)
	{
		double ds = DScale(sh);
		Font f = TFont();
		double lh = f.GetHeight() * ds * 2;
		double y0 = sh * 0.24;
		if (mode >= 2)
		{
			// the ring is open: only the step being done, at the very top, so the ring's own words stay clear
			static const String one[] = { "$HUD_TUT_1", "$HUD_TUT_2", "$HUD_TUT_3" };
			TextC(StringTable.Localize(one[st.tut - 1]), sw / 2, sh * 0.015, ds * 2, Font.CR_YELLOW);
			return;
		}
		Screen.Dim(0x000000, 0.55, 0, int(y0 - lh * 0.4), sw, int(lh * 4.6));
		TextC(StringTable.Localize("$HUD_TUT_TITLE"), sw / 2, y0, ds, Font.CR_GOLD);
		static const String keys[] = { "$HUD_TUT_1", "$HUD_TUT_2", "$HUD_TUT_3" };
		for (int i = 0; i < 3; i++)
		{
			bool cur = i + 1 == st.tut, done = i + 1 < st.tut;
			TextC(StringTable.Localize(keys[i]), sw / 2, y0 + lh * (0.8 + i * 1.1), ds * 2, cur ? Font.CR_YELLOW : (done ? Font.CR_DARKGREEN : Font.CR_DARKGRAY));
		}
		// the hint arrow points at the step to do
		double bob = 6 * sin(now * 0.4);
		double ay = y0 + lh * (0.8 + (st.tut - 1) * 1.1) + lh * 0.45;
		double tw = f.StringWidth(StringTable.Localize(keys[st.tut - 1])) * ds * 2;
		Tex("HZARRW", sw / 2 - tw / 2 - lh * 0.9 + bob, ay, lh * 0.6, lh * 0.8, 1, 90);
	}

	// ---- the boss bar, across the top
	ui void DrawBoss(int sw, int sh)
	{
		if (bossA == null) return;
		double a = bossA.health > 0 ? 1.0 : clamp(1 - bossGone / 50.0, 0, 1);
		// b11: right of the objective plaque (top left, about 0.37 of the width), which it used to cover
		double w = sw * 0.54, h = w / 10, x = sw * 0.405, y = sh * 0.035;
		double f = bossFrac >= 0 ? bossFrac : clamp(bossA.health / double(max(1, bossMax)), 0, 1);   // dev25: or the level's own fill
		Tex("HZBBF", x + w / 2, y + h / 2, w, h, a);
		TextureID fill = TexMan.CheckForTexture("HZBBR", TexMan.Type_Any);
		if (fill.IsValid())
			Screen.DrawTexture(fill, false, x, y, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_Alpha, a, DTA_ClipRight, int(x + w * (0.11 + 0.86 * f)));
		double ds = DScale(sh);
		String nm = bossName.Left(1) == "$" ? StringTable.Localize(bossName) : bossName;
		TextC(nm, x + w / 2, y + h + 4, ds, Font.CR_GOLD, a);
	}
}

// ================================================================= the bar (called from VrkStatusBar.Draw, one line)
// The bar is 1280 x 160 units (HZBAR), as tall as the status bar's room, centred, dark wood either side. Its places
// (build_hud_assets.py draws the stand-in to the same numbers): health panel 14..196, the Focus vial 204..252, the
// face socket 262..408, the channel of nine sockets 420..1086 (StripSocket), the plate under the middle one
// 680..826 x 116..156, the tray of six 1096..1270.
class VrkHud ui
{
	static void StripSocket(int i, out double cx, out double cy, out double s)
	{
		// measured on the drawn HUD_BAR (batch 16), its bar rows stretched to 1280 x 160 units by build_hud_assets.py
		static const int xs[] = { 483, 542, 607, 675, 762, 850, 917, 979, 1037 };
		static const int sizes[] = { 46, 48, 54, 60, 92, 56, 52, 48, 46 };
		cx = xs[clamp(i, 0, 8)];
		cy = 81;
		s = sizes[clamp(i, 0, 8)];
	}

	static bool Draw(VrkStatusBar sb, VrkHandler h, bool reserved)
	{
		if (VrkHudHandler.Cinema()) return false;
		let pl = sb.CPlayer;
		let p = pl.mo;
		int sw = Screen.GetWidth(), sh = Screen.GetHeight();
		double barH = reserved ? sh - sb.GetTopOfStatusbar() : sh * 0.16;
		barH = max(barH, sh * 0.13);                                // never the cinema's thin strip: at least an eighth of the screen
		double barW = barH * 8;
		if (barW > sw) { barW = sw; barH = sw / 8.0; }
		double x0 = (sw - barW) / 2, y0 = sh - barH, u = barH / 160.0;
		Screen.Dim(0x1C1008, 1.0, 0, int(y0), sw, sh - int(y0));
		Screen.DrawTexture(TexMan.CheckForTexture("HZBAR", TexMan.Type_Any), false, x0, y0, DTA_DestWidthF, barW, DTA_DestHeightF, barH);
		double ds = VrkHudHandler.DScale(sh);
		Font tf = VrkHudHandler.TFont();
		// health
		Font hf = "HUDFONT_DOOM";
		if (hf == null) hf = BigFont;
		double hs = 64 * u / hf.GetHeight();
		String hp = String.Format("%d", pl.health);
		Screen.DrawText(hf, Font.CR_UNTRANSLATED, x0 + 153 * u - hf.StringWidth(hp) * hs / 2, y0 + 39 * u, hp, DTA_ScaleX, hs, DTA_ScaleY, hs);
		// the Focus vial
		let b = VrkSpells.Book(p);
		if (b != null && b.AnyLearned())
		{
			double f = clamp(VrkSpells.Focus(p) / 100.0, 0, 1);
			// the drawn bar's groove under the health (DESIGN: the blue Focus bar under health); the vial picture (UI_FOCUS,
			// batch 17) is drawn standing at its right end when it is cut
			double gx = x0 + 44 * u, gy = y0 + 122 * u, gw = 222 * u, gh = 14 * u;
			Screen.Dim(0x081022, 1.0, int(gx), int(gy), int(gw), int(gh));
			Screen.Dim(b.breathing ? 0x96D2FF : 0x3C8CFF, 1.0, int(gx), int(gy), int(gw * f), int(gh));
			double vx = x0 + 268 * u, vy = y0 + 70 * u, vw = 18 * u, vh = 72 * u;
			Screen.DrawTexture(TexMan.CheckForTexture("HZVIAL0", TexMan.Type_Any), false, vx, vy, DTA_DestWidthF, vw, DTA_DestHeightF, vh);
			Screen.DrawTexture(TexMan.CheckForTexture("HZVIAL1", TexMan.Type_Any), false, vx, vy, DTA_DestWidthF, vw, DTA_DestHeightF, vh,
				DTA_ClipTop, int(vy + vh * (1 - f) * 0.86 + vh * 0.08), DTA_Alpha, b.breathing ? 1.0 : 0.95);
		}
		// the face
		TextureID face = sb.FaceTexture();
		if (face.IsValid())
		{
			Vector2 fs = TexMan.GetScaledSize(face);
			double k = min(118 * u / fs.y, 118 * u / fs.x);
			Screen.DrawTexture(face, false, x0 + 358 * u - fs.x * k / 2, y0 + 142 * u - fs.y * k, DTA_DestWidthF, fs.x * k, DTA_DestHeightF, fs.y * k,
				DTA_LeftOffset, 0, DTA_TopOffset, 0);
		}
		// Audrey, when she is with him: above the left of the bar
		if (h != null && h.audreyHud && h.audrey != null) DrawAudrey(h.audrey, x0 + 16 * u, y0 - 70 * u, u, ds);
		DrawStrip(p, x0, y0, u, ds, tf);
		VrkGauges.Draw(p, x0, y0, barW, barH, u, sw);      // DIARY (dev20): purity, sweat, the craving
		DrawItems(sb, p, x0, y0, u);
		return true;
	}

	static void DrawAudrey(VrkAudrey a, double x, double y, double u, double ds)
	{
		TextureID t = TexMan.CheckForTexture("VAUDF0", TexMan.Type_Any);
		if (t.IsValid()) Screen.DrawTexture(t, false, x, y, DTA_DestWidthF, 56 * u, DTA_DestHeightF, 60 * u, DTA_Alpha, a.down ? 0.4 : 1.0, DTA_LeftOffset, 0, DTA_TopOffset, 0);
		double f = clamp(a.health / 100.0, 0, 1);
		TextureID c = TexMan.CheckForTexture("HZCOMP", TexMan.Type_Any);
		if (c.IsValid())
		{
			Screen.DrawTexture(c, false, x + 62 * u, y + 20 * u, DTA_DestWidthF, 160 * u, DTA_DestHeightF, 32 * u, DTA_Desaturate, 255, DTA_Alpha, 0.6);
			if (!a.down) Screen.DrawTexture(c, false, x + 62 * u, y + 20 * u, DTA_DestWidthF, 160 * u, DTA_DestHeightF, 32 * u, DTA_ClipRight, int(x + 62 * u + 160 * u * f));
		}
	}

	// the nine sockets: the thing in hand large in the middle, the rest of the list either side, sliding when it changes
	static int VrkHudHandlerHand(Actor p, VrkHudState st)
	{
		let pl = p.player;
		Weapon w = (pl.PendingWeapon != null && pl.PendingWeapon != WP_NOCHANGE) ? pl.PendingWeapon : pl.ReadyWeapon;
		return w != null ? st.IndexOf(w.GetClassName()) : -1;
	}

	// Presentation only: keep the saved list and number bindings intact.
	static int StaffSocket(VrkHudState st, int i)
	{
		int staff = st.IndexOf("VrkPJStaff");
		if (staff < 0 || staff >= 9) return i;
		if (i == staff) return 4;
		return i == 4 ? staff : i;
	}

	static void DrawStrip(Actor p, double x0, double y0, double u, double ds, Font tf)
	{
		let st = VrkHudHandler.St(p);
		let hh = VrkHudHandler.Get();
		if (st == null || hh == null) return;
		int n = min(st.order.Size(), 9);
		if (n <= 0) return;
		// fixed sockets, left to right = the list = keys 1 to 9 (as on the ring); a gold glow slides to the one in hand
		double hd = clamp(hh.stripDisp, 0, n - 1);
		int h0 = int(floor(hd)), h1 = min(h0 + 1, n - 1);
		double ax, ay, as, bx, by, bs;
		StripSocket(StaffSocket(st, h0), ax, ay, as);
		StripSocket(StaffSocket(st, h1), bx, by, bs);
		double ht = hd - h0;
		VrkHudHandler.Tex("HZIEMP", x0 + (ax + (bx - ax) * ht) * u, y0 + (ay + (by - ay) * ht) * u, (as + (bs - as) * ht) * 1.18 * u, (as + (bs - as) * ht) * 1.18 * u, 0.55, 0, 0, Color(255, 255, 210, 90));
		int inHand = VrkHudHandlerHand(p, st);
		for (int i = 0; i < n; i++)
		{
			double cx, cy, sz;
			StripSocket(StaffSocket(st, i), cx, cy, sz);
			sz *= i == inHand ? 1.0 : 0.88;
			Class<Inventory> c = (Class<Inventory>)(st.order[i]);
			let w = Weapon(c != null ? p.FindInventory(c) : null);
			int e = VrkHudArs.EntryOf(w);
			bool ok = VrkHudHandler.Usable(p, w);
			double alpha = i == inHand ? 1.0 : 0.8;
			if (e >= 0) VrkHudHandler.Tex(VrkHudArs.Icon(e), x0 + cx * u, y0 + cy * u, sz * u, sz * u, alpha * (ok ? 1 : 0.55), 0, ok ? 0 : 200);
			else if (w != null) VrkHudHandler.DrawWeaponIcon(w, x0 + cx * u, y0 + cy * u, sz * u, alpha);
			VrkHudHandler.TextC(String.Format("%d", i + 1), x0 + cx * u, y0 + (cy - sz / 2) * u - tf.GetHeight() * ds * 0.95, ds, i == inHand ? Font.CR_YELLOW : Font.CR_GOLD, alpha);
		}		// the one in hand: rounds or Focus cost on the plate, the rank pips over it
		let pl = p.player;
		Weapon w = (pl.PendingWeapon != null && pl.PendingWeapon != WP_NOCHANGE) ? pl.PendingWeapon : pl.ReadyWeapon;
		int e = VrkHudArs.EntryOf(w);
		int r = VrkHudHandler.RankOf(p, e);
		for (int k = 0; k < 3; k++) VrkHudHandler.Tex(k < r ? "HZPIP1" : "HZPIP0", x0 + (762 + (k - 1) * 16) * u, y0 + 29 * u, 14 * u, 14 * u);
		String rd = VrkHudHandler.Rounds(p, w);
		if (rd.Length()) VrkHudHandler.TextC(rd, x0 + 756 * u, y0 + 137 * u - tf.GetHeight() * ds / 2, ds, VrkSpell(w) != null ? Font.CR_LIGHTBLUE : Font.CR_WHITE);
	}

	// the story things he carries, in the tray of six at the right
	static void DrawItems(VrkStatusBar sb, Actor p, double x0, double y0, double u)
	{
		static const String cls[] = { "VrkCarFob", "VrkNoteBag", "VrkOAPass", "VrkPOTicket", "VrkP5Form", "VrkP5StampedForm", "VrkP5Evidence" };
		static const int ent[] = { 17, 18, 20, -1, -1, -1, -1 };
		int k = 0;
		for (int i = 0; i < 7 && k < 6; i++)
		{
			Class<Inventory> c = (Class<Inventory>)(cls[i]);
			let it = c != null ? p.FindInventory(c) : null;
			if (it == null) continue;
			DrawItem(sb, it, ent[i], x0, y0, u, k++);
		}
		// any key a door wants (the cinema's fire-exit key, the On Air pass is above)
		for (let it = p.Inv; it != null && k < 6; it = it.Inv)
		{
			if (!(it is "Key") || it is "VrkNoKey" || it is "VrkOAPass") continue;
			DrawItem(sb, it, -1, x0, y0, u, k++);
		}
	}

	static void DrawItem(VrkStatusBar sb, Inventory it, int e, double x0, double y0, double u, int k)
	{
		double cx = x0 + (1117 + (k % 3) * 49) * u, cy = y0 + (57 + (k / 3) * 49) * u;
		if (e >= 0) { VrkHudHandler.Tex(VrkHudArs.Icon(e), cx, cy, 42 * u, 42 * u); return; }
		TextureID t; bool tb;
		[t, tb] = sb.GetInventoryIcon(it, 0);
		if (!t.IsValid()) return;
		Vector2 ts = TexMan.GetScaledSize(t);
		double sc = 34 * u / max(max(ts.x, ts.y), 1);
		Screen.DrawTexture(t, false, cx - ts.x * sc / 2, cy - ts.y * sc / 2, DTA_DestWidthF, ts.x * sc, DTA_DestHeightF, ts.y * sc, DTA_LeftOffset, 0, DTA_TopOffset, 0);
	}
}
