// The Doom pass (dev12; DESIGN_COMBAT.md sections 1 and 6): arenas. VrkHorde spawns waves of enemies into a play area
// with at most 24 alive at once (the game runs on a laptop graphics chip in a browser), counts what is left, drops
// what the dead carry, and keeps the shared anti-soft-lock watchdog's rules (zscript/vrk_watch.zs) over its own list,
// so it works for ANY enemy class, not only VrkCrowd.
//
// HOW A LEVEL USES IT (all play scope; keep the returned object in your chapter or handler):
//   let hd = VrkHorde.Start("co-working floor", (128, 1456), (768, 2240));   // name, play-area corners [, cap 24]
//   hd.Add("VrkFoeThug", 12).Add("VrkFoePistol", 6).Add("VrkFoeSMG", 6);    // waves, in order
//   hd.Spot((300, 1500)).Spot((700, 2200));                                // optional spawn points (else random
//                                                                          // free points in the area, away from Vran)
//   hd.gap = 70;  hd.drops = true;  hd.fog = true;                         // optional: tics between waves, drops,
//                                                                          // the teleport flash
//   ... every tic:  if (hd.Done()) { open the door }   or read hd.Left() for the objective line
//   hd.StopAll() takes every one still up away (a checkpoint restart), then Start a new one.
// A horde ticks by itself (it is a Thinker): nothing to call each tic. It pauses while a scene, card or knock-out
// is up. VrkHorde.Start also gives the Correction its charges back (one arena, one to three Corrections).
// Prints: VRKHORDE <name> start / wave n / done (killed k in s seconds); the watchdog prints VRKWATCH lines.

class VrkHorde : Thinker
{
	String name;
	Vector2 lo, hi;
	int cap;
	Array<Class<Actor> > waveCls;
	Array<int> waveN;
	Array<double> spotX, spotY;
	Array<Actor> crowd;
	Array<Actor> bodies;   // the dead of this arena: the oldest go once there are more than 24 (the laptop)
	Array<Actor> turnedUp; // turned for ever by The Word: off the count, but still on the cap
	int wave;              // the wave being spawned
	int waveLeft;          // still to spawn in it
	int gap;               // tics between waves (a wave starts when the last is all spawned and few of it are up)
	int gapTics;
	int spawnEvery;        // tics between two spawns
	int spawnTics;
	bool drops;
	bool fog;
	int killed, spawned, total;
	int startTic, doneTic;
	bool isDone, stopped;
	int fightId;           // VrkCrowd.fight for any crowd spawned (so the level's own watch can count them too)
	int spotCursor;
	VrkWatch watch;
	int quiet, away, empty, quietFires, lastSum;

	static VrkHorde Start(String name, Vector2 lo, Vector2 hi, int cap = 24)
	{
		let h = new("VrkHorde");
		h.name = name;
		h.lo = (min(lo.x, hi.x), min(lo.y, hi.y));
		h.hi = (max(lo.x, hi.x), max(lo.y, hi.y));
		h.cap = clamp(cap, 1, 24);
		h.gap = 70;
		h.spawnEvery = 5;
		h.drops = true;
		h.fog = true;
		h.wave = -1;
		h.lastSum = -1;
		h.startTic = level.maptime;
		h.fightId = 900 + random(0, 99);
		h.watch = VrkWatch.Make(name);
		if (players[0].mo != null) VrkSpells.NewArena(players[0].mo);
		Console.PrintfEx(PRINT_NONOTIFY, "VRKHORDE %s start (cap %d)", name, h.cap);
		return h;
	}

	VrkHorde Add(Class<Actor> cls, int count)
	{
		if (cls != null && count > 0) { waveCls.Push(cls); waveN.Push(count); total += count; }
		return self;
	}

	VrkHorde Spot(Vector2 at)
	{
		spotX.Push(at.x); spotY.Push(at.y);
		return self;
	}

	// what the objective shows: alive plus still to come
	clearscope int Left() const
	{
		int up = 0;
		for (int i = 0; i < crowd.Size(); i++) if (crowd[i] != null && crowd[i].health > 0 && !Resolved(crowd[i])) up++;
		return up + (total - spawned);
	}
	clearscope bool Done() const { return isDone; }
	clearscope int Alive() const { return crowd.Size(); }

	// turned for ever by The Word (rank III): on his side now, so not counted against him
	static clearscope bool Resolved(Actor a)
	{
		let s = VrkDPStatus(a.FindInventory("VrkDPStatus"));
		return s != null && s.turned < 0;
	}

	void StopAll()
	{
		for (int i = 0; i < crowd.Size(); i++) if (crowd[i] != null && crowd[i].health > 0) crowd[i].Destroy();
		crowd.Clear();
		stopped = true;
		Destroy();
	}

