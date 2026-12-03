// The people of the cinema. Knocked out, never killed: their Death state is the knock-out, and a ring of stars circles
// over each one afterwards. Sprites: A walk_a, B walk_b, C attack (8 angles); D pain, E..I knocked out 1..5.

class VrkCrowd : Actor
{
	String koMessage;    // what the card says if this one knocks Vran out
	int fight;           // which fight they belong to (VrkHandler.FIGHT_*); 0 = placed in the map
	int staggerTics;
	int flatTics;
	int slowTics;
	double baseSpeed;
	bool goesForAudrey;
	int attackCooldown;
	int attackTics;      // > 0 while this one holds one of the two attack turns (see VrkHandler.Attackers)
	int circleTics;

	Default
	{
		Health 40;
		Radius 16;
		Height 56;
		Mass 100;
		Speed 8;
		PainChance 160;
		Monster;
		+FLOORCLIP
		+FORCEXYBILLBOARD
		+NOINFIGHTING
		+DONTHARMSPECIES
		Species "VrkCrowd";
		Scale 0.5;
		MeleeRange 52;
		MaxStepHeight 24;
		SeeSound "grunt/sight";
		PainSound "grunt/pain";
		DeathSound "grunt/death";
		ActiveSound "grunt/active";
	}

	override void BeginPlay()
	{
		Super.BeginPlay();
		baseSpeed = Speed;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		int fr = 0;
		if (self is "VrkBigFella") fr = 1;
		else if (self is "VrkHandbag") fr = 2;
		else if (self is "VrkAttendant") fr = 3;
		else if (self is "VrkDutyManager") fr = 4;
		VrkTopFigure.Attach(self, 2, fr);
		// playtest four A3 (b6): Now Showing stays a fist brawl but is not a walkover. In MAP01 only, the ordinary crowd
		// (not the Duty Manager, whose numbers are set per difficulty) has half as much health again, is 15% quicker,
		// flinches a quarter less, hits 40% harder and swings again a quarter sooner.
		if (level.MapName ~== "MAP01" && !(self is "VrkDutyManager"))
		{
			hard = true;
			A_SetHealth(health * 3 / 2);
			Speed *= 1.15;
			baseSpeed = Speed;
			PainChance = PainChance * 3 / 4;
		}
	}
	bool hard;

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || (isFrozen() || VrkTKGrip.Held(self))) return;
		if (slowTics > 0)
		{
			slowTics--;
			if (slowTics == 0) Speed = baseSpeed;
		}
		if (attackCooldown > 0) attackCooldown--;
		if (attackTics > 0) attackTics--;
		if (circleTics > 0) circleTics--;
		if (health <= 0) attackTics = 0;
	}

	// ---- taking turns: never more than two people attack at the same moment; the rest circle and jeer
	const ATTACK_TURN = 45;
	bool TakeTurn()
	{
		if (attackTics > 0) return true;
		if (attackCooldown > 0 || circleTics > 0) return false;
		let h = VrkHandler.Get();
		int limit = G_SkillPropertyInt(SKILLP_ACSReturn) <= 2 && !bBoss ? 1 : 2;
		if (h != null && h.Attackers() >= limit) return false;
		attackTics = ATTACK_TURN;
		if (random(0, 2) == 0)
		{
			let h = VrkHandler.Get();
			if (h != null) h.CrowdBark(self);
		}
		return true;
	}

	// Hit by a thrown thing: no swinging for a moment (and any swing being wound up is lost).
	void Disarm(int tics = 70)
	{
		if (health <= 0) return;
		attackCooldown = max(attackCooldown, tics);
		attackTics = 0;
		if (InStateSequence(CurState, ResolveState("Melee")) || InStateSequence(CurState, ResolveState("Missile")))
			Stagger(12);
	}

	// First frame of an attack: no turn free (or still recovering from the last swing) -> circle instead.
	State A_VrkTell()
	{
		if (!TakeTurn())
		{
			if (circleTics <= 0) circleTics = random(20, 40);
			return ResolveState("Circle");
		}
		A_FaceTarget();
		return null;
	}

	// The end of an attack: a pause before this one may swing again.
	void A_VrkRecover(int tics = 40)
	{
		if (hard && G_SkillPropertyInt(SKILLP_ACSReturn) >= 3) tics = tics * 3 / 4;
		else if (!bBoss) tics += 10;
		attackCooldown = max(attackCooldown, tics);
		attackTics = 0;
	}

	// The hit lands only if the target is still in reach after the tell: stepping back makes it miss.
	void A_VrkSwing(int lo, int hi, double reachBonus = 10)
	{
		if (target == null) return;
		A_StartSound("skeleton/swing", CHAN_WEAPON);
		if (Distance2D(target) > MeleeRange + target.radius + reachBonus || abs(target.pos.z - pos.z) > 48) return;
		if (hard) { lo = (lo * 14 + 5) / 10; hi = (hi * 14 + 5) / 10; }
		target.DamageMobj(self, self, random(lo, hi), 'Melee');
	}

	// Waiting for a turn: side-step around the target at arm's length, now and then a jeer.
	void A_VrkCircle()
	{
		if (target == null || target.health <= 0) return;
		A_FaceTarget(20);
		double d = Distance2D(target);
		double side = (random(0, 1) ? 90 : -90);
		if ((level.maptime / 35 + int(pos.x)) % 2 == 0) side = -side;
		Vector2 dir = (cos(angle + side), sin(angle + side));
		if (d < 80) dir = -(cos(angle), sin(angle));
		else if (d > 150) dir = (cos(angle), sin(angle));
		TryMove(pos.xy + dir * Speed * 0.6, false);
		if (random(0, 149) == 0)
		{
			let h = VrkHandler.Get();
			if (h != null) h.CrowdBark(self);
		}
	}

	State A_CircleTick()
	{
		A_VrkCircle();
		if (circleTics <= 0) return ResolveState("See");
		return null;
	}

	// Popcorn: stumble (the Duty Manager shrugs off most things, not this)
	virtual void Stumble(int tics) { Stagger(tics); }

	// ---- what the throws and punches do
	void Slow(int tics)
	{
		if (health <= 0) return;
		slowTics = max(slowTics, tics);
		Speed = baseSpeed * 0.45;
	}

	virtual void Stagger(int tics)
	{
		if (health <= 0 || InStateSequence(CurState, ResolveState("Flat"))) return;
		staggerTics = max(staggerTics, tics);
		SetStateLabel("Stagger");
	}

	virtual void KnockFlat(int tics)
	{
		if (health <= 0) return;
		flatTics = tics;
		SetStateLabel("Flat");
	}

	void Jolt()
	{
		if (health <= 0) return;
		for (int i = 0; i < 3; i++)
			Spawn("VrkSparkPuff", pos + (frandom(-10, 10), frandom(-10, 10), frandom(16, height)));
		A_StartSound("weapons/plasmax", CHAN_BODY, CHANF_DEFAULT, 0.7);
		Stagger(14);
	}

	// ---- who they go for
	VrkAudrey FindAudrey()
	{
		let h = VrkHandler.Get();
		return h != null ? h.audrey : null;
	}

	bool b9AudreyRolled;
	void A_VrkChase(bool canMissile = false)
	{
		// b9 (playtest six item 1): on the two hardest settings a share of every crowd goes for Audrey properly
		if (!b9AudreyRolled)
		{
			b9AudreyRolled = true;
			int sk = G_SkillPropertyInt(SKILLP_ACSReturn);
			if (sk >= 3 && !bBoss && !(self is "VrkDutyManager") && random(0, 99) < (sk >= 4 ? 55 : 40)) goesForAudrey = true;
		}
		if (goesForAudrey)
		{
			let a = FindAudrey();
			if (a != null && a.CanBeTargeted() && Distance2D(a) < 900 && CheckSight(a)) target = a;
			else if (target != null && target is "VrkAudrey") target = null;
		}
		if (target is "VrkAudrey" && !VrkAudrey(target).CanBeTargeted()) target = null;
		if (canMissile && attackCooldown == 0) A_Chase();
		else A_Chase("Melee", null);
	}

	override void Die(Actor source, Actor inflictor, int dmgflags, Name MeansOfDeath)
	{
		Super.Die(source, inflictor, dmgflags, MeansOfDeath);
		let h = VrkHandler.Get();
		if (h != null) h.OnKnockedOut(self);
		if (h != null && self is "VrkJeerLad") h.JeerLadDown();
	}

	State A_StaggerTick()
	{
		staggerTics--;
		if (staggerTics <= 0) return ResolveState("See");
		return null;
	}

	State A_FlatTick()
	{
		flatTics--;
		if (flatTics <= 0) return ResolveState("GetUp");
		return null;
	}

	void A_VrkStars()
	{
		let s = VrkStars(Spawn("VrkStars", pos + (0, 0, 14)));
		if (s != null) s.master = self;
	}

	States
	{
	Stagger:
		"####" D 1 A_StaggerTick;
		Loop;
	Flat:
		"####" E 4 A_Pain;
		"####" F 4;
		"####" G 1 A_FlatTick;
		Wait;
	GetUp:
		"####" F 5;
		"####" E 5;
		// b9: THE VANISHING (playtest five B1, six 3): `Goto See` here was resolved against VrkCrowd, which has no See
		// state ("Attempt to get invalid state See from actor VrkCrowd" at start-up), so whoever got up after being
		// knocked flat jumped to no state and was removed: the Duty Manager "just disappears". The See of the actor's
		// own class is looked up when he gets up.
		"####" E 0 { return ResolveState("See"); }
		Stop;
	Circle:
		"####" A 3 A_CircleTick;
		"####" B 3 A_CircleTick;
		Loop;
	}
}

