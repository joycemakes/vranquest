// The Doom pass (dev12; DESIGN_COMBAT.md sections 3 and 4): magic. Seven spells, Focus, three ranks each.
//
// HOW A LEVEL USES IT
//   VrkSpells.Grant(players[0].mo, "ice");          // learn a spell ("spark" "beam" "ice" "ember" "storm" "word"
//                                                   // "correction"); true if it was new. Grant(p, id, true) also
//                                                   // puts it in his hand.
//   VrkSpells.Has(p, "ice") / VrkSpells.Rank(p, "ice") / VrkSpells.Kills(p, "ice")
//   VrkSpells.SetRobe(p, 1)                         // 1 the junior wizard's cloak and Oak Staff, 2 the Archmage's
//   VrkSpells.NewArena(p)                           // the Correction's charges back (VrkHorde.Start does this)
//   VrkDrill.Begin("ember")                         // Jake's teaching drill (zscript/vrk_basement.zs)
//
// KEYS: every spell is in weapon slot 0 (key 0 cycles them, the mouse wheel passes through them); Q is the next spell
// (from a gun it goes to the last spell used); F1..F7 are offered as dp_spell1..7 in the controls menu (not bound by
// default: F1 is help, F2/F3 save and load, F5 reloads the page in a browser). Fire casts. Hold R and stand still
// to Breathe (Focus comes back fast). The Spark Fist stays on key 1 with the fists.
//
// FOCUS (VrkFocus, 0..100, the blue bar): +1 a second by itself, +8 for each blue shard the dead drop, +12 a second
// while Breathing. Costs, by rank I / II / III:
//   Spark Fist 0 (always works) | Mind Beam 1 per 2 tics held (17.5 a second) | Ice Bolt 10 / 12 / 12, Blizzard 2 per
//   3 tics | Ember 15 / 15 / Meteor 25 | Storm 20 / 20 / thundercloud 35 | The Word 25 | The Correction no Focus:
//   1 / 2 / 3 casts per arena.
// RANKS: from kills made with that spell: rank II at 25, rank III at 75, announced on screen (ICE BOLT II).
//
// Spell damage has its own damage type (VrkSpark VrkBeam VrkIce VrkShatter VrkEmber VrkStorm VrkWord VrkCorrection),
// which is how a kill is credited (VrkDPHandler.WorldThingDied). Ice, stun and turning are a VrkDPStatus item on
// the victim. No loop here can run on: every search is a bounded count or one block iterator.

// ---------------------------------------------------------------- Focus and its shards
class VrkFocus : Ammo
{
	Default
	{
		Inventory.Amount 10;
		Inventory.MaxAmount 100;
		Ammo.BackpackAmount 0;
		Ammo.BackpackMaxAmount 100;
		Inventory.Icon "DPFSA0";
		Inventory.PickupMessage "$DP_GOT_FOCUS";
		Tag "$DP_FOCUS";
		+INVENTORY.IGNORESKILL
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
	}
	States
	{
	Spawn:
		DPFS A -1 Bright;
		Stop;
	}
}

// what the dead drop: a sharp blue crystal, gone after half a minute on the floor
class VrkFocusShard : VrkFocus
{
	int life;
	Default
	{
		Inventory.Amount 8;
		Inventory.PickupSound "dp/shard";
		Inventory.PickupMessage "$DP_GOT_SHARD";
		Scale 0.35;
		+FORCEXYBILLBOARD
		+FLOATBOB
		-INVENTORY.UNDROPPABLE
		-INVENTORY.UNTOSSABLE
		FloatBobStrength 0.4;
	}
	override void Tick()
	{
		Super.Tick();
		if (!bDestroyed && Owner == null && !isFrozen() && ++life > 35 * 60) Destroy();   // b9 (A11): dropped pick-ups go after 60 s
	}
	States
	{
	Spawn:
		DPFS A 8 Bright;
		DPFS A 8;
		Loop;
	}
}

// ---------------------------------------------------------------- the book: what he knows and how well
class VrkSpellBook : Inventory
{
	const N = 7;
	int learned[7];
	int kills[7];
	int rankShown[7];     // the rank last announced on screen
	int rankJake[7];      // the rank Jake has last remarked on (in the Basement)
	int robe;             // 0 the hoodie (bare hand), 1 the junior wizard's cloak and Oak Staff, 2 the Archmage
	int corrections;      // casts of the Correction left in this arena
	int visits;           // Basement visits done
	String b8Next;        // B8: where the Basement door goes, and which visit this is, set by VrkBasement.Visit; a CVar
	int b8Visit;          //     set in the same tic as the level change still reads its old value in the next map
	int lastSpell;        // the spell last held (for Q from a gun)
	bool breathing;
	int regenTics, breatheTics;
	int casts[7];         // casts since the drill began (the drill reads this)
	int hits[7];          // hits with the spell (on anything, the dummies too)

	Default
	{
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		+INVENTORY.UNCLEARABLE
	}

	clearscope bool AnyLearned() const
	{
		for (int i = 0; i < N; i++) if (learned[i]) return true;
		return false;
	}

	override void DoEffect()
	{
		Super.DoEffect();
		let p = PlayerPawn(Owner);
		if (p == null || p.player == null || p.health <= 0 || level.isFrozen()) return;
		if (!AnyLearned()) return;
		let f = p.FindInventory("VrkFocus");
		if (f == null) { p.GiveInventory("VrkFocus", 10); return; }
		// BAL (dev25) 10: was if (++regenTics >= 35) ... (1 a second on every setting); now 3 / 2 / 2 / 1 / 1 a second by skill
		static const int regenEvery[] = { 12, 17, 17, 35, 35 };
		if (++regenTics >= regenEvery[VrkB9Balance.SkillNow()]) { regenTics = 0; if (f.Amount < f.MaxAmount) f.Amount++; }
		// Breathe: hold the key and stand still
		bool still = p.vel.xy.Length() < 1.5 && !(p.player.cmd.buttons & (BT_ATTACK | BT_ALTATTACK));
		if (breathing && still)
		{
			if (++breatheTics >= 3) { breatheTics = 0; if (f.Amount < f.MaxAmount) f.Amount++; }
			if (level.maptime % 5 == 0)
			{
				p.A_SpawnParticle(0x60A8FF, SPF_FULLBRIGHT | SPF_RELATIVE, 30, 4, 0, 30, frandom(-14, 14), frandom(20, 34), 0, 0, 0.6, 0, 0, 0.01, 0.9, -1, -0.05);
			}
		}
		else breatheTics = 0;
	}

	// a kill with spell i: the rank may go up (announced on screen at once, and by Jake at the next visit)
	void AddKill(int i)
	{
		if (i < 0 || i >= N) return;
		int before = VrkSpells.RankFor(kills[i]);
		kills[i]++;
		int after = VrkSpells.RankFor(kills[i]);
		if (after > before && after > rankShown[i])
		{
			rankShown[i] = after;
			let h = VrkDPHandler.Get();
			if (h != null) h.Announce(VrkSpells.Title(i) .. " " .. VrkSpells.Roman(after), 105, true);
			Console.PrintfEx(PRINT_NONOTIFY, "VRKDP rank %s %d (kills %d)", VrkSpells.Id(i), after, kills[i]);
		}
	}
}

