// Food, things to throw, the two quest things, scenery, map spots and the rain.

// ---------------------------------------------------------------- food (burritos heal, sushi overheals)
// Every bite tells the handler, so Audrey can comment.
class VrkFood : Health
{
	bool isSushi;
	Default
	{
		Scale 0.5;
		+FORCEXYBILLBOARD
	}
	override bool TryPickup(in out Actor toucher)
	{
		int gzBefore = toucher != null ? toucher.health : 0;      // DIARY (dev20): health before the bite (eating past full)
		bool ok = Super.TryPickup(toucher);
		if (ok && toucher != null && toucher.player != null)
		{
			let h = VrkHandler.Get();
			if (h != null) h.OnEat(isSushi);
			VrkDiaryHandler.Ate(toucher, self, gzBefore);      // DIARY (dev20): purity, the craving pays double
		}
		return ok;
	}
}

class VrkBurritoHalf : VrkFood
{
	Default
	{
		Inventory.Amount 5;
		Inventory.MaxAmount 100;
		Inventory.PickupMessage "$VRK_GOT_BURRITO_S";
	}
	States
	{
	Spawn:
		FOOD A -1;
		Stop;
	}
}

class VrkBurrito : VrkFood
{
	Default
	{
		Inventory.Amount 15;
		Inventory.MaxAmount 100;
		Inventory.PickupMessage "$VRK_GOT_BURRITO_M";
	}
	States
	{
	Spawn:
		FOOD B -1;
		Stop;
	}
}

class VrkBurritoGiant : VrkFood
{
	Default
	{
		Inventory.Amount 40;
		Inventory.MaxAmount 100;
		Inventory.PickupMessage "$VRK_GOT_BURRITO_L";
	}
	States
	{
	Spawn:
		FOOD C -1;
		Stop;
	}
}

class VrkNigiri : VrkFood
{
	Default
	{
		Inventory.Amount 2;
		Inventory.MaxAmount 200;
		Inventory.PickupMessage "$VRK_GOT_SUSHI_S";
		+INVENTORY.ALWAYSPICKUP
		+COUNTITEM
	}
	override void PostBeginPlay() { Super.PostBeginPlay(); isSushi = true; }
	States
	{
	Spawn:
		FOOD D -1;
		Stop;
	}
}

class VrkSushiRoll : VrkFood
{
	Default
	{
		Inventory.Amount 20;
		Inventory.MaxAmount 200;
		Inventory.PickupMessage "$VRK_GOT_SUSHI_M";
	}
	override void PostBeginPlay() { Super.PostBeginPlay(); isSushi = true; }
	States
	{
	Spawn:
		FOOD E -1;
		Stop;
	}
}

class VrkSushiBoat : VrkFood
{
	Default
	{
		Inventory.Amount 200;
		Inventory.MaxAmount 200;
		Inventory.PickupMessage "$VRK_GOT_SUSHI_L";
		+COUNTITEM
	}
	override void PostBeginPlay() { Super.PostBeginPlay(); isSushi = true; }
	States
	{
	Spawn:
		FOOD F -1;
		Stop;
	}
}

// ---------------------------------------------------------------- things to throw (carried as ammo, counted on the bar)
class VrkCupAmmo : Ammo
{
	Default
	{
		Inventory.Amount 1;
		Inventory.MaxAmount 6;
		Ammo.BackpackAmount 0;
		Ammo.BackpackMaxAmount 6;
		Inventory.Icon "TITMA0";
		Inventory.PickupMessage "$VRK_GOT_CUP";
		Inventory.PickupSound "misc/i_pkup";
		Tag "$VRK_TAG_CUP";
		Scale 0.4;
		+FORCEXYBILLBOARD
	}
	States
	{
	Spawn:
		TITM A -1;
		Stop;
	}
}
class VrkCupPickup : VrkCupAmmo {}