// ---------------------------------------------------------------- The Lad: fast, weak, wild punches; comes in threes
class VrkLad : VrkCrowd
{
	Default
	{
		Health 30;
		Speed 11;
		PainChance 200;
		Tag "$VRK_TAG_LAD";
		Obituary "$VRK_OB_LAD";
	}
	override void PostBeginPlay() { Super.PostBeginPlay(); koMessage = "$VRK_OB_LAD"; }
	States
	{
	Spawn:
		LADS A 10 A_Look;
		LADS B 10 A_Look;
		Loop;
	See:
		LADS AABB 3 A_VrkChase;
		Loop;
	Melee:
		LADS C 1 A_VrkTell;
		LADS C 13;                                // the tell: fist drawn back
		LADS C 4 A_VrkSwing(3, 5);
		LADS A 14 A_VrkRecover(42);
		Goto See;
	Pain:
		LADS D 3;
		LADS D 3 A_Pain;
		Goto See;
	Death:
		LADS E 5;
		LADS F 5 A_Scream;
		LADS G 5 A_NoBlocking;
		LADS H 5;
		LADS I -1 A_VrkStars;
		Stop;
	}
}

// The three Lads in the arcade: not hostile, they only jeer, until someone hits one of them.
class VrkJeerLad : VrkLad
{
	bool angry;
	int jeerWait;
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (!angry && source != null && source.player != null) WakeAll(source);
		return Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
	}
	void WakeAll(Actor who)
	{
		let it = ThinkerIterator.Create("VrkJeerLad");
		VrkJeerLad l;
		while ((l = VrkJeerLad(it.Next())) != null)
		{
			if (l.angry || l.health <= 0 || l.Distance2D(self) > 600) continue;
			l.angry = true;
			l.target = who;
			l.SetStateLabel("See");
		}
	}
	void A_Jeer()
	{
		let p = players[0].mo;
		if (p == null) return;
		A_Face(p, 30);
		if (jeerWait > 0) { jeerWait--; return; }
		if (Distance2D(p) < 220 && CheckSight(p))
		{
			let h = VrkHandler.Get();
			if (h != null && h.Bark(random(0, 1) ? "$VRK_C_LAD" .. random(1, 5) : "$VRK_C_CRUDE" .. random(1, 6), false, self)) jeerWait = 30;   // B8: all five and the crude pool
		}
	}
	States
	{
	Spawn:
		LADS A 8 A_Jeer;
		LADS A 8;
		LADS B 8 A_Jeer;
		LADS A 8;
		Loop;
	}
}