// ================================================================= the spells in the hand
// Before the cloak they are cast from the bare hand (SPELL_* sheets); after Jake gives the cloak and the Oak Staff,
// from the staff (STAFF_OAK / STAFF_FROST / STAFF_EMBER / STAFF_STORM). Frames: A idle, B gather, C cast, D recover.
class VrkSpell : Weapon
{
	int held;             // tics the cast has been held (the beam's overcharge, the Blizzard)

	Default
	{
		Weapon.SelectionOrder 5000;
		Weapon.SlotNumber 0;
		Weapon.AmmoType1 "VrkFocus";
		Weapon.AmmoUse1 0;
		Weapon.AmmoGive1 0;
		Weapon.Kickback 60;
		Weapon.BobRangeX 0.5;
		Weapon.BobRangeY 0.4;
		+WEAPON.AMMO_OPTIONAL
		+WEAPON.NO_AUTO_SWITCH
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
	}

	virtual clearscope int SpellIndex() const { return 1; }
	virtual clearscope String BareSprite() const { return "DPHB"; }
	virtual clearscope String StaffSprite() const { return "DPSO"; }

	// the hand or the staff, whichever he has now
	action void A_DPSkin()
	{
		if (player == null) return;
		let psp = player.FindPSprite(PSP_WEAPON);
		if (psp == null) return;
		let b = VrkSpells.Book(self);
		String want = (b != null && b.robe >= 1) ? invoker.StaffSprite() : invoker.BareSprite();
		int s = GetSpriteIndex(want);
		if (s >= 0) psp.sprite = s;
		if (b != null) b.lastSpell = invoker.SpellIndex();
	}

	action void A_DPReady()
	{
		A_DPSkin();
		A_WeaponReady();
	}

	// not enough Focus (or no Correction left): a fizzle and back to ready
	action State A_DPGate()
	{
		A_DPSkin();
		invoker.held = 0;
		int i = invoker.SpellIndex();
		if (!VrkSpells.CanCast(self, i)) { VrkSpells.Fizzle(self, i); return ResolveState("NoFocus"); }
		return null;
	}

	action void A_DPGather()
	{
		A_DPSkin();
		A_StartSound("dp/gather", CHAN_WEAPON, CHANF_DEFAULT, 0.6);
	}

	action void A_DPCast()
	{
		A_DPSkin();
		if (player != null && player.mo != null) player.mo.PlayAttacking2();
		VrkSpells.Cast(self, invoker.SpellIndex());
	}

	States
	{
	Ready:
		TNT1 A 1 A_WeaponReady;
		Loop;
	Deselect:
		TNT1 A 1 A_Lower(12);
		Loop;
	Select:
		TNT1 A 1 A_Raise(12);
		Loop;
	Fire:
		TNT1 A 1;
		Goto Ready;
	Spawn:
		TNT1 A -1;
		Stop;
	}
}

// key 1: the Spark Fist. It is the same fist as the crackling one at the end of the cinema; what the rank adds (arcs,
// the thunderclap) is done for any VrkSparkFist by VrkDPHandler.WorldThingDamaged.
class VrkSpellSpark : VrkSparkFist
{
	Default
	{
		Weapon.SelectionOrder 90;
		Tag "$DP_SPELL_SPARK";
	}
}

class VrkSpellBeam : VrkSpell
{
	Default
	{
		Tag "$DP_SPELL_BEAM";
	}
	override int SpellIndex() const { return 1; }
	override String BareSprite() const { return "DPLH"; }
	override String StaffSprite() const { return "DPLH"; }
	States
	{
	Ready:
		DPLH A 1 A_DPReady;
		Loop;
	Deselect:
		DPLH A 1 A_Lower(12);
		Loop;
	Select:
		DPLH A 1 A_Raise(12);
		Loop;
	Fire:
		DPLH A 0 A_DPGate;
		DPLH B 3 A_DPGather;
	Hold:
		DPLH C 2 A_DPBeamTick;
		DPLH C 0 A_ReFire;
		DPLH D 8 A_DPSkin;
		Goto Ready;
	BeamOut:
		DPLH D 10 A_DPSkin;
		Goto Ready;
	NoFocus:
		DPLH D 10 A_DPSkin;
		Goto Ready;
	}
	action State A_DPBeamTick()
	{
		A_DPSkin();
		invoker.held += 2;
		int r = VrkSpells.Rank(self, "beam");
		if (!VrkSpells.Pay(self, 1)) return ResolveState("BeamOut");
		if (health <= 1)
		{
			let h = VrkDPHandler.Get();
			if (h != null) h.Announce("Too weak to sustain lightning. Find food.", 70, false);
			return ResolveState("BeamOut");
		}
		if (invoker.held / 35 != (invoker.held - 2) / 35) A_SetHealth(max(1, health - (FindInventory("PowerVrkInsulated") != null ? 1 : 3)));
		VrkSpells.BeamTick(self, r, false);
		return null;
	}
}

class VrkSpellIce : VrkSpell
{
	Default
	{
		Tag "$DP_SPELL_ICE";
	}
	override int SpellIndex() const { return 2; }
	override String BareSprite() const { return "DPHI"; }
	override String StaffSprite() const { return "DPSF"; }
	States
	{
	Ready:
		DPHI A 1 A_DPReady;
		Loop;
	Deselect:
		DPHI A 1 A_Lower(12);
		Loop;
	Select:
		DPHI A 1 A_Raise(12);
		Loop;
	Fire:
		DPHI A 0 A_DPGate;
		DPHI B 5 A_DPGather;
		DPHI B 0 A_DPIceChoose;
		DPHI C 4 A_DPCast;
		DPHI D 9 A_DPSkin;
		Goto Ready;
	Blizzard:
		DPHI C 3 A_DPBlizzard;
		DPHI C 0 A_ReFire("Blizzard");
		DPHI D 10 A_DPSkin;
		Goto Ready;
	NoFocus:
		DPHI D 10 A_DPSkin;
		Goto Ready;
	}
	// rank III, still held after the gather: the Blizzard instead of the bolts
	action State A_DPIceChoose()
	{
		if (player != null && (player.cmd.buttons & BT_ATTACK) && VrkSpells.Rank(self, "ice") >= 3) return ResolveState("Blizzard");
		return null;
	}
	action State A_DPBlizzard()
	{
		A_DPSkin();
		if (!VrkSpells.Pay(self, 2)) return ResolveState("NoFocus");
		VrkSpells.Blizzard(self);
		return null;
	}
}

class VrkSpellEmber : VrkSpell
{
	Default
	{
		Tag "$DP_SPELL_EMBER";
	}
	override int SpellIndex() const { return 3; }
	override String BareSprite() const { return "DPHE"; }
	override String StaffSprite() const { return "DPSE"; }
	States
	{
	Ready:
		DPHE A 1 A_DPReady;
		Loop;
	Deselect:
		DPHE A 1 A_Lower(12);
		Loop;
	Select:
		DPHE A 1 A_Raise(12);
		Loop;
	Fire:
		DPHE A 0 A_DPGate;
		DPHE B 6 A_DPGather;
		DPHE C 4 A_DPCast;
		DPHE D 11 A_DPSkin;
		Goto Ready;
	NoFocus:
		DPHE D 10 A_DPSkin;
		Goto Ready;
	}
}

