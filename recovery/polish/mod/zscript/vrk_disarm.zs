// dev32 (2 December 2026): bosses who knock the weapon out of Vran's hands (Chris: "There should also be bosses who can
// knock weapons out of your hands"). API in dev32\API.md; dev29's Editor calls the same VrkDisarm.Knock.
//
//   VrkDisarm.Knock(p, boss, force)   the gun or blade in his hand flies about 4 m (x force) away from the boss and
//                                     lies there glowing under a hint arrow; he is on his fists. Touching it gives it
//                                     back (same ammunition, same place in the arsenal list, re-equipped). Not picked up
//                                     in 20 s, it goes back in his pocket. Only guns and blades (VrkArsenalWeapon):
//                                     never fists, the Spark Fist, spells, staves, throwables or story things.
//   VrkDisarmMove                     one boss's telegraphed move: 0.7 s wind-up (a flash closing in on the boss, his
//                                     line), then a short-range swipe; 15 s or more between tries, and one knock
//                                     attempt in the whole level every 15 s whoever makes it (the Notary twins share).
//   VrkDisarmTell                     the wind-up flash (particles and the boss flashing bright); no new pictures.
//   VrkDisarmHandler                  the level-wide gap, the counters, and the test helper (CVar dv32_test).
// No sound is added. Every loop has a fixed bound. Logs start VRKDISARM.

class VrkDisarm play
{
	const WIND = 24;                  // the wind-up: 0.7 s
	const GAP = 35 * 15;              // at most one try every 15 s in the whole level
	const BASE_DIST = 128.0;          // about 4 m at force 1
	const RETURN_TICS = 35 * 20;      // lying unclaimed this long: back in his pocket

	// a gun or a blade (the arsenal's nine); nothing else is ever knocked away
	static clearscope bool Knockable(Weapon w)
	{
		return w != null && w is "VrkArsenalWeapon" && !w.bDestroyed;
	}

	static bool Armed(PlayerPawn p)
	{
		return p != null && p.player != null && Knockable(p.player.ReadyWeapon);
	}

	// the weapon in hand can be knocked and nothing (a scene, a knock-out, the tutorial, a frozen world) is in the way
	static bool Allowed(PlayerPawn p)
	{
		if (p == null || p.player == null || p.health <= 0) return false;
		if (!Knockable(p.player.ReadyWeapon)) return false;
		// (a weapon change under way does not save it: the gun still in his hand goes, and the change is to his fists)
		if (level.isFrozen() || (p.player.cheats & (CF_FROZEN | CF_TOTALLYFROZEN))) return false;
		let v = Vran(p);
		if (v != null && v.knockedOut) return false;
		let vh = VrkHandler.Get();
		if (vh != null && (vh.SceneOpen() || vh.scActive || vh.koKind != 0)) return false;
		let pq = VrkPQHandler.Get();
		if (pq != null && pq.Busy()) return false;
		let st = VrkHudHandler.St(p);
		if (st != null && st.tut >= 1 && st.tut <= 3) return false;       // the arsenal tutorial is on screen
		return true;
	}

	static int OnFloor()
	{
		int n = 0;
		let it = ThinkerIterator.Create("VrkDisarmedGun");
		VrkDisarmedGun g;
		for (int k = 0; k < 64 && (g = VrkDisarmedGun(it.Next())) != null; k++) if (!g.bDestroyed) n++;
		return n;
	}

	static void Log(String s) { Console.PrintfEx(PRINT_NONOTIFY, "VRKDISARM %s", s); }

	// the boss's line for the wind-up: said over whatever bark was up (the tell matters more)
	static void BossBark(Actor boss, String key)
	{
		let vh = VrkHandler.Get();
		if (vh == null || key.Length() == 0) return;
		vh.barkTics = 0;
		vh.barkCooldown = 0;
		vh.Bark(key, true, boss);
	}

	// the wind-up flash over a boss (tics long; ends early when the move is cancelled)
	static VrkDisarmTell Tell(Actor boss, int tics = WIND, Color col = 0xFFD040, VrkDisarmMove mv = null)
	{
		if (boss == null) return null;
		let t = VrkDisarmTell(Actor.Spawn("VrkDisarmTell", boss.pos));
		if (t == null) return null;
		t.boss = boss;
		t.n = tics;
		t.col = col;
		t.mv = mv;
		t.wasBright = boss.bBright;
		return t;
	}

