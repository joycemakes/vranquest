// On Air (MAP09), act three: the mission. The show is over, the building has noticed the password reset, and Vran has
// to get Lexie and Rikki out of the Foundry and across the City to the bus stop. Five places, each needing Rikki's
// hack or Lexie's Broadcast as well as his fists:
//   1 the lift stops between floors: she restarts it (three stages) while security comes down the shaft stairs;
//   2 the camera corridor: each camera watches the stretch beyond it; walk into a live one and guards come; she
//     turns them away one at a time;
//   3 the turnstile hall: three locks, security converging from both sides (the Broadcast sends them home);
//   4 the car park: hockey dads at a tailgate, the barrier (a short hack, then one press stops the arm: VrkMini Stop);
//   5 the street: the listeners want a word with the podcaster (the Broadcast, again: a new place), then the bus stop.
// Lexie and Rikki are never hurt and never knocked out. Whoever gets to one of them stands in her way and has a word:
// she stops walking and the bar HELD UP empties; if it empties, security walks everybody back to the last safe point
// (the start of that place), very politely, and nobody is blamed. Everything scales with the game's five difficulties.
// Harness: +set oa_scene 30 (from the sign-off), 31 the studio after the alarm, 32..36 each place, 37 walked back.

extend class VrkOALevel
{
	const FIGHT_M = 920;         // + the place (1..5): those who came for it
	const SP_M_SAFE = 100;       // + the place: where the party arrives (the safe point)
	const SP_M_FROM = 110;       // + the place: where security comes from
	const SP_BUS_AUDREY = 106;
	const K_M_LIFT = 51;
	const K_CAM1 = 61;
	const K_TURN = 71;
	const K_BARRIER = 81;
	const TAG_F4LIFT = 26;
	const TAG_BARRIER = 29;
	const TAG_ZONE1 = 71;

	double escort;               // 100..0: how much more holding up the two of them will take
	int escortClear;             // tics since anybody was in their way
	int escortLine;
	int walkTics;                // modal 7: being walked back
	int walks;
	int mWave;                   // tics to the next arrival
	int mSpawned;                // how many have come to this place
	int mKO;                     // how many of them are out of it
	bool mStarted;               // the pressure is on
	bool mHinted;
	int camWait[3];
	bool camOff[3];
	int camSeen;
	int barrierDue;
	bool barrierOpen;
	int streetLine;
	String testWhere;
	int mNote;                   // a short note on screen
	int corridorDown;            // the corridor on four: how many of security are out of it
	bool beamDone;               // the third camera: the Mind Beam, once (Aim the beam)
	int hallGrace;               // tics before the hall's security starts coming (a good beam buys time)
	String mNoteKey;

	static int MSk(int a, int b, int c, int d, int e)
	{
		int sk = Skill();
		return sk == 0 ? a : (sk == 1 ? b : (sk == 2 ? c : (sk == 3 ? d : e)));
	}

	clearscope int Place() const { return stage - ST_M_ALARM; }      // 0 the studio, 1..5

	// =================================================================================================================
	// starting it: the alarm, straight after the sign-off
	// =================================================================================================================
	void MissionBegin()
	{
		modal = 0;
		Level.SetFrozen(false);
		stage = ST_M_ALARM;
		escort = 100;
		Music("VRBOSS");
		let hh = VrkHandler.Get();
		if (hh != null) hh.HideHands(false);
		if (lexie != null) lexie.Follow();
		if (rikki != null) rikki.Follow();
		StartScene('oa_alarm');
	}

	// Audrey is not in this level (playtest four): nothing to do. Kept so the calls read as they did.
	void AudreyAhead() {}

	void MissionEvent(String ev)
	{
		let p = Hero();
		let h = VrkHandler.Get();
		if (ev == "alarm")
		{
			if (p != null) { VrkAtmosphere.Impact(p,2,30); p.A_StartSound("misc/chat", CHAN_AUTO, CHANF_UI, 0.6); }
			if (h != null) h.flashTics = 20;
		}
		else if (ev == "jolt")
		{
			if (p != null) { VrkAtmosphere.Impact(p,4,25); p.A_StartSound("plats/pt1_stop", CHAN_AUTO, CHANF_UI, 0.7); }
		}
	}

	bool MissionSceneEnded(Name id)
	{
		let h = VrkHandler.Get();
		let p = Hero();
		if (id == 'oa_alarm')
		{
			CorridorGuards();
			Door_Open(24, 32);                        // the studio door stands open from now on: the fight starts at it
			Door_Open(TAG_F4LIFT, 16);
			QuizFood();
			Checkpoint();
			return true;
		}
		if (id == 'oa_m_beam')
		{
			// 2 in the blue: the camera burns out, and the turnstile hall gets twenty quiet seconds; 1 it fizzles, but
			// the camera is dark; 0 too much, it goes off like a flashbulb: dark as well, and security saw the flash
			int r = 2;                                   // it just happens (see the scene); with the web page: h.miniResult
			let k = Keypad(K_CAM1 + 2);
			if (k != null && !k.done) k.Complete(rikki);
			if (r >= 2) { hallGrace = 35 * 20; mNoteKey = "$OA_BEAM_GOOD"; mNote = 80; }
			else if (r == 1) { mNoteKey = "$OA_BEAM_FAIR"; mNote = 80; }
			else
			{
				mNoteKey = "$OA_BEAM_MISS"; mNote = 80;
				if (p != null && p.health > 8) p.DamageMobj(null, null, 4, 'Melee');          // the nosebleed
				int got = 0;
				for (int i = 0; i < MSk(2, 2, 3, 3, 4) && MobsAlive() < 8; i++) if (SpawnMob(WaveClass(mSpawned + i), SP_M_FROM + Place(), mSpawned + i)) got++;
				mSpawned += got;
			}
			if (h != null) h.flashTics = 20;
			Console.PrintfEx(PRINT_NONOTIFY, "OADBG the beam at the camera: %s", r >= 2 ? "good (the hall is quiet for twenty seconds)" : (r == 1 ? "fair" : "miss (security saw the flash)"));
			return true;
		}
		if (id == 'oa_m_barrier')
		{
			// the arm was the kit's Stop (one press: all the way up, half way, or on his head): a timing game, taken
			// out (the rule of 2 December). It goes all the way up
			int r = 2;
			Door_Open(TAG_BARRIER, r >= 2 ? 32 : 12);
			barrierOpen = true;
			if (h != null)
			{
				h.barkCooldown = 0;
				if (r >= 2) h.VranSay("$OA_A_FASHION_PAT");                 // And bingo, bang out Bob's your uncle.
				else if (r == 0)
				{
					if (p != null && p.health > 12) p.DamageMobj(null, null, 5, 'Melee');
					if (p != null) VrkAtmosphere.Impact(p,3,12);
					mNoteKey = "$OA_CLONG"; mNote = 50;
					h.VranSay("$OA_V_HEAD");                               // Get your head in the game, kid.
				}
			}
			Console.PrintfEx(PRINT_NONOTIFY, "OADBG barrier arm: %s", r >= 2 ? "good" : (r == 1 ? "fair" : "miss (on his head)"));
			return true;
		}
		return id == 'oa_m_lift' || id == 'oa_m_cams' || id == 'oa_m_hall' || id == 'oa_m_park' || id == 'oa_m_street';
	}

	// the fourth-floor corridor, between the studio and the lift: two to four of security, standing in it, one in
	// two with a gun (playtest four: nobody was to be seen there). Those already dealt with do not come back.
	void CorridorGuards()
	{
		int want = MSk(2, 3, 4, 5, 7) - corridorDown;           // the Doom pass: a running gunfight from the studio door on
		int got = 0;
		for (int i = corridorDown; i < corridorDown + want; i++)
			if (SpawnMob(i % 3 == 1 ? "VrkOASecurityGun" : "VrkOASecurity", SP_M_FROM, i, false)) got++;
		Console.PrintfEx(PRINT_NONOTIFY, "OADBG corridor: %d of security (%d already out of it)", got, corridorDown);
	}

	// =================================================================================================================
	// arriving at a place (after the ride): its numbers by difficulty, its scene
	// =================================================================================================================
	void MissionArrive(int st)
	{
		escort = 100; escortClear = 0;
		mSpawned = 0; mKO = 0; mStarted = false; mWave = 0; mHinted = false;
		ClearMobs(0);
		AudreyAhead();
		if (st == ST_M_LIFT)
		{
			let k = Keypad(K_M_LIFT);
			if (k != null) { k.args[1] = MSk(12, 14, 16, 18, 21); k.workLine = "$OA_RIK_JOSTLE2"; }
			StartScene('oa_m_lift');
		}
		else if (st == ST_M_CAMS)
		{
			for (int i = 0; i < 3; i++)
			{
				let k = Keypad(K_CAM1 + i);
				if (k != null) { k.args[1] = MSk(4, 5, 5, 6, 7); k.converge = false; k.doneLine = "-"; }
			}
			StartScene('oa_m_cams');
		}
		else if (st == ST_M_HALL)
		{
			let k = Keypad(K_TURN);
			if (k != null) { k.args[1] = MSk(15, 18, 18, 21, 24); k.workLine = "$OA_RIK_WORK3"; }
			StartScene('oa_m_hall');
		}
		else if (st == ST_M_PARK)
		{
			Music("VRMAP01");
			let k = Keypad(K_BARRIER);
			if (k != null) { k.args[0] = 0; k.args[1] = MSk(8, 9, 10, 11, 12); k.doneLine = "-"; }
			TrimPlaced("VrkOAHockeyDad", MSk(3, 4, 5, 6, 7), rikki);
			StartScene('oa_m_park');
		}
		else if (st == ST_M_STREET)
		{
			if (lexie != null) lexie.broadcastUsed = false;            // a new place: the Broadcast is hers again
			TrimPlaced("VrkOAFan", MSk(8, 10, 12, 14, 16), lexie);
			StartScene('oa_m_street');
		}
		Console.PrintfEx(PRINT_NONOTIFY, "OADBG mission: arrived at place %d (stage %d), skill %d", st - ST_M_ALARM, st, Skill());
	}

	// the people placed in the map for a place: keep so many (by difficulty); who they have a word with
	void TrimPlaced(Class<Actor> cls, int keep, Actor mark)
	{
		Array<Actor> all;
		let it = ThinkerIterator.Create(cls);
		Actor a;
		while ((a = Actor(it.Next())) != null) all.Push(a);
		for (int i = 0; i < all.Size(); i++)
		{
			let m = VrkOAMob(all[i]);
			if (i >= keep) { all[i].ClearCounters(); all[i].Destroy(); continue; }
			if (m != null && (cls == "VrkOAFan" || i % 3 == 2)) m.mark = mark;
		}
	}

	// =================================================================================================================
	// every tic
	// =================================================================================================================
	void MissionTick(PlayerPawn p, VrkHandler h)
	{
		if (mNote > 0) mNote--;
		EscortTick(p, h);
		if (modal != 0) return;
		switch (stage)
		{
		case ST_M_ALARM:
			if (InRect(p, 4500, 412, 4596, 508)) { if (PartyReady(p)) Ride(208, 1796, 0, ST_M_LIFT); }
			break;
		case ST_M_LIFT:
			if (!VrkOAHandler.Hacked(K_M_LIFT)) WaveTick(p, MSk(8, 10, 12, 14, 18), MSk(5, 4, 4, 3, 3), MSk(4, 5, 6, 7, 8));
			else if (InRect(p, 96, 1700, 320, 1892)) { if (PartyReady(p)) Ride(1052, 1796, 0, ST_M_CAMS); }
			break;
		case ST_M_CAMS:
			CamTick(p, h);
			if (InRect(p, 2716, 1748, 2812, 1844)) { if (PartyReady(p)) Ride(2952, 1850, 0, ST_M_HALL); }
			break;
		case ST_M_HALL:
			if (hallGrace > 0) hallGrace--;
			if (!mStarted && p.pos.x > 3130 && hallGrace <= 0) { mStarted = true; mWave = 35; }
			if (!VrkOAHandler.Hacked(K_TURN)) WaveTick(p, MSk(12, 14, 16, 20, 24), MSk(4, 4, 3, 3, 3), MSk(6, 7, 8, 9, 10));
			if (!mHinted && lexie != null && lexie.CanBroadcast() && MobsAlive() >= 3)
			{
				mHinted = true;
				SayLine("$OA_LEX_HINT", lexie);
			}
			if (InRect(p, 3580, 1700, 3700, 2000)) { if (PartyReady(p)) Ride(3952, 1950, 0, ST_M_PARK); }
			break;
		case ST_M_PARK:
			if (barrierDue > 0 && --barrierDue == 0) StartScene('oa_m_barrier');
			if (InRect(p, 5080, 1850, 5200, 2050)) { if (PartyReady(p)) Ride(5460, 1828, 0, ST_M_STREET); }
			break;
		case ST_M_STREET:
			if (streetLine > 0 && --streetLine == 0 && lexie != null) SayLine("$OA_LEX_B4", lexie);
			if (!mHinted && lexie != null && lexie.CanBroadcast() && lexie.heldTics > 0)
			{
				mHinted = true;
				SayLine("$OA_LEX_HINT", lexie);
			}
			Actor bus = BusStop();
			if (bus != null && p.Distance2D(bus) < 150)
			{
				if (PartyReady(p)) { stage = ST_HOME; Music("VREND"); StartScene('oa_end'); }
			}
			break;
		}
	}

	Actor BusStop()
	{
		let it = ThinkerIterator.Create("VrkBusStop");
		Actor a;
		while ((a = Actor(it.Next())) != null) if (a.pos.y > 1500) return a;
		return null;
	}

	// both of them beside him and free to move: nobody is left behind (the mission slows; it never leaves them)
	bool PartyReady(PlayerPawn p)
	{
		bool ok = true;
		if (lexie != null && (lexie.heldTics > 0 || lexie.Distance2D(p) > 420)) ok = false;
		if (rikki != null && (rikki.heldTics > 0 || rikki.Busy() || rikki.Distance2D(p) > 420)) ok = false;
		if (ok) { partyWait = 0; return true; }
		mNoteKey = "$OA_M_WAIT"; mNote = 20;
		// playtest five: never stranded. Four seconds at a way out and whoever is not being held up is brought to him
		// (Rikki leaves whatever she was on: at a way out nothing she could be doing is needed any more); twenty
		// seconds and they are brought whoever is in their way
		partyWait++;
		bool force = partyWait > 35 * 20;
		if (partyWait > 35 * 4)
		{
			if (rikki != null && (force || rikki.heldTics <= 0) && (rikki.Busy() || rikki.Distance2D(p) > 420)) { rikki.CancelHack(); rikki.heldTics = 0; rikki.BringTo(p); }
			if (lexie != null && (force || lexie.heldTics <= 0) && lexie.Distance2D(p) > 420) { lexie.heldTics = 0; lexie.BringTo(p); }
			if (force) { if (lexie != null) lexie.heldTics = 0; if (rikki != null) rikki.heldTics = 0; partyWait = 0; VrkWatch.Say("onair: the party was brought to the way out"); return true; }
		}
		return false;
	}

	int MobsAlive()
	{
		int n = 0;
		let it = ThinkerIterator.Create("VrkOAMob");
		VrkOAMob c;
		while ((c = VrkOAMob(it.Next())) != null) if (c.health > 0 && !c.bFriendly && c.fight == FIGHT_M + Place()) n++;
		return n;
	}

	// security arriving one at a time while the pressure is on: so many in all, so often, so many at once
	void WaveTick(PlayerPawn p, int total, int everySecs, int atOnce)
	{
		if (!mStarted || mSpawned >= total) return;
		if (--mWave > 0) return;
		if (MobsAlive() >= atOnce) { mWave = 35; return; }
		int group = MSk(1, 2, 2, 3, 3), got = 0;
		for (int i = 0; i < group && mSpawned < total && MobsAlive() < atOnce; i++)
			if (SpawnMob(WaveClass(mSpawned), SP_M_FROM + Place(), mSpawned + i * 2)) { mSpawned++; got++; }
		mWave = got > 0 ? everySecs * 35 * got : 12;
	}

	// which of security comes n-th: one in three carries a gun on the two easiest settings, every other one above that
	static Class<Actor> WaveClass(int n)
	{
		int every = MSk(3, 3, 2, 2, 2);
		return (n % every == every - 1) ? "VrkOASecurityGun" : "VrkOASecurity";
	}

	bool SpawnMob(Class<Actor> cls, int spotKind, int n, bool chase = true)
	{
		let h = VrkHandler.Get();
		let p = Hero();
		int cnt = h != null ? h.CountSpots(spotKind) : 0;
		if (cnt == 0 || p == null) return false;
		Actor s = h.FindSpot(spotKind, n % cnt);
		let m = VrkOAMob(Actor.Spawn(cls, s.pos));
		if (m == null) return false;
		if (!m.TestMobjLocation()) { m.ClearCounters(); m.Destroy(); return false; }
		m.angle = s.angle;
		m.fight = FIGHT_M + Place();
		// every other one goes to have a word with one of the two of them (never the ones with guns)
		if (n % 2 == 1 && !(m is "VrkOASecurityGun") && spotKind != SP_M_FROM) { if (n % 4 == 1 && rikki != null) m.mark = rikki; else m.mark = lexie; }
		if (chase) { m.target = p; m.SetStateLabel("See"); }
		return true;
	}

	// those who came for this place (or for any, with 0) go back where they came from
	void ClearMobs(int place)
	{
		Array<Actor> gone;
		let it = ThinkerIterator.Create("VrkOAMob");
		VrkOAMob c;
		while ((c = VrkOAMob(it.Next())) != null)
			if (c.fight >= FIGHT_M && c.fight <= FIGHT_M + 9 && (place == 0 || c.fight == FIGHT_M + place)) gone.Push(c);
		for (int i = 0; i < gone.Size(); i++) { gone[i].ClearCounters(); gone[i].Destroy(); }
	}

	// ---- held up: anybody of the crowd standing in the way of Lexie or Rikki
	void EscortTick(PlayerPawn p, VrkHandler h)
	{
		if (escortLine > 0) escortLine--;
		if (stage == ST_M_ALARM || modal != 0 || h.SceneOpen()) return;
		int on = 0;
		bool onLexie = false;
		let it = ThinkerIterator.Create("VrkOAMob");
		VrkOAMob c;
		while ((c = VrkOAMob(it.Next())) != null)
		{
			if (c.health <= 0 || c.bFriendly || c.bDormant) continue;
			if (lexie != null && lexie.Escortable() && c.Distance2D(lexie) < c.radius + lexie.radius + 34) { on++; lexie.heldTics = 12; onLexie = true; }
			else if (rikki != null && rikki.Escortable() && c.Distance2D(rikki) < c.radius + rikki.radius + 34) { on++; rikki.heldTics = 12; }
		}
		if (on > 0)
		{
			// the Doom pass: three times as many come, so the bar is three times as patient. One of them in the way: about
			// 29 s on the easiest setting to 11 s on the hardest; four or more: a little under half that
			static const double drain[] = { 0.10, 0.13, 0.16, 0.20, 0.26 };
			escort -= drain[Skill()] * (1.0 + 0.25 * (min(on, 4) - 1));
			escortClear = 0;
			// her own words for it (real, from the podcast)
			if (onLexie && escortLine <= 0) { escortLine = 35 * 10; SayLine(random(0, 1) ? "$OA_U_2" : "$OA_U_3", lexie); }
		}
		else if (++escortClear > 35) escort = min(100.0, escort + 0.30);      // a second of peace and it starts coming back
		if (escort <= 0) WalkBack();
	}

	// ---- walked back: never a game over, never anybody's fault
	void WalkBack()
	{
		modal = 7;
		walkTics = 0;
		walks++;
		escort = 0;
		Level.SetFrozen(true);
		Console.PrintfEx(PRINT_NONOTIFY, "OADBG walked back to the safe point of place %d (time %d)", Place(), walks);
	}

	void WalkTick()
	{
		walkTics++;
		if (walkTics == 30) MissionReset(true);
		if (walkTics >= 35 * 5 || (usePressed && walkTics > 60))
		{
			modal = 0;
			Level.SetFrozen(false);
			let h = VrkHandler.Get();
			if (h != null) h.Narrate("OA_WALKED");
			Failed();                    // playtest five: the third time at the same place lets him through
		}
	}

	// the place as it was when they arrived (those knocked out stay out of it): after being walked back, or after
	// Vran himself was knocked out and put back at the checkpoint
	void MissionReset(bool walked)
	{
		let p = Hero();
		int place = Place();
		ClearMobs(place);
		mSpawned = mKO;
		mWave = 35 * 3;
		if (stage == ST_M_LIFT) mStarted = false;                // until she starts on the panel again
		for (int i = 0; i < 3; i++) camWait[i] = 0;
		// those placed in the map go back to where they stood
		let it = ThinkerIterator.Create("VrkOAMob");
		VrkOAMob c;
		while ((c = VrkOAMob(it.Next())) != null)
		{
			if (c.fight != 0 || c.health <= 0 || c.bFriendly) continue;
			c.target = null;
			c.SetOrigin(c.SpawnPoint, false);
			c.SetStateLabel("Spawn");
		}
		if (rikki != null) { rikki.CancelHack(); rikki.heldTics = 0; }
		if (lexie != null) lexie.heldTics = 0;
		escort = 100;
		escortClear = 0;
		if (walked && p != null)
		{
			Actor s = place >= 1 ? Spot(SP_M_SAFE + place) : Spot(SP_SEAT_VRAN);
			if (s != null) Put(s.pos.x, s.pos.y, s.angle);
			p.vel = (0, 0, 0);
		}
		Gather();
		if (stage == ST_M_ALARM) { CorridorGuards(); Door_Open(24, 32); }
	}

	// MAP09's places sit side by side in the map: the Broadcast is for the people of the place they are in
	bool BroadcastReaches(Actor c)
	{
		if (c is "VrkOAHockeyDad") return stage == ST_M_PARK;
		if (c is "VrkOAFan") return stage == ST_M_STREET;
		return true;
	}

	void MissionKnockedOut(VrkCrowd c)
	{
		if (c != null && c.fight == FIGHT_M + Place()) { mKO++; if (stage == ST_M_ALARM) corridorDown++; }
	}

	// ---- the cameras: each watches the stretch beyond it until Rikki has turned it away
	void CamTick(PlayerPawn p, VrkHandler h)
	{
		// the third camera is on its own circuit: Rikki cannot turn it. Vran looks at it, hard: the level's one story
		// beam, played as Aim the beam (DESIGN_COMBAT.md, 5). It starts as he comes up to it with the first two dark.
		if (!beamDone && camOff[0] && camOff[1] && !camOff[2] && p.pos.x > 2140 && p.pos.x < 2270 && !(rikki != null && rikki.Busy()))
		{
			beamDone = true;
			StartScene('oa_m_beam');
			return;
		}
		static const double zx[] = { 1480, 1730, 1880, 2130, 2280, 2480 };
		for (int i = 0; i < 3; i++)
		{
			if (camWait[i] > 0) camWait[i]--;
			if (!camOff[i] && VrkOAHandler.Hacked(K_CAM1 + i))
			{
				camOff[i] = true;
				let it = level.CreateSectorTagIterator(TAG_ZONE1 + i);
				int si;
				while ((si = it.Next()) >= 0) { level.sectors[si].SetLightLevel(128); level.sectors[si].SetColor(0xFFB4A4); }
			}
			if (camOff[i] || camWait[i] > 0) continue;
			if (p.pos.x > zx[i * 2] && p.pos.x < zx[i * 2 + 1])
			{
				camWait[i] = 35 * 12;
				camSeen++;
				mNoteKey = "$OA_M_SEEN"; mNote = 70;
				h.flashTics = 8;
				int n = MSk(2, 3, 3, 4, 5);
				int got = 0;
				for (int k = 0; k < n && MobsAlive() < 8; k++) if (SpawnMob("VrkOASecurityGun", SP_M_FROM + Place(), mSpawned + k)) got++;   // playtest five: across a red strip brings a squad with guns
				mSpawned += got;
				h.barkCooldown = 0;
				h.Bark("$OA_SEC_SEEN", true);
				Console.PrintfEx(PRINT_NONOTIFY, "OADBG seen by camera %d: %d guards", i + 1, got);
			}
		}
	}

	// ---- what the hack and the Broadcast mean here
	void MissionNotify(Name ev, Actor a, int n)
	{
		if (stage < ST_M_ALARM || stage > ST_M_STREET) return;
		if (ev == 'hackstart' && a != null && (a.args[4] == K_M_LIFT || a.args[4] == K_TURN) && !mStarted)
		{
			mStarted = true;
			mWave = 35 * 3;
		}
		if (ev == 'hacked' && a != null && a.args[4] == K_BARRIER) barrierDue = 25;
		if (ev == 'broadcast')
		{
			mSpawned = 999;                                        // nobody else comes: they heard it too
			if (stage == ST_M_STREET) streetLine = 35 * 4;
		}
	}

	clearscope String MissionObjective() const
	{
		switch (stage)
		{
		case ST_M_ALARM: return StringTable.Localize("$OA_OBJ_M_ALARM");
		case ST_M_LIFT: return StringTable.Localize(VrkOAHandler.HackedUI(K_M_LIFT) ? "$OA_OBJ_M_LIFT2" : "$OA_OBJ_M_LIFT1");
		case ST_M_CAMS:
		{
			int n = 0;
			for (int i = 0; i < 3; i++) if (camOff[i]) n++;
			return String.Format(StringTable.Localize("$OA_OBJ_M_CAMS"), n);
		}
		case ST_M_HALL: return StringTable.Localize(VrkOAHandler.HackedUI(K_TURN) ? "$OA_OBJ_M_HALL2" : "$OA_OBJ_M_HALL1");
		case ST_M_PARK: return StringTable.Localize(barrierOpen ? "$OA_OBJ_M_PARK2" : "$OA_OBJ_M_PARK1");
		case ST_M_STREET: return StringTable.Localize("$OA_OBJ_M_STREET");
		}
		return "";
	}

	// =================================================================================================================
	// drawing: the HELD UP bar, notes, the walk back
	// =================================================================================================================
	ui void DrawMission(int sw, int sh)
	{
		Font f = OAFont();
		int sc = OAScale(sh);
		double fh = f.GetHeight() * sc;
		if (stage > ST_M_ALARM)
		{
			String t = StringTable.Localize("$OA_M_BAR");
			double w = sw * 0.26, x = (sw - w) / 2, y = sh * 0.035, bh = max(6, fh * 0.6);
			bool held = (lexie != null && lexie.heldTics > 0) || (rikki != null && rikki.heldTics > 0 && !rikki.Busy()) || escortClear == 0;
			// dev23: the drawn security-tape bar (UI_METERS tape_empty / tape_full) when it is in the build
			bool pic = VrkUiPic.Has("UIMTP0") && VrkUiPic.Has("UIMTP1");
			double mh = pic ? min(w / VrkUiPic.Aspect("UIMTP0"), fh * 2.2) : 0;
			Box(x - fh * 0.5, y - fh * 0.3, w + fh, pic ? fh * 1.6 + mh : fh * 2.6, true, 0.8);
			Text(f, x, y, t, Color(255, 0xF2, 0xC8, 0x5A), 1.0, sc);
			if (held && escort < 100 && (level.maptime / 8) % 2 == 0)
			{
				String hu = StringTable.Localize("$OA_M_HELD");
				Text(f, x + w - f.StringWidth(hu) * sc, y, hu, Color(255, 0xFF, 0x70, 0x70), 1.0, sc);
			}
			if (pic) { double mw = mh * VrkUiPic.Aspect("UIMTP0"); VrkUiPic.Meter("UIMTP0", "UIMTP1", x + (w - mw) / 2, y + fh * 1.2, mw, mh, clamp(escort, 0, 100) / 100.0); }
			else Screen.Dim(0x281838, 1.0, int(x), int(y + fh * 1.3), int(w), int(bh));
			if (!pic) Screen.Dim(escort > 35 ? 0x70C8F0 : 0xE05050, 1.0, int(x), int(y + fh * 1.3), int(w * clamp(escort, 0, 100) / 100.0), int(bh));
		}
		if (mNote > 0 && mNoteKey.Length() > 0)
		{
			String n = StringTable.Localize(mNoteKey);
			double w = f.StringWidth(n) * sc + fh * 1.2, hh = floor(fh * 1.3);
			double x = floor((sw - w) / 2), y = floor(sh * 0.48);
			Box(x, y, w, hh, true, 0.9);
			Text(f, x + fh * 0.6, y + (hh - fh) / 2, n, Color(255, 0xFF, 0x90, 0x80), 1.0, sc);
		}
	}

	ui void DrawWalk(int sw, int sh)
	{
		Font f = OAFont();
		int sc = OAScale(sh);
		double fh = f.GetHeight() * sc;
		double a = walkTics < 30 ? walkTics / 30.0 : (walkTics > 35 * 5 - 20 ? max(0.0, (35 * 5 - walkTics) / 20.0) : 1.0);
		Screen.Dim(0, a, 0, 0, sw, sh);
		if (walkTics < 30) return;
		String g = StringTable.Localize("$OA_SEC_BACK");
		SpeechBox("GUARD", Words(g), sw * 0.25, sh * 0.36, sw * 0.6, false, sw, sh);
		String t = StringTable.Localize("$OA_M_WALKED");
		BrokenLines bl = f.BreakLines(t, int(sw * 0.7 / sc));
		for (int i = 0; i < bl.Count(); i++)
			Text(f, (sw - f.StringWidth(bl.StringAt(i)) * sc) / 2, sh * 0.52 + i * fh * 1.3, bl.StringAt(i), Color(255, 0xF4, 0xEA, 0xD2), a, sc);
	}

	// =================================================================================================================
	// test harness (oa_scene 30..37)
	// =================================================================================================================
	void MissionTest(int n)
	{
		if (n == 30) { stage = ST_POD; SeatAll(); waterDone = true; podStep = 12; PodNext(); return; }
		modal = 0;
		Level.SetFrozen(false);
		if (lexie != null) lexie.Follow();
		if (rikki != null) rikki.Follow();
		AudreyAhead();
		Music("VRBOSS");
		switch (n)
		{
		case 31:
			stage = ST_M_ALARM;
			Put(4990, 348, 180);
			Gather();
			Door_Open(24, 64); Door_Open(TAG_F4LIFT, 64);
			qzDone = true; qzRight = 9; QuizFood();
			CorridorGuards();
			Checkpoint();
			break;
		case 32: stage = ST_M_ALARM; Ride(208, 1796, 0, ST_M_LIFT); break;
		case 33: stage = ST_M_ALARM; Ride(1052, 1796, 0, ST_M_CAMS); break;
		case 34: case 37: case 38: case 47: stage = ST_M_ALARM; Ride(2952, 1850, 0, ST_M_HALL); break;
		case 35: stage = ST_M_ALARM; Ride(3952, 1950, 0, ST_M_PARK); break;
		case 36: stage = ST_M_ALARM; Ride(5460, 1828, 0, ST_M_STREET); break;
		}
	}

	// oa_auto 1: the harness plays the place by itself (asks Rikki, uses the Broadcast); 0: by hand
	// where he is and what is going on, for whoever plays by hand through a test browser (printed when it changes):
	// x y aANGLE hp st(age) esc(ort) mobs m(odal) sc(ene) lx rk (how far; H held up) ph(Rikki: phase.stage.percent)
	// near(est standing enemy: distance @ degrees off his facing) com(Hold forth: done of needed, D distract) nl(nails)
	// pr(the prompt showing)
	void PosLine(int t)
	{
		if (t % 4 != 0) return;
		let h = VrkHandler.Get();
		let p = Hero();
		if (p == null) return;
		// the building manager's pass, lying where he dropped it (it: where; 0,0 when there is none to pick up)
		Vector2 passAt = (0, 0);
		let pi = ThinkerIterator.Create("VrkOAPass");
		Actor pa;
		while ((pa = Actor(pi.Next())) != null) if (Inventory(pa) != null && Inventory(pa).Owner == null) passAt = pa.pos.xy;
		Actor near = null; double nd = 1e9;
		let ni = ThinkerIterator.Create("VrkCrowd");
		VrkCrowd nc;
		while ((nc = VrkCrowd(ni.Next())) != null)
		{
			if (nc.health <= 0 || nc.bFriendly || nc.bDormant) continue;
			double d = p.Distance2D(nc);
			if (d < nd && d < 1200 && p.CheckSight(nc)) { nd = d; near = nc; }
		}
		String w = String.Format("%.0f %.0f a%.0f hp%d st%d esc%d mobs%d m%d sc%s lx%d%s rk%d%s ph%d.%d.%d near%d@%d com%d/%d%s nl%d pr%s it%d,%d bl%d ar%d tk%d L%d,%d,%d R%d,%d,%d hint%d fail%d", p.pos.x, p.pos.y, Actor.Normalize180(p.angle), p.health, stage, int(escort), MobsAlive(), modal,
			h != null && h.scActive ? "1" : "0", lexie ? int(lexie.Distance2D(p)) : -1, lexie && lexie.heldTics > 0 ? "H" : "", rikki ? int(rikki.Distance2D(p)) : -1, rikki && rikki.heldTics > 0 ? "H" : "",
			rikki ? rikki.phase : -1, rikki ? rikki.stage : -1, rikki ? int(rikki.Fraction() * 100) : -1,
			near ? int(nd) : -1, near ? int(Actor.DeltaAngle(p.angle, p.AngleTo(near))) : 0,
			comCount, ComNeed(), distract > 0 ? "D" : "", p.CountInv("VrkNails"), talkAim != null ? talkPrompt : "-", passAt.x, passAt.y, p.CountInv("VrkBullets"), arenaDead,
			comTalking ? 1 : 0, lexie ? int(lexie.pos.x) : 0, lexie ? int(lexie.pos.y) : 0, lexie ? int(Actor.Normalize180(lexie.angle)) : 0,
			rikki ? int(rikki.pos.x) : 0, rikki ? int(rikki.pos.y) : 0, rikki ? int(Actor.Normalize180(rikki.angle)) : 0,
			arrow != null && !arrow.bInvisible ? hintId : 0, failCount);
		if (w != testWhere) { testWhere = w; Console.PrintfEx(PRINT_NONOTIFY, "OAPOS %s", w); }
	}

	void MissionTestTick(int t)
	{
		let cv = CVar.FindCVar("oa_auto");
		bool selfPlay = cv != null && cv.GetInt() != 0;
		let h = VrkHandler.Get();
		let p = Hero();
		PosLine(t);
		if (t % 175 == 0)
			Console.PrintfEx(PRINT_NONOTIFY, "OADBG mission t %d stage %d place %d escort %d mobs %d came %d out %d walks %d started %d rikki phase %d stage %d pos %.0f %.0f health %d",
				t, stage, Place(), int(escort), MobsAlive(), mSpawned, mKO, walks, mStarted, rikki ? rikki.phase : -1, rikki ? rikki.stage : -1, p.pos.x, p.pos.y, p.health);
		if (testScene == 38)
		{
			// one of security in front of him, knocked out the way a punch does it: stars, and counted as out of it
			if (t == 200) { mStarted = true; mWave = 1; }
			if (t == 260)
			{
				let it = ThinkerIterator.Create("VrkOASecurity");
				let g = VrkOASecurity(it.Next());
				if (g != null)
				{
					int before = g.health;
					g.DamageMobj(p, p, 25, 'Melee');
					Console.PrintfEx(PRINT_NONOTIFY, "OADBG security punched for 25: health %d -> %d", before, g.health);
					g.DamageMobj(p, p, 500, 'Melee');
					Console.PrintfEx(PRINT_NONOTIFY, "OADBG security knocked out: health %d, out of it %d, still standing %d", g.health, mKO, MobsAlive());
				}
				else Console.PrintfEx(PRINT_NONOTIFY, "OADBG no security came");
			}
		}
		if (testScene == 37 && t == 260) { escort = 0.1; if (lexie != null) lexie.heldTics = 0; WalkBack(); }
		if (!selfPlay || h == null || h.SceneOpen() || modal != 0) return;
		if (t % 70 != 0) return;
		if (stage == ST_M_LIFT && rikki != null && !rikki.Busy() && !VrkOAHandler.Hacked(K_M_LIFT)) rikki.Ask(Keypad(K_M_LIFT));
		else if (stage == ST_M_LIFT && VrkOAHandler.Hacked(K_M_LIFT)) { Put(208, 1796, 0); Gather(); }
		else if (stage == ST_M_CAMS)
		{
			for (int i = 0; i < 3; i++) if (!camOff[i] && rikki != null && !rikki.Busy()) { Put(1400 + i * 400, 1830, 90); Gather(); rikki.Ask(Keypad(K_CAM1 + i)); return; }
			if (camOff[2]) { Put(2760, 1796, 0); Gather(); }
		}
		else if (stage == ST_M_HALL)
		{
			if (!VrkOAHandler.Hacked(K_TURN)) { if (rikki != null && !rikki.Busy()) { Put(3420, 1850, 0); Gather(); rikki.Ask(Keypad(K_TURN)); } if (lexie != null && lexie.CanBroadcast() && MobsAlive() >= 2) lexie.Broadcast(); }
			else { Put(3640, 1850, 0); Gather(); }
		}
		else if (stage == ST_M_PARK)
		{
			if (lexie != null && lexie.CanBroadcast()) lexie.Broadcast();       // the harness does not fight: it sends the hockey dads home
			if (!barrierOpen) { if (rikki != null && !rikki.Busy() && barrierDue == 0 && !VrkOAHandler.Hacked(K_BARRIER)) { Put(4940, 1950, 0); Gather(); rikki.Ask(Keypad(K_BARRIER)); } }
			else { Put(5140, 1950, 0); Gather(); }
		}
		else if (stage == ST_M_STREET)
		{
			if (lexie != null && lexie.CanBroadcast() && p.pos.x < 5900) { Put(5950, 1828, 0); Gather(); }
			else if (lexie != null && lexie.CanBroadcast()) lexie.Broadcast();
			else if (t % 350 == 0) { Put(6800, 1860, 0); Gather(); }
		}
	}
}

// =====================================================================================================================
// the scenes the quiz and the mission add
// =====================================================================================================================
extend class VrkOAScenes
{
	static void GetMore(Name id, out Array<String> s)
	{
		if (id == 'oa_quiz_intro')
		{
			s.Push("OA_QZ_1"); s.Push("OA_QZ_2"); s.Push("OA_QZ_RIK"); s.Push("OA_QZ_V");
		}
		else if (id == 'oa_quiz_hi') { s.Push("OA_QZ_RIKEND"); s.Push("OA_QZ_V_HI"); }
		else if (id == 'oa_quiz_mid') { s.Push("OA_QZ_RIKEND"); s.Push("OA_QZ_V_MID"); }
		else if (id == 'oa_quiz_lo') { s.Push("OA_QZ_RIKEND"); s.Push("OA_QZ_V_LO"); }
		else if (id == 'oa_alarm')
		{
			s.Push("do alarm"); s.Push("wait 25");
			s.Push("OA_M_LEX_ALARM"); s.Push("OA_M_RIK_ALARM"); s.Push("OA_M_RIK_PERSONAL");
			s.Push("OA_M_V_TROUBLE");
			s.Push("nar OA_ALARM");
		}
		else if (id == 'oa_m_lift')
		{
			s.Push("do jolt"); s.Push("wait 30");
			s.Push("nar OA_STUCK");
			s.Push("OA_M_RIK_LIFT");
		}
		else if (id == 'oa_m_cams') { s.Push("OA_M_RIK_CAMS"); }
		else if (id == 'oa_m_beam')
		{
			// The level's story beam. Aim the beam is the web page only now (the rule of 2 December: no engine timing
			// games), and the page has no hole for a camera yet, so here the beam just happens, as it does when the page
			// is off. When arcade/beam.html has a hole named "camera": add the step  aimbeam camera  after the narration
			// and read h.miniResult in MissionSceneEnded (see MERGE.md)
			s.Push("nar OA_BEAM"); s.Push("flash"); s.Push("wait 30");
		}
		else if (id == 'oa_m_hall') { s.Push("OA_SEC_1"); s.Push("OA_M_RIK_LOCKS"); }
		else if (id == 'oa_m_park') { s.Push("nar OA_PARK"); s.Push("OA_DAD_1"); }
		else if (id == 'oa_m_barrier') { s.Push("OA_M_RIK_BARRIER"); }      // the arm was a Stop game: taken out; it goes up
		else if (id == 'oa_m_street') { s.Push("OA_M_LEX_LISTENERS"); s.Push("OA_FAN_1"); s.Push("OA_M_V_FREAK"); }
		else if (id == 'oa_end')
		{
			s.Push("OA_LEX_B5"); s.Push("OA_M_RIK_DOORS");
			s.Push("nar OA_END");
			s.Push("card OA_CARD_END");
		}
	}
}

