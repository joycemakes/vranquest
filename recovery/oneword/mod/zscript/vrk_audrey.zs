// Audrey: Vran's companion. Follows him from the meeting on, keeps close, runs to catch up (and is quietly moved
// next to him if she is left far behind or stuck), steps out of his line of fire, cannot be hurt by him, cowers when
// people crowd her, and is knocked out (never killed) when her health runs out.
// Sprites: A walk_a, B stand, C walk_b, D cower (8 angles); E pain, F..J down.

class VrkAudrey : Actor
{
	bool following;
	bool down;
	int downTics;
	int stuckTics;
	int cowerTics;
	int regenTics;
	int walkFrame;
	int healWait;         // tics until she can patch him up again
	bool healing;         // on her way to him with the plasters
	int noSightTics;
	Array<double> trailX;
	Array<double> trailY;

	Default
	{
		Health 100;
		Radius 14;
		Height 54;
		Mass 100;
		Speed 7;
		Scale 0.5;
		+SHOOTABLE
		+SOLID
		+FORCEXYBILLBOARD
		+NOBLOOD
		+FLOORCLIP
		+CANPASS
		+NOTAUTOAIMED
		+DROPOFF
		+SLIDESONWALLS
		+NOTELEFRAG
		+FRIENDLY
		MaxStepHeight 24;
		MaxDropoffHeight 64;
		PainChance 0;
		Tag "$VRK_TAG_AUDREY";
	}

	States
	{
	Spawn:
		AUDR B 2 A_AudreyThink;
		Loop;
	Walk:
		AUDR A 2 A_AudreyThink;
		Loop;
	Cower:
		AUDR D 2 A_AudreyThink;
		Loop;
	Hurt:
		AUDR E 6;
		AUDR B 2;
		Goto Spawn;
	Down:
		AUDR E 5;
		AUDR F 5;
		AUDR G 5;
		AUDR H 5;
		AUDR I 5;
		AUDR J -1;
		Stop;
	}

