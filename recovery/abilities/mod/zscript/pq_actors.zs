// Part Five remade (dev14, DESIGN_PART5_QUEBEC.md): the Ministry of Conformity, Quebec City (MAP05). Its people and
// things. Everyone here is invented. The bosses are in pq_bosses.zs, the level in pq_handler.zs.
//
// Sprites (tools/build_pq_assets.py): A walk_a, B walk_b, C attack (eight angles); D pain, E..I falling with blood
// (made in the build from each sheet's fall and FX_BLOOD). Until the design's pictures are drawn they are the cut
// FACTCHK, INTERN, CLERK, SUBED, GUARD, STAFFER sheets (dev14/ART_NEEDED.md).
// No loop here can run on: every search is one iterator or a bounded count.

// ================================================================= the Ministry's people (they die)
class VrkPQFoe : VrkFoe
{
	Default
	{
		Health 55;
		Speed 9;
		PainChance 120;
		Species "VrkPQ";
		+THRUSPECIES
		Obituary "$PQ_OB_FOE";
	}

	// a thrown thing (ticket, box, canister) at his chest
	Actor PQThrow(Class<Actor> what, double up = 0)
	{
		if (target == null) return null;
		A_FaceTarget();
		let m = SpawnMissile(target, what);
		if (m != null && up != 0) m.vel.z += up;
		return m;
	}
}

// the waiting pensioner: a fat ring binder, swung two-handed
class VrkPQPensioner : VrkPQFoe
{
	Default { Health 55; Speed 8; Tag "$PQ_TAG_PENSIONER"; }
	States
	{
	Spawn:
		PQPN A 10 A_Look;
		PQPN B 10 A_Look;
		Loop;
	See:
		PQPN AABB 3 A_Chase;
		Loop;
	Melee:
		PQPN C 16 A_FaceTarget;
		PQPN C 6 A_DPHit(3, 6);
		PQPN A 26;
		Goto See;
	Pain:
		PQPN D 3;
		PQPN D 3 A_Pain;
		Goto See;
	Death:
		PQPN E 4;
		PQPN F 4 A_Scream;
		PQPN G 4 A_NoBlocking;
		PQPN H 4;
		PQPN I -1;
		Stop;
	}
}

// the courier: fast, the shoulder bag
class VrkPQCourier : VrkPQFoe
{
	Default { Health 50; Speed 12; PainChance 160; Tag "$PQ_TAG_COURIER"; }
	States
	{
	Spawn:
		PQCR A 10 A_Look;
		PQCR B 10 A_Look;
		Loop;
	See:
		PQCR AABB 2 A_Chase;
		Loop;
	Melee:
		PQCR C 12 A_FaceTarget;
		PQCR C 5 A_DPHit(3, 5);
		PQCR A 22;
		Goto See;
	Pain:
		PQCR D 3;
		PQCR D 3 A_Pain;
		Goto See;
	Death:
		PQCR E 4;
		PQCR F 4 A_Scream;
		PQCR G 4 A_NoBlocking;
		PQCR H 4;
		PQCR I -1;
		Stop;
	}
}

// the clerk with a number: throws the stamp pad from a distance, scratches up close
class VrkPQClerk : VrkPQFoe
{
	Default { Health 55; Speed 9; MinMissileChance 160; Tag "$PQ_TAG_CLERK"; }
	States
	{
	Spawn:
		PQCL A 10 A_Look;
		PQCL B 10 A_Look;
		Loop;
	See:
		PQCL AABB 3 A_Chase;
		Loop;
	Melee:
		PQCL C 12 A_FaceTarget;
		PQCL C 6 A_DPHit(3, 5);   // BAL (dev25) 9: was A_DPHit(2, 4)
		PQCL A 20;
		Goto See;
	Missile:
		PQCL C 14 A_FaceTarget;
		PQCL C 6 { PQThrow("VrkPQStampPad", 1.5); }
		PQCL A 14;
		Goto See;
	Pain:
		PQCL D 3;
		PQCL D 3 A_Pain;
		Goto See;
	Death:
		PQCL E 4;
		PQCL F 4 A_Scream;
		PQCL G 4 A_NoBlocking;
		PQCL H 4;
		PQCL I -1;
		Stop;
	}
}