// ---------------------------------------------------------------- The Big Fella: throws his giant cup, then shoves
class VrkBigFella : VrkCrowd
{
	bool threw;
	Default
	{
		Health 80;
		Radius 20;
		Height 60;
		Mass 400;
		Speed 6;
		PainChance 90;
		MeleeRange 60;
		Scale 0.56;
		Tag "$VRK_TAG_BIGFELLA";
		Obituary "$VRK_OB_BIGFELLA";
		SeeSound "fatso/sight";
		PainSound "fatso/pain";
		DeathSound "fatso/death";
		ActiveSound "fatso/active";
	}
	override void PostBeginPlay() { Super.PostBeginPlay(); koMessage = "$VRK_OB_BIGFELLA"; }
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		int r = Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
		if (health > 0 && source != null && source.player != null && random(0, 2) == 0)
		{
			let h = VrkHandler.Get();
			if (h != null) h.CrowdBark(self, true);
		}
		return r;
	}
	States
	{
	Spawn:
		BIGF A 10 A_Look;
		BIGF B 10 A_Look;
		Loop;
	See:
		BIGF AABB 5 A_VrkChase(!threw);
		Loop;
	Missile:
		BIGF C 1 A_VrkTell;
		BIGF C 16 A_FaceTarget;
		BIGF C 8 { A_SpawnProjectile("VrkBigCup", 40, 0, 0, CMF_OFFSETPITCH, -8); threw = true; }
		BIGF A 8 A_VrkRecover(45);
		Goto See;
	Melee:
		BIGF C 1 A_VrkTell;
		BIGF C 15;
		BIGF C 6 A_VrkShove;
		BIGF A 10 A_VrkRecover(50);
		Goto See;
	Pain:
		BIGF D 4;
		BIGF D 4 A_Pain;
		Goto See;
	Death:
		BIGF E 6;
		BIGF F 6 A_Scream;
		BIGF G 6 A_NoBlocking;
		BIGF H 6;
		BIGF I -1 A_VrkStars;
		Stop;
	}
	void A_VrkShove()
	{
		if (target == null || Distance2D(target) > MeleeRange + target.radius + 8) return;
		A_StartSound("skeleton/swing", CHAN_WEAPON);
		target.DamageMobj(self, self, hard ? random(6, 8) : random(4, 6), 'Melee');   // b6 A3: harder in MAP01
		target.Thrust(12, AngleTo(target));
	}
}

