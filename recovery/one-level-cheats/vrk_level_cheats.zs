class VrkLevelCheats
{
	const GOD = 1;
	const ACCESS = 2;
	const LASER = 4;
	const FLY = 8;
	const DAMAGE = 16;

	static bool Enabled(int mask)
	{
		let h = VrkHandler.Get();
		return h != null && (h.levelCheats & mask) != 0;
	}

	static String Queue(String code)
	{
		let queued = CVar.FindCVar("vrk_cheat_next");
		int mode = 0;
		if (code ~== "vrangod") mode = GOD;
		else if (code ~== "vranworld" || code ~== "mindbeams") mode = ACCESS;
		else if (code ~== "ocanada") mode = LASER;
		else if (code ~== "wavy") mode = FLY;
		else if (code ~== "rape") mode = DAMAGE;
		if (mode == 0 || queued == null) return "Unknown phrase. Try again.";
		if (mode == ACCESS)
		{
			String map = NextMap();
			if (map.Length() == 0) return "There is no next level to open.";
			CVar.FindCVar("vrk_cheat_access").SetString(map);
		}
		if (queued.GetInt() == 0)
			CVar.FindCVar("vrk_cheat_origin").SetString(gamestate == GS_LEVEL ? level.MapName : "");
		queued.SetInt(queued.GetInt() | mode);
		return "Enabled for the next level.";
	}

	static String NextMap()
	{
		static const String route[] = {"MAP01", "MAP02", "MAP09", "MAP10", "MAP03", "MAP04",
			"MAP11", "MAP05", "MAP06", "MAP07", "MAP08"};
		if (gamestate == GS_LEVEL)
		{
			for (int i = 0; i + 1 < route.Size(); i++)
				if (level.MapName ~== route[i]) return route[i + 1];
			if (level.MapName ~== "MAP12") return "MAP11";
			return "";
		}
		String reached = CVar.FindCVar("vrk_reached").GetString();
		String done = CVar.FindCVar("vrk_done").GetString();
		for (int i = 0; i < route.Size(); i++)
			if (reached.IndexOf(route[i]) < 0 && done.IndexOf(route[i]) < 0) return route[i];
		return "";
	}
}

class VrkCheatLaserEyes : Weapon
{
	Default
	{
		Weapon.SelectionOrder 80;
		Weapon.SlotNumber 0;
		Tag "Laser Eyes";
		+WEAPON.NOALERT
		+INVENTORY.UNDROPPABLE
	}
	States
	{
	Ready:
		CLSR A 1 A_WeaponReady;
		Loop;
	Deselect:
		CLSR A 1 A_Lower(14);
		Loop;
	Select:
		CLSR A 1 A_Raise(14);
		Loop;
	Fire:
		CLSR C 1 Bright;
		CLSR B 3 Bright
		{
			if (!VrkLevelCheats.Enabled(VrkLevelCheats.LASER)) return;
			FTranslatedLineTarget hit;
			AimLineAttack(angle, 8192, hit, 0., ALF_CHECK3D);
			let foe = hit.linetarget;
			if (foe == null || !foe.bIsMonster || foe.bFriendly || foe.health <= 0) return;
			Actor.Spawn("VrkCheatLaserFlash", foe.pos + (0, 0, foe.height * 0.55));
			foe.DamageMobj(self, self, 1000000, 'VrkCheatKill', DMG_FORCED);
		}
		CLSR A 5;
		CLSR A 0 A_ReFire;
		Goto Ready;
	Spawn:
		CLSP A -1;
		Stop;
	}
}

class VrkCheatLaserFlash : Actor
{
	Default { +NOGRAVITY }
	States
	{
	Spawn:
		CLFX A 4 Bright;
		Stop;
	}
}
