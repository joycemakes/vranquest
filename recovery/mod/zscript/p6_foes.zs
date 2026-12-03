// dev13: the enemies of the finale (DESIGN_FINALE.md 4 and 5). Everything here dies, bloodily. The Prime Minister
// and the Speaker are not here: they are never targets (p6_actors.zs).
//
// VrkP6Foe is a VrkCrowd, so the shared watchdog (vrk_watch.zs, FightTick by VrkCrowd.fight) counts them and a blow
// that knocks Vran out shows its koMessage. Its death goes VrkCrowd.Die -> VrkHandler.OnKnockedOut ->
// VrkP6Handler.KnockedOut, which counts it for its arena and drops health, Focus and ammunition.
// Sprite frames for every foe: A walk A, B walk B, C attack, D pain, E-J dying (J dead).
// Numbers (health, damage) are in the class defaults and in MERGE.md.

class VrkP6Foe : VrkCrowd
{
	int frozenTics;          // Ice Bolt: held still; any hit but ice shatters (bosses: double damage instead)
	int turnedTics;          // The Word: fighting their own side for a while
	bool risen;              // got up once already (the House Leader, stage three): never again
	double frontArmour;      // < 1: bullets and blows from the front are cut to this (shield, cabinets)
	bool iceWeak;            // a boss the Ice Bolt holds properly (the Whip)
	bool noRaise;            // never raised (front bench, the wizard)
	TranslationID baseTrans;
	int hurtFlash;

	Default
	{
		Health 55;
		Speed 9;
		PainChance 90;
		MeleeRange 56;
		Scale 0.5;
		Mass 150;
		BloodColor "8A0A0A";
		MaxStepHeight 24;
		-NOBLOOD
		Obituary "";
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		frontArmour = 1;
		baseTrans = translation;
		if (koMessage.Length() == 0) koMessage = "$P6_KO_THRALL";
	}

	// b7 (merge of the core): the core's spells deal their own damage types (zscript/vrk_spells.zs); the finale's checks
	// read them as its own names. The original type still reaches Super.DamageMobj, so the kill counts to that spell's rank.
	static Name CoreMod(Name m)
	{
		if (m == 'VrkIce' || m == 'VrkShatter') return 'Ice';
		if (m == 'VrkEmber') return 'Fire';
		if (m == 'VrkStorm' || m == 'VrkSpark' || m == 'VrkSparkArc') return 'Electric';	// b11 (CODE_REVIEW B14)
		if (m == 'VrkWord') return 'Word';
		if (m == 'VrkBeam') return 'MindBeam';
		if (m == 'VrkCorrection') return 'Correction';
		return m;
	}

	// Ice Bolt
	virtual void Freeze(int t)
	{
		if (health <= 0) return;
		if (bBoss && !iceWeak) t /= 4;
		if (t <= 0) return;
		if (frozenTics == 0) A_SetTranslation('P6Ice');
		frozenTics = max(frozenTics, t);
		if (self is "VrkP6Whip") VrkDiary.Award("MAP08", "coldwhip");      // DIARY (b11): the Whip frozen while alive
		A_StartSound("misc/keytry", CHAN_BODY, CHANF_DEFAULT, 0.3);
	}

	// The Word: on their own side for a while (never a boss)
	virtual void Turn(int t)
	{
		if (health <= 0 || bBoss) return;
		turnedTics = max(turnedTics, t);
		bFriendly = true;
		target = null;
	}

	void Shatter()
	{
		for (int i = 0; i < 10; i++)
		{
			let s = Spawn("VrkP6Sparkle", pos + (frandom(-12, 12), frandom(-12, 12), frandom(8, height)));
			if (s != null) { s.vel = (frandom(-5, 5), frandom(-5, 5), frandom(1, 6)); s.frame = 2; }
		}
		A_StartSound("misc/gibbed", CHAN_BODY, CHANF_DEFAULT, 0.6);
	}

