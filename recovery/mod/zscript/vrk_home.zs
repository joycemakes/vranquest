// Part 2, The Blue Light (MAP02, home on the Peninsula): the quest, beat by beat (DESIGN.md "Part 2 in full").
// VrkHandler runs the scenes and draws the boxes; this decides what happens when, through VrkExt's hooks.

class VrkHomeChapter : VrkChapter
{
	// beats
	const HS_MAP = 0;          // the travel map, the first time
	const HS_CHECKIN = 1;      // 1. Audrey on the doorstep
	const HS_DINNER = 2;       // 2. the tray outside his door
	const HS_BED = 3;          //    bedtime
	const HS_NOTE = 4;         // 3./4. three in the morning: write the note
	const HS_STEALTH = 5;      // 4. get it over the fence without waking anyone
	const HS_SUGGEST = 6;      // 5./6. a week later: talk to the Uncle
	const HS_FOB = 7;          // 6. the Cousins; get the key fob
	const HS_TURN = 8;         // 6. turn the Civic round
	const HS_HOME = 9;         // 7. go home (the Landlord is waiting)
	const HS_LETTER = 10;      // 8. the first Letter
	const HS_JAKE = 11;        // 9. Jake rings
	const HS_DONE = 12;

	// map spots (VrkSpot args[0])
	const SP_COUSIN = 21;
	const SP_LAWN = 22;
	const SP_MORNING = 23;
	const SP_CAUGHT = 26;
	const SP_HALL = 27;
	const SP_SONNIGHT = 28;
	const SP_FOLDERVIEW = 29;

	// sector tags for the lights (tools/build_map_home.py)
	const TAG_VRANROOM = 101;
	const TAG_INDOOR = 102;
	const TAG_OUTDOOR = 103;
	const TAG_LIVING = 104;

	int stage;
	bool night;
	bool goodAnswer;
	bool conductNote;           // "Not entirely satisfied with your conduct." after the folder
	int jakeWait;
	int fobTips, fobDropT;
	bool turnedSaid;
	int tipWait;
	Array<String> koNames;      // who was knocked out, in order (for the house rules)
	// B7: the street fight after the first Letter (DESIGN_COMBAT.md section 6): the Alley Lads follow him home
	VrkB7Arena street;
	bool streetOn;
	int streetTics;

	VrkLandlord landlord;
	VrkCook cook;
	VrkUncle uncle;
	VrkSon son;
	VrkGran gran;
	VrkCivic civic;
	VrkDinnerTray tray;
	VrkFenceDrop fence;
	VrkComputer computer;
	VrkBed bed;
	VrkTravelPost post;
	VrkTowel towel;
	VrkCouch couch;
	VrkTelevision tv;
	Array<VrkWallPic> pics;      // the photographs on his walls
	bool picAudreySaid;         // AUDREY: I'm not writing that down. (once)

	// the Grandmother's watch
	int granTimer;
	int caughtTics;
	bool granWatching;
	bool sonSaid;
	int roomPulse;

	// dev21: one house (tools/house_layout.py): the hint arrow after 10 s, the big hints, the fence along its length,
	// the Uncle's key dropped at his feet, Shalom's postcard
	VrkD21Hinter hint;
	VrkD21Postcard postcard;
	String bannerKey;
	int bannerTics, bannerStage, bannerAgain;
	int fobLoose;
	Actor looseFob;
	const SP_CUPS = 30;

	// test harness
	int testScene;
	int frStep, frWait;

	// =================================================================================================== start
	override void Start(bool restored)
	{
		FindActors();
		let w = ext.world;
		if (restored)
		{
			VrkCousin.MigrateExisting(h);
			if (stage == 0 && w.p2Done) stage = HS_DONE;
			ApplyLights();
			Console.PrintfEx(PRINT_NONOTIFY, "VRKP2HUB MAP02 restored: stage %d civic angle %.0f p2Done %d", stage, civic ? civic.angle : -1, w.p2Done);
			return;
		}
		ApplyLights();
		if (w.arriving == "PENINSULA")
		{
			Console.PrintfEx(PRINT_NONOTIFY, "VRKP2 arrived from the travel map");
			if (!w.busRide) { w.busRide = true; h.StartScene('h_bus'); return; }
			Arrive(); return;
		}
		testScene = CVar.FindCVar("vrk_scene").GetInt();
		h.testScene = testScene;
		if (testScene > 0) { Console.PrintfEx(PRINT_NONOTIFY, "VRKP2 test scene %d", testScene); return; }
		// started on its own (a new game on this chapter, or the console): the travel map first, as after Part 1
		stage = HS_MAP;
		h.StartScene('p2map');
	}

	void FindActors()
	{
		landlord = VrkLandlord(h.FindClass("VrkLandlord"));
		cook = VrkCook(h.FindClass("VrkCook"));
		uncle = VrkUncle(h.FindClass("VrkUncle"));
		son = VrkSon(h.FindClass("VrkSon"));
		gran = VrkGran(h.FindClass("VrkGran"));
		civic = VrkCivic(h.FindClass("VrkCivic"));
		tray = VrkDinnerTray(h.FindClass("VrkDinnerTray"));
		fence = VrkFenceDrop(h.FindClass("VrkFenceDrop"));
		computer = VrkComputer(h.FindClass("VrkComputer"));
		bed = VrkBed(h.FindClass("VrkBed"));
		post = VrkTravelPost(h.FindClass("VrkTravelPost"));
		towel = VrkTowel(h.FindClass("VrkTowel"));
		couch = VrkCouch(h.FindClass("VrkCouch"));
		pics.Clear();
		let pit = ThinkerIterator.Create("VrkWallPic");
		VrkWallPic wp;
		while ((wp = VrkWallPic(pit.Next())) != null) pics.Push(wp);
		// the television in the living room (the Prime Minister, beat 1): placed here, not in the map
		tv = VrkTelevision(h.FindClass("VrkTelevision"));
		if (tv == null) tv = VrkTelevision(Actor.Spawn("VrkTelevision", (440, 900, 0)));     // dev21: the living room's west wall, where Kevin TV puts the Gathering's set (dev18 MERGE.md)
		if (tv != null) tv.angle = 0;
		postcard = VrkD21Postcard(h.FindClass("VrkD21Postcard"));
	}

	void Arrive()
	{
		stage = HS_CHECKIN;
		ext.world.Open("PENINSULA");
		h.StartScene('h_arrive');
		Save();
	}

	void Save() { ext.world.homeKOs = koNames.Size(); }

	void SetStage(int s)
	{
		stage = s;
		if (testScene > 0) Console.PrintfEx(PRINT_NONOTIFY, "VRKP2 stage %d", s);
	}

	// =================================================================================================== lights
	void SetTagLight(int tag, int light, Color col)
	{
		let it = level.CreateSectorTagIterator(tag);
		int i;
		while ((i = it.Next()) >= 0)
		{
			level.sectors[i].SetLightLevel(light);
			level.sectors[i].SetColor(col);
		}
	}

	void ApplyLights()
	{
		if (night)
		{
			SetTagLight(TAG_INDOOR, 136, Color(255, 0x98, 0xA0, 0xD8));
			SetTagLight(TAG_LIVING, 144, Color(255, 0x98, 0xA0, 0xD8));
			SetTagLight(TAG_VRANROOM, 136, Color(255, 0x60, 0x70, 0xFF));
			SetTagLight(TAG_OUTDOOR, 128, Color(255, 0x80, 0x90, 0xF0));
		}
		else
		{
			SetTagLight(TAG_INDOOR, 176, Color(255, 0xFF, 0xE8, 0xD0));
			SetTagLight(TAG_LIVING, 176, Color(255, 0xFF, 0xE8, 0xD0));
			SetTagLight(TAG_VRANROOM, 168, Color(255, 0xFF, 0xE0, 0xC8));
			SetTagLight(TAG_OUTDOOR, 168, Color(255, 0xE8, 0xE0, 0xFF));
		}
	}

	// The blue light pulsing in his room while it shines at his window.
	bool BlueOnRoom() { return stage >= HS_BED && stage < HS_TURN && civic != null && civic.lightOn; }

	override void EveryTick()
	{
		roomPulse++;
		if (BlueOnRoom() && night && (roomPulse % 4) == 0)
		{
			double k = abs(sin(roomPulse * 5.0));
			int b = int(0x60 + 0x9F * k);
			SetTagLight(TAG_VRANROOM, int(120 + 60 * k), Color(255, int(0x40 + 0x20 * k), int(0x50 + 0x30 * k), b));
		}
	}

