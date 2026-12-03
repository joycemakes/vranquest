// The people and things of On Air (MAP09): the commissionaire, the second guard, the founders (Cynics), the building
// manager (the boss), what they throw, his pass, the fridge, and drawn props.
// Sprites (stand-ins until drawn, see ART_NEEDED.md): OACM commissionaire (A idle, B talk); OAGD guard, FNDR founder,
// BMAN building manager (A walk_a, B walk_b, C attack, D pain, E..I knocked out; FNDR J curious; BMAN J chair charge);
// OASH A,B stress ball, C,D keys; OAPA pass; OAFR fridge; OAPR foundry props; OAPD podcast props (ITEMS_PODCAST).

// ---------------------------------------------------------------- the commissionaire: polite, will not move
class VrkOACommissionaire : VrkPerson
{
	Default
	{
		Tag "Commissionaire";
		Scale 0.5;
	}
	override String SpeakerName() { return "COMMISSIONAIRE"; }
	override bool Used(Actor user) { return false; }        // the level script handles E on him (VrkOALevel)
	States
	{
	Spawn:
		OACM A -1;
		Stop;
	Notes:                                    // (frame B: listening, pen out) the level sets his frame; this names it
		OACM B -1;
		Stop;
	}
}

// ---------------------------------------------------------------- the second guard (only if Vran complains)
class VrkOAGuard : VrkCrowd
{
	Default
	{
		Health 60;
		Speed 8;
		MeleeRange 56;
		Tag "Guard";
		Obituary "$OA_KO_GUARD";
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		koMessage = "$OA_KO_GUARD";
		static const int hp[] = { 60, 70, 80, 90, 100 };
		A_SetHealth(hp[VrkOALevel.Skill()]);
	}
	void A_Torch() { int k = VrkOALevel.Skill(); A_VrkSwing(6 + k, 9 + k, 12); }
	States
	{
	Spawn:
		OAGD A 10 A_Look;
		OAGD B 10 A_Look;
		Loop;
	See:
		OAGD AABB 3 A_VrkChase;
		Loop;
	Melee:
		OAGD C 1 A_VrkTell;
		OAGD C 11;
		OAGD C 5 A_Torch;
		OAGD A 12 A_VrkRecover(40);
		Goto See;
	Pain:
		OAGD D 3;
		OAGD D 3 A_Pain;
		Goto See;
	Death:                                    // playtest four: guards can be killed, and it is bloody
		OAGD J 4;
		OAGD K 4 A_Scream;
		OAGD L 4 A_NoBlocking;
		OAGD M 4 { VrkOABlood.Spill(self); VrkOABlood.Loot(self, 1); }
		OAGD N -1;
		Stop;
	}
}

// ---------------------------------------------------------------- the founders: Cynics about everything except
// their own idea. While they are Cynics (the VrkOACynic token) the whiteboard takes every punch and throw; something
// new said to them (E: VrkOALevel.SayNew) makes them curious for a while, and then they can be knocked out.
class VrkOAFounder : VrkCrowd
{
	int curiousTics;
	int blockBark;
	Actor thought;
	int look;                    // playtest six: which of five looks (sprites FNDR, FND1..FND4)
	Default
	{
		Health 45;
		Speed 8;
		MeleeRange 60;
		PainChance 140;
		Tag "Founder";
		Obituary "$OA_KO_FOUNDER";
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		koMessage = "$OA_KO_FOUNDER";
		GiveInventory("VrkOACynic", 1);
		// five looks, given round in turn (by where he stands) so that founders standing together differ
		look = (int(abs(pos.x) / 37) + int(abs(pos.y) / 53)) % 5;
	}

	clearscope bool Curious() const { return curiousTics > 0; }

