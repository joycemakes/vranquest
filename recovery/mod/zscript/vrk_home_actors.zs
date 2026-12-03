// Part 2, The Blue Light: the household, the cars, the furniture, and the things Vran carries at home.
// The household are knocked out, never killed (stars, and they get up again after a while); nobody in it fights.
// Sprites (tools/build_p2_assets.py): A walk_a, B walk_b, C act (8 angles); D pain, E..I knocked out 1..5.

class VrkHousehold : VrkCrowd
{
	int koTimer;
	Vector2 home;
	double homeAngle;
	int walkTics;
	bool stayDown;            // the Cousins stay down; everyone else gets up again
	String speaker;

	Default
	{
		Health 60;
		Radius 16;
		Height 56;
		Speed 4;
		PainChance 200;
		Mass 400;
		Scale 0.5;
		-COUNTKILL
		+DONTTHRUST
		+NOTARGET
		SeeSound "";
		ActiveSound "";
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		home = pos.xy;
		homeAngle = angle;
		koMessage = "$VRK_KO_GENERIC";
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen()) return;
		if (health <= 0)
		{
			if (!stayDown && ++koTimer > 35 * 15) GetUp();
			return;
		}
		// the mouth: the act frame while this one has the floor
		let h = VrkHandler.Get();
		bool talking = h != null && h.scActive && h.scMode == 1 && h.scSpeaker == speaker && !h.LineDone();
		if (InStateSequence(CurState, ResolveState("Spawn"))) frame = talking ? ((level.maptime / 6) % 2 == 0 ? 2 : 0) : (walkTics > 0 ? ((level.maptime / 8) % 2) : 0);
		if (walkTics > 0) walkTics--;
	}

	void GetUp()
	{
		koTimer = 0;
		let it = ThinkerIterator.Create("VrkStars");
		Actor s;
		while ((s = Actor(it.Next())) != null) if (s.master == self) s.Destroy();
		Revive();
		A_SetHealth(SpawnHealth());
		bSolid = true;
		bShootable = true;
		target = null;
		SetStateLabel("Spawn");
	}

	// Walk a step toward a point (used by the chapter to move people about between beats).
	bool WalkTo(Vector2 to, double spd = 4)
	{
		Vector2 d = to - pos.xy;
		if (d.Length() < spd + 1) return true;
		angle = atan2(d.y, d.x);
		TryMove(pos.xy + d.Unit() * spd, false);
		walkTics = 4;
		return false;
	}

	void PlaceAt(Vector2 at, double ang)
	{
		SetOrigin((at.x, at.y, pos.z), false);
		SetZ(CurSector.floorplane.ZAtPoint(pos.xy));
		angle = ang;
		ClearInterpolation();
	}

	void A_HouseIdle() {}
}

class VrkLandlord : VrkHousehold
{
	Default { Tag "$VRK2_TAG_LANDLORD"; }
	override void PostBeginPlay() { Super.PostBeginPlay(); speaker = "LANDLORD"; }
	States
	{
	Spawn:  LNDL A 4 A_HouseIdle; Loop;
	See:    LNDL A 4; Goto Spawn;
	Pain:   LNDL D 6; Goto Spawn;
	Death:  LNDL E 5; LNDL F 5 A_Scream; LNDL G 5 A_NoBlocking; LNDL H 5; LNDL I -1 A_VrkStars; Stop;
	}
}

class VrkCook : VrkHousehold
{
	Default { Tag "$VRK2_TAG_COOK"; }
	override void PostBeginPlay() { Super.PostBeginPlay(); speaker = "COOK"; }
	States
	{
	Spawn:  COOK A 4 A_HouseIdle; Loop;
	See:    COOK A 4; Goto Spawn;
	Pain:   COOK D 6; Goto Spawn;
	Death:  COOK E 5; COOK F 5 A_Scream; COOK G 5 A_NoBlocking; COOK H 5; COOK I -1 A_VrkStars; Stop;
	}
}

