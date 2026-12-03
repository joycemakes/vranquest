// T6 (dev29): Toronto's crowd-and-boss pass (MAP06). The magazine tower's staff come at him in crowds, floor after floor.
// Everyone here is invented. They die (the Doom pass): VrkFoe's blood and drops, the shared arena (VrkB7Arena /
// VrkHorde) and its watchdog. Pictures: tools/build_t6_assets.py, existing drawn sheets only (A walk_a, B walk_b,
// C attack in eight angles; D pain, E..I falling with blood).
// No loop here can run on: every search is one iterator or a fixed count.

class VrkT6Foe : VrkFoe
{
	String greetKey;      // their line when they first see him (in their own box; the tower's lines from language.p5)
	bool greeted;
	bool goingHome;       // Lexie's Broadcast: they stop, turn and walk off home
	int homeTics;

	Default
	{
		Health 50;
		Speed 9;
		PainChance 140;
		Species "VrkT6";
		+THRUSPECIES
		Obituary "$T6_OB_FOE";
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || (isFrozen() || VrkTKGrip.Held(self)) || health <= 0 || goingHome) return;
		if (!greeted && greetKey.Length() > 0 && (level.maptime + int(pos.x)) % 10 == 0 && target != null && target.player != null
			&& Distance2D(target) < 520 && CheckSight(target))
		{
			greeted = true;
			let vh = VrkHandler.Get();
			if (vh != null) vh.Bark(greetKey, false, self);
		}
	}

	// a thrown thing at his chest, angOff degrees off the line, lifted by up
	Actor T6Throw(Class<Actor> what, double angOff = 0, double up = 0)
	{
		if (target == null) return null;
		A_FaceTarget();
		let m = A_SpawnProjectile(what, 36, 0, angOff);
		if (m != null && up != 0) m.vel.z += up;
		return m;
	}

	void GoHome()
	{
		if (health <= 0 || goingHome) return;
		goingHome = true;
		bFriendly = true;
		target = null;
		bShootable = false;
		bSolid = false;
		homeTics = 0;
		SetStateLabel("Home");
	}

	void A_T6Home()
	{
		homeTics++;
		let p = players[0].mo;
		double a = p != null ? p.AngleTo(self) : angle;
		angle = a;
		TryMove(pos.xy + (cos(a), sin(a)) * 5, false);
		if (homeTics > 40) alpha = max(0.0, alpha - 0.05);
		if (homeTics > 62) { ClearCounters(); Destroy(); }
	}

	States
	{
	Home:
		"####" A 4 A_T6Home;
		"####" B 4 A_T6Home;
		Loop;
	}
}

// interns: many, fast, weak; a shove and a slap. Lexie's Broadcast sends every one of them home.
class VrkT6Intern : VrkT6Foe
{
	Default { Health 30; Speed 12; PainChance 200; MeleeRange 48; Tag "$T6_TAG_INTERN"; }
	override void PostBeginPlay() { Super.PostBeginPlay(); greetKey = "$T6_INTERN_1"; }
	States
	{
	Spawn:
		T6IN A 10 A_Look;
		T6IN B 10 A_Look;
		Loop;
	See:
		T6IN AABB 2 { if (!VrkEnemyTactics.Step(self,1)) A_Chase(); }
		Loop;
	Melee:
		T6IN C 10 A_FaceTarget;
		T6IN C 5 { A_DPHit(2, 4); if (target && Distance2D(target) < 90) target.Thrust(3, AngleTo(target)); }
		T6IN A 20;
		Goto See;
	Pain:
		T6IN D 2;
		T6IN D 2 A_Pain;
		Goto See;
	Death:
		T6IN E 3;
		T6IN F 3 A_Scream;
		T6IN G 3 A_NoBlocking;
		T6IN H 3;
		T6IN I -1;
		Stop;
	}
}