// building security with pistols (the core's officer, the Ministry's lanyard)
class VrkPQSecurity : VrkFoePistol
{
	// WPN (dev25): + the pistol: Quebec's one weapon now that guns do not carry over (one lies about at a time and none
	// once he has it: VrkDPHandler.WorldThingSpawned); the waiting room's security comes before every boss (the Stamp's piston)
	Default { Health 60; Species "VrkPQ"; +THRUSPECIES; Tag "$PQ_TAG_SECURITY"; DropItem "VrkBullets", 160; DropItem "VrkPistol", 255; }
}

// the inspector: measures him with a steel ruler and writes him up; the tickets are thrown like blades
class VrkPQInspector : VrkPQFoe
{
	Default { Health 60; Speed 9; MinMissileChance 100; Tag "$PQ_TAG_INSPECTOR"; }
	States
	{
	Spawn:
		PQIN A 10 A_Look;
		PQIN B 10 A_Look;
		Loop;
	See:
		PQIN AABB 3 A_Chase;
		Loop;
	Melee:
		PQIN C 12 A_FaceTarget;
		PQIN C 6 A_DPHit(3, 6);
		PQIN A 20;
		Goto See;
	Missile:
		PQIN C 12 A_FaceTarget;
		PQIN C 4 { PQThrow("VrkPQTicket"); }
		PQIN C 8 A_FaceTarget;
		PQIN C 4 { PQThrow("VrkPQTicket"); }
		PQIN A 12;
		Goto See;
	Pain:
		PQIN D 3;
		PQIN D 3 A_Pain;
		Goto See;
	Death:
		PQIN E 4;
		PQIN F 4 A_Scream;
		PQIN G 4 A_NoBlocking;
		PQIN H 4;
		PQIN I -1;
		Stop;
	}
}

// the compliance officer: grey armour, a riot shield made of binders. From the front most of a shot goes into the
// binders (a quarter gets through); from the side or behind, or by a spell that is not a straight shot, it all does.
class VrkPQCompliance : VrkPQFoe
{
	Default { Health 70; Speed 7; Mass 220; PainChance 50; Tag "$PQ_TAG_COMPLIANCE"; }

	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		Actor from = inflictor != null ? inflictor : source;
		bool spell = mod == 'VrkEmber' || mod == 'VrkStorm' || mod == 'VrkWord' || mod == 'VrkCorrection' || mod == 'VrkShatter' || mod == 'Massacre';
		if (from != null && from != self && !spell && !(flags & DMG_FORCED))
		{
			double off = abs(DeltaAngle(self.angle, AngleTo(from)));
			if (off < 55) { damage = max(1, damage / 4); A_StartSound("dp/shatter", CHAN_BODY, CHANF_DEFAULT, 0.4); }
		}
		return Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
	}

	States
	{
	Spawn:
		PQCO A 10 A_Look;
		PQCO B 10 A_Look;
		Loop;
	See:
		PQCO AABB 4 A_Chase;
		Loop;
	Melee:
		PQCO C 12 A_FaceTarget;
		PQCO C 6 { A_DPHit(5, 8); if (target && Distance2D(target) < 100) target.Thrust(6, AngleTo(target)); }
		PQCO A 12;
		Goto See;
	Pain:
		PQCO D 4;
		PQCO D 4 A_Pain;
		Goto See;
	Death:
		PQCO E 4;
		PQCO F 4 A_Scream;
		PQCO G 4 A_NoBlocking;
		PQCO H 4;
		PQCO I -1;
		Stop;
	}
}