class VrkTubAmmo : Ammo
{
	Default
	{
		Inventory.Amount 1;
		Inventory.MaxAmount 3;
		Ammo.BackpackAmount 0;
		Ammo.BackpackMaxAmount 3;
		Inventory.Icon "TITMB0";
		Inventory.PickupMessage "$VRK_GOT_TUB";
		Inventory.PickupSound "misc/i_pkup";
		Tag "$VRK_TAG_TUB";
		Scale 0.4;
		+FORCEXYBILLBOARD
	}
	States
	{
	Spawn:
		TITM B -1;
		Stop;
	}
}
class VrkTubPickup : VrkTubAmmo {}

class VrkSignAmmo : Ammo
{
	Default
	{
		Inventory.Amount 1;
		Inventory.MaxAmount 1;
		Ammo.BackpackAmount 0;
		Ammo.BackpackMaxAmount 1;
		Inventory.Icon "TITMC0";
		Inventory.PickupMessage "$VRK_GOT_SIGN";
		Inventory.PickupSound "misc/w_pkup";
		Tag "$VRK_TAG_SIGN";
		Scale 0.5;
		+FORCEXYBILLBOARD
	}
	States
	{
	Spawn:
		TITM C -1;
		Stop;
	}
}
class VrkSignPickup : VrkSignAmmo {}

// ---------------------------------------------------------------- quest things
class VrkScoop : Inventory
{
	Default
	{
		Inventory.MaxAmount 1;
		Inventory.Icon "TITMD0";
		Inventory.PickupMessage "$VRK_GOT_SCOOP";
		Inventory.PickupSound "misc/i_pkup";
		Tag "$VRK_TAG_SCOOP";
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		Scale 0.4;
		+FORCEXYBILLBOARD
	}
	States
	{
	Spawn:
		TITM D -1;
		Stop;
	}
}

// LOCKDEFS lock 220 (the fire exit by the stage) opens with it.
class VrkFireExitKey : Key
{
	Default
	{
		Inventory.Icon "TITME0";
		Inventory.PickupMessage "$VRK_GOT_FIREKEY";
		Tag "$VRK_TAG_FIREKEY";
		Scale 0.4;
		+FORCEXYBILLBOARD
	}
	States
	{
	Spawn:
		TITM E -1;
		Stop;
	}
}

// Never given to anyone: the script-opened doors use locks that need it, so pressing Use shows a message.
class VrkNoKey : Key
{
}

// ---------------------------------------------------------------- scenery
// Scenery. Some of it breaks when Vran hits it (playtest three): BreakHealth() > 0. Broken, it is no longer solid,
// shows its broken state (ITEMS_BREAK when drawn; until then the same picture knocked flat and darkened), scatters
// rubbish and one time in six drops half a burrito.
class VrkDecor : Actor
{
	bool broken;

	Default
	{
		Radius 16;
		Height 48;
		+SOLID
		+FORCEXYBILLBOARD
		+NOTAUTOAIMED
		+NOBLOOD
		+DONTTHRUST
	}

	virtual int BreakHealth() { return 0; }
	virtual int BrokenFrame() { return -1; }      // BRKS frame of the broken picture (B seat, D cart, F standee, H arcade)
	virtual bool CanBreakNow() { return true; }

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		if (BreakHealth() > 0) { bShootable = true; A_SetHealth(BreakHealth()); }
	}

	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (BreakHealth() <= 0) return Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
		if (broken || source == null || source.player == null || !CanBreakNow()) return 0;
		health -= damage;
		A_StartSound("misc/i_pkup", CHAN_BODY, CHANF_DEFAULT, 0.5);
		if (health <= 0) Smash();
		return damage;
	}

	virtual void Smash()
	{
		broken = true;
		bSolid = false;
		bShootable = false;
		A_StartSound("misc/gibbed", CHAN_BODY);
		A_SetRenderStyle(1.0, STYLE_Normal);
		bBright = false;
		// the drawn broken picture (ITEMS_BREAK), or the same picture knocked flat and darkened
		int bf = BrokenFrame();
		if (bf >= 0) { sprite = GetSpriteIndex("BRKS"); frame = bf; scale = (0.75, 0.75); }
		else { scale.y *= 0.45; A_SetTranslation("VrkBroken"); }
		for (int i = 0; i < 6; i++)
		{
			let j = Spawn("VrkRubbish", pos + (0, 0, 12));
			if (j) { j.vel = (frandom(-4, 4), frandom(-4, 4), frandom(3, 6)); j.frame = random(0, 4); }
		}
		if (random(0, 5) == 0)
		{
			let f = Spawn("VrkBurritoHalf", pos + (0, 0, 16));
			if (f) { f.vel = (frandom(-2, 2), frandom(-2, 2), 4); f.bDropped = true; }
		}
		let h = VrkHandler.Get();
		if (h != null && (h.testScene > 0 || VrkHandler.NarDebug())) Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG broke %s", GetClassName());
	}
}