	override void Tick()
	{
		if (isDone || stopped) return;
		let p = players[0].mo;
		if (p == null) return;
		let vh = VrkHandler.Get();
		bool busy = (vh != null && vh.SceneOpen()) || level.isFrozen();
		if (busy) return;
		// prune the dead (and those removed by the level)
		for (int i = crowd.Size() - 1; i >= 0; i--)
		{
			Actor a = crowd[i];
			if (a == null || a.health <= 0) { crowd.Delete(i); killed++; if (a != null) Body(a); continue; }
			if (Resolved(a)) { crowd.Delete(i); killed++; turnedUp.Push(a); }
		}
		for (int i = turnedUp.Size() - 1; i >= 0; i--)
		{
			Actor a = turnedUp[i];
			if (a == null || a.health <= 0) { turnedUp.Delete(i); if (a != null) Body(a); }
		}
		Spawner(p);
		WatchTick(p);
		if (spawned >= total && crowd.Size() == 0)
		{
			isDone = true;
			doneTic = level.maptime;
			Console.PrintfEx(PRINT_NONOTIFY, "VRKHORDE %s done (killed %d in %d s)", name, killed, (doneTic - startTic) / 35);
		}
	}

	void Spawner(PlayerPawn p)
	{
		if (spawnTics > 0) { spawnTics--; return; }
		if (wave < 0 || waveLeft <= 0)
		{
			// the next wave: when this one is all out and few of it are still up (or after the gap)
			if (wave + 1 >= waveCls.Size()) return;
			if (wave >= 0 && crowd.Size() > cap / 4 && gapTics < gap * 4) { gapTics++; return; }
			if (wave >= 0 && gapTics < gap) { gapTics++; return; }
			wave++;
			waveLeft = waveN[wave];
			gapTics = 0;
			Console.PrintfEx(PRINT_NONOTIFY, "VRKHORDE %s wave %d: %d %s", name, wave + 1, waveLeft, waveCls[wave].GetClassName());
		}
		if (crowd.Size() + turnedUp.Size() >= cap) return;
		Class<Actor> cls = waveCls[wave];
		Actor mo = Place(cls, p);
		spawnTics = spawnEvery;
		if (mo == null) return;               // no free place this tic: try again shortly
		waveLeft--;
		spawned++;
		crowd.Push(mo);
		mo.target = p;
		mo.bAmbush = false;
		mo.bDormant = false;
		if (mo.bIsMonster) mo.SetStateLabel("See");
		let c = VrkCrowd(mo);
		if (c != null) c.fight = fightId;
		if (!drops) mo.GiveInventory("VrkDPNoDrop", 1);
		if (fog) Actor.Spawn("VrkSpawnFlash", mo.pos);
	}

	// a body: b9 (playtest five A11, Chris: "their body lies on the floor still, they don't disappear"): bodies stay for
	// the rest of the level; once its death frames end a body stops thinking (VrkB9Input), so hundreds cost little.
	void Body(Actor a)
	{
		bodies.Push(a);
	}

	// a free place: a spawn point away from him, else a random point in the area out of his reach (eight tries)
	Actor Place(Class<Actor> cls, PlayerPawn p)
	{
		for (int t = 0; t < 8; t++)
		{
			Vector2 at;
			if (spotX.Size() > 0)
			{
				int si = spotCursor % spotX.Size();
				at = (spotX[si] + frandom(-24, 24), spotY[si] + frandom(-24, 24));
				spotCursor++;
			}
			else at = (frandom(lo.x + 32, hi.x - 32), frandom(lo.y + 32, hi.y - 32));
			if ((at - p.pos.xy).Length() < 260 && t < 6) continue;
			Sector s = Level.PointInSector(at);
			if (s == null) continue;
			double fz = s.floorplane.ZAtPoint(at);
			if (abs(fz - p.floorz) > 160) continue;
			let mo = Actor.Spawn(cls, (at.x, at.y, fz));
			if (mo == null) continue;
			if (!mo.TestMobjLocation()) { mo.Destroy(); continue; }
			mo.angle = mo.AngleTo(p);
			return mo;
		}
		return null;
	}