// the archivist on the ladders: stays up there and drops archive boxes on him
class VrkPQArchivist : VrkPQFoe
{
	Default { Health 55; Speed 6; MinMissileChance 40; MaxDropOffHeight 8; Tag "$PQ_TAG_ARCHIVIST"; }
	States
	{
	Spawn:
		PQAR A 10 A_Look;
		PQAR B 10 A_Look;
		Loop;
	See:
		PQAR AABB 4 A_Chase('_a_chase_default', '_a_chase_default', CHF_DONTMOVE);
		Loop;
	Missile:
		PQAR C 16 A_FaceTarget;
		PQAR C 6 { PQThrow("VrkPQBox", 3); }
		PQAR A 20;
		Goto See;
	Pain:
		PQAR D 3;
		PQAR D 3 A_Pain;
		Goto See;
	Death:
		PQAR E 4;
		PQAR F 4 A_Scream;
		PQAR G 4 A_NoBlocking;
		PQAR H 4;
		PQAR I -1;
		Stop;
	}
}

// the Translation Pool: they turn in their chairs all at once. Fast and weak.
class VrkPQTranslator : VrkPQFoe
{
	Default { Health 45; Speed 11; PainChance 200; Tag "$PQ_TAG_TRANSLATOR"; }   // dev23: speed 11 (was 13); BAL (dev25) 9: was Health 35
	States
	{
	Spawn:
		PQTR A 10 A_Look;
		PQTR B 10 A_Look;
		Loop;
	See:
		PQTR AABB 2 { if (!VrkEnemyTactics.Step(self,2)) A_Chase(); }
		Loop;
	Melee:
		PQTR C 10 A_FaceTarget;
		PQTR C 5 A_DPHit(3, 5);   // BAL (dev25) 9: was A_DPHit(2, 4)
		PQTR A 26;                  // dev23: a longer breath between jabs (was 18)
		Goto See;
	TacticsJump:
		PQTR C 28 A_FaceTarget;
		PQTR C 1 { VrkEnemyTactics.Jump(self); }
		PQTR A 28;
		PQTR B 12;
		Goto See;
	Pain:
		PQTR D 2;
		PQTR D 2 A_Pain;
		Goto See;
	Death:
		PQTR E 3;
		PQTR F 3 A_Scream;
		PQTR G 3 A_NoBlocking;
		PQTR H 3;
		PQTR I -1;
		Stop;
	}
}

// a pneumatic tube end in the Archive wall: fires canisters while he can be seen; can be shot out
class VrkPQTube : Actor
{
	Default
	{
		Monster;
		Health 60;
		Radius 14;
		Height 40;
		Speed 0;
		Mass 10000;
		PainChance 0;
		+NOGRAVITY
		+DONTTHRUST
		+NOBLOOD
		+FORCEXYBILLBOARD
		-COUNTKILL
		Species "VrkPQ";
		+THRUSPECIES
		MinMissileChance 30;
		Scale 0.6;
		Tag "$PQ_TAG_TUBE";
	}
	States
	{
	Spawn:
		PQPR K 10 A_Look;
		Loop;
	See:
		PQPR K 8 A_Chase('_a_chase_default', '_a_chase_default', CHF_DONTMOVE);
		Loop;
	Missile:
		PQPR K 20 A_FaceTarget;
		PQPR K 4 Bright { A_StartSound("dp/nailgun", CHAN_WEAPON); SpawnMissile(target, "VrkPQCanister"); }
		PQPR K 70;
		Goto See;
	Death:
		PQPR K 2 { A_StartSound("dp/shatter", CHAN_BODY); A_NoBlocking(); A_SetRenderStyle(0.4, STYLE_Translucent); }
		PQPR K -1;
		Stop;
	}
}

// ================================================================= thrown things
class VrkPQMissile : Actor
{
	Default
	{
		Projectile;
		Radius 6;
		Height 8;
		Speed 18;
		Scale 0.5;
		+FORCEXYBILLBOARD
		+THRUSPECIES
		Species "VrkPQ";
		DamageType "Melee";
	}
}