class VrkSpellStorm : VrkSpell
{
	Default
	{
		Tag "$DP_SPELL_STORM";
	}
	override int SpellIndex() const { return 4; }
	override String BareSprite() const { return "DPHS"; }
	override String StaffSprite() const { return "DPSS"; }
	States
	{
	Ready:
		DPHS A 1 A_DPReady;
		Loop;
	Deselect:
		DPHS A 1 A_Lower(12);
		Loop;
	Select:
		DPHS A 1 A_Raise(12);
		Loop;
	Fire:
		DPHS A 0 A_DPGate;
		DPHS B 7 A_DPGather;
		DPHS C 4 A_DPCast;
		DPHS D 14 A_DPSkin;
		Goto Ready;
	NoFocus:
		DPHS D 10 A_DPSkin;
		Goto Ready;
	}
}

class VrkSpellWord : VrkSpell
{
	Default
	{
		Tag "$DP_SPELL_WORD";
	}
	override int SpellIndex() const { return 5; }
	override String BareSprite() const { return "DPHW"; }
	override String StaffSprite() const { return "DPSO"; }
	States
	{
	Ready:
		DPHW A 1 A_DPReady;
		Loop;
	Deselect:
		DPHW A 1 A_Lower(12);
		Loop;
	Select:
		DPHW A 1 A_Raise(12);
		Loop;
	Fire:
		DPHW A 0 A_DPGate;
		DPHW B 3 A_DPGather;
		DPHW C 1 A_DPCast;
	Carry:
		DPHW C 1 A_TKWait;
		Loop;
	Released:
		DPHW D 8 A_DPSkin;
		Goto Ready;
	AltFire:
		DPHW D 6 A_DPSkin;
		Goto Ready;
	NoFocus:
		DPHW D 10 A_DPSkin;
		Goto Ready;
	}
	action State A_TKWait()
	{
		A_DPSkin();
		let g = VrkTKGrip.ForCaster(self);
		if (player == null || !(player.cmd.buttons & BT_ATTACK) || g == null || g.phase != 0) return ResolveState("Released");
		return null;
	}
}

class VrkSpellCorrection : VrkSpell
{
	Default
	{
		Tag "$DP_SPELL_CORRECTION";
	}
	override int SpellIndex() const { return 6; }
	override String BareSprite() const { return "DPSO"; }
	override String StaffSprite() const { return "DPSO"; }
	States
	{
	Ready:
		DPSO A 1 A_DPReady;
		Loop;
	Deselect:
		DPSO A 1 A_Lower(12);
		Loop;
	Select:
		DPSO A 1 A_Raise(12);
		Loop;
	Fire:
		DPSO A 0 A_DPGate;
		DPSO B 14 A_DPGather;
		DPSO C 6 A_DPCast;
		DPSO D 24 A_DPSkin;
		Goto Ready;
	NoFocus:
		DPSO D 12 A_DPSkin;
		Goto Ready;
	}
}

// ================================================================= what the spells do
class VrkSpells play
{
	const N = 7;

	static clearscope String Id(int i)
	{
		static const String a[] = { "spark", "beam", "ice", "ember", "storm", "word", "correction" };
		return a[clamp(i, 0, N - 1)];
	}
	static clearscope int IndexOf(String id)
	{
		String low = id.MakeLower();
		for (int i = 0; i < N; i++) if (Id(i) == low) return i;
		return -1;
	}
	static clearscope String ClassOf(int i)
	{
		static const String a[] = { "VrkSpellSpark", "VrkSpellBeam", "VrkSpellIce", "VrkSpellEmber", "VrkSpellStorm",
			"VrkSpellWord", "VrkSpellCorrection" };
		return a[clamp(i, 0, N - 1)];
	}
	static clearscope String Title(int i) { return StringTable.Localize("$DP_SPELL_" .. Id(i).MakeUpper()); }
	static clearscope String Roman(int r) { return r >= 3 ? "III" : (r == 2 ? "II" : "I"); }
	static clearscope int RankFor(int kills) { return kills >= 75 ? 3 : (kills >= 25 ? 2 : 1); }
	static clearscope int NextAt(int kills) { return kills >= 75 ? -1 : (kills >= 25 ? 75 : 25); }

	static clearscope VrkSpellBook Book(Actor p)
	{
		if (p == null) return null;
		return VrkSpellBook(p.FindInventory("VrkSpellBook"));
	}
	static VrkSpellBook BookMake(Actor p)
	{
		let b = Book(p);
		if (b == null && p != null)
		{
			p.GiveInventory("VrkSpellBook", 1);
			b = Book(p);
		}
		return b;
	}

	// ---- the public calls
	static bool Grant(Actor p, String id, bool select = false)
	{
		int i = IndexOf(id);
		if (i < 0 || p == null) return false;
		let b = BookMake(p);
		if (b == null) return false;
		bool had = b.learned[i] != 0;
		b.learned[i] = 1;
		if (b.rankShown[i] == 0) b.rankShown[i] = RankFor(b.kills[i]);
		if (p.FindInventory("VrkFocus") == null) p.GiveInventory("VrkFocus", 100);
		if (i == 0)
		{
			if (p.FindInventory("VrkSparkFist", true) == null)
			{
				p.GiveInventory("VrkSpellSpark", 1);
				if (p.FindInventory("VrkFist") != null && !(p.player != null && p.player.ReadyWeapon is "VrkFist")) p.TakeInventory("VrkFist", 1);
				let v = Vran(p);
				if (v != null) v.spark = true;
			}
		}
		else
		{
			Class<Inventory> c = (Class<Inventory>)(ClassOf(i));
			if (c != null && p.FindInventory(c) == null) p.GiveInventory(c, 1);
		}
		if (i == 6) b.corrections = max(b.corrections, RankFor(b.kills[6]));
		if (select && p.player != null)
		{
			if (i == 0) p.A_SelectWeapon("VrkSparkFist", SWF_SELECTPRIORITY);
			else p.A_SelectWeapon((Class<Weapon>)(ClassOf(i)));
		}
		if (!had) Console.PrintfEx(PRINT_NONOTIFY, "VRKDP granted %s", Id(i));
		return !had;
	}
	static clearscope bool Has(Actor p, String id) { let b = Book(p); int i = IndexOf(id); return b != null && i >= 0 && b.learned[i] != 0; }
	static clearscope int Rank(Actor p, String id) { let b = Book(p); int i = IndexOf(id); return (b != null && i >= 0) ? RankFor(b.kills[i]) : 1; }
	static clearscope int RankI(Actor p, int i) { let b = Book(p); return (b != null && i >= 0 && i < N) ? RankFor(b.kills[i]) : 1; }
	static clearscope int Kills(Actor p, String id) { let b = Book(p); int i = IndexOf(id); return (b != null && i >= 0) ? b.kills[i] : 0; }

	static void SetRobe(Actor p, int kind)
	{
		let b = BookMake(p);
		if (b == null) return;
		b.robe = max(b.robe, kind);
		// the body: Part 5's robe swap (P5WZ the grey cloak, P5AM the Archmage), the same sprites the levels use
		let r = VrkP5Robe(p.FindInventory("VrkP5Robe"));
		if (r == null) { p.GiveInventory("VrkP5Robe", 1); r = VrkP5Robe(p.FindInventory("VrkP5Robe")); }
		if (r != null) { r.kind = max(r.kind, kind); r.Apply(); }
	}

	// a new arena: the Correction's charges come back (one, two or three by rank)
	static void NewArena(Actor p)
	{
		let b = Book(p);
		if (b == null) return;
		b.corrections = b.learned[6] ? RankFor(b.kills[6]) : 0;
	}

	// ---- Focus
	static clearscope int Focus(Actor p) { let f = p != null ? p.FindInventory("VrkFocus") : null; return f != null ? f.Amount : 0; }
	static bool Pay(Actor p, int n)
	{
		if (n <= 0) return true;
		let f = p.FindInventory("VrkFocus");
		if (f == null || f.Amount < n) return false;
		if (VrkDPHandler.FreeFocus()) return true;           // the drill and the test harness: Focus never runs out
		f.Amount -= n;
		return true;
	}
	// the cost of one cast now (the held spells pay as they go: their first payment is checked here)
	static clearscope int CostOf(Actor p, int i)
	{
		int r = RankI(p, i);
		switch (i)
		{
		case 1: return 1;
		case 2: return r >= 2 ? 12 : 10;
		case 3: return r >= 3 ? 25 : 15;
		case 4: return r >= 3 ? 35 : 20;
		case 5: return 8;
		}
		return 0;
	}
	static clearscope int CorrectionCount(Actor p)
	{
		if (p == null) return 0;
		if (VrkP6Handler.Find() != null) return p.CountInv("VrkCorrectionCharge");
		let book = Book(p);
		return book != null ? book.corrections : 0;
	}
	static bool CanCast(Actor p, int i)
	{
		let b = Book(p);
		if (i == 6) return CorrectionCount(p) > 0 || (VrkP6Handler.Find() == null && VrkDPHandler.FreeFocus());
		return Focus(p) >= CostOf(p, i) || VrkDPHandler.FreeFocus();
	}
	static void Fizzle(Actor p, int i)
	{
		p.A_StartSound("dp/fizzle", CHAN_WEAPON);
		let h = VrkDPHandler.Get();
		if (h != null) h.Announce(StringTable.Localize(i == 6 ? "$DP_NO_CORRECTION" : "$DP_NO_FOCUS"), 50, false);
	}

	static void OnGunfire(Actor p)
	{
		let b = Book(p);
		if (b != null) b.breatheTics = 0;
	}

	static void Shake(Actor at, int strength, int tics)
	{
		VrkAtmosphere.Impact(at,strength,tics);
	}

	// ---- who is fair game: a hostile monster that is alive (and the Basement's dummies)
	static clearscope bool IsFoe(Actor a)
	{
		if (a == null || a.health <= 0 || a.player != null || !a.bShootable) return false;
		if (a is "VrkDummy") return true;
		return a.bIsMonster && !a.bFriendly;
	}
	static clearscope bool IsBoss(Actor a) { return a != null && (a.bBoss || a.SpawnHealth() > 400); }

	static Vector3 EyeOf(Actor p)
	{
		double vh = (p.player != null) ? p.player.viewheight : p.height * 0.8;
		return p.pos + (0, 0, vh - 4);
	}

	// the foe nearest to his aim within cone degrees and range (or null)
	static Actor AimedFoe(Actor p, double range, double cone)
	{
		FTranslatedLineTarget t;
		p.AimLineAttack(p.angle, range, t, 0., ALF_CHECK3D);
		if (t.linetarget != null && IsFoe(t.linetarget)) return t.linetarget;
		Actor best = null;
		double bs = 1e9;
		let it = BlockThingsIterator.Create(p, range);
		while (it.Next())
		{
			Actor a = it.thing;
			if (!IsFoe(a)) continue;
			double d = p.Distance2D(a);
			if (d > range) continue;
			double da = abs(Actor.DeltaAngle(p.angle, p.AngleTo(a)));
			if (da > cone) continue;
			if (!p.CheckSight(a)) continue;
			double s = d + da * 30;
			if (s < bs) { bs = s; best = a; }
		}
		return best;
	}

	// ---- one cast (the spells that are not held)
	static void Cast(Actor p, int i)
	{
		let b = BookMake(p);
		int r = RankI(p, i);
		if (b != null) b.casts[i]++;
		switch (i)
		{
		case 2: CastIce(p, r); break;
		case 3: CastEmber(p, r); break;
		case 4: CastStorm(p, r); break;
		case 5: CastWord(p, r); break;
		case 6: CastCorrection(p, r); break;
		}
		p.A_AlertMonsters();
	}

	// ---- Ice Bolt: I one bolt that freezes; II it splits into three; III (held) the Blizzard
	static void CastIce(Actor p, int r)
	{
		if (!Pay(p, CostOf(p, 2))) return;
		p.A_StartSound("dp/ice", CHAN_WEAPON);
		int n = r >= 2 ? 3 : 1;
		for (int k = 0; k < n; k++)
		{
			double off = n == 1 ? 0 : (k - 1) * 7.0;
			Fire(p, "VrkIceBolt", off, 0);
		}
	}

	static Actor Fire(Actor p, Class<Actor> what, double angOfs, double pitchOfs)
	{
		Vector3 from = EyeOf(p) + (cos(p.angle) * 12, sin(p.angle) * 12, -6);
		let m = Actor.Spawn(what, from);
		if (m == null) return null;
		m.target = p;
		m.angle = p.angle + angOfs;
		double pt = p.pitch + pitchOfs;
		m.Vel3DFromAngle(m.Speed, m.angle, pt);
		if (!m.CheckMissileSpawn(p.radius)) return null;
		return m;
	}

	static void Freeze(Actor a, int tics, Actor by)
	{
		if (!IsFoe(a)) return;
		let pf = VrkP6Foe(a); if (pf != null) { pf.Freeze(tics); return; }      // b7: the finale's people freeze its own way (bosses, the Whip)
		let s = VrkDPStatus.Of(a);
		if (s == null) return;
		if (IsBoss(a)) tics /= 3;
		s.Freeze(tics);
	}

	static void Stun(Actor a, int tics)
	{
		if (!IsFoe(a)) return;
		let s = VrkDPStatus.Of(a);
		if (s != null) s.stun = max(s.stun, IsBoss(a) ? tics / 3 : tics);
	}

