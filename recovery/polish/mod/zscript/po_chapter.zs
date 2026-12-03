// The Passport Office (Surrey Central, MAP10; dev8): the quest, beat by beat (DESIGN_ADDITIONS.md "The Passport
// Office in full"). VrkHandler runs the scenes and draws the boxes; VrkExt hands this chapter its hooks, as for MAP02.
//
// 1. The queue: out of the door and round the planter; two stars in the window; everyone extremely unhappy.
// 2. The counter: he cannot get to it. A ticket says 947, the board says 12. Pushing in: the clerk will not look up and
//    the guard walks him back to the end of the line, kindly, every time (the walk is played, not cut).
// 3. Who the authority is: the plaque, the leaflets, and the photograph behind the clerk (the Prime Minister).
// 4. The Letter (three picks, on the Part 2 writing desk), then Aim the beam (Hold, played here over the map of Canada:
//    let go in the blue; too little fizzles, too much goes pink and his nose bleeds); the arc Surrey Central -> Ottawa.
// 5. The next day: the queue is gone, the motorcade, the podium, the press, the Prime Minister in loud socks, five
//    stars. At the counter: Photo's wrong. Sorry.

class VrkPOChapter : VrkChapter
{
	const PS_ARRIVE = 0;
	const PS_QUEUE = 1;        // get to the counter
	const PS_AUTH = 2;         // find out who the authority is
	const PS_LETTER = 3;       // the Letter and the beam
	const PS_NEXTDAY = 4;      // no queue: get to the counter
	const PS_DONE = 5;

	// map spots (VrkSpot args[0], dev8/tools/build_map_po.py)
	const SP_BACK = 81;
	const SP_GUARD = 82;
	const SP_PODIUM = 83;
	const SP_PM = 84;
	const SP_PRESS = 85;
	const SP_AIDE = 86;
	const SP_SUV = 87;
	const SP_QUEUE = 88;
	const SP_MORNING = 89;

	// Aim the beam
	const AIM_SPEED = 0.0115;  // fill per tic while held (about 1.6 s to the blue)
	const AIM_SHOW = 55;       // the result stays up this long before the map plays it

	int stage;
	int pushes;
	bool ticketTaken;
	int ticketTics;
	bool officeSaid;

	VrkPOGuard guard;
	VrkPOClerk clerk;
	VrkPOSign sign;
	VrkPOTicketMachine machine;
	VrkPOLeaflets leaflets;
	VrkPOLook plaque, photo;
	VrkTravelPost post;
	VrkPOPrimeMinister pm;

	// the walk back to the end of the line
	bool walking;
	Array<double> wpx, wpy;
	int wpi;

	// Aim the beam
	bool aiming;
	double aimFill, aimLo, aimHi;
	bool aimStarted, aimWasDown;
	int aimRes, aimTics, aimShow;

	// test harness (po_scene)
	int poTest, tt, frStep, frWait;

	// B7 (DESIGN_COMBAT.md section 6): the motorcade arrives and the queue riots: forty in the hall in waves, then the
	// Prime Minister's protection detail in the car park. He himself is never a target: he stays at the podium, not
	// shootable, and the guard's walk-away is off while it lasts.
	VrkB7Arena riot;
	int riotStep;               // 0 not yet, 1 the hall, 2 the car park, 3 over
	VrkHorde dyHallHorde; int dyNailAt;      // DIARY (b11): the hall's horde and the nail gun's kills when it began

	static VrkPOChapter Get()
	{
		let h = VrkHandler.Get();
		if (h == null || h.ext == null) return null;
		return VrkPOChapter(h.ext.chapter);
	}

	// =================================================================================================== start
	override void Start(bool restored)
	{
		FindActors();
		let w = ext.world;
		w.Open("SURREYC");
		if (restored)
		{
			Console.PrintfEx(PRINT_NONOTIFY, "VRKPO MAP10 restored: stage %d", stage);
			return;
		}
		ext.SetChoice("authsaid", 0);
		poTest = CVar.FindCVar("po_scene").GetInt();
		if (poTest > 0) { stage = PS_QUEUE; Console.PrintfEx(PRINT_NONOTIFY, "VRKPO test scene %d", poTest); return; }
		stage = PS_ARRIVE;
		h.StartScene('po_arrive');
	}

	void FindActors()
	{
		guard = VrkPOGuard(h.FindClass("VrkPOGuard"));
		clerk = VrkPOClerk(h.FindClass("VrkPOClerk"));
		sign = VrkPOSign(h.FindClass("VrkPOSign"));
		machine = VrkPOTicketMachine(h.FindClass("VrkPOTicketMachine"));
		leaflets = VrkPOLeaflets(h.FindClass("VrkPOLeaflets"));
		post = VrkTravelPost(h.FindClass("VrkTravelPost"));
		pm = VrkPOPrimeMinister(h.FindClass("VrkPOPrimeMinister"));
		let it = ThinkerIterator.Create("VrkPOLook");
		VrkPOLook l;
		while ((l = VrkPOLook(it.Next())) != null)
		{
			if (l.args[0] == 1) plaque = l;
			else if (l.args[0] == 3) photo = l;
		}
	}

	void SetStage(int s)
	{
		stage = s;
		Console.PrintfEx(PRINT_NONOTIFY, "VRKPO stage %d", s);
	}

	Vector2 SpotPos(int kind, Vector2 dflt, int nth = 0)
	{
		Actor s = h.FindSpot(kind, nth);
		return s != null ? s.pos.xy : dflt;
	}

