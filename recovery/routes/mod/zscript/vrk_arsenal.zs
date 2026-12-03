// The Doom pass (dev12, 2 December 2026; DESIGN_COMBAT.md section 2): the shared arsenal. Every gun and blade, its
// ammunition and pick-up, and the enemy side (VrkArsenal.EnemyFire) so armed enemies fire the very same shots.
//
//  key  weapon                 class        ammo (comes with / carries)   damage                       rate
//  3    carving knife          VrkKnife     none                           30-36 a stab                 12 tics
//  3    cleaver                VrkCleaver   none                           60-72 a chop                 27 tics
//  3    chainsaw               VrkChainsaw  VrkFuel (60 / 100), 1 per 12   12-18 every 4 tics held      held
//  4    nail gun               VrkNailGun   VrkNails (30 / 120)            14-18 a nail (fast shot)     10 tics
//  5    pistol                 VrkPistol    VrkBullets (15 / 200)          15-20, first shot exact      11 tics
//  6    shotgun                VrkShotgun   VrkShells (8 / 40)             7 pellets of 12-16           41 tics
//  7    hunting rifle          VrkRifle     VrkBullets, 1 a shot           85-110, dead straight        40 tics
//  8    submachine gun         VrkSMG       VrkBullets                     9-13, spray                  4 tics
//  9    fireworks mortar       VrkMortar    VrkFireworks (4 / 20)          up to 160 in 200, lobbed;    45 tics
//                                                                          it hurts Vran too
// The knife, cleaver, nail gun and shotgun numbers are The Gathering's (dev11), so its balance holds after the merge.
// Sounds are named slots (dp/...) aliased in sndinfo.dp to stock sounds until our own are made.
// Never a state that waits on a held button inside one tic: every A_ReFire follows a state that lasts.

// ---------------------------------------------------------------- ammunition
class VrkNails : Ammo
{
	// Native enemy DropItem only: called after native amount and toss handling.
	override bool SpecialDropAction(Actor dropper)
	{
		return !VrkEnemySupply.Keep() || Super.SpecialDropAction(dropper);
	}

	Default
	{
		Inventory.Amount 30;
		Inventory.MaxAmount 120;
		Ammo.BackpackAmount 30;
		Ammo.BackpackMaxAmount 240;
		Inventory.Icon "DPAMA0";
		Inventory.PickupMessage "$DP_GOT_NAILS";
		Tag "$DP_AMMO_NAILS";
		Scale 0.5;
		+FORCEXYBILLBOARD
	}
	States
	{
	Spawn:
		DPAM A -1;
		Stop;
	}
}

class VrkBullets : Ammo
{
	// Native enemy DropItem only: called after native amount and toss handling.
	override bool SpecialDropAction(Actor dropper)
	{
		return !VrkEnemySupply.Keep() || Super.SpecialDropAction(dropper);
	}

	Default
	{
		Inventory.Amount 15;
		Inventory.MaxAmount 200;
		Ammo.BackpackAmount 30;
		Ammo.BackpackMaxAmount 400;
		Inventory.Icon "DPAMB0";
		Inventory.PickupMessage "$DP_GOT_BULLETS";
		Tag "$DP_AMMO_BULLETS";
		Scale 0.5;
		+FORCEXYBILLBOARD
	}
	States
	{
	Spawn:
		DPAM B -1;
		Stop;
	}
}

class VrkShells : Ammo
{
	// Native enemy DropItem only: called after native amount and toss handling.
	override bool SpecialDropAction(Actor dropper)
	{
		return !VrkEnemySupply.Keep() || Super.SpecialDropAction(dropper);
	}

	Default
	{
		Inventory.Amount 8;
		Inventory.MaxAmount 40;
		Ammo.BackpackAmount 8;
		Ammo.BackpackMaxAmount 80;
		Inventory.Icon "DPAMC0";
		Inventory.PickupMessage "$DP_GOT_SHELLS";
		Tag "$DP_AMMO_SHELLS";
		Scale 0.5;
		+FORCEXYBILLBOARD
	}
	States
	{
	Spawn:
		DPAM C -1;
		Stop;
	}
}