	// The shared watchdog's fight rules (VrkWatch.FightTick), over this horde's own list.
	void WatchTick(PlayerPawn p)
	{
		int left = Left();
		if (left <= 0) { quiet = 0; away = 0; empty = 0; return; }
		int sum = p.health, outN = 0;
		for (int i = 0; i < crowd.Size(); i++)
		{
			Actor a = crowd[i];
			if (a == null) continue;
			sum += a.health;
			if (!VrkWatch.InBox(a.pos.xy, lo, hi) || abs(a.pos.z - p.pos.z) > 96) outN++;
		}
		if (sum != lastSum) { if (lastSum >= 0 && quiet > 35) quietFires = 0; lastSum = sum; quiet = 0; }
		else quiet++;
		away = outN > 0 ? away + 1 : 0;
		bool waiting = crowd.Size() == 0 && spawned < total;     // between waves is not "nobody up"
		empty = (crowd.Size() == 0 && !waiting) ? empty + 1 : 0;
		if (empty >= VrkWatch.EMPTY_FIGHT)
		{
			empty = 0;
			VrkWatch.Say(String.Format("%s: the count says %d left and nobody is up: complete", name, left));
			Complete();
			return;
		}
		if (away >= VrkWatch.AWAY_FIGHT)
		{
			away = 0;
			int n = Bring(p, false);
			VrkWatch.Say(String.Format("%s: %d of %d were outside the arena: brought %d to the player", name, outN, crowd.Size(), n));
			return;
		}
		if (quiet >= VrkWatch.QUIET_FIGHT)
		{
			quiet = 0;
			quietFires++;
			if (quietFires >= 3)
			{
				VrkWatch.Say(String.Format("%s: 20 s with no hit a third time (%d left): complete", name, left));
				Complete();
				return;
			}
			int n = Bring(p, true);
			VrkWatch.Say(String.Format("%s: 20 s with no hit (%d left, %d up): brought or woke %d", name, left, crowd.Size(), n));
		}
	}

	int Bring(PlayerPawn p, bool all)
	{
		int n = 0, k = 0;
		for (int i = 0; i < crowd.Size(); i++)
		{
			Actor c = crowd[i];
			if (c == null || c.health <= 0) continue;
			bool outside = !VrkWatch.InBox(c.pos.xy, lo, hi) || abs(c.pos.z - p.pos.z) > 96;
			bool move = outside || (all && (c.Distance2D(p) > 500 || !c.CheckSight(p)));
			if (move) { if (VrkWatch.PlaceNear(c, p, lo, hi, k)) k++; else continue; }
			c.bDormant = false;
			if (!Resolved(c)) { c.bFriendly = false; c.target = p; }
			if (c.bIsMonster) c.SetStateLabel("See");
			n++;
		}
		return n;
	}

	// the watchdog's last word: whoever is left goes, and the arena is over
	void Complete()
	{
		for (int i = 0; i < crowd.Size(); i++) if (crowd[i] != null && crowd[i].health > 0) crowd[i].DamageMobj(null, null, crowd[i].health + 100, 'Massacre', DMG_FORCED);
		crowd.Clear();
		spawned = total;
		killed = total;
		isDone = true;
		doneTic = level.maptime;
		Console.PrintfEx(PRINT_NONOTIFY, "VRKHORDE %s done by the watchdog", name);
	}
}

class VrkDPNoDrop : Inventory
{
	Default
	{
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
	}
}

class VrkSpawnFlash : Actor
{
	Default
	{
		+NOINTERACTION
		+FORCEXYBILLBOARD
		+BRIGHT
		RenderStyle "Add";
		Alpha 0.7;
		Scale 0.6;
	}
	States
	{
	Spawn:
		DPCR A 3;
		DPCR B 3;
		DPCR C 4 A_FadeOut(0.3);
		Stop;
	}
}

// ================================================================= stand-in enemies for arenas (and the test arena)
// They die (the Doom pass: enemies die; knock-out stars stay in the cinema), bleed, and drop what they carry.
// Sprites: A walk_a, B walk_b, C attack (8 angles); D pain, E..I down 1..5 (the crowd's frame letters). The pictures
// are the cut SECURITY_* / GUARD_* sheets until PMGUARD_*, TOWERSEC_*, RIOTCOP_* are drawn (dev12/ART_NEEDED.md).
class VrkFoe : Actor
{
	Default
	{
		Health 45;
		Radius 16;
		Height 56;
		Mass 100;
		Speed 9;
		PainChance 140;
		Monster;
		+FLOORCLIP
		+FORCEXYBILLBOARD
		Species "VrkFoe";
		Scale 0.5;
		MeleeRange 56;
		MaxStepHeight 24;
		BloodType "VrkBlood";
		SeeSound "grunt/sight";
		PainSound "grunt/pain";
		DeathSound "grunt/death";
		ActiveSound "grunt/active";
		Obituary "$DP_OB_FOE";
	}

	// a punch or a baton: the hit lands only if he is still in reach
	void A_DPHit(int lo, int hi)
	{
		if (target == null) return;
		A_StartSound("skeleton/swing", CHAN_WEAPON);
		if (Distance2D(target) > MeleeRange + target.radius + 10 || abs(target.pos.z - pos.z) > 48) return;
		if (target != null && target.player != null && !VrkB9Balance.MayStrike(self)) return;   // BAL (dev25) 1: the melee budget (over it, he swings and misses)
		target.DamageMobj(self, self, random(lo, hi), 'Melee');
	}
}