class VrkPQTicket : VrkPQMissile
{
	Default { Speed 20; DamageFunction (random(4, 6)); SeeSound "skeleton/swing"; }
	States
	{
	Spawn:
		PQTK ABCD 2;
		Loop;
	Death:
		PQTK D 6 A_FadeOut(0.3);
		Stop;
	}
}

class VrkPQStampPad : VrkPQMissile
{
	Default { Speed 14; Gravity 0.35; -NOGRAVITY; DamageFunction (random(3, 5)); }
	States
	{
	Spawn:
		PQTK AC 3;
		Loop;
	Death:
		PQTK D 6 A_FadeOut(0.3);
		Stop;
	}
}

class VrkPQBox : VrkPQMissile
{
	Default { Radius 10; Height 14; Speed 11; Gravity 0.5; -NOGRAVITY; Scale 0.45; DamageFunction (random(8, 12)); }
	States
	{
	Spawn:
		PQPR H 4;
		Loop;
	Death:
		PQPR H 2 { A_StartSound("dp/shatter", CHAN_BODY); A_Explode(6, 60, XF_NOTMISSILE); }
		PQPR H 12 A_FadeOut(0.1);
		Stop;
	}
}

class VrkPQCanister : VrkPQMissile
{
	Default { Speed 16; DamageFunction (random(7, 10)); Scale 0.5; }
	States
	{
	Spawn:
		PQCN AB 3;
		Loop;
	Death:
		PQCN C 4 Bright;
		PQCN D 4 Bright;
		Stop;
	}
}

// ================================================================= the Ministry's things
// Jeff, at the desk: not an enemy. He can be killed; if the alarm goes while he lives he hides under the desk.
class VrkPQJeff : Actor
{
	bool hiding;
	Default
	{
		Health 60;
		Radius 16;
		Height 56;
		Mass 1000;
		Scale 0.5;
		+SHOOTABLE
		+SOLID
		+FORCEXYBILLBOARD
		+DONTTHRUST
		+FLOORCLIP
		BloodType "VrkBlood";
		Tag "$PQ_TAG_JEFF";
	}
	void Hide()
	{
		if (health <= 0 || hiding) return;
		hiding = true;
		SetStateLabel("Hiding");
	}
	States
	{
	Spawn:
		PQJF A -1;
		Stop;
	Talk:
		PQJF B 40;
		Goto Spawn;
	Hiding:
		PQJF C -1;
		Stop;
	Death:
		PQJF D 4 A_Scream;
		PQJF E 4 A_NoBlocking;
		PQJF F 4;
		PQJF G 4;
		PQJF H -1;
		Stop;
	}
}

// the NOW SERVING board: shoot it and the alarm goes
class VrkPQBoard : Actor
{
	Default
	{
		Health 15;
		Radius 20;
		Height 40;
		Scale 0.7;
		+SHOOTABLE
		+NOGRAVITY
		+NOBLOOD
		+DONTTHRUST
		+FORCEXYBILLBOARD
		Tag "$PQ_TAG_BOARD";
	}
	States
	{
	Spawn:
		PQPR B -1;
		Stop;
	Death:
		PQPR B 1 { A_StartSound("dp/shatter", CHAN_BODY); A_NoBlocking(); bShootable = false; }
		PQPR L -1;
		Stop;
	}
}

// scenery: arg0 the frame (0 A ticket machine, 2 C chair, 4 E cubicle, 5 F cabinet, 6 G ladder, 7 H boxes, 8 I booth,
// 9 J the great desk), arg2 scale percent (0 = 60). VrkPQProp is walked through; VrkPQSolidProp blocks (arg1 radius).
class VrkPQProp : Actor
{
	Default
	{
		Radius 16;
		Height 48;
		+FORCEXYBILLBOARD
		+NOBLOCKMAP
		+NOGRAVITY
		+DONTTHRUST
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		frame = clamp(args[0], 0, 25);
		if (args[2] > 0) scale = (args[2] / 100.0, args[2] / 100.0); else scale = (0.6, 0.6);
		if (args[1] > 0) A_SetSize(args[1], 64);
		SetZ(floorz + args[3]);
	}
	States
	{
	Spawn:
		PQPR A -1;
		Stop;
	}
}