	override void Tick()
	{
		if (frozenTics > 0 && health > 0 && !bDestroyed)
		{
			frozenTics--;
			vel.xy = (0, 0);
			if (tics > 0) tics++;                // the state does not move on while frozen
			if (frozenTics == 0) translation = baseTrans;
		}
		if (turnedTics > 0 && --turnedTics == 0 && health > 0)
		{
			bFriendly = false;
			target = players[0].mo;
		}
		if (hurtFlash > 0) hurtFlash--;
		Super.Tick();
	}

	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (health <= 0) return 0;
		if (source != null && source != players[0].mo && source is "VrkP6Foe" && !VrkP6Foe(source).bFriendly && !bFriendly)
			return 0;                            // their own side does not hurt them (unless one of them is turned)
		Name mm = CoreMod(mod);                  // b7: the core's damage types read as the finale's own
		if (frozenTics > 0 && mm != 'Ice' && damage > 0)
		{
			if (bBoss) damage = damage * 3 / 2;   // BAL (dev25) 7: was damage *= 2
			else { Shatter(); damage = health + 100; frozenTics = 0; translation = baseTrans; }
		}
		if (frontArmour < 1 && !(flags & DMG_EXPLOSION) && mm != 'Fire' && mm != 'Electric' && mm != 'Correction' && mm != 'Word')
		{
			Actor from = inflictor != null ? inflictor : source;
			if (from != null && from != self && abs(DeltaAngle(self.angle, AngleTo(from))) < 70)
			{
				damage = max(1, int(damage * frontArmour));
				if (random(0, 2) == 0) Spawn("VrkP6Sparkle", pos + (cos(self.angle) * radius, sin(self.angle) * radius, height * 0.6));
			}
		}
		int r = Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
		if (r > 0) hurtFlash = 6;
		if (bBoss)
		{
			let h = VrkP6Handler.Find();
			if (h != null) h.BossHurt(self, r, mm);
		}
		return r;
	}

	// the chase: a turned one goes for the nearest of its own side; otherwise VrkCrowd's chase
	void A_P6Chase(bool missile = false)
	{
		if (frozenTics > 0) return;
		if (turnedTics > 0)
		{
			if (target == null || target.health <= 0 || target == players[0].mo) target = NearestFoe();
			if (target != null) A_Chase("Melee", null);
			return;
		}
		if (target == null || target.health <= 0) target = players[0].mo;
		A_VrkChase(missile);
	}

	Actor NearestFoe()
	{
		Actor best = null;
		double bd = 700;
		let it = BlockThingsIterator.Create(self, 700);
		while (it.Next())
		{
			let f = VrkP6Foe(it.thing);
			if (f == null || f == self || f.health <= 0 || f.turnedTics > 0) continue;
			double d = Distance2D(f);
			if (d < bd) { bd = d; best = f; }
		}
		return best;
	}

	// a blow: lands only if still in reach
	void A_P6Hit(int lo, int hi)
	{
		if (frozenTics > 0) return;
		// BAL (dev25) 1: the melee budget. A blow in reach of Vran (A_VrkSwing's own reach test) that is over the budget
		// is a swing and a miss: the swing sound, no damage.
		if (target != null && target.player != null && Distance2D(target) <= MeleeRange + target.radius + 10
			&& abs(target.pos.z - pos.z) <= 48 && !VrkB9Balance.MayStrike(self))
		{
			A_StartSound("skeleton/swing", CHAN_WEAPON);
			return;
		}
		A_VrkSwing(lo, hi);
	}

	void A_P6Bleed()
	{
		if (bNoBlood) return;
		for (int i = 0; i < 4; i++)
		{
			let b = Spawn("VrkP6BloodBit", pos + (frandom(-8, 8), frandom(-8, 8), height * frandom(0.4, 0.8)));
			if (b != null) b.vel = (frandom(-3, 3), frandom(-3, 3), frandom(2, 5));
		}
	}

	void A_P6Pool()
	{
		if (bNoBlood) return;
		Spawn("VrkP6BloodPool", (pos.xy, floorz));
	}

	// The Correction: everything in sight that is not a boss is unmade
	static int UnmakeInSight(Actor caster)
	{
		Array<VrkP6Foe> them;
		let it = ThinkerIterator.Create("VrkP6Foe");
		VrkP6Foe f;
		while ((f = VrkP6Foe(it.Next())) != null)
			if (f.health > 0 && !f.bBoss && caster.Distance3D(f) < 2400 && caster.CheckSight(f)) them.Push(f);
		for (int i = 0; i < them.Size(); i++)
		{
			f = them[i];
			if (f == null || f.health <= 0) continue;
			for (int k = 0; k < 6; k++)
			{
				let s = Spawn("VrkP6Sparkle", f.pos + (frandom(-10, 10), frandom(-10, 10), frandom(0, f.height)));
				if (s != null) s.vel = (0, 0, frandom(1, 4));
			}
			f.DamageMobj(caster, caster, f.health + 100, 'Correction', DMG_FORCED);
		}
		return them.Size();
	}
}

// ---------------------------------------------------------------- blood
class VrkP6BloodBit : Actor
{
	Default { Radius 2; Height 2; +MISSILE; +THRUACTORS; +NOBLOCKMAP; +DROPOFF; +NOTELEPORT; Gravity 0.8; Scale 0.5; }
	States
	{
	Spawn: P6BD AB 4; Loop;
	Death: P6BD C 30; P6BD C 10 A_FadeOut(0.2); Wait;
	}
}
class VrkP6BloodPool : Actor
{
	Default { +NOBLOCKMAP; +NOINTERACTION; +FLATSPRITE; Scale 0.6; }
	override void PostBeginPlay() { Super.PostBeginPlay(); angle = frandom(0, 360); SetZ(floorz + 0.5); }
	States { Spawn: P6BD D -1; Stop; }
}

// ---------------------------------------------------------------- the thralls: backbenchers under the dark wizard
// 55 health, a clawing grab of 7-11. The House Leader and stage three raise their corpses.
class VrkP6Thrall : VrkP6Foe
{
	Default { Health 55; Speed 8; Tag "Thrall"; }
	States
	{
	Spawn:
		P6TM A 10 A_Look;
		P6TM B 10 A_Look;
		Loop;
	See:
		P6TM AABB 3 A_P6Chase;
		Loop;
	Melee:
		P6TM C 8 A_FaceTarget;
		P6TM C 5 A_P6Hit(6, 9);
		P6TM A 16;   // BAL (dev25) 3: was A 8
		Goto See;
	Pain:
		P6TM D 3;
		P6TM D 3 A_Pain;
		Goto See;
	Death:
		P6TM E 4 A_P6Bleed;
		P6TM F 4 A_Scream;
		P6TM G 4 A_NoBlocking;
		P6TM H 4;
		P6TM I 4 A_P6Pool;
		P6TM J -1;
		Stop;
	}
}
class VrkP6ThrallW : VrkP6Thrall
{
	States
	{
	Spawn:
		P6TW A 10 A_Look;
		P6TW B 10 A_Look;
		Loop;
	See:
		P6TW AABB 3 A_P6Chase;
		Loop;
	Melee:
		P6TW C 8 A_FaceTarget;
		P6TW C 5 A_P6Hit(6, 9);
		P6TW A 16;   // BAL (dev25) 3: was A 8
		Goto See;
	Pain:
		P6TW D 3;
		P6TW D 3 A_Pain;
		Goto See;
	Death:
		P6TW E 4 A_P6Bleed;
		P6TW F 4 A_Scream;
		P6TW G 4 A_NoBlocking;
		P6TW H 4;
		P6TW I 4 A_P6Pool;
		P6TW J -1;
		Stop;
	}
}