	// ---------------------------------------------------------------------------------------------- the knock
	static bool Knock(PlayerPawn p, Actor src, double force = 1.0)
	{
		if (!Allowed(p))
		{
			String by = "nobody", held = "nothing";
			if (src != null) by = src.GetClassName();
			if (p != null && p.player != null && p.player.ReadyWeapon != null) held = p.player.ReadyWeapon.GetClassName();
			Log(String.Format("nothing knocked by %s: he holds %s (not a gun or blade, or the moment is wrong)", by, held));
			return false;
		}
		let w = p.player.ReadyWeapon;
		Class<Weapon> wc = (Class<Weapon>)(w.GetClass());
		String cls = w.GetClassName();
		// the ammunition goes with it unless another weapon he still holds uses the same kind
		Class<Inventory> ac = null;
		int ammo = 0;
		if (w.Ammo1 != null && w.AmmoType1 != null)
		{
			bool shared = false;
			int k = 0;
			for (let it = p.Inv; it != null && k < 512; it = it.Inv)
			{
				k++;
				let o = Weapon(it);
				if (o != null && o != w && o.AmmoType1 == w.AmmoType1) { shared = true; break; }
			}
			if (!shared) { ac = w.AmmoType1; ammo = w.Ammo1.Amount; w.Ammo1.Amount = 0; }
		}
		// its place in the arsenal list
		let st = VrkHudHandler.St(p);
		int slot = st != null ? st.IndexOf(cls) : -1;
		// into the fists: the Spark Fist if he has it
		let f = Weapon(p.FindInventory("VrkSparkFist", true));
		if (f == null) f = Weapon(p.FindInventory("VrkFist"));
		if (f == null) { p.GiveInventory("VrkFist", 1); f = Weapon(p.FindInventory("VrkFist")); }
		p.player.PendingWeapon = f;                  // (so taking the gun away does not pick another gun)
		p.player.SetPsprite(PSP_FLASH, null);
		p.player.extralight = 0;
		p.RemoveInventory(w);
		w.Destroy();
		p.player.ReadyWeapon = null;
		if (f != null) { p.player.PendingWeapon = f; p.BringUpWeapon(); }
		let flinch = VrkDisarmHandler.Get();
		if (flinch != null && f != null) flinch.StartFlinch(p, f);
		// the jolt: the view knocked up and aside, a white flash, a shove away from the boss
		p.A_SetPitch(p.pitch - 7, SPF_INTERPOLATE);
		p.A_SetAngle(p.angle + frandom(-6, 6), SPF_INTERPOLATE);
		p.A_SetBlend(0xFFF0D0, 0.35, 14);
		if (src != null) p.Thrust(3, src.AngleTo(p));
		// it flies
		let g = VrkDisarmedGun(Actor.Spawn("VrkDisarmedGun", (p.pos.x, p.pos.y, p.floorz)));
		if (g == null) { p.GiveInventory(wc, 1); return false; }
		g.wcls = wc; g.ammoCls = ac; g.ammo = ammo; g.slot = slot; g.boss = src;
		g.SetLook(wc);
		double want = clamp(BASE_DIST * force, 64, 224);
		g.Launch(p, src, want);
		// one clear line from him (text only: no recording)
		let vh = VrkHandler.Get();
		if (vh != null)
		{
			String key = "";
			for (int t = 0; t < 6; t++) { key = "$VRK_V_DISARM" .. random(1, 4); if (key != vh.vbarkLast) break; }
			vh.vbarkLast = key;
			vh.VranSay(key);
		}
		let dh = VrkDisarmHandler.Get();
		if (dh != null) dh.knocks++;
		Log(String.Format("knocked %s by %s ammo %d%s, flying %.0f to %.0f %.0f %.0f", cls, src != null ? src.GetClassName() : 'None',
			ammo, ac != null ? "" : " (ammo stays with him)", (g.to.xy - g.from.xy).Length(), g.to.x, g.to.y, g.to.z));
		return true;
	}
}

// ================================================================================================= the gun on the floor
class VrkDisarmedGun : Inventory
{
	Class<Weapon> wcls;
	Class<Inventory> ammoCls;
	int ammo;
	int slot;
	Actor boss;
	Vector3 from, to;
	double arc;
	int flyT, flyN;
	bool landed;
	int life;
	int wait;
	bool reported;