// A row of seats: 32 high, so Vran can jump onto and over them; the crowd uses the aisles.
class VrkSeats : VrkDecor
{
	override int BrokenFrame() { return 1; }
	override int BreakHealth() { return 30; }
	Default
	{
		Radius 28;
		Height 32;
	}
	States
	{
	Spawn:
		SEAT A -1;
		Stop;
	}
}

// The pair of seats that glows in the middle of Screen 1: Use them to watch the film.
class VrkGlowSeats : VrkSeats
{
	override bool CanBreakNow()
	{
		let h = VrkHandler.Get();
		return h != null && h.stage >= VrkHandler.ST_BRAWL;
	}
	Actor glow;
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		glow = Spawn("VrkSeatGlow", pos + (0, 0, 2));
	}
	override bool Used(Actor user)
	{
		if (user == null || user.player == null) return false;
		let h = VrkHandler.Get();
		if (h != null) return h.UseGlowSeats(self);
		return false;
	}
	void SetGlowing(bool on)
	{
		bBright = on;
		if (glow != null) glow.bInvisible = !on;
	}
	States
	{
	Spawn:
		SEAT A -1 Bright;
		Stop;
	}
}

class VrkSeatGlow : Actor
{
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+FORCEXYBILLBOARD
		RenderStyle "Add";
		Alpha 0.6;
		Scale 1.1;
	}
	override void Tick()
	{
		Super.Tick();
		alpha = 0.35 + 0.3 * sin(level.maptime * 6.0);
	}
	States
	{
	Spawn:
		GLOW A -1 Bright;
		Stop;
	}
}

class VrkPopMachine : VrkDecor
{
	override int BrokenFrame() { return 3; }
	override int BreakHealth() { return 40; }
	Default
	{
		Radius 20;
		Height 56;
	}
	States
	{
	Spawn:
		DECO C -1;
		Stop;
	}
}

// Velvet rope posts: low enough to jump.
class VrkRope : VrkDecor
{
	override int BrokenFrame() { return 11; }
	override int BreakHealth() { return 15; }
	Default
	{
		Radius 8;
		Height 32;
	}
	States
	{
	Spawn:
		DECO D -1;
		Stop;
	}
}

class VrkStandee : VrkDecor
{
	override int BrokenFrame() { return 5; }
	override int BreakHealth() { return 15; }
	Default
	{
		Radius 12;
		Height 56;
	}
	States
	{
	Spawn:
		DECO E -1;
		Stop;
	}
}

// Bins: solid until punched. A few punches dent it, a few more burst it: rubbish everywhere, and one time in four a
// half burrito. Sprites BINS A whole, B dented, C burst (ITEMS_BIN when drawn; a stand-in until then).
class VrkBin : VrkDecor
{
	Default
	{
		Radius 12;
		Height 32;
		Health 24;
		+SHOOTABLE
		+NOBLOOD
		+DONTTHRUST
		+NOTAUTOAIMED
		Mass 10000;
	}
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (source == null || source.player == null) return 0;          // only Vran breaks bins
		int r = Super.DamageMobj(inflictor, source, damage, mod, flags | DMG_NO_PAIN, angle);
		if (health > 0 && health <= 14 && frame == 0) { frame = 1; A_StartSound("misc/i_pkup", CHAN_BODY, CHANF_DEFAULT, 0.6); }
		return r;
	}
	void A_Burst()
	{
		A_StartSound("misc/gibbed", CHAN_BODY);
		bSolid = false;
		for (int i = 0; i < 8; i++)
		{
			let j = Spawn("VrkRubbish", pos + (0, 0, 12));
			if (j) { j.vel = (frandom(-4, 4), frandom(-4, 4), frandom(3, 6)); j.frame = random(0, 4); }
		}
		if (random(0, 3) == 0)
		{
			let f = Spawn("VrkBurritoHalf", pos + (0, 0, 16));
			if (f) { f.vel = (frandom(-2, 2), frandom(-2, 2), 4); f.bDropped = true; }
		}
	}
	States
	{
	Spawn:
		BINS A -1;
		Stop;
	Death:
		BINS C -1 A_Burst;
		Stop;
	}
}