class VrkPQSolidProp : VrkPQProp
{
	Default
	{
		-NOBLOCKMAP
		+SOLID
	}
}

// a water cooler: E for a drink (health and Focus), three times
class VrkPQCooler : Actor
{
	int used;
	Default
	{
		Radius 12;
		Height 48;
		Scale 0.6;
		+SOLID
		+FORCEXYBILLBOARD
		Tag "$PQ_TAG_COOLER";
	}
	clearscope bool Empty() const { return used >= 3; }
	void Drink(Actor p)
	{
		if (Empty() || p == null) return;
		used++;
		p.GiveBody(25);
		let f = p.FindInventory("VrkFocus");
		if (f != null) f.Amount = min(f.MaxAmount, f.Amount + 30);
		p.A_StartSound("misc/health_pkup", CHAN_ITEM);
		if (Empty()) A_SetRenderStyle(0.5, STYLE_Translucent);
	}
	States
	{
	Spawn:
		PQPR D -1;
		Stop;
	}
}

// the lift panel: E takes him up (the handler says when it works); arg0 the floor it goes to
class VrkPQLift : Actor
{
	Default
	{
		Radius 10;
		Height 40;
		Scale 0.5;
		+NOGRAVITY
		+FORCEXYBILLBOARD
		Tag "$PQ_TAG_LIFT";
	}
	States
	{
	Spawn:
		PQPR M -1;
		Stop;
	}
}

// his own Letter, in the tray under the Stamp
class VrkPQLetter : Actor
{
	Default
	{
		Radius 12;
		Height 16;
		Scale 0.5;
		+FORCEXYBILLBOARD
		+BRIGHT
	}
	States
	{
	Spawn:
		PQLT A 6;
		PQLT A 6 Bright;
		Loop;
	}
}

// a spot the handler reads: arg0 kind (1 arrival on floor arg1, 2 boss spot, 3 ledge, 4 notary)
class VrkPQSpot : VrkSpot {}

// A2: the floating hint arrow over the thing to use or the place to go (bobs; drawn picture PQAW when it exists)
class VrkPQArrow : Actor
{
	Actor over;
	Vector3 at;
	Default
	{
		+NOINTERACTION
		+NOGRAVITY
		+FORCEXYBILLBOARD
		+BRIGHT
		Scale 0.5;
		RenderStyle "Translucent";
		Alpha 0.9;
	}
	override void Tick()
	{
		Super.Tick();
		Vector3 to = at;
		if (over != null) to = over.pos + (0, 0, over.height + 24);
		SetOrigin(to + (0, 0, 10 + sin(level.maptime * 9) * 8), true);
		frame = (level.maptime / 6) % 4;
	}
	States
	{
	Spawn:
		PQAW A -1;
		Stop;
	}
}

// the REFUSE mark on the floor where the Stamp will come down (a flat sprite)
class VrkPQMark : Actor
{
	Default
	{
		+NOINTERACTION
		+FLATSPRITE
		+NOGRAVITY
		RenderStyle "Translucent";
		Alpha 0.6;
		Scale 1.2;
	}
	States
	{
	Spawn:
		PQSH A -1;
		Stop;
	}
}

// paper in the air (the Deputy Minister's blizzard): a few at a time, they drift and go
class VrkPQPaper : Actor
{
	Default
	{
		+NOINTERACTION
		+NOGRAVITY
		+FORCEXYBILLBOARD
		Scale 0.35;
		RenderStyle "Translucent";
		Alpha 0.9;
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		vel = (frandom(-3, 3), frandom(-3, 3), frandom(-1.5, -0.4));
		frame = random(0, 3);
		ReactionTime = 70 + random(0, 50);
	}
	override void Tick()
	{
		Super.Tick();
		vel.x += frandom(-0.4, 0.4); vel.y += frandom(-0.4, 0.4);
		if (--ReactionTime <= 0) Destroy();
	}
	States
	{
	Spawn:
		PQPA A -1;
		Stop;
	}
}