	Default
	{
		Radius 16;
		Height 20;
		Scale 0.5;
		MaxStepHeight 24;
		MaxDropOffHeight 24;
		Inventory.PickupSound "misc/w_pkup";
		+NOGRAVITY
		+FORCEXYBILLBOARD
		+BRIGHT
		+DONTGIB
		+NOTELEPORT
		-SPECIAL
		-SOLID
	}

	States
	{
	Spawn:
		DPWP A -1;
		Stop;
	}

	// the weapon's own floor picture
	void SetLook(Class<Weapon> wc)
	{
		let d = GetDefaultByType(wc);
		if (d == null || d.SpawnState == null) return;
		sprite = d.SpawnState.sprite;
		frame = d.SpawnState.Frame;
		scale = d.Scale;
	}

	// walk the probe (this) from start along ang for up to want units, as a person would walk: no walls, closed doors,
	// steps over 24, drops over 24, hurting floors or solid things in the way. Returns how far it got.
	double Probe(Vector3 start, double ang, double want, double baseFloor, out double minGap)
	{
		SetOrigin(start, false);
		SetZ(floorz);
		minGap = ceilingz - floorz;
		Vector2 dir = (cos(ang), sin(ang));
		double got = 0;
		int steps = int(want / 12);
		for (int i = 0; i < steps && i < 24; i++)
		{
			Vector3 prev = pos;
			double prevFloor = floorz;
			if (!TryMove(pos.xy + dir * 12, false)) break;
			SetZ(floorz);
			bool bad = abs(floorz - prevFloor) > 24 || abs(floorz - baseFloor) > 40 || ceilingz - floorz < 40;
			if (!bad && CurSector != null && CurSector.damageamount > 0) bad = true;
			if (!bad && SolidHere()) bad = true;
			if (bad) { SetOrigin(prev, false); break; }
			minGap = min(minGap, ceilingz - floorz);
			got += 12;
		}
		return got;
	}

	bool SolidHere()
	{
		let it = BlockThingsIterator.Create(self, 40);
		for (int k = 0; k < 64 && it.Next(); k++)
		{
			Actor a = it.thing;
			if (a == null || a == self || !a.bSolid || a.player != null || a.bIsMonster) continue;
			if (abs(a.pos.x - pos.x) < a.radius + radius && abs(a.pos.y - pos.y) < a.radius + radius
				&& a.pos.z < pos.z + height && a.pos.z + a.height > pos.z) return true;
		}
		return false;
	}

