// Part 6: the people and things of Parliament Hill and the chamber who are NOT enemies (dev13: the enemies are in
// p6_foes.zs). The Prime Minister is never shot (his bout is bare-knuckle, fists only, a cartoon knock-out) and the
// Speaker is never a target (he hides under his chair). The quest is in p6_handler.zs.

class VrkP6Speaker : Actor
{
	int orderTics;
	bool hiding;             // under his chair from Question Period on: nothing reaches him there
	Default
	{
		Radius 16;
		Height 64;
		Scale 0.6;
		+SOLID
		+FORCEXYBILLBOARD
		+NOTAUTOAIMED
		+NOTARGET
		+DONTTHRUST
		Tag "Speaker";
	}
	void Hide(bool h)
	{
		hiding = h;
		bSolid = !h;
		scale = h ? (0.6, 0.22) : (0.6, 0.6);
	}
	override bool CanCollideWith(Actor other, bool passive) { return !hiding && Super.CanCollideWith(other, passive); }
	override void Tick()
	{
		Super.Tick();
		if (orderTics > 0) { orderTics--; frame = (orderTics / 6) % 2; } else frame = 0;
	}
	States
	{
	Spawn:
		P6SP A -1;
		Stop;
	}
}

// ---------------------------------------------------------------- the Prime Minister
// In the office he sits on the front of his desk. In the bout (bare-knuckle, three rounds) he is quick, he bobs, and he
// apologises when he lands one. He is never knocked out before the third round ends: a round ends when his round's
// strength runs out (the handler rings the bell).
class VrkP6PM : VrkCrowd
{
    bool boxing, blocked, resting;
    int roundHp, maxRoundHp, attemptId, bobDir, bobTics, sorryWait;
    int nextAttack, attackNumber, flightTics, assistDamage, exposedUntil;
    bool bruised, authorityRemoved, flightHit;
    double strikeAngle;
    Vector2 jumpAim;