// sub-editors with red pens: they strike out from across the room
class VrkT6SubEditor : VrkT6Foe
{
	Default { Health 50; Speed 8; MinMissileChance 120; MeleeRange 52; Tag "$T6_TAG_SUBED"; }
	override void PostBeginPlay() { Super.PostBeginPlay(); greetKey = "$P5_SUB_1"; }
	States
	{
	Spawn:
		T6SE A 10 A_Look;
		T6SE B 10 A_Look;
		Loop;
	See:
		T6SE AABB 3 { if (!VrkEnemyTactics.Step(self,3)) A_Chase(); }
		Loop;
	Missile:
		T6SE C 14 A_FaceTarget;
		T6SE C 4 Bright { T6Throw("VrkT6Strike"); }
		T6SE A 18;
		Goto See;
	Melee:
		T6SE C 12 A_FaceTarget;
		T6SE C 6 A_DPHit(3, 6);
		T6SE A 16;
		Goto See;
	TacticsThrow:
		T6SE C 28 A_FaceTarget;
		T6SE C 1 { VrkEnemyTactics.Parcel(self,true); }
		T6SE A 21;
		Goto See;
	TacticsPlant:
		T6SE C 28 A_FaceTarget;
		T6SE C 1 { VrkEnemyTactics.Parcel(self,false); }
		T6SE A 21;
		Goto See;
	Pain:
		T6SE D 3;
		T6SE D 3 A_Pain;
		Goto See;
	Death:
		T6SE E 4;
		T6SE F 4 A_Scream;
		T6SE G 4 A_NoBlocking;
		T6SE H 4;
		T6SE I -1;
		Stop;
	}
}

// security in blazers: a heavy hand and a shove; they carry shotgun shells (the shotgun is found on floor 2)
class VrkT6Security : VrkT6Foe
{
	Default { Health 65; Speed 9; MeleeRange 60; Mass 160; Tag "$T6_TAG_SECURITY"; DropItem "VrkShells", 110; }
	override void PostBeginPlay() { Super.PostBeginPlay(); greetKey = "$P5_SEC_1"; }
	States
	{
	Spawn:
		T6SC A 10 A_Look;
		T6SC B 10 A_Look;
		Loop;
	See:
		T6SC AABB 3 A_Chase;
		Loop;
	Melee:
		T6SC C 12 A_FaceTarget;
		T6SC C 6 { A_DPHit(6, 10); if (target && Distance2D(target) < 100) target.Thrust(7, AngleTo(target)); }
		T6SC A 14;
		Goto See;
	Pain:
		T6SC D 3;
		T6SC D 3 A_Pain;
		Goto See;
	Death:
		T6SC E 4;
		T6SC F 4 A_Scream;
		T6SC G 4 A_NoBlocking;
		T6SC H 4;
		T6SC I -1;
		Stop;
	}
}

// staff writers: they throw rolled-up copies of the magazine
class VrkT6Writer : VrkT6Foe
{
	Default { Health 50; Speed 9; MinMissileChance 140; Tag "$T6_TAG_WRITER"; }
	override void PostBeginPlay() { Super.PostBeginPlay(); greetKey = "$T6_WRITER_1"; }
	States
	{
	Spawn:
		T6WR A 10 A_Look;
		T6WR B 10 A_Look;
		Loop;
	See:
		T6WR AABB 3 A_Chase;
		Loop;
	Missile:
		T6WR C 14 A_FaceTarget;
		T6WR C 5 { T6Throw("VrkT6Magazine", 0, 2.5); }
		T6WR A 20;
		Goto See;
	Melee:
		T6WR C 12 A_FaceTarget;
		T6WR C 6 A_DPHit(3, 5);
		T6WR A 16;
		Goto See;
	Pain:
		T6WR D 3;
		T6WR D 3 A_Pain;
		Goto See;
	Death:
		T6WR E 4;
		T6WR F 4 A_Scream;
		T6WR G 4 A_NoBlocking;
		T6WR H 4;
		T6WR I -1;
		Stop;
	}
}

// fact-checkers: Cynics. The Mind Beam goes straight through them until he holds this floor's piece of the Letter or
// has shown them something true (E). Guns, blades and the other spells work as usual.
class VrkT6FactChecker : VrkT6Foe
{
	bool curious;
	Default { Health 55; Speed 8; MeleeRange 56; Tag "$T6_TAG_FACT"; }
	override void PostBeginPlay() { Super.PostBeginPlay(); greetKey = "$P5_FACT_1"; }

	bool Shown()
	{
		if (curious) return true;
		let t = VrkT6Tower.Get();
		return t != null && t.HoldsThisFloorsPiece();
	}

	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if ((mod == 'VrkBeam' || mod == 'P5Beam') && !(flags & DMG_FORCED) && !Shown())
		{
			let t = VrkT6Tower.Get();
			if (t != null) t.CynicBeam(self);
			return 0;
		}
		return Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
	}

	void MakeCurious()
	{
		if (curious || health <= 0) return;
		curious = true;
		SetStateLabel("Curious");
	}

	States
	{
	Spawn:
		T6FK A 10 A_Look;
		T6FK B 10 A_Look;
		Loop;
	See:
		T6FK AABB 3 A_Chase;
		Loop;
	Melee:
		T6FK C 14 A_FaceTarget;
		T6FK C 6 A_DPHit(4, 7);
		T6FK A 16;
		Goto See;
	Curious:
		T6FK A 140 A_FaceTarget;           // five seconds leaning in, listening: then back at him, but the beam works now
		Goto See;
	Pain:
		T6FK D 3;
		T6FK D 3 A_Pain;
		Goto See;
	Death:
		T6FK E 4;
		T6FK F 4 A_Scream;
		T6FK G 4 A_NoBlocking;
		T6FK H 4;
		T6FK I -1;
		Stop;
	}
}