	void Launch(PlayerPawn p, Actor src, double want)
	{
		Vector3 start = (p.pos.x, p.pos.y, p.floorz);
		double base = src != null ? src.AngleTo(p) : p.angle + 180;
		static const double offs[] = { 80, 100, 60, 120, 40, 140, 0, 180 };   // to the side first: getting it back costs a detour
		int sgn = random(0, 1) ? 1 : -1;
		double bestGot = -1, bestAng = base, bestGap = 64;
		for (int i = 0; i < 8; i++)
		{
			for (int s = 0; s < 2; s++)
			{
				if (offs[i] == 0 && s == 1) continue;
				if (offs[i] == 180 && s == 1) continue;
				double a = base + offs[i] * (s == 0 ? sgn : -sgn);
				double gap;
				double got = Probe(start, a, want, p.floorz, gap);
				if (got > bestGot) { bestGot = got; bestAng = a; bestGap = gap; }
				if (got >= want * 0.7) break;
			}
			if (bestGot >= want * 0.7) break;
		}
		double gap2;
		Probe(start, bestAng, max(0.0, bestGot), p.floorz, gap2);
		to = pos;
		from = start + (0, 0, p.height * 0.55);
		arc = clamp(bestGap - height - 30, 0, 40);
		flyN = clamp(int((to.xy - from.xy).Length() / 9) + 10, 12, 30);
		flyT = 0;
		wait = bestGot < 48 ? 50 : 21;               // nowhere to throw it: it lies at his feet, but not at once his again
		SetOrigin(from, false);
		ClearInterpolation();
		bSpecial = false;
		VrkDisarm.Log(String.Format("landing spot %.0f away (wanted %.0f), %.0f degrees off the boss's line", bestGot, want, Actor.DeltaAngle(base, bestAng)));
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || Owner != null || isFrozen()) return;
		if (!landed)
		{
			flyT++;
			double t = min(1.0, flyT / double(flyN));
			Vector3 at = from + (to - from) * t;
			at.z += arc * 4 * t * (1 - t);
			SetOrigin(at, true);
			if ((flyT / 2) % 2) scale.x = -abs(scale.x); else scale.x = abs(scale.x);    // turning over in the air
			if (flyT >= flyN) Land();
			return;
		}
		life++;
		if (wait > 0 && --wait == 0) bSpecial = true;
		SetZ(floorz);
		if (life % 5 == 0)
			A_SpawnParticle(0xFFE080, SPF_FULLBRIGHT, 14, 5, 0, frandom(-10, 10), frandom(-10, 10), frandom(4, 14), 0, 0, frandom(0.6, 1.4), 0, 0, 0, 1.0, 0.07);
		alpha = 0.75 + 0.25 * sin(life * 18);
		if (life >= VrkDisarm.RETURN_TICS || pos.z < floorz - 64) GoBack();
	}

	void Land()
	{
		landed = true;
		scale.x = abs(scale.x);
		SetOrigin(to, true);
		SetZ(floorz);
		A_SetRenderStyle(1.0, STYLE_Translucent);
		for (int k = 0; k < 6; k++)
		{
			let pf = Spawn("VrkPunchPuff", pos + (cos(k * 60) * 14, sin(k * 60) * 14, 4));
			if (pf != null) pf.A_SetScale(0.5);
		}
		VrkB9HintArrow.Over(self, VrkDisarm.RETURN_TICS);
		let p = players[0].mo;
		let dh = VrkDisarmHandler.Get();
		if (dh != null) dh.landed++;
		VrkDisarm.Log(String.Format("landed %s at %.0f %.0f %.0f (%.0f from Vran, floor %.0f, his floor %.0f)", GetDefaultByType(wcls).GetClassName(), pos.x, pos.y, pos.z,
			p != null ? p.Distance2D(self) : -1., floorz, p != null ? p.floorz : 0.));
	}

	// not picked up in time (or out of the level): back in his pocket, not in his hand
	void GoBack()
	{
		let p = players[0].mo;
		if (p == null || p.health <= 0) { if (life > VrkDisarm.RETURN_TICS * 3) Destroy(); return; }
		GiveBack(p, false);
		let dh = VrkDisarmHandler.Get();
		if (dh != null) dh.returned++;
		let dp = VrkDPHandler.Get();
		if (dp != null) dp.Announce(String.Format(StringTable.Localize("$DV32_RETURNED"), GetDefaultByType(wcls).GetTag()), 105, false);
		VrkDisarm.Log(String.Format("returned %s to his pocket after %d s", GetDefaultByType(wcls).GetClassName(), life / 35));
		Destroy();
	}

	// the same weapon, its own ammunition and nothing more (no free rounds from the weapon's AmmoGive)
	void GiveBack(PlayerPawn p, bool equip)
	{
		if (p == null || wcls == null) return;
		let d = GetDefaultByType(wcls);
		Class<Inventory> wa = d.AmmoType1;
		int before = wa != null ? p.CountInv(wa) : 0;
		if (p.FindInventory(wcls) == null) p.GiveInventory(wcls, 1);
		if (wa != null)
		{
			let am = p.FindInventory(wa);
			if (am != null) am.Amount = min(am.MaxAmount, before + (ammoCls == wa ? ammo : 0));
		}
		// back in its old place in the arsenal list (the HUD would otherwise put it last)
		let st = VrkHudHandler.St(p);
		String cls = d.GetClassName();
		if (st != null && slot >= 0 && st.IndexOf(cls) < 0) st.order.Insert(min(slot, int(st.order.Size())), cls);
		// a gun picked back up is not a new gun: hold Vran's GUN line (vrk_barks.zs waits 3 s for it, then lets it go)
		let vh = VrkHandler.Get();
		if (vh != null) vh.vbarkCooldown = max(vh.vbarkCooldown, 260);
		let w = Weapon(p.FindInventory(wcls));
		if (equip && w != null && p.player != null) p.player.PendingWeapon = w;
	}

	override bool TryPickup(in out Actor toucher)
	{
		if (!landed || wait > 0 || toucher == null || toucher.player == null || toucher.health <= 0) return false;
		let p = PlayerPawn(toucher);
		if (p == null) return false;
		GiveBack(p, true);
		let dh = VrkDisarmHandler.Get();
		if (dh != null) dh.picked++;
		VrkDisarm.Log(String.Format("picked up %s after %.1f s on the floor (ammo now %d)", GetDefaultByType(wcls).GetClassName(), life / 35.0,
			GetDefaultByType(wcls).AmmoType1 != null ? p.CountInv(GetDefaultByType(wcls).AmmoType1) : -1));
		GoAwayAndDie();
		return true;
	}

	override String PickupMessage()
	{
		return wcls != null ? String.Format(StringTable.Localize("$DV32_GOTBACK"), GetDefaultByType(wcls).GetTag()) : "";
	}
}