// ---------------------------------------------------------------- the Hill's people, now enemies
// A staffer: quick and weak, 40 health, a shove of 5-8.
class VrkP6Staffer : VrkP6Foe
{
	Default { Health 40; Speed 11; Tag "Staffer"; }
	override void PostBeginPlay() { Super.PostBeginPlay(); koMessage = "$P6_KO_STAFFER"; }
	States
	{
	Spawn:
		P6SF A 10 A_Look;
		P6SF B 10 A_Look;
		Loop;
	See:
		P6SF AABB 2 { if (!VrkEnemyTactics.Step(self,2)) A_P6Chase(); }
		Loop;
	Melee:
		P6SF C 7 A_FaceTarget;
		P6SF C 4 A_P6Hit(5, 8);
		P6SF A 12;   // BAL (dev25) 3: was A 6
		Goto See;
	TacticsJump:
		P6SF C 28 A_FaceTarget;
		P6SF C 1 { VrkEnemyTactics.Jump(self); }
		P6SF A 28;
		P6SF B 12;
		Goto See;
	Pain:
		P6SF D 3;
		P6SF D 3 A_Pain;
		Goto See;
	Death:
		P6SF E 4 A_P6Bleed;
		P6SF F 4 A_Scream;
		P6SF G 4 A_NoBlocking;
		P6SF H 4;
		P6SF I 4 A_P6Pool;
		P6SF J -1;
		Stop;
	}
}

// A lobbyist: throws cards that cut (three, 6-10 each), 55 health.
class VrkP6Lobbyist : VrkP6Foe
{
	Default { Health 55; Speed 7; MaxTargetRange 700; MinMissileChance 120; Tag "Lobbyist"; }
	override void PostBeginPlay() { Super.PostBeginPlay(); koMessage = "$P6_KO_LOBBYIST"; }
	void A_Cards()
	{
		if (target == null || frozenTics > 0) return;
		for (int i = -1; i <= 1; i++) A_SpawnProjectile("VrkP6Card", 36, 0, i * 6, CMF_OFFSETPITCH, -1);
	}
	States
	{
	Spawn:
		P6LB A 10 A_Look;
		P6LB B 10 A_Look;
		Loop;
	See:
		P6LB AABB 3 A_P6Chase(true);
		Loop;
	Missile:
		P6LB C 12 A_FaceTarget;
		P6LB C 6 A_Cards;
		P6LB A 10 A_VrkRecover(60);
		Goto See;
	Melee:
		P6LB C 8 A_FaceTarget;
		P6LB C 4 A_P6Hit(6, 9);
		P6LB A 8;
		Goto See;
	Pain:
		P6LB D 3;
		P6LB D 3 A_Pain;
		Goto See;
	Death:
		P6LB E 4 A_P6Bleed;
		P6LB F 4 A_Scream;
		P6LB G 4 A_NoBlocking;
		P6LB H 4;
		P6LB I 4 A_P6Pool;
		P6LB J -1;
		Stop;
	}
}

// A glossy business card with an edge: 6-10.
class VrkP6Card : Actor
{
	Default { Projectile; Radius 6; Height 8; Speed 15; Scale 0.8; DamageFunction (random(4, 7)); +FORCEXYBILLBOARD; +THRUSPECIES; Species "VrkCrowd"; }   // BAL (dev25) 3: was random(6, 10)
	States
	{
	Spawn: P6CD AB 3; Loop;
	Death: P6CD A 6 A_FadeOut(0.2); Wait;
	}
}

// A member of the press scrum: 90 health each; the pack (below) moves them as one and charges.
class VrkP6Scrum : VrkP6Foe
{
	VrkP6ScrumPack pack;
	Vector2 slot;
	Default { Health 90; Speed 0; PainChance 40; Radius 14; Tag "Press"; }
	override void PostBeginPlay() { Super.PostBeginPlay(); koMessage = "$P6_KO_SCRUM"; }
	void A_ScrumThink()
	{
		if (pack == null || frozenTics > 0) return;
		if (turnedTics > 0) { A_P6Chase(); return; }
		let p = players[0].mo;
		if (p != null) { A_Face(p, 15); target = p; }
		double a = pack.angle;
		Vector2 fwd = (cos(a), sin(a)), side = (-sin(a), cos(a));
		Vector2 want = pack.pos.xy + fwd * slot.x + side * slot.y;
		Vector2 d = want - pos.xy;
		double len = d.Length();
		if (len > 2) TryMove(pos.xy + d.Unit() * min(len, 9.0), false);
		if (p != null && pack.active && Distance2D(p) < 70 && random(0, 12) == 0) SetStateLabel("Melee");
	}
	States
	{
	Spawn:
	See:
		P6SC A 3 A_ScrumThink;
		P6SC B 3 A_ScrumThink;
		Loop;
	Melee:
		P6SC C 6 A_FaceTarget;
		P6SC C 4 A_P6Hit(6, 10);
		P6SC A 6;
		Goto See;
	Pain:
		P6SC D 3;
		P6SC D 3 A_Pain;
		Goto See;
	Death:
		P6SC E 4 A_P6Bleed;
		P6SC F 4 A_Scream;
		P6SC G 4 A_NoBlocking;
		P6SC H 4;
		P6SC I 4 A_P6Pool;
		P6SC J -1;
		Stop;
	}
}

// The scrum as one body: an invisible point that walks, then charges, at Vran; the members hold places round it.
class VrkP6ScrumPack : Actor
{
	Array<VrkP6Scrum> members;
	bool active;
	int barkWait;
	int arenaId;