	// =================================================================================================== play
	override void Tick(PlayerPawn p)
	{
		if (aiming) { AimTick(p); return; }
		if (walking) { WalkTick(p); return; }
		if (riotStep == 1 || riotStep == 2) { RiotTick(p); return; }     // B7: the riot
		String r = RoomName(p.pos.xy);
		if (stage == PS_QUEUE || stage == PS_AUTH)
		{
			// pushing in: anywhere near the counter while the line is there
			if ((r == "Office" && p.pos.y > 990) || r == "Counter") { PushIn('po_pushin'); return; }
			if (ticketTaken && ext.Choice("authsaid") != 1 && ++ticketTics > 35 * 20) { h.StartScene('po_auth'); return; }
			if (r == "Office" && !officeSaid && !h.NarBusy()) { officeSaid = true; h.Narrate("PO_OFFICE"); }
		}
		// PT4 (D1): the next day, the queue gone. The counter only answered E on the clerk, and the clerk was never
		// talkable: the glass screen (blockeverything) fails CheckSight, so nobody spoke. Walking up to the counter now
		// starts it, and the shared watchdog restarts it, then moves on, if nothing has happened after 15 s there.
		// playtest four D3: too close to the Prime Minister and his security (the guard) walks him away, kindly
		if (stage == PS_NEXTDAY && pm != null && !h.scActive && r == "Concourse" && p.Distance2D(pm) < PM_NEAR) { StartWalkAway(p); return; }
		if (stage == PS_NEXTDAY)
		{
			bool atCounter = r == "Counter" || (r == "Office" && p.pos.y > 960);
			bool noAuto = poTest == 14 && CVar.FindCVar("po_step").GetInt() == 1;     // test: the watchdog alone
			if (atCounter && !noAuto && !h.NarBusy() && h.narQueue.Size() == 0) { Console.PrintfEx(PRINT_NONOTIFY, "VRKPO at the counter: the clerk"); h.StartScene('po_counter'); return; }
			if (counterWatch == null) counterWatch = VrkWatch.Make("passport counter");
			int act = counterWatch.TalkTick(atCounter, h.scActive);
			if (act == VrkWatch.A_RESTART) { h.NarStop(); h.narQueue.Clear(); h.StartScene('po_counter'); return; }
			if (act == VrkWatch.A_ADVANCE) { SceneEvent("partdone"); SetStage(PS_DONE); h.StartScene('po_travel'); return; }
		}
	}

	VrkWatch counterWatch;
	const PM_NEAR = 96;
	bool awayWalk;
	int awayCount;

	void StartWalkAway(PlayerPawn p)
	{
		Vector2 d = p.pos.xy - pm.pos.xy;
		Vector2 dir = d.Length() > 1 ? d.Unit() : (0, -1);
		if (dir.y > -0.3) dir = (dir.x, -0.3);                   // always out into the concourse, away from the office wall
		dir = dir.Unit();
		Vector2 to = pm.pos.xy + dir * 300;
		to = (clamp(to.x, 48, 1552), clamp(to.y, 40, 660));
		if (to.x > 430 && to.x < 626 && to.y > 270 && to.y < 466) to.y = 500;   // not into the planter
		wpx.Clear(); wpy.Clear();
		wpx.Push(to.x); wpy.Push(to.y);
		wpi = 0;
		walking = true;
		awayWalk = true;
		awayCount++;
		if (p.player) p.player.cheats |= CF_TOTALLYFROZEN;
		p.vel = (0, 0, 0);
		h.barkCooldown = 0;
		h.Bark("$PO_GUARD_PM", true, guard);
		Console.PrintfEx(PRINT_NONOTIFY, "VRKPO too close to the Prime Minister (%.0f): the guard walks him away to %.0f,%.0f (%d)", p.Distance2D(pm), to.x, to.y, awayCount);
	}

	void PushIn(Name scene)
	{
		pushes++;
		Console.PrintfEx(PRINT_NONOTIFY, "VRKPO pushed in (%d)", pushes);
		if (pushes >= 3) VrkDiary.Award("MAP10", "queue");      // DIARY (dev20): walked back three times
		h.StartScene(scene);
	}

	// A queuer was hit: the guard has seen it.
	void Shoved(Actor who)
	{
		if (walking || aiming || h.scActive || (stage != PS_QUEUE && stage != PS_AUTH)) return;
		PushIn('po_shove');
	}

	// ---- the walk back: the guard at his elbow, out of the office and round the planter to the end of the line
	void StartWalkBack()
	{
		let p = h.Hero();
		if (p == null) return;
		wpx.Clear(); wpy.Clear();
		if (p.pos.y > 700) { wpx.Push(800); wpy.Push(780); wpx.Push(800); wpy.Push(668); }
		wpx.Push(700); wpy.Push(640);
		wpx.Push(430); wpy.Push(612);
		Vector2 back = SpotPos(SP_BACK, (400, 520));
		wpx.Push(back.x); wpy.Push(back.y);
		wpi = 0;
		walking = true;
		if (p.player) p.player.cheats |= CF_TOTALLYFROZEN;
		p.vel = (0, 0, 0);
	}

	void WalkTick(PlayerPawn p)
	{
		if (wpi >= wpx.Size()) { EndWalk(p); return; }
		Vector2 to = (wpx[wpi], wpy[wpi]);
		Vector2 d = to - p.pos.xy;
		double len = d.Length();
		if (len < 6) { wpi++; return; }
		Vector2 step = d.Unit() * min(5.0, len);
		p.SetOrigin((p.pos.xy + step, p.pos.z), true);
		p.SetZ(p.CurSector.floorplane.ZAtPoint(p.pos.xy));
		double ang = atan2(d.y, d.x);
		p.angle += clamp(Actor.DeltaAngle(p.angle, ang), -8, 8);
		p.pitch = 0;
		// the guard walks at his elbow, on his right, a little behind
		if (guard != null)
		{
			Vector2 side = (cos(ang - 90), sin(ang - 90)) * 30 - d.Unit() * 10;
			guard.Escort(p.pos.xy + side, ang);
			guard.goHome = false;
		}
	}

	void EndWalk(PlayerPawn p)
	{
		walking = false;
		if (p.player) p.player.cheats &= ~CF_TOTALLYFROZEN;
		if (awayWalk)
		{
			awayWalk = false;
			if (pm != null) p.angle = p.AngleTo(pm);
			if (guard != null) { guard.angle = guard.AngleTo(p); guard.goHome = true; }
			Console.PrintfEx(PRINT_NONOTIFY, "VRKPO walked away from the Prime Minister: %.0f from him", pm != null ? p.Distance2D(pm) : -1);
			return;
		}
		p.angle = 90;
		if (guard != null)
		{
			guard.angle = guard.AngleTo(p);
			guard.goHome = true;
		}
		Console.PrintfEx(PRINT_NONOTIFY, "VRKPO walked back to the end of the line (%d)", pushes);
		if (ext.Choice("authsaid") != 1) h.StartScene('po_auth');
	}

	// =================================================================================================== Aim the beam
	void AimStart()
	{
		let p = h.Hero();
		int q = clamp(ext.Choice("aimq"), 0, 2);
		// writing is how he aims: each good pick widens the blue
		static const double lo[] = { 0.66, 0.62, 0.58 };
		static const double hi[] = { 0.74, 0.76, 0.79 };
		aimLo = lo[q]; aimHi = hi[q];
		aimFill = 0; aimStarted = false; aimWasDown = true; aimRes = -1; aimTics = 0; aimShow = 0;
		aiming = true;
		if (p != null && p.player) { p.player.cheats |= CF_TOTALLYFROZEN; p.vel = (0, 0, 0); }
		h.HideHands(true);
		Console.PrintfEx(PRINT_NONOTIFY, "VRKPO aim the beam: blue %.2f-%.2f (letter quality %d)", aimLo, aimHi, q);
	}

	void AimTick(PlayerPawn p)
	{
		h.HideHands(true);
		if (aimRes >= 0)
		{
			if (++aimShow >= AIM_SHOW) AimEnd(p);
			return;
		}
		aimTics++;
		if (poTest > 0 && aimTics % 35 == 1) Console.PrintfEx(PRINT_NONOTIFY, "VRKPO aiming t %d fill %.2f", aimTics, aimFill);
		int btn = players[0].original_cmd.buttons;
		bool down = (btn & (BT_USE | BT_ATTACK)) != 0;
		if (!down) aimWasDown = false;
		// test harness: po_aim 0/1/2 plays the result by itself; po_aim 3 holds the fill at po_step percent
		int forced = CVar.FindCVar("po_aim").GetInt();
		if (forced == -1 && poTest == 10) forced = 2;
		if (forced == 3) { aimFill = CVar.FindCVar("po_step").GetInt() / 100.0; aimStarted = true; return; }
		if (forced >= 0 && aimTics > 20)
		{
			double target = forced == 2 ? (aimLo + aimHi) / 2 : (forced == 1 ? aimLo * 0.5 : 1.0);
			aimStarted = true;
			if (aimFill < target) { aimFill = min(target, aimFill + AIM_SPEED); return; }
			Finish(forced);
			return;
		}
		if (down && !aimWasDown) { aimFill += AIM_SPEED; aimStarted = true; }
		else if (aimStarted && !down) { Finish(aimFill < aimLo ? 1 : (aimFill <= aimHi ? 2 : 0)); return; }
		if (aimFill > 1.0) { Finish(0); return; }
		if (aimTics > 35 * 30) Finish(aimStarted ? 0 : 1);           // half a minute: a miss, never a dead end
	}

	void Finish(int r)
	{
		aimRes = r;
		aimShow = 0;
		let p = h.Hero();
		if (r == 0 && p != null)
		{
			// too much truth: it backfires on him (a nosebleed costs a little health, never the last of it)
			p.A_SetHealth(max(1, p.health - 15));
			h.flashTics = 20;
		}
		Console.PrintfEx(PRINT_NONOTIFY, "VRKPO aim result %d (fill %.2f, blue %.2f-%.2f)", r, aimFill, aimLo, aimHi);
	}

	void AimEnd(PlayerPawn p)
	{
		aiming = false;
		if (p != null && p.player) p.player.cheats &= ~CF_TOTALLYFROZEN;
		h.HideHands(false);
		ext.SetChoice("beam", aimRes);
		h.StartScene('po_beam');
	}

