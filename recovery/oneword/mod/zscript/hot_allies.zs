// dev28: the VranChat hotline's callers on the field (DESIGN_HOTLINE.md). The line-up, the key, the revive, Audrey's
// question card and the HUD are in hot_hotline.zs (VrkHotHandler).
//
// Every caller who walks with Vran is a VrkHotAlly, built on Lexie and Rikki's companion (VrkOACompanion, itself an
// Audrey): the same following, catching up and never being stranded. On top of that:
//  - no friendly fire: nothing Vran does hurts them (DamageMobj), and they step out of his line of fire as Audrey does;
//  - enemies can knock them out (their own stamina, hp, not the actor's health); down, they lie there until Vran holds
//    E beside them (VrkHotHandler.ReviveTick) or the call ends;
//  - the call runs out: they say goodbye and fade away (VrkHotHandler hangs them up).
// No loop here can run on: every search is one block iterator with a fixed cap.

class VrkHotAlly : VrkOACompanion
{
	int hp, maxHp;
	int callTics;            // tics left on the call
	int actTics, actFrame;   // > 0: an action picture (a punch, the soundboard) over the walk
	int painTics;
	int leaveTics;           // > 0: hanging up, fading out
	bool leaving;
	int koTics;            // tics spent down

	Default
	{
		Tag "Caller";
		Speed 8;
	}

	String whoId;            // the caller id in the line-up (JAKE, AUDREY ...)
	clearscope String Who() const { return whoId; }
	virtual String LineOut() { return ""; }
	virtual int PainFrame() { return 1; }
	virtual String LineDown() { return ""; }
	virtual String LineUp() { return ""; }
	virtual String LineIn() { return ""; }
	virtual String KillKey() { return ""; }
	virtual void ActTick(PlayerPawn p) {}
	// callers with no knocked-out frames (Lexie, Rikki) lie down by rolling their standing picture onto the floor
	virtual void DownPose(bool on) {}
	virtual bool HoldStill() { return false; }      // true: stands where she is (Audrey while she asks)
	int callMax;             // the call's full length (the HUD's bar)
	double side;             // her or his place beside him: 90 his left, -90 his right (set by VrkHotHandler)
	override double SideAngle() { return side != 0 ? side : 90; }

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		maxHp = max(1, maxHp);
		hp = maxHp;
	}

	static bool Log() { let c = CVar.FindCVar("vrkhot_debug"); return c != null && c.GetBool(); }

	// a line in a speech bubble beside them (the game's own bark box)
	bool HotSay(String key)
	{
		let h = VrkHandler.Get();
		if (h == null || key.Length() == 0) return false;
		h.barkCooldown = 0;
		bool ok = h.Bark(key, true, self);
		if (Log()) Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT say %s %s", key, ok ? "shown" : "not shown");
		return ok;
	}

	// ---- no friendly fire; enemies knock them out
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (down || leaving || damage <= 0) return 0;
		if (source == null || source == self || source.player != null || source.bFriendly || source is "VrkAudrey") return 0;
		if (inflictor != null && (inflictor.player != null || inflictor is "VrkThrown")) return 0;
		let vh = VrkHandler.Get();
		if (vh != null && vh.SceneOpen()) return 0;
		hp -= max(1, damage * 6 / 10);      // callers take six tenths (they should last a fight, not drop at once)
		painTics = 8;
		if (Log()) Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT %s hit for %d by %s: %d left", Who(), damage, source.GetClassName(), hp);
		if (hp <= 0) GoDown();
		return 0;
	}

	void GoDown()
	{
		hp = 0;
		down = true;
		koTics = 0;
		bShootable = false;
		vel = (0, 0, 0);
		walking = false;
		SetStateLabel("Down");
		DownPose(true);
		Spawn("VrkStars", pos + (0, 0, height * 0.5));
		// whoever was after them goes back to Vran
		let p = players[0].mo;
		let it = BlockThingsIterator.Create(self, 1500);
		for (int n = 0; n < 512 && it.Next(); n++)
		{
			Actor a = it.thing;
			if (a != null && a.target == self) a.target = p;
		}
		HotSay(LineDown());
		Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT %s knocked out", Who());
	}

	void GetUp()
	{
		down = false;
		bShootable = true;
		hp = max(1, maxHp * 6 / 10);
		painTics = 0;
		SetStateLabel("Spawn");
		DownPose(false);
		HotSay(LineUp());
		Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT %s revived", Who());
	}

	void HangUp(String line)
	{
		if (leaving) return;
		if (!down) HotSay(line);
		leaving = true;
		leaveTics = 35;
		following = false;
		bShootable = false;
		A_SetRenderStyle(1.0, STYLE_Translucent);
		Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT %s hung up", Who());
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen()) return;
		if (painTics > 0) painTics--;
		if (actTics > 0) actTics--;
		if (callTics > 0) callTics--;
		if (down) koTics++;
		if (leaving)
		{
			vel.xy = (0, 0);
			alpha = max(0, alpha - 1.0 / 35);
			if (--leaveTics <= 0) Destroy();
		}
	}

	// in his line of fire (in front of him, within punching or throwing range): a step sideways out of it (Audrey's rule)
	bool DodgeFire(PlayerPawn p)
	{
		double d = Distance2D(p);
		if (d >= 400 || d <= 8) return false;
		double rel = DeltaAngle(p.angle, p.AngleTo(self));
		if (abs(rel) >= (d < 120 ? 45 : 14)) return false;
		double side = p.angle + (rel >= 0 ? 90 : -90);
		if (TryMove(pos.xy + (cos(side), sin(side)) * 8, true) || TryMove(pos.xy - (cos(side), sin(side)) * 8, true))
		{
			angle = side;
			Animate(true);
			return true;
		}
		return false;
	}

	void A_HotThink()
	{
		if (down || leaving) return;
		let p = players[0].mo;
		if (p == null) return;
		if (!HoldStill() && !DodgeFire(p)) FollowThink();
		ActTick(p);
		if (painTics > 0) frame = PainFrame();
		else if (actTics > 0) frame = actFrame;
	}

	// the nearest enemy within r of a point (bosses included), or null
	static Actor FoeNear(Actor from, double r)
	{
		if (from == null) return null;
		Actor best = null;
		double bd = r;
		let it = BlockThingsIterator.Create(from, r);
		for (int n = 0; n < 256 && it.Next(); n++)
		{
			Actor a = it.thing;
			if (!VrkSpells.IsFoe(a)) continue;
			double d = from.Distance2D(a);
			if (d < bd) { bd = d; best = a; }
		}
		return best;
	}

	// every enemy within r of a point: stunned for tics (bosses for a third of it, at least a second). Returns how many.
	static int StunAround(Actor from, double r, int tics)
	{
		if (from == null) return 0;
		int n = 0;
		let it = BlockThingsIterator.Create(from, r);
		for (int k = 0; k < 256 && it.Next(); k++)
		{
			Actor a = it.thing;
			if (!VrkSpells.IsFoe(a) || a is "VrkDummy" || from.Distance2D(a) > r) continue;
			let s = VrkDPStatus.Of(a);
			if (s == null) continue;
			s.stun = max(s.stun, VrkSpells.IsBoss(a) ? max(35, tics / 3) : tics);
			n++;
		}
		return n;
	}
}