class VrkPQSpriteNames : Actor
{
	// every frame the build must make, so the sprite check sees them (never spawned)
	States
	{
	Spawn:
		PQPR ABCDEFGHIJKLM 0;
		PQPA ABCD 0;
		PQAW ABCD 0;
		PQCN ABCD 0;
		PQTK ABCD 0;
		PQJF ABCDEFGH 0;
		Stop;
	}
}

// ---- b12 QS: Chris's ChatGPT window (chatgpt_next handoff, queuing.zs), merged by live builder 12
// Quebec waiting room. All three variants use the existing horde's damage, death and checkpoint accounting.
// b12: test log for the waiting room's specialists (only when a test harness is on: pq_scene or dp_bot)
class VrqTest
{
    static void Log(String s)
    {
        let a = CVar.FindCVar("pq_scene"), b = CVar.FindCVar("dp_bot");
        if ((a != null && a.GetInt() > 0) || (b != null && b.GetInt() > 0)) Console.PrintfEx(PRINT_NONOTIFY, "PQDBG QS %s", s);
    }
}
class VrqTapeUsher : VrkPQInspector
{
    Default { Health 58; Tag "Red-tape usher"; }
    void Reel()
    {
        if (!target || !target.player || !CheckSight(target) || Distance2D(target)>430 || Distance2D(target)<70) return;
        Vector3 a=pos+(0,0,36), b=target.pos+(0,0,28);
        for(int i=1;i<9;i++) Actor.Spawn("VrqTapeFlash",a+(b-a)*(i/9.0));
        Vector2 pull=(pos.xy-target.pos.xy).Unit()*10;
        target.vel.xy+=pull;
        VrqTest.Log(String.Format("usher pulls him from %d units", int(Distance2D(target))));
    }
    States
    {
    Missile:
        PQIN C 12 Bright A_FaceTarget;
        PQIN C 4 { Reel(); }
        PQIN C 4 { Reel(); }
        PQIN A 35;
        Goto See;
    }
}
class VrqTapeFlash : Actor
{
    Default { +NOINTERACTION +NOGRAVITY Scale 0.38; }
    States { Spawn: QTAP A 5 Bright; Stop; }
}
class VrqWallCourier : VrkPQCourier
{
    int wallMode, age, rest;
    Vector2 foot;
    Default { Health 44; +ROLLSPRITE Tag "Wall courier"; }
    void PickFace()
    {
        double best=99999;
        for(int i=0;i<6;i++)
        {
            Vector2 centre=(480+(i%2)*576,860+(i/2)*300);
            Vector2 delta=pos.xy-centre;
            Vector2 side=abs(delta.x)>abs(delta.y)?(delta.x<0?-1:1,0):(0,delta.y<0?-1:1);
            Vector2 face=centre+side*(40+radius+3);
            double dist=(pos.xy-face).Length();
            if(dist<best){best=dist;foot=face;}
        }
        Vector2 edge=(pos.x<768?radius+3:1536-radius-3,clamp(pos.y,600.,1700.));
        if((pos.xy-edge).Length()<best)foot=edge;
        wallMode=1;age=0;SetStateLabel("Scramble");
    }
    void ReleaseWall()
    {
        bNOGRAVITY=false;roll=0;wallMode=0;rest=105;age=0;
        if(health>0)SetStateLabel("See");
    }
    override void Tick()
    {
        Super.Tick();
        if(bDestroyed)return;
        if(health<=0){bNOGRAVITY=false;roll=0;return;}
        if(!target||target.health<=0){if(wallMode)ReleaseWall();return;}
        if(!wallMode){if(rest>0){rest--;return;}if(pos.y>535 && pos.y<1785 && pos.x<1536 && pos.z<floorz+4)PickFace();return;}
        age++;
        if(wallMode==1)
        {
            Vector2 delta=foot-pos.xy;
            if(delta.Length()<8){wallMode=2;age=0;bNOGRAVITY=true;roll=foot.x>768?-65:65;vel=(0,0,0);VrqTest.Log(String.Format("courier on the wall at %d,%d", int(pos.x), int(pos.y)));return;}
            if(age>140){ReleaseWall();return;}
            Vector2 step=delta.Unit()*5;
            if(!TryMove(pos.xy+step,false))
                TryMove(pos.xy+(step.y,-step.x),false);
            angle=atan2(delta.y,delta.x);return;
        }
        if(age<=23){vel=(0,0,0);SetZ(min(pos.z+3,ceilingz-height-4));return;}
        A_FaceTarget();
        if(age==32 && CheckSight(target))PQThrow("VrkPQTicket");
        if(age>=42){Vector2 leap=(target.pos.xy-pos.xy).Unit()*7;ReleaseWall();vel=(leap,1);}
    }
    States { Scramble: PQCR AB 3; Loop; }
}
class VrqBottleClerk : VrkPQClerk
{
    Default { Health 47; Tag "Bottle thrower"; }
    void Lob()
    {
        if(!target||!CheckSight(target)||Distance2D(target)>640)return;
        A_FaceTarget();
        Vector2 delta=target.pos.xy-pos.xy;
        let bottle=Actor.Spawn("VrqBottle",(pos.xy+delta.Unit()*(radius+10),pos.z+36));
        if(bottle==null)return;
        bottle.target=self;
        double flight=clamp(delta.Length()/12.,16.,50.);
        bottle.vel=(delta/flight,(target.floorz+3-bottle.pos.z)/flight+0.25*(flight+1));
    }
    States { Missile: PQCL C 19 Bright A_FaceTarget; PQCL C 4 { Lob(); } PQCL A 55; Goto See; }
}
class VrqBottle : Actor
{
    Default { Projectile; -NOGRAVITY Gravity 0.5; Radius 5; Height 9; Damage 0; Scale 1; }
    States
    {
    Spawn: QBOT A 2 Bright; Loop;
    Death: TNT1 A 0 { let patch=Actor.Spawn("VrqSpill",(pos.xy,floorz+1)); if(patch)patch.target=target; let hl = VrkPQHandler.Get(); VrqTest.Log(hl != null && level.time < hl.sprinklerUntil ? "bottle lands: no fire (the sprinklers are on)" : "bottle lands: fire on the floor"); }
        TNT1 A 1; Stop;
    }
}
class VrqSpill : Actor
{
    int life;
    Default { +NOINTERACTION +NOGRAVITY +FLATSPRITE Scale 1.6; RenderStyle "Translucent"; Alpha 0.9; }
    override void Tick()
    {
        Super.Tick();if(bDestroyed)return;
        let hall=VrkPQHandler.Get();
        if(hall==null || hall.stage!=VrkPQHandler.S_WAITROOM || level.time<hall.sprinklerUntil){Destroy();return;}
        if(++life>=140){Destroy();return;}
        if(life>112)alpha=(140-life)/32.;
        let p=players[0].mo;
        if(life>12 && life%14==0 && p && p.health>0 && abs(p.pos.z-pos.z)<25 && Distance2D(p)<47 && CheckSight(p))
            p.DamageMobj(self,target,3,'Fire');
    }
    States { Spawn: QFIR AB 4 Bright; Loop; }
}
class VrqSprinklerPanel : Actor
{
    Default { +NOBLOCKMAP +NOGRAVITY Radius 12; Height 45; Tag "Sprinkler valve"; }
    States { Spawn: TNT1 A -1; Stop; }
}