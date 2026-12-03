// The Doom pass (dev12): the one event handler that joins it up (registered in mapinfo.dp), the status-bar part
// (VrkDPHud, called from two lines in vrk_statusbar.zs), and the kit a chapter started from the menu is given.
//
//  - kills: credits each kill made with a spell to that spell (the ranks), from the damage type
//  - the Spark Fist's rank (arcs, the thunderclap) and the shatter of a frozen man
//  - drops: the dead leave Focus shards, ammunition for what he carries and now and then food (not in the cinema)
//  - keys: Q next spell, dp_spell1..7, the Breathe hold (R)
//  - on screen: rank announcements (ICE BOLT II), the Correction's ripple, the drill's prompt, the test readout
//  - Chapters: a game started on a map gets the spells the story would have given by then (KitFor; WPN (dev25): no guns)
//  - WPN (dev25): every level starts with fists and spells (WpnStrip); its weapons are found in it (WpnAllowed and WorldThingSpawned)
//  - testing: dp_giveall, dp_rank, dp_bot, dp_perf, the test arena DPARENA (zscript/vrk_basement.zs)

class VrkDPHandler : EventHandler
{
	// on-screen announcement
	String annText;
	int annTics, annLen;
	bool annBig;
	int correctTics;
	VrkDrill drill;
	int tic;
	bool kitDone;
	bool wpnFresh;                  // WPN (dev25): this level was entered afresh; StartKit prints what he kept
	// test harness
	int botFireTics;
	int perfLastMs, perfLastTic, perfTics;
	ui int uiFrames, uiLastMs, uiMin, uiMax;
	int segIndex, segStart, segKills0;
	String segName;
	Array<String> segLog;
	Array<Actor> dropped;           // what the dead left on the floor: the oldest untaken go after 48

	static clearscope VrkDPHandler Get() { return VrkDPHandler(EventHandler.Find("VrkDPHandler")); }

	static clearscope bool FreeFocus()
	{
		let cv = CVar.FindCVar("dp_freefocus");
		if (cv != null && cv.GetInt() > 0) return true;
		let h = Get();
		return h != null && h.drill != null && h.drill.Live();
	}

	static clearscope int CVarInt(String n) { let cv = CVar.FindCVar(n); return cv != null ? cv.GetInt() : 0; }

	void Announce(String text, int tics, bool big)
	{
		annText = text;
		annTics = tics;
		annLen = tics;
		annBig = big;
	}

	// ================================================================= level start
	override void WorldLoaded(WorldEvent e)
	{
		tic = 0;
		kitDone = false;
		drill = null;
		let p = players[0].mo;
		if (p != null) VrkSpells.NewArena(p);
		// WPN (dev25): a level entered afresh (not a saved game, not a hub level come back to) starts with fists and
		// spells only; the guns and blades of the level before are gone (WpnStrip). The line saying what he kept is
		// printed at the kit (StartKit, tic 2), after a Chapters start has had its spells.
		wpnFresh = !e.IsSaveGame && !e.IsReopen;
		if (wpnFresh && p != null && !WpnKeepsKit(level.MapName)) WpnStrip(PlayerPawn(p));
	}

	override void WorldTick()
	{
		tic++;
		let p = players[0].mo;
		if (p == null) return;
		if (!kitDone && tic >= 2)
		{
			kitDone = true;
			StartKit(p);
		}
		if (annTics > 0) annTics--;
		if (correctTics > 0) correctTics--;
		if (drill != null)
		{
			drill.Tick(p);
			if (drill.Finished()) drill = null;
		}
		// b9: the bot is driven from Vran.PlayerThink (VrkB9Bot, vrk_b9.zs); BotTick stays for players of another class
		if (CVarInt("dp_bot") > 0 && !(p is "Vran")) BotTick(p);
		if (CVarInt("dp_perf") > 0) PerfTick(p);
		if (tic % 35 == 17) SupplyTick(PlayerPawn(p));         // WPN (b11): a boss fight is never short of a gun
	}

	// ---- the kit: a game started straight onto a map (Chapters, or +map) has nothing the story gave; give it now.
	// A game that came here through the levels before already has the mark and keeps what it has.
	void StartKit(PlayerPawn p)
	{
		if (CVarInt("dp_giveall") > 0) { GiveAll(p); if (!(level.MapName ~== "DPARENA")) VrkHudHandler.TrimKit(p, 11); }   // HUD (dev19): nine at most
		if (p.FindInventory("VrkDPKitMark") == null)
		{
			p.GiveInventory("VrkDPKitMark", 1);
			KitFor(p, level.MapName);
		}
		int r = CVarInt("dp_rank");
		if (r > 0) SetRanks(p, r);
		if (wpnFresh) { wpnFresh = false; WpnLog(p); }          // WPN (dev25): what he starts this level with
	}

	// Story order and what each map starts with (DESIGN_COMBAT.md sections 2 to 4). MAP12 is the Basement: a chapter
	// started there has what The Gathering gave, and Jake's drill there teaches the visit's spell.
	static int StoryStep(String map)
	{
		static const String order[] = { "MAP01", "MAP02", "MAP09", "MAP10", "MAP03", "MAP04", "MAP12", "MAP11", "MAP05", "MAP06", "MAP07", "MAP08" };
		String m = map.MakeUpper();
		for (int i = 0; i < 12; i++) if (order[i] == m) return i;
		return -1;
	}

	static void KitFor(PlayerPawn p, String map)
	{
		int s = StoryStep(map);
		if (s <= 0) return;                                        // the cinema (or a map outside the story): nothing
		Console.PrintfEx(PRINT_NONOTIFY, "VRKDP kit for %s (story step %d)", map, s);
		// WPN (dev25): spells, Focus and the robe only. The guns and blades are no longer handed out here: every level
		// starts with fists and spells and its weapons are found in it (WpnStrip, WorldThingSpawned). Was, by step: 3 nail gun and
		// pistol (60 each); 5 rifle (80 bullets) and chainsaw (60 fuel); 6 knife, cleaver, shotgun (16); 10 SMG (120).
		VrkSpells.Grant(p, "spark");                               // The Blue Light: the Spark from the cinema
		if (s >= 2) VrkSpells.Grant(p, "beam");                    // On Air: the Mind Beam (The Blue Light)
		if (s >= 5) VrkSpells.Grant(p, "ice");                     // Scandinavia
		if (s >= 7) VrkSpells.Grant(p, "ember");                   // Basement, first visit
		if (s >= 8) { VrkSpells.Grant(p, "storm"); VrkSpells.SetRobe(p, 1); }     // second visit: the cloak and the Oak Staff
		if (s >= 9) VrkSpells.Grant(p, "word");                    // third visit
		if (s >= 10) { VrkSpells.Grant(p, "correction"); VrkSpells.SetRobe(p, 2); }  // Toronto, last visit
		let b = VrkSpells.Book(p);
		if (b != null) b.visits = s >= 10 ? 4 : (s >= 9 ? 3 : (s >= 8 ? 2 : (s >= 7 ? 1 : 0)));
		let f = p.FindInventory("VrkFocus");
		if (f != null) f.Amount = f.MaxAmount;
		VrkHudHandler.TrimKit(p, s);                                // HUD (dev19): a chapter start never gives more than nine
	}

	static void Give(PlayerPawn p, String wpn, String ammo, int n)
	{
		if (wpn.Length() > 0)
		{
			Class<Inventory> c = (Class<Inventory>)(wpn);
			if (c != null && p.FindInventory(c) == null) p.GiveInventory(c, 1);
		}
		if (ammo.Length() > 0 && n > 0)
		{
			Class<Inventory> a = (Class<Inventory>)(ammo);
			if (a != null)
			{
				let have = p.FindInventory(a);
				if (have == null) { p.GiveInventory(a, 1); have = p.FindInventory(a); }
				if (have != null) have.Amount = clamp(max(have.Amount, n), 0, have.MaxAmount);
			}
		}
	}

	// dp_giveall: every weapon with full ammunition, every spell, the cloak (so the staffs show)
	static void GiveAll(PlayerPawn p)
	{
		for (int i = 0; i < VrkArsenal.Count(); i++) Give(p, VrkArsenal.WeaponClass(i), "", 0);
		static const String am[] = { "VrkNails", "VrkBullets", "VrkShells", "VrkFireworks", "VrkFuel", "VrkFocus" };
		for (int i = 0; i < 6; i++) Give(p, "", am[i], 999);
		for (int i = 0; i < VrkSpells.N; i++) VrkSpells.Grant(p, VrkSpells.Id(i));
		VrkSpells.SetRobe(p, 1);
		VrkSpells.NewArena(p);
		Console.PrintfEx(PRINT_NONOTIFY, "VRKDP gave everything");
	}

	// ================================================================= WPN (dev25): weapons are found, level by level
	// Chris, 2 Dec: guns were too easy to come by. At the start of every level (walked into, or a Chapters start) Vran
	// has his fists (the Spark Fist once he has the Spark) and the spells the story has taught him; every gun and found
	// blade and all their ammunition go, and he finds that level's weapons in that level (at most two kinds, one of
	// each, WpnAllowed). Not in the cinema (MAP01: its own throwables), the test arena (DPARENA), or the finale
	// (MAP07 and MAP08: p6_handler.zs GiveKit is its own story kit, given in its WorldLoaded).
	static bool WpnKeepsKit(String m)
	{
		return m ~== "MAP01" || m ~== "DPARENA" || m ~== "MAP07" || m ~== "MAP08";
	}

	static void WpnStrip(PlayerPawn p)
	{
		if (p == null) return;
		bool inHand = false;
		int n = 0;
		for (int i = 0; i < VrkArsenal.Count(); i++)
		{
			Class<Inventory> c = (Class<Inventory>)(VrkArsenal.WeaponClass(i));
			let it = c != null ? p.FindInventory(c) : null;
			if (it == null) continue;
			let wi = Weapon(it);
			if (p.player != null && wi != null && (p.player.ReadyWeapon == wi || p.player.PendingWeapon == wi)) inHand = true;
			p.RemoveInventory(it);
			it.Destroy();
			n++;
		}
		static const String am[] = { "VrkNails", "VrkBullets", "VrkShells", "VrkFireworks", "VrkFuel" };
		for (int i = 0; i < 5; i++)
		{
			Class<Inventory> c = (Class<Inventory>)(am[i]);
			let it = c != null ? p.FindInventory(c) : null;
			if (it == null) continue;
			p.RemoveInventory(it);
			it.Destroy();
		}
		// his fists are always there (the shared way: pj_chapter.zs LeaveAsWizard)
		if (p.FindInventory("VrkFist", true) == null) p.GiveInventory("VrkFist", 1);     // the Spark Fists are VrkFist's too
		let b = VrkSpells.Book(p);
		if (b != null && b.learned[0] != 0 && p.FindInventory("VrkSparkFist", true) == null) p.GiveInventory("VrkSpellSpark", 1);
		if (inHand && p.player != null)
		{
			let f = Weapon(p.FindInventory("VrkSparkFist", true));
			if (f == null) f = Weapon(p.FindInventory("VrkFist"));
			if (f != null) { p.player.ReadyWeapon = null; p.player.PendingWeapon = f; p.BringUpWeapon(); }
		}
		if (n > 0) Console.PrintfEx(PRINT_NONOTIFY, "VRKWPN %s: took %d weapons and their ammunition at the door", level.MapName, n);
	}

	// VRKWPN start MAPxx: kept <list>  (the weapons and spells he starts the level with)
	static void WpnLog(PlayerPawn p)
	{
		if (p == null) return;
		String kept = "";
		int k = 0;
		for (let it = p.Inv; it != null && k < 512; it = it.Inv)
		{
			k++;
			let w = Weapon(it);
			if (w == null || w is "VrkThrowWeapon") continue;
			kept = kept .. (kept.Length() > 0 ? " " : "") .. w.GetClassName();
		}
		Console.PrintfEx(PRINT_NONOTIFY, "VRKWPN start %s: kept %s", level.MapName, kept.Length() > 0 ? kept : "nothing");
	}