// ---------------------------------------------------------------- what they throw
class VrkT6Strike : Actor
{
	Default
	{
		Radius 6;
		Height 8;
		Speed 16;
		Projectile;
		DamageFunction (random(3, 6));
		+FORCEXYBILLBOARD
		+BRIGHT
		Scale 0.55;
	}
	States
	{
	Spawn:
		T6RS ABCD 2;
		Loop;
	Death:
		T6RS D 4 A_FadeOut(0.3);
		Wait;
	}
}

class VrkT6Magazine : Actor
{
	Default
	{
		Radius 8;
		Height 10;
		Speed 13;
		Projectile;
		-NOGRAVITY
		Gravity 0.22;
		DamageFunction (random(5, 8));
		+FORCEXYBILLBOARD
		Scale 0.45;
	}
	States
	{
	Spawn:
		T6MG ABCD 3;                       // spinning end over end (FX_TOWER mag1-4)
		Loop;
	Death:
		T6MG A 3 A_FadeOut(0.25);
		Wait;
	}
}

// the Comptroller's ledgers: lobbed; they burst where they land
class VrkT6Ledger : Actor
{
	Default
	{
		Radius 10;
		Height 12;
		Speed 11;
		Projectile;
		-NOGRAVITY
		Gravity 0.35;
		DamageFunction (random(6, 9));
		+FORCEXYBILLBOARD
		Scale 0.7;
	}
	States
	{
	Spawn:
		T6LG ABCD 3;
		Loop;
	Death:
		T6LB A 3 Bright A_Explode(10, 64, 0);
		T6LB BCD 3 Bright;
		Stop;
	}
}

class VrkT6Burst : Actor
{
	Default { +NOINTERACTION +FORCEXYBILLBOARD +BRIGHT Scale 1.1; }
	States { Spawn: T6SH D 5; T6SH D 2 A_FadeOut(0.25); Wait; }    // the ring bursting into red ink (FX_TOWER ring4)
}

// The tell on the floor: a red ring where something is about to land. It pulses for `delay` tics, then bursts: within
// `rad` of its middle he takes `dmg`. Bosses use it for the Strike-through and the Audit. It waits while the world is held.
class VrkT6Mark : Actor
{
	int delay, dmg, age;
	double rad;
	Actor src;

	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+FLATSPRITE
		+BRIGHT
		RenderStyle "Translucent";
		Alpha 0.35;
		Scale 0.55;
	}

	static VrkT6Mark Put(Vector2 at, double z, int delay, int dmg, double rad, Actor src)
	{
		let m = VrkT6Mark(Actor.Spawn("VrkT6Mark", (at.x, at.y, z + 1)));
		if (m == null) return null;
		m.delay = delay; m.dmg = dmg; m.rad = rad; m.src = src;
		// the drawn ring fills its picture: about 2.2 x rad across on the floor, whatever size the picture was cut at
		int tw, th;
		[tw, th] = TexMan.GetSize(TexMan.CheckForTexture("T6SHA0", TexMan.Type_Sprite));
		double s = rad * 2.2 / max(16, tw);
		m.scale = (s, s);
		return m;
	}

	override void Tick()
	{
		if ((isFrozen() || VrkTKGrip.Held(self))) return;
		Super.Tick();
		if (bDestroyed) return;
		age++;
		if (age < delay)
		{
			alpha = 0.3 + 0.5 * (age / double(max(1, delay))) + ((age / 4) % 2 ? 0.1 : 0.0);
			frame = (age / 6) % 3;              // the ring pulsing (FX_TOWER ring1-3)
			return;
		}
		if (age == delay)
		{
			let p = players[0].mo;
			if (p != null && p.health > 0 && Distance2D(p) < rad + p.radius * 0.5 && abs(p.pos.z - pos.z) < 48)
				p.DamageMobj(self, src != null ? src : Actor(self), dmg, 'Melee');
			Actor.Spawn("VrkT6Burst", pos + (0, 0, 16));
			alpha = 1.0;
		}
		if (age > delay + 6) Destroy();
	}

	States { Spawn: T6SH A -1; Stop; }
}