	Default { Radius 8; Height 16; +NOBLOCKMAP; +NOGRAVITY; +NOINTERACTION; RenderStyle "None"; }
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		static const double sx[] = { 0, 0, 0, -30, -30, -30, -60 };
		static const double sy[] = { -40, 0, 40, -60, -20, 20, 0 };
		for (int i = 0; i < 7; i++)
		{
			Vector2 fwd = (cos(angle), sin(angle)), side = (-sin(angle), cos(angle));
			let m = VrkP6Scrum(Spawn("VrkP6Scrum", (pos.xy + fwd * sx[i] + side * sy[i], floorz)));
			if (m == null) continue;
			m.pack = self;
			m.slot = (sx[i], sy[i]);
			m.angle = angle;
			members.Push(m);
		}
	}
	int Left()
	{
		int n = 0;
		for (int i = 0; i < members.Size(); i++) if (members[i] != null && members[i].health > 0) n++;
		return n;
	}
	override void Tick()
	{
		if ((isFrozen() || VrkTKGrip.Held(self))) return;
		let p = players[0].mo;
		if (p == null) return;
		double d = Distance2D(p);
		if (!active && d < 700 && CheckSight(p)) active = true;
		if (!active || Left() == 0) return;
		double want = atan2(p.pos.y - pos.y, p.pos.x - pos.x);
		angle = want;
		double sp = d < 480 ? 5.0 : 2.6;          // within reach of a microphone: it charges
		if (d > 60) SetOrigin((pos.xy + (cos(want), sin(want)) * sp, pos.z), true);
		if (barkWait > 0) barkWait--;
		else if (d < 500)
		{
			let h = VrkHandler.Get();
			VrkP6Scrum who = null;
			for (int i = 0; i < members.Size(); i++) if (members[i] != null && members[i].health > 0) { who = members[i]; break; }
			if (h != null && who != null && h.Bark("$P6_SCRUM", false, who)) barkWait = 35 * 6;
		}
	}
	States { Spawn: TNT1 A -1; Stop; }
}

// A riot police officer on the lawn: 70 health, a shield that takes most of what comes from the front (bullets and
// blows x0.35; explosions, fire and lightning go round it), a baton of 10-14.
class VrkP6Riot : VrkP6Foe
{
	Default { Health 55; Speed 8; PainChance 50; Tag "Riot officer"; }   // BAL (dev25) 2: was Health 70
	override void PostBeginPlay() { Super.PostBeginPlay(); frontArmour = 0.5; koMessage = "$P6_KO_RIOT"; }   // BAL (dev25) 2: was frontArmour = 0.35
	States
	{
	Spawn:
		P6RO A 10 A_Look;
		P6RO B 10 A_Look;
		Loop;
	See:
		P6RO AABB 3 A_P6Chase;
		Loop;
	Melee:
		P6RO C 9 A_FaceTarget;
		P6RO C 5 A_P6Hit(7, 10);   // BAL (dev25) 2: was A_P6Hit(10, 14)
		P6RO A 8;
		Goto See;
	Pain:
		P6RO D 3;
		P6RO D 3 A_Pain;
		Goto See;
	Death:
		P6RO E 4 A_P6Bleed;
		P6RO F 4 A_Scream;
		P6RO G 4 A_NoBlocking;
		P6RO H 4;
		P6RO I 4 A_P6Pool;
		P6RO J -1;
		Stop;
	}
}

// =====================================================================================================================
// the front bench and the dark wizard (bosses: +BOSS; the handler draws their bar)
// =====================================================================================================================
class VrkP6Boss : VrkP6Foe
{
	String bossKey;          // LANGUAGE key of the name on the bar
	int maxHp;
	int attackWait;
	bool shorterEncounter, encounterAdjusted;

	Default
	{
		+BOSS
		+DONTMORPH
		+NOTARGETSWITCH
		PainChance 16;
		Mass 1000;
		Scale 0.6;
		Radius 20;
		Height 64;
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		noRaise = true;
		maxHp = SpawnHealth();
		target = players[0].mo;
	}
	override void Tick()
	{
		// Spawn's PostBeginPlay sets difficulty health after the handler has configured this actor.
		if (shorterEncounter && !encounterAdjusted)
		{
			encounterAdjusted = true;
			A_SetHealth(max(1,health*3/4));
			maxHp = health;
		}
		Super.Tick();
		if (attackWait > 0) attackWait--;
	}
}