class VrkBigCup : Actor
{
	Default
	{
		Radius 10;
		Height 12;
		Speed 16;
		Projectile;
		-NOGRAVITY
		Gravity 0.2;
		DamageFunction (random(4, 6));
		+FORCEXYBILLBOARD
		Scale 0.8;
		SeeSound "imp/attack";
		DeathSound "imp/shotx";
	}
	States
	{
	Spawn:
		TSHT AB 3;
		Loop;
	Death:
		TSHT C 4;
		TSHT D 6;
		Stop;
	}
}

// ---------------------------------------------------------------- The Handbag: long reach, goes for Audrey first
class VrkHandbag : VrkCrowd
{
	Default
	{
		Health 50;
		Speed 9;
		MeleeRange 88;
		Tag "$VRK_TAG_HANDBAG";
		Obituary "$VRK_OB_HANDBAG";
	}
	override void PostBeginPlay() { Super.PostBeginPlay(); koMessage = "$VRK_OB_HANDBAG"; goesForAudrey = true; }
	States
	{
	Spawn:
		HBAG A 10 A_Look;
		HBAG B 10 A_Look;
		Loop;
	See:
		HBAG AABB 4 A_VrkChase;
		Loop;
	Melee:
		HBAG C 1 A_VrkTell;
		HBAG C 15;
		HBAG C 6 A_VrkSwing(3, 6, 16);
		HBAG A 14 A_VrkRecover(45);
		Goto See;
	Pain:
		HBAG D 3;
		HBAG D 3 A_Pain;
		Goto See;
	Death:
		HBAG E 5;
		HBAG F 5 A_Scream;
		HBAG G 5 A_NoBlocking;
		HBAG H 5;
		HBAG I -1 A_VrkStars;
		Stop;
	}
}