    Default
    {
        Health 1600; Radius 16; Height 58; Speed 6; PainChance 0;
        MeleeRange 60; Scale 0.52; Mass 300;
        +NOTARGET
        Tag "The Prime Minister"; Species "VrkP6PM";
    }
    override void PostBeginPlay()
    {
        Super.PostBeginPlay(); koMessage = "$P6_KO_PM";
        bFriendly = true; bShootable = false;
    }
    void StartRound(int hp)
    {
        boxing = true; resting = false; bruised = false; authorityRemoved = false;
        maxRoundHp = max(1, hp); roundHp = maxRoundHp; attemptId++; assistDamage = 0;
        scale = (0.6,0.6); if (ceilingz-floorz >= 66) height = 66;
        bFriendly = false; bShootable = true; A_SetHealth(roundHp);
        attackCooldown = 0; attackTics = 0; staggerTics = 0; flatTics = 0;
        flightTics = 0; attackNumber = 0; exposedUntil = 0; flightHit = false; nextAttack = level.maptime + 45;
        vel = (0,0,0); target = players[0].mo; SetStateLabel("See");
        Console.PrintfEx(PRINT_NONOTIFY, "VRKPM start hp=%d attempt=%d", roundHp, attemptId);
    }
    void Rest()
    {
        resting = true; bShootable = false; target = null; vel = (0,0,0);
        SetStateLabel("Guard");
    }
    override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double hitAngle)
    {
        if (!boxing || resting || damage <= 0) return 0;
        bool assist = source != null && ((mod == 'VrkJakeAssist' && source.GetClassName() == 'VrkJakeBoutAlly')
            || (mod == 'VrkRikkiAssist' && source.GetClassName() == 'VrkRikkiBoutAlly'));
        if (!assist)
        {
            if (source == null || source.player == null || !(source.player.ReadyWeapon is "VrkFist") || mod != 'Melee') return 0;
            // Hitscan melee passes its punch puff as inflictor. Reject unrelated puffs and missiles.
            if (inflictor != null && inflictor != source && !(inflictor is "VrkPunchPuff")) return 0;
            if (inflictor != null && inflictor.bMissile) return 0;
        }
        if (assist) damage = min(damage,max(0,maxRoundHp/4-assistDamage));
        else if (level.maptime < exposedUntil)
        {
            damage *= 2;
            Console.PrintfEx(PRINT_NONOTIFY,"VRKPM clean counter damage=%d",damage);
        }
        int dealt = min(damage, max(0, roundHp - (assist ? 1 : 0)));
        if (dealt <= 0) return 0;
        if (assist) assistDamage += dealt;
        roundHp -= dealt; A_SetHealth(max(1, roundHp));
        if (!bruised && roundHp * 2 <= maxRoundHp)
        {
            bruised = true;
            Console.PrintfEx(PRINT_NONOTIFY, "VRKPM bruised hp=%d", roundHp);
        }
        let h = VrkP6Handler.Find(); if (h != null) h.PMHit(dealt);
        Console.PrintfEx(PRINT_NONOTIFY, "VRKPM hit damage=%d hp=%d assist=%d", dealt, roundHp, assist);
        if (roundHp <= 0)
        {
            if (h != null) h.RoundOver(self); else KnockDown();
            return dealt;
        }
        A_StartSound(PainSound, CHAN_VOICE, CHANF_DEFAULT, 0.5);
        // Punches interrupt a grounded wind-up, then leave a reliable opening.
        if (!assist && pos.z <= floorz + 1) Stagger(12);
        return dealt;
    }
    override void Stagger(int tics)
    {
        if (!boxing || resting || roundHp <= 0 || pos.z > floorz + 1) return;
        nextAttack = max(nextAttack, level.maptime + clamp(tics, 12, 28));
        vel.xy = (0,0); SetStateLabel("Recover");
    }
    override void KnockFlat(int tics) { Stagger(tics); }
    void KnockDown()
    {
        boxing = false; resting = true; bShootable = false; target = null;
        vel = (0,0,0); SetStateLabel("Down");
        Console.PrintfEx(PRINT_NONOTIFY, "VRKPM down");
    }
    void ApplyDisgrace()
    {
        authorityRemoved=true;
        let h=VrkP6Handler.Find(); if (h!=null) h.PMStandDown();
        A_PMArt(0);
        Console.PrintfEx(PRINT_NONOTIFY,"VRKPM authority removed, civilian outfit");
    }
    void A_PMLanded()
    {
        sprite=GetSpriteIndex(authorityRemoved ? "PMLC" : "PMLD"); frame=(level.maptime/12)%2;
    }
    void A_PMArt(int pose)
    {
        sprite = GetSpriteIndex(authorityRemoved ? "PMCV" : (bruised ? "PMBR" : "PMBN")); frame = pose;
    }
    void A_PMChase()
    {
        A_PMArt(0);
        if (!boxing || resting || target == null || target.health <= 0) return;
        let h = VrkHandler.Get(); if (h != null && (h.SceneOpen() || h.koKind != 0)) return;
        A_FaceTarget();
        double dist = Distance2D(target);
        if (level.maptime >= nextAttack && CheckSight(target))
        {
            attackNumber++; strikeAngle = angle; jumpAim = target.pos.xy;
            if (dist > 110 && dist < 320 && attackNumber % 3 == 0)
            { SetStateLabel("JumpTell"); return; }
            if (dist <= 100)
            { if (attackNumber % 2 == 0) SetStateLabel("KickTell"); else SetStateLabel("JabTell"); return; }
        }
        if (dist > 68)
        {
            A_PMArt(6 + ((level.maptime / 7) % 2));
            double step = (bruised ? 3.2 : 2.8) * (authorityRemoved ? 0.8 : 1.0);
            TryMove(pos.xy + (cos(angle),sin(angle)) * step, false);
        }
    }
    void A_PMTell(int kind)
    {
        A_PMArt(kind == 2 ? 4 : (kind == 1 ? 2 : 0));
        strikeAngle = angle; jumpAim = target != null ? target.pos.xy : pos.xy;
        if (kind == 1 || kind == 2) VrkEnemyTactics.Warn(self,1,32);
        Console.PrintfEx(PRINT_NONOTIFY, "VRKPM tell kind=%d bruised=%d", kind, bruised);
    }
    void A_PMStrike(int kind)
    {
        A_PMArt(kind == 1 ? 3 : 1);
        if (target == null || target.health <= 0) return;
        double reach = kind == 1 ? 100 : 76;
        double delta = abs(DeltaAngle(strikeAngle, AngleTo(target)));
        if (Distance2D(target) > reach || delta > (kind == 1 ? 24 : 32) || abs(target.pos.z-pos.z) > 48 || !CheckSight(target))
        { Console.PrintfEx(PRINT_NONOTIFY, "VRKPM dodge kind=%d", kind); return; }
        int sk = clamp(G_SkillPropertyInt(SKILLP_ACSReturn),0,4);
        int dmg = (kind == 1 ? 5 : 3) + sk;
        if (blocked || authorityRemoved) dmg = max(1,dmg/2);
        target.DamageMobj(self,self,dmg,'Melee');
        Console.PrintfEx(PRINT_NONOTIFY, "VRKPM strike kind=%d damage=%d",kind,dmg);
    }
    void A_PMJump()
    {
        A_PMArt(5);
        Vector2 d = jumpAim-pos.xy;
        // Land within punching range without aiming for the player's centre.
        vel.xy = d.Length() > 1 ? d.Unit()*min(7.0,max(0.0,d.Length()-64.0)/38.0) : (0,0);
        vel.z = 12.5; flightTics = 0; flightHit = false;
        Console.PrintfEx(PRINT_NONOTIFY, "VRKPM jump");
    }
    void A_PMFlight()
    {
        A_PMArt(vel.z < 0 ? 3 : 5); flightTics += 2;
        if (!flightHit && vel.z < 0 && target != null && target.health > 0 &&
            Distance2D(target) <= 76 && abs(target.pos.z-pos.z) <= 56 && CheckSight(target))
        {
            int kick = 6+clamp(G_SkillPropertyInt(SKILLP_ACSReturn),0,4);
            target.DamageMobj(self,self,(blocked || authorityRemoved) ? max(1,kick/2) : kick,'Melee');
            flightHit = true;
            Console.PrintfEx(PRINT_NONOTIFY,"VRKPM flying kick hit");
        }
        if ((flightTics > 4 && pos.z <= floorz+1) || flightTics >= 105)
        {
            vel.xy = (0,0);
            if (!flightHit && target != null && target.health > 0 && Distance2D(target) <= 70 && abs(target.pos.z-pos.z) <= 48 && CheckSight(target))
            {
                int dmg = 6+clamp(G_SkillPropertyInt(SKILLP_ACSReturn),0,4);
                target.DamageMobj(self,self,(blocked || authorityRemoved) ? max(1,dmg/2) : dmg,'Melee');
                Console.PrintfEx(PRINT_NONOTIFY,"VRKPM landing hit");
            }
            else Console.PrintfEx(PRINT_NONOTIFY,"VRKPM landing dodged");
            exposedUntil = level.maptime+60;
            nextAttack = exposedUntil; SetStateLabel("Recover");
        }
    }
    override void Tick()
    {
        Super.Tick();
        // Migrate an in-progress save made before visible health tracked the round.
        if (boxing && !resting && maxRoundHp <= 0)
        { maxRoundHp = max(roundHp,VrkP6Handler.BoutStrength()); A_SetHealth(max(1,roundHp)); }
        if (boxing && maxRoundHp > 0 && roundHp*2 <= maxRoundHp) bruised = true;
        if (sorryWait > 0) sorryWait--;
    }
    States
    {
    ArtRegistry:
        PMBR ABCDEFGH 1;
        PMCV ABCDEFGH 1;
        PMBN GH 1;
        PMLD AB 1;
        PMLC AB 1;
        Stop;
    Spawn: P6PM C -1; Stop;
    Guard: PMBN A 6 A_PMArt(0); Loop;
    See: PMBN A 3 A_PMChase; Loop;
    Melee: Goto JabTell;
    JabTell:
        PMBN A 24 A_PMTell(0);
        PMBN B 5 A_PMStrike(0);
        Goto RecoveryStart;
    KickTell:
        PMBN C 30 A_PMTell(1);
        Goto JumpLaunch;
    JumpTell:
        PMBN E 32 A_PMTell(2);
    JumpLaunch:
        PMBN F 2 A_PMJump;
    JumpAir:
        PMBN F 2 A_PMFlight;
        Loop;
    RecoveryStart:
        PMBN A 1 { A_PMArt(0); nextAttack = level.maptime+35; }
    Recover:
        PMBN A 7 A_PMArt(0);
        PMBN A 0 { if (level.maptime < nextAttack) return ResolveState("Recover"); return ResolveState("See"); }
        Goto See;
    Pain: Goto RecoveryStart;
    Carried: PMBN A 3 A_PMArt(0); Loop;
    Thrown:
        PMBN F 3 A_PMArt(5);
        Loop;
    Down:
        PMLD A 1 A_VrkStars;
    Landed:
        PMLD A 12 A_PMLanded;
        Loop;
    Death:
        P6PM G 6;
        P6PM L -1 A_VrkStars;
        Stop;
    }
}