	// =================================================================================================== play
	override void Tick(PlayerPawn p)
	{
		if (tipWait > 0) tipWait--;
		D21Tick(p);
		switch (stage)
		{
		case HS_STEALTH: StealthTick(p); break;
		case HS_FOB:
			if (p.CountInv("VrkCarFob") > 0) { SetStage(HS_TURN); h.Narrate("V2_FOB"); fobTips = 0; break; }
			// b12 (TEXT_CLARITY a): V2_CUPTIP ("A cup should make him drop it") no longer played; D21_HINT_FOB says what to do
			// stuck? his own tips: what to do with the fob, then where it is
			fobTips++;
			if (uncle != null && uncle.hasFob && fobTips > 35 * 10) h.Narrate("TIP_FOB_1");
			if (uncle != null && !uncle.hasFob && fobTips > 35 * 5) h.Narrate("TIP_FOB_2");
			if (uncle != null && !uncle.hasFob && fobDropT == 0) { fobDropT = 1; fobTips = 0; }
			break;
		case HS_TURN:
			if (civic != null && p.Distance2D(civic) < 220 && ++fobTips > 35 * 5) h.Narrate("TIP_FOB_3");
			break;
		case HS_HOME:
			if (p.pos.x > 880 && p.pos.x < 1008 && p.pos.y > 640 && p.pos.y < 1296 && p.pos.z < 32) { SetStage(HS_LETTER); h.StartScene('h_folder'); }   // dev21: the hall of the one house
			break;
		case HS_LETTER: if (streetOn) StreetTick(p); break;     // B7: the street fight
		case HS_JAKE:
			if (++jakeWait > 35 * 3 && (ext.Choice("pmseen") == 1 || jakeWait > 35 * 40)) { h.StartScene('h_jake'); jakeWait = -99999; }
			break;
		}
		RoomNarration(p);
	}

	// Vran describes each room the first time he is in it.
	void RoomNarration(PlayerPawn p)
	{
		if (h.NarBusy() || h.narQueue.Size() > 0) return;
		String r = RoomName(p.pos.xy);
		if (r == "His room") h.Narrate("V2_ROOM");
		else if (r == "Kitchen") h.Narrate("V2_KITCHEN");
		else if (r == "Living room" && gran != null && p.CheckSight(gran)) h.Narrate("V2_GRANNAR");
		else if (r == "The Uncle's drive" && stage >= HS_CHECKIN) h.Narrate("V2_DRIVE");
		if (stage == HS_STEALTH && r == "Patio") h.Narrate("V2_WALL");
	}

	// ---- 4. the stealth stretch: past the Son, past the Grandmother, over the low wall, the note over the fence
	void StealthTick(PlayerPawn p)
	{
		if (son != null && son.health > 0 && !sonSaid && p.Distance2D(son) < 150 && p.CheckSight(son))
		{
			sonSaid = true;
			son.A_Face(p);
			h.barkCooldown = 0;
			h.Bark("$VRK2_SON", true, son);
		}
		if (gran == null) return;
		// her chair: away (at the window) 4 s, turning, watching the room 2.5 s, turning back
		granTimer++;
		int cyc = granTimer % (140 + 30 + 90 + 30);
		granWatching = cyc >= 150 && cyc < 270;
		gran.wantAngle = (cyc >= 140 && cyc < 285) ? 90 : 270;      // dev21: her window is on the street side now; she turns to the room
		String r = RoomName(p.pos.xy);
		bool inView = (r == "Living room" || r == "Stairs") && abs(Actor.DeltaAngle(gran.angle, gran.AngleTo(p))) < 40 && gran.CheckSight(p);
		if (granWatching && inView) caughtTics++; else caughtTics = max(0, caughtTics - 1);
		if (caughtTics > 14)
		{
			caughtTics = 0;
			h.StartScene('h_caught');
		}
		if (r == "Living room" || r == "Hall") h.Narrate("V2_STEALTH");
	}

	// =================================================================================================== dev21
	// The big hints (C1), the note along the whole fence (C2), the Uncle's key (C3), the hint arrow after ten seconds
	// on every step (A2), the key put in his pocket if it lies 20 s (playtest six 8).
	void Banner(String key) { bannerKey = key; bannerTics = 35 * 7; bannerAgain = 35 * 40; }

	void D21Tick(PlayerPawn p)
	{
		if (hint == null) hint = VrkD21Hinter.Make();
		bool busy = h.scActive || h.koKind != 0;
		if (bannerTics > 0 && !busy) bannerTics--;
		// C1: the quest's two writing steps get a big line when they start, and again every 40 s while not done
		if (stage != bannerStage)
		{
			bannerStage = stage;
			if (stage == HS_NOTE) Banner(ext.Choice("rude") == 1 ? "$D21_HINT_REWRITE" : "$D21_HINT_NOTE");
			else if (stage == HS_STEALTH) Banner("$D21_HINT_FENCE");
			else if (stage == HS_FOB) Banner("$D21_HINT_FOB");
			else if (stage != HS_LETTER) bannerTics = min(bannerTics, 20);
		}
		else if ((stage == HS_NOTE || (stage == HS_LETTER && !streetOn)) && !busy && --bannerAgain <= 0)
			Banner(stage == HS_NOTE ? "$D21_HINT_NOTE" : "$D21_HINT_LETTER");
		// C2: the drop point follows him along the garden fence, so E works anywhere along it
		if (stage == HS_STEALTH && fence != null && p.pos.x < 200 && p.pos.y > 1432 && p.pos.y < 1576 && p.pos.z < 24)
		{
			double fy = clamp(p.pos.y, 1444, 1564);
			if (abs(fence.pos.y - fy) > 1) fence.SetOrigin((34, fy, fence.pos.z), false);
		}
		// C3: the Uncle's key: knocked about, knocked out or worse, it is at his feet; picked up before the step, the
		// step is skipped; lying on the ground for 20 s it goes into his pocket
		Actor fob = null;
		if (stage >= HS_SUGGEST && stage <= HS_FOB && (level.maptime % 7) == 0)
		{
			fob = h.FindClass("VrkCarFob");
			if (fob != null && Inventory(fob).Owner != null) fob = null;
			looseFob = fob;
			if (fob != null) fobLoose += 7; else fobLoose = 0;
			if (fob != null && fobLoose >= 35 * 20 && !busy)
			{
				fob.Destroy(); fob = null; fobLoose = 0;
				VrkDiary.Spoil("fob");      // DIARY (b11): rule 3, auto-pocketed
				p.GiveInventory("VrkCarFob", 1);
				h.barkCooldown = 0; h.Bark("$D21_FOB_POCKET", true, p);
				Console.PrintfEx(PRINT_NONOTIFY, "VRKD21 the key lay 20 s: in his pocket");
			}
		}
		if (stage == HS_SUGGEST && p.CountInv("VrkCarFob") > 0 && !busy)
		{
			Console.PrintfEx(PRINT_NONOTIFY, "VRKD21 the key off the Uncle before asking: on to the car");
			if (uncle != null) uncle.dazzling = false;
			SetStage(HS_TURN); h.Narrate("V2_FOB");
		}
		// A2: the arrow over the next thing after ten seconds on a step
		Actor t = null; Vector3 at = (0, 0, 0); bool usePlace = false;
		switch (stage)
		{
		case HS_CHECKIN: t = h.audrey; break;
		case HS_DINNER: t = (tray != null && !tray.bInvisible) ? Actor(tray) : Actor(cook); break;
		case HS_BED: t = bed; break;
		case HS_NOTE: t = computer; break;
		case HS_STEALTH: if (p.CountInv("VrkNoteBag") > 0) t = fence; break;
		case HS_SUGGEST: t = looseFob != null ? looseFob : Actor(uncle); break;
		case HS_FOB:
			if (looseFob != null) t = looseFob;
			else if (uncle != null && uncle.hasFob) t = uncle;
			break;
		case HS_TURN: t = civic; break;
		case HS_HOME: at = (944, 760, 0); usePlace = true; break;
		case HS_LETTER: if (!streetOn) t = computer; break;
		case HS_JAKE: if (ext.Choice("pmseen") != 1) t = tv; break;
		case HS_DONE: t = post; break;
		}
		int step = stage * 100 + p.CountInv("VrkNoteBag") + p.CountInv("VrkCarFob") * 2 + (streetOn ? 4 : 0) + koNames.Size() * 8;
		hint.Tick(step, t, at, busy, usePlace);
	}