class VrkSon : VrkHousehold
{
	Default { Tag "$VRK2_TAG_SON"; }
	override void PostBeginPlay() { Super.PostBeginPlay(); speaker = "SON"; }
	States
	{
	Spawn:  SONN A 4 A_HouseIdle; Loop;
	See:    SONN A 4; Goto Spawn;
	Pain:   SONN D 6; Goto Spawn;
	Death:  SONN E 5; SONN F 5 A_Scream; SONN G 5 A_NoBlocking; SONN H 5; SONN I -1 A_VrkStars; Stop;
	}
}

// The Uncle with the Truck: next door. When the Cousins are in, he dazzles Vran with the key fob from range; a thrown
// cup makes him drop it (so does knocking him out, which is logged like any other).
class VrkUncle : VrkHousehold
{
	bool hasFob;
	bool dazzling;            // the chapter switches this on for the drive
	int dazzleWait;

	Default { Tag "$VRK2_TAG_UNCLE"; Health 80; }
	override void PostBeginPlay() { Super.PostBeginPlay(); speaker = "UNCLE"; hasFob = true; }

	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (hasFob && inflictor != null && inflictor is "VrkThrown") DropFob();       // any thrown thing, not only a cup
		// a punch from Vran: he fumbles the fob (no damage, no knock-out, nothing for the house rules)
		if (hasFob && source != null && source.player != null && (inflictor == null || !(inflictor is "VrkThrown")))
		{
			DropFob();
			A_Pain();
			return 0;
		}
		int r = Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
		if (health <= 0) VrkDiary.Spoil("fob");      // DIARY (b11): the Uncle killed
		if (health <= 0 && hasFob) DropFob();
		return r;
	}

	void DropFob()
	{
		if (!hasFob) return;
		hasFob = false;
		dazzling = false;
		// dev21 (playtest five C3): it lands at his feet, on his side towards Vran (and glints until it is picked up)
		let v = players[0].mo;
		double a = v != null ? AngleTo(v) : angle;
		Vector2 spot = pos.xy + (cos(a), sin(a)) * (radius + 10);
		let f = Spawn("VrkCarFob", (spot.x, spot.y, pos.z + 24));
		if (f != null) { f.vel = (0, 0, 4); let g = Spawn("VrkFobGlint", f.pos); if (g) g.master = f; }
		A_StartSound("misc/i_pkup", CHAN_BODY);
		let h = VrkHandler.Get();
		if (h != null && h.ext != null && h.ext.chapter != null) h.ext.chapter.SceneEvent("fobdropped");
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen() || health <= 0 || !dazzling) return;
		let v = Vran(players[0].mo);
		if (v == null) return;
		A_Face(v, 12);
		if (dazzleWait > 0) { dazzleWait--; return; }
		if (Distance2D(v) < 560 && CheckSight(v))
		{
			dazzleWait = 35 * 4;
			// the fob's torch has to be pointing roughly at his face: looking away halves it
			double rel = abs(DeltaAngle(v.angle, v.AngleTo(self)));
			v.dazzleTics = rel < 70 ? 40 : 18;
			frame = 2;
			A_StartSound("misc/i_pkup", CHAN_WEAPON);
			let h = VrkHandler.Get();
			if (h != null && random(0, 1) == 0) h.Bark("$VRK2_SUG_4", false, self);
		}
	}

	States
	{
	Spawn:  UNCL A 4 A_HouseIdle; Loop;
	See:    UNCL A 4; Goto Spawn;
	Pain:   UNCL D 6; Goto Spawn;
	Death:  UNCL E 5; UNCL F 5 A_Scream; UNCL G 5 A_NoBlocking; UNCL H 5; UNCL I -1 A_VrkStars; Stop;
	}
}

// The Cousins: a family occasion. Polite and immovable; they shuffle about the drive with their dishes and say sorry.
class VrkCousin : VrkHousehold
{
	int shuffle;
	int cousinStyle, cousinBarkWait;
	bool cousinStyleAssigned;
	Vector2 goal;

	Default { Tag "$VRK2_TAG_COUSIN"; Health 40; Mass 5000; Radius 18; +NOTAUTOAIMED }
	override void PostBeginPlay() { Super.PostBeginPlay(); speaker = "COUSIN"; stayDown = true; goal = pos.xy; }