// =====================================================================================================================
// Jake, the producer. P3JK has D for his punch, G for his shout, H for pain, I..N for falling and O for his soundboard.
// =====================================================================================================================
class VrkHotJake : VrkHotAlly
{
	const BOARD_EVERY = 35 * 8;
	const BOARD_FRAME = 14;  // P3JK O
	int punchWait;
	int boardWait;
	int boardTurn;            // 0 We believe in you, 1 the air horn
	bool beefGiven;

	Default
	{
		Tag "Jake";
		Radius 16;
		Height 56;
	}

	override void BeginPlay() { Super.BeginPlay(); maxHp = 200; whoId = "JAKE"; }
	override String LineOut() { return random(0, 1) ? "$HOT_JAKE_OUT1" : "$HOT_JAKE_OUT2"; }
	override String LineIn() { return "$HOT_JAKE_IN" .. random(1, 3); }
	override String KillKey() { return "$HOT_JAKE_KILL" .. random(1, 4); }
	override int PainFrame() { return 7; }
	override String LineDown() { return "$HOT_JAKE_DOWN"; }
	override String LineUp() { return "$HOT_JAKE_UP"; }

	States
	{
	Spawn:
		P3JK B 2 A_HotThink;
		Loop;
	Walk:
		P3JK A 2 A_HotThink;
		Loop;
	Cower:
		P3JK B 2 A_HotThink;
		Loop;
	Hurt:
		P3JK H 4;
		Goto Spawn;
	Kneel:
	Sit:
		P3JK B 2 A_HotThink;
		Loop;
	Down:
		P3JK I 4;
		P3JK J 4;
		P3JK K 4;
		P3JK L 4;
		P3JK M 4;
		P3JK N -1;
		Stop;
	}