	// =================================================================================================== the next day
	void NextDay()
	{
		let it = ThinkerIterator.Create("VrkPOQueuer");
		Array<Actor> gone;
		Actor a;
		while ((a = Actor(it.Next())) != null) gone.Push(a);
		for (int i = 0; i < gone.Size(); i++) gone[i].Destroy();
		if (guard != null) { guard.SetOrigin((guard.home, guard.pos.z), false); guard.angle = guard.homeAngle; guard.goHome = false; }
		if (sign != null) sign.FiveStars();
		let p = h.Hero();
		if (p != null) p.TakeInventory("VrkPOTicket", 1);
		Vector2 at = SpotPos(SP_PODIUM, (920, 600));
		Actor.Spawn("VrkPOPodium", (at.x, at.y, 0));
		at = SpotPos(SP_PM, (920, 640));
		pm = VrkPOPrimeMinister(Actor.Spawn("VrkPOPrimeMinister", (at.x, at.y, 0)));
		if (pm != null) pm.angle = 270;
		int n = 0;
		for (int k = 0; k < 12; k++)
		{
			Actor s = h.FindSpot(SP_PRESS, k); if (s == null) break;
			let c = Actor.Spawn("VrkPOPress", s.pos); if (c != null) { if (k % 2 != 0) c.SetStateLabel("Alternate"); Actor face = pm; if (face == null) face = s; c.angle = c.AngleTo(face); n++; }
		}
		for (int k = 0; k < 8; k++)
		{
			Actor s = h.FindSpot(SP_AIDE, k); if (s == null) break;
			let c = Actor.Spawn("VrkPOAide", s.pos); if (c != null) c.angle = s.angle;
		}
		for (int k = 0; k < 6; k++)
		{
			Actor s = h.FindSpot(SP_SUV, k); if (s == null) break;
			let c = Actor.Spawn("VrkPOSuv", s.pos); if (c != null) c.angle = 0;
		}
		at = SpotPos(SP_MORNING, (800, -200));
		h.Put(at.x, at.y, 90);
		SetStage(PS_NEXTDAY);
		Console.PrintfEx(PRINT_NONOTIFY, "VRKPO the next day: the queue gone (%d), press %d, five stars", gone.Size(), n);
	}

	// =================================================================================================== talking
	override Actor Talkable(PlayerPawn p)
	{
		if (aiming || walking) return null;
		Array<Actor> cands;
		if (stage == PS_QUEUE || stage == PS_AUTH)
		{
			cands.Push(machine); cands.Push(leaflets); cands.Push(plaque); cands.Push(photo); cands.Push(clerk);
		}
		if (stage == PS_NEXTDAY) { cands.Push(clerk); cands.Push(pm); }
		cands.Push(post);
		Actor best = null;
		double bd = 1e9;
		for (int i = 0; i < cands.Size(); i++)
		{
			Actor a = cands[i];
			if (a == null) continue;
			double d = p.Distance2D(a) - a.radius;
			double reach = 110, cone = 45;
			if (a == photo) { reach = 460; cone = 22; if (RoomName(p.pos.xy) != "Office") continue; }
			if (a == clerk) reach = 150;
			if (d > reach || d > bd) continue;
			if (abs(Actor.DeltaAngle(p.angle, p.AngleTo(a))) > cone) continue;
			if (a != plaque && a != photo && a != clerk && !p.CheckSight(a)) continue;   // PT4: the clerk is behind glass that fails CheckSight
			best = a; bd = d;
		}
		return best;
	}

	override bool TalkTo(Actor who)
	{
		if (who == null || h.scActive || aiming || walking) return false;
		let p = h.Hero();
		if (who == post) { h.StartScene('po_travel'); return true; }
		if (stage == PS_QUEUE || stage == PS_AUTH)
		{
			if (who == machine)
			{
				if (!ticketTaken) { h.StartScene('po_ticket'); return true; }
				h.barkCooldown = 0; h.Bark("$PO_TICKET_AGAIN", true); return true;
			}
			if (who == leaflets) { h.StartScene('po_leaflets'); return true; }
			if (who == plaque) { h.StartScene('po_plaque'); return true; }
			if (who == photo) { SetStage(PS_LETTER); h.StartScene('po_photo'); return true; }
			if (who == clerk) { PushIn('po_pushin'); return true; }
		}
		if (stage == PS_NEXTDAY)
		{
			if (who == clerk) { h.StartScene('po_counter'); return true; }
			if (who == pm) { h.barkCooldown = 0; h.Bark("$PO_PM_" .. random(1, 2), true, pm); return true; }
		}
		return false;
	}

	override String Prompt(Actor a) const
	{
		if (a == null) return "";
		if (a is "VrkTravelPost") return StringTable.Localize("$VRK2_PROMPT_MAP");
		if (a is "VrkPOTicketMachine") return StringTable.Localize("$PO_PROMPT_TICKET");
		if (a is "VrkPOLeaflets") return StringTable.Localize("$PO_PROMPT_LEAFLETS");
		if (a is "VrkPOLook") return StringTable.Localize(a.args[0] == 1 ? "$PO_PROMPT_PLAQUE" : "$PO_PROMPT_PHOTO");
		if (a is "VrkPOClerk") return StringTable.Localize(stage == PS_NEXTDAY ? "$PO_PROMPT_COUNTER" : "$PO_PROMPT_PUSHIN");
		return StringTable.Localize("$VRK_PROMPT_TALK");
	}

	override Actor Speaker(String who)
	{
		if (who == "GUARD") return guard;
		if (who == "PASSPORT CLERK") return clerk;
		if (who == "PRIME MINISTER") return pm;
		if (who == "QUEUE" || who == "PRESS")
		{
			let p = h.Hero();
			let it = ThinkerIterator.Create(who == "QUEUE" ? "VrkPOQueuer" : "VrkPOPress");
			Actor a, best = null;
			double bd = 1e9;
			while ((a = Actor(it.Next())) != null)
				if (p != null && p.Distance2D(a) < bd) { bd = p.Distance2D(a); best = a; }
			return best;
		}
		return null;
	}