	void SetCousinStyle(int style)
	{
		cousinStyle = clamp(style, 0, 2);
		cousinStyleAssigned = true;
		ApplyCousinArt();
	}
	void ApplyCousinArt()
	{
		if (frame < 0 || frame > 8) return;
		sprite = GetSpriteIndex(cousinStyle == 1 ? "CSN2" : cousinStyle == 2 ? "CSN3" : "CSIN");
	}
	static void MigrateExisting(VrkHandler h)
	{
		if (h == null) return;
		let it = ThinkerIterator.Create("VrkCousin");
		VrkCousin c;
		for (int count = 0; count < 256 && (c = VrkCousin(it.Next())) != null; count++)
		{
			if (c.cousinStyleAssigned || c.GetClassName() != 'VrkCousin') continue;
			int nearest = -1; double best = 1e30;
			for (int k = 0; k < 12; k++)
			{
				Actor marker = h.FindSpot(21, k);
				if (marker == null) break;
				double distance = (c.home - marker.pos.xy).Length();
				if (distance < best) { best = distance; nearest = k; }
			}
			if (nearest >= 0) c.SetCousinStyle(nearest % 3);
		}
	}

	override void Tick()
	{
		Super.Tick();
		if (!bDestroyed) ApplyCousinArt();
		if (bDestroyed || isFrozen() || health <= 0) return;
		if (cousinBarkWait > 0) cousinBarkWait--;
		let p = players[0].mo;
		if (--shuffle <= 0)
		{
			shuffle = random(40 + cousinStyle * 12, 110 + cousinStyle * 20);
			goal = home + (frandom(-56, 56), frandom(-40, 40));
		}
		if ((goal - pos.xy).Length() > 6) WalkTo(goal, cousinStyle == 1 ? 1.8 : cousinStyle == 2 ? 2.4 : 2.2);
		else if (p != null && Distance2D(p) < 300) A_Face(p, 15);
		if (p != null && Distance2D(p) < 72 && cousinBarkWait == 0 && random(0, 40) == 0)
		{
			let h = VrkHandler.Get();
			if (h != null) h.Bark("$VRK2_COUSIN", false, self);
			if (cousinStyle > 0) cousinBarkWait = 175 + cousinStyle * 35;
		}
	}

	States
	{
	Spawn:  CSIN A 4 A_HouseIdle; Loop;
	See:    CSIN A 4; Goto Spawn;
	Pain:   CSIN D 6; Goto Spawn;
	Death:  CSIN E 5; CSIN F 5 A_Scream; CSIN G 5 A_NoBlocking; CSIN H 5; CSIN I -1 A_VrkStars; Stop;
	}
}

// Friendly household variants: identical story/knock-out contract, distinct drawn clothing and dishes.
class VrkCousinNavy : VrkCousin
{
	override void PostBeginPlay() { Super.PostBeginPlay(); SetCousinStyle(1); cousinBarkWait = 70; }
	States
	{
	Spawn: CSN2 A 4 A_HouseIdle; Loop;
	See: CSN2 A 4; Goto Spawn;
	Pain: CSN2 D 6; Goto Spawn;
	Death: CSN2 E 5; CSN2 F 5 A_Scream; CSN2 G 5 A_NoBlocking; CSN2 H 5; CSN2 I -1 A_VrkStars; Stop;
	ArtRegistry: CSN2 ABC 1; Stop;
	}
}

class VrkCousinRust : VrkCousin
{
	override void PostBeginPlay() { Super.PostBeginPlay(); SetCousinStyle(2); cousinBarkWait = 140; }
	States
	{
	Spawn: CSN3 A 4 A_HouseIdle; Loop;
	See: CSN3 A 4; Goto Spawn;
	Pain: CSN3 D 6; Goto Spawn;
	Death: CSN3 E 5; CSN3 F 5 A_Scream; CSN3 G 5 A_NoBlocking; CSN3 H 5; CSN3 I -1 A_VrkStars; Stop;
	ArtRegistry: CSN3 ABC 1; Stop;
	}
}