// ---------------------------------------------------------------- The Attendant: dazzles with the torch, then clubs
class VrkAttendant : VrkCrowd
{
	Default
	{
		Health 40;
		Speed 8;
		MeleeRange 56;
		MaxTargetRange 512;
		Tag "$VRK_TAG_ATTEND";
		Obituary "$VRK_OB_ATTEND";
	}
	override void PostBeginPlay() { Super.PostBeginPlay(); koMessage = "$VRK_OB_ATTEND"; }
	States
	{
	Spawn:
		ATND A 10 A_Look;
		ATND B 10 A_Look;
		Loop;
	See:
		ATND AABB 4 A_VrkChase(true);
		Loop;
	Missile:
		ATND C 1 A_VrkTell;
		ATND C 12 A_FaceTarget;
		ATND C 6 Bright A_VrkDazzle;
		ATND C 4 A_VrkRecover(30);
		Goto See;
	Melee:
		ATND C 1 A_VrkTell;
		ATND C 13;
		ATND C 5 A_VrkSwing(3, 6);
		ATND A 14 A_VrkRecover(45);
		Goto See;
	Pain:
		ATND D 3;
		ATND D 3 A_Pain;
		Goto See;
	Death:
		ATND E 5;
		ATND F 5 A_Scream;
		ATND G 5 A_NoBlocking;
		ATND H 5;
		ATND I -1 A_VrkStars;
		Stop;
	}
	void A_VrkDazzle()
	{
		attackCooldown = 140;
		let v = Vran(target);
		if (v == null || !CheckSight(v) || Distance2D(v) > 512) return;
		// the torch has to be pointing roughly at his face: he has to be looking back at it
		double rel = abs(DeltaAngle(v.angle, v.AngleTo(self)));
		A_StartSound("misc/i_pkup", CHAN_WEAPON);
		v.dazzleTics = rel < 70 ? 50 : 25;
	}
}

// ---------------------------------------------------------------- The Duty Manager (mini-boss)
// Tough but readable (playtest two: in between). Health by difficulty 340 / 410 / 480 / 590 / 700 (playtest three). Every attack has a
// tell: he raises the brass post for 0.45 s before a swing (14-18 on the default difficulty, never more than 18 after
// the difficulty's damage factor), and scrapes his foot and bellows for 0.7 s before a charge (16-20). About 1.7 s
// between attacks; a missed charge leaves him winded for 1.5 s. A wet floor sign floors him for 2 s, a popcorn tub
// makes him stumble for 1.5 s, a cup slows him. At half health he radios for two Attendants (default and up).
class VrkDutyManager : VrkCrowd
{
	bool radioed;
	bool sparkDone;
	bool menacing;
	int chargeTics;
	int chargeCooldown;
	int maxHp;
	double chargeAngle;

	Default
	{
		Health 320;
		Radius 22;
		Height 64;
		Mass 800;
		Speed 8;
		PainChance 30;
		MeleeRange 72;
		Scale 0.6;
		+BOSS
		+NOTARGET
		+DONTMORPH
		Tag "$VRK_TAG_MANAGER";
		Obituary "$VRK_OB_MANAGER";
		SeeSound "baron/sight";
		PainSound "baron/pain";
		DeathSound "baron/death";
		ActiveSound "baron/active";
	}

	static int HealthForSkill()
	{
		static const int hp[] = { 340, 410, 480, 590, 700 };
		return hp[clamp(G_SkillPropertyInt(SKILLP_ACSReturn), 0, 4)];
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		koMessage = "$VRK_OB_MANAGER";
		chargeCooldown = 70;
		maxHp = HealthForSkill();
		A_SetHealth(maxHp);
		VrkB9DMWatch.Start(self);                                      // b9: playtest six item 3, the fail-safe
	}