	// =================================================================================================== scenes
	override bool SceneEvent(String ev)
	{
		let p = h.Hero();
		if (ev == "ticket")
		{
			ticketTaken = true;
			ticketTics = 0;
			if (p != null) p.GiveInventory("VrkPOTicket", 1);
			return true;
		}
		if (ev == "authsaid") { ext.SetChoice("authsaid", 1); return true; }
		if (ev == "lettercheck")
		{
			// a question aims better than a complaint; signed as the adviser aims better than anything
			int q = (ext.Choice("open") == 1 ? 1 : 0) + (ext.Choice("sign") == 0 ? 1 : 0);
			ext.SetChoice("aimq", q);
			return true;
		}
		if (ev == "aimdone")
		{
			// the shared kit's result (2 in the blue / clean, 1 fizzled / delivered late, 0 pink / garbled) is the beam
			int r = clamp(ext.Choice("aim"), 0, 2);
			int forced = CVar.FindCVar("po_aim").GetInt();
			if (poTest > 0 && forced >= 0 && forced <= 2) r = forced;
			ext.SetChoice("beam", r);
			if (r == 2) VrkDiary.Award("MAP10", "passport");      // DIARY (dev20): the beam in the blue
			let pp = h.Hero();
			if (r == 0 && pp != null) pp.A_SetHealth(max(1, pp.health - 15));       // the nosebleed, never the last of him
			Console.PrintfEx(PRINT_NONOTIFY, "VRKPO aim result %d (shared kit)", r);
			return true;
		}
		if (ev == "nextday") { NextDay(); return true; }
		if (ev == "b7riothall") { RiotHall(); return true; }
		if (ev == "b7riotpark") { RiotPark(); return true; }
		if (ev == "clerklook") { if (clerk != null) clerk.lookUp = true; return true; }
		if (ev == "partdone")
		{
			// PT4: the counter scene ends on the travel map, so SceneEnded('po_counter') never came and the stage stayed
			// at "get to the counter"; done here instead (otherwise walking to the counter would start it again)
			if (stage != PS_DONE) SetStage(PS_DONE);
			let dc = CVar.FindCVar("vrk_done");
			if (dc != null && dc.GetString().IndexOf("MAP10") < 0) dc.SetString(dc.GetString() .. "MAP10,");
			{ let wsc = VrkWorld.Get(); wsc.Reveal("SCANDI"); wsc.Open("SCANDI"); }   // live builder: Scandinavia (MAP03) comes next
			Console.PrintfEx(PRINT_NONOTIFY, "VRKPO END OF THE PASSPORT OFFICE (pushed in %d times, beam %d, letter quality %d)", pushes, ext.Choice("beam"), ext.Choice("aimq"));
			return true;
		}
		return false;
	}

	override void SceneEnded(Name id)
	{
		if (id == 'po_arrive') { SetStage(PS_QUEUE); return; }
		if (id == 'po_pushin' || id == 'po_shove') { StartWalkBack(); return; }
		if (id == 'po_auth') { ext.SetChoice("authsaid", 1); if (stage == PS_QUEUE) SetStage(PS_AUTH); return; }
		if (id == 'po_photo') { h.StartScene('po_beam'); return; }      // Aim the beam was played inside po_photo (the kit)
		if (id == 'po_beam') { SetStage(PS_NEXTDAY); if (riotStep == 0) h.StartScene('b7_riot'); return; }    // B7: the riot first
		if (id == 'po_counter') { SetStage(PS_DONE); return; }
	}

	// =================================================================================================== B7: the riot
	void RiotHall()
	{
		let p = h.Hero();
		riotStep = 1;
		if (p != null)
		{
			h.Put(800, 120, 90);
			// the nail gun (and the pistol later, from the detail): a story that came through the old On Air has neither
			if (p.FindInventory("VrkNailGun") == null) p.GiveInventory("VrkNailGun", 1);
			if (p.CountInv("VrkNails") < 60) p.GiveInventory("VrkNails", 60 - p.CountInv("VrkNails"));      // b11 (QA2): 60, was 30: the hall was hard after the weapon reset
			let w = Weapon(p.FindInventory("VrkNailGun"));
			if (w != null && p.player != null) p.player.PendingWeapon = w;
		}
		riot = VrkB7Arena.Make("the hall", (16, 16), (1584, 688), 16);      // b11 (QA2): at most 16 at once, was 24
		riot.Add("VrkFoeRioter", 10).Add("VrkFoeRioter", 10).Add("VrkFoeRioter", 10).Add("VrkFoeRioter", 10);
		riot.Spot((60, 60)).Spot((1540, 60)).Spot((60, 650)).Spot((1540, 650)).Spot((300, 500)).Spot((1300, 500));
		riot.gap = 50;
		riot.Begin();
		Console.PrintfEx(PRINT_NONOTIFY, "VRKB7 the queue riots: 40 in the hall");
	}

	void RiotPark()
	{
		let p = h.Hero();
		riotStep = 2;
		if (riot != null) { riot.EndArena(); riot = null; }
		if (p != null) h.Put(800, -100, 270);
		riot = VrkB7Arena.Make("the car park", (336, -496), (1264, -80), 12);
		riot.Add("VrkFoeDetail", 6).Add("VrkFoeDetail", 6);
		riot.Spot((400, -450)).Spot((1200, -450)).Spot((800, -480)).Spot((450, -300)).Spot((1150, -300));
		riot.gap = 60;
		riot.Begin();
		Console.PrintfEx(PRINT_NONOTIFY, "VRKB7 the protection detail: 12 in the car park");
	}