// ================================================================================================= the wind-up flash
// A ring of sparks closing in on the boss for the length of the wind-up (when it reaches him, the swipe comes), and the
// boss flashing bright. Ends early if the move is cancelled (the boss was hurt out of it, or died).
class VrkDisarmTell : Actor
{
	Actor boss;
	VrkDisarmMove mv;
	int t, n;
	Color col;
	bool wasBright;

	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTONAUTOMAP
	}

	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}

	override void Tick()
	{
		if (isFrozen()) return;
		t++;
		bool over = boss == null || boss.health <= 0 || t > n || (mv != null && mv.wind <= 0 && t > 1);
		if (over)
		{
			if (boss != null) boss.bBright = wasBright;
			Destroy();
			return;
		}
		SetOrigin(boss.pos, true);
		boss.bBright = ((t / 3) % 2 == 0) || wasBright;
		double left = 1.0 - double(t) / n;              // the ring closes as the swipe comes
		double r = 22 + 70 * left;
		double h = boss.height;
		for (int k = 0; k < 10; k++)
		{
			double a = k * 36 + t * 9;
			A_SpawnParticle(col, SPF_FULLBRIGHT, 4, 7, 0, cos(a) * r, sin(a) * r, h * 0.55 + sin(a * 2 + t * 20) * 8);
		}
		if (t == n - 4)
		{
			for (int k = 0; k < 16; k++)
			{
				double a = k * 22.5;
				A_SpawnParticle(0xFFFFFF, SPF_FULLBRIGHT, 10, 9, 0, 0, 0, h * 0.55, cos(a) * 5, sin(a) * 5, frandom(-1, 1), 0, 0, 0, 1.0, 0.1);
			}
		}
	}
}

// ================================================================================================= one boss's move
// Make it once (PostBeginPlay or on first use), call Tick() every tic from the boss's Tick, Ready(p) to ask whether to
// start, Begin(p) at the start of the wind-up, Strike(p) when the swipe comes.
class VrkDisarmMove play
{
	Actor boss;
	String barkKey;
	double startRange;       // he starts the wind-up only when Vran is this close
	double reach;            // the swipe lands only this close (stepping back out of it is the answer)
	double force;
	int coolTics;
	int cool;
	int wind;                // tics of wind-up left
	Name stateLabel;         // a boss whose wind-up is a state: leaving it early cancels the move
	Color col;
	bool sightOnly;          // a spell: no height limit, only a clear line
	double lunge;            // at the swipe he steps in this far at most (a man who backs off in the wind-up still gets clear)
	bool live;               // a wind-up under way that has not been broken off: only then does Strike swipe
	int tries, knocks, misses;

	static VrkDisarmMove Make(Actor boss, String bark, double startRange, double reach, double force = 1.0, int coolTics = 35 * 16,
		Name st = 'None', Color col = 0xFFD040, int firstDelay = 35 * 8, double lunge = 0)
	{
		let m = new("VrkDisarmMove");
		m.lunge = lunge;
		m.boss = boss;
		m.barkKey = bark;
		m.startRange = startRange;
		m.reach = reach;
		m.force = force;
		m.coolTics = max(coolTics, 35 * 15);
		m.cool = firstDelay;
		m.stateLabel = st;
		m.col = col;
		let h = VrkDisarmHandler.Get();
		if (h != null) h.moves.Push(m);
		// dv32_test 4 (tests only): the boss has three times its health, so the bot cannot kill it before it has tried
		if (VrkDisarmHandler.TestMode() == 4 && boss != null && boss.health > 0) { boss.A_SetHealth(boss.health * 3); VrkDisarm.Log(String.Format("test: %s has %d health", boss.GetClassName(), boss.health)); }
		return m;
	}

	bool Winding() const { return wind > 0; }