	static void Blizzard(Actor p)
	{
		let b = Book(p);
		if (b != null) b.casts[2]++;
		p.A_StartSound("dp/blizzard", CHAN_WEAPON, CHANF_LOOPING | CHANF_NOSTOP, 0.6);
		Vector3 eye = EyeOf(p);
		for (int k = 0; k < 5; k++)
		{
			double a = p.angle + frandom(-22, 22), sp = frandom(10, 18);
			p.A_SpawnParticle(0xDDF2FF, SPF_FULLBRIGHT | SPF_RELATIVE, 20, frandom(3, 6), 0, 16, frandom(-6, 6), p.player != null ? p.player.viewheight - 10 : 40,
				cos(a - p.angle) * sp, sin(a - p.angle) * sp, -p.pitch * 0.15, 0, 0, 0, 0.9, 0.05);
		}
		let it = BlockThingsIterator.Create(p, 420);
		while (it.Next())
		{
			Actor a = it.thing;
			if (!IsFoe(a)) continue;
			double d = p.Distance2D(a);
			if (d > 420 || abs(Actor.DeltaAngle(p.angle, p.AngleTo(a))) > 24 || !p.CheckSight(a)) continue;
			a.DamageMobj(p, p, 2, 'VrkIce', DMG_THRUSTLESS);
			let s = VrkDPStatus.Of(a);
			if (s == null || a.health <= 0) continue;
			if (s.frozen > 0) { s.frozen = max(s.frozen, 70); continue; }
			if (++s.chill >= 4) { s.chill = 0; Freeze(a, 140, p); }
		}
	}

	// ---- Ember: I a fireball with splash; II it leaves burning ground; III Meteor: lobbed, huge splash
	static void CastEmber(Actor p, int r)
	{
		if (!Pay(p, CostOf(p, 3))) return;
		p.A_StartSound("dp/ember", CHAN_WEAPON);
		let m = Fire(p, r >= 3 ? "VrkMeteor" : "VrkFireball", 0, r >= 3 ? -9.0 : 0.0);
		if (m != null)
		{
			let fb = VrkFireball(m);
			if (fb != null) fb.rank = r;
		}
	}

	// ---- Storm: I chain lightning through five; II through ten, and they are stunned; III a thundercloud that
	// follows the crowd
	static void CastStorm(Actor p, int r)
	{
		if (!Pay(p, CostOf(p, 4))) return;
		p.A_StartSound("dp/storm", CHAN_WEAPON);
		if (r >= 3)
		{
			FLineTraceData t;
			p.LineTrace(p.angle, 900, p.pitch, TRF_THRUACTORS, p.player != null ? p.player.viewheight : 40, 0, 0, t);
			Vector3 at = t.HitLocation - (cos(p.angle), sin(p.angle), 0) * 24;
			Sector s = Level.PointInSector(at.xy);
			double fz = s != null ? s.floorplane.ZAtPoint(at.xy) : p.pos.z;
			double cz = s != null ? s.ceilingplane.ZAtPoint(at.xy) : fz + 200;
			at.z = min(fz + 110, cz - 24);
			let c = VrkThunderCloud(Actor.Spawn("VrkThunderCloud", at));
			if (c != null) c.target = p;
			// at most two clouds of his at once: the oldest goes
			int n = 0;
			VrkThunderCloud oldest = null;
			let ti = ThinkerIterator.Create("VrkThunderCloud");
			VrkThunderCloud k;
			while ((k = VrkThunderCloud(ti.Next())) != null)
			{
				n++;
				if (oldest == null || k.life > oldest.life) oldest = k;
			}
			if (n > 2 && oldest != null) oldest.Destroy();
			// and a first strike at once, so the cast is never empty
			Chain(p, EyeOf(p), AimedFoe(p, 1400, 14), 3, 30, 0);
			return;
		}
		Chain(p, EyeOf(p), AimedFoe(p, 1400, 14), r >= 2 ? 10 : 5, 30, r >= 2 ? 35 : 0);
	}

	// one bolt from 'from' to 'first', then on to the nearest not yet struck, up to n in all
	static int Chain(Actor p, Vector3 from, Actor first, int n, int dmg, int stunTics)
	{
		if (first == null)
		{
			// nothing aimed at: a bolt into the air where he points, for the look of it
			FLineTraceData t;
			p.LineTrace(p.angle, 700, p.pitch, TRF_THRUACTORS, p.player != null ? p.player.viewheight : 40, 0, 0, t);
			Bolt(from, t.HitLocation, false);
			return 0;
		}
		Array<Actor> hit;
		Actor cur = first;
		for (int k = 0; k < n && cur != null; k++)
		{
			Vector3 to = cur.pos + (0, 0, cur.height * 0.6);
			Bolt(from, to, false);
			hit.Push(cur);
			cur.DamageMobj(p, p, dmg, 'VrkStorm');
			if (stunTics > 0) Stun(cur, stunTics);
			from = to;
			// the next: the nearest foe within 320 of this one not struck yet
			Actor next = null;
			double bd = 1e9;
			let it = BlockThingsIterator.CreateFromPos(to.x, to.y, to.z, 64, 320, false);
			while (it.Next())
			{
				Actor a = it.thing;
				if (!IsFoe(a) || hit.Find(a) < hit.Size()) continue;
				double d = (a.pos.xy - to.xy).Length();
				if (d > 320 || d >= bd) continue;
				if (cur.health > 0 && !cur.CheckSight(a)) continue;
				bd = d; next = a;
			}
			cur = next;
		}
		return hit.Size();
	}

	// a jagged bolt drawn as short-lived bits (at most 48 a bolt)
	static void Bolt(Vector3 a, Vector3 b, bool small)
	{
		Vector3 d = b - a;
		double len = d.Length();
		if (len < 1) return;
		int n = clamp(int(len / (small ? 14 : 18)), 2, 48);
		for (int i = 0; i <= n; i++)
		{
			double f = double(i) / n;
			Vector3 at = a + d * f;
			double j = (i == 0 || i == n) ? 0 : (small ? 3 : 7);
			let bit = Actor.Spawn("VrkBoltBit", at + (frandom(-j, j), frandom(-j, j), frandom(-j, j)));
			if (bit != null) { bit.frame = random(0, 3); if (small) bit.A_SetScale(0.18); }
		}
	}

	// The saved spell ID remains word. Its replacement deals damage only on body impact.
	static void CastWord(Actor p, int r) { VrkTKGrip.Begin(p); }