	// =================================================================================================== talking
	override Actor Talkable(PlayerPawn p)
	{
		Array<Actor> cands;
		if (stage == HS_CHECKIN && h.audrey != null) cands.Push(h.audrey);
		if (stage == HS_DINNER) { cands.Push(tray); cands.Push(cook); }
		if (stage == HS_BED) cands.Push(bed);
		if (stage == HS_NOTE || stage == HS_LETTER) cands.Push(computer);
		if (stage == HS_STEALTH && p.CountInv("VrkNoteBag") > 0) cands.Push(fence);
		if (stage == HS_SUGGEST) cands.Push(uncle);
		if (stage == HS_TURN) cands.Push(civic);
		if (stage == HS_FOB && uncle != null && uncle.hasFob) cands.Push(uncle);         // no aiming needed: nudge his elbow
		if (stage != HS_STEALTH && stage != HS_MAP) cands.Push(post);
		if (stage >= HS_CHECKIN && stage != HS_STEALTH && stage != HS_DONE) { cands.Push(tv); cands.Push(couch); }
		Actor best = null;
		double bd = 110;
		for (int i = 0; i < cands.Size(); i++)
		{
			Actor a = cands[i];
			if (a == null || (a.bShootable == false && a is "VrkHousehold")) continue;
			double d = p.Distance2D(a) - a.radius;
			double reach = (a is "VrkCivic") ? 90 : 110;
			if (d > reach || d > bd) continue;
			if (!(a is "VrkFenceDrop") && abs(Actor.DeltaAngle(p.angle, p.AngleTo(a))) > 45) continue;
			if (!(a is "VrkFenceDrop") && !p.CheckSight(a)) continue;
			best = a; bd = d;
		}
		if (best == null && !h.scActive && postcard != null && !postcard.bDestroyed && postcard.Facing(p)) best = postcard;   // dev21
		if (best == null && !h.scActive) best = WallPicFor(p);
		return best;
	}

	// the picture he is looking at on his wall, if any: the one nearest the middle of his view within reach
	VrkWallPic WallPicFor(PlayerPawn p)
	{
		VrkWallPic best = null;
		double ba = 24;
		for (int i = 0; i < pics.Size(); i++)
		{
			let w = pics[i];
			if (w == null) continue;
			if (p.Distance2D(w) > 150) continue;
			double a = abs(Actor.DeltaAngle(p.angle, p.AngleTo(w)));
			if (a >= ba) continue;
			// he must be facing the wall it is on (it faces back at him)
			if (abs(Actor.DeltaAngle(w.angle, p.AngleTo(w) + 180)) > 80) continue;
			best = w; ba = a;
		}
		return best;
	}

	void LookAtPic(VrkWallPic w)
	{
		let p = h.Hero();
		if (p == null) return;
		int k = w.Kind();
		String msg = StringTable.Localize(k == 1 ? "$VRK2_PIC_BABY" : (k == 2 ? "$VRK2_PIC_ELF" : "$VRK2_PIC_WOMAN"));
		h.ShowLook(k == 1 ? "$VRK2_PIC_BABY" : (k == 2 ? "$VRK2_PIC_ELF" : "$VRK2_PIC_WOMAN"));
		if (testScene > 0) Console.PrintfEx(PRINT_NONOTIFY, "VRKP2 picture kind %d: %s", k, msg);
		let a = h.audrey;
		if (!picAudreySaid && a != null && !a.bDestroyed && RoomName(a.pos.xy) == "His room")
		{
			if (h.Bark("$VRK2_PIC_AUDREY", true, a))
			{
				picAudreySaid = true;
				if (testScene > 0) Console.PrintfEx(PRINT_NONOTIFY, "VRKP2 Audrey: not writing that down");
			}
		}
	}

	override bool TalkTo(Actor who)
	{
		if (who == null || h.scActive) return false;
		let p = h.Hero();
		if (who is "VrkWallPic") { LookAtPic(VrkWallPic(who)); return true; }
		if (who is "VrkD21Postcard") { VrkD21Postcard(who).Take(p); postcard = null; return true; }      // dev21: SHALOM_1
		if (who == post) { h.StartScene('h_travel'); return true; }
		if (who != null && who == tv) { VrkKtv.Use(tv); h.StartScene(stage == HS_JAKE && ext.Choice("pmseen") != 1 ? 'h_news' : 'ktv_home'); return true; }   // KTV (dev18 2c, merged by dev25): the news when the story needs it, else the channels
		if (who != null && who == couch && stage != HS_STEALTH) { h.StartScene('h_nap'); return true; }
		if (stage == HS_CHECKIN && who == h.audrey) { h.StartScene('h_checkin'); return true; }
		if (stage == HS_DINNER && (who == tray || who == cook)) { h.StartScene('h_dinner'); return true; }
		if (stage == HS_BED && who == bed) { h.StartScene('h_bed'); return true; }
		if (stage == HS_NOTE && who == computer) { h.StartScene('h_note'); return true; }
		if (stage == HS_STEALTH && who == fence) { h.StartScene('h_drop'); return true; }
		if (stage == HS_SUGGEST && who == uncle) { h.StartScene('h_suggest'); return true; }
		if (stage == HS_TURN && who == civic) { h.StartScene('h_turned'); return true; }
		if (stage == HS_FOB && who == uncle && uncle.hasFob) { uncle.DropFob(); return true; }
		if (stage == HS_LETTER && who == computer) { h.StartScene('h_letter'); return true; }
		return false;
	}

	override String Prompt(Actor a) const
	{
		if (a == null) return "";
		if (a is "VrkTravelPost") return StringTable.Localize("$VRK2_PROMPT_MAP");
		if (a is "VrkTelevision") return StringTable.Localize(stage == HS_JAKE && ext.Choice("pmseen") != 1 ? "$VRK2_PROMPT_TV" : "$KTV_PROMPT_HOME");   // KTV (dev18 2c, merged by dev25)
		if (a is "VrkCouch") return StringTable.Localize("$VRK2_PROMPT_NAP");
		if (a is "VrkDinnerTray" || a is "VrkCook") return StringTable.Localize("$VRK2_PROMPT_TRAY");
		if (a is "VrkBed") return StringTable.Localize("$VRK2_PROMPT_BED");
		if (a is "VrkWallPic") return StringTable.Localize("$VRK2_PROMPT_LOOK");
		if (a is "VrkD21Postcard") return StringTable.Localize("$D21_PROMPT_POSTCARD");
		if (a is "VrkComputer") return StringTable.Localize(stage == HS_LETTER ? "$VRK2_PROMPT_LETTER" : "$VRK2_PROMPT_NOTE");
		if (a is "VrkFenceDrop") return StringTable.Localize("$VRK2_PROMPT_FENCE");
		if (a is "VrkCivic") return StringTable.Localize("$VRK2_PROMPT_CIVIC");
		if (a is "VrkUncle") return StringTable.Localize(stage == HS_SUGGEST ? "$VRK2_PROMPT_UNCLETALK" : "$VRK2_PROMPT_NUDGE");   // b12 (TEXT_CLARITY b)
		return StringTable.Localize("$VRK_PROMPT_TALK");
	}

	override Actor Speaker(String who)
	{
		if (who == "LANDLORD") return landlord;
		if (who == "COOK") return cook;
		if (who == "UNCLE") return uncle;
		if (who == "SON") return son;
		if (who == "GRANDMOTHER") return gran;
		if (who == "COUSIN")
		{
			let p = h.Hero();
			let it = ThinkerIterator.Create("VrkCousin");
			Actor a, best = null;
			double bd = 1e9;
			while ((a = Actor(it.Next())) != null)
				if (a.health > 0 && p != null && p.Distance2D(a) < bd) { bd = p.Distance2D(a); best = a; }
			return best;
		}
		return null;
	}