class VrkFireworks : Ammo
{
	// Native enemy DropItem only: called after native amount and toss handling.
	override bool SpecialDropAction(Actor dropper)
	{
		return !VrkEnemySupply.Keep() || Super.SpecialDropAction(dropper);
	}

	Default
	{
		Inventory.Amount 4;
		Inventory.MaxAmount 20;
		Ammo.BackpackAmount 2;
		Ammo.BackpackMaxAmount 40;
		Inventory.Icon "DPAMD0";
		Inventory.PickupMessage "$DP_GOT_FIREWORKS";
		Tag "$DP_AMMO_FIREWORKS";
		Scale 0.5;
		+FORCEXYBILLBOARD
	}
	States
	{
	Spawn:
		DPAM D -1;
		Stop;
	}
}

// chainsaw fuel: a red can
class VrkFuel : Ammo
{
	// Native enemy DropItem only: called after native amount and toss handling.
	override bool SpecialDropAction(Actor dropper)
	{
		return !VrkEnemySupply.Keep() || Super.SpecialDropAction(dropper);
	}

	Default
	{
		Inventory.Amount 50;
		Inventory.MaxAmount 100;
		Ammo.BackpackAmount 25;
		Ammo.BackpackMaxAmount 200;
		Inventory.Icon "DPAME0";
		Inventory.PickupMessage "$DP_GOT_FUEL";
		Tag "$DP_AMMO_FUEL";
		Scale 0.5;
		+FORCEXYBILLBOARD
	}
	States
	{
	Spawn:
		DPAM E -1;
		Stop;
	}
}

// ---------------------------------------------------------------- the shared weapon base
class VrkArsenalWeapon : Weapon
{
	bool enemySupplyOrigin;
	override bool SpecialDropAction(Actor dropper)
	{
		// Keep the gun. Only later duplicate-to-ammo conversion uses this provenance.
		enemySupplyOrigin = true;
		return Super.SpecialDropAction(dropper);
	}

	Default
	{
		Weapon.Kickback 100;
		Weapon.BobRangeX 0.6;
		Weapon.BobRangeY 0.5;
		Weapon.BobSpeed 1.4;
		Inventory.PickupSound "misc/w_pkup";
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		+FORCEXYBILLBOARD
		Scale 0.5;
	}