	// ---- The Correction: everything he can see in front of him is unmade (once, twice or three times an arena)
	static void CastCorrection(Actor p, int r)
	{
		let b = Book(p);
		// b7: in Parliament (the finale, dev13) the level decides: its charges first, its stage three's wards, and its
		// own unmaking (VrkP6Foe.UnmakeInSight: never a boss; the dark wizard falls only to the wards)
		let p6 = VrkP6Handler.Find();
		if (p6 != null)
		{
			if (!p6.CorrectionAllowed(p)) { p.A_StartSound("misc/keytry", CHAN_WEAPON, CHANF_DEFAULT, 0.4); return; }
			if (p.CountInv("VrkCorrectionCharge") > 0) p.TakeInventory("VrkCorrectionCharge", 1);
			else if (b != null && !VrkDPHandler.FreeFocus()) b.corrections = max(0, b.corrections - 1);
			p.A_StartSound("dp/correction", CHAN_WEAPON);
			let dh = VrkDPHandler.Get();
			if (dh != null) dh.correctTics = 45;
			Shake(p, 4, 30);
			p6.CorrectionCast(p);
			return;
		}
		if (b != null && !VrkDPHandler.FreeFocus()) b.corrections = max(0, b.corrections - 1);
		p.A_StartSound("dp/correction", CHAN_WEAPON);
		let h = VrkDPHandler.Get();
		if (h != null) h.correctTics = 45;
		Shake(p, 4, 30);
		int n = 0;
		let it = BlockThingsIterator.Create(p, 2400);
		while (it.Next() && n < 200)
		{
			Actor a = it.thing;
			if (!IsFoe(a)) continue;
			if (p.Distance2D(a) > 2400 || abs(Actor.DeltaAngle(p.angle, p.AngleTo(a))) > 70 || !p.CheckSight(a)) continue;
			Actor.Spawn("VrkCorrectFx", a.pos + (0, 0, a.height * 0.5));
			if (a is "VrkDummy") { a.DamageMobj(p, p, 500, 'VrkCorrection'); n++; continue; }
			int dmg = IsBoss(a) ? 400 : a.health + 1000;
			a.DamageMobj(p, p, dmg, 'VrkCorrection', DMG_FORCED | DMG_THRUSTLESS);
			if (a.health <= 0) a.bInvisible = true;          // unmade: no body left
			n++;
		}
		Console.PrintfEx(PRINT_NONOTIFY, "VRKDP correction unmade %d (charges left %d)", n, b != null ? b.corrections : 0);
	}

	// ---- the Mind Beam: a held pale blue beam from the forehead. I the first in the line takes it and is stunned;
	// II it goes through the whole line; III held too long it goes pink (harder), then bursts (BeamBurst)
	static void BeamTick(Actor p, int r, bool pink)
	{
		let b = Book(p);
		if (b != null) b.casts[1]++;
		Vector3 eye = EyeOf(p) + (0, 0, -8);
		Vector3 dir = (cos(p.angle) * cos(p.pitch), sin(p.angle) * cos(p.pitch), -sin(p.pitch));
		let t = new("VrkDPBeamTracer");
		t.me = p;
		t.pierce = r >= 2;
		int reach = 2560; // Force Lightning reaches beyond the old beam.
		t.Trace(eye, level.PointInSector(eye.xy), dir, reach, 0);
		Vector3 end = t.Results.HitPos;
		if (t.Results.HitType == TRACE_HitNone) end = eye + dir * reach;      // DIARY (dev20)
		LightningBits(eye + dir * 20, end);
		for (int k = 0; k < t.hits.Size() && k < 24; k++)
		{
			Actor a = t.hits[k];
			if (a == null || a.health <= 0) continue;
			a.DamageMobj(p, p, r >= 3 ? 4 : 3, 'VrkBeam', DMG_THRUSTLESS);
			Stun(a, 8);
		}
		if (level.maptime % 8 == 0) p.A_StartSound(pink ? "dp/beam_pink" : "dp/beam", CHAN_WEAPON, CHANF_DEFAULT, 0.5);
	}

	static void LightningBits(Vector3 a, Vector3 b)
	{
		Vector3 d = b - a;
		int n = clamp(int(d.Length() / 22), 2, 90);
		for (int strand = 0; strand < 2; strand++)
		{
			for (int i = 0; i <= n; i++)
			{
				Vector3 at = a + d * (double(i) / n);
				if (i > 0 && i < n) at += (frandom(-7, 7), frandom(-7, 7), frandom(-7, 7));
				let bit = Actor.Spawn("VrkBoltBit", at);
				if (bit != null) { bit.frame = i % 4; bit.A_SetScale(0.25); }
			}
		}
	}

	static void BeamBits(Vector3 a, Vector3 b, bool pink)
	{
		Vector3 d = b - a;
		double len = d.Length();
		if (len < 1) return;
		int n = clamp(int(len / 26), 2, 60);
		for (int i = 0; i <= n; i++)
		{
			let bit = Actor.Spawn(pink ? "VrkBeamBitPink" : "VrkBeamBit", a + d * (double(i) / n));
			if (bit != null) bit.frame = (i % 3 == 0) ? 1 : 2;
		}
	}

	// overcharge at rank III: a pink burst along the beam, and a nosebleed that costs him health (never the last of it)
	static void BeamBurst(Actor p)
	{
		p.A_StartSound("dp/beam_burst", CHAN_WEAPON);
		Shake(p, 3, 20);
		Vector3 eye = EyeOf(p);
		let it = BlockThingsIterator.Create(p, 900);
		int n = 0;
		while (it.Next())
		{
			Actor a = it.thing;
			if (!IsFoe(a)) continue;
			if (p.Distance2D(a) > 900 || abs(Actor.DeltaAngle(p.angle, p.AngleTo(a))) > 20 || !p.CheckSight(a)) continue;
			a.DamageMobj(p, p, 80, 'VrkBeam');
			if (a.health > 0 && !(a is "VrkDummy")) a.Thrust(10, p.AngleTo(a));
			let fx = Actor.Spawn("VrkBeamBitPink", a.pos + (0, 0, a.height * 0.6));
			if (fx != null) { fx.frame = 0; fx.A_SetScale(1.4); }
			n++;
		}
		p.A_SetHealth(max(1, p.health - 12));
		for (int k = 0; k < 6; k++) Actor.Spawn("VrkBlood", eye + (cos(p.angle) * 10, sin(p.angle) * 10, -14));
		let h = VrkDPHandler.Get();
		if (h != null) h.Announce(StringTable.Localize("$DP_NOSEBLEED"), 60, false);
		Console.PrintfEx(PRINT_NONOTIFY, "VRKDP beam overcharge burst hit %d", n);
	}

	// ---- the Spark Fist's rank: called when a spark punch lands (VrkDPHandler.WorldThingDamaged)
	static void SparkLanded(Actor p, Actor victim)
	{
		int r = RankI(p, 0);
		int arcs = r >= 2 ? 3 : 1;
		VrkB22Spark.Zap(p, victim);                                  // dev22 (A4): the spark goes into the one hit as well
		Vector3 at = victim.pos + (0, 0, victim.height * 0.6);
		Array<Actor> got;
		got.Push(victim);
		for (int k = 0; k < arcs; k++)
		{
			Actor best = null;
			double bd = 1e9;
			let it = BlockThingsIterator.CreateFromPos(at.x, at.y, at.z, 64, 320, false);     // dev22: 320 (was 220)
			while (it.Next())
			{
				Actor a = it.thing;
				if (!IsFoe(a) || got.Find(a) < got.Size()) continue;
				double d = (a.pos.xy - at.xy).Length();
				if (d > 320 || d >= bd) continue;
				bd = d; best = a;
			}
			if (best == null) break;
			got.Push(best);
			Bolt(at, best.pos + (0, 0, best.height * 0.6), true);
			best.DamageMobj(p, p, random(8, 12), 'VrkSpark', DMG_THRUSTLESS);
			Stun(best, 10);
		}
		VrkB22Spark.Arced(victim, got.Size() - 1);                    // dev22: the test line
		if (r >= 3)
		{
			// the thunderclap: everyone close round the one hit is knocked back and jolted
			Actor.Spawn("VrkClapRing", at);
			p.A_StartSound("dp/clap", CHAN_7);
			let it2 = BlockThingsIterator.CreateFromPos(at.x, at.y, at.z, 64, 170, false);
			while (it2.Next())
			{
				Actor a = it2.thing;
				if (!IsFoe(a) || a == victim) continue;
				if ((a.pos.xy - at.xy).Length() > 170) continue;
				a.DamageMobj(p, p, 15, 'VrkSpark', DMG_THRUSTLESS);
				if (a.health > 0 && !(a is "VrkDummy")) a.Thrust(9, atan2(a.pos.y - at.y, a.pos.x - at.x));
				Stun(a, 14);
			}
		}
	}
}