	// =================================================================================================== scenes
	override bool SceneEvent(String ev)
	{
		let p = h.Hero();
		if (ev == "eat")
		{
			// the Cook's dinner: the biggest heal in the game so far (to 250)
			if (p != null) { p.A_SetHealth(max(p.health, 250)); let v = Vran(p); if (v) v.chewTics = 70; }
			if (tray != null) tray.bInvisible = true;
			return true;
		}
		if (ev == "night")
		{
			S_ChangeMusic("VRNIGHT");                        // three in the morning, the stealth: The Blue Light
			night = true;
			ApplyLights();
			if (son != null) son.PlaceAt(SpotPos(SP_SONNIGHT, (480, 600)), 270);
			if (landlord != null) landlord.PlaceAt((1500, 700), 180);         // asleep: out of the way (dev21: the garage)
			if (cook != null) cook.PlaceAt((1500, 800), 180);
			return true;
		}
		if (ev == "bluepulse") return true;
		if (ev == "notecheck")
		{
			// a question aims better than a complaint; too rude and it bounces back
			static const int rudeA[] = { 0, 0, 1 };
			static const int rudeB[] = { 0, 1, 3 };
			static const int rudeC[] = { 0, 1, 2 };
			int r = rudeA[clamp(ext.Choice("noteA"), 0, 2)] + rudeB[clamp(ext.Choice("noteB"), 0, 2)] + rudeC[clamp(ext.Choice("noteC"), 0, 2)];
			ext.SetChoice("rude", r >= 3 ? 1 : 0);
			ext.SetChoice("question", ext.Choice("noteB") == 0 ? 1 : 0);
			if (!VrkDiary.Marked("p2notecheck")) { VrkDiary.Mark("p2notecheck"); if (ext.Choice("rude") != 0) VrkDiary.Spoil("letter"); }   // DIARY (b11): the first note too rude
			if (testScene > 0) Console.PrintfEx(PRINT_NONOTIFY, "VRKP2 note rudeness %d", r);
			return true;
		}
		if (ev == "lettercheck")
		{
			ext.SetChoice("lrude", ext.Choice("ask") == 2 ? 1 : 0);
			return true;
		}
		if (ev == "morning") { Morning(); S_ChangeMusic("VRMAP01"); return true; }
		if (ev == "weeklater")
		{
			if (towel != null)
			{
				towel.SetOrigin((SpotPos(SP_LAWN, (1480, 330)), 0), false);
				towel.SetZ(towel.floorz);
				towel.SetStateLabel("Lawn");
			}
			if (civic != null) civic.SetLight(true);
			return true;
		}
		if (ev == "cousins") { SpawnCousins(); return true; }
		if (ev == "b7spark") { if (p != null) VrkSpells.Grant(p, "spark"); return true; }        // B7: the Spark, untaught
		if (ev == "b7beam" && ext.Choice("aim") == 2) VrkDiary.Award("MAP02", "cleanbeam");      // DIARY (dev20)
		if (ev == "b7beam") { if (p != null) VrkSpells.Grant(p, "beam"); return true; }          // B7: the Mind Beam, untaught
		if (ev == "b7street") { StartStreet(true); return true; }                                 // B7: out the front door
		if (ev == "fobdropped")
		{
			h.Narrate("V2_FOB", true);
			// dev21 (C3): the arrow goes from him to the key at once
			let f = h.FindClass("VrkCarFob");
			if (f != null) { if (hint == null) hint = VrkD21Hinter.Make(); hint.Show(f, true); }
			Console.PrintfEx(PRINT_NONOTIFY, "VRKD21 the Uncle's key is on the ground at %.0f %.0f (stage %d)", f ? f.pos.x : 0, f ? f.pos.y : 0, stage);
			return true;
		}
		if (ev == "turncar")
		{
			if (koNames.Find("UNCLE") == koNames.Size()) VrkDiary.Award("MAP02", "fob");      // DIARY (b11): the Uncle never knocked out
			if (civic != null) civic.TurnRound();
			if (p != null) p.TakeInventory("VrkCarFob", 1);
			return true;
		}
		if (ev == "buildrules") { BuildRules(); return true; }
		if (ev == "caught")
		{
			if (stage == HS_STEALTH && p != null && p.CountInv("VrkNoteBag") > 0) VrkDiary.Spoil("letter");      // DIARY (b11): caught before the note went over
			{ Vector2 cs = SpotPos(SP_CAUGHT, (600, 520)); if (p != null) h.Put(cs.x, cs.y, 180); }
			granTimer = 0;
			caughtTics = 0;
			return true;
		}
		if (ev == "partdone")
		{
			let w = ext.world;
			w.p2Done = true;
			w.Open("CRESCENT");
			w.Open("RAILWAY");
			// live builder: On Air (MAP09, from the City) now comes next; its ending opens SURREYC (the Passport Office)
			let dc = CVar.FindCVar("vrk_done");
			if (dc != null && dc.GetString().IndexOf("MAP02") < 0) dc.SetString(dc.GetString() .. "MAP02,");
			if (koNames.Size() == 0) VrkDiary.Award("MAP02", "elevenrules");      // DIARY (b11)
			Console.PrintfEx(PRINT_NONOTIFY, "VRKP2 END OF PART TWO (house rules %d, knock-outs %d)", 10 + 1 + koNames.Size(), koNames.Size());
			return true;
		}
		return false;
	}

	Vector2 SpotPos(int kind, Vector2 dflt)
	{
		Actor s = h.FindSpot(kind);
		return s != null ? s.pos.xy : dflt;
	}

	void Morning()
	{
		night = false;
		ApplyLights();
		let p = h.Hero();
		Vector2 at = SpotPos(SP_MORNING, (1100, 260));
		if (p != null) h.Put(at.x, at.y, 90);
		if (son != null) son.PlaceAt(son.home, son.homeAngle);
		if (landlord != null) landlord.PlaceAt(landlord.home, landlord.homeAngle);
		if (cook != null) cook.PlaceAt(cook.home, cook.homeAngle);
		if (civic != null)
		{
			civic.SetLight(false);
			if (towel == null) towel = VrkTowel(Actor.Spawn("VrkTowel", civic.pos));
			if (towel != null)
			{
				towel.SetOrigin(civic.pos + (cos(civic.angle) * 14, sin(civic.angle) * 14, 30), false);
				towel.SetStateLabel("Spawn");
			}
		}
		if (uncle != null) uncle.PlaceAt(civic != null ? civic.pos.xy + (-40, -90) : (-290, 1100), 0);
	}

	void SpawnCousins()
	{
		int n = 0;
		for (int k = 0; k < 12; k++)
		{
			Actor s = h.FindSpot(SP_COUSIN, k);
			if (s == null) break;
			static const String cousins[] = { "VrkCousin", "VrkCousinNavy", "VrkCousinRust" };
			let c = VrkCousin(Actor.Spawn(cousins[k % 3], s.pos));
			if (c == null) continue;
			c.SetCousinStyle(k % 3);
			if (!c.TestMobjLocation()) { c.Destroy(); continue; }
			c.angle = 270;
			n++;
		}
		if (uncle != null) { uncle.dazzling = true; uncle.dazzleWait = 70; }
		// something to throw within sight of the Uncle: cups on the garden table, and one keeps coming back
		Vector2 cs = SpotPos(SP_CUPS, (-80, 640));                       // dev21: the garden table in the Uncle's drive
		for (int k = 0; k < 3; k++) Actor.Spawn("VrkCupPickup", (cs.x - 15 + k * 15, cs.y, 0));
		Actor.Spawn("VrkCupRefill", (cs.x, cs.y, 0));
		if (testScene > 0) Console.PrintfEx(PRINT_NONOTIFY, "VRKP2 cousins arrive: %d", n);
	}

	void BuildRules()
	{
		ext.rules.Clear();
		for (int i = 1; i <= 10; i++) ext.rules.Push(i .. ". " .. StringTable.Localize("$VRK2_RULE_" .. i));
		ext.rules.Push("11. " .. StringTable.Localize("$VRK2_RULE_11"));
		Array<String> seen;
		for (int i = 0; i < koNames.Size(); i++)
		{
			String who = koNames[i];
			String line;
			if (seen.Find(who) < seen.Size()) line = String.Format(StringTable.Localize("$VRK2_RULE_KO_AGAIN"), StringTable.Localize("$VRK2_WHO_" .. who));
			else line = String.Format(StringTable.Localize("$VRK2_RULE_KO"), StringTable.Localize("$VRK2_THE_" .. who));
			seen.Push(who);
			ext.rules.Push((12 + i) .. ". " .. line);
		}
		ext.rulesNew = 1 + koNames.Size();
		conductNote = true;
	}