// The Whip: 900 health, fast (15); her lash of red lightning reaches 440 and cuts for 10-16. The Ice Bolt holds her
// properly (three seconds, double damage while frozen).
// BAL (dev25) 7: now 1000-1400 by skill, a lash of 8-12 and a longer pause after it; frozen bosses take x1.5, not x2.
class VrkP6Whip : VrkP6Boss
{
	Default { Health 900; Speed 15; MeleeRange 440; MaxTargetRange 440; Tag "The Whip"; }
	override void PostBeginPlay()
	{
		Super.PostBeginPlay(); iceWeak = true; bossKey = "$P6_BOSS_WHIP"; koMessage = "$P6_KO_WHIP";
		// BAL (dev25) 7: was 900 on every setting; now by skill
		static const int whipHp[] = { 1000, 1100, 1200, 1300, 1400 };
		int whipStart = whipHp[VrkB9Balance.SkillNow()];
		A_SetHealth(whipStart);
		maxHp = whipStart;
	}
	void A_Lash()
	{
		if (target == null || frozenTics > 0) return;
		A_StartSound("weapons/plasmax", CHAN_WEAPON, CHANF_DEFAULT, 0.7);
		Vector3 from = pos + (cos(angle) * 16, sin(angle) * 16, height * 0.6);
		double d = Distance2D(target);
		bool hit = d < 460 && abs(DeltaAngle(angle, AngleTo(target))) < 18 && CheckSight(target);
		Vector3 to = hit ? target.pos + (0, 0, target.height * 0.5) : from + (cos(angle) * 440, sin(angle) * 440, 0);
		VrkP6Bolt.Draw(from, to, 1);
		if (hit) target.DamageMobj(self, self, random(8, 12), 'Electric');   // BAL (dev25) 7: was random(10, 16)
	}
	States
	{
	Spawn:
		P6WH A 10 A_Look;
		Loop;
	See:
		P6WH AABB 2 A_P6Chase;
		Loop;
	Melee:
	Missile:
		P6WH C 12 A_FaceTarget;
		P6WH C 4 Bright A_Lash;
		P6WH A 16;   // BAL (dev25) 7: was A 10
		Goto See;
	Pain:
		P6WH D 4;
		Goto See;
	Death:
		P6WH E 5 A_P6Bleed;
		P6WH F 5 A_Scream;
		P6WH G 5 A_NoBlocking;
		P6WH H 5 A_P6Bleed;
		P6WH I 5 A_P6Pool;
		P6WH J -1;
		Stop;
	}
}

// The Finance Critic: 1400 health, slow (5), armoured from the front (bullets and blows x0.25); throws ledgers that
// burst (30 over 110) and conjures filing cabinets (160 health, up to four) to wall himself in. The mortar and Ember go
// over the top.
class VrkP6Critic : VrkP6Boss
{
	int cabinetWait;
	Default { Health 1400; Speed 5; MaxTargetRange 900; MinMissileChance 60; Radius 24; Tag "The Finance Critic"; }
	override void PostBeginPlay() { Super.PostBeginPlay(); frontArmour = 0.25; bossKey = "$P6_BOSS_CRITIC"; koMessage = "$P6_KO_CRITIC"; cabinetWait = 35 * 4; }
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || health <= 0 || frozenTics > 0 || (isFrozen() || VrkTKGrip.Held(self))) return;
		if (--cabinetWait <= 0 && target != null)
		{
			cabinetWait = 35 * 10;
			int have = 0;
			let it = ThinkerIterator.Create("VrkP6Cabinet");
			Actor c;
			while ((c = Actor(it.Next())) != null) if (c.health > 0) have++;
			if (have < 4)
			{
				double a = AngleTo(target) + frandom(-35, 35);
				Vector2 at = pos.xy + (cos(a), sin(a)) * 72;
				let cab = Spawn("VrkP6Cabinet", (at, floorz));
				if (cab != null)
				{
					cab.angle = a;
					if (!cab.TestMobjLocation() || TexMan.GetName(cab.floorpic) == "P6SPIKES") cab.Destroy();
					else A_StartSound("misc/teleport", CHAN_BODY, CHANF_DEFAULT, 0.5);
				}
			}
		}
	}
	void A_Ledger()
	{
		if (target == null || frozenTics > 0) return;
		let m = A_SpawnProjectile("VrkP6Ledger", 40, 0, frandom(-4, 4), CMF_AIMDIRECTION | CMF_ABSOLUTEPITCH, -18);
		if (m != null)
		{
			double d = Distance2D(target);
			double t = d / 16.0;
			m.Vel3DFromAngle(16, AngleTo(target) + frandom(-4, 4), 0);
			m.vel.z = (target.pos.z - m.pos.z) / max(1.0, t) + 0.5 * m.GetGravity() * t;
		}
	}
	States
	{
	Spawn:
		P6FN A 10 A_Look;
		Loop;
	See:
		P6FN AABB 4 A_P6Chase(true);
		Loop;
	Melee:
	Missile:
		P6FN C 14 A_FaceTarget;
		P6FN C 6 A_Ledger;
		P6FN A 14 A_VrkRecover(30);
		Goto See;
	Pain:
		P6FN D 4;
		Goto See;
	Death:
		P6FN E 6 A_P6Bleed;
		P6FN F 6 A_Scream;
		P6FN G 6 A_NoBlocking;
		P6FN H 6 A_P6Bleed;
		P6FN I 6 A_P6Pool;
		P6FN J -1;
		Stop;
	}
}

class VrkP6Ledger : Actor
{
	Default { Projectile; -NOGRAVITY; Gravity 0.5; Radius 8; Height 8; Speed 16; Damage 0; +FORCEXYBILLBOARD; Scale 0.7; +THRUSPECIES; Species "VrkCrowd"; }
	void A_LedgerBoom()
	{
		A_StartSound("weapons/rocklx", CHAN_BODY, CHANF_DEFAULT, 0.6);
		A_Explode(30, 110, 0, false, 20);
	}
	States
	{
	Spawn: P6LG ABCD 3; Loop;
	Death: P6LG E 3 Bright A_LedgerBoom; P6LG FGH 4 Bright; Stop;
	}
}

// a conjured filing cabinet: solid cover, 160 health, falls apart
class VrkP6Cabinet : Actor
{
	Default { Health 160; Radius 16; Height 56; Mass 10000; +SOLID; +SHOOTABLE; +NOBLOOD; +DONTTHRUST; +FORCEXYBILLBOARD; +NOTAUTOAIMED; Scale 0.6; Tag "Filing cabinet"; }
	States
	{
	Spawn: P6CB A 4 Bright; P6CB B 4 Bright; P6CB C -1; Stop;
	Death: P6CB D 4 A_NoBlocking; P6CB D 6 A_FadeOut(0.25); Wait;
	}
}