	// He shrugs off punches, not furniture.
	override void Stagger(int tics) { Super.Stagger(tics / 3); }
	override void Stumble(int tics) { Super.Stagger(52); }                  // popcorn: 1.5 s
	// B8 (Chris: "when you have him knocked down and punch him, he just seems to disappear, and you have to wait for
	// him"): every bowling punch or sign while he was down started the knock-down again (timer back to 2 s) and its
	// Thrust slid him across the floor and out of sight. Now a hit while he is down only does its damage: he is not
	// knocked down again and does not move, and he gets up where he fell.
	Vector3 b8FlatAt; bool b8Flat;
	bool B8IsFlat() { return InStateSequence(CurState, ResolveState("Flat")) || InStateSequence(CurState, ResolveState("GetUp")); }
	override void KnockFlat(int tics)
	{
		if (B8IsFlat()) { Console.PrintfEx(PRINT_NONOTIFY, "VRKB8 duty manager hit while down: stays down, does not move"); return; }
		Super.KnockFlat(70);              // wet floor sign: 2 s
		b8FlatAt = pos; b8Flat = true;
		Console.PrintfEx(PRINT_NONOTIFY, "VRKB8 duty manager knocked down at %.0f %.0f", pos.x, pos.y);
	}

	// B8 (playtest five B1): the wet-floor sign once knocked him into a wall and out of the room, and the level could not
	// end. He keeps his place: stuck in a wall for a second, or far from where he stood, he is put back there.
	// b9: who removes him? (playtest six item 3; seen in vrk_scene 46 at 15:20: gone while down, health 432)
	override void OnDestroy()
	{
		Console.PrintfEx(PRINT_NONOTIFY, "VRKB9 duty manager destroyed at tic %d: health %d flat %d pos %.0f %.0f %.0f floorz %.0f tics %d sprite %d frame %d",
			level.maptime, health, B8IsFlat(), pos.x, pos.y, pos.z, floorz, tics, sprite, frame);
		Super.OnDestroy();
	}
	Vector3 b8Home; bool b8HomeSet; int b8Stuck;
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || (isFrozen() || VrkTKGrip.Held(self)) || health <= 0) return;
		if (!b8HomeSet) { b8Home = pos; b8HomeSet = true; }
		if (b8Flat)
		{
			if (B8IsFlat()) { if (pos != b8FlatAt) SetOrigin(b8FlatAt, true); Vel = (0, 0, 0); }   // he stays where he fell
			else { b8Flat = false; Console.PrintfEx(PRINT_NONOTIFY, "VRKB8 duty manager up again at %.0f %.0f", pos.x, pos.y); }
		}
		b8Stuck = TestMobjLocation() ? 0 : b8Stuck + 1;
		if (b8Stuck > 35 || (pos.xy - b8Home.xy).Length() > 2400)
		{
			b8Stuck = 0;
			Vel = (0, 0, 0);
			SetOrigin(b8Home, false);
			Console.PrintfEx(PRINT_NONOTIFY, "VRKWATCH the Duty Manager was out of his room: put back");
		}
		if (chargeCooldown > 0) chargeCooldown--;
		// half health: the radio
		if (!radioed && health <= maxHp / 2)
		{
			radioed = true;
			A_StartSound("misc/chat", CHAN_VOICE);
			let h = VrkHandler.Get();
			if (h != null) h.ManagerRadio(self);
		}
		// a third: he turns on Audrey and the spark wakes
		if (!sparkDone && health <= maxHp / 3)
		{
			sparkDone = true;
			let h = VrkHandler.Get();
			if (h != null && h.audrey != null)
			{
				menacing = true;
				target = h.audrey;
				A_Face(h.audrey);
				SetStateLabel("Menace");
				h.SparkBeat(self);
			}
		}
	}

	void EndMenace()
	{
		menacing = false;
		target = players[0].mo;
		attackCooldown = 70;
		SetStateLabel("See");
	}

	// damage scaled by the difficulty here (Vran's damage factor also applies, so the swing is 12 on default)
	void A_ManagerChase()
	{
		if (menacing) return;
		if (target != null && attackCooldown == 0 && chargeCooldown == 0 && Distance2D(target) > 200 && Distance2D(target) < 700
			&& CheckSight(target) && TakeTurn())
		{
			chargeCooldown = 190;
			SetStateLabel("WindUp");
			return;
		}
		A_Chase("Melee", null);
	}

	// about 12 on default; on the two hardest the base drops so the difficulty's damage factor never makes it over 18
	void A_ManagerSwing()
	{
		int sk = G_SkillPropertyInt(SKILLP_ACSReturn);
		if (sk >= 4) A_VrkSwing(10, 12, 14);            // x1.5 on the hardest: 15-18
		else if (sk == 3) A_VrkSwing(12, 14, 14);       // x1.25: 15-18
		else A_VrkSwing(14, 18, 14);
	}

	void A_Bellow()
	{
		A_FaceTarget();
		A_StartSound("baron/sight", CHAN_VOICE);
		A_StartSound("misc/gibbed", CHAN_BODY, CHANF_DEFAULT, 0.5);      // the scrape of his shoe
	}

	void A_ChargeStep()
	{
		if (target == null) { SetStateLabel("See"); return; }
		if (chargeTics == 0) chargeAngle = angle;                         // locked in: step aside and he misses
		angle = chargeAngle;
		chargeTics++;
		VelFromAngle(14, chargeAngle);
		if (Distance2D(target) < radius + target.radius + 10 && abs(target.pos.z - pos.z) < 48)
		{
			int sk = G_SkillPropertyInt(SKILLP_ACSReturn);
			target.DamageMobj(self, self, sk >= 4 ? random(11, 13) : (sk == 3 ? random(13, 16) : random(16, 20)), 'Melee');
			target.Thrust(14, chargeAngle);
			vel.xy = (0, 0);
			chargeTics = 0;
			A_VrkRecover(60);
			SetStateLabel("See");
			return;
		}
		if (chargeTics > 24 || (chargeTics > 2 && vel.xy.Length() < 2))
		{
			vel.xy = (0, 0);
			chargeTics = 0;
			A_VrkRecover(70);
			SetStateLabel("Winded");
		}
	}

	States
	{
	Spawn:
		MNGR A 10 A_Look;
		Loop;
	See:
		MNGR AABB 4 A_ManagerChase;
		Loop;
	WindUp:                                   // 0.7 s: scrapes his foot, bellows
		MNGR A 4 A_Bellow;
		MNGR B 4 A_FaceTarget;
		MNGR A 4 A_FaceTarget;
		MNGR B 4 A_FaceTarget;
		MNGR A 4 A_FaceTarget;
		MNGR B 4 A_FaceTarget;
	Charge:
		MNGR A 2 A_ChargeStep;
		MNGR B 2 A_ChargeStep;
		Loop;
	Winded:                                   // missed: open for 1.5 s
		MNGR D 52;
		Goto See;
	Menace:
		MNGR C -1;
		Stop;
	Melee:                                    // raises the brass post, holds it 0.6 s, swings
		MNGR C 1 A_VrkTell;
		MNGR C 15;                                // 0.45 s with the post up
		MNGR C 6 A_ManagerSwing;
		MNGR A 8 A_VrkRecover(60);
		Goto See;
	Pain:
		MNGR D 4;
		MNGR D 4 A_Pain;
		Goto See;
	Death:
		MNGR E 8;
		MNGR F 8 A_Scream;
		MNGR G 8 A_NoBlocking;
		MNGR H 8;
		MNGR I -1 A_VrkStars;
		Stop;
	}
}