	// HUD (dev19): a gun or blade he has just left behind on the floor is not picked up again until he walks away
	override bool TryPickup(in out Actor toucher)
	{
		if (VrkHudHandler.Refuse(self, toucher)) return false;
		return Super.TryPickup(toucher);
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

	// dev27 (Chris, 2 Dec: "make them fold over the screen when you get hit"): the flinch. When Vran is hurt, the gun or
	// blade in his hand drops and twists down for a third of a second (FLINCH_DOWN tics down, the rest of FLINCH_TICS
	// back up) and comes back by itself; more hits while it is down keep it down. It is a counter that only ever
	// counts down, run once a tic by the engine (DoEffect), never a loop. It moves only the weapon layer's rotation,
	// pivot and corner offsets, so the kick (A_DPKick / A_DPSettle / A_DPSaw use the x/y offset), the raise and lower
	// and the cutscene hide (Vran.Tick sets psp.y = 240) are untouched.
	const FLINCH_DOWN = 3;
	const FLINCH_TICS = 10;
	const FLINCH_TURN = 13.0;          // degrees at the deepest (the top tips over to the left)
	const FLINCH_DROP = 14.0;          // 320x200 units down at the deepest
	const FLINCH_SIDE = 4.0;           // ... and to the right
	int flinchT, flinchHp;
	uint flinchDc;
	bool flinchOn;

	override void DoEffect()
	{
		Super.DoEffect();
		if (Owner == null || Owner.player == null) return;
		let pl = Owner.player;
		bool hurt = (flinchHp > 0 && Owner.health < flinchHp) || pl.damagecount > flinchDc;
		flinchHp = Owner.health;
		flinchDc = pl.damagecount;
		let psp = pl.FindPSprite(PSP_WEAPON);
		if (psp == null) { flinchT = 0; flinchOn = false; return; }
		if (pl.ReadyWeapon != self || Owner.health <= 0)
		{
			if (flinchOn) { FlinchPose(psp, 0); flinchOn = false; }    // the layer now holds the next weapon: leave it straight
			flinchT = 0;
			return;
		}
		if (hurt)
		{
			if (flinchT <= 0) flinchT = FLINCH_TICS;
			else if (FLINCH_TICS - flinchT >= FLINCH_DOWN) flinchT = FLINCH_TICS - FLINCH_DOWN;   // still down: hold it there
		}
		if (flinchT > 0)
		{
			int e = FLINCH_TICS - flinchT;
			double d = e < FLINCH_DOWN ? (e + 1.0) / FLINCH_DOWN : flinchT / double(FLINCH_TICS - FLINCH_DOWN);
			FlinchPose(psp, sin(90.0 * d));
			flinchOn = true;
			flinchT--;
		}
		else if (flinchOn) { FlinchPose(psp, 0); flinchOn = false; }
	}

	// d 0 (straight) .. 1 (the deepest): turned about the bottom right of the picture, dropped and pushed right
	static void FlinchPose(PSprite psp, double d)
	{
		psp.bPivotPercent = true;
		psp.pivot = (0.7, 1.0);
		psp.rotation = FLINCH_TURN * d;
		Vector2 o = (FLINCH_SIDE * d, FLINCH_DROP * d);
		psp.Coord0 = o; psp.Coord1 = o; psp.Coord2 = o; psp.Coord3 = o;
	}

	// honest recoil: the view kicks up (and a little sideways), the hands jolt down; both settle by themselves
	action void A_DPKick(double up, double side = 0)
	{
		if (player == null) return;
		A_SetPitch(pitch - up, SPF_INTERPOLATE);
		if (side != 0) A_SetAngle(angle + frandom(-side, side), SPF_INTERPOLATE);
		A_WeaponOffset(frandom(-2, 2), 32 + up * 3, WOF_INTERPOLATE);
	}

	// the ammunition one shot uses (the guns that fire through LineAttack take it here)
	action void A_DPUse()
	{
		invoker.DepleteAmmo(invoker.bAltFire, true);
	}

	action void A_DPSettle()
	{
		A_WeaponOffset(0, 32, WOF_INTERPOLATE);
	}

	// one hitscan shot from the eye: lo..hi, spread in degrees (0 = dead straight)
	action void A_DPShoot(int lo, int hi, double spreadXY, double spreadZ, int pellets = 1, Sound snd = "dp/pistol")
	{
		if (player != null && player.mo != null) player.mo.PlayAttacking2();
		A_StartSound(snd, CHAN_WEAPON);
		for (int i = 0; i < pellets; i++)
		{
			double a = angle + (spreadXY > 0 ? frandom(-spreadXY, spreadXY) : 0);
			double p = BulletSlope();
			p += spreadZ > 0 ? frandom(-spreadZ, spreadZ) : 0;
			LineAttack(a, 4096, p, random(lo, hi), 'Hitscan', "VrkBulletPuff");
		}
		A_AlertMonsters();
		VrkSpells.OnGunfire(self);
	}

	// one cut or stab: lo..hi within reach
	action void A_DPCut(int lo, int hi, double reach, Sound snd = "dp/knife")
	{
		if (player != null && player.mo != null) player.mo.PlayAttacking();
		FTranslatedLineTarget t;
		double ang = angle + Random2[VrkDPCut]() * (3.0 / 256);
		double pt = AimLineAttack(ang, reach, null, 0., ALF_CHECK3D);
		LineAttack(ang, reach, pt, random(lo, hi), 'Melee', "VrkBulletPuff", LAF_ISMELEEATTACK, t);
		if (t.linetarget == null)
			LineAttack(ang, reach, max(pt, 20.0), random(lo, hi), 'Melee', "VrkBulletPuff", LAF_ISMELEEATTACK, t);
		A_StartSound(t.linetarget != null ? Sound("dp/cut_hit") : snd, CHAN_WEAPON);
		if (t.linetarget != null)
		{
			angle = t.angleFromSource;
			let c = VrkCrowd(t.linetarget);
			if (c != null && c.health > 0) c.Stagger(10);
		}
	}
}

// ---------------------------------------------------------------- 3: the blades and the chainsaw
class VrkKnife : VrkArsenalWeapon
{
	Default
	{
		Weapon.SelectionOrder 900;
		Weapon.SlotNumber 3;
		Weapon.Kickback 40;
		+WEAPON.MELEEWEAPON
		+WEAPON.NOALERT
		Tag "$DP_TAG_KNIFE";
		Inventory.PickupMessage "$DP_GOT_KNIFE";
	}
	States
	{
	Ready:
		DPKN A 1 A_WeaponReady;
		Loop;
	Deselect:
		DPKN A 1 A_Lower(14);
		Loop;
	Select:
		DPKN A 1 A_Raise(14);
		Loop;
	Fire:
		DPKN B 3;
		DPKN C 3 A_DPCut(30, 36, 70, "dp/knife");
		DPKN D 4;
		DPKN A 2 A_ReFire;
		Goto Ready;
	Spawn:
		DPWP H -1;
		Stop;
	}
}

class VrkCleaver : VrkArsenalWeapon
{
	Default
	{
		Weapon.SelectionOrder 800;
		Weapon.SlotNumber 3;
		Weapon.Kickback 150;
		+WEAPON.MELEEWEAPON
		+WEAPON.NOALERT
		Tag "$DP_TAG_CLEAVER";
		Inventory.PickupMessage "$DP_GOT_CLEAVER";
	}
	States
	{
	Ready:
		DPCL A 1 A_WeaponReady;
		Loop;
	Deselect:
		DPCL A 1 A_Lower(12);
		Loop;
	Select:
		DPCL A 1 A_Raise(12);
		Loop;
	Fire:
		DPCL B 8;
		DPCL C 5 A_DPCut(60, 72, 76, "dp/cleaver");
		DPCL D 10;
		DPCL A 4 A_ReFire;
		Goto Ready;
	Spawn:
		DPWP I -1;
		Stop;
	}
}

// Held: it bites whatever is in front every 4 tics and drags Vran onto it. Fuel drains slowly while it runs.
class VrkChainsaw : VrkArsenalWeapon
{
	int fuelTics;
	Default
	{
		Weapon.SelectionOrder 700;
		Weapon.SlotNumber 3;
		Weapon.Kickback 0;
		Weapon.AmmoType "VrkFuel";
		Weapon.AmmoUse 1;
		Weapon.AmmoGive 60;
		+WEAPON.MELEEWEAPON
		Tag "$DP_TAG_CHAINSAW";
		Inventory.PickupMessage "$DP_GOT_CHAINSAW";
	}
	States
	{
	Ready:
		DPCS A 4 A_WeaponReady;
		DPCS B 4 A_WeaponReady;
		Loop;
	Deselect:
		DPCS A 1 A_Lower(12);
		Loop;
	Select:
		DPCS A 1 A_Raise(12);
		Loop;
	Fire:
		DPCS C 4 A_DPSaw;
		DPCS D 4 A_DPSaw;
		DPCS D 0 A_ReFire;
		Goto Ready;
	Spawn:
		DPWP F -1;
		Stop;
	}
	action void A_DPSaw()
	{
		A_Saw("dp/saw_full", "dp/saw_hit", random(12, 18), "VrkBulletPuff", SF_NORANDOM | SF_NOUSEAMMO, 76);
		invoker.fuelTics += 4;
		if (invoker.fuelTics >= 12)
		{
			invoker.fuelTics = 0;
			let f = player != null ? player.mo.FindInventory("VrkFuel") : null;
			if (f != null && f.Amount > 0) f.Amount--;
		}
		A_WeaponOffset(frandom(-1.5, 1.5), 32 + frandom(0, 2), WOF_INTERPOLATE);
	}
}

// ---------------------------------------------------------------- 4: the nail gun
class VrkNailGun : VrkArsenalWeapon
{
	Default
	{
		Weapon.SelectionOrder 600;
		Weapon.SlotNumber 4;
		Weapon.AmmoType "VrkNails";
		Weapon.AmmoUse 1;
		Weapon.AmmoGive 30;
		Tag "$DP_TAG_NAILGUN";
		Inventory.PickupMessage "$DP_GOT_NAILGUN";
	}
	States
	{
	Ready:
		DPNG A 1 A_WeaponReady;
		Loop;
	Deselect:
		DPNG A 1 A_Lower(12);
		Loop;
	Select:
		DPNG A 1 A_Raise(12);
		Loop;
	Fire:
		DPNG B 2;
		DPNG C 2 A_DPNail;
		DPNG D 4 A_DPKick(0.8);
		DPNG A 2 A_DPSettle;
		DPNG A 0 A_ReFire;
		Goto Ready;
	Spawn:
		DPWP A -1;
		Stop;
	}
	action void A_DPNail()
	{
		if (player != null && player.mo != null) player.mo.PlayAttacking2();
		A_StartSound("dp/nailgun", CHAN_WEAPON);
		A_FireProjectile("VrkNailShot", 0, true, 0, -2);      // dev27: from the view centre (was 6 to the right): it lands on the cross-hair
		A_AlertMonsters();
		VrkSpells.OnGunfire(self);
	}
}

// ---------------------------------------------------------------- 5: the pistol
class VrkPistol : VrkArsenalWeapon
{
	Default
	{
		Weapon.SelectionOrder 650;
		Weapon.SlotNumber 5;
		Weapon.AmmoType "VrkBullets";
		Weapon.AmmoUse 1;
		Weapon.AmmoGive 15;
		Tag "$DP_TAG_PISTOL";
		Inventory.PickupMessage "$DP_GOT_PISTOL";
	}
	States
	{
	Ready:
		DPPI A 1 A_WeaponReady;
		Loop;
	Deselect:
		DPPI A 1 A_Lower(14);
		Loop;
	Select:
		DPPI A 1 A_Raise(14);
		Loop;
	Fire:
		DPPI B 1;
		DPPI C 2 Bright { A_DPUse(); A_DPShoot(15, 20, invoker.Hot() ? 2.2 : 0, 0, 1, "dp/pistol"); A_Light1(); }
		DPPI D 4 A_DPKick(1.4, 0.4);
		DPPI A 4 { A_Light0(); A_DPSettle(); }
		DPPI A 0 A_ReFire;
		Goto Ready;
	Spawn:
		DPWP B -1;
		Stop;
	}
	bool Hot() { return Owner != null && Owner.player != null && Owner.player.refire > 0; }
}

// ---------------------------------------------------------------- 6: the shotgun (the crowd weapon)
class VrkShotgun : VrkArsenalWeapon
{
	Default
	{
		Weapon.SelectionOrder 400;
		Weapon.SlotNumber 6;
		Weapon.AmmoType "VrkShells";
		Weapon.AmmoUse 1;
		Weapon.AmmoGive 8;
		Weapon.Kickback 160;
		Tag "$DP_TAG_SHOTGUN";
		Inventory.PickupMessage "$DP_GOT_SHOTGUN";
	}
	States
	{
	Ready:
		DPSG A 1 A_WeaponReady;
		Loop;
	Deselect:
		DPSG A 1 A_Lower(12);
		Loop;
	Select:
		DPSG A 1 A_Raise(12);
		Loop;
	Fire:
		DPSG B 2;
		DPSG C 3 Bright { A_DPUse(); A_DPShoot(12, 16, 6.5, 2.5, 7, "dp/shotgun"); A_Light2(); }
		DPSG D 6 { A_Light0(); A_DPKick(4.5, 1.0); A_Recoil(1.2); }
		DPSG D 14 A_StartSound("dp/shotgun_rack", CHAN_7);
		DPSG B 12 A_DPSettle;
		DPSG A 4 A_ReFire;
		Goto Ready;
	Spawn:
		DPWP C -1;
		Stop;
	}
}

// ---------------------------------------------------------------- 7: the hunting rifle (one shot, one kill)
class VrkRifle : VrkArsenalWeapon
{
	Default
	{
		Weapon.SelectionOrder 500;
		Weapon.SlotNumber 7;
		Weapon.AmmoType "VrkBullets";
		Weapon.AmmoUse 1;
		Weapon.AmmoGive 10;
		Weapon.Kickback 200;
		Tag "$DP_TAG_RIFLE";
		Inventory.PickupMessage "$DP_GOT_RIFLE";
	}
	States
	{
	Ready:
		DPRI A 1 A_WeaponReady;
		Loop;
	Deselect:
		DPRI A 1 A_Lower(12);
		Loop;
	Select:
		DPRI A 1 A_Raise(12);
		Loop;
	Fire:
		DPRI B 2;
		DPRI C 3 Bright { A_DPUse(); A_DPRifle(); A_Light2(); }
		DPRI D 8 { A_Light0(); A_DPKick(5.5, 0.6); }
		DPRI D 18 A_StartSound("dp/rifle_bolt", CHAN_7);
		DPRI A 9 A_DPSettle;
		DPRI A 0 A_ReFire;
		Goto Ready;
	Spawn:
		DPWP D -1;
		Stop;
	}
	// dead straight: whatever the cross-hair is on
	action void A_DPRifle()
	{
		if (player != null && player.mo != null) player.mo.PlayAttacking2();
		A_StartSound("dp/rifle", CHAN_WEAPON);
		double p = BulletSlope();
		LineAttack(angle, 8192, p, random(85, 110), 'Hitscan', "VrkBulletPuff", LAF_NORANDOMPUFFZ);
		A_AlertMonsters();
		VrkSpells.OnGunfire(self);
	}
}

// ---------------------------------------------------------------- 8: the submachine gun (spray)
class VrkSMG : VrkArsenalWeapon
{
	Default
	{
		Weapon.SelectionOrder 450;
		Weapon.SlotNumber 8;
		Weapon.AmmoType "VrkBullets";
		Weapon.AmmoUse 1;
		Weapon.AmmoGive 30;
		Tag "$DP_TAG_SMG";
		Inventory.PickupMessage "$DP_GOT_SMG";
	}
	States
	{
	Ready:
		DPSM A 1 A_WeaponReady;
		Loop;
	Deselect:
		DPSM A 1 A_Lower(14);
		Loop;
	Select:
		DPSM A 1 A_Raise(14);
		Loop;
	Fire:
		DPSM C 2 Bright { A_DPUse(); A_DPShoot(9, 13, 4.5, 2.0, 1, "dp/smg"); A_Light1(); A_DPKick(0.7, 0.5); }
		DPSM D 2 A_Light0;
		DPSM D 0 A_ReFire;
		DPSM A 6 A_DPSettle;
		Goto Ready;
	Spawn:
		DPWP E -1;
		Stop;
	}
}

// ---------------------------------------------------------------- 9: the fireworks mortar (the rocket launcher)
class VrkMortar : VrkArsenalWeapon
{
	Default
	{
		Weapon.SelectionOrder 2500;      // never picked by itself: it hurts him too
		Weapon.SlotNumber 9;
		Weapon.AmmoType "VrkFireworks";
		Weapon.AmmoUse 1;
		Weapon.AmmoGive 4;
		+WEAPON.EXPLOSIVE
		Tag "$DP_TAG_MORTAR";
		Inventory.PickupMessage "$DP_GOT_MORTAR";
	}
	States
	{
	Ready:
		DPMO A 1 A_WeaponReady;
		Loop;
	Deselect:
		DPMO A 1 A_Lower(10);
		Loop;
	Select:
		DPMO A 1 A_Raise(10);
		Loop;
	Fire:
		DPMO B 10 A_StartSound("dp/fuse", CHAN_7);
		DPMO C 4 Bright { A_DPUse(); A_DPLaunch(); A_Light2(); }
		DPMO D 12 { A_Light0(); A_DPKick(6, 1.0); A_Recoil(2.5); }
		DPMO A 19 A_DPSettle;
		Goto Ready;
	Spawn:
		DPWP G -1;
		Stop;
	}
	action void A_DPLaunch()
	{
		if (player != null && player.mo != null) player.mo.PlayAttacking2();
		A_StartSound("dp/mortar", CHAN_WEAPON);
		A_FireProjectile("VrkMortarShell", 0, false, 0, -2, FPF_NOAUTOAIM, -8);    // lobbed: a little above the aim (dev27: from the view centre, was 8 to the right)
		A_AlertMonsters();
		VrkSpells.OnGunfire(self);
	}
}

// ---------------------------------------------------------------- what they fire
class VrkBulletPuff : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+FORCEXYBILLBOARD
		+NOINTERACTION
		+PUFFGETSOWNER
		RenderStyle "Translucent";
		Alpha 0.9;
		Scale 0.35;
		VSpeed 0.6;
		Mass 5;
	}
	States
	{
	Spawn:
		DPHT A 2 Bright;
		DPHT B 3;
		DPHT C 3;
		DPHT D 4 A_FadeOut(0.3);
		Stop;
	Melee:
		DPHT A 3;
		Stop;
	}
}