class VrkRubbish : Actor
{
	Default
	{
		Radius 2;
		Height 2;
		+NOBLOCKMAP
		+DROPOFF
		+NOTELEPORT
		+FORCEXYBILLBOARD
		Scale 0.3;
	}
	States
	{
	Spawn:
		RUBS "#" 700;
		RUBS "#" 1 A_FadeOut(0.05);
		Wait;
	Sprites:
		BINJ A 0;
		BRKS A 0;
		RUBS A 0;
		Stop;
	}
}

// Playtest four B3: the drinks on the Screen 1 stage (ITEMS_STAGEDRINKS). arg0: 0 the drinks table, 1 the stack of
// cups and the crate of bottles. The first punch knocks them about (the hit picture), the next smashes them.
class VrkStageDrinks : VrkDecor
{
	Default
	{
		Radius 14;
		Height 40;
		Scale 0.62;
		Mass 10000;
	}
	override int BreakHealth() { return 12; }
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		if (args[0] == 1) SetStateLabel("Cups");
	}
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		bool was = broken;
		int r = Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
		let hh = VrkHandler.Get();
		if (hh != null && hh.testScene > 0) Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG stage drinks %d hit for %d, health %d", args[0], r, health);
		if (!was && !broken && r > 0) { if (args[0] == 1) SetStateLabel("CupsHit"); else SetStateLabel("TableHit"); }
		return r;
	}
	override void Smash()
	{
		broken = true;
		bSolid = false;
		bShootable = false;
		A_StartSound("misc/gibbed", CHAN_BODY);
		if (args[0] == 1) SetStateLabel("CupsSmashed"); else SetStateLabel("TableSmashed");
		for (int i = 0; i < 8; i++)
		{
			let j = Spawn("VrkRubbish", pos + (0, 0, 16));
			if (j) { j.vel = (frandom(-4, 4), frandom(-4, 4), frandom(3, 6)); j.frame = (i % 3 == 0) ? 0 : 1; }
		}
		let h = VrkHandler.Get();
		if (h != null && (h.testScene > 0 || VrkHandler.NarDebug())) Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG broke %s %d", GetClassName(), args[0]);
	}
	States
	{
	Spawn:
		SDRK A -1;
		Stop;
	TableHit:
		SDRK B -1;
		Stop;
	TableSmashed:
		SDRK C -1;
		Stop;
	Cups:
		SDRK D -1;
		Stop;
	CupsHit:
		SDRK E -1;
		Stop;
	CupsSmashed:
		SDRK F -1;
		Stop;
	}
}

class VrkArcade : VrkDecor
{
	override int BrokenFrame() { return 7; }
	override int BreakHealth() { return 60; }
	Default
	{
		Radius 20;
		Height 64;
		Scale 1.15;              // b6 A4: an arcade cabinet is taller than a man (64 -> 74 units)
	}
	States
	{
	Spawn:
		DECO G -1 Bright;
		Stop;
	}
}

class VrkLamp : VrkDecor
{
	Default
	{
		Radius 10;
		Height 64;
	}
	States
	{
	Spawn:
		DECO H -1 Bright;
		Stop;
	}
}

class VrkBusStop : VrkDecor
{
	Default
	{
		Radius 8;
		Height 72;
		Scale 0.8;
	}
	States
	{
	Spawn:
		BUSS A -1;
		Stop;
	}
}

// The projector in the booth (the booth is an optional side room now).
class VrkProjector : VrkDecor
{
	Default
	{
		Radius 20;
		Height 40;
		Scale 0.95;
	}
	States
	{
	Spawn:
		BOTH A -1;           // ITEMS_BOOTH projector_side: seen from the side, facing the window
		Stop;
	}
}

