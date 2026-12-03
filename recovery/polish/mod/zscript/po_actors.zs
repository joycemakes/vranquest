// The Passport Office (dev8, MAP10): the people and things of the mall at Surrey Central.
// Sprites (dev8/tools/po_assets.py): POQ1..POQ5 the queue (8 angles, A standing), POGD the guard (A stand, B C walk),
// POCK the clerk (front only: A head down, B talking, C looking up), POPM the Prime Minister (PM_STAND / PM_WALK),
// POPR the press, POAD aides, POSV the SUVs, POIT / POI2 the props, POTK the ticket.

// ---------------------------------------------------------------- the queue: a polite, immovable crowd
// Nobody in it can be knocked out or pushed aside. Hitting one, or walking into one, gets a sorry; the guard sees.
class VrkPOQueuer : Actor
{
	int kind;              // which of the five people (args[0])
	int place;             // place in the line (args[1], 0 at the counter)
	double homeAngle;
	int barkWait;
	int fidget;

	Default
	{
		Radius 16;
		Height 56;
		Scale 0.5;
		Mass 100000;
		+SOLID
		+SHOOTABLE
		+NOBLOOD
		+DONTTHRUST
		+NOTAUTOAIMED
		+FORCEXYBILLBOARD
		+NOTARGET
		Tag "$PO_TAG_QUEUE";
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		kind = clamp(args[0], 0, 4);
		place = args[1];
		homeAngle = angle;
		static const StateLabel looks[] = { "Q1", "Q2", "Q3", "Q4", "Q5" };
		SetStateLabel(looks[kind]);
		barkWait = random(0, 140);
	}

	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		// polite and immovable: no damage, an apology, and the guard has seen it
		let h = VrkHandler.Get();
		if (h != null)
		{
			h.barkCooldown = 0;
			h.Bark("$PO_QUEUE_1", true, self);
			let ch = VrkPOChapter.Get();
			if (ch != null && source != null && source.player != null) ch.Shoved(self);
		}
		return 0;
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen()) return;
		let p = players[0].mo;
		if (p == null) return;
		double d = Distance2D(p);
		// a look over the shoulder at whoever is close, then back to staring at the counter
		double want = d < 110 ? AngleTo(p) : homeAngle;
		double dd = DeltaAngle(angle, want);
		if (abs(dd) > 1) angle += clamp(dd, -6, 6);
		if (barkWait > 0) barkWait--;
		if (d < 84 && barkWait <= 0)
		{
			barkWait = 35 * 6;
			let h = VrkHandler.Get();
			if (h != null) h.Bark("$PO_QUEUE_" .. random(1, 3), false, self);
		}
	}

	States
	{
	Spawn:
	Q1: POQ1 A -1; Stop;
	Q2: POQ2 A -1; Stop;
	Q3: POQ3 A -1; Stop;
	Q4: POQ4 A -1; Stop;
	Q5: POQ5 A -1; Stop;
	}
}

// ---------------------------------------------------------------- the guard: walks him back, kindly, every time
class VrkPOGuard : Actor
{
	Vector2 home;
	double homeAngle;
	bool goHome;
	int walkTics;

	Default
	{
		Radius 16;
		Height 56;
		Scale 0.5;
		Mass 100000;
		+SOLID
		+DONTTHRUST
		+NOTAUTOAIMED
		+FORCEXYBILLBOARD
		Tag "$PO_TAG_GUARD";
	}

	override void PostBeginPlay() { Super.PostBeginPlay(); home = pos.xy; homeAngle = angle; }

	// Set by the chapter while he walks Vran back: place and face, with the walking frames.
	void Escort(Vector2 at, double ang)
	{
		SetOrigin((at.x, at.y, floorz), true);
		SetZ(CurSector.floorplane.ZAtPoint(pos.xy));
		angle = ang;
		walkTics = 4;
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen()) return;
		if (goHome)
		{
			Vector2 d = home - pos.xy;
			if (d.Length() < 5) { goHome = false; angle = homeAngle; }
			else
			{
				bool solid = bSolid;
				bSolid = false;                                   // he walks through the queue's elbows, apologising
				SetOrigin((pos.xy + d.Unit() * min(4.0, d.Length()), pos.z), true);
				SetZ(CurSector.floorplane.ZAtPoint(pos.xy));
				bSolid = solid;
				angle = atan2(d.y, d.x);
				walkTics = 4;
			}
		}
		frame = walkTics > 0 ? 1 + (level.maptime / 8) % 2 : 0;
		if (walkTics > 0) walkTics--;
	}

	States
	{
	Spawn: POGD A -1; Stop;
	}
}

// ---------------------------------------------------------------- the clerk behind the glass: will not look up
class VrkPOClerk : VrkPerson
{
	bool lookUp;
	Default { Tag "$PO_TAG_CLERK"; Scale 0.62; }
	override String SpeakerName() { return "PASSPORT CLERK"; }
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		if (lookUp) frame = 2;
	}
	States
	{
	Spawn: POCK A -1; Stop;
	}
}

// ---------------------------------------------------------------- the things to look at and use
class VrkPOTicketMachine : VrkDecor
{
	Default { Radius 10; Height 52; Scale 0.8; Tag "$PO_TAG_TICKETS"; }
	States { Spawn: POIT A -1; Stop; }
}