// The Grandmother: in her chair by the window. She sees everything. The chair turns (the chapter sets her angle).
class VrkGran : Actor
{
	double wantAngle;
	Default
	{
		Radius 20;
		Height 48;
		Scale 0.5;
		+SOLID
		+FORCEXYBILLBOARD
		+DONTTHRUST
		+NOTAUTOAIMED
		Tag "$VRK2_TAG_GRAN";
	}
	override void PostBeginPlay() { Super.PostBeginPlay(); wantAngle = angle; }
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen()) return;
		double d = DeltaAngle(angle, wantAngle);
		if (abs(d) > 0.5) angle += clamp(d, -4.5, 4.5);
	}
	States
	{
	Spawn:  GRAN A -1; Stop;
	}
}

// ---------------------------------------------------------------- furniture (ITEMS_HOME)
class VrkHomeProp : VrkDecor
{
	Default { Scale 0.5; }
}
class VrkCouch : VrkHomeProp       { Default { Radius 30; Height 34; Scale 1.3; } States { Spawn: HOME A -1; Stop; } }
class VrkComputer : VrkHomeProp    { Default { Radius 18; Height 48; Scale 1.1; } States { Spawn: HOME B -1 Bright; Stop; } }
// the double bed (Chris's playtest, 1 Dec 2026: the single was too small): BEDD is drawn at world size, 160 wide (the biggest thing in the room)
class VrkBed : VrkHomeProp         { Default { Radius 64; Height 30; Scale 1.0; } States { Spawn: BEDD A -1; Stop; } }
class VrkFridge : VrkHomeProp      { Default { Radius 16; Height 72; Scale 1.25; } States { Spawn: HOME D -1; Stop; } }
class VrkStove : VrkHomeProp       { Default { Radius 16; Height 48; Scale 0.8; } States { Spawn: HOME E -1; Stop; } }
class VrkKitchenTable : VrkHomeProp{ Default { Radius 26; Height 34; Scale 1.1; } States { Spawn: HOME F -1; Stop; } }
class VrkLaundry : VrkHomeProp     { Default { Radius 16; Height 48; Scale 1.1; } States { Spawn: HOME G -1; Stop; } }
class VrkHomeBins : VrkHomeProp    { Default { Radius 14; Height 40; Scale 1.0; } States { Spawn: HOME H -1; Stop; } }

// ---------------------------------------------------------------- his walls and his floor (Chris's playtest, 1 Dec 2026)
// A printed photograph taped to the wall (flat against it, slightly crooked). args: 0 kind (0 a woman, 1 a baby
// photo, 2 the elf queen), 1 which picture (1..5 / 1..4), 2 height of its bottom edge, 3 roll + 50, 4 width in map
// units. E on it shows a line (VrkHomeChapter.TalkTo); placed by tools/build_map_home.py.
class VrkWallPic : Actor
{
	Default
	{
		Radius 4;
		Height 8;
		+NOGRAVITY
		+NOBLOCKMAP
		+WALLSPRITE
		+ROLLSPRITE
		+ROLLCENTER
		+DONTSPLASH
		+NOTAUTOAIMED
	}
	int Kind() const { return args[0]; }
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		SetZ(floorz + args[2]);
		roll = args[3] - 50;
		double w = args[4] > 0 ? args[4] : 14;
		// every picture is written the same width: 48 (stand-in) or 96 (drawn) for photos, twice that for the poster
		int tw, th;
		[tw, th] = TexMan.GetSize(TexMan.CheckForTexture(args[0] == 1 ? "PICBA0" : (args[0] == 2 ? "PICWF0" : "PICWA0"), TexMan.Type_Sprite));
		double s = w / max(1, tw);
		scale = (s, args[0] == 2 ? s * 1.2 : s);        // the poster a little taller than drawn
		int n = max(1, args[1]);
		if (args[0] == 1) { sprite = GetSpriteIndex('PICB'); frame = clamp(n - 1, 0, 3); }
		else if (args[0] == 2) { sprite = GetSpriteIndex('PICW'); frame = 5; }
		else { sprite = GetSpriteIndex('PICW'); frame = clamp(n - 1, 0, 4); }
	}
	States
	{
	Spawn:
		PICW A -1;
		Stop;
	Sprites:
		PICB A 0;
		Stop;
	}
}