	override bool KnockedOut(VrkCrowd c)
	{
		String who = "COUSIN";
		if (c is "VrkUncle") who = "UNCLE";
		else if (c is "VrkLandlord") who = "LANDLORD";
		else if (c is "VrkCook") who = "COOK";
		else if (c is "VrkSon") who = "SON";
		koNames.Push(who);
		if (who == "UNCLE") VrkDiary.Spoil("fob");      // DIARY (b11): the Uncle knocked out
		Save();
		Console.PrintfEx(PRINT_NONOTIFY, "VRKP2 knocked out %s (logged: %d)", who, koNames.Size());
		h.barkCooldown = 0;
		h.Bark(who .. ": " .. StringTable.Localize("$VRK_C_SORRY"), true, c);
		h.Narrate("V2_LOGGED");
		return true;
	}

	override void SceneEnded(Name id)
	{
		let p = h.Hero();
		if (id == 'p2map')
		{
			if (!ext.world.busRide) { ext.world.busRide = true; h.StartScene('h_bus'); return; }
			Arrive(); return;
		}
		if (id == 'h_bus') { Arrive(); return; }
		if (id == 'h_checkin')
		{
			goodAnswer = ext.Choice("checkin") == 1;
			SetStage(HS_DINNER);
			if (h.audrey != null) { h.audrey.following = false; h.audrey.Destroy(); h.audrey = null; }   // off to her next appointment
			if (tray != null) tray.bInvisible = false;
			return;
		}
		if (id == 'h_dinner') { SetStage(HS_BED); return; }
		if (id == 'h_bed') { SetStage(HS_NOTE); return; }
		if (id == 'h_note')
		{
			if (p != null) p.GiveInventory("VrkNoteBag", 1);
			SetStage(HS_STEALTH);
			sonSaid = false;
			granTimer = 0;
			return;
		}
		if (id == 'h_drop')
		{
			if (ext.Choice("rude") == 1)
			{
				// it bounced: the bag comes back over the fence; write it again
				SetStage(HS_NOTE);
				if (p != null) p.TakeInventory("VrkNoteBag", 1);
				return;
			}
			if (p != null) p.TakeInventory("VrkNoteBag", 1);
			VrkDiary.Award("MAP02", "letter");      // DIARY (b11): the note went over (spoiled if rude the first time or caught)
			h.StartScene('h_towel');
			return;
		}
		if (id == 'h_towel') { SetStage(HS_SUGGEST); return; }
		if (id == 'h_suggest') { SetStage(HS_FOB); return; }
		if (id == 'h_turned')
		{
			SetStage(HS_HOME);
			if (uncle != null) uncle.dazzling = false;
			// the Landlord waits in the hall
			if (landlord != null) { if (landlord.health <= 0) landlord.GetUp(); landlord.PlaceAt(SpotPos(SP_HALL, (480, 440)), 270); }
			return;
		}
		if (id == 'h_folder')
		{
			SetStage(HS_LETTER);
			// dev21 (playtest five C4): he steps back out of the way, into the living room, and lets him past
			if (landlord != null) { landlord.PlaceAt((760, 880), 0); Console.PrintfEx(PRINT_NONOTIFY, "VRKD21 the Landlord steps back out of the hall"); }
			Banner("$D21_HINT_LETTER");
			return;
		}
		if (id == 'h_letter') { h.StartScene('b7_street'); return; }                              // B7: the street fight first
		if (id == 'b7_streetdone') { streetOn = false; SetStage(HS_JAKE); jakeWait = 0; return; }
		if (id == 'h_jake') { SetStage(HS_DONE); return; }
	}

	// =================================================================================================== B7: the street
	// After the first Letter the lads from the cinema alley turn up in his street, twelve in three waves (at most eight
	// up at once), Spark Fist and Mind Beam only. A checkpoint first; a knock-out puts him back at the front door with
	// the street emptied and the fight started again. The arena is the street, the front yard and the foot of the drive.
	void StartStreet(bool fresh)
	{
		let p = h.Hero();
		if (p == null) return;
		if (street != null) { street.EndArena(); street = null; }
		h.Put(944, 480, 270);                                        // dev21: out of the front door of the one house
		VrkSpells.Grant(p, "spark");
		VrkSpells.Grant(p, "beam", true);
		let f = p.FindInventory("VrkFocus");
		if (f != null) f.Amount = f.MaxAmount;
		// VrkB7Arena: the checkpoint, the waves (VrkHorde, at most eight up), and after a knock-out the same fight again
		street = VrkB7Arena.Make("the street", (16, 16), (2000, 600), 6);   // B8: six up at most (was 8); dev21: the new front yard
		street.Add("VrkFoeAlleyLad", 4).Add("VrkFoeAlleyLad", 4).Add("VrkFoeAlleyLad", 4);
		street.Spot((60, 90)).Spot((1900, 90)).Spot((1800, 470)).Spot((1200, 40)).Spot((60, 330));
		street.gap = 60;
		street.Begin();
		streetOn = true;
		streetTics = 0;
	}

	void StreetTick(PlayerPawn p)
	{
		if (street == null) { StartStreet(false); return; }
		streetTics++;
		if (street.Done())
		{
			street = null;
			streetOn = false;
			Console.PrintfEx(PRINT_NONOTIFY, "VRKB7 street fight over after %d s, health %d", streetTics / 35, p.health);
			h.StartScene('b7_streetdone');
		}
	}

	// =================================================================================================== HUD
	override String Objective() const
	{
		switch (stage)
		{
		case HS_CHECKIN: return StringTable.Localize("$VRK2_OBJ_CHECKIN");
		case HS_DINNER: return StringTable.Localize("$VRK2_OBJ_DINNER");
		case HS_BED: return StringTable.Localize("$D21_OBJ_BED");
		case HS_NOTE: return StringTable.Localize(ext.Choice("rude") == 1 ? "$D21_OBJ_REWRITE" : (goodAnswer ? "$D21_OBJ_NOTE_HINT" : "$D21_OBJ_NOTE"));
		case HS_STEALTH: return StringTable.Localize("$VRK2_OBJ_STEALTH");
		case HS_SUGGEST: return StringTable.Localize("$VRK2_OBJ_SUGGEST");
		case HS_FOB: return StringTable.Localize("$VRK2_OBJ_FOB");
		case HS_TURN: return StringTable.Localize("$VRK2_OBJ_TURN");
		case HS_HOME: return StringTable.Localize("$VRK2_OBJ_HOME");
		case HS_LETTER:
			if (streetOn && street != null) return String.Format(StringTable.Localize("$B7_OBJ_STREET"), street.Left());   // B7
			return StringTable.Localize("$D21_OBJ_LETTER");
		case HS_JAKE: if (ext.Choice("pmseen") != 1) return StringTable.Localize("$VRK2_OBJ_NEWS"); break;
		case HS_DONE: return StringTable.Localize("$VRK2_OBJ_DONE");
		}
		return "";
	}

	override void Render(RenderEvent e, int sw, int sh)
	{
		// blue light through his window: the screen itself pulses while he is in his room at night
		let pl = players[consoleplayer].mo;
		if (pl != null && night && BlueOnRoomUi() && RoomName(pl.pos.xy) == "His room")
			Screen.Dim(0x3050FF, 0.08 + 0.12 * abs(sin(level.maptime * 5.0)), 0, 0, sw, sh);
		if (!h.scActive) VrkD21Banner.Draw(bannerKey, bannerTics, sw, sh);      // dev21: the big hints (C1)
		// what he is carrying, under the objective
		double u = sh / 400.0;
		double y = 30 * u;
		if (pl != null)
		{
			static const String carry[] = { "VrkNoteBag", "VrkCarFob" };
			double x = sw - 40 * u;
			for (int i = 0; i < 2; i++)
			{
				let it = pl.FindInventory(carry[i]);
				if (it == null) continue;
				TextureID t = it.Icon;
				if (t.IsValid()) Screen.DrawTexture(t, false, x, y, DTA_DestWidthF, 26 * u, DTA_DestHeightF, 26 * u, DTA_TopOffset, 0, DTA_LeftOffset, 0);
				x -= 30 * u;
			}
		}
		// the status effect after the folder
		if (conductNote && !h.scActive)
		{
			Font f = h.SpeechFont(sh);
			int sc = h.SpeechScale(sh);
			String t = StringTable.Localize("$VRK2_CONDUCT_NOTE");     // dev17: was $VRK2_CONDUCT, which language.p2 defines twice (the gauge's label won)
			double w = f.StringWidth(t) * sc;
			double fh = f.GetHeight() * sc;
			double x = sw - w - fh * 1.5, ty = sh - fh * 1.8 - (StatusBar != null ? sh - StatusBar.GetTopOfStatusbar() : 0);
			Screen.Dim(0x401010, 0.65, int(x - fh * 0.5), int(ty - 2), int(w + fh), int(fh + 4));
			h.SpeechText(f, x, ty, t, Color(255, 0xFF, 0xC0, 0xA0), 1.0, sc);
		}
	}

