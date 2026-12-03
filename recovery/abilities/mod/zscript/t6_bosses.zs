// T6 (dev29): Toronto's two mid-bosses on the way up (MAP06). Both invented. Each move has a tell he can read: a
// line in the boss's box, a glowing wind-up, and red rings on the floor where it will land; after the big move the
// boss is open for a moment (the yellow words at the top say so). The tower (t6_tower.zs) starts them, calls their
// help at half health, watches them (A1) and puts them back after a knock-out a fifth weaker every second time.
//   Floor 1, the newsroom: the Chief Sub-Editor (900). Kill your darlings: a fan of three red strikes. Strike that: a
//     row of red rings across where he stands, then they burst; after it she caps her red pen (open, half again damage).
//   Floor 2, Accounts: the Comptroller (1,700). Ledgers lobbed in threes that burst. The Audit: a red ring under him,
//     then a column of figures lands there; after it he reconciles (open, half again damage).

class VrkT6Boss : VrkT6Foe
{
	int coolA, coolB;     // the small move, the big move
	int openTics;         // after the big move: open (half again damage)
	int tellKind;         // 0 none, 1 the small move winding up, 2 the big move winding up (for the words on screen)
	String nameKey;

	Default
	{
		+BOSS
		+NOFEAR
		+DONTTHRUST
		Mass 1000;
		PainChance 16;
		Radius 20;
		Height 64;
		Speed 9;
		Scale 0.62;
		MinMissileChance 80;
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || (isFrozen() || VrkTKGrip.Held(self)) || health <= 0) return;
		if (coolA > 0) coolA--;
		if (coolB > 0) coolB--;
		if (openTics > 0) openTics--;
	}

	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (openTics > 0 && !(flags & DMG_FORCED)) damage = damage * 3 / 2;
		return Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
	}

	clearscope bool IsOpen() const { return openTics > 0 && health > 0; }

	// back at his place after a knock-out, a fifth weaker for every second one (never under 40 %)
	void ResetFor(int deaths, Vector3 home)
	{
		double f = max(0.4, 1.0 - 0.2 * (deaths / 2));
		A_SetHealth(max(1, int(SpawnHealth() * f)));
		SetOrigin(home, false);
		ClearInterpolation();
		target = players[0].mo;
		coolA = 70; coolB = 35 * 6; openTics = 0; tellKind = 0;
		SetStateLabel("See");
	}

	// the big moves pick where he is now and choose
	void A_T6BossChase()
	{
		tellKind = 0;
		if (target != null && target.health > 0 && CheckSight(target))
		{
			double d = Distance2D(target);
			if (coolB <= 0 && d < 800) { SetStateLabel("Big"); return; }
			if (coolA <= 0 && d < 900 && d > 90) { SetStateLabel("Small"); return; }
		}
		A_Chase();
	}

	void BossSay(String key, bool important = true)
	{
		let vh = VrkHandler.Get();
		if (vh != null) vh.Bark(key, important, self);
	}
}

// ---------------------------------------------------------------- floor 1: the Chief Sub-Editor
class VrkT6ChiefSub : VrkT6Boss
{
	Default { Health 900; Tag "$T6_TAG_CHIEF"; Obituary "$T6_OB_CHIEF"; }
	override void PostBeginPlay() { Super.PostBeginPlay(); nameKey = "$T6_BOSS_CHIEF"; coolA = 60; coolB = 35 * 5; }

	// Kill your darlings: five red strikes in a fan
	void A_CSFan()
	{
		for (int i = -1; i <= 1; i++) T6Throw("VrkT6Strike", i * 10);
	}

	// Strike that: a row of rings across the room through where he stands, at right angles to her line to him
	void A_CSStrikeLine()
	{
		if (target == null) return;
		Vector2 at = target.pos.xy;
		double a = AngleTo(target) + 90;
		for (int i = -4; i <= 4; i++)
		{
			Vector2 m = at + (cos(a), sin(a)) * (i * 58);
			Sector s = Level.PointInSector(m);
			if (s == null) continue;
			double fz = s.floorplane.ZAtPoint(m);
			if (abs(fz - target.floorz) > 24) continue;
			VrkT6Mark.Put(m, fz, 42, 14, 36, self);
		}
	}