	void MakeCurious(int tics)
	{
		if (health <= 0 || CountInv("VrkOALeaving") > 0) return;
		bool was = curiousTics > 0;
		curiousTics = max(curiousTics, tics);
		TakeInventory("VrkOACynic", 1);
		if (!was)
		{
			if (thought == null) { thought = Spawn("VrkOAThought", pos + (0, 0, height + 12)); if (thought) thought.master = self; }
			attackTics = 0;
			attackCooldown = max(attackCooldown, 50);     // he stops to think for a moment
			SetStateLabel("Think");
		}
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		if (look > 0 && sprite == GetSpriteIndex("FNDR")) { static const String lk[] = { "FNDR", "FND1", "FND2", "FND3", "FND4" }; sprite = GetSpriteIndex(lk[look]); }
		if ((isFrozen() || VrkTKGrip.Held(self))) return;
		if (blockBark > 0) blockBark--;
		if (curiousTics > 0 && health > 0 && --curiousTics == 0)
		{
			if (CountInv("VrkOALeaving") == 0) GiveInventory("VrkOACynic", 1);
			if (thought != null) { thought.Destroy(); thought = null; }
		}
		if (health <= 0 && thought != null) { thought.Destroy(); thought = null; }
	}

	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (VrkOACynic.Deaf(self) && !(flags & DMG_FORCED))
		{
			// the whiteboard: nothing gets through to a Cynic
			A_StartSound("misc/i_pkup", CHAN_BODY, CHANF_DEFAULT, 0.6);
			if (inflictor != null)
			{
				Vector2 off = AngleToVector(AngleTo(inflictor), radius);
				Spawn("VrkPunchPuff", pos + (off.x, off.y, height * 0.6));
			}
			if (blockBark <= 0 && source != null && source.player != null)
			{
				blockBark = 35 * 4;
				let lv = VrkOALevel.Get();
				if (lv != null) lv.FounderBlocked(self);
			}
			return 0;
		}
		return Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
	}

	States
	{
	Spawn:                                    // pitching at each other: they notice Vran only when he is close
		FNDR A 10 A_LookEx(LOF_NOSOUNDCHECK, 0, 560, 0, 200);
		FNDR B 10 A_LookEx(LOF_NOSOUNDCHECK, 0, 560, 0, 200);
		Loop;
	See:
		FNDR AABB 4 A_VrkChase(true);
		Loop;
	Think:
		FNDR J 45;
		Goto See;
	Looks:                                    // never entered: names the four other looks so the engine loads them
		FND1 A 0;
		FND2 A 0;
		FND3 A 0;
		FND4 A 0;
		Stop;
	Missile:
		FNDR C 1 A_VrkTell;
		FNDR C 12 A_FaceTarget;
		FNDR C 6 { A_SpawnProjectile("VrkOAStressBall", 40, 0, frandom(-4, 4), CMF_OFFSETPITCH, -4); }
		FNDR A 8 A_VrkRecover(100);
		Goto See;
	Melee:
		FNDR C 1 A_VrkTell;
		FNDR C 14;
		FNDR C 5 A_VrkSwing(3, 5, 12);
		FNDR A 14 A_VrkRecover(60);
		Goto See;
	Pain:
		FNDR D 3;
		FNDR D 3 A_Pain;
		Goto See;
	Death:
		FNDR K 4;
		FNDR L 4 A_Scream;
		FNDR M 4 A_NoBlocking;
		FNDR N 4 { VrkOABlood.Spill(self); VrkOABlood.Loot(self, 0); }
		FNDR O -1;
		Stop;
	}
}

class VrkOAStressBall : Actor
{
	Default
	{
		Radius 6;
		Height 8;
		Speed 15;
		Projectile;
		-NOGRAVITY
		Gravity 0.25;
		DamageFunction (random(1, 2));
		+FORCEXYBILLBOARD
		Scale 0.6;
		SeeSound "imp/attack";
		DeathSound "imp/shotx";
	}
	States
	{
	Spawn:
		OASH AB 3;
		Loop;
	Death:
		OASH A 6;
		Stop;
	}
}

class VrkOAKeys : VrkOAStressBall
{
	Default
	{
		Speed 17;
		DamageFunction (random(5, 8));
		Scale 0.7;
	}
	States
	{
	Spawn:
		OASH CD 3;
		Loop;
	Death:
		OASH C 6;
		Stop;
	}
}

// ---------------------------------------------------------------- the building manager (the boss)
// Patrols the server room with his torch (VrkSpot args[0] 90, in order); when he sees Vran (or is hit) the level
// script plays his line and the fight starts. Quick; throws his keys; winds up and charges with a wheeled office
// chair; swings the torch close up. A proper boss (the Doom pass): health 600 / 750 / 900 / 1100 / 1400 by
// difficulty, his name and a bar on screen, and three stages: as he is; angry under 60 per cent (quicker, back in the
// chair every three seconds, two sets of keys at a time); and under 25 per cent he calls security into the server
// room, once. Killed, he drops the pass.
class VrkOABuildingManager : VrkCrowd
{
	bool patrolling;
	bool spotted;
	int patrolIdx;
	int chargeTics, chargeCooldown, maxHp;
	double chargeAngle;