// Food left on his floor: arg0 0 a sushi tray, 1 a bigger one, 2 a burrito foil. Scenery, not a pickup.
class VrkFloorSushi : Actor
{
	Default
	{
		Radius 8;
		Height 6;
		Scale 0.5;
		+NOBLOCKMAP
		+FORCEXYBILLBOARD
		+NOTAUTOAIMED
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		if (args[0] == 2) { sprite = GetSpriteIndex('RUBS'); frame = 5; scale = (0.45, 0.45); }
		else { sprite = GetSpriteIndex('FOOD'); frame = args[0] == 1 ? 4 : 3; }
	}
	States
	{
	Spawn:
		FOOD D -1;
		Stop;
	Sprites:
		RUBS F 0;
		Stop;
	}
}

// ---------------------------------------------------------------- next door: the Civic and the dump truck
class VrkCivic : Actor
{
	VrkBlueLamp lamp;
	double turnTo;
	bool turning;
	bool lightOn;

	Default
	{
		Radius 40;
		Height 52;
		Scale 0.78;
		+SOLID
		+DONTTHRUST
		+NOTAUTOAIMED
		Mass 10000;
		Tag "$VRK2_TAG_CIVIC";
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		lamp = VrkBlueLamp(Spawn("VrkBlueLamp", pos));
		lightOn = true;
		PlaceLamp();
	}

	void PlaceLamp()
	{
		if (lamp == null) return;
		lamp.SetOrigin(pos + (cos(angle) * 20, sin(angle) * 20, 40), true);
		lamp.bInvisible = !lightOn;
	}

	void SetLight(bool on) { lightOn = on; PlaceLamp(); }

	// Turned round by Vran: half a turn over a second and a bit.
	void TurnRound()
	{
		turnTo = angle + 180;
		turning = true;
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		if (turning)
		{
			double d = DeltaAngle(angle, turnTo);
			if (abs(d) <= 4) { angle = turnTo; turning = false; }
			else angle += 4;
		}
		PlaceLamp();
		if (lamp != null && lightOn) lamp.alpha = 0.45 + 0.55 * abs(sin(level.maptime * 5.0));
	}

	States
	{
	Spawn:  CIVC A -1; Stop;
	}
}

class VrkBlueLamp : Actor
{
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+FORCEXYBILLBOARD
		RenderStyle "Add";
		Scale 0.7;
	}
	States
	{
	Spawn:  BLUL A -1 Bright; Stop;
	}
}

class VrkDumpTruck : Actor
{
	Default
	{
		Radius 60;
		Height 110;
		Scale 1.2;
		+SOLID
		+DONTTHRUST
		+NOTAUTOAIMED
		Mass 10000;
	}
	States
	{
	Spawn:  TRCK A -1; Stop;
	}
}

// The beach towel over the Civic's windscreen (and, a week later, on the lawn).
class VrkTowel : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+FORCEXYBILLBOARD
		Scale 0.6;
	}
	States
	{
	Spawn:  TOWL A -1; Stop;
	Lawn:   TOWL B -1; Stop;
	}
}

// ---------------------------------------------------------------- things to use and carry
class VrkDinnerTray : Actor
{
	Default
	{
		Radius 10;
		Height 12;
		Scale 0.45;
		+FORCEXYBILLBOARD
		+NOBLOCKMAP
	}
	States
	{
	Spawn:  FOD2 G -1; Stop;
	}
}

// Where the note goes over the fence (invisible; the prompt shows when he stands at it).
class VrkFenceDrop : VrkSpot
{
}

// The bus stop at the end of the drive: the travel map.
class VrkTravelPost : VrkBusStop
{
}