	// Each level's weapons: the signature one and at most one more, one of each lying about at a time and none he
	// already carries ("" = none at all; "*" = not watched: the cinema, the Basement, the test arena).
	static String WpnAllowed(String map)
	{
		String m = map.MakeUpper();
		if (m == "MAP01" || m == "MAP12" || m == "DPARENA") return "*";
		if (m == "MAP02") return "";                                   // The Blue Light: fists and the Spark
		if (m == "MAP09") return ",VrkNailGun,VrkPistol,";             // On Air: the repairman's nail gun, security's pistol
		if (m == "MAP10") return ",VrkNailGun,VrkPistol,";             // Passport Office: the riot's nail gun (given), the detail's pistol
		if (m == "MAP03") return ",VrkChainsaw,VrkShotgun,";           // Scandinavia: the shed (Jake: "Chainsaw's in the shed. Shotgun too.")
		if (m == "MAP04") return ",VrkKnife,VrkNailGun,";              // The Gathering: the knife from the block, the Uncle's nail gun
		if (m == "MAP11") return ",VrkChainsaw,VrkShotgun,";           // the Duel, the same forest: the same shed
		if (m == "MAP05") return ",VrkPistol,";                        // Quebec: building security's pistol
		if (m == "MAP06") return ",VrkSMG,VrkShotgun,";                           // Toronto: tower security's SMG
		if (m == "MAP07" || m == "MAP08") return ",VrkMortar,";        // the finale: the mortar on the lawn (GiveKit gives the rest)
		return "*";
	}

	// dev25e: loose ammunition holds 40 % less; b12 (QA2, coordinator 23:50): Quebec 20 % less (about 80 % of the old)
	static int AmmoCut(int n)
	{
		if (level.MapName ~== "MAP05") return max(1, (n * 4 + 2) / 5);
		return max(1, (n * 3 + 2) / 5);
	}

	// b12: an arena (VrkB7Arena) says it is fighting; SupplyTick treats that as a boss in sight for two seconds
	int fightUntil;
	static void FightOn()
	{
		let dh = VrkDPHandler(EventHandler.Find("VrkDPHandler"));
		if (dh != null) dh.fightUntil = dh.tic + 70;
	}

	static bool WpnAmmo(Inventory i)
	{
		return i is "VrkNails" || i is "VrkBullets" || i is "VrkShells" || i is "VrkFireworks" || i is "VrkFuel";
	}

	// ================================================================= WPN (b11): a boss fight is never short of a gun
	// dev25e left each level at most two weapons and 40 % less ammunition, and the bosses (Quebec's Stamp, Notaries and
	// Minister, Toronto's Editor, Bigfoot, the Landlord) have 600 to 3,000 health. So: when a boss first comes in sight
	// and Vran carries none of the level's guns, the level's gun is put beside him (or the one lying unfound elsewhere
	// is moved there); and while a boss is up and in sight, every 30 s that his ammunition for the level's gun is under
	// a quarter, a box of it (a third of a full load) lands beside him. At most 12 boxes a level. No gun is put down in
	// the Gathering (the Uncle's nail gun is the reward); the Duel's Jake (2,400 at normal) counts as a boss.
	int supplyNext, supplyN;
	bool supplyGun;

	static bool SupplyBoss(Actor a, Actor p)
	{
		if (a == null || a == p || a.health <= 0 || p.Distance3D(a) >= 1600) return false;
		bool boss = a.bIsMonster && !a.bFriendly && !a.bDormant && VrkSpells.IsBoss(a) && !(a is "VrkDummy");
		let j = VrkPJJake(a);                                   // the Duel: Jake is not a monster; his boss fight is a mode
		if (j != null) boss = j.mode == VrkPJJake.M_BOSS;
		return boss && p.CheckSight(a, SF_IGNOREVISIBILITY);
	}

	void SupplyTick(PlayerPawn p)
	{
		if (p == null || p.health <= 0 || tic < 35 * 5) return;
		String m = level.MapName;
		if (WpnKeepsKit(m)) return;
		String rule = WpnAllowed(m);
		if (rule == "*" || rule == "") return;
		static const String rg[] = { "VrkPistol", "VrkSMG", "VrkShotgun", "VrkNailGun", "VrkRifle" };
		String gun = "", first = "";
		int at1 = 9999;
		for (int i = 0; i < 5; i++)
		{
			int k = rule.IndexOf("," .. rg[i] .. ",");
			if (k < 0) continue;
			if (k < at1) { at1 = k; first = rg[i]; }
			if (gun.Length() == 0 && p.FindInventory((Class<Inventory>)(rg[i])) != null) gun = rg[i];
		}
		if (first.Length() == 0) return;
		bool boss = false;
		let it = BlockThingsIterator.Create(p, 1600);
		int n = 0;
		while (n < 400 && it.Next()) { n++; if (SupplyBoss(it.thing, p)) { boss = true; break; } }
		if (!boss && tic < fightUntil) boss = true;                   // b12: an arena fight counts
		if (!boss) return;
		if (gun.Length() == 0)
		{
			if (m ~== "MAP04" || supplyGun) return;
			PutGun(p, first, "boss in sight");
			return;
		}
		if (tic < supplyNext || supplyN >= 12) return;
		let wd = GetDefaultByType((Class<Weapon>)(gun));
		if (wd == null || wd.AmmoType1 == null) return;
		let am = p.FindInventory(wd.AmmoType1);
		let ad = GetDefaultByType(wd.AmmoType1);
		int have = am != null ? am.Amount : 0;
		if (have * 4 >= ad.MaxAmount) return;
		let box = Inventory(SupplyAt(p, wd.AmmoType1));
		if (box == null) return;
		box.Amount = max(1, ad.MaxAmount * 5 / 9);           // b11 (CODE_REVIEW B17): WorldThingSpawned cuts 40 % at its first tic: a third is left
		supplyN++;
		supplyNext = tic + 35 * 30;
		Console.PrintfEx(PRINT_NONOTIFY, "VRKWPN %s: boss fight, %s low (%d): a box of %d beside him (%d this level)", m, ad.GetClassName(), have, max(1, (box.Amount * 3 + 2) / 5), supplyN);
	}