// ---------------------------------------------------------------- friends who follow (stand-ins for dev7's Rikki and Lexie)
class VrkP6Follower : Actor
{
	bool following;
	bool working;          // Rikki at a keypad: she stays put
	Vector2 workSpot;
	int stuck;
	int walk;

	Default
	{
		Radius 12;
		Height 56;
		Scale 0.5;
		+FORCEXYBILLBOARD
		+NOTAUTOAIMED
		+DONTSPLASH
		-SOLID
	}

	virtual int StandFrame() { return 0; }
	virtual int WalkFrame(int k) { return k ? 2 : 1; }

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen()) return;
		let p = players[0].mo;
		if (p == null) return;
		bool moved = false;
		if (working)
		{
			Vector2 d = workSpot - pos.xy;
			if (d.Length() > 4) { moved = TryMove(pos.xy + d.Unit() * min(d.Length(), 8.0), false); if (!moved) SetOrigin((workSpot, pos.z), true); }
			frame = 3;
			return;
		}
		if (following)
		{
			double dist = Distance2D(p);
			if (dist > 110)
			{
				double a = AngleTo(p);
				angle = a;
				moved = TryMove(pos.xy + (cos(a), sin(a)) * (dist > 300 ? 10 : 7), false);
				if (!moved)
				{
					// slide round corners: try the two diagonals
					moved = TryMove(pos.xy + (cos(a + 45), sin(a + 45)) * 6, false) || TryMove(pos.xy + (cos(a - 45), sin(a - 45)) * 6, false);
				}
				if (!moved) stuck++; else stuck = 0;
				if (dist > 700 || stuck > 70) CatchUp(p);
			}
			else A_Face(p, 8);
		}
		if (moved) { walk++; frame = WalkFrame((walk / 6) % 2); }
		else frame = StandFrame();
	}

	void CatchUp(Actor p)
	{
		for (int k = 0; k < 6; k++)
		{
			double a = p.angle + 180 + (k - 3) * 30;
			Vector3 to = (p.pos.xy + (cos(a), sin(a)) * 60, p.pos.z);
			SetOrigin(to, false);
			if (TestMobjLocation() && CheckSight(p)) { stuck = 0; ClearInterpolation(); return; }
		}
		SetOrigin(p.pos, false);
		stuck = 0;
	}
}