	void RiotTick(PlayerPawn p)
	{
		if (riot == null) { if (riotStep == 1) RiotHall(); else RiotPark(); return; }
		if (riotStep == 1 && riot.horde != dyHallHorde) { dyHallHorde = riot.horde; dyNailAt = VrkHudHandler.KillsOf(p, 5); }   // DIARY (b11): a fresh start of the hall
		if (!riot.Done()) return;
		if (riotStep == 1 && riot.horde != null && riot.horde == dyHallHorde && riot.horde.killed > 0 && VrkHudHandler.KillsOf(p, 5) - dyNailAt == riot.horde.killed) VrkDiary.Award("MAP10", "nailgun");   // DIARY (b11): every one to the nail gun
		riot = null;
		if (riotStep == 1) { riotStep = 2; h.StartScene('b7_detail'); return; }
		riotStep = 3;
		Console.PrintfEx(PRINT_NONOTIFY, "VRKB7 the riot is over: on to the counter");
		h.StartScene('b7_riotdone');
	}

	// =================================================================================================== HUD
	override String Objective() const
	{
		switch (stage)
		{
		case PS_QUEUE: return StringTable.Localize("$PO_OBJ_QUEUE");
		case PS_AUTH: return StringTable.Localize("$PO_OBJ_AUTH");
		case PS_LETTER: return StringTable.Localize("$PO_OBJ_LETTER");
		case PS_NEXTDAY:
			if (riotStep == 1 && riot != null) return String.Format(StringTable.Localize("$B7_OBJ_RIOT"), riot.Left());     // B7
			if (riotStep == 2 && riot != null) return String.Format(StringTable.Localize("$B7_OBJ_DETAIL"), riot.Left());
			return StringTable.Localize("$PO_OBJ_NEXTDAY");
		case PS_DONE: return StringTable.Localize("$PO_OBJ_DONE");
		}
		return "";
	}

	override void Render(RenderEvent e, int sw, int sh)
	{
		if (aiming) { DrawAim(sw, sh); return; }
		// his number, under the objective, while he has one
		let pl = players[consoleplayer].mo;
		if (pl == null || pl.CountInv("VrkPOTicket") == 0 || stage > PS_AUTH) return;
		Font f = h.SpeechFont(sh);
		int sc = h.SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		String t = StringTable.Localize("$PO_HUD_NUMBER");
		double w = f.StringWidth(t) * sc + fh * 3.2, hh = fh * 1.6;
		double x = sw - w - fh, y = sh * 0.07;
		h.FlatBox(x, y, w, hh, true, 0.85);
		TextureID tex = TexMan.CheckForTexture("POTKA0", TexMan.Type_Any);
		if (tex.IsValid()) Screen.DrawTexture(tex, false, x + fh * 0.4, y + fh * 0.1, DTA_DestWidthF, fh * 1.5, DTA_DestHeightF, fh * 1.4, DTA_TopOffset, 0, DTA_LeftOffset, 0);
		h.SpeechText(f, x + fh * 2.4, y + (hh - fh) / 2, t, Color(255, 0xF2, 0xC8, 0x5A), 1.0, sc);
	}

	// ---- Aim the beam over the map of Canada: the arc grows from the Lower Mainland toward Ottawa while E is held.
	ui Vector2 ArcPoint(Vector2 p0, Vector2 p1, double t, double wob)
	{
		Vector2 d = p1 - p0;
		double len = d.Length();
		Vector2 n = len > 0 ? (d.y / len, -d.x / len) : (0, -1);
		if (n.y > 0) n = -n;
		Vector2 c = (p0 + p1) / 2 + n * len * 0.32;
		Vector2 q = p0 * (1 - t) * (1 - t) + c * 2 * t * (1 - t) + p1 * t * t;
		return q + n * wob * sin(t * 1500.0 + level.maptime * 25.0);
	}