	// the level's gun beside him (the one lying unfound brought here, else a new one); once a level
	void PutGun(PlayerPawn p, String gun, String why)
	{
		if (p == null || supplyGun) return;
		Class<Actor> wc = (Class<Actor>)(gun);
		if (wc == null) return;
		supplyGun = true;
		Actor w = null;
		let ti = ThinkerIterator.Create(wc);
		Inventory o;
		int k = 0;
		while (k < 64 && (o = Inventory(ti.Next())) != null) { k++; if (o.Owner == null && !o.bDestroyed) { w = o; break; } }
		if (w != null) SupplyPut(p, w);
		else w = SupplyAt(p, wc);
		Console.PrintfEx(PRINT_NONOTIFY, "VRKWPN %s: %s and no gun: %s put beside him (%s)", level.MapName, why, gun, w != null ? "done" : "no room");
		supplyNext = tic + 35 * 30;
	}

	// b12 (QA2, the Duel's dark-forest waves): a fight that is not a boss's can ask for the level's gun too, if he
	// carries none of the level's guns. Static so a level's handler can call it.
	static void GunForFight(PlayerPawn p, String why)
	{
		let dh = VrkDPHandler(EventHandler.Find("VrkDPHandler"));
		if (dh == null || p == null) return;
		String rule = WpnAllowed(level.MapName);
		if (rule == "*" || rule == "" || level.MapName ~== "MAP04") return;
		static const String rg[] = { "VrkPistol", "VrkSMG", "VrkShotgun", "VrkNailGun", "VrkRifle" };
		String first = "";
		int at1 = 9999;
		for (int i = 0; i < 5; i++)
		{
			int k = rule.IndexOf("," .. rg[i] .. ",");
			if (k < 0) continue;
			if (p.FindInventory((Class<Inventory>)(rg[i])) != null) return;   // he has one of the level's guns
			if (k < at1) { at1 = k; first = rg[i]; }
		}
		if (first.Length() > 0) dh.PutGun(p, first, why);
	}

	// beside him, on his floor, in sight: in front first, then round him; on him if there is no room
	static Actor SupplyAt(PlayerPawn p, Class<Actor> c)
	{
		let s = Actor.Spawn(c, p.pos);
		if (s == null || s.bDestroyed) return null;
		SupplyPut(p, s);
		return s;
	}

	static void SupplyPut(PlayerPawn p, Actor s)
	{
		static const double dist[] = { 96, 56 };
		for (int d = 0; d < 2; d++)
		{
			for (int k = 0; k < 8; k++)
			{
				double a = p.angle + (k % 2 == 0 ? 1 : -1) * 45 * ((k + 1) / 2);
				Vector3 at = p.Vec3Angle(dist[d], a, 0);
				s.SetOrigin(at, false);
				s.SetZ(s.floorz);
				if (s.TestMobjLocation() && abs(s.floorz - p.floorz) <= 24 && p.CheckSight(s, SF_IGNOREVISIBILITY)) { s.ClearInterpolation(); return; }
			}
		}
		s.SetOrigin(p.pos, false);
		s.ClearInterpolation();
	}

	// Everything that lands on the floor passes here: a gun or blade not this level's, one he already has, or a second
	// of one already lying about, goes; what stays keeps (bDropped off: b9 does not sweep it up after 60 s) and comes
	// with 40 % less ammunition. Every loose box, clip and can (placed, scripted or dropped by the dead) holds 40 % less.
	override void WorldThingSpawned(WorldEvent e)
	{
		let inv = Inventory(e.Thing);
		if (inv == null || inv.Owner != null || inv.bDestroyed) return;
		bool gun = inv is "VrkArsenalWeapon";
		if (!gun && !WpnAmmo(inv)) return;
		String rule = WpnAllowed(level.MapName);
		if (rule == "*") return;
		if (!gun) { inv.Amount = AmmoCut(inv.Amount); return; }
		let w = Weapon(inv);
		String cls = w.GetClassName();
		Class<Inventory> wc = (Class<Inventory>)(w.GetClass());
		let p = players[0].mo;
		String why = "";
		if (rule.IndexOf("," .. cls .. ",") < 0) why = "not this level's";
		else if (p != null && p.FindInventory(wc) != null) why = "he has one";
		else
		{
			let it = ThinkerIterator.Create(wc);
			Inventory o;
			int k = 0;
			while (k < 256 && (o = Inventory(it.Next())) != null)
			{
				k++;
				if (o != w && o.Owner == null && !o.bDestroyed) { why = "one lies here already"; break; }
			}
		}
		if (why.Length() > 0)
		{
			// b12 (QA2, coordinator 23:50): a second of one he has, or of one lying about, turns into its ammunition
			// (what its pickup would have given, cut as every loose box is); one not this level's simply goes
			int give = w.AmmoGive1;
			Class<Inventory> at = w.AmmoType1;
			Vector3 wp = w.pos;
			bool enemyAmmo = VrkArsenalWeapon(w).enemySupplyOrigin;
			w.Destroy();
			if (why != "not this level's" && at != null && give > 0 && (!enemyAmmo || VrkEnemySupply.Keep()))
			{
				let box = Inventory(Actor.Spawn(at, wp));
				if (box != null) { box.Amount = give; box.bDropped = false; }   // (WorldThingSpawned cuts it at its first tic, as b11 found)
				Console.PrintfEx(PRINT_NONOTIFY, "VRKWPN %s: no %s here (%s): its %s left instead (%d before the cut)", level.MapName, cls, why, at.GetClassName(), give);
			}
			else Console.PrintfEx(PRINT_NONOTIFY, "VRKWPN %s: no %s here (%s)", level.MapName, cls, why);
			return;
		}
		if (w.AmmoGive1 > 0) w.AmmoGive1 = AmmoCut(w.AmmoGive1);
		w.bDropped = false;
		Console.PrintfEx(PRINT_NONOTIFY, "VRKWPN %s: %s to be found at %d,%d", level.MapName, cls, int(w.pos.x), int(w.pos.y));
	}

	static void SetRanks(PlayerPawn p, int r)
	{
		let b = VrkSpells.BookMake(p);
		if (b == null) return;
		int k = r >= 3 ? 75 : (r == 2 ? 25 : 0);
		for (int i = 0; i < VrkSpells.N; i++) { b.kills[i] = k; b.rankShown[i] = r; }
		VrkSpells.NewArena(p);
	}

	// ================================================================= damage and death
	static int SpellForType(Name t)
	{
		if (t == 'VrkSpark') return 0;
		if (t == 'VrkBeam') return 1;
		if (t == 'VrkIce' || t == 'VrkShatter') return 2;
		if (t == 'VrkEmber') return 3;
		if (t == 'VrkStorm') return 4;
		if (t == 'VrkWord') return 5;
		if (t == 'VrkCorrection') return 6;
		return -1;
	}

	// who is really behind a hit: the shooter of a missile or puff, else the one who hit
	static Actor Killer(Actor inflictor)
	{
		if (inflictor == null) return null;
		if (inflictor.player != null) return inflictor;
		if (!inflictor.bIsMonster && inflictor.target != null) return inflictor.target;
		if (!inflictor.bIsMonster) return players[0].mo;         // a puff with no owner: in a one-player game, his
		return inflictor;
	}

	static bool HasSpark(Actor a)
	{
		return a != null && a.player != null && a.player.ReadyWeapon != null && a.player.ReadyWeapon is "VrkSparkFist";
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		Actor v = e.Thing;
		if (v == null || e.Damage <= 0) return;
		Actor src = e.DamageSource;
		// who hit him last, and with what (the kill is credited from this: see WorldThingDied)
		if (src != null && (src.player != null || v.bIsMonster))
		{
			let ls = VrkDPStatus.Of(v);
			if (ls != null) { ls.lastSrc = src; ls.lastType = e.DamageType; }
		}
		// the drill counts hits with each spell (the dummies too)
		if (src != null && src.player != null)
		{
			int si = SpellForType(e.DamageType);
			if (si < 0 && e.DamageType == 'Melee' && HasSpark(src)) si = 0;
			let b = VrkSpells.Book(src);
			if (b != null && si >= 0) b.hits[si]++;
		}
		// the Spark Fist's rank: arcs (and at III the thunderclap) from a spark punch that lands
		if (e.DamageType == 'Melee' && HasSpark(src) && ((v.bIsMonster && !v.bFriendly) || v is "VrkDummy"))
			VrkSpells.SparkLanded(src, v);
		// a frozen man hit by anything but more ice shatters
		let s = VrkDPStatus(v.FindInventory("VrkDPStatus"));
		if (s != null && s.frozen > 0 && v.health > 0 && e.DamageType != 'VrkIce' && e.DamageType != 'VrkShatter')
		{
			s.Thaw();
			Actor.Spawn("VrkShatterFx", v.pos + (0, 0, v.height * 0.5));
			v.A_StartSound("dp/shatter", CHAN_BODY);
			if (v is "VrkDummy") return;
			if (VrkSpells.IsBoss(v)) v.DamageMobj(e.Inflictor, src, 60, 'VrkShatter', DMG_THRUSTLESS);
			else v.DamageMobj(e.Inflictor, src, v.health + 50, 'VrkShatter', DMG_FORCED | DMG_THRUSTLESS);
		}
	}

	override void WorldThingDied(WorldEvent e)
	{
		Actor v = e.Thing;
		if (v == null || !v.bIsMonster) return;
		let p = players[0].mo;
		let st = VrkDPStatus(v.FindInventory("VrkDPStatus"));
		Actor k = (st != null && st.lastSrc != null) ? st.lastSrc : Killer(e.Inflictor);
		Name t = v.DamageTypeReceived;
		int si = SpellForType(t);
		if (si < 0 && t == 'Melee' && HasSpark(k)) si = 0;
		if (si < 0 && t == 'VrkSparkArc') si = 0;	// b11 (CODE_REVIEW B14): the Spark Fist's arc still ranks the Spark
		if (si < 0 && k != null && k != p)
		{
			let ks = VrkDPStatus(k.FindInventory("VrkDPStatus"));
			if (ks != null && ks.turned != 0) si = 5;                   // killed by one he turned with The Word
		}
		if (si < 0 && st != null && st.tinted && k == p) si = 2;      // the shatter of a frozen man
		if (t == 'VrkShatter' || (st != null && st.tinted)) { v.bInvisible = true; if (st != null) st.Thaw(); }
		bool byHim = k == p || si >= 0;
		if (si >= 0 && p != null)
		{
			let b = VrkSpells.Book(p);
			if (b != null) b.AddKill(si);
		}
		if (byHim && p != null) Drops(PlayerPawn(p), v);
	}

	// what the dead leave (never in the cinema; never from a horde that was told not to)
	void Drops(PlayerPawn p, Actor v)
	{
		if (level.MapName ~== "MAP01" || v.FindInventory("VrkDPNoDrop") != null) return;
		let b = VrkSpells.Book(p);
		bool caster = false;
		if (b != null) for (int i = 1; i < VrkSpells.N; i++) if (b.learned[i]) caster = true;
		if (caster && random(0, 99) < 55) DropOne(v, "VrkFocusShard", 0);
		// WPN (dev25): the chance stays (VrkB9Balance.AmmoChance); every dropped clip now holds 40 % less (WorldThingSpawned)
		if (random(0, 99) < VrkB9Balance.AmmoChance())
		{
			Class<Inventory> am = AmmoWanted(p);
			if (am != null) DropOne(v, am, -1);
		}
		if (random(0, 99) < VrkB9Balance.FoodChance())   // b9: by skill (was 12)
		{
			// BAL (dev25) 5: was DropOne(v, "VrkBurritoHalf", 0); on film, light and normal a whole burrito (15), not a half (5)
			if (VrkB9Balance.SkillNow() <= 2) DropOne(v, "VrkBurrito", 0);
			else DropOne(v, "VrkBurritoHalf", 0);
		}
	}

	// ammunition for the gun in his hand if it takes any, else for one he carries (or none)
	static Class<Inventory> AmmoWanted(PlayerPawn p)
	{
		let w = p.player != null ? p.player.ReadyWeapon : null;
		if (w != null && w is "VrkArsenalWeapon" && w.AmmoType1 != null) return w.AmmoType1;
		Array<Class<Inventory> > have;
		for (int i = 0; i < VrkArsenal.Count(); i++)
		{
			let g = Weapon(p.FindInventory((Class<Inventory>)(VrkArsenal.WeaponClass(i))));
			if (g != null && g.AmmoType1 != null) have.Push(g.AmmoType1);
		}
		if (have.Size() == 0) return null;
		return have[random(0, have.Size() - 1)];
	}

	void DropOne(Actor v, Class<Actor> what, int amount)
	{
		if (VrkEnemySupply.IsSupply(what) && !VrkEnemySupply.Keep()) return;
		let it = Actor.Spawn(what, v.pos + (frandom(-8, 8), frandom(-8, 8), 16));
		if (it == null) return;
		dropped.Push(it);
		while (dropped.Size() > 48)
		{
			let old = Inventory(dropped[0]);
			dropped.Delete(0);
			if (old != null && old.Owner == null) old.Destroy();
		}
		it.vel = (frandom(-2, 2), frandom(-2, 2), frandom(3, 5));
		let inv = Inventory(it);
		if (inv != null)
		{
			inv.bDropped = true;
			if (amount < 0) inv.Amount = max(1, inv.Amount / 2);        // a dropped clip is half a box
		}
	}