// blood on every hit (FX_BLOOD): spawned by anything that bleeds and uses it (our enemies do)
class VrkBlood : Blood
{
	Default
	{
		Scale 0.45;
		+FORCEXYBILLBOARD
	}
	States
	{
	Spawn:
		DPBL A 3;
		DPBL B 4;
		DPBL C 5;
		DPBL D 6;
		Stop;
	}
}

class VrkNailShot : FastProjectile
{
	Default
	{
		Radius 3;
		Height 4;
		Speed 70;
		DamageFunction (random(14, 18));
		DamageType "Nail";
		Projectile;
		+FORCEXYBILLBOARD
		+BLOODSPLATTER
		Scale 0.4;
		DeathSound "dp/nail_hit";
	}
	States
	{
	Spawn:
		DPNL A -1;
		Stop;
	Death:
	XDeath:
		DPNL B 3;
		DPNL C 5;
		Stop;
	}
}

// BAL (dev25) 6: the enemies' nail (the Uncle's, EnemyFire W_NAIL): 8-11, not Vran's own 14-18 (every other enemy gun
// hits about a third as hard as his; the Gathering's design was 10)
class VrkFoeNailShot : VrkNailShot
{
	Default
	{
		DamageFunction (random(8, 11));
	}
}

// the firework shell: lobbed, bursts on whatever it touches, hurts everything round it, Vran too
class VrkMortarShell : Actor
{
	Default
	{
		Radius 6;
		Height 8;
		Speed 30;
		Gravity 0.45;
		Projectile;
		-NOGRAVITY
		+FORCEXYBILLBOARD
		DamageFunction (20);
		DamageType "Fireworks";
		Scale 0.5;
		DeathSound "dp/boom";
	}
	States
	{
	Spawn:
		DPFB AB 3 Bright;
		Loop;
	Death:
		DPEX A 3 Bright { A_Explode(160, 200, XF_HURTSOURCE, true, 48, 0, 0, "BulletPuff", 'Fireworks'); A_SetScale(1.2); VrkSpells.Shake(self, 3, 18); }
		DPFW A 3 Bright;
		DPFW B 4 Bright;
		DPEX B 4 Bright;
		DPFW C 4 Bright;
		DPEX C 5 Bright;
		DPFW D 5 Bright;
		DPEX D 6;
		Stop;
	}
}