// An invisible map spot; args[0] says what it is for (see VrkHandler.SPOT_*).
class VrkSpot : Actor
{
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		RenderStyle "None";
	}
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}
}

// ---------------------------------------------------------------- rain (only under open sky)
class VrkRainSpawner : Actor
{
	// It rains from the first frame, also while a scene holds everything else still (NOTIMEFREEZE).
	Default
	{
		Radius 1;
		Height 1;
		+NOINTERACTION
		+NOBLOCKMAP
		+NOTIMEFREEZE
		RenderStyle "None";
	}
	States
	{
	Spawn:
		TNT1 A 1 A_VrkRain;
		Loop;
	}

	void A_VrkRain() {} // VrkAtmosphere owns the global rain budget.

}

class VrkRainDrop : Actor
{
	double floorAt;
    int rainAge;

	Default
	{
		Radius 1;
		Height 1;
		+NOINTERACTION
		+NOBLOCKMAP
		+NOTIMEFREEZE
		+FORCEYBILLBOARD
		RenderStyle "Add";
		Alpha 0.85;
		Scale 1.1;
	}
	States
	{
	Spawn:
		RAIN A -1;
		Stop;
	Splash:
		RAIN B 3;
		RAIN C 3;
		Stop;
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
        let weather=CVar.FindCVar("vrk_rain");
        let sector=level.PointInSector(pos.xy);
        if (++rainAge>45 || (weather!=null && !weather.GetBool()) || sector==null || sector.GetTexture(Sector.ceiling)!=skyflatnum || pos.z>sector.ceilingplane.ZAtPoint(pos.xy)) { Destroy(); return; }
        floorAt=sector.floorplane.ZAtPoint(pos.xy);
		if (pos.z <= floorAt && vel.z != 0)
		{
			// a small splash where it lands
			SetZ(floorAt);
			vel = (0, 0, 0);
			bFORCEYBILLBOARD = false;
			SetStateLabel("Splash");
		}
	}
}

// The fire exit's green light (GLDEFS VRK_EXITGREEN) and a faint green pool on the floor in front of the alcove.
class VrkExitGlow : Actor
{
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+FLATSPRITE
		RenderStyle "Add";
		Alpha 0.45;
		Scale 1.4;
		StencilColor "40 FF 70";
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_SetRenderStyle(0.45, STYLE_AddStencil);
		SetZ(floorz + 1);
	}
	States
	{
	Spawn:
		GLOW A -1 Bright;
		Stop;
	}
}

// A drawn prop placed by the map: args 0 sheet (0 toilets TOIL, 1 booth BOTH, 2 crates CRAT), 1 frame (0-7),
// 2 size in percent of the 64-high drawing, 3 height off the floor (mirrors, the dryer, the fuse box), 4 solid radius.
class VrkProp : Actor
{
	bool broken;
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (!bShootable || broken || source == null || source.player == null) return 0;
		health -= damage;
		if (health <= 0)
		{
			broken = true; bShootable = false; bSolid = false; scale.y *= 0.4;
			A_StartSound("misc/gibbed", CHAN_BODY);
			for (int i = 0; i < 4; i++)
			{
				let j = Spawn("VrkRubbish", pos + (0, 0, 8));
				if (j) { j.vel = (frandom(-3, 3), frandom(-3, 3), frandom(2, 5)); j.frame = random(0, 4); }
			}
		}
		return damage;
	}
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
		static const String sheets[] = { "TOIL", "BOTH", "CRAT" };
		sprite = GetSpriteIndex(sheets[clamp(args[0], 0, 2)]);
		frame = clamp(args[1], 0, 7);
		double sc = (args[2] > 0 ? args[2] : 70) / 100.0;
		scale = (sc, sc);
		SetZ(floorz + args[3]);
		if (args[4] > 0) { A_SetSize(args[4], 64 * sc); bSolid = true; }
		else bSolid = false;
		if (args[0] == 0 && args[1] == 6) { bShootable = true; A_SetHealth(12); }      // the wet floor sign breaks
	}
	States
	{
	Spawn:
		TOIL A -1;
		BOTH A -1;
		CRAT A -1;
		Stop;
	}
}