	// ================================================================= keys
	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Player < 0 || e.Player >= MAXPLAYERS || !playeringame[e.Player]) return;
		let p = players[e.Player].mo;
		if (p == null) return;
		if (e.Name == "dp_breathe")
		{
			let b = VrkSpells.Book(p);
			if (b != null) b.breathing = e.Args[0] != 0;
			return;
		}
		if (e.Name == "dp_spellnext" || e.Name == "dp_spellprev") { NextSpell(p, e.Name == "dp_spellnext" ? 1 : -1); return; }
		if (e.Name == "dp_spell")
		{
			int i = clamp(e.Args[0] - 1, 0, VrkSpells.N - 1);
			if (VrkSpells.Has(p, VrkSpells.Id(i))) SelectSpell(p, i);
			return;
		}
	}

	// Q: from a gun, back to the spell held last; on a spell, the next one he knows
	static void NextSpell(PlayerPawn p, int dir)
	{
		let b = VrkSpells.Book(p);
		if (b == null) return;
		int cur = -1;
		let w = p.player != null ? p.player.ReadyWeapon : null;
		let sp = VrkSpell(w);
		if (sp != null) cur = sp.SpellIndex();
		else if (w != null && w is "VrkSparkFist") cur = 0;
		if (cur < 0 && b.lastSpell > 0 && b.learned[b.lastSpell]) { SelectSpell(p, b.lastSpell); return; }
		for (int k = 1; k <= VrkSpells.N; k++)
		{
			int i = (cur + dir * k + VrkSpells.N * 4) % VrkSpells.N;
			if (i == 0) continue;                                    // the Spark is the fist, on key 1
			if (b.learned[i]) { SelectSpell(p, i); return; }
		}
	}

	static void SelectSpell(PlayerPawn p, int i)
	{
		if (i == 0) { p.A_SelectWeapon("VrkSparkFist", SWF_SELECTPRIORITY); return; }
		let b = VrkSpells.Book(p);
		if (b != null) b.lastSpell = i;
		p.A_SelectWeapon((Class<Weapon>)(VrkSpells.ClassOf(i)));
	}

	// ================================================================= the test harness
	// dp_bot 1: aims at the nearest enemy he can see and holds Fire (melee weapons walk up to it). With dp_test 2 in
	// DPARENA the arena chapter changes the weapon every dp_seg seconds.
	void BotTick(PlayerPawn p)
	{
		if (p.player == null) return;
		let vh = VrkHandler.Get();
		if (vh != null && vh.SceneOpen()) return;
		Actor best = null;
		double bd = 1e9;
		let it = BlockThingsIterator.Create(p, 1600);
		while (it.Next())
		{
			Actor a = it.thing;
			if (!VrkSpells.IsFoe(a)) continue;
			double d = p.Distance2D(a);
			if (d > 1600 || d >= bd || !p.CheckSight(a)) continue;
			bd = d; best = a;
		}
		if (best == null) { p.player.cmd.buttons &= ~BT_ATTACK; return; }
		double want = p.AngleTo(best);
		p.A_SetAngle(p.angle + clamp(Actor.DeltaAngle(p.angle, want), -12, 12), SPF_INTERPOLATE);
		double dz = (best.pos.z + best.height * 0.55) - (p.pos.z + p.player.viewheight);
		p.A_SetPitch(clamp(-atan2(dz, max(1.0, bd)), -30, 30), SPF_INTERPOLATE);
		let w = p.player.ReadyWeapon;
		bool melee = w != null && (w.bMeleeWeapon || w is "VrkSparkFist" || w is "VrkFist");
		if (melee && bd > 64) p.player.cmd.forwardmove = 6400;
		// the mortar from too close would only hurt him (god mode in the test, but it is not how it is played)
		// held most of the time, let go two tics in fourteen (a fist throws on release; a weapon change waits for it)
		if (abs(Actor.DeltaAngle(p.angle, want)) < 15 && (level.maptime % 14) < 12) p.player.cmd.buttons |= BT_ATTACK;
		else p.player.cmd.buttons &= ~BT_ATTACK;
		if (CVarInt("dp_perf") > 1 && level.maptime % 70 == 0)
		{
			let psp = p.player.FindPSprite(PSP_WEAPON);
			Console.PrintfEx(PRINT_NONOTIFY, "VRKDP bot w=%s pending=%s psp=%s dist=%d dang=%d btn=%d pos=%d,%d hp=%d",
				w != null ? w.GetClassName() : 'none', (p.player.PendingWeapon != null && p.player.PendingWeapon != WP_NOCHANGE) ? p.player.PendingWeapon.GetClassName() : 'none',
				(psp != null && psp.CurState != null) ? psp.CurState.DistanceTo(w != null ? w.FindState("Ready") : null) .. "" : "-",
				int(bd), int(Actor.DeltaAngle(p.angle, want)), p.player.cmd.buttons, int(p.pos.x), int(p.pos.y), p.health);
		}
	}

	void PerfTick(PlayerPawn p)
	{
		perfTics++;
		int now = int(MSTime());
		if (perfLastMs == 0) { perfLastMs = now; perfTics = 0; return; }
		if (now - perfLastMs >= 2000)
		{
			double tps = perfTics * 1000.0 / (now - perfLastMs);
			int alive = 0, actors = 0;
			let ti = ThinkerIterator.Create("Actor");
			Actor a;
			while ((a = Actor(ti.Next())) != null) { actors++; if (a.bIsMonster && a.health > 0) alive++; }
			int killed = -1;
			let vh = VrkHandler.Get();
			let ac = (vh != null && vh.ext != null) ? VrkDPArenaChapter(vh.ext.chapter) : null;
			if (ac != null && ac.horde != null) killed = ac.horde.killed;
			Console.PrintfEx(PRINT_NONOTIFY, "VRKDP perf play tics/s=%.1f alive=%d actors=%d killed=%d focus=%d seg=%s", tps, alive, actors, killed, VrkSpells.Focus(p), segName);
			perfLastMs = now;
			perfTics = 0;
		}
	}

	// ================================================================= drawing over the game
	override void RenderOverlay(RenderEvent e)
	{
		int sw = Screen.GetWidth(), sh = Screen.GetHeight();
		if (CVarInt("dp_perf") > 0) PerfFrame();
		let vh = VrkHandler.Get();
		bool scene = vh != null && vh.SceneOpen();
		if (correctTics > 0) DrawCorrection(sw, sh);
		if (scene) return;
		if (drill != null) drill.Render(sw, sh);
		if (annTics > 0) DrawAnnounce(sw, sh);
	}

	ui void PerfFrame()
	{
		uiFrames++;
		int now = int(MSTime());
		if (uiLastMs == 0) { uiLastMs = now; uiFrames = 0; return; }
		if (now - uiLastMs >= 2000)
		{
			Console.PrintfEx(PRINT_NONOTIFY, "VRKDP perf ui fps=%.1f", uiFrames * 1000.0 / (now - uiLastMs));
			uiLastMs = now;
			uiFrames = 0;
		}
	}

	ui void DrawAnnounce(int sw, int sh)
	{
		double a = annTics < 20 ? annTics / 20.0 : 1.0;
		Font f = annBig ? BigFont : NewSmallFont;
		int sc = max(1, sh / (annBig ? 260 : 300));
		int w = f.StringWidth(annText) * sc;
		double y = sh * (annBig ? 0.30 : 0.62);
		if (annBig) Screen.Dim(0x000000, 0.45 * a, 0, int(y - 10 * sc), sw, f.GetHeight() * sc + 20 * sc);
		Screen.DrawText(f, annBig ? Font.CR_LIGHTBLUE : Font.CR_GOLD, (sw - w) / 2, y, annText,
			DTA_ScaleX, sc, DTA_ScaleY, sc, DTA_Alpha, a);
	}

	ui void DrawCorrection(int sw, int sh)
	{
		double t = 1.0 - correctTics / 45.0;
		Screen.Dim(0xFFFFFF, 0.55 * (1 - t), 0, 0, sw, sh);
		TextureID tex = TexMan.CheckForTexture("P6RP" .. clamp(int(t * 4), 0, 3), TexMan.Type_Any);
		if (tex.IsValid())
		{
			double s = sw * (0.5 + t * 1.2);
			Screen.DrawTexture(tex, false, (sw - s) / 2, (sh - s) / 2, DTA_DestWidthF, s, DTA_DestHeightF, s, DTA_Alpha, 0.8 * (1 - t), DTA_LegacyRenderStyle, STYLE_Add);
		}
	}
}

// the mark of a game that has had its kit (see VrkDPHandler.StartKit)
class VrkDPKitMark : Inventory
{
	Default
	{
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		+INVENTORY.UNCLEARABLE
	}
}

// ================================================================= the status bar's new part
// Called from VrkStatusBar (two lines, marked // DP:). Outside the cinema, once he has a gun or a spell, the right of
// the bar shows the weapon in hand and its ammunition, the spell (the one in hand or the last one held) with its rank
// pips and the kills to the next rank, and a blue Focus bar stands beside the health. In the cinema (MAP01) and
// before any of that, nothing changes: the throwables are drawn as before.
class VrkDPHud ui
{
	static bool Takes(PlayerInfo pl)
	{
		if (pl == null || pl.mo == null || level.MapName ~== "MAP01") return false;
		let b = VrkSpells.Book(pl.mo);
		if (b != null && b.AnyLearned()) return true;
		for (int i = 0; i < VrkArsenal.Count(); i++)
			if (pl.mo.FindInventory((Class<Inventory>)(VrkArsenal.WeaponClass(i))) != null) return true;
		return false;
	}