	Default
	{
		Health 380;
		Radius 20;
		Height 60;
		Mass 600;
		Speed 10;
		PainChance 40;
		MeleeRange 64;
		MaxTargetRange 640;
		Scale 0.56;
		+BOSS
		+DONTMORPH
		Tag "Building Manager";
		Obituary "$OA_KO_BM";
		SeeSound "baron/sight";
		PainSound "baron/pain";
		DeathSound "baron/death";
	}

	static int HealthForSkill()
	{
		static const int hp[] = { 600, 750, 900, 1100, 1400 };
		return hp[clamp(G_SkillPropertyInt(SKILLP_ACSReturn), 0, 4)];
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		koMessage = "$OA_KO_BM";
		maxHp = HealthForSkill();
		A_SetHealth(maxHp);
		patrolling = true;
		chargeCooldown = 90;
	}

	override void Stagger(int tics) { Super.Stagger(tics / 3); }
	override void KnockFlat(int tics) { Super.KnockFlat(60); }

	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (patrolling && source != null && source.player != null) Spot(source);
		return Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
	}

	void Spot(Actor who)
	{
		if (spotted) return;
		spotted = true;
		patrolling = false;
		target = who;
		let lv = VrkOALevel.Get();
		if (lv != null) lv.BMSpotted(self);
		SetStateLabel("See");
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || (isFrozen() || VrkTKGrip.Held(self)) || health <= 0) return;
		if (chargeCooldown > 0) chargeCooldown--;
		if (angry && !called && health * 4 < maxHp)
		{
			called = true;
			let lv = VrkOALevel.Get();
			if (lv != null) lv.BossCalls(self);
		}
		if (!angry && spotted && health * 5 < maxHp * 3)
		{
			angry = true;
			Speed = 13; baseSpeed = 13;
			chargeCooldown = min(chargeCooldown, 35);
			let h = VrkHandler.Get();
			if (h != null) { h.barkCooldown = 0; h.Bark("$OA_BM_2", true, self); }
		}
	}
	bool angry, called;
	clearscope double HealthFraction() const { return maxHp > 0 ? clamp(double(health) / maxHp, 0.0, 1.0) : 0; }

	// his round: spot to spot with the torch out; he sees Vran ahead of him up to 520 units
	void A_OAPatrol()
	{
		if (!patrolling) { SetStateLabel("See"); return; }
		let p = players[0].mo;
		if (p != null && p.health > 0 && Distance2D(p) < 520 && abs(DeltaAngle(angle, AngleTo(p))) < 55 && CheckSight(p))
		{
			Spot(p);
			return;
		}
		let h = VrkHandler.Get();
		int n = h != null ? h.CountSpots(90) : 0;
		if (n == 0) return;
		Actor s = h.FindSpot(90, patrolIdx % n);
		if (s == null) return;
		if (Distance2D(s) < 24) { patrolIdx++; return; }
		double a = AngleTo(s);
		angle = a;
		if (!TryMove(pos.xy + (cos(a), sin(a)) * 4, false))
		{
			if (!TryMove(pos.xy + (cos(a + 60), sin(a + 60)) * 4, false)) patrolIdx++;
		}
	}

	void A_BMChase()
	{
		if (target != null && attackCooldown == 0 && chargeCooldown == 0 && Distance2D(target) > 180 && Distance2D(target) < 620
			&& CheckSight(target) && TakeTurn())
		{
			chargeCooldown = angry ? 35 * 3 : 35 * 4;
			SetStateLabel("WindUp");
			return;
		}
		A_VrkChase(true);
	}

	void A_ChairStep()
	{
		if (target == null) { SetStateLabel("See"); return; }
		if (chargeTics == 0) chargeAngle = angle;
		angle = chargeAngle;
		chargeTics++;
		VelFromAngle(15, chargeAngle);
		if (Distance2D(target) < radius + target.radius + 12 && abs(target.pos.z - pos.z) < 48)
		{
			target.DamageMobj(self, self, random(11, 15) + VrkOALevel.Skill(), 'Melee');
			target.Thrust(13, chargeAngle);
			vel.xy = (0, 0);
			chargeTics = 0;
			A_VrkRecover(60);
			SetStateLabel("See");
			return;
		}
		if (chargeTics > 26 || (chargeTics > 2 && vel.xy.Length() < 2))
		{
			vel.xy = (0, 0);
			chargeTics = 0;
			A_VrkRecover(60);
			SetStateLabel("Winded");
		}
	}

	States
	{
	Spawn:
		BMAN A 4 A_OAPatrol;
		BMAN A 4 A_OAPatrol;
		BMAN B 4 A_OAPatrol;
		BMAN B 4 A_OAPatrol;
		Loop;
	See:
		BMAN AABB 3 A_BMChase;
		Loop;
	Missile:                                  // the keys
		BMAN C 1 A_VrkTell;
		BMAN C 12 A_FaceTarget;
		BMAN C 6 { A_SpawnProjectile("VrkOAKeys", 40, 0, 0, CMF_OFFSETPITCH, -6); if (angry) A_SpawnProjectile("VrkOAKeys", 40, 0, random(0, 1) ? 14 : -14, CMF_OFFSETPITCH, -6); }
		BMAN A 8 A_VrkRecover(angry ? 30 : 50);
		Goto See;
	WindUp:                                   // grabs a wheeled chair: 0.6 s
		BMAN J 7 A_FaceTarget;
		BMAN J 7 A_FaceTarget;
		BMAN J 7 { A_FaceTarget(); A_StartSound("baron/sight", CHAN_VOICE); }
	Charge:
		BMAN J 2 A_ChairStep;
		Loop;
	Winded:
		BMAN D 45;
		Goto See;
	Melee:                                    // the torch
		BMAN C 1 A_VrkTell;
		BMAN C 13;
		BMAN C 5 A_VrkSwing(8, 12, 12);
		BMAN A 10 A_VrkRecover(angry ? 35 : 50);
		Goto See;
	Pain:
		BMAN D 4;
		BMAN D 4 A_Pain;
		Goto See;
	Death:
		BMAN K 7;
		BMAN L 7 A_Scream;
		BMAN M 7 A_NoBlocking;
		BMAN N 7 { VrkOABlood.Spill(self); }
		BMAN O -1;
		Stop;
	}
}