	States
	{
	Spawn:
		T6CS A 10 A_Look;
		T6CS B 10 A_Look;
		Loop;
	See:
		T6CS AABB 3 A_T6BossChase;
		Loop;
	Small:
		T6CS C 0 { tellKind = 1; coolA = 35 * 4 + 10; if (random(0, 2) == 0) BossSay("$T6_CS_DARLINGS", false); }
		T6CS C 22 Bright A_FaceTarget;
		T6CS C 4 Bright A_CSFan;
		T6CS A 12 { tellKind = 0; }
		Goto See;
	Big:
		T6CS C 0 { tellKind = 2; coolB = 35 * 9; BossSay("$T6_CS_STRIKE"); A_CSStrikeLine(); }
		T6CS C 42 Bright A_FaceTarget;
		T6CS C 0 { tellKind = 0; openTics = 35 * 2 + 20; }
		T6CS D 90;                                   // capping her red pen: open
		Goto See;
	Melee:
		T6CS C 10 A_FaceTarget;
		T6CS C 6 A_DPHit(6, 10);
		T6CS A 10;
		Goto See;
	Pain:
		T6CS D 4;
		Goto See;
	Death:
		T6CS E 5 { BossSay("$T6_CS_DIE"); }
		T6CS F 5 A_Scream;
		T6CS G 5 A_NoBlocking;
		T6CS H 5;
		T6CS I -1;
		Stop;
	}
}

// ---------------------------------------------------------------- floor 2: the Comptroller
class VrkT6Comptroller : VrkT6Boss
{
	Default { Health 1700; Speed 7; Radius 24; Tag "$T6_TAG_COMP"; Obituary "$T6_OB_COMP"; }
	override void PostBeginPlay() { Super.PostBeginPlay(); nameKey = "$T6_BOSS_COMP"; coolA = 70; coolB = 35 * 6; }

	// three ledgers, lobbed
	void A_CMLedgers()
	{
		for (int i = -1; i <= 1; i++) T6Throw("VrkT6Ledger", i * 14, 4.5);
	}

	// the Audit: a wide ring under him; the figures land on it
	void A_CMAudit()
	{
		if (target == null) return;
		VrkT6Mark.Put(target.pos.xy, target.floorz, 48, 20, 70, self);
	}

	States
	{
	Spawn:
		T6CM A 10 A_Look;
		T6CM B 10 A_Look;
		Loop;
	See:
		T6CM AABB 4 A_T6BossChase;
		Loop;
	Small:
		T6CM C 0 { tellKind = 1; coolA = 35 * 3 + 17; if (random(0, 2) == 0) BossSay("$T6_CM_LEDGER", false); }
		T6CM C 20 Bright A_FaceTarget;
		T6CM C 5 Bright A_CMLedgers;
		T6CM A 12 { tellKind = 0; }
		Goto See;
	Big:
		T6CM C 0 { tellKind = 2; coolB = 35 * 8; BossSay("$T6_CM_AUDIT"); A_CMAudit(); }
		T6CM C 48 Bright A_FaceTarget;
		T6CM C 0 { tellKind = 0; openTics = 35 * 2 + 30; }
		T6CM D 100;                                  // reconciling: open
		Goto See;
	Melee:
		T6CM C 12 A_FaceTarget;
		T6CM C 6 A_DPHit(9, 14);
		T6CM A 12;
		Goto See;
	Pain:
		T6CM D 4;
		Goto See;
	Death:
		T6CM E 5 { BossSay("$T6_CM_DIE"); }
		T6CM F 5 A_Scream;
		T6CM G 5 A_NoBlocking;
		T6CM H 5;
		T6CM I -1;
		Stop;
	}
}