	clearscope bool BlueOnRoomUi() const { return stage >= HS_BED && stage < HS_TURN && civic != null && civic.lightOn; }

	// The sleep gauge on the three-in-the-morning still: every pulse of blue knocks it back down.
	override void DrawOverStill(String still, double px, double py, double pw, double ph)
	{
		if (still != "CSBLUE" && still.Left(5) != "C31BL") return;
		double k = abs(sin(level.maptime * 5.0));
		Screen.Dim(0x1030FF, 0.10 + 0.22 * k, int(px), int(py), int(pw), int(ph));
		int sh = Screen.GetHeight();
		Font f = h.SpeechFont(sh);
		int sc = h.SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		double bw = pw * 0.28, bh = fh * 0.9;
		double bx = px + pw * 0.68, by = py + ph * 0.86;
		double fill = 0.15 + 0.35 * ((level.maptime % 70) / 70.0) * (1.0 - k);
		h.FlatBox(bx - fh * 0.5, by - fh * 1.6, bw + fh, bh + fh * 2.1, true, 0.85);
		h.SpeechText(f, bx, by - fh * 1.3, StringTable.Localize("$VRK2_SLEEP"), Color(255, 0xD8, 0xD0, 0xBC), 1.0, sc);
		Screen.Dim(0x101018, 1.0, int(bx), int(by), int(bw), int(bh));
		Screen.Dim(0x7090FF, 1.0, int(bx), int(by), int(bw * fill), int(bh));
	}

	// dev21: the one house (tools/house_layout.py)
	override String RoomName(Vector2 at) const
	{
		double x = at.x, y = at.y;
		if (y < 256) return "Street";
		if (x < 0) return "The Uncle's drive";
		if (x >= 32 && x <= 400 && y >= 1024 && y <= 1400) return "His room";
		if (x >= 32 && x <= 400 && y >= 400 && y <= 624) return "The Son's room";
		if (x >= 32 && x <= 160 && y > 624 && y < 1024) return "Landing";
		if (x > 160 && x < 416 && y >= 720 && y <= 800) return "Stairs";
		if (x >= 416 && x <= 864 && y >= 640 && y <= 1008) return "Living room";
		if (x >= 416 && x <= 864 && y > 1008 && y <= 1296) return "Dining room";
		if (x > 864 && x <= 1008 && y >= 640 && y <= 1296) return "Hall";
		if (x > 1008 && x <= 1408 && y >= 880 && y <= 1296) return "Kitchen";
		if (x > 1008 && x <= 1616 && y >= 640 && y < 880) return "Garage";
		if (y < 640) return "Front yard";
		if (y >= 1312 && y < 1416) return "Patio";
		if (y >= 1416 && y < 1432) return "Garden wall";
		if (y >= 1432) return "Garden";
		return "?";
	}

	// =================================================================================================== cheats menu
	override void Skip(int k)
	{
		if (h.scActive) h.SkipScene();
		RunTest(150 + k);
	}