// ================================================================= the enemy side
// VrkArsenal.EnemyFire(shooter, kind): an enemy fires one of the player's weapons at its target. For a state:
//   DPFP C 4 { VrkArsenal.EnemyFire(self, VrkArsenal.W_PISTOL); }
// Damage to Vran is lower than his own (he has 100 health and no armour): pistol 5-8, SMG 3-6, shotgun 6 pellets of
// 2-4, rifle 16-22, nail 8-11 (VrkFoeNailShot; BAL (dev25) 6: was the same nail, 14-18), mortar the same shell. Turned enemies (The Word) fire at whoever
// they have been turned on.
class VrkArsenal play
{
	const W_PISTOL = 1;
	const W_SMG = 2;
	const W_SHOTGUN = 3;
	const W_RIFLE = 4;
	const W_NAIL = 5;
	const W_MORTAR = 6;

	static void EnemyFire(Actor shooter, int kind)
	{
		if (shooter == null || shooter.target == null || shooter.health <= 0) return;
		Actor t = shooter.target;
		shooter.A_FaceTarget();
		double dist = shooter.Distance2D(t);
		double eye = shooter.height * 0.72;
		double dz = (t.pos.z + t.height * 0.55) - (shooter.pos.z + eye);
		double pt = -atan2(dz, max(1.0, dist));
		// b9 (VrkB9Balance, vrk_b9.zs): at Vran, only so many shoot at once and none before his reaction time; the
		// others fire wide. The spread widens on the easier settings.
		bool atVran = t.player != null;
		bool mayHit = !atVran || VrkB9Balance.MayHit(shooter);
		double sm = atVran ? VrkB9Balance.SpreadMul() : 1.0;
		if (!mayHit) shooter.angle += (random(0, 1) ? 1 : -1) * frandom(9, 16);
		switch (kind)
		{
		case W_PISTOL: Volley(shooter, pt, eye, 1, 5, 8, 5.0 * sm, "dp/foe_pistol"); break;
		case W_SMG: Volley(shooter, pt, eye, 1, 3, 6, 8.0 * sm, "dp/foe_smg"); break;
		case W_SHOTGUN: Volley(shooter, pt, eye, 6, 2, 4, 9.0 * sm, "dp/foe_shotgun"); break;
		case W_RIFLE: Volley(shooter, pt, eye, 1, 16, 22, 1.5 * sm, "dp/foe_rifle"); break;
		case W_NAIL:
			shooter.A_StartSound("dp/nailgun", CHAN_WEAPON);
			if (mayHit) shooter.SpawnMissile(t, "VrkFoeNailShot");   // BAL (dev25) 6: was SpawnMissile(t, "VrkNailShot")
			break;
		case W_MORTAR:
		{
			shooter.A_StartSound("dp/mortar", CHAN_WEAPON);
			if (!mayHit) break;
			let m = shooter.SpawnMissile(t, "VrkMortarShell");
			if (m != null) m.vel.z += clamp(dist / 90.0, 1.0, 9.0);        // a lob that lands near him
			break;
		}
		}
	}