class VrkCarFob : Inventory
{
	Default
	{
		Inventory.MaxAmount 1;
		Inventory.Icon "FOBKA0";
		Inventory.PickupMessage "$VRK2_GOT_FOB";
		Inventory.PickupSound "misc/i_pkup";
		Tag "$VRK2_TAG_FOB";
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		Scale 0.5;
		+FORCEXYBILLBOARD
	}
	States
	{
	Spawn:  FOBK A -1 Bright; Stop;
	}
}

class VrkNoteBag : Inventory
{
	Default
	{
		Inventory.MaxAmount 1;
		Inventory.Icon "NOTBA0";
		Tag "$VRK2_TAG_NOTE";
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
	}
	States
	{
	Spawn:  NOTB A -1; Stop;
	}
}

// The wider food list (ITEMS_FOOD2) where it fits at home: tea, his coffee, a hash brown. Plain heals for now; the
// craving and purity gauges are a later build step.
class VrkTea : VrkFood
{
	Default { Inventory.Amount 10; Inventory.MaxAmount 100; Inventory.PickupMessage "$VRK2_GOT_TEA"; }
	States { Spawn: FOD2 C -1; Stop; }
}
class VrkCoffee : VrkFood
{
	Default { Inventory.Amount 10; Inventory.MaxAmount 100; Inventory.PickupMessage "$VRK2_GOT_COFFEE"; }
	States { Spawn: FOD2 F -1; Stop; }
}
class VrkHashBrown : VrkFood
{
	Default { Inventory.Amount 15; Inventory.MaxAmount 100; Inventory.PickupMessage "$VRK2_GOT_HASHBROWN"; }
	States { Spawn: FOD2 E -1; Stop; }
}

// The television in the living room: the evening news, most nights (the Prime Minister, beat 1). E: watch it.
class VrkTelevision : VrkHomeProp
{
	// dev21 (playtest five C5): the drawn news pictures (TV_PM_SOCKS, TV_PM_SIT, TV_PM_BEARD) on the set in turn: A-C as
	// they were, D-F once the letter has gone (the socks, the sitting, the beard changed)
	Default { Radius 16; Height 40; Scale 0.42; }
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen()) return;
		let h = VrkHandler.Get();
		int after = (h != null && h.ext != null && h.ext.Choice("pmletter") == 1) ? 3 : 0;
		frame = after + (level.maptime / 140) % 3;
	}
	States { Spawn: TELE A -1 Bright; Stop; }
}

// A glint over the dropped key fob, so it can be seen among the Cousins' feet.
class VrkFobGlint : Actor
{
	Default { +NOINTERACTION +NOBLOCKMAP +BRIGHT RenderStyle "Add"; Alpha 0.9; Scale 0.35; }
	override void Tick()
	{
		Super.Tick();
		if (master == null || master.bDestroyed || Inventory(master).Owner != null) { Destroy(); return; }
		SetOrigin(master.pos + (0, 0, 14 + 3 * sin(level.maptime * 8.0)), true);
		alpha = 0.5 + 0.5 * abs(sin(level.maptime * 9.0));
	}
	States { Spawn: PUFF A -1 Bright; Stop; }
}

// A plastic cup on the garden table by the drive: there is always one to throw at the Uncle (it comes back while he
// still has the fob and Vran has none left).
class VrkCupRefill : Actor
{
	Default { +NOINTERACTION +NOBLOCKMAP RenderStyle "None"; }
	int wait;
	override void Tick()
	{
		Super.Tick();
		let h = VrkHandler.Get();
		let p = players[0].mo;
		if (h == null || p == null || ++wait < 70) return;
		wait = 0;
		let u = VrkUncle(h.FindClass("VrkUncle"));
		if (u == null || !u.hasFob || p.CountInv("VrkCupAmmo") > 0) return;
		let it = ThinkerIterator.Create("VrkCupPickup");
		Actor c;
		while ((c = Actor(it.Next())) != null) if (Inventory(c).Owner == null && Distance2D(c) < 80) return;
		Spawn("VrkCupPickup", pos);
	}
	States { Spawn: TNT1 A -1; Stop; }
}