// =====================================================================================================================
// the people of the mission. Ordinary, rough, Canadian, very sorry. Killed (the Doom pass: nobody in On Air is knocked
// out with stars any more), or sent home alive by the Broadcast. One who has a mark (Lexie or Rikki) goes to stand in her way and have a word, and never swings at her;
// hit by Vran, he turns on Vran for a few seconds.
// Sprites: OAGD (security, the guard's), HKDD (hockey dad), OAFN (fan): A walk_a, B walk_b, C attack, D pain, E..I down.
// =====================================================================================================================
class VrkOAMob : VrkCrowd
{
	Actor mark;
	int markWait;
	Actor prey;                  // one of the two of them he has gone for because Vran is not with her
	int lootKind;                // what he drops: 0 ordinary, 1 security, 2 security with a gun (VrkOABlood.Loot)

	// the Doom pass: they die. Blood, a pool under them, and now and then something to pick up
	void A_OADead()
	{
		VrkOABlood.Spill(self);
		VrkOABlood.Loot(self, lootKind);
	}

	override void Tick()
	{
		Super.Tick();
		if (markWait > 0) markWait--;
	}

	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (source != null && source.player != null) markWait = 35 * 5;
		return Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
	}

	void A_OAChase(bool canMissile = false)
	{
		// playtest five: he is not guarding them (more than 320 from her) and this one is nearer to her than to him: he
		// goes for her, like the ones sent for her. Never the ones with guns: they are shooting at him
		if (!(self is "VrkOASecurityGun") && fight >= VrkOALevel.FIGHT_M && (level.maptime + int(pos.x)) % 20 == 0)
		{
			let pl = players[0].mo;
			let lv = VrkOALevel.Get();
			prey = null;
			if (pl != null && lv != null)
			{
				VrkOACompanion e = null;
				if (lv.lexie != null && lv.lexie.Escortable()) e = lv.lexie;
				if (lv.rikki != null && lv.rikki.Escortable() && (e == null || Distance2D(lv.rikki) < Distance2D(e))) e = lv.rikki;
				if (e != null && pl.Distance2D(e) > 320 && Distance2D(e) < Distance2D(pl)) prey = e;
			}
		}
		Actor m = mark != null ? mark : prey;
		let c = VrkOACompanion(m);
		if (c != null && markWait <= 0 && c.Escortable()) target = m;
		else if (target != null && target is "VrkOACompanion") target = players[0].mo;
		if (m != null && target == m && Distance2D(m) < radius + m.radius + 26)
		{
			A_FaceTarget();                       // in her way, having a word
			return;
		}
		A_VrkChase(canMissile && target != null && target.player != null);
	}
}