	// tests: why Ready is false (dv32_test prints it every 5 s)
	String Why(PlayerPawn p)
	{
		if (boss == null || boss.health <= 0) return "boss gone";
		if (p == null) return "no Vran";
		if (wind > 0) return "winding";
		if (cool > 0) return String.Format("cooldown %d s", cool / 35);
		if (!VrkDisarmHandler.GapOver()) return "level gap";
		if (!VrkDisarm.Armed(p)) return "no gun or blade in hand";
		if (!VrkDisarm.Allowed(p)) return "not allowed now (scene, switch, tutorial, frozen)";
		double d = boss.Distance2D(p);
		if (d > startRange) return String.Format("too far (%.0f > %.0f)", d, startRange);
		if (!sightOnly && abs(p.pos.z - boss.pos.z) > 64) return "height";
		if (!boss.CheckSight(p)) return "no sight";
		return "ready (waiting for the boss's own moment)";
	}

	// still: false when a state-driven boss has left its wind-up state (hurt out of it): the move is broken off
	void Tick(bool still = true)
	{
		if (cool > 0) cool--;
		if (wind <= 0) return;
		bool gone = boss == null || boss.health <= 0 || !still;
		if (!gone) { let fz = VrkDPStatus(boss.FindInventory("VrkDPStatus")); if (fz != null && fz.frozen > 0) gone = true; }   // iced mid-swing
		if (gone) live = false;
		if (gone) { wind = 0; VrkDisarm.Log(String.Format("%s: the wind-up was broken off", boss != null ? boss.GetClassName() : 'None')); return; }
		wind--;
	}

	bool Ready(PlayerPawn p)
	{
		if (boss == null || boss.health <= 0 || cool > 0 || wind > 0 || p == null) return false;
		if (!VrkDisarmHandler.GapOver()) return false;
		if (!VrkDisarm.Allowed(p)) return false;
		let fz = VrkDPStatus(boss.FindInventory("VrkDPStatus"));
		if (fz != null && fz.frozen > 0) return false;                  // held by the Ice Bolt
		if (boss.Distance2D(p) > startRange) return false;
		if (!sightOnly && abs(p.pos.z - boss.pos.z) > 64) return false;
		return boss.CheckSight(p);
	}

	void Begin(PlayerPawn p, int windTics = VrkDisarm.WIND)
	{
		wind = windTics;
		cool = coolTics;
		live = true;
		tries++;
		VrkDisarmHandler.NoteTry();
		VrkDisarm.Tell(boss, windTics, col, self);
		VrkDisarm.BossBark(boss, barkKey);
		VrkDisarm.Log(String.Format("%s winds up (try %d) %.0f from Vran, who holds %s", boss.GetClassName(), tries,
			p != null ? boss.Distance2D(p) : -1., (p != null && p.player != null && p.player.ReadyWeapon != null) ? p.player.ReadyWeapon.GetClassName() : 'None'));
	}

	// the swipe: true if the weapon went
	bool Strike(PlayerPawn p)
	{
		wind = 0;
		if (!live) return false;                 // broken off (hurt out of it, iced, or never begun): no swipe
		live = false;
		if (boss == null || p == null || p.health <= 0) return false;
		double d = boss.Distance2D(p);
		// the step in: straight at him, never through anything (TryMove), never closer than arm's length
		if (lunge > 0 && d > reach * 0.6)
		{
			double go = min(lunge, d - reach * 0.6);
			Vector2 dir = (p.pos.xy - boss.pos.xy) / max(1.0, d);
			boss.angle = boss.AngleTo(p);
			for (int k = 0; k < 12 && go > 0; k++)
			{
				double s = min(16.0, go);
				if (!boss.TryMove(boss.pos.xy + dir * s, false)) break;
				go -= s;
			}
			d = boss.Distance2D(p);
		}
		bool inReach = d <= reach + p.radius && boss.CheckSight(p) && (sightOnly || abs(p.pos.z - boss.pos.z) <= 64);
		if (!inReach)
		{
			misses++;
			VrkDisarm.Log(String.Format("%s swipe missed: Vran was %.0f away (reach %.0f)", boss.GetClassName(), d, reach));
			return false;
		}
		bool ok = VrkDisarm.Knock(p, boss, force);
		if (ok) knocks++;
		else VrkDisarm.Log(String.Format("%s swipe landed with nothing to knock", boss.GetClassName()));
		return ok;
	}
}