	bool CanBeTargeted() { return !down && health > 0 && bShootable; }

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		VrkTopFigure.Attach(self, 1);
	}

	// Vran walks straight through her; she never blocks him in a doorway.
	override bool CanCollideWith(Actor other, bool passive)
	{
		if (other.player != null) return false;
		if (other is "VrkThrown") return false;
		return Super.CanCollideWith(other, passive);
	}

	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (down) return 0;
		// b9 (playtest six item 2): Vran's blows hurt her, a fair bit (six tenths of what they do to anyone else). If she
		// goes down she is out for four seconds with stars and her worst shout, then gets up angry. Never killed, never
		// removed, and it is not the crowd's knock-out (no checkpoint): no quest can be lost through her.
		if (source != null && source.player != null)
		{
			let hh = VrkHandler.Get();
			if (hh != null && hh.SceneOpen()) return 0;
			if (inflictor != null && inflictor is "VrkThrown") { if (hh != null) hh.AudreyHitByVran(); return 0; }
			int d = max(1, int(damage * 0.6));
			if (d >= health) { B9VranKO(); return 0; }
			if (hh != null) hh.AudreyHitByVran();
			int r9 = Super.DamageMobj(inflictor, source, d, mod, flags | DMG_NO_FACTOR, angle);
			if (!down && health > 0) SetStateLabel("Hurt");
			return r9;
		}
		if (inflictor != null && inflictor is "VrkThrown") return 0;
		let h = VrkHandler.Get();
		if (h != null && h.SceneOpen()) return 0;
		if (h != null) h.AudreyHurt(self);   // B2: a scream from the hit pool, often but not every time
		regenTics = 0;
		if (damage >= health)
		{
			if (G_SkillPropertyInt(SKILLP_ACSReturn) == 0)
			{
				// Just Here for the Film: she cannot be knocked out
				if (health > 1) Super.DamageMobj(inflictor, source, health - 1, mod, flags | DMG_NO_PAIN, angle);
				return 0;
			}
			KnockOut();
			return 0;
		}
		int r = Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
		if (!down && health > 0) SetStateLabel("Hurt");
		return r;
	}

	int b9UpTics;         // b9: > 0 while she is down from Vran's blow; she gets up when it runs out
	void B9VranKO()
	{
		down = true;
		b9UpTics = 35 * 4;
		A_SetHealth(1);
		bShootable = false;
		vel = (0, 0, 0);
		A_StartSound("*death", CHAN_VOICE);
		SetStateLabel("Down");
		Spawn("VrkStars", pos + (0, 0, 14));
		let h = VrkHandler.Get();
		if (h != null) { h.barkCooldown = 0; h.Bark("$VRK_AUDH_8", true, self); }
		Console.PrintfEx(PRINT_NONOTIFY, "VRKB9 Audrey knocked down by Vran: up in 4 s");
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || b9UpTics <= 0 || isFrozen()) return;
		if (--b9UpTics > 0) return;
		down = false;
		bShootable = true;
		A_SetHealth(60);
		SetStateLabel("Spawn");
		let h = VrkHandler.Get();
		if (h != null) { h.barkCooldown = 0; h.Bark("$VRK_B9_AUDANGRY" .. random(1, 3), true, self); }
		Console.PrintfEx(PRINT_NONOTIFY, "VRKB9 Audrey up again, angry");
	}

	void KnockOut()
	{
		down = true;
		A_SetHealth(1);
		bShootable = false;
		A_StartSound("*death", CHAN_VOICE);
		SetStateLabel("Down");
		let h = VrkHandler.Get();
		if (h != null) h.AudreyKnockedOut();
	}

	void Revive(Vector3 where, double ang)
	{
		down = false;
		bShootable = true;
		A_SetHealth(100);
		SetOrigin(where, false);
		angle = ang;
		vel = (0, 0, 0);
		trailX.Clear();
		trailY.Clear();
		stuckTics = 0;
		ClearInterpolation();
		SetStateLabel("Spawn");
	}

	// ---- following
	void PlaceNear(Actor p, double dist = 56)
	{
		// try behind him, then to his right, left, in front
		static const double offs[] = { 180, 135, 225, 90, 270, 0 };
		for (int i = 0; i < 6; i++)
		{
			double a = p.angle + offs[i];
			for (double dd = dist; dd <= dist * 2.5; dd += dist * 0.75)
			{
				Vector2 spot = p.pos.xy + (cos(a), sin(a)) * dd;
				FLineTraceData t;
				if (p.LineTrace(a, dd + radius + 4, 0, TRF_THRUACTORS, 28, 0, 0, t)) continue;
				Vector3 old = pos;
				SetOrigin((spot.x, spot.y, p.pos.z), false);
				double fz = CurSector.floorplane.ZAtPoint(spot);
				SetZ(max(fz, floorz));
				if (abs(pos.z - p.pos.z) <= 32 && TestMobjLocation())
				{
					angle = p.angle;
					ClearInterpolation();
					trailX.Clear();
					trailY.Clear();
					stuckTics = 0;
					return;
				}
				SetOrigin(old, false);
			}
		}
	}

	bool ClearLine(Vector2 to)
	{
		Vector2 d = to - pos.xy;
		double len = d.Length();
		if (len < 1) return true;
		FLineTraceData t;
		return !LineTrace(atan2(d.y, d.x), len, 0, TRF_THRUACTORS, height * 0.5, 0, 0, t);
	}

	bool StepToward(Vector2 goal, double spd)
	{
		Vector2 d = goal - pos.xy;
		double len = d.Length();
		if (len < 1) return true;
		double a = atan2(d.y, d.x);
		static const double tries[] = { 0, 30, -30, 60, -60, 90, -90 };
		for (int i = 0; i < 7; i++)
		{
			double aa = a + tries[i];
			double s = min(spd, len) * (i == 0 ? 1 : 0.8);
			if (TryMove(pos.xy + (cos(aa), sin(aa)) * s, true))
			{
				angle = aa;
				return true;
			}
		}
		return false;
	}

	Actor EnemyNear(double r)
	{
		BlockThingsIterator it = BlockThingsIterator.Create(self, r);
		while (it.Next())
		{
			let c = VrkCrowd(it.thing);
			if (c == null || c.health <= 0 || c.target == null) continue;
			if (c is "VrkJeerLad" && !VrkJeerLad(c).angry) continue;
			if (Distance2D(c) < r) return c;
		}
		return null;
	}

	// ---- the plasters: under 40 health, if she is near and not cowering, she runs up and patches him.
	// +20 every 25 s; on the two easiest difficulties +30 every 18 s. Unlimited.
	static int HealAmount() { return G_SkillPropertyInt(SKILLP_ACSReturn) <= 1 ? 30 : 20; }
	static int HealGap() { return G_SkillPropertyInt(SKILLP_ACSReturn) <= 1 ? 35 * 18 : 35 * 25; }
	clearscope bool HealReady() const { return HEALS != 0 && healWait <= 0 && following && !down; }

	// Playtest two: she no longer heals him (healing is only from food). Kept switched off; her plasters line is a
	// plain bark now (VrkHandler.BarkTick).
	const HEALS = 0;

	bool HealTick(PlayerPawn p)
	{
		if (HEALS == 0) { healing = false; return false; }
		if (healWait > 0) healWait--;
		let h = VrkHandler.Get();
		if (h != null && h.noAudreyHeal) { healing = false; return false; }
		if (!healing)
		{
			if (healWait > 0 || p.health >= 40 || p.health <= 0 || cowerTics > 0 || Distance2D(p) > 700) return false;
			healing = true;
		}
		if (p.health >= 40 || p.health <= 0) { healing = false; return false; }
		double d = Distance2D(p);
		if (d < 64)
		{
			healing = false;
			healWait = HealGap();
			p.GiveBody(HealAmount(), 100);
			A_StartSound("misc/health_pkup", CHAN_ITEM);
			if (h != null) { h.barkCooldown = 0; h.Bark("$VRK_BARK_LOW", true, self); h.OnAudreyHeal(HealAmount()); }
			A_Face(p);
			Animate(false);
			return true;
		}
		if (d > 900) { healing = false; return false; }
		StepToward(p.pos.xy, 13);
		Animate(true);
		return true;
	}

	// Where to stand when someone is coming at him: behind him, or beside him, relative to the nearest of them.
	Vector2, bool CoverSpot(PlayerPawn p)
	{
		let h = VrkHandler.Get();
		if (h == null) return (0, 0), false;
		Actor foe = h.NearestHostile(p, 700);
		if (foe == null) return (0, 0), false;
		Vector2 away = (p.pos.xy - foe.pos.xy);
		if (away.Length() < 1) return (0, 0), false;
		away = away.Unit();
		static const double offs[] = { 0, 35, -35, 65, -65 };
		for (int i = 0; i < 5; i++)
		{
			double a = atan2(away.y, away.x) + offs[i];
			Vector2 sp = p.pos.xy + (cos(a), sin(a)) * 80;
			FLineTraceData t;
			if (p.LineTrace(a, 80 + radius, 0, TRF_THRUACTORS, 28, 0, 0, t)) continue;
			return sp, true;
		}
		return (0, 0), false;
	}

	void A_AudreyThink()
	{
		if (down) return;
		let p = players[0].mo;
		if (p == null) return;

		// slow recovery when nobody is about
		if (health < 100 && ++regenTics >= 70 && EnemyNear(500) == null) { regenTics = 0; A_SetHealth(health + 1); }

		if (!following)
		{
			if (Distance2D(p) < 400) A_Face(p, 8);
			if (!InStateSequence(CurState, ResolveState("Spawn"))) SetStateLabel("Spawn");
			return;
		}

		// breadcrumbs of where Vran has walked
		int n = trailX.Size();
		if (n == 0 || (p.pos.xy - (trailX[n - 1], trailY[n - 1])).Length() > 40)
		{
			trailX.Push(p.pos.x);
			trailY.Push(p.pos.y);
			if (trailX.Size() > 48) { trailX.Delete(0); trailY.Delete(0); }
		}

		double d = Distance2D(p);
		// lost him (a closed door between them, the toilets, a corner she cannot get round): after 4 seconds without
		// sight of him she is put beside him, behind him first so it is out of his view
		if (CheckSight(p)) noSightTics = 0; else noSightTics++;
		if (d > 900 || stuckTics > 60 || abs(p.pos.z - pos.z) > 160 || noSightTics > 140)
		{
			PlaceNear(p);
			noSightTics = 0;
			return;
		}

		if (HealTick(p)) return;

		// he is walking into her: give way (step aside, out of his path)
		if (d < radius + p.radius + 10 && p.vel.xy.Length() > 1)
		{
			Vector2 mv = p.vel.xy.Unit();
			Vector2 side = (-mv.y, mv.x);
			if ((pos.xy - p.pos.xy) dot side < 0) side = -side;
			if (TryMove(pos.xy + side * 10, true) || TryMove(pos.xy + mv * 10, true)) { Animate(true); return; }
		}

		// someone coming at him: keep behind or beside him, never between him and them
		Vector2 cover; bool hasCover;
		[cover, hasCover] = CoverSpot(p);
		if (cowerTics <= 0 && hasCover)
		{
			if ((cover - pos.xy).Length() > 20)
			{
				Vector2 before = pos.xy;
				StepToward(cover, 10);
				if ((pos.xy - before).Length() < 1.5) stuckTics++;
				Animate(true);
			}
			else { A_Face(p, 10); Animate(false); }
			return;
		}

		// in his line of fire (in front of him, within punching or throwing range): step sideways out of it
		if (d < 400 && d > 8)
		{
			double rel = DeltaAngle(p.angle, p.AngleTo(self));
			if (abs(rel) < (d < 120 ? 45 : 14))
			{
				double side = p.angle + (rel >= 0 ? 90 : -90);
				if (TryMove(pos.xy + (cos(side), sin(side)) * 8, true) || TryMove(pos.xy - (cos(side), sin(side)) * 8, true))
				{
					angle = side;
					Animate(true);
					return;
				}
			}
		}

		// people too close: cower, edging away from them
		if (cowerTics > 0) cowerTics--;
		Actor bully = EnemyNear(112);
		if (bully != null)
		{
			cowerTics = 24;
			double away = bully.AngleTo(self);
			TryMove(pos.xy + (cos(away), sin(away)) * 3, true);
		}
		if (cowerTics > 0)
		{
			if (!InStateSequence(CurState, ResolveState("Cower"))) SetStateLabel("Cower");
			stuckTics = 0;
			return;
		}

		if (d < 80)
		{
			if (d < 44) TryMove(pos.xy + (cos(p.AngleTo(self)), sin(p.AngleTo(self))) * 4, true);
			A_Face(p, 10);
			Animate(false);
			stuckTics = 0;
			// forget the trail she is already past
			while (trailX.Size() > 1 && (pos.xy - (trailX[0], trailY[0])).Length() < 96) { trailX.Delete(0); trailY.Delete(0); }
			return;
		}

		// head for the newest point of his trail she can walk straight to, or him if she can see him
		Vector2 goal = p.pos.xy;
		if (!ClearLine(goal))
		{
			bool found = false;
			for (int i = trailX.Size() - 1; i >= 0; i--)
			{
				Vector2 tp = (trailX[i], trailY[i]);
				if (ClearLine(tp)) { goal = tp; found = true; break; }
			}
			if (!found && trailX.Size() > 0) goal = (trailX[0], trailY[0]);
		}
		double spd = d > 220 ? 12 : 7;
		Vector2 before = pos.xy;
		StepToward(goal, spd);
		if ((pos.xy - before).Length() < 1.5) stuckTics += 2; else stuckTics = max(0, stuckTics - 1);
		// drop trail points she has reached
		while (trailX.Size() > 0 && (pos.xy - (trailX[0], trailY[0])).Length() < 32) { trailX.Delete(0); trailY.Delete(0); }
		Animate(true);
	}

	void Animate(bool moving)
	{
		if (moving)
		{
			walkFrame++;
			frame = ((walkFrame / 4) % 2 == 0) ? 0 : 2;     // A / C
		}
		else frame = 1;                                      // B
	}
}