class VrkOASecurity : VrkOAMob
{
	Default
	{
		Health 50;
		Speed 9;
		MeleeRange 58;
		PainChance 150;
		Tag "Security";
		Obituary "$OA_KO_GUARD";
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		koMessage = "$OA_KO_GUARD";
		// the Doom pass: there are many more of them and each takes two or three bullets (40 to 60; playtest four had
		// fewer and tougher, 60 to 120)
		static const int hp[] = { 40, 45, 50, 55, 60 };
		A_SetHealth(hp[VrkOALevel.Skill()]);
		lootKind = 1;
	}
	// the truncheon: 4 to 7 on the easiest, 8 to 11 on the hardest
	void A_Truncheon() { int k = VrkOALevel.Skill(); A_VrkSwing(4 + k, 7 + k, 12); }
	States
	{
	Spawn:
		OASC A 10 A_Look;
		OASC B 10 A_Look;
		Loop;
	See:
		OASC AABB 3 A_OAChase;
		Loop;
	Melee:
		OASC C 1 A_VrkTell;
		OASC C 11;
		OASC C 5 A_Truncheon;
		OASC A 12 A_VrkRecover(40);
		Goto See;
	Pain:
		OASC D 3;
		OASC D 3 A_Pain;
		Goto See;
	Death:                                    // guards can be killed, and it is bloody
		OASC J 4;
		OASC K 4 A_Scream;
		OASC L 4 A_NoBlocking;
		OASC M 4 A_OADead;
		OASC N -1;
		Stop;
	}
}