// ================================================================================================= level-wide
class VrkDisarmHandler : EventHandler
{
	int lastTry;
	int knocks, landed, picked, returned;
	int tries0;
	int fetchTics, fetchFails, giveWait;
	bool fetchSaid;
	PlayerPawn flinchPlayer;
	Weapon flinchWeapon;
	int disarmFlinchT;
	bool disarmFlinchOn;
	Array<VrkDisarmMove> moves;      // every boss move made in this level (tests print why each is not ready)

	// The removed arsenal weapon cannot run DoEffect. Animate the replacement
	// fists with dev27's pose, then restore them before another weapon uses it.
	void StartFlinch(PlayerPawn p, Weapon fists)
	{
		flinchPlayer = p;
		flinchWeapon = fists;
		disarmFlinchT = VrkArsenalWeapon.FLINCH_TICS;
		disarmFlinchOn = true;
		VrkDisarm.Log("disarm flinch started on fists");
	}

	void FlinchTick()
	{
		if (!disarmFlinchOn) return;
		let p = flinchPlayer;
		if (p == null || p.player == null)
		{
			disarmFlinchOn = false;
			disarmFlinchT = 0;
			flinchPlayer = null;
			flinchWeapon = null;
			return;
		}
		let psp = p.player.FindPSprite(PSP_WEAPON);
		if (disarmFlinchT <= 0 || p.health <= 0 || p.player.ReadyWeapon != flinchWeapon)
		{
			if (psp != null) VrkArsenalWeapon.FlinchPose(psp, 0);
			disarmFlinchOn = false;
			disarmFlinchT = 0;
			flinchPlayer = null;
			flinchWeapon = null;
			VrkDisarm.Log("disarm flinch reset");
			return;
		}
		int elapsed = VrkArsenalWeapon.FLINCH_TICS - disarmFlinchT;
		double d = elapsed < VrkArsenalWeapon.FLINCH_DOWN
			? (elapsed + 1.0) / VrkArsenalWeapon.FLINCH_DOWN
			: disarmFlinchT / double(VrkArsenalWeapon.FLINCH_TICS - VrkArsenalWeapon.FLINCH_DOWN);
		if (psp != null) VrkArsenalWeapon.FlinchPose(psp, sin(90.0 * d));
		disarmFlinchT--;
	}

	static VrkDisarmHandler Get() { return VrkDisarmHandler(EventHandler.Find("VrkDisarmHandler")); }

	static bool GapOver()
	{
		let h = Get();
		return h == null || h.lastTry <= 0 || level.maptime - h.lastTry >= VrkDisarm.GAP;
	}

	static void NoteTry()
	{
		let h = Get();
		if (h != null) { h.lastTry = max(1, level.maptime); h.tries0++; }
	}

	static int TestMode()
	{
		let cv = CVar.FindCVar("dv32_test");
		return cv != null ? cv.GetInt() : 0;
	}

	override void WorldLoaded(WorldEvent e)
	{
		if (!e.IsSaveGame) { lastTry = 0; knocks = 0; landed = 0; picked = 0; returned = 0; tries0 = 0; moves.Clear(); }
	}

	override void WorldTick()
	{
		FlinchTick();
		int tm = TestMode();
		if (tm <= 0) return;
		let p = players[0].mo;
		if (p == null || p.player == null || p.health <= 0) return;
		if (level.maptime % 700 == 350)
			VrkDisarm.Log(String.Format("count: tries %d knocked %d landed %d picked up %d returned %d (holding %s)", tries0, knocks, landed, picked, returned,
				p.player.ReadyWeapon != null ? p.player.ReadyWeapon.GetClassName() : 'None'));
		if (level.maptime % 175 == 100)
		{
			for (int i = moves.Size() - 1; i >= 0; i--) if (moves[i] == null || moves[i].boss == null || moves[i].boss.health <= 0) moves.Delete(i);
			for (int i = 0; i < moves.Size() && i < 4; i++)
				VrkDisarm.Log(String.Format("why %s: %s", moves[i].boss.GetClassName(), moves[i].Why(p)));
		}
		// the tests run without god mode (some level harnesses turn it on)
		if (p.player.cheats & CF_GODMODE) { p.player.cheats &= ~CF_GODMODE; VrkDisarm.Log("test: god mode off"); }
		let vh = VrkHandler.Get();
		if (vh != null && (vh.SceneOpen() || vh.koKind != 0)) return;
		// The Gathering's harness scene 5 leaves him by the garage: walk him out onto the drive, where the Landlord comes
		let h4 = VrkP4Handler.Get();
		if (h4 != null && level.MapName ~== "MAP04" && h4.stage == VrkP4Handler.S_DRIVE && p.pos.y >= 600 && level.maptime % 35 == 0)
		{
			p.SetOrigin((1320, 560, p.pos.z), false);
			VrkDisarm.Log("test: out onto the drive");
		}
		TestKeepArmed(p);
		if (tm != 3) TestFetch(p);                  // dv32_test 3: nobody fetches it (the 20 s return)
		if (tm >= 2) TestStandGround(p);
	}