// The concession trolley the Duty Manager kicks through the stage door on his way in (it spills two burritos).
class VrkTrolley : Actor
{
	Default
	{
		Radius 18;
		Height 48;
		Mass 300;
		+SOLID
		+SHOOTABLE
		+NOBLOOD
		+FORCEXYBILLBOARD
		+SLIDESONWALLS
		+NOTAUTOAIMED
		Friction 0.9;
		Scale 0.5;
		Health 18;
	}
	// playtest four B3: the cups and drinks on it break like the other breakables (a punch or two from Vran)
	bool smashed;
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (smashed || source == null || source.player == null) return 0;
		health -= damage;
		A_StartSound("misc/i_pkup", CHAN_BODY, CHANF_DEFAULT, 0.5);
		if (health > 0) return damage;
		smashed = true;
		bSolid = false;
		bShootable = false;
		A_StartSound("misc/gibbed", CHAN_BODY);
		SetStateLabel("Smashed");
		for (int i = 0; i < 8; i++)
		{
			let j = Spawn("VrkRubbish", pos + (0, 0, 16));
			if (j) { j.vel = (frandom(-4, 4), frandom(-4, 4), frandom(3, 6)); j.frame = (i % 3 == 0) ? 0 : 1; }
		}
		let h = VrkHandler.Get();
		if (h != null && h.testScene > 0) Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG broke VrkTrolley");
		return damage;
	}
	States
	{
	Spawn:
		CRAT D -1;           // ITEMS_CRATES trolley
		Stop;
	Smashed:
		SDRK F -1;           // ITEMS_STAGEDRINKS cups_smashed
		Stop;
	}
}