	static void Volley(Actor shooter, double pt, double eye, int n, int lo, int hi, double spread, Sound snd)
	{
		shooter.A_StartSound(snd, CHAN_WEAPON);
		for (int i = 0; i < n; i++)
		{
			double a = shooter.angle + frandom(-spread, spread);
			double p = pt + frandom(-spread * 0.4, spread * 0.4);
			FTranslatedLineTarget lt;
			shooter.LineAttack(a, 4096, p, random(lo, hi), 'Hitscan', "VrkBulletPuff", 0, lt);
		}
	}

	// The weapons in key order, for the status bar, the kit and the tests.
	static clearscope int Count() { return 9; }
	static clearscope String WeaponClass(int i)
	{
		static const String c[] = { "VrkKnife", "VrkCleaver", "VrkChainsaw", "VrkNailGun", "VrkPistol", "VrkShotgun",
			"VrkRifle", "VrkSMG", "VrkMortar" };
		return c[clamp(i, 0, 8)];
	}
	// the icon frame on the UI_ARSENAL sheet (DPUI), by weapon class
	static clearscope String IconFor(Weapon w)
	{
		if (w == null) return "DPUIA0";
		if (w is "VrkThrowWeapon") return "DPUIB0";
		if (w is "VrkKnife") return "DPUIC0";
		if (w is "VrkCleaver") return "DPUID0";
		if (w is "VrkChainsaw") return "DPUIE0";
		if (w is "VrkNailGun") return "DPUIF0";
		if (w is "VrkPistol") return "DPUIG0";
		if (w is "VrkShotgun") return "DPUIH0";
		if (w is "VrkRifle") return "DPUII0";
		if (w is "VrkSMG") return "DPUIJ0";
		if (w is "VrkMortar") return "DPUIK0";
		if (w is "VrkSparkFist") return "DPUIL0";
		if (w is "VrkSpellBeam") return "DPUIM0";
		if (w is "VrkSpellIce") return "DPUIN0";
		if (w is "VrkSpellEmber") return "DPUIO0";
		if (w is "VrkSpellStorm") return "DPUIP0";
		if (w is "VrkSpellWord") return "DPUIQ0";
		if (w is "VrkSpellCorrection") return "DPUIR0";
		return "DPUIA0";
	}
}