	// =================================================================================================== test harness
	// MAP02 scenes (address: +set vrk_scene N, with +set vrk_step / vrk_autoadv / vrk_hold / vrk_pick):
	//  101 travel map, the first time (cursor on the City)     102 travel map, cursor on place vrk_step (locked ones say why)
	//  103 the mind beam to the City and Ottawa (vrk_step: freeze at that many tics, with vrk_hold 1)
	//  104 the end of Part 2 on the map: Scandinavia appears    105 the Canada page, cursor on West Virginia
	//  110 a room (vrk_step 0 street, 1 front yard, 2 his room, 3 hall, 4 kitchen, 5 living room, 6 patio, 7 garden,
	//      8 the Uncle's drive, 9 the Son's room)
	//  111 the household side by side                          112 the check-in   113 dinner   114 three in the morning
	//  115 the note (writing desk)                               116 the stealth stretch (night, in the hall)
	//  117 the Cousins in the drive                              118 the fob dropped: turn the car round
	//  119 the Landlord and the folder                           120 the first Letter   121 Jake rings
	//  130 the whole of Part 2, scripted (teleports, dialogue auto-advances: needs vrk_autoadv)
	//  131 travel: MAP02 -> the City -> back (hub state check)
	//  160 his room: vrk_step 0 the door view, 1-3 E on a photo / baby photo / the elf queen (Audrey in the room)
	override void RunTest(int n)
	{
		let p = h.Hero();
		testScene = n;
		Console.PrintfEx(PRINT_NONOTIFY, "VRKP2 running test scene %d", n);
		int stp = CVar.FindCVar("vrk_step").GetInt();
		switch (n)
		{
		case 101: stage = HS_MAP; h.StartScene('p2map'); break;
		case 102: case 105:
			stage = HS_DONE; ext.world.Open("CRESCENT");
			h.StartScene('h_travel');
			if (n == 105) { ext.mapPage = 1; ext.mapCur = VrkPlaces.Find("WESTVA"); }
			else { ext.mapCur = clamp(stp, 0, VrkPlaces.COUNT - 1); ext.mapPage = VrkPlaces.Page(ext.mapCur); }
			break;
		case 103: stage = HS_LETTER; h.Put(130, 1330, 180); h.StartScene('h_letter', 21); break;
		case 104: stage = HS_JAKE; ext.world.Reveal("OTTAWA"); h.StartScene('h_jake', 6); break;
		case 110:
		{
			static const int rx[] = { 944, 944, 300, 944, 1300, 600, 900, 500, -300, 330 };       // dev21: the one house
			static const int ry[] = { 140, 450, 1100, 700, 950, 760, 1350, 1490, 330, 560 };
			static const int ra[] = { 90, 90, 135, 90, 135, 60, 0, 180, 60, 200 };
			// pictures without his commentary over them
			static const String quiet[] = { "V2_ROOM", "V2_KITCHEN", "V2_GRANNAR", "V2_DRIVE", "V2_HOUSE", "V2_STEALTH", "V2_WALL" };
			for (int q = 0; q < 7; q++) h.narPlayed.Push(quiet[q]);
			int k = clamp(stp, 0, 9);
			stage = HS_DINNER;
			if (h.audrey) { h.audrey.Destroy(); h.audrey = null; }
			h.Put(rx[k], ry[k], ra[k]);
			if (CVar.FindCVar("vrk_hold").GetBool()) { night = true; ApplyLights(); }
			break;
		}
		case 160:
		{
			// his room (Chris's playtest, 1 Dec 2026): vrk_step 0 from the door, 1 a woman's photo over the bed,
			// 2 a baby photo, 3 the elf queen, 4 the desk corner; 1-3 press E on the picture with Audrey in the room
			stage = HS_DINNER;
			h.narPlayed.Push("V2_ROOM");
			static const int qx[] = { 104, 300, 300, 150, 130 };                                   // dev21: his room upstairs
			static const int qy[] = { 1040, 1180, 1180, 1250, 1300 };
			static const int qa[] = { 90, 42, 53, 112, 150 };
			if (stp == 5)
			{
				// dev21: Shalom's postcard (SHALOM_1): face it, E
				h.Put(140, 1300, 90);
				Console.PrintfEx(PRINT_NONOTIFY, "VRKD21 postcard test: facing %d", postcard ? postcard.Facing(p) : -1);
				if (postcard) TalkTo(postcard);
				Console.PrintfEx(PRINT_NONOTIFY, "VRKD21 postcard test: in his pocket %d", p ? p.CountInv("VrkPostcard") : -1);
				break;
			}
			int k = clamp(stp, 0, 4);
			h.Put(qx[k], qy[k], qa[k]);
			if (h.audrey) { h.audrey.SetOrigin(k == 0 ? (150, 1100, 128) : (220, 1150, 128), false); h.audrey.angle = 0; }
			if (k >= 1 && k <= 3 && p)
			{
				let w = WallPicFor(p);
				Console.PrintfEx(PRINT_NONOTIFY, "VRKP2 looking at picture %s", w ? String.Format("kind %d at %.0f,%.0f", w.Kind(), w.pos.x, w.pos.y) : "none");
				if (w) TalkTo(w);
			}
			break;
		}
		case 111:
		{
			stage = HS_DONE;
			h.narPlayed.Push("V2_DRIVE"); h.narPlayed.Push("V2_HOUSE");
			h.Put(1200, 220, 90);
			static const String who[] = { "VrkLandlord", "VrkCook", "VrkUncle", "VrkSon", "VrkCousin" };
			for (int i = 0; i < 5; i++)
			{
				let c = Actor.Spawn(who[i], (1200 - 150 + i * 60, 360, 0));
				if (c) { c.angle = 270 + stp * 45; c.bDormant = true; }
			}
			let g = Actor.Spawn("VrkGran", (1200 + 165, 360, 0));
			if (g) { g.angle = 270 + stp * 45; VrkGran(g).wantAngle = g.angle; }
			if (h.audrey) { h.audrey.SetOrigin((1200 - 215, 360, 0), false); h.audrey.angle = 270; }
			if (civic) civic.SetLight(true);
			break;
		}
		case 112: stage = HS_CHECKIN; h.Put(944, 480, 90); TalkTo(h.audrey); break;
		case 113: SkipTo(HS_DINNER); h.Put(104, 900, 90); TalkTo(tray); break;
		case 114: SkipTo(HS_BED); h.Put(230, 1300, 0); TalkTo(bed); break;
		case 115: SkipTo(HS_NOTE); h.Put(130, 1330, 180); h.StartScene('h_note', stp); break;
		case 116:
		{
			SkipTo(HS_STEALTH);
			static const int sx[] = { 96, 600, 1224, 60, 70 };                                     // dev21: landing, living room, patio, by the fence, its far end
			static const int sy[] = { 900, 760, 1350, 1490, 1562 };
			static const int sa[] = { 270, 0, 90, 180, 200 };
			int k = clamp(stp, 0, 4);
			h.Put(sx[k], sy[k], sa[k]);
			if (CVar.FindCVar("vrk_hold").GetBool()) { static const String quiet[] = { "V2_STEALTH", "V2_WALL", "V2_GRANNAR", "V2_KITCHEN" }; for (int q = 0; q < 4; q++) h.narPlayed.Push(quiet[q]); }
			break;
		}
		case 117: SkipTo(HS_FOB); h.Put(-300, 300, 90); break;
		case 118: SkipTo(HS_FOB); h.Put(-300, 900, 90); if (uncle) uncle.DropFob(); break;
		case 119: SkipTo(HS_HOME); h.Put(944, 500, 90); break;
		case 120: SkipTo(HS_LETTER); h.Put(130, 1330, 180); h.StartScene('h_letter', stp); break;
		case 121: SkipTo(HS_JAKE); h.Put(600, 800, 0); break;
		case 170:     // B7: the street fight (vrk_step 1: god mode; the core's dp_bot 1 fights it for real)
			SkipTo(HS_LETTER);
			if (p) { VrkSpells.Grant(p, "spark"); VrkSpells.Grant(p, "beam"); }
			if (stp == 1 && p && p.player) p.player.cheats |= CF_GODMODE;
			h.StartScene('b7_street');
			break;
		case 154: SkipTo(HS_FOB); break;
		case 150: SkipTo(HS_SUGGEST); if (couch) h.Put(couch.pos.x, couch.pos.y - 70, 90); h.StartScene('h_nap'); break;        // the nap
		case 151: stage = HS_MAP; h.StartScene('h_bus'); break;                                                                  // Hold her hand?
		case 152: SkipTo(HS_JAKE); if (tv) h.Put(tv.pos.x + 90, tv.pos.y, 180); h.StartScene('h_news'); break;              // the news, before writing
		case 153: SkipTo(HS_JAKE); ext.SetChoice("pmletter", 1); if (tv) h.Put(tv.pos.x + 90, tv.pos.y, 180); h.StartScene('h_news'); break;   // after
		case 140:
		{
			// one scene at one step, for pictures: vrk_step = scene * 100 + step (vrk_hold 1 keeps it there)
			static const Name scn[] = { 'h_checkin', 'h_dinner', 'h_bed', 'h_note', 'h_drop', 'h_towel', 'h_suggest', 'h_turned', 'h_folder', 'h_letter', 'h_jake', 'h_caught' };
			static const int stg[] = { HS_CHECKIN, HS_DINNER, HS_BED, HS_NOTE, HS_STEALTH, HS_STEALTH, HS_SUGGEST, HS_TURN, HS_HOME, HS_LETTER, HS_JAKE, HS_STEALTH };
			static const int px[] = { 944, 104, 230, 130, 60, -150, -290, -360, 944, 130, 600, 600 };   // dev21: the one house
			static const int py[] = { 480, 900, 1300, 1330, 1490, 300, 950, 1190, 750, 1330, 800, 800 };
			static const int pa[] = { 90, 90, 0, 180, 180, 90, 90, 0, 90, 180, 0, 0 };
			int k = clamp(stp / 100, 0, 11);
			SkipTo(stg[k]);
			if (k == 7 && p) p.GiveInventory("VrkCarFob", 1);
			h.Put(px[k], py[k], pa[k]);
			if (k == 8 && landlord) landlord.PlaceAt((944, 900), 270);
			if (k == 6 && uncle) uncle.PlaceAt((-290, 1100), 270);
			h.StartScene(scn[k], stp % 100);
			break;
		}
		case 142:
		{
			// knock-outs are logged: two Cousins and the Uncle, then the folder's house rules
			SkipTo(HS_FOB);
			int n = 0;
			let it = ThinkerIterator.Create("VrkCousin");
			Actor c;
			Array<Actor> hit;
			while ((c = Actor(it.Next())) != null) if (n++ < 2) hit.Push(c);
			if (uncle) hit.Push(uncle);
			for (int i = 0; i < hit.Size(); i++) hit[i].DamageMobj(null, p, 1000, 'Melee', DMG_FORCED);
			h.Put(944, 750, 90);
			if (landlord) landlord.PlaceAt((944, 900), 270);
			SetStage(HS_HOME);
			h.StartScene('h_folder', 3);
			break;
		}
		case 143:
			// a note that is too rude bounces back: write it again
			SkipTo(HS_STEALTH);
			ext.SetChoice("rude", 1);
			h.Put(60, 1490, 180);
			h.StartScene('h_drop');
			break;
		case 130: { let ac = CVar.FindCVar("b7_auto"); if (ac != null && CVar.FindCVar("dp_bot").GetInt() == 0) ac.SetInt(1); }   // B7: the street fight fought by the harness
			frStep = 0; frWait = 30; stage = HS_MAP; h.StartScene('p2map'); if (p && p.player) p.player.cheats |= CF_GODMODE; break;
		case 131: frStep = 0; frWait = 30; stage = HS_DONE; break;
		default:
			if (n >= 151 && n <= 158) SkipTo(n - 150 + HS_CHECKIN);
			break;
		}
	}

	// Put the world in the state it is in at the start of a beat (as if the earlier beats were played).
	void SkipTo(int s)
	{
		let p = h.Hero();
		if (h.audrey != null && s > HS_CHECKIN) { h.audrey.Destroy(); h.audrey = null; }
		if (s > HS_DINNER && tray != null) tray.bInvisible = true;
		night = s >= HS_NOTE && s <= HS_STEALTH;
		if (s == HS_NOTE || s == HS_STEALTH) SceneEvent("night");
		ApplyLights();
		if (s == HS_STEALTH && p) p.GiveInventory("VrkNoteBag", 1);
		if (s >= HS_SUGGEST)
		{
			if (towel == null && civic != null) towel = VrkTowel(Actor.Spawn("VrkTowel", civic.pos));
			SceneEvent("weeklater");
			if (uncle != null) uncle.PlaceAt(civic != null ? civic.pos.xy + (-40, -90) : (-290, 1100), 0);
		}
		if (s >= HS_FOB) SpawnCousins();
		if (s >= HS_HOME && civic != null) { civic.angle += 180; uncle.dazzling = false; }
		if (s >= HS_HOME && landlord != null) landlord.PlaceAt(SpotPos(SP_HALL, (480, 440)), 270);
		if (s >= HS_JAKE) ext.world.Reveal("OTTAWA");
		SetStage(s);
		if (s == HS_JAKE) jakeWait = 0;
	}