	// dv32_test 2: during a wind-up he stands his ground (a player who does not see it coming): the bot, which backs off
	// from anything close, would otherwise step out of every swipe (dv32_test 1 shows those misses)
	Vector3 heldAt;
	int holdTics;
	void TestStandGround(PlayerPawn p)
	{
		bool winding = false;
		for (int i = 0; i < moves.Size(); i++) if (moves[i] != null && moves[i].wind > 0) { winding = true; break; }
		if (winding) { if (holdTics <= 0) { heldAt = p.pos; VrkDisarm.Log("test: he stands his ground for the wind-up"); } holdTics = 4; }
		if (holdTics <= 0) return;
		holdTics--;
		p.SetOrigin(heldAt, true);
		p.vel = (0, 0, 0);
	}

	// dv32_test 1: keep a gun in his hand (the level's own, given if he has none) so a boss has something to knock
	void TestKeepArmed(PlayerPawn p)
	{
		if (level.maptime % 10 != 0 || VrkDisarm.OnFloor() > 0) return;
		Weapon has = null;
		int k = 0;
		for (let it = p.Inv; it != null && k < 512; it = it.Inv) { k++; let w = Weapon(it); if (VrkDisarm.Knockable(w)) { has = w; break; } }
		if (has == null)
		{
			if (giveWait > 0) { giveWait -= 10; return; }
			giveWait = 35 * 3;
			String rule = VrkDPHandler.WpnAllowed(level.MapName);
			static const String guns[] = { "VrkPistol", "VrkShotgun", "VrkNailGun", "VrkSMG", "VrkRifle", "VrkMortar", "VrkChainsaw", "VrkKnife" };
			for (int i = 0; i < 8; i++)
			{
				if (rule != "*" && rule.IndexOf("," .. guns[i] .. ",") < 0) continue;
				Class<Inventory> c = (Class<Inventory>)(guns[i]);
				if (c == null) continue;
				p.GiveInventory(c, 1);
				let w = Weapon(p.FindInventory(c));
				if (w == null) continue;
				if (w.AmmoType1 != null) { let am = p.FindInventory(w.AmmoType1); if (am != null) am.Amount = max(am.Amount, am.MaxAmount / 2); }
				VrkDisarm.Log(String.Format("test: gave %s", guns[i]));
				has = w;
				break;
			}
			if (has == null) return;
		}
		// (over the level harnesses that change weapon every few seconds, e.g. Quebec's NextBotWeapon)
		if (p.player.ReadyWeapon != has && p.player.PendingWeapon != has) p.player.PendingWeapon = has;
	}

	// dv32_test 1: two seconds after a knocked gun lands, walk him to it (a real touch: the same move as walking)
	void TestFetch(PlayerPawn p)
	{
		VrkDisarmedGun g = null;
		let it = ThinkerIterator.Create("VrkDisarmedGun");
		g = VrkDisarmedGun(it.Next());
		if (g == null || !g.landed || g.life < 70) { fetchTics = 0; fetchFails = 0; fetchSaid = false; return; }
		if (fetchFails > 70) return;                             // cannot get there: let it go back by itself
		if (!fetchSaid) { fetchSaid = true; VrkDisarm.Log(String.Format("test: walking to the gun (%.0f away)", p.Distance2D(g))); }
		Vector2 d = g.pos.xy - p.pos.xy;
		double len = d.Length();
		if (len < 1) return;
		Vector2 step = d / len * min(len, 9.0);
		if (!p.TryMove(p.pos.xy + step, false)) fetchFails++;
		p.angle = atan2(d.y, d.x);
	}
}