// The House Leader: 700 health; never leaves the Table. Every four seconds he turns the nearest thrall corpse back
// into a thrall (each corpse once), until he is killed; a dark bolt now and then (10-14).
class VrkP6HouseLeader : VrkP6Boss
{
	int raiseWait;
	Default { Health 700; Speed 0; MaxTargetRange 1200; MinMissileChance 40; +DONTTHRUST; Tag "The House Leader"; }
	override void PostBeginPlay() { Super.PostBeginPlay(); bossKey = "$P6_BOSS_HOUSE"; koMessage = "$P6_KO_HOUSE"; raiseWait = 35 * 4; }
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || health <= 0 || frozenTics > 0 || (isFrozen() || VrkTKGrip.Held(self))) return;
		if (--raiseWait <= 0)
		{
			raiseWait = 35 * 4;
			let h = VrkP6Handler.Find();
			if (h != null && h.RaiseOne(self, 1400) && InStateSequence(CurState, ResolveState("See"))) SetStateLabel("Raise");
		}
	}
	void A_DarkBolt()
	{
		if (target == null || frozenTics > 0) return;
		A_SpawnProjectile("VrkP6DarkBolt", 44, 0, frandom(-3, 3));
	}
	States
	{
	Spawn:
		P6HL A 10 A_Look;
		Loop;
	See:
		P6HL A 6 A_P6Chase(true);
		P6HL B 6 A_P6Chase(true);
		Loop;
	Raise:
		P6HL C 20 Bright;
		Goto See;
	Melee:
	Missile:
		P6HL C 12 A_FaceTarget;
		P6HL C 6 Bright A_DarkBolt;
		P6HL A 20 A_VrkRecover(50);
		Goto See;
	Pain:
		P6HL D 4;
		Goto See;
	Death:
		P6HL E 5 A_P6Bleed;
		P6HL F 5 A_Scream;
		P6HL G 5 A_NoBlocking;
		P6HL H 5 A_P6Bleed;
		P6HL I 5 A_P6Pool;
		P6HL J -1;
		Stop;
	}
}

// a dark bolt: black smoke round a red core, 10-14
class VrkP6DarkBolt : Actor
{
	Default { Projectile; Radius 8; Height 10; Speed 17; DamageFunction (random(10, 14)); RenderStyle "Translucent"; Alpha 0.95; +FORCEXYBILLBOARD; +BRIGHT; Scale 0.7; +THRUSPECIES; Species "VrkCrowd"; }
	override void PostBeginPlay() { Super.PostBeginPlay(); A_SetTranslation('P6Red'); }
	override void Tick()
	{
		Super.Tick();
		if (!bDestroyed && bMissile && (level.maptime % 3) == 0) { let s = Spawn("VrkP6Sparkle", pos); if (s != null) s.frame = 3; }
	}
	States
	{
	Spawn: P6DB AB 3; Loop;
	Death: P6DB CD 4; Stop;
	}
}

// fire raining from the gallery: falls, bursts (16 over 72)
class VrkP6FireRain : Actor
{
	Default { Projectile; -NOGRAVITY; Gravity 0.6; Radius 8; Height 10; Speed 1; Damage 0; +FORCEXYBILLBOARD; +BRIGHT; Scale 0.8; +THRUSPECIES; Species "VrkCrowd"; }
	override void PostBeginPlay() { Super.PostBeginPlay(); A_SetTranslation('P6Red'); }
	void A_RainBurst() { A_StartSound("imp/shotx", CHAN_BODY, CHANF_DEFAULT, 0.5); A_Explode(16, 72, 0, false, 24); }
	States
	{
	Spawn: P6FB AB 3; Loop;
	Death: P6FB C 3 A_RainBurst; P6FB D 6; Stop;
	}
}

// =====================================================================================================================
// THE LEADER OF THE OPPOSITION, THE DARK WIZARD (invented; resembles no real politician). The handler sets his stage:
//   1 the floor: walks, a red beam from the forehead (4 every two tics while it holds, turning 2.5 degrees a tic),
//     dark bolts in threes, a shout that throws Vran back (8, and 22 of push) when he is within 220. 1800 health.
//   2 the gallery: stands on the public gallery; fire rains round Vran (five every two seconds), the red beam. 1200
//     health. Beam against beam (the Mind Beam on him while his beam is out) starts the aiming mini-game.
//   3 the Correction: huge at the far end, nothing but the Correction touches him; three wards, one per charge.
// =====================================================================================================================
class VrkP6Wizard : VrkP6Boss
{
	int mode;                // 0 waiting (the scene), 1 floor, 2 gallery, 3 the Correction
	int beamTics;            // the red beam is out
	int shoutWait, boltWait, rainWait, beamWait;
	int wards;
	Vector3 home;            // where he stands for stages two and three
	int clashTics;           // tics the two beams have touched
	// dev32: the tearing spell (vrk_disarm.zs). Stages one and two only (the Correction needs no gun): Vran in sight
	// with a gun or blade, within 300 on the floor or 560 from the gallery: he holds out the staff, a red ring closing
	// on him for 0.7 s with his line; then a red bolt to Vran's hands tears the weapon away (reach 340 / 620: out of
	// sight or out of reach, it fails). 18 s apart, never while his beam is out.
	VrkDisarmMove dvTear;
	bool tearing;