// the beam's line: stops at a wall; at rank I at the first one it meets, at rank II and III it goes through them all
class VrkDPBeamTracer : LineTracer
{
	Actor me;
	bool pierce;
	Array<Actor> hits;
	override ETraceStatus TraceCallback()
	{
		if (Results.HitType == TRACE_HitActor)
		{
			let a = Results.HitActor;
			if (a == me || a.player != null) return TRACE_Skip;
			if (VrkSpells.IsFoe(a))
			{
				if (hits.Size() < 32) hits.Push(a);
				return pierce ? TRACE_Skip : TRACE_Stop;
			}
			if (a.bSolid && a.bShootable && !a.bIsMonster) return TRACE_Stop;   // a breakable thing
			return TRACE_Skip;
		}
		if (Results.HitType == TRACE_HitWall && Results.Tier == TIER_Middle && Results.HitLine != null
			&& !(Results.HitLine.flags & (Line.ML_BLOCKING | Line.ML_BLOCKEVERYTHING)) && Results.HitLine.sidedef[1] != null)
			return TRACE_Skip;                                           // see-through middle textures (fences, glass)
		return TRACE_Stop;
	}
}

// ================================================================= what the spells leave on people
// Frozen (Ice: held still, blue; a punch or a shot shatters him), stunned (Beam, Storm II, the Word, the Spark:
// held still), turned (The Word II and III: fights his own side). Given to the victim as an inventory item, so every
// kind of enemy in every level takes it without any change to its own code.
class VrkDPStatus : Inventory
{
	int frozen;
	int stun;
	int turned;            // tics left; -1 for ever
	int chill;
	int retarget;
	TranslationID oldTrans;
	bool tinted;
	bool wasFriendly;
	Actor lastSrc;        // who hit him last and with what (VrkDPHandler credits the kill from it)
	Name lastType;

	Default
	{
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		+INVENTORY.UNCLEARABLE
	}

	static VrkDPStatus Of(Actor a)
	{
		if (a == null) return null;
		let s = VrkDPStatus(a.FindInventory("VrkDPStatus"));
		if (s == null)
		{
			a.GiveInventory("VrkDPStatus", 1);
			s = VrkDPStatus(a.FindInventory("VrkDPStatus"));
		}
		return s;
	}

	void Freeze(int tics)
	{
		if (Owner == null || Owner.health <= 0) return;
		frozen = max(frozen, tics);
		if (!tinted)
		{
			tinted = true;
			oldTrans = Owner.Translation;
			Owner.A_SetTranslation("DPIce");
		}
		Owner.A_StartSound("dp/freeze", CHAN_BODY, CHANF_DEFAULT, 0.6);
	}

	void Thaw()
	{
		frozen = 0;
		chill = 0;
		if (tinted && Owner != null) { Owner.Translation = oldTrans; tinted = false; }
	}

	void Turn(int tics)
	{
		if (Owner == null || Owner.health <= 0) return;
		if (turned == 0) wasFriendly = Owner.bFriendly;
		turned = (tics < 0 || turned < 0) ? -1 : max(turned, tics);
		Owner.bFriendly = true;
		Owner.target = NearestFoe();
		retarget = 35;
	}

	void Unturn()
	{
		turned = 0;
		if (Owner == null) return;
		Owner.bFriendly = wasFriendly;
		Owner.target = players[0].mo;
	}

	Actor NearestFoe()
	{
		if (Owner == null) return null;
		Actor best = null;
		double bd = 1e9;
		let it = BlockThingsIterator.Create(Owner, 700);
		while (it.Next())
		{
			Actor a = it.thing;
			if (a == Owner || !VrkSpells.IsFoe(a) || a is "VrkDummy") continue;
			double d = Owner.Distance2D(a);
			if (d < bd && d < 700) { bd = d; best = a; }
		}
		return best;
	}

	clearscope bool IsTurned() const { return turned != 0; }

	override void DoEffect()
	{
		Super.DoEffect();
		let o = Owner;
		if (o == null) return;
		if (o.health <= 0)
		{
			if (frozen > 0 || tinted) Thaw();
			stun = 0;
			return;
		}
		bool hold = false;
		if (frozen > 0)
		{
			frozen--;
			hold = true;
			if (frozen == 0) Thaw();
			else if (level.maptime % 9 == 0) o.A_SpawnParticle(0xCCEEFF, SPF_FULLBRIGHT, 18, 3, 0, frandom(-o.radius, o.radius), frandom(-o.radius, o.radius), frandom(0, o.height), 0, 0, -0.3);
		}
		if (stun > 0) { stun--; hold = true; }
		if (hold)
		{
			o.vel.xy = (0, 0);
			if (o.tics >= 0 && o.tics < 2) o.tics = 2;
		}
		if (turned != 0)
		{
			if (turned > 0 && --turned == 0) { Unturn(); return; }
			if (--retarget <= 0)
			{
				retarget = 35;
				if (o.target == null || o.target.health <= 0 || !VrkSpells.IsFoe(o.target)) o.target = NearestFoe();
			}
			if (level.maptime % 12 == 0) o.A_SpawnParticle(0xF0D060, SPF_FULLBRIGHT, 14, 4, 0, 0, 0, o.height + 6, 0, 0, 0.5);
		}
	}
}

// ================================================================= the spells' actors
class VrkIceBolt : Actor
{
	Default
	{
		Radius 6;
		Height 8;
		Speed 40;
		Projectile;
		DamageFunction (6);
		DamageType "VrkIce";
		RenderStyle "Add";
		Scale 0.45;
		+FORCEXYBILLBOARD
		+BRIGHT
		DeathSound "dp/ice_hit";
	}
	override int DoSpecialDamage(Actor victim, int damage, Name damagetype)
	{
		VrkSpells.Freeze(victim, 140, target);
		return damage;
	}
	States
	{
	Spawn:
		DPIB ABCD 2 Bright;
		Loop;
	Death:
		DPIS A 3 Bright;
		DPIS B 3 Bright;
		DPIS C 4;
		DPIS D 5;
		Stop;
	}
}

// the ice breaking off a frozen man
class VrkShatterFx : Actor
{
	Default
	{
		+NOINTERACTION
		+FORCEXYBILLBOARD
		Scale 0.8;
	}
	States
	{
	Spawn:
		DPIS A 3 Bright;
		DPIS B 4 Bright;
		DPIS C 4;
		DPIS D 6;
		Stop;
	}
}