class VrkP6Rikki : VrkP6Follower
{
	Default { Tag "Rikki"; }
	override int StandFrame() { return 0; }
	States
	{
	Spawn:
		P6RK A -1;
		Stop;
	}
}

class VrkP6Lexie : VrkP6Follower
{
	Default { Tag "Lexie"; Scale 0.5; }
	States
	{
	Spawn:
		P6LX A -1;
		Stop;
	}
}

// The Prime Minister's Office at the front desk (the receptionist), and the staffer with the desk bell at the bout.
class VrkP6Receptionist : VrkPerson
{
	Default { Tag "Prime Minister's Office"; Scale 0.55; }
	override String SpeakerName() { return "PRIME MINISTER'S OFFICE"; }
	States
	{
	Spawn:
		P6RC A -1;
		Stop;
	}
}

class VrkP6Bell : Actor
{
	int ringTics;
	Default
	{
		Radius 12;
		Height 56;
		Scale 0.5;
		+SOLID
		+FORCEXYBILLBOARD
		+NOTAUTOAIMED
		Tag "Staffer";
	}
	void Ring()
	{
		ringTics = 40;
		A_StartSound("misc/chat", CHAN_BODY);
	}
	override void Tick()
	{
		Super.Tick();
		if (ringTics > 0) ringTics--;
		scale.x = (ringTics > 0 && (ringTics / 4) % 2) ? 0.53 : 0.5;
	}
	States
	{
	Spawn:
		P6BL A -1;
		Stop;
	}
}

// The Adviser's desk (E: sit down at it: the desk).
class VrkP6AdviserDesk : Actor
{
	Default
	{
		Radius 24;
		Height 36;
		Scale 0.6;
		+SOLID
		+NOTAUTOAIMED
		Tag "The Adviser's desk";
	}
	States
	{
	Spawn:
		P6AD A -1;
		Stop;
	}
}

// A keypad with a red light beside a division door (Rikki's doors). args: seconds per stage, stages, the door's tag.
class VrkP6Keypad : Actor
{
	bool open;
	Default
	{
		Radius 8;
		Height 40;
		+NOGRAVITY
		+FORCEXYBILLBOARD
		+NOTAUTOAIMED
		+BRIGHT
		Scale 1.3;
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		SetZ(floorz + 36);
	}
	override void Tick()
	{
		Super.Tick();
		frame = open ? 1 : 0;
	}
	States
	{
	Spawn:
		P6KP A -1;
		Stop;
	}
}