// the thug: fists, fast, comes in numbers (the cinema Lad's pictures)
class VrkFoeThug : VrkFoe
{
	Default
	{
		Health 40;
		Speed 11;
		PainChance 180;
		Tag "$DP_TAG_THUG";
	}
	States
	{
	Spawn:
		LADS A 10 A_Look;
		LADS B 10 A_Look;
		Loop;
	See:
		LADS AABB 3 { if (!VrkEnemyTactics.Step(self,1)) A_Chase(); }
		Loop;
	Melee:
		LADS C 8 A_FaceTarget;
		LADS C 6 A_DPHit(4, 8);
		LADS A 8;
		Goto See;
	Pain:
		LADS D 3;
		LADS D 3 A_Pain;
		Goto See;
	Death:
		LADS E 4;
		LADS F 4 A_Scream;
		LADS G 4 A_NoBlocking;
		LADS H 4;
		LADS I -1;
		Stop;
	}
}

// the protection officer (pistol): keeps his distance and shoots
class VrkFoePistol : VrkFoe
{
	Default
	{
		Health 50;
		Speed 8;
		DropItem "VrkPistol", 96;
		DropItem "VrkBullets", 128;
		Tag "$DP_TAG_FOEPISTOL";
	}
	States
	{
	Spawn:
		DPFP A 10 A_Look;
		DPFP B 10 A_Look;
		Loop;
	See:
		DPFP AABB 3 A_Chase;
		Loop;
	Missile:
		DPFP C 10 A_FaceTarget;
		DPFP C 4 Bright { VrkArsenal.EnemyFire(self, VrkArsenal.W_PISTOL); }
		DPFP C 12 A_FaceTarget;
		DPFP C 4 Bright { VrkArsenal.EnemyFire(self, VrkArsenal.W_PISTOL); }
		DPFP A 10;
		Goto See;
	Pain:
		DPFP D 3;
		DPFP D 3 A_Pain;
		Goto See;
	Death:
		DPFP E 4;
		DPFP F 4 A_Scream;
		DPFP G 4 A_NoBlocking;
		DPFP H 4;
		DPFP I -1;
		Stop;
	}
}

// tower security (submachine gun): short bursts
class VrkFoeSMG : VrkFoe
{
	Default
	{
		Health 60;
		Speed 8;
		DropItem "VrkSMG", 64;
		DropItem "VrkBullets", 160;
		Tag "$DP_TAG_FOESMG";
	}
	States
	{
	Spawn:
		DPFM A 10 A_Look;
		DPFM B 10 A_Look;
		Loop;
	See:
		DPFM AABB 3 A_Chase;
		Loop;
	Missile:
		DPFM C 12 A_FaceTarget;
		DPFM C 3 Bright { VrkArsenal.EnemyFire(self, VrkArsenal.W_SMG); }
		DPFM C 3 Bright { VrkArsenal.EnemyFire(self, VrkArsenal.W_SMG); }
		DPFM C 3 Bright { VrkArsenal.EnemyFire(self, VrkArsenal.W_SMG); }
		DPFM C 3 Bright { VrkArsenal.EnemyFire(self, VrkArsenal.W_SMG); }
		DPFM A 16;
		Goto See;
	Pain:
		DPFM D 3;
		DPFM D 3 A_Pain;
		Goto See;
	Death:
		DPFM E 4;
		DPFM F 4 A_Scream;
		DPFM G 4 A_NoBlocking;
		DPFM H 4;
		DPFM I -1;
		Stop;
	}
}

// the riot police officer: shield and baton, tougher, slower
class VrkFoeRiot : VrkFoe
{
	Default
	{
		Health 90;
		Speed 7;
		PainChance 60;
		Mass 200;
		Tag "$DP_TAG_FOERIOT";
	}
	States
	{
	Spawn:
		DPFR A 10 A_Look;
		DPFR B 10 A_Look;
		Loop;
	See:
		DPFR AABB 4 A_Chase;
		Loop;
	Melee:
		DPFR C 10 A_FaceTarget;
		DPFR C 6 A_DPHit(8, 14);
		DPFR A 10;
		Goto See;
	Pain:
		DPFR D 4;
		DPFR D 4 A_Pain;
		Goto See;
	Death:
		DPFR E 4;
		DPFR F 4 A_Scream;
		DPFR G 4 A_NoBlocking;
		DPFR H 4;
		DPFR I -1;
		Stop;
	}
}