// ---------------------------------------------------------------- the ring of stars over someone knocked out
class VrkStars : Actor
{
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+FORCEXYBILLBOARD
		Scale 0.45;
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		if (master == null) { Destroy(); return; }
		SetOrigin(master.pos + (0, 0, 14), true);
	}
	States
	{
	Spawn:
		TSHT MNOP 5 Bright;
		Loop;
	}
}

// The three Lads in the alley: hockey-enforcer types (ALLEYLAD_ art when drawn; the Lad sprites until then). They stand
// smoking, a cigarette glowing and a puff of smoke now and then, until he comes close or hits one.
class VrkAlleyLad : VrkLad
{
	bool woke;
	int puffWait;
	Default
	{
		Health 45;
		Scale 0.56;
	}
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (!woke && source != null && source.player != null) WakeUp(source);
		return Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
	}
	void WakeUp(Actor who)
	{
		let it = ThinkerIterator.Create("VrkAlleyLad");
		VrkAlleyLad l;
		while ((l = VrkAlleyLad(it.Next())) != null)
		{
			if (l.woke || l.health <= 0) continue;
			l.woke = true;
			l.target = who;
			l.SetStateLabel("See");
		}
	}
	void A_Smoke()
	{
		let p = players[0].mo;
		if (p != null && Distance2D(p) < 300 && CheckSight(p)) { WakeUp(p); return; }
		// the cigarette: a glow at the mouth, a puff every couple of seconds
		Vector3 mouth = pos + (cos(angle) * 8, sin(angle) * 8, height * 0.86 * scale.y / 0.5);
		Spawn("VrkCigGlow", mouth);
		if (--puffWait <= 0)
		{
			puffWait = random(5, 9);
			let s = Spawn("VrkSmokePuff", mouth + (0, 0, 4));
			if (s) s.vel = (frandom(-0.3, 0.3), frandom(-0.3, 0.3), 0.6);
		}
	}
	States
	{
	Spawn:
		ALAD J 8 A_Smoke;
		ALAD J 8 A_Smoke;
		ALAD J 10 A_Smoke;
		Loop;
	See:
		ALAD AABB 3 A_VrkChase;
		Loop;
	Melee:
		ALAD C 1 A_VrkTell;
		ALAD C 13;
		ALAD C 4 A_VrkSwing(3, 5);
		ALAD A 14 A_VrkRecover(42);
		Goto See;
	Pain:
		ALAD D 3;
		ALAD D 3 A_Pain;
		Goto See;
	Death:
		ALAD E 5;
		ALAD F 5 A_Scream;
		ALAD G 5 A_NoBlocking;
		ALAD H 5;
		ALAD I -1 A_VrkStars;
		Stop;
	}
}

class VrkCigGlow : Actor
{
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+BRIGHT
		RenderStyle "AddStencil";
		StencilColor "FF 70 18";
		Alpha 0.9;
		Scale 0.12;
	}
	States
	{
	Spawn:
		PUFF A 9 Bright;
		Stop;
	}
}

class VrkSmokePuff : Actor
{
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		RenderStyle "Translucent";
		Alpha 0.45;
		Scale 0.25;
	}
	States
	{
	Spawn:
		SMOK A 2 { A_FadeOut(0.02); A_SetScale(scale.x + 0.012); }
		Loop;
	}
}