	override void TestTick(int t)
	{
		let p = h.Hero();
		if (p == null) return;
		if (testScene == 130) FullRun(p, t);
		if (testScene == 131) HubRun(p, t);
		if (testScene == 154) FobTest(p, t);
		if (testScene == 116 && t % 70 == 0)
			Console.PrintfEx(PRINT_NONOTIFY, "VRKP2 stealth t %d gran angle %.0f watching %d caught %d", t, gran ? gran.angle : -1, granWatching, caughtTics);
	}

	// 154: the fob as a player meets it: a real thrown cup at the Uncle, walking over the fob, then E at the car
	void FobTest(PlayerPawn p, int t)
	{
		if (t == 10 && uncle)
		{
			h.Put(uncle.pos.x - 10, uncle.pos.y - 200, 90);
			p.angle = p.AngleTo(uncle);
			p.GiveInventory("VrkCupAmmo", 2);
			Console.PrintfEx(PRINT_NONOTIFY, "VRKP2FOB uncle at %.0f %.0f has fob %d, cups %d", uncle.pos.x, uncle.pos.y, uncle.hasFob, p.CountInv("VrkCupAmmo"));
		}
		if (t == 30 && uncle) { p.angle = p.AngleTo(uncle); h.FirePlayerWeapon("VrkThrowCup"); }
		if (t == 90) Console.PrintfEx(PRINT_NONOTIFY, "VRKP2FOB after the throw: has fob %d, fob on the ground %d", uncle ? uncle.hasFob : -1, h.FindClass("VrkCarFob") != null);
		// dev21 (C3): if the throw missed, walk up and hit him: the key must land at his feet, the arrow over it
		if (t >= 92 && t <= 160 && (t % 17) == 0 && uncle && uncle.hasFob)
		{
			h.Put(uncle.pos.x - 46, uncle.pos.y, 0);
			p.angle = p.AngleTo(uncle);
			h.FirePlayerWeapon("VrkFist");
			Console.PrintfEx(PRINT_NONOTIFY, "VRKD21 fob test: punched the Uncle at %.0f %.0f", uncle.pos.x, uncle.pos.y);
		}
		if (t == 170) { let f = h.FindClass("VrkCarFob"); let ar = h.FindClass("VrkB9HintArrow"); Console.PrintfEx(PRINT_NONOTIFY, "VRKD21 fob test: key on the ground %s, %.0f from the Uncle; hint arrow %s over %s", f ? "yes" : "no", (f && uncle) ? f.Distance2D(uncle) : -1, ar ? "up" : "none", (ar && VrkB9HintArrow(ar).follow) ? VrkB9HintArrow(ar).follow.GetClassName() : 'nothing'); }
		if (t > 100 && t < 300 && p.CountInv("VrkCarFob") == 0)
		{
			let f = h.FindClass("VrkCarFob");
			if (f && Inventory(f).Owner == null) h.BotStep(p, f.pos.xy, 6);
		}
		if (t == 300) Console.PrintfEx(PRINT_NONOTIFY, "VRKP2FOB picked up by walking over it: %d, stage %d", p.CountInv("VrkCarFob"), stage);
		if (t == 310 && civic) { h.Put(civic.pos.x - 110, civic.pos.y, 0); Console.PrintfEx(PRINT_NONOTIFY, "VRKP2FOB at the car: prompt %s", h.talkTarget ? h.talkTarget.GetClassName() : 'none'); }
		if (t == 330) Console.PrintfEx(PRINT_NONOTIFY, "VRKP2FOB at the car (west side): talk target %s", h.talkTarget ? h.talkTarget.GetClassName() : 'none');
		// keep him at the driver's door, facing it, so a real E press can be tried (west side, then east side)
		if (t > 330 && stage == HS_TURN && civic && t % 35 == 0)
		{
			bool east = t > 1400;
			h.Put(civic.pos.x + (east ? 110 : -110), civic.pos.y, east ? 180 : 0);
			if (t % 350 == 0) Console.PrintfEx(PRINT_NONOTIFY, "VRKP2FOB waiting for E at the %s side: talk target %s", east ? "east" : "west", h.talkTarget ? h.talkTarget.GetClassName() : 'none');
		}
		if (t > 330 && stage > HS_TURN && !turnedSaid) { turnedSaid = true; Console.PrintfEx(PRINT_NONOTIFY, "VRKP2FOB the car: E worked, stage %d", stage); }
	}

	void FrNext(int wait = 20)
	{
		frStep++;
		frWait = wait;
		let p = h.Hero();
		Console.PrintfEx(PRINT_NONOTIFY, "VRKP2RUN step %d stage %d room %s", frStep, stage, p ? RoomName(p.pos.xy) : "");
	}

	bool Quiet() { return !h.scActive && !h.NarBusy() && h.narQueue.Size() == 0; }

	void FullRun(PlayerPawn p, int t)
	{
		if (h.scActive) return;
		if (frWait > 0) { frWait--; return; }
		switch (frStep)
		{
		case 0: if (stage == HS_CHECKIN && Quiet()) { h.Put(944, 480, 90); TalkTo(h.audrey); FrNext(); } break;      // dev21: the one house
		case 1: if (stage == HS_DINNER && Quiet()) { h.Put(104, 900, 90); TalkTo(tray); FrNext(); } break;
		case 2: if (stage == HS_BED && Quiet()) { h.Put(230, 1300, 0); TalkTo(bed); FrNext(); } break;
		case 3: if (stage == HS_NOTE && Quiet()) { h.Put(130, 1330, 180); TalkTo(computer); FrNext(); } break;
		case 4: if (stage == HS_STEALTH) { h.Put(96, 900, 270); FrNext(40); } break;
		case 5: h.Put(1224, 1350, 90); FrNext(20); break;
		case 6: if (fence) { h.Put(120, 1520, 180); FrNext(10); } break;
		case 7: if (stage == HS_SUGGEST && Quiet()) { if (uncle) { h.Put(uncle.pos.x + 70, uncle.pos.y, 180); TalkTo(uncle); } FrNext(); }
			else if (stage == HS_STEALTH && fence && Quiet()) { h.Put(fence.pos.x + 30, fence.pos.y, 180); Console.PrintfEx(PRINT_NONOTIFY, "VRKD21 fence: drop point follows him to %.0f %.0f, talk target %s", fence.pos.x, fence.pos.y, h.talkTarget ? h.talkTarget.GetClassName() : 'none'); TalkTo(fence); }
			break;
		case 8: if (stage == HS_FOB && Quiet()) { if (uncle) uncle.DropFob(); FrNext(20); } break;
		case 9:
			if (stage == HS_FOB) { let f = h.FindClass("VrkCarFob"); if (f) { h.Put(f.pos.x, f.pos.y, 0); f.Destroy(); p.GiveInventory("VrkCarFob", 1); } }
			if (stage == HS_TURN && civic) { h.Put(civic.pos.x - 90, civic.pos.y, 0); TalkTo(civic); FrNext(); }
			break;
		case 10: if (stage == HS_HOME && Quiet()) { h.Put(944, 750, 90); FrNext(); } break;
		case 11: if (stage == HS_LETTER && Quiet()) { h.Put(130, 1330, 180); TalkTo(computer); FrNext(); } break;
		case 12:
			if (stage == HS_JAKE && Quiet() && ext.Choice("pmseen") != 1 && tv) { h.Put(tv.pos.x + 90, tv.pos.y, 180); TalkTo(tv); break; }
			if (stage == HS_DONE) { Console.PrintfEx(PRINT_NONOTIFY, "VRKP2RUN finished: Part 2 done %d", ext.world.p2Done); FrNext(9999); } break;
		}
	}

	void HubRun(PlayerPawn p, int t)
	{
		if (t == 20)
		{
			if (civic) civic.angle = 0;
			ext.world.p2Done = true;
			Console.PrintfEx(PRINT_NONOTIFY, "VRKP2HUB MAP02 first visit: civic angle %.0f, travelling to the City", civic ? civic.angle : -1);
			ext.pendingMap = "MAP01"; ext.world.arriving = "CITY";
			ext.SceneEnded('travel');
		}
	}
}