// Props. args[0]: 0 the Prime Minister's desk, 1 the flag, 3 the visitor terminal, 4 the Table with the Mace,
// 5 a lamp, 6 Lexie's laptop and microphone. args[1]: 1 solid.
class VrkP6Decor : Actor
{
	Default
	{
		Radius 20;
		Height 40;
		Scale 0.6;
		+FORCEXYBILLBOARD
		+NOTAUTOAIMED
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		bSolid = args[1] != 0;
		switch (args[0])
		{
		case 0: sprite = GetSpriteIndex("P6DC"); frame = 0; A_SetSize(40, 36); scale = (0.7, 0.7); break;
		case 1: sprite = GetSpriteIndex("P6DF"); frame = 0; A_SetSize(6, 64); scale = (0.6, 0.6); break;
		case 3: sprite = GetSpriteIndex("P6LT"); frame = 0; A_SetSize(10, 30); scale = (0.6, 0.6); break;
		case 4: sprite = GetSpriteIndex("P6TB"); frame = 0; A_SetSize(32, 40); scale = (0.7, 0.7); break;
		case 6: sprite = GetSpriteIndex("P6LT"); frame = 0; A_SetSize(10, 30); scale = (0.6, 0.6); break;
		case 7: sprite = GetSpriteIndex("P6TV"); frame = 0; A_SetSize(16, 48); scale = (0.7, 0.7); break;
		default: sprite = GetSpriteIndex("DECO"); frame = 7; A_SetSize(10, 56); bBright = true; break;
		}
	}
	States
	{
	Spawn:
		P6DC A -1;
		P6DF A -1;
		P6LT A -1;
		P6TB A -1;
		P6TV A -1;
		DECO H -1;
		Stop;
	}
}

// Snow falling on the Hill and the roof.
class VrkP6Snow : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOINTERACTION
		RenderStyle "None";
	}
	override void Tick()
	{
		if (isFrozen()) return;
		let p = players[0].mo;
		if (p == null || Distance2D(p) > 900) return;
		for (int i = 0; i < 2; i++)
		{
			Vector3 at = (pos.x + frandom(-320, 320), pos.y + frandom(-320, 320), pos.z);
			let f = Spawn("VrkP6Flake", (at.xy, ceilingz - 8 < pos.z + 300 ? ceilingz - 8 : pos.z + 300));
			if (f != null) f.vel = (frandom(-0.4, 0.4), frandom(-0.4, 0.4), -frandom(1.2, 2.0));
		}
	}
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}
}

class VrkP6Flake : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOINTERACTION
		+FORCEXYBILLBOARD
		Scale 0.5;
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		if (pos.z <= floorz + 1 || GetAge() > 260) Destroy();
	}
	States
	{
	Spawn:
		P6SN A -1;
		Stop;
	}
}

// Kept in Vran's pockets between the maps: the chamber is done (MAP07 starts at the bout).
class VrkP6ChamberDone : Inventory
{
	Default
	{
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		Inventory.MaxAmount 1;
	}
}

// Registers the P6VA sprite name: WorldTick sets the player's sprite to it by GetSpriteIndex, which returns -1 for a
// name no state uses, and a sprite of -1 aborted the web build when the game saved or drew the player (live builder).
class VrkP6SpriteNames : Actor
{
	States
	{
	Spawn:
		P6VA A -1;
		Stop;
	}
}

// dev13: three seconds of grace after a knock-out (nothing hurts Vran while he gets his bearings at the checkpoint)
class VrkP6Grace : Inventory
{
	int left;
	Default { +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; Inventory.MaxAmount 1; }
	override void ModifyDamage(int damage, Name damageType, out int newdamage, bool passive, Actor inflictor, Actor source, int flags)
	{
		if (passive) newdamage = 0;
	}
	override void DoEffect()
	{
		Super.DoEffect();
		if (++left > 35 * 3) Destroy();
	}
}

class VrkPMBoutGuard : VrkCrowd
{
    Default { Health 28; Speed 5; Mass 100; Tag "Office security"; }
    void StandDown()
    {
        bFriendly=true; bShootable=false; bSolid=false; target=null;
        attackTics=0; attackCooldown=999999; SetStateLabel("StandAside");
    }
    States
    {
    Spawn: DPFP A 10 A_Look; Loop;
    See: DPFP AABB 4 A_VrkChase; Loop;
    Melee:
        DPFP A 1 A_VrkTell;
        DPFP C 24 A_FaceTarget;
        DPFP C 3 A_VrkSwing(2,4);
        DPFP A 14 A_VrkRecover(70);
        Goto See;
    Pain: DPFP D 6; Goto See;
    StandAside: DPFP A -1; Stop;
    Death: DPFP EFGH 5; DPFP I -1 A_NoBlocking; Stop;
    }
}