	override void ActTick(PlayerPawn p)
	{
		let hh = VrkHotHandler.Get();
		if (punchWait > 0) punchWait--;
		if (boardWait > 0) boardWait--;
		// his fists: whoever is close to him
		Actor foe = FoeNear(self, 76);
		if (foe != null && punchWait <= 0 && actTics <= 0)
		{
			A_Face(foe);
			actFrame = 3; actTics = 10;
			punchWait = 35;
			foe.DamageMobj(self, self, random(8, 12), 'Melee');
			if (Log()) Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT Jake punches %s", foe.GetClassName());
		}
		// the soundboard, in a fight: We believe in you, then the air horn, in turn
		Actor near = FoeNear(p, 600);
		if (near != null && boardWait <= 0)
		{
			boardWait = BOARD_EVERY;
			actFrame = BOARD_FRAME; actTics = 24;
			if (boardTurn == 0)
			{
				if (p.health < 100) p.GiveBody(10, 100);
				let f = p.FindInventory("VrkFocus");
				if (f != null) f.Amount = min(f.MaxAmount, f.Amount + 15);
				HotSay("$HOT_JAKE_BELIEVE");
				for (int i = 0; i < 12; i++) p.A_SpawnParticle(0xF2C85A, SPF_FULLBRIGHT, 30, 5, 0, frandom(-24, 24), frandom(-24, 24), frandom(10, 60), 0, 0, 0.8);
				if (hh != null) { hh.Flash(1); hh.Board(1); }
				Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT Jake: We believe in you (health %d)", p.health);
			}
			else
			{
				int n = StunAround(p, 320, 88);
				VrkHotHorn.Blast(p);
				HotSay("$HOT_JAKE_HORN");
				if (hh != null) { hh.Flash(2); hh.Board(2); }
				Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT Jake: the air horn stuns %d", n);
			}
			boardTurn ^= 1;
		}
		// beef, once a call, when he is low
		if (!beefGiven && p.health > 0 && p.health < 40)
		{
			beefGiven = true;
			Vector2 at = p.pos.xy + (cos(p.angle), sin(p.angle)) * 24;
			let b = Spawn("VrkP3Beef", (at.x, at.y, p.pos.z + 8));
			if (b != null) b.vel = (0, 0, 2);
			HotSay("$HOT_JAKE_BEEF");
			Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT Jake tosses beef (health %d)", p.health);
		}
		// Punany has no weakness: once a level, when he is very low
		if (hh != null && !hh.noWeakUsed && p.health > 0 && p.health < 30)
		{
			hh.noWeakUsed = true;
			p.GiveInventory("VrkHotNoWeakness", 1);
			actFrame = 6; actTics = 35;
			HotSay("$HOT_JAKE_NOWEAK");
			hh.Flash(3);
			Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT Punany has no weakness: 10 s (health %d)", p.health);
		}
	}
}

// =====================================================================================================================
// Audrey on the line: the check-in. She stands by while the card is up, then walks with him for a while. She never
// fights; she cowers by his side. Sprites AUDR: A walk_a, B stand, C walk_b, D cower; E pain, F..J down.
// =====================================================================================================================
class VrkHotAudrey : VrkHotAlly
{
	bool asking;              // the card is up: she stands facing him

	Default
	{
		Tag "Audrey";
		Radius 14;
		Height 54;
	}

	override void BeginPlay() { Super.BeginPlay(); maxHp = 100; whoId = "AUDREY"; }
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		VrkTopFigure.Attach(self, 1);        // her own figure in the top-down view (the companion took Audrey's off)
	}
	override String LineOut() { return "$HOT_AUD_OUT"; }
	override String KillKey() { return "$HOT_AUD_KILL" .. random(1, 2); }
	override bool HoldStill() { return asking; }
	override int PainFrame() { return 4; }
	override String LineDown() { return "$HOT_AUD_DOWN"; }
	override String LineUp() { return "$HOT_AUD_UP"; }

	States
	{
	Spawn:
		AUDR B 2 A_HotThink;
		Loop;
	Walk:
		AUDR A 2 A_HotThink;
		Loop;
	Cower:
		AUDR D 2 A_HotThink;
		Loop;
	Hurt:
		AUDR E 4;
		Goto Spawn;
	Kneel:
	Sit:
		AUDR B 2 A_HotThink;
		Loop;
	Ask:
		AUCL A -1;           // the asking picture (set by ActTick while the card is up)
		Stop;
	Down:
		AUDR E 5;
		AUDR F 5;
		AUDR G 5;
		AUDR H 5;
		AUDR I 5;
		AUDR J -1;
		Stop;
	}

	override void ActTick(PlayerPawn p)
	{
		if (asking)
		{
			A_Face(p, 12);
			vel.xy = (0, 0);
			// her clipboard (AUDREY_CLIPBOARD, batch 25: sprites AUCL A, eight angles)
			if (painTics <= 0) { sprite = GetSpriteIndex("AUCL"); frame = 0; } else frame = 1;
			return;
		}
		// someone close: she cowers (the picture only; following keeps her by him)
		if (FoeNear(self, 112) != null) { actFrame = 3; actTics = 6; }
	}
}