	Default { Health 1800; Speed 7; MaxTargetRange 1600; Radius 22; Height 72; Scale 0.62; Tag "The Leader of the Opposition"; }
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		bossKey = "$P6_BOSS_OPP";
		koMessage = "$P6_KO_OPP";
		bDormant = true;
		bShootable = false;
		shoutWait = 35 * 6; boltWait = 35 * 2; rainWait = 35 * 2; beamWait = 35 * 4;
	}

	override void Freeze(int t) {}           // the Ice Bolt does not hold him

	void Wake(int m, int hp)
	{
		mode = m;
		bDormant = false;
		bShootable = true;
		bInvulnerable = false;
		A_SetHealth(hp);
		maxHp = hp;
		target = players[0].mo;
		beamTics = 0;
		clashTics = 0;
		if (m == 1) SetStateLabel("See");
		else { SetStateLabel("Stand"); bNoGravity = false; }
		if (m == 3)
		{
			wards = 3;
			bInvulnerable = true;              // only the Correction (the handler) touches him now
			scale = (1.7, 1.7);
			A_SetSize(40, 150);
			sprite = GetSpriteIndex("P6DG");
			frame = 0;
		}
	}

	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (mode == 0 || mode == 3) return 0;
		let h = VrkP6Handler.Find();
		if (VrkP6Foe.CoreMod(mod) == 'MindBeam' && beamTics > 0)   // b7: the core's Mind Beam is 'VrkBeam'
		{
			clashTics++;
			if (h != null && clashTics >= 3) h.BeamsMeet(self);
		}
		// stages one and two end at his last point of health: the handler moves him on (he dies only to the Correction)
		if ((mode == 1 || mode == 2) && damage >= health && !(flags & DMG_FORCED))
		{
			damage = max(0, health - 1);
			if (h != null) h.WizardDown(self);
			if (damage <= 0) return 0;
		}
		return Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || health <= 0 || mode == 0 || (isFrozen() || VrkTKGrip.Held(self)) || VrkTKAerialRetaliation.Active(self)) return;
		let p = players[0].mo;
		if (p == null) return;
		if (frozenTics > 0) return;
		if (shoutWait > 0) shoutWait--;
		if (boltWait > 0) boltWait--;
		if (rainWait > 0) rainWait--;
		if (beamWait > 0) beamWait--;
		if (mode >= 2)
		{
			// he stays where he was put: on the gallery, or huge at the far end
			if ((pos.xy - home.xy).Length() > 4) SetOrigin(home, true);
			vel.xy = (0, 0);
			A_Face(p, 6);
		}
		// dev32: the tearing spell (see dvTear above)
		if (mode == 1 || mode == 2)
		{
			if (dvTear == null) dvTear = VrkDisarmMove.Make(self, "$BARK_DARKOPP_DISARM", 300, 340, 1.3, 35 * 18, 'None', 0xFF2818);
			dvTear.sightOnly = mode == 2;
			dvTear.startRange = mode == 1 ? 300 : 560;
			dvTear.reach = mode == 1 ? 340 : 620;
			dvTear.Tick();
			if (tearing)
			{
				if (dvTear.wind > 0) { A_Face(p, 8); if (mode == 1) vel.xy = (0, 0); return; }
				tearing = false;
				Vector3 from = pos + (cos(angle) * 20, sin(angle) * 20, height * 0.8);
				VrkP6Bolt.Draw(from, p.pos + (0, 0, p.height * 0.6), 1);
				A_StartSound("weapons/plasmax", CHAN_WEAPON, CHANF_DEFAULT, 0.7);
				dvTear.Strike(p);
				return;
			}
			if (beamTics == 0 && dvTear.Ready(p))
			{
				tearing = true;
				vel.xy = (0, 0);
				dvTear.Begin(p);
				SetStateLabel("Tear");
				return;
			}
		}
		else tearing = false;
		// the red beam
		if (beamTics > 0)
		{
			beamTics--;
			A_Face(p, 2.5);
			if ((beamTics % 2) == 0)
			{
				FTranslatedLineTarget t;
				double pt = AimLineAttack(angle, 2000, t, 0, ALF_CHECK3D);
				if (t.linetarget == null) pt = PitchTo(p, height * 0.85, p.height * 0.5);
				Vector3 from = pos + (cos(angle) * 20, sin(angle) * 20, height * 0.85);
				Vector3 dir = (cos(angle) * cos(pt), sin(angle) * cos(pt), -sin(pt));
				FLineTraceData tr;
				LineTrace(angle, 2000, pt, TRF_THRUACTORS, height * 0.85, 0, 0, tr);
				double len = tr.Distance;
				// does it pass Vran?
				Vector3 toP = p.pos + (0, 0, p.height * 0.5) - from;
				double along = toP dot dir;
				if (along > 0 && along < len + 20)
				{
					Vector3 closest = from + dir * along;
					Vector3 miss = p.pos + (0, 0, p.height * 0.5) - closest;
					if (miss.xy.Length() < p.radius + 10 && abs(miss.z) < p.height * 0.6 && (beamTics % 4) == 0)
						p.DamageMobj(self, self, 4, 'Fire');
				}
				VrkP6Bolt.Draw(from, from + dir * min(len, 1400), 1);
			}
			if (beamTics == 0) { clashTics = 0; beamWait = mode == 3 ? 35 * 7 : 35 * 5; }
			return;
		}
		if (mode == 1 && shoutWait == 0 && Distance2D(p) < 220 && CheckSight(p))
		{
			shoutWait = 35 * 8;
			A_StartSound("misc/teleport", CHAN_VOICE);
			p.Thrust(22, AngleTo(p));
			p.vel.z += 4;
			p.DamageMobj(self, self, 8, 'Word');
			for (int i = 0; i < 12; i++) { let s = Spawn("VrkP6Sparkle", pos + (0, 0, 40)); if (s != null) { double a = i * 30; s.vel = (cos(a) * 9, sin(a) * 9, 0); s.frame = 3; } }
			SetStateLabel("Cast");
			return;
		}
		if (beamWait == 0 && CheckSight(p))
		{
			beamTics = mode == 3 ? 50 : 40;
			A_StartSound("weapons/plasmaf", CHAN_WEAPON);
			if (mode == 3) SetStateLabel("GiantCast"); else SetStateLabel("Cast");
			return;
		}
		if (boltWait == 0 && CheckSight(p))
		{
			boltWait = mode == 3 ? 35 * 2 : 35 * 3;
			int n = mode == 3 ? 5 : 3;
			for (int i = 0; i < n; i++)
			{
				let b = SpawnMissileAngle("VrkP6DarkBolt", AngleTo(p) + (i - (n - 1) / 2.0) * 7, 0);
				if (b != null) { b.SetZ(pos.z + height * 0.7); b.vel.z = (p.pos.z + p.height * 0.5 - b.pos.z) / max(1.0, Distance2D(p) / b.Speed); }
			}
			if (mode != 3) SetStateLabel("Cast");
		}
		if (mode == 2 && rainWait == 0)
		{
			rainWait = 35 * 2;
			for (int i = 0; i < 5; i++)
			{
				Vector2 at = p.pos.xy + (frandom(-200, 200), frandom(-200, 200));
				Sector s = Level.PointInSector(at);
				if (s == null) continue;
				double cz = s.ceilingplane.ZAtPoint(at) - 12;
				let f = Spawn("VrkP6FireRain", (at, cz));
				if (f != null) { f.target = self; f.vel = (0, 0, -2); }
			}
		}
	}

	States
	{
	Spawn:
		P6DW A -1;
		Stop;
	Stand:
		P6DW A 10;
		Loop;
	See:
		P6DW BBCC 4 A_P6Chase;
		Loop;
	Melee:
	Missile:
		P6DW A 4;
		Goto See;
	Cast:
		P6DW D 16 Bright;
		P6DW A 0 { if (mode == 1) return ResolveState("See"); return ResolveState("Stand"); }
		Stop;
	Tear:                                   // dev32: the tearing spell, held for the wind-up
		P6DW D 28 Bright;
		P6DW A 0 { if (mode == 1) return ResolveState("See"); return ResolveState("Stand"); }
		Stop;
	GiantCast:
		P6DG A 20 Bright;
		P6DG A -1;
		Stop;
	Giant:
		P6DG A -1;
		Stop;
	Pain:
		P6DW E 4;
		P6DW A 0 { if (mode == 1) return ResolveState("See"); if (mode == 3) return ResolveState("Giant"); return ResolveState("Stand"); }
		Stop;
	Death:
		P6DW F 6 A_P6Bleed;
		P6DW G 6 A_Scream;
		P6DW H 6 A_NoBlocking;
		P6DW I 6 A_P6Bleed;
		P6DW J 6 A_P6Pool;
		P6DW K -1;
		Stop;
	}
}