class VrkPOLeaflets : VrkDecor
{
	Default { Radius 12; Height 56; Scale 0.8; Tag "$PO_TAG_LEAFLETS"; }
	States { Spawn: POIT D -1; Stop; }
}

// Something on a wall to look at (args[0]: 1 the plaque by the door, 3 the photograph behind the clerk).
class VrkPOLook : VrkSpot
{
}

class VrkPOPlanterPalm : Actor
{
	Default { +NOBLOCKMAP +FORCEXYBILLBOARD Scale 1.4; }   // b6 A4: a palm stands taller than a man (58 -> 90 units)
	States { Spawn: POIT C -1; Stop; }
}

// The review card in the window: two stars out of five (frame A), five the next day (frame B).
class VrkPOSign : Actor
{
	Default { +NOBLOCKMAP +NOGRAVITY +FORCEXYBILLBOARD Scale 0.55; }
	override void PostBeginPlay() { Super.PostBeginPlay(); SetZ(floorz + 46); }
	void FiveStars() { frame = 1; }
	States { Spawn: POI2 A -1; Stop; }
}

class VrkPOBoardPost : VrkDecor
{
	Default { Radius 8; Height 64; Scale 0.8; }
	States { Spawn: POIT B -1; Stop; }
}

class VrkPORopePost : VrkDecor
{
	Default { Radius 6; Height 36; Scale 0.6; }
	States { Spawn: POIT H -1; Stop; }
}

class VrkPOTable : VrkDecor
{
	Default { Radius 20; Height 30; Scale 1.0; }
	States { Spawn: HOME F -1; Stop; }
}

// Food-court heals: his coffee (drawn, ITEMS_FOOD2) and a box of donuts.
class VrkPOCoffee : VrkFood
{
	Default { Inventory.Amount 10; Inventory.MaxAmount 100; Inventory.PickupMessage "$PO_GOT_COFFEE"; }
	States { Spawn: FOD2 F -1; Stop; }
}

class VrkPODonut : VrkFood
{
	Default { Inventory.Amount 20; Inventory.MaxAmount 100; Inventory.PickupMessage "$PO_GOT_DONUT"; }
	States { Spawn: POI2 H -1; Stop; }
}

// His number: 947. The board says 12.
class VrkPOTicket : Inventory
{
	Default
	{
		Inventory.MaxAmount 1;
		Inventory.Icon "POTKA0";
		Tag "$PO_TAG_TICKET";
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
	}
	States { Spawn: POTK A -1; Stop; }
}

// ---------------------------------------------------------------- the next day
class VrkPOPrimeMinister : Actor
{
	int barkWait;
	Default
	{
		Radius 16;
		Height 56;
		Scale 0.5;
		Mass 100000;
		+SOLID
		+DONTTHRUST
		+NOTAUTOAIMED
		+FORCEXYBILLBOARD
		Tag "$PO_TAG_PM";
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen()) return;
		// the press conference: he turns to each side of the scrum in turn, and to Vran when he comes close
		let p = players[0].mo;
		double want = 270 + 35 * sin(level.maptime * 1.6);
		if (p != null && Distance2D(p) < 200) want = AngleTo(p);
		double dd = DeltaAngle(angle, want);
		if (abs(dd) > 1) angle += clamp(dd, -3, 3);
		if (barkWait > 0) barkWait--;
		if (p != null && Distance2D(p) < 260 && barkWait <= 0)
		{
			barkWait = 35 * 9;
			let h = VrkHandler.Get();
			if (h != null) h.Bark("$PO_PM_" .. random(1, 2), false, self);
		}
	}
	States { Spawn: POPM A -1; Stop; }
}

class VrkPOPodium : VrkDecor
{
	Default { Radius 12; Height 44; Scale 0.55; }
	States { Spawn: POIT G -1; Stop; }
}

class VrkPOPress : Actor
{
	int barkWait;
	Default
	{
		Radius 18;
		Height 56;
		Scale 0.5;
		Mass 100000;
		+SOLID
		+DONTTHRUST
		+NOTAUTOAIMED
		+FORCEXYBILLBOARD
		Tag "$PO_TAG_PRESS";
	}
	override void PostBeginPlay() { Super.PostBeginPlay(); barkWait = random(35, 35 * 8); }
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen()) return;
		if (barkWait > 0) barkWait--;
		let p = players[0].mo;
		if (p != null && Distance2D(p) < 160 && barkWait <= 0)
		{
			barkWait = 35 * 10;
			let h = VrkHandler.Get();
			if (h != null) h.Bark("$PO_PRESS_1", false, self);
		}
	}
	States
	{
	Spawn:
		POPR A -1;
		Stop;
	Alternate:
		POPR B -1;
		Stop;
	}
}

class VrkPOAide : Actor
{
	Default
	{
		Radius 16;
		Height 56;
		Scale 0.5;
		Mass 100000;
		+SOLID
		+DONTTHRUST
		+NOTAUTOAIMED
		+FORCEXYBILLBOARD
		Tag "$PO_TAG_AIDE";
	}
	States { Spawn: POAD A -1; Stop; }
}

class VrkPOSuv : Actor
{
	Default
	{
		Radius 40;
		Height 64;
		Scale 0.55;              // b6 A4: the drawn SUV (112 tall) at 0.8 was 90 units, half again a man; now about 62
		Mass 100000;
		+SOLID
		+DONTTHRUST
		+NOTAUTOAIMED
	}
	States { Spawn: POSV A -1; Stop; }
}