// =====================================================================================================================
// Phase 2: Lexie and Rikki on the line, in levels they are not already in. Their own sprites (LEXI / RIKK: A walk_a,
// B stand, C walk_b, D Lexie's phone out / Rikki kneeling at the laptop); no knocked-out frames, so down they lie
// flat (the standing picture rolled onto the floor).
// =====================================================================================================================
class VrkHotLexie : VrkHotAlly
{
	int liveWait, liveTurn;
	Default
	{
		Tag "Lexie";
		+ROLLSPRITE
	}
	override void BeginPlay() { Super.BeginPlay(); maxHp = 120; whoId = "LEXIE"; }
	override String LineIn() { return "$HOT_LEX_IN"; }
	override String LineOut() { return "$HOT_LEX_OUT"; }
	override String LineDown() { return "$HOT_LEX_DOWN"; }
	override String LineUp() { return "$HOT_LEX_UP"; }
	override String KillKey() { return "$HOT_LEX_KILL" .. random(1, 2); }
	override int PainFrame() { return 1; }
	override void DownPose(bool on) { roll = on ? 90 : 0; }

	States
	{
	Spawn:
		LEXI B 2 A_HotThink;
		Loop;
	Walk:
		LEXI A 2 A_HotThink;
		Loop;
	Cower:
		LEXI B 2 A_HotThink;
		Loop;
	Hurt:
		LEXI B 4;
		Goto Spawn;
	Kneel:
	Sit:
		LEXI B 2 A_HotThink;
		Loop;
	Down:
		LEXI B -1;
		Stop;
	}

	// she goes live: everyone near her stops to look at her phone
	override void ActTick(PlayerPawn p)
	{
		if (liveWait > 0) liveWait--;
		if (liveWait > 0 || FoeNear(p, 520) == null) return;
		liveWait = 35 * 9;
		actFrame = 3; actTics = 40;
		int n = StunAround(self, 420, 105);
		static const String lines[] = { "$HOT_LEX_LIVE1", "$HOT_LEX_LIVE2", "$HOT_LEX_LIVE3" };
		HotSay(lines[liveTurn % 3]);
		liveTurn++;
		for (int i = 0; i < 10; i++) A_SpawnParticle(0xFF6EB4, SPF_FULLBRIGHT, 24, 4, 0, frandom(-12, 12), frandom(-12, 12), height * 0.7, frandom(-1, 1), frandom(-1, 1), frandom(0.5, 1.5));
		let hh = VrkHotHandler.Get();
		if (hh != null) hh.Flash(4);
		Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT Lexie goes live: %d stop to look", n);
	}
}

class VrkHotRikki : VrkHotAlly
{
	int hackWait, jamLeft;
	Default
	{
		Tag "Rikki";
		+ROLLSPRITE
	}
	override void BeginPlay() { Super.BeginPlay(); maxHp = 120; whoId = "RIKKI"; }
	override String LineIn() { return "$HOT_RIK_IN"; }
	override String LineOut() { return "$HOT_RIK_OUT"; }
	override String LineDown() { return "$HOT_RIK_DOWN"; }
	override String LineUp() { return "$HOT_RIK_UP"; }
	override String KillKey() { return "$HOT_RIK_KILL" .. random(1, 2); }
	override int PainFrame() { return 1; }
	override void DownPose(bool on) { roll = on ? 90 : 0; }

	States
	{
	Spawn:
		RIKK B 2 A_HotThink;
		Loop;
	Walk:
		RIKK A 2 A_HotThink;
		Loop;
	Cower:
		RIKK B 2 A_HotThink;
		Loop;
	Hurt:
		RIKK B 4;
		Goto Spawn;
	Kneel:
	Sit:
		RIKK B 2 A_HotThink;
		Loop;
	Down:
		RIKK B -1;
		Stop;
	}