// At a tailgate in the car park, in December. Big, slow, shoulder first.
class VrkOAHockeyDad : VrkOAMob
{
	Default
	{
		Health 120;
		Radius 18;
		Speed 9;
		Mass 300;
		MeleeRange 60;
		PainChance 70;
		Scale 0.54;
		Tag "Hockey dad";
		Obituary "$OA_KO_DAD";
		MaxTargetRange 700;
	}
	int slapWait;
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		koMessage = "$OA_KO_DAD";
		static const int hp[] = { 70, 85, 100, 115, 135 };      // four to seven bullets: the big men of the level
		A_SetHealth(hp[VrkOALevel.Skill()]);
		slapWait = random(35 * 2, 35 * 5);
	}
	override void Tick()
	{
		Super.Tick();
		if (slapWait > 0) slapWait--;
	}
	void A_ShoulderCheck()
	{
		if (target == null) return;
		A_StartSound("skeleton/swing", CHAN_WEAPON);
		if (Distance2D(target) > MeleeRange + target.radius + 14 || abs(target.pos.z - pos.z) > 48) return;
		int k = VrkOALevel.Skill();
		target.DamageMobj(self, self, random(7 + k, 11 + k), 'Melee');
		if (target.player != null) target.Thrust(11, AngleTo(target));
	}
	// from across the car park: a slapshot, every few seconds each
	void A_DadChase()
	{
		A_OAChase(slapWait <= 0 && attackCooldown == 0);
	}
	void A_Slapshot()
	{
		slapWait = 35 * VrkOALevel.MSk(7, 6, 5, 4, 3) + random(0, 35);
		if (target == null || target.player == null) return;
		A_SpawnProjectile("VrkOAPuck", 12, 0, frandom(-3, 3), CMF_OFFSETPITCH, -2);
	}
	States
	{
	Spawn:
		HKDD A 10 A_LookEx(LOF_NOSOUNDCHECK, 0, 480, 0, 240);      // they notice him once he is into the car park
		HKDD B 10 A_LookEx(LOF_NOSOUNDCHECK, 0, 480, 0, 240);
		Loop;
	See:
		HKDD AABB 3 A_DadChase;
		Loop;
	Missile:
		HKDD C 1 A_VrkTell;
		HKDD C 14 A_FaceTarget;
		HKDD C 5 A_Slapshot;
		HKDD A 10 A_VrkRecover(45);
		Goto See;
	Melee:
		HKDD C 1 A_VrkTell;
		HKDD C 11;
		HKDD C 5 A_ShoulderCheck;
		HKDD A 12 A_VrkRecover(40);
		Goto See;
	Pain:
		HKDD D 3;
		HKDD D 3 A_Pain;
		Goto See;
	Death:
		HKDD J 4;
		HKDD K 4 A_Scream;
		HKDD L 4 A_NoBlocking;
		HKDD M 4 A_OADead;
		HKDD N -1;
		Stop;
	}
}