class VrkFireball : Actor
{
	int rank;
	Default
	{
		Radius 8;
		Height 10;
		Speed 26;
		Projectile;
		DamageFunction (10);
		DamageType "VrkEmber";
		Scale 0.5;
		+FORCEXYBILLBOARD
		+BRIGHT
		DeathSound "dp/ember_boom";
	}
	virtual void Burst()
	{
		A_Explode(64, 128, 0, true, 32, 0, 0, "BulletPuff", 'VrkEmber');
		if (rank >= 2) Patch(0, 0);
	}
	void Patch(double dx, double dy)
	{
		Vector2 at = pos.xy + (dx, dy);
		Sector s = Level.PointInSector(at);
		if (s == null) return;
		let bp = Actor.Spawn("VrkBurnPatch", (at.x, at.y, s.floorplane.ZAtPoint(at)));
		if (bp != null) bp.target = target;
	}
	States
	{
	Spawn:
		DPFB AB 3 Bright;
		Loop;
	Death:
		DPFB C 3 Bright Burst;
		DPEX A 3 Bright;
		DPEX B 4 Bright;
		DPEX C 4;
		DPEX D 5;
		Stop;
	}
}

class VrkMeteor : VrkFireball
{
	Default
	{
		Speed 24;
		Gravity 0.35;
		-NOGRAVITY
		Scale 0.9;
		DamageFunction (30);
		DeathSound "dp/meteor";
	}
	override void Burst()
	{
		A_Explode(150, 230, 0, true, 64, 0, 0, "BulletPuff", 'VrkEmber');
		VrkSpells.Shake(self, 4, 24);
		Patch(0, 0);
		Patch(70, 30);
		Patch(-50, 60);
		Patch(20, -70);
	}
}

// burning ground: six seconds of flame that hurts any enemy standing in it (never Vran)
class VrkBurnPatch : Actor
{
	int life;
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+FORCEXYBILLBOARD
		+BRIGHT
		RenderStyle "Add";
		Alpha 0.9;
		Scale 0.6;
		Radius 48;
		Height 16;
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen()) return;
		life++;
		if (life % 8 == 0)
		{
			let it = BlockThingsIterator.Create(self, 60);
			while (it.Next())
			{
				Actor a = it.thing;
				if (!VrkSpells.IsFoe(a) || Distance2D(a) > 60 || abs(a.pos.z - pos.z) > 40) continue;
				a.DamageMobj(self, target, 4, 'VrkEmber', DMG_THRUSTLESS);
			}
		}
		if (life > 35 * 6) A_FadeOut(0.06);
	}
	States
	{
	Spawn:
		DPBN ABCD 4;
		Loop;
	}
}

// the standing thundercloud: drifts after the crowd and strikes the nearest of them every 20 tics, for 10 seconds
class VrkThunderCloud : Actor
{
	int life;
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+FORCEXYBILLBOARD
		+NOCLIP
		RenderStyle "Translucent";
		Alpha 0.9;
		Scale 0.9;
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen()) return;
		life++;
		if (life > 35 * 10) { A_FadeOut(0.08); return; }
		// follow the crowd: toward the middle of the foes near it
		Vector2 sum = (0, 0);
		int n = 0;
		Actor nearest = null;
		double nd = 1e9;
		let it = BlockThingsIterator.Create(self, 640);
		while (it.Next() && n < 40)
		{
			Actor a = it.thing;
			if (!VrkSpells.IsFoe(a)) continue;
			double d = Distance2D(a);
			if (d > 640) continue;
			sum += a.pos.xy;
			n++;
			if (d < nd && d < 240) { nd = d; nearest = a; }
		}
		if (n > 0)
		{
			Vector2 to = sum / n - pos.xy;
			double l = to.Length();
			if (l > 8)
			{
				Vector2 step = to / l * 3.0;
				Vector2 np = pos.xy + step;
				Sector s = Level.PointInSector(np);
				if (s != null)
				{
					double fz = s.floorplane.ZAtPoint(np), cz = s.ceilingplane.ZAtPoint(np);
					if (cz - fz > 64) SetOrigin((np.x, np.y, min(fz + 110, cz - 24)), true);
				}
			}
		}
		if (life % 20 == 0 && nearest != null && CheckSight(nearest) && target != null)
		{
			A_StartSound("dp/thunder", CHAN_WEAPON, CHANF_DEFAULT, 0.7);
			VrkSpells.Chain(target, pos - (0, 0, 8), nearest, 3, 35, 20);
		}
	}
	States
	{
	Spawn:
		DPCD ABCD 5 Bright;
		Loop;
	}
}

class VrkBoltBit : Actor
{
	Default
	{
		+NOINTERACTION
		+FORCEXYBILLBOARD
		+BRIGHT
		RenderStyle "Add";
		Scale 0.3;
	}
	States
	{
	Spawn:
		DPLT "#" 5;
		Stop;
	}
}

class VrkBeamBit : Actor
{
	Default
	{
		+NOINTERACTION
		+FORCEXYBILLBOARD
		+BRIGHT
		RenderStyle "Add";
		Alpha 0.85;
		Scale 0.3;
	}
	States
	{
	Spawn:
		DPBM "#" 3;
		Stop;
	}
}

class VrkBeamBitPink : VrkBeamBit
{
	States
	{
	Spawn:
		DPBK "#" 3;
		Stop;
	}
}

class VrkWordRing : Actor
{
	Default
	{
		+NOINTERACTION
		+FORCEXYBILLBOARD
		+BRIGHT
		RenderStyle "Add";
		Scale 0.8;
	}
	States
	{
	Spawn:
		DPWR A 3 A_SetScale(1.0);
		DPWR B 3 A_SetScale(1.6);
		DPWR C 4 A_SetScale(2.3);
		DPWR D 5 A_SetScale(3.0);
		Stop;
	}
}

class VrkClapRing : VrkWordRing
{
	States
	{
	Spawn:
		DPWR A 2 A_SetScale(0.5);
		DPWR B 3 A_SetScale(0.9);
		DPWR D 4 A_SetScale(1.3);
		Stop;
	}
}

class VrkCorrectFx : Actor
{
	Default
	{
		+NOINTERACTION
		+FORCEXYBILLBOARD
		+BRIGHT
		RenderStyle "Add";
		Scale 0.7;
	}
	States
	{
	Spawn:
		DPCR A 4;
		DPCR B 4;
		DPCR C 5;
		DPCR D 6;
		Stop;
	}
}

// Every sprite name the spells swap in by GetSpriteIndex (a name no state uses returns -1, and a sprite of -1 on the
// player aborted the web build: LIVE_BUILDER_NOTES, the second abort cause).
class VrkDPSpriteNames : Actor
{
	States
	{
	Spawn:
		DPHB A -1;
		DPHI A -1;
		DPHE A -1;
		DPHS A -1;
		DPHW A -1;
		DPSO A -1;
		DPSF A -1;
		DPSE A -1;
		DPSS A -1;
		Stop;
	}
}