	// every enemy within r of him: no shooting for now (a monster does not fire while its reactiontime runs; fists
	// still work). Returns how many.
	static int JamAround(Actor from, double r, bool mark)
	{
		int n = 0;
		let it = BlockThingsIterator.Create(from, r);
		for (int k = 0; k < 256 && it.Next(); k++)
		{
			Actor a = it.thing;
			if (!VrkSpells.IsFoe(a) || a is "VrkDummy" || from.Distance2D(a) > r) continue;
			a.reactiontime = max(a.reactiontime, 8);
			if (mark) a.A_SpawnParticle(0x7CF0FF, SPF_FULLBRIGHT, 16, 4, 0, 0, 0, a.height + 6, frandom(-0.6, 0.6), frandom(-0.6, 0.6), 0.6);
			n++;
		}
		return n;
	}

	// she gets into their guns: six seconds with no shooting near him
	override void ActTick(PlayerPawn p)
	{
		if (hackWait > 0) hackWait--;
		if (jamLeft > 0) { jamLeft--; if (jamLeft % 4 == 0) JamAround(p, 650, jamLeft % 16 == 0); }
		if (hackWait > 0 || FoeNear(p, 600) == null) return;
		hackWait = 35 * 10;
		jamLeft = 35 * 6;
		actFrame = 3; actTics = 50;
		int n = JamAround(p, 650, true);
		HotSay(random(0, 1) ? "$HOT_RIK_HACK1" : "$HOT_RIK_HACK2");
		Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT Rikki jams the guns of %d for 6 s", n);
	}
}

// Jake's air horn going off (FX_AIRHORN, batch 25: four frames, sprites HOTA, tools/build_hot_assets.py): a big blast
// in front of Vran's face and a small one over every enemy it stuns
class VrkHotHorn : Actor
{
	Default
	{
		+NOINTERACTION
		+FORCEXYBILLBOARD
		+BRIGHT
		RenderStyle "Translucent";
		Alpha 0.95;
		Scale 0.9;
	}
	States
	{
	Spawn:
		HOTA A 3;
		HOTA B 4;
		HOTA C 5;
		HOTA D 6 A_FadeOut(0.15);
		Stop;
	}

	static void Blast(PlayerPawn p)
	{
		if (p == null) return;
		double z = p.player != null ? p.player.viewz - p.pos.z - 6 : 40;
		let b = Spawn("VrkHotHorn", p.pos + (cos(p.angle) * 56, sin(p.angle) * 56, z));
		if (b != null) b.scale = (1.1, 1.1);
		let it = BlockThingsIterator.Create(p, 320);
		for (int k = 0; k < 256 && it.Next(); k++)
		{
			Actor a = it.thing;
			if (!VrkSpells.IsFoe(a) || a is "VrkDummy" || p.Distance2D(a) > 320) continue;
			let s = Spawn("VrkHotHorn", a.pos + (0, 0, a.height + 10));
			if (s != null) s.scale = (0.45, 0.45);
		}
	}
}

// Punany has no weakness: ten seconds in which nothing hurts Vran
class VrkHotNoWeakness : Inventory
{
	int left;
	Default
	{
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
	}
	override void AttachToOwner(Actor other) { Super.AttachToOwner(other); left = 35 * 10; }
	override bool HandlePickup(Inventory item)
	{
		if (item.GetClass() == GetClass()) { left = 35 * 10; item.bPickupGood = true; return true; }
		return Super.HandlePickup(item);
	}
	override void ModifyDamage(int damage, Name damageType, out int newdamage, bool passive, Actor inflictor, Actor source, int flags)
	{
		if (passive && damage > 0) newdamage = 0;
	}
	override void DoEffect()
	{
		Super.DoEffect();
		if (Owner == null) return;
		if (level.maptime % 6 == 0) Owner.A_SpawnParticle(0xF2C85A, SPF_FULLBRIGHT, 18, 4, 0, frandom(-20, 20), frandom(-20, 20), frandom(8, 56), 0, 0, 0.6);
		if (--left <= 0) { Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT no weakness over"); Destroy(); }
	}
}

// Steady (Audrey's proper answer): a minute at half damage
class VrkHotSteady : Inventory
{
	int left;
	Default
	{
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
	}
	override void AttachToOwner(Actor other) { Super.AttachToOwner(other); left = 35 * 60; }
	override bool HandlePickup(Inventory item)
	{
		if (item.GetClass() == GetClass()) { left = 35 * 60; item.bPickupGood = true; return true; }
		return Super.HandlePickup(item);
	}
	override void ModifyDamage(int damage, Name damageType, out int newdamage, bool passive, Actor inflictor, Actor source, int flags)
	{
		if (passive && damage > 0) newdamage = max(1, damage / 2);
	}
	override void DoEffect()
	{
		Super.DoEffect();
		if (Owner == null) return;
		if (--left <= 0) { Console.PrintfEx(PRINT_NONOTIFY, "VRKHOT steady over"); Destroy(); }
	}
}