// A listener, in person. Wants a word with the podcaster. Barely a fight; there are a lot of them.
class VrkOAFan : VrkOAMob
{
	Default
	{
		Health 30;   // BAL (dev25) 9: was Health 20
		Speed 9;
		MeleeRange 52;
		PainChance 220;
		Tag "Listener";
		Obituary "$OA_KO_FAN";
	}
	override void PostBeginPlay() { Super.PostBeginPlay(); koMessage = "$OA_KO_FAN"; }
	States
	{
	Spawn:
		OAFN A 10 A_LookEx(LOF_NOSOUNDCHECK, 0, 640, 0, 360);
		OAFN B 10 A_LookEx(LOF_NOSOUNDCHECK, 0, 640, 0, 360);
		Loop;
	See:
		OAFN AABB 4 A_OAChase;
		Loop;
	Melee:
		OAFN C 1 A_VrkTell;
		OAFN C 14;
		OAFN C 5 A_VrkSwing(2, 4);   // BAL (dev25) 9: was A_VrkSwing(1, 2)
		OAFN A 14 A_VrkRecover(70);
		Goto See;
	Pain:
		OAFN D 3;
		OAFN D 3 A_Pain;
		Goto See;
	Death:
		OAFN J 4;
		OAFN K 4 A_Scream;
		OAFN L 4 A_NoBlocking;
		OAFN M 4 A_OADead;
		OAFN N -1;
		Stop;
	}
}