	static bool DrawMain(VrkStatusBar sb)
	{
		let pl = sb.CPlayer;
		if (!Takes(pl)) return false;
		let b = VrkSpells.Book(pl.mo);
		// Focus: a blue bar standing beside the health
		if (b != null && b.AnyLearned())
		{
			int f = VrkSpells.Focus(pl.mo);
			sb.Fill(Color(255, 8, 14, 34), 51, 170, 5, 19);
			int hgt = int(19 * clamp(f, 0, 100) / 100.0);
			Color c = (b.breathing) ? Color(255, 150, 210, 255) : Color(255, 60, 140, 255);
			if (hgt > 0) sb.Fill(c, 51, 170 + 19 - hgt, 5, hgt);
		}
		// the weapon
		let w = pl.ReadyWeapon;
		sb.DrawImage(VrkArsenal.IconFor(w), (195, 179), StatusBarCore.DI_ITEM_CENTER, 1., (16, 16));
		String nm = w != null ? w.GetTag() : "";
		sb.DrawString(sb.mSmall, nm.MakeUpper(), (208, 170), StatusBarCore.DI_TEXT_ALIGN_LEFT, Font.CR_GOLD, 1., -1, 4, (0.8, 0.8));
		String am = AmmoText(w);
		if (am.Length() > 0) sb.DrawString(sb.mSmall, am, (208, 179), StatusBarCore.DI_TEXT_ALIGN_LEFT, Font.CR_WHITE);
		// the spell
		if (b != null && b.AnyLearned()) DrawSpellLine(sb, b, pl, (196, 189), 0.75);
		return true;
	}

	static bool DrawFull(VrkStatusBar sb)
	{
		let pl = sb.CPlayer;
		if (!Takes(pl)) return false;
		let b = VrkSpells.Book(pl.mo);
		if (b != null && b.AnyLearned())
		{
			int f = VrkSpells.Focus(pl.mo);
			sb.Fill(Color(200, 8, 14, 34), 60, -14, 60, 6, StatusBarCore.DI_SCREEN_LEFT_BOTTOM);
			if (f > 0) sb.Fill(Color(255, 60, 140, 255), 60, -14, 60 * clamp(f, 0, 100) / 100.0, 6, StatusBarCore.DI_SCREEN_LEFT_BOTTOM);
		}
		let w = pl.ReadyWeapon;
		sb.DrawImage(VrkArsenal.IconFor(w), (-118, -24), StatusBarCore.DI_SCREEN_RIGHT_BOTTOM | StatusBarCore.DI_ITEM_CENTER, 1., (18, 18));
		String nm = w != null ? w.GetTag() : "";
		sb.DrawString(sb.mSmall, nm.MakeUpper(), (-106, -34), StatusBarCore.DI_SCREEN_RIGHT_BOTTOM | StatusBarCore.DI_TEXT_ALIGN_LEFT, Font.CR_GOLD, 1., -1, 4, (0.8, 0.8));
		String am = AmmoText(w);
		if (am.Length() > 0) sb.DrawString(sb.mSmall, am, (-106, -25), StatusBarCore.DI_SCREEN_RIGHT_BOTTOM | StatusBarCore.DI_TEXT_ALIGN_LEFT, Font.CR_WHITE);
		if (b != null && b.AnyLearned()) DrawSpellLine(sb, b, pl, (-128, -13), 0.75, StatusBarCore.DI_SCREEN_RIGHT_BOTTOM);
		return true;
	}

	static String AmmoText(Weapon w)
	{
		if (w == null || w is "VrkSpell" || w.Ammo1 == null) return "";
		return w.Ammo1.Amount .. " / " .. w.Ammo1.MaxAmount;
	}

	// SPELL NAME II  ooo  12/25 (or, for the Correction, its casts left in this arena)
	static void DrawSpellLine(VrkStatusBar sb, VrkSpellBook b, PlayerInfo pl, Vector2 at, double sc, int flags = 0)
	{
		int i = b.lastSpell;
		let sp = VrkSpell(pl.ReadyWeapon);
		bool inHand = sp != null || (pl.ReadyWeapon != null && pl.ReadyWeapon is "VrkSparkFist");
		if (sp != null) i = sp.SpellIndex();
		else if (inHand) i = 0;
		if (i < 0 || i >= VrkSpells.N || !b.learned[i])
		{
			for (int k = VrkSpells.N - 1; k >= 0; k--) if (b.learned[k]) { i = k; break; }
		}
		int r = VrkSpells.RankFor(b.kills[i]);
		static const String icons[] = { "DPUIL0", "DPUIM0", "DPUIN0", "DPUIO0", "DPUIP0", "DPUIQ0", "DPUIR0" };
		double a = inHand ? 1.0 : 0.6;
		sb.DrawImage(icons[i], (at.x + 5, at.y + 3), flags | StatusBarCore.DI_ITEM_CENTER, a, (10, 10));
		String t = VrkSpells.Title(i).MakeUpper() .. " " .. VrkSpells.Roman(r);
		sb.DrawString(sb.mSmall, t, (at.x + 12, at.y), flags | StatusBarCore.DI_TEXT_ALIGN_LEFT, inHand ? Font.CR_LIGHTBLUE : Font.CR_DARKGRAY, a, -1, 4, (sc, sc));
		double x = at.x + 12 + sb.mSmall.mFont.StringWidth(t) * sc + 3;
		for (int k = 1; k <= 3; k++)
		{
			sb.DrawImage(k <= r ? "DPUIT0" : "DPUIS0", (x + 3, at.y + 3), flags | StatusBarCore.DI_ITEM_CENTER, a, (5, 5));
			x += 6;
		}
		String tail;
		if (i == 6) tail = String.Format("x%d", VrkSpells.CorrectionCount(pl.mo));
		else
		{
			int nx = VrkSpells.NextAt(b.kills[i]);
			tail = nx > 0 ? String.Format("%d/%d", b.kills[i], nx) : String.Format("%d", b.kills[i]);
		}
		sb.DrawString(sb.mSmall, tail, (x + 2, at.y), flags | StatusBarCore.DI_TEXT_ALIGN_LEFT, Font.CR_WHITE, a, -1, 4, (sc, sc));
	}
}