// LOCKDEFS lock 240 (the stair door to the fourth floor) opens with it.
class VrkOAPass : Key
{
	Default
	{
		Inventory.Icon "OAPAA0";
		Inventory.PickupMessage "$OA_GOT_PASS";
		Tag "$OA_PASS_TAG";
		Scale 0.6;                   // playtest five: the drawn keys and pass (48 px wide): 29 units across, and the arrow goes to it
		+FORCEXYBILLBOARD
	}
	States
	{
	Spawn:
		OAPA A -1 Bright;
		Stop;
	}
}

// ---------------------------------------------------------------- things to look at
// args: 0 sheet (0 the Foundry OAPR, 1 the studio OAPD), 1 frame, 2 size in percent of the drawing, 3 height off the
// floor, 4 solid radius (0 = walk through)
// OAPR: A standing desk, B beanbag, C kombucha tap, D whiteboard, E server rack, F plant, G lobby desk, H office chair
// OAPD (ITEMS_PODCAST): A mic, B headphones, C on air sign, D laptop, E mug, F soundboard
// OAMS (the mission): A car, B pickup, C cooler, D turnstile
// OARP (the repairman's room): A toolbox, B ladder, C cable drum, D warning sign
// OASN (over Rikki's three panels): A one, B two, C three, in another script (bright, so they read in the dark)
class VrkOAProp : Actor
{
	Default
	{
		Radius 8;
		Height 32;
		+FORCEXYBILLBOARD
		+NOGRAVITY
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		static const String sheets[] = { "OAPR", "OAPD", "OAMS", "OARP", "OASN", "OACR" };
		sprite = GetSpriteIndex(sheets[clamp(args[0], 0, 5)]);
		frame = clamp(args[1], 0, 7);
		if (args[0] == 1) frame = min(frame, 5);
		if (args[0] == 2 || args[0] == 3) frame = min(frame, 3);
		if (args[0] == 4) { frame = min(frame, 2); bBright = true; }
		if (args[0] == 5) frame = min(frame, 2);
		double sc = (args[2] > 0 ? args[2] : 70) / 100.0;
		scale = (sc, sc);
		SetZ(floorz + args[3]);
		if (args[4] > 0) { A_SetSize(args[4], 64 * sc); bSolid = true; }
		else bSolid = false;
		if (args[0] == 1 && args[1] == 2) bBright = true;
	}
	States
	{
	Spawn:
		OAPR A -1;
		OAPD A -1;
		OAMS A -1;
		OARP A -1;
		OASN A -1;
		OACR A -1;
		Stop;
	}
}

// The studio fridge, ten feet from his microphone.
class VrkOAFridge : Actor
{
	Default
	{
		Radius 17;
		Height 66;
		+SOLID
		+FORCEXYBILLBOARD
		Scale 0.53;                  // playtest five: 64 x 124 px drawn: 34 wide and 66 high, a head taller than Vran (56)
	}
	States
	{
	Spawn:
		OAFR A -1;
		Stop;
	}
}