	ui void DrawAim(int sw, int sh)
	{
		double px, py, pw, ph;
		ext.PictureRect(sw, sh, px, py, pw, ph);
		Screen.Dim(0, 1.0, 0, 0, sw, sh);
		TextureID tex = TexMan.CheckForTexture("VMAPCAN", TexMan.Type_Any);
		if (tex.IsValid()) Screen.DrawTexture(tex, false, px, py, DTA_DestWidthF, pw, DTA_DestHeightF, ph);
		double s = pw / 640.0;
		Font f = h.SpeechFont(sh);
		int sc = h.SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		int lm = VrkPlaces.Find("LOWERMAIN"), ot = VrkPlaces.Find("OTTAWA"), rk = VrkPlaces.Find("ROCKIES");
		Vector2 p0 = (px + VrkPlaces.Px(lm) * s, py + VrkPlaces.Py(lm) * s);
		Vector2 p1 = (px + VrkPlaces.Px(ot) * s, py + VrkPlaces.Py(ot) * s);
		Vector2 pr = (px + VrkPlaces.Px(rk) * s, py + VrkPlaces.Py(rk) * s);
		double mid = (aimLo + aimHi) / 2;
		// the target: Ottawa pulses; the Rockies are marked
		double k = 1.0 + 0.25 * sin(level.maptime * 9.0);
		Screen.Dim(0x5CA0FF, 0.35, int(p1.x - 14 * s * k), int(p1.y - 14 * s * k), int(28 * s * k), int(28 * s * k));
		h.SpeechText(f, p1.x - f.StringWidth("OTTAWA") * sc / 2, p1.y + 16 * s, "OTTAWA", Color(255, 0xFB, 0xF0, 0xD0), 1.0, sc);
		h.SpeechText(f, pr.x - f.StringWidth("ROCKIES") * sc / 2, pr.y - 22 * s, "ROCKIES", Color(255, 0xC8, 0xC0, 0xB0), 0.8, sc);
		h.SpeechText(f, p0.x - 10 * s, p0.y + 16 * s, StringTable.Localize("$VRK2_PLACE_SURREYC"), Color(255, 0xFB, 0xF0, 0xD0), 1.0, sc);
		// the beam: blue while it is in hand, pink once it is too much; a fizzle fades where it fell
		double t = clamp(aimFill / mid, 0, 1);
		bool pink = aimFill > aimHi;
		double alpha = 1.0;
		if (aimRes == 1) alpha = clamp(1.0 - aimShow / 40.0, 0, 1);
		Color c1 = pink ? Color(255, 0xFF, 0x60, 0xB0) : Color(255, 0x5C, 0xA0, 0xFF);
		Color c2 = pink ? Color(255, 0xFF, 0xA8, 0xD8) : Color(255, 0x90, 0xC8, 0xFF);
		double wide = pink ? 1.6 : 1.0;
		if (t > 0)
		{
			Vector2 prev = ArcPoint(p0, p1, 0, 1.2 * s);
			int n = 48;
			for (int i = 1; i <= n; i++)
			{
				double tk = min(t, i / double(n));
				Vector2 q = ArcPoint(p0, p1, tk, (pink ? 3.0 : 1.2) * s);
				Screen.DrawThickLine(prev.x, prev.y, q.x, q.y, 16 * s * wide, c1, int(60 * alpha));
				Screen.DrawThickLine(prev.x, prev.y, q.x, q.y, 8 * s * wide, c2, int(150 * alpha));
				Screen.DrawThickLine(prev.x, prev.y, q.x, q.y, 2.5 * s, Color(255, 0xFF, 0xFF, 0xFF), int(255 * alpha));
				prev = q;
				if (tk >= t) break;
			}
		}
		if (pink) Screen.Dim(0xFF3090, 0.10 + 0.08 * sin(level.maptime * 20.0), 0, 0, sw, sh);
		// the gauge: grey, the blue window, pink past the line; the white fill
		double bw = pw * 0.62, bh = fh * 1.2;
		double bx = px + (pw - bw) / 2, by = py + ph * 0.80;
		h.FlatBox(bx - fh, by - fh * 2.1, bw + fh * 2, bh + fh * 4.0, true, 0.92);
		String title = StringTable.Localize("$PO_AIM_TITLE");
		h.SpeechText(f, bx + (bw - f.StringWidth(title) * sc) / 2, by - fh * 1.6, title, Color(255, 0xF2, 0xC8, 0x5A), 1.0, sc);
		Screen.Dim(0x2A2E3A, 1.0, int(bx), int(by), int(bw), int(bh));
		Screen.Dim(0x4A90FF, 1.0, int(bx + bw * aimLo), int(by), int(bw * (aimHi - aimLo)), int(bh));
		Screen.Dim(0xD04090, 1.0, int(bx + bw * aimHi), int(by), int(bw * (1 - aimHi)), int(bh));
		Screen.Dim(0xF4EAD2, 0.95, int(bx), int(by + bh * 0.3), int(bw * min(aimFill, 1.0)), int(bh * 0.4));
		String hint = StringTable.Localize(aimRes < 0 ? "$PO_AIM_HINT" : (aimRes == 2 ? "$PO_AIM_GOOD" : (aimRes == 1 ? "$PO_AIM_FIZZLE" : "$PO_AIM_PINK")));
		Color hc = aimRes < 0 ? Color(255, 0x8A, 0x9A, 0xC8) : (aimRes == 2 ? Color(255, 0x90, 0xC8, 0xFF) : Color(255, 0xFF, 0xA8, 0xD8));
		h.SpeechText(f, bx + (bw - f.StringWidth(hint) * sc) / 2, by + bh + fh * 0.6, hint, hc, 1.0, sc);
	}

	override String RoomName(Vector2 at) const
	{
		double x = at.x, y = at.y;
		if (y < -64) return "Plaza";
		if (y < 0) return "Entrance";
		if (y < 704) return (x >= 448 && x <= 608 && y >= 288 && y <= 448) ? "Planter" : "Concourse";
		if (y < 720) return "Doorway";
		if (y < 1072) return "Office";
		if (y < 1096) return "Counter";
		return "Clerks";
	}

	// =================================================================================================== cheats menu
	override void Skip(int k)
	{
		if (h.scActive) h.SkipScene();
		RunPOTest(k);
	}