// his three wards in stage three: red rings that turn round him; each Correction breaks one
class VrkP6Ward : Actor
{
	int k;
	Default { +NOINTERACTION; +NOBLOCKMAP; +FORCEXYBILLBOARD; +BRIGHT; RenderStyle "Add"; Scale 1.2; Alpha 0.8; }
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		let w = VrkP6Wizard(master);
		if (w == null || w.health <= 0 || w.wards <= k) { Destroy(); return; }
		double a = level.maptime * 3 + k * 120;
		SetOrigin(w.pos + (cos(a) * 70, sin(a) * 70, 60 + k * 30), true);
	}
	States { Spawn: P6WR A -1; Stop; }
}

// =====================================================================================================================
// scenery that breaks: the chamber's benches (cover that breaks; health and Focus inside), the riot barriers
// =====================================================================================================================
class VrkP6Bench : Actor
{
	Default { Health 220; Radius 30; Height 34; Mass 10000; +SOLID; +SHOOTABLE; +NOBLOOD; +DONTTHRUST; +NOTAUTOAIMED; +FORCEXYBILLBOARD; Scale 0.7; Tag "Bench"; }
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		int r = Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
		if (health > 0 && health < 110) frame = 1;
		return r;
	}
	void A_BenchBreak()
	{
		A_NoBlocking();
		A_StartSound("misc/gibbed", CHAN_BODY, CHANF_DEFAULT, 0.4);
		for (int i = 0; i < 2; i++)
		{
			let f = Spawn(i == 0 ? "VrkBurritoHalf" : "VrkFocusShard", pos + (frandom(-10, 10), frandom(-10, 10), 16));
			if (f != null) { f.vel = (frandom(-2, 2), frandom(-2, 2), 4); f.bDropped = true; }
		}
	}
	States
	{
	Spawn: P6BN A -1; P6BN B -1; Stop;
	Death: P6BN C -1 A_BenchBreak; Stop;
	}
}

class VrkP6Barrier : Actor
{
	Default { Health 300; Radius 24; Height 40; Mass 10000; +SOLID; +SHOOTABLE; +NOBLOOD; +DONTTHRUST; +NOTAUTOAIMED; +FORCEXYBILLBOARD; Scale 0.6; Tag "Barrier"; }
	States
	{
	Spawn: P6HW A -1; Stop;
	Death: P6HW A 4 A_NoBlocking; P6HW A 4 A_FadeOut(0.25); Wait;
	}
}

// the Canada Day tent and its stores (scenery; the mortar lies in front of it)
class VrkP6HillProp : Actor
{
	Default { Radius 16; Height 40; +FORCEXYBILLBOARD; +NOTAUTOAIMED; Scale 0.8; }
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		frame = clamp(args[0], 0, 3);
		if (args[0] == 1) { scale = (1.6, 1.6); A_SetSize(16, 64); }
		bSolid = args[1] != 0;
	}
	States { Spawn: P6HW A -1; P6HW B -1; P6HW C -1; P6HW D -1; Stop; }
}