	// =================================================================================================== test harness
	// po_scene N from the address (+set po_scene N), with vrk_autoadv / vrk_hold / vrk_pick, po_step, po_aim:
	//   1 the queue from the concourse          2 pushing in (the clerk, the guard, the walk back)
	//   3 the ticket machine                    4 the plaque   5 the leaflets   6 the photograph: the Letter
	//   7 Aim the beam alone (po_aim 3 + po_step: the fill held at po_step percent, for pictures)
	//   8 the next day, in the plaza            9 the counter, the next day     12 the beam scene (po_step = result)
	//  10 the whole level, scripted (needs vrk_autoadv; po_aim picks the beam result, default 2)
	//  11 hitting someone in the queue
	void RunPOTest(int n)
	{
		let p = h.Hero();
		int stp = CVar.FindCVar("po_step").GetInt();
		Console.PrintfEx(PRINT_NONOTIFY, "VRKPO running test scene %d", n);
		switch (n)
		{
		case 1: SetStage(PS_QUEUE); h.Put(820, 120, 100); break;
		case 2: SetStage(PS_QUEUE); h.Put(900, 1010, 90); break;
		case 3: SetStage(PS_QUEUE); h.Put(860, 690, 90); TalkTo(machine); break;
		case 4: SetStage(PS_AUTH); h.Put(1016, 640, 90); TalkTo(plaque); break;
		case 5: SetStage(PS_AUTH); h.Put(600, 880, 180); TalkTo(leaflets); break;
		case 6: SetStage(PS_AUTH); h.Put(880, 900, 90); TalkTo(photo); break;
		case 7: SetStage(PS_LETTER); ext.SetChoice("aimq", clamp(stp / 1000, 0, 2)); AimStart(); break;
		case 8: SetStage(PS_LETTER); NextDay(); if (stp == 1) h.Put(1060, 650, 180); if (stp == 2) h.Put(920, 556, 90); break;
		case 9: SetStage(PS_LETTER); NextDay(); h.Put(800, 1020, 90); TalkTo(clerk); break;
		case 10: frStep = 0; frWait = 30; if (p && p.player) p.player.cheats |= CF_GODMODE; SetStage(PS_ARRIVE); h.StartScene('po_arrive'); break;
		case 11:
		{
			SetStage(PS_QUEUE);
			let q = h.FindClass("VrkPOQueuer");
			if (q != null) { h.Put(q.pos.x + 60, q.pos.y, 180); q.DamageMobj(null, p, 10, 'Melee'); }
			break;
		}
		case 30:   // B7: the riot (the hall, then the car park); b7_auto 1 or dp_bot 1 to fight it, po_step 1 the car park alone
			SetStage(PS_LETTER); NextDay(); SetStage(PS_NEXTDAY);
			if (p && p.player) p.player.cheats |= CF_GODMODE;
			if (stp == 1) { riotStep = 2; h.StartScene('b7_detail'); } else h.StartScene('b7_riot');
			break;
		case 14:   // PT4: the next day, walked up to the counter like a player (no TalkTo): does anything happen?
			SetStage(PS_LETTER); NextDay(); h.Put(800, 1040, 90);
			break;
		case 12: SetStage(PS_LETTER); ext.SetChoice("beam", clamp(stp, 0, 2)); h.StartScene('po_beam'); break;
		case 13:
		{
			// one scene at one step, for pictures: po_step = scene * 100 + step (vrk_hold 1 keeps it there);
			// scenes 0 arrive, 1 push in, 2 the photograph and the Letter, 3 the beam (beam = po_aim), 4 the counter
			static const Name scn[] = { 'po_arrive', 'po_pushin', 'po_photo', 'po_beam', 'po_counter' };
			int k = clamp(stp / 100, 0, 4);
			if (k >= 3) { SetStage(PS_LETTER); ext.SetChoice("beam", clamp(CVar.FindCVar("po_aim").GetInt(), 0, 2)); }
			if (k == 4) NextDay();
			if (k == 1) h.Put(900, 1010, 90);
			if (k == 2) { SetStage(PS_AUTH); h.Put(880, 900, 90); }
			h.StartScene(scn[k], stp % 100);
			break;
		}
		}
	}

	override void EveryTick()
	{
		if (poTest <= 0) return;
		tt++;
		if (tt == 3) RunPOTest(poTest);
		if (poTest == 10 && tt > 3) FullRun(h.Hero());
		if (poTest == 14 && tt > 3 && tt % 70 == 0)
		{
			let p = h.Hero();
			Actor tk = p != null ? Talkable(p) : null;
			Console.PrintfEx(PRINT_NONOTIFY, "VRKPO counter test t %d: stage %d scene %d (%s) talkable %s sight to clerk %d dist %.0f at %.0f,%.0f", tt / 35, stage, h.scActive, h.scId,
				tk != null ? tk.GetTag() : "none", (p != null && clerk != null) ? p.CheckSight(clerk) : -1, (p != null && clerk != null) ? p.Distance2D(clerk) : -1, p ? p.pos.x : 0, p ? p.pos.y : 0);
		}
		if (h.scActive && tt % 175 == 0)
			Console.PrintfEx(PRINT_NONOTIFY, "VRKPO scene %s mode %d step %d/%d; map cur %d here %d state %d", h.scId, h.scMode, h.scPos, h.sc.Size(),
				ext.mapCur, ext.mapHere, ext.mapCur >= 0 ? ext.PlaceState(ext.mapCur) : -9);
	}

	bool Quiet() { return !h.scActive && !h.NarBusy() && h.narQueue.Size() == 0 && !walking && !aiming; }

	void FrNext(int wait = 20)
	{
		frStep++;
		frWait = wait;
		Console.PrintfEx(PRINT_NONOTIFY, "VRKPORUN step %d stage %d", frStep, stage);
	}

	void FullRun(PlayerPawn p)
	{
		if (p == null || h.scActive) return;
		if (frWait > 0) { frWait--; return; }
		switch (frStep)
		{
		case 0: if (stage == PS_QUEUE && Quiet()) { h.Put(900, 1010, 90); FrNext(); } break;                     // push in
		case 1: if (stage == PS_AUTH && Quiet()) { h.Put(860, 690, 90); TalkTo(machine); FrNext(); } break;     // a number
		case 2: if (Quiet()) { h.Put(1016, 640, 90); TalkTo(plaque); FrNext(); } break;
		case 3: if (Quiet()) { h.Put(600, 880, 180); TalkTo(leaflets); FrNext(); } break;
		case 4: if (Quiet()) { h.Put(880, 900, 90); TalkTo(photo); FrNext(); } break;                           // the Letter
		case 5: if (stage == PS_NEXTDAY && riotStep != 1 && riotStep != 2 && Quiet()) {   // B7: after the riot
			 h.Put(800, 1020, 90); TalkTo(clerk); FrNext(); } break;
		case 6: if (stage == PS_DONE && Quiet()) { Console.PrintfEx(PRINT_NONOTIFY, "VRKPORUN finished: the Passport Office done, beam %d", ext.Choice("beam")); FrNext(99999); } break;
		}
	}
}
