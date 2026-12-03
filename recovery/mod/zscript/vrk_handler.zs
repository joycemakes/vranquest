// The quest of episode one (DESIGN.md sections 1 to 6), the scene player (dialogue box, cutscenes, cards), Audrey's
// barks, checkpoints, the music, the view key, and a test harness that only runs when the vrk_scene CVar is set.

class VrkHandler : EventHandler
{
	// quest stages, in order
	const ST_INTRO = 0;
	const ST_MEET = 1;
	const ST_GOIN = 2;
	const ST_CONCOURSE = 3;
	const ST_DEV = 4;
	const ST_SCOOP = 5;
	const ST_SEATS = 6;
	const ST_FILM = 7;
	const ST_BRAWL = 8;
	const ST_DMINTRO = 9;
	const ST_DM = 10;
	const ST_ESCAPE = 11;
	const ST_S2 = 12;
	const ST_ALLEY = 13;
	const ST_END = 14;

	// VrkSpot args[0]
	const SPOT_BRAWL = 1;
	const SPOT_DM = 2;
	const SPOT_S2 = 3;
	const SPOT_SEAT_VRAN = 4;
	const SPOT_SEAT_AUD = 5;
	const SPOT_TEST = 9;

	// fights
	const FIGHT_BRAWL = 1;
	const FIGHT_DMADDS = 2;
	const FIGHT_S2 = 3;

	// doors (sector tags, see tools/build_map.py)
	const TAG_FRONT = 5;
	const TAG_TURNSTILE = 10;
	const TAG_SCREEN1 = 20;
	const TAG_STAGEDOOR = 25;
	const TAG_SCREENEXIT = 50;

	const BARK_GAP = 420;        // 12 seconds between barks
	const BARK_SHOW = 105;

	int stage;
	VrkAudrey audrey;
	VrkExt ext;                    // P2: Part 2 and the travel map (zscript/vrk_ext.zs)
	String scCardKey;              // dev22: the LANGUAGE key of the card on screen (VrkB22Cards)
	VrkMini mini;                  // a mini-game on screen (zscript/vrk_mini.zs); scene mode 6
	int miniResult;                // the last one's result (2 good, 1 fair, 0 miss; 3 the gold band)
	int miniMovePrev;
	VrkDutyManager manager;
	VrkGlowSeats glowSeats;
	VrkBusStop busStop;
	int tic;

	// ---- scene player
	Array<String> sc;
	int scPos;
	bool scActive;
	Name scId;
	int scMode;           // 1 line, 2 card, 3 word, 4 wait
	String scStill;
	String scSpeaker;
	String scText;
	String scExpr;
	Actor scActor;
	int scTics;
	int scWait;
	int prevButtons;
	int useHeld;
	bool needRelease;
	int flashTics;

	// ---- barks
	String barkText;
	String barkSpeaker;
	Actor barkActor;
	int barkTics;
	int barkCooldown;
	int followBarkTimer;
	bool lowBarked;
	bool enemyBarked;
	bool cupBarked;

	// ---- brawl
	Array<String> waves;
	int waveIdx;
	int waveTimer;
	int brawlLeft;
	int brawlTotal;
	int dmTimer;
	int spotCursor;

	// ---- checkpoint and knock-outs
	bool cpValid;
	int cpStage;
	Vector3 cpPos;
	double cpAngle;
	int cpHealth;
	int cpCup, cpTub, cpSign;
	int koKind;           // 0 none, 1 Vran, 2 Audrey
	int koTics;
	String koMsg;
	int checkpointNote;
	String lookText;               // what he sees when he presses E on a thing (ShowLook)
	int lookTics;

	bool storeDone;
	// Vran's own barks (beside his face on the status bar)
	String vbarkText;
	String vbarkLast;
	int vbarkTics;
	int vbarkCooldown;
	int apologyTimer;
	int getUpTimer;
	bool lowVBarked;
	int finishTimer;
	bool audreyHud;

	// ---- test harness
	int testScene;
	int testTimer;
	Actor testActor;
	bool noAudreyHeal;             // test only: Audrey keeps her plasters
	int botHeals, botFood, botStart, botDone, botLowest;
	int botFireWait;
	int frStep, frWait, frLast;

	// ---- playtest one
	Actor talkTarget;              // who (or what) Use would talk to now: the prompt shows while set
	int prevUseBtn;
	int hintTics;                  // the throwing explanation at the start of the brawl
	bool hintShown;
	bool throughFireExit;          // the objective names the fire exit until he has gone through it
	int hurtMeCooldown;
	bool botBrawlSaid;
	Array<Actor> botSkip;
	int botStuck;

	// ---- Vran's recorded narration (vrknarr.txt, written by tools/build_pk3.py; sounds vrk/nar/<ID>)
	const CHAN_NARR = 77;          // its own channel on Vran: fists and crowd sounds never cut it off
	Array<String> narIds;
	Array<int> narLens;
	Array<String> narTimes;
	Array<String> narTexts;
	Array<bool> narClip;
	Array<String> narQueue;
	Array<String> narPlayed;
	String narCur;                 // the clip playing now ("" none)
	int narTic;
	int narLen;
	bool narOwned;                 // started by a scene step (the scene waits for it)
	Array<String> narWords;        // the words of the line playing, in capitals
	Array<int> narStarts;          // the tic each word starts
	String narShown;               // the words of the line playing (for the caption)
	// ---- the characters' recorded lines (vrklines.txt; sounds vrk/line/<ID>), on the narration's channel and queue
	Array<String> lineKeys;
	Array<String> lineSpks;
	Array<String> lineIds;
	Array<int> lineLens;
	String voiceCur;
	int voiceTic, voiceLen;
	String scVoicePending;         // PT4: a line's voice held back until the clip before it ends
	String scNar;                  // the clip a card / word / narration step is waiting for
	bool scNarStarted;
	int scNarGap;

	static clearscope VrkHandler Get()
	{
		return VrkHandler(EventHandler.Find("VrkHandler"));
	}

	clearscope bool SceneOpen() const
	{
		return scActive || (koKind != 0 && koTics >= 50) || VrkP6Handler.Busy();   // P6: the desk and the choices
	}

	// =====================================================================================================
	// level start
	// =====================================================================================================
	override void WorldLoaded(WorldEvent e)
	{
		FindActors();
		NarLoad();
		if (VrkOALevel.Takes()) { if (!e.IsSaveGame) stage = 99; return; }   // OA: On Air (MAP09) runs its own story
		// Chapters: this map has been reached (an archived CVar, written out by VrkStaticHandler)
		let rc = CVar.FindCVar("vrk_reached");
		if (rc != null && rc.GetString().IndexOf(level.MapName) < 0) rc.SetString(rc.GetString() .. level.MapName .. ",");
		if (ext == null) ext = VrkExt.Create(self);                      // P2:
		if (ext.Loaded(e.IsSaveGame, e.IsReopen)) return;                // P2:
		if (VrkP6Handler.OnThisMap()) { stage = 90; return; }          // P6: MAP07 and MAP08 run their own quest
		if (e.IsSaveGame) return;
		stage = ST_INTRO;
		testScene = CVar.FindCVar("vrk_scene").GetInt();
		if (testScene > 0)
		{
			Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG test scene %d", testScene);
			return;
		}
		StartScene('intro');
	}

	void FindActors()
	{
		let it = ThinkerIterator.Create("VrkAudrey");
		audrey = null;
		Actor oaA;
		while ((oaA = Actor(it.Next())) != null) if (oaA.GetClass() == "VrkAudrey") { audrey = VrkAudrey(oaA); break; }   // OA: Audrey herself, not Lexie or Rikki
		it = ThinkerIterator.Create("VrkGlowSeats");
		glowSeats = VrkGlowSeats(it.Next());
		it = ThinkerIterator.Create("VrkBusStop");
		busStop = VrkBusStop(it.Next());
		if (glowSeats != null) glowSeats.SetGlowing(false);
	}

	Actor FindSpot(int kind, int nth = 0)
	{
		let it = ThinkerIterator.Create("VrkSpot");
		Actor a;
		int k = 0;
		while ((a = Actor(it.Next())) != null)
		{
			if (a.args[0] != kind) continue;
			if (k == nth) return a;
			k++;
		}
		return null;
	}

	int CountSpots(int kind)
	{
		let it = ThinkerIterator.Create("VrkSpot");
		Actor a;
		int k = 0;
		while ((a = Actor(it.Next())) != null) if (a.args[0] == kind) k++;
		return k;
	}

	PlayerPawn Hero() { return players[0].mo; }

	// =====================================================================================================
	// narration: Vran's own recorded voice, one clip at a time, with a word-by-word caption
	// =====================================================================================================
	static bool NarDebug()
	{
		let cv = CVar.FindCVar("vrk_nardebug");
		return cv != null && cv.GetBool();
	}

	void NarLoad()
	{
		narIds.Clear(); narLens.Clear(); narTimes.Clear(); narTexts.Clear(); narClip.Clear();
		int lump = Wads.CheckNumForFullName("vrknarr.txt");
		if (lump < 0) return;
		String all = Wads.ReadLump(lump);
		Array<String> lines;
		all.Split(lines, "\n");
		for (int i = 0; i < lines.Size(); i++)
		{
			String ln = lines[i];
			ln.Replace("\r", "");
			if (ln.Length() < 4 || ln.Left(2) == "//") continue;
			Array<String> f;
			ln.Split(f, "|");
			if (f.Size() < 5) continue;
			narIds.Push(f[0]);
			narLens.Push(f[1].ToInt());
			narTimes.Push(f[2]);
			narClip.Push(f[3] == "1");
			String t = f[4];
			for (int k = 5; k < f.Size(); k++) t = t .. "|" .. f[k];
			narTexts.Push(t);
		}
		if (NarDebug()) Console.PrintfEx(PRINT_NONOTIFY, "VRKNAR loaded %d lines", narIds.Size());
		lineKeys.Clear(); lineSpks.Clear(); lineIds.Clear(); lineLens.Clear();
		lump = Wads.CheckNumForFullName("vrklines.txt");
		if (lump < 0) return;
		all = Wads.ReadLump(lump);
		lines.Clear();
		all.Split(lines, "\n");
		for (int i = 0; i < lines.Size(); i++)
		{
			String ln = lines[i];
			ln.Replace("\r", "");
			if (ln.Length() < 4 || ln.Left(2) == "//") continue;
			Array<String> f;
			ln.Split(f, "|");
			if (f.Size() < 4) continue;
			lineKeys.Push(f[0]); lineSpks.Push(f[1]); lineIds.Push(f[2]); lineLens.Push(f[3].ToInt());
		}
		if (NarDebug()) Console.PrintfEx(PRINT_NONOTIFY, "VRKNAR loaded %d character voice lines", lineIds.Size());
	}

	int NarIndex(String id) { return narIds.Find(id) < narIds.Size() ? narIds.Find(id) : -1; }
	bool NarHas(String id) { return NarIndex(id) >= 0; }
	clearscope bool NarBusy() const { return narCur.Length() > 0; }

	// Ask for a line during play: it waits its turn (never over another clip, a story line or a knock-out).
	void Narrate(String id, bool again = false)
	{
		if (!NarHas(id)) { if (NarDebug()) Console.PrintfEx(PRINT_NONOTIFY, "VRKNAR no clip for %s (skipped)", id); return; }
		if (!again && narPlayed.Find(id) < narPlayed.Size()) return;
		if (narQueue.Find(id) < narQueue.Size() || narCur == id) return;
		narPlayed.Push(id);
		narQueue.Push(id);
		if (NarDebug()) Console.PrintfEx(PRINT_NONOTIFY, "VRKNAR trigger %s (stage %d)", id, stage);
	}

	void NarStart(String id, bool owned)
	{
		int i = NarIndex(id);
		if (i < 0) return;
		NarStop();
		voiceCur = "";
		narCur = id;
		narTic = 0;
		narLen = narLens[i];
		narOwned = owned;
		if (narPlayed.Find(id) >= narPlayed.Size()) narPlayed.Push(id);
		narWords.Clear(); narStarts.Clear();
		narShown = narTexts[i];
		String up = narTexts[i];
		up = up.MakeUpper();
		up.Split(narWords, " ", TOK_SKIPEMPTY);
		Array<String> ts;
		narTimes[i].Split(ts, ",");
		for (int k = 0; k < narWords.Size(); k++) narStarts.Push(k < ts.Size() ? ts[k].ToInt() : 0);
		Sound snd = "vrk/nar/" .. id;
		let p = Hero();
		if (p != null && narClip[i]) p.A_StartSound(snd, CHAN_NARR, CHANF_DEFAULT, 1.0, ATTN_NONE);
		if (id == "TIP_THROW") hintTics = max(hintTics, narLen + 35 * 3);     // the keys panel shows while he says it
		if (NarDebug())
			Console.PrintfEx(PRINT_NONOTIFY, "VRKNAR play %s sound %d lump %d tics %d words %d stage %d scene %s%s",
				id, int(snd), Wads.CheckNumForFullName("sounds/nar/" .. id .. ".ogg"), narLen, narWords.Size(), stage, scId,
				narClip[i] ? "" : " (caption only, no recording yet)");
	}

	clearscope bool VoiceBusy() const { return voiceCur.Length() > 0; }

	// A story line or bark is shown: if it has a recording and nothing else is being said, say it.
	bool b8InBark;        // B8: VoiceLine is being called by Bark (the speaker may say it himself)
	void VoiceLine(String key, String speaker)
	{
		if (key.Left(1) == "$") key = key.Mid(1);
		if (VrkTKGrip.StaleVoice(key)) return;
		// These revised lines have no matching recording. Keep their captions only.
		if (key == "P5_LEXIE_FRIEND" || key == "OA_LEX_FRIEND2" || key == "P5_RIKKI_JOB" || key == "OA_RIK_JOB" || key == "HOT_RIK_OUT") return;
		int i = -1;
		for (int k = 0; k < lineKeys.Size(); k++)
			if (lineKeys[k] == key && (key != "VRK_C_SORRY" || lineSpks[k] == speaker)) { i = k; break; }
		if (i < 0) return;
		Sound snd = "vrk/line/" .. lineIds[i];
		if (NarBusy() || VoiceBusy())
		{
			// B8 (playtest five B2): a bark used to be dropped whenever narration or another line was playing, which is
			// why the Lads by the Scoop were never heard; it now comes from the one who says it, on his own channel
			if (b8InBark && barkActor != null && barkActor.player == null)
			{
				barkActor.A_StartSound(snd, CHAN_VOICE, CHANF_DEFAULT, 1.0, ATTN_NORM * 0.5);
				if (NarDebug()) Console.PrintfEx(PRINT_NONOTIFY, "VRKNAR voice %s (%s) from the speaker", lineIds[i], key);
			}
			return;
		}
		let p = Hero();
		if (p != null) p.A_StartSound(snd, CHAN_NARR, CHANF_DEFAULT, 1.0, ATTN_NONE);
		voiceCur = lineIds[i]; voiceTic = 0; voiceLen = lineLens[i];
		if (NarDebug()) Console.PrintfEx(PRINT_NONOTIFY, "VRKNAR voice %s (%s)", voiceCur, key);
	}

	void VoiceStop()
	{
		if (voiceCur.Length() == 0) return;
		let p = Hero();
		if (p != null && narCur.Length() == 0) p.A_StopSound(CHAN_NARR);
		voiceCur = "";
	}

	void NarStop()
	{
		if (narCur.Length() == 0) return;
		let p = Hero();
		if (p != null) p.A_StopSound(CHAN_NARR);
		narCur = "";
		narOwned = false;
	}

	void NarTick()
	{
		if (voiceCur.Length() > 0 && ++voiceTic >= voiceLen) voiceCur = "";
		if (narCur.Length() > 0)
		{
			narTic++;
			if (narTic >= narLen) { narCur = ""; narOwned = false; }
			return;
		}
		// a queued line starts once the story is quiet
		if (narQueue.Size() == 0 || scActive || koKind != 0 || VoiceBusy()) return;
		String id = narQueue[0];
		narQueue.Delete(0);
		NarStart(id, false);
	}

	clearscope int NarWordIndex() const
	{
		int w = 0;
		for (int k = 0; k < narStarts.Size(); k++) if (narStarts[k] <= narTic) w = k;
		return w;
	}

	// =====================================================================================================
	// scenes
	// =====================================================================================================
	void StartScene(Name id, int startAt = 0)
	{
		VrkScripts.Get(id, sc);
		if (sc.Size() == 0) VrkOAScenes.Get(id, sc);   // OA: On Air's scenes
		if (sc.Size() == 0) VrkP6Scripts.Get(id, sc);                 // P6: Part 6's scenes
		if (sc.Size() == 0) VrkKtv.Get(id, sc);                       // KTV: Kevin TV (dev18)
		if (sc.Size() == 0 && ext != null) ext.Script(id, sc);          // P2:
		if (sc.Size() == 0) return;
		// PT4 (B1): Audrey's opening line ("Chris! You came. I got here forty minutes early...") went missing behind
		// "That's Audrey..." (V1_AUDREY), which is asked for as soon as she is in view and was still playing or queued
		// when he pressed E: the meeting's first line then waited unseen, and its voice was dropped. The meeting cuts
		// that narration: she says it herself now.
		if (id == 'meet')
		{
			int qa = narQueue.Find("V1_AUDREY");
			if (qa < narQueue.Size()) narQueue.Delete(qa);
			if (narCur == "V1_AUDREY") NarStop();
		}
		// a line already asked for (seen just before the scene) is said first; the scene's lines wait for it
		if (!NarBusy() && narQueue.Size() > 0) { String q = narQueue[0]; narQueue.Delete(0); NarStart(q, false); }
		scId = id;
		if (id != 'test_aud' && id != 'test_vran' && id != 'test_narr') lastScene = id;
		scPos = 0;
		scActive = true;
		scStill = "";
		scMode = 0;
		needRelease = true;
		useHeld = 0;
		Level.SetFrozen(true);
		let p = Hero();
		if (p != null) p.vel = (0, 0, 0);
		HideHands(true);
		// test harness: jump to a step, running the earlier steps silently
		while (scPos < startAt && scPos < sc.Size())
		{
			RunStep(sc[scPos], true);
			scPos++;
		}
		Advance();
	}

	// Process steps until one waits for the player (or the scene ends).
	void Advance()
	{
		scNar = "";
		VoiceStop();
		while (scPos < sc.Size())
		{
			String st = sc[scPos];
			scPos++;
			if (RunStep(st, false)) return;
		}
		EndScene();
	}

	// Returns true when the step waits.
	bool RunStep(String st, bool silent)
	{
		Array<String> w;
		st.Split(w, " ");
		String cmd = w[0];
		String arg = w.Size() > 1 ? w[1] : "";
		if (cmd == "ktvrandom") { if (!silent) VrkKtv.Roll(self); return false; }
		if (ext != null) { int xr = ext.Step(w, silent); if (xr >= 0) return xr == 1; }   // P2:
		{ int c24 = Cs24Motion.RunStep(self, w, silent); if (c24 >= 0) return c24 == 1; }   // CS24 (dev24): stop-motion shots
		if (cmd == "still") { scStill = arg; return false; }
		if (cmd == "nostill") { scStill = ""; return false; }
		if (cmd == "do") { SceneEvent(arg); return false; }
		if (cmd == "flash") { if (!silent) flashTics = 30; return false; }
		if (silent) return false;
		scTics = 0;
		scNar = "";
		scNarStarted = false;
		scNarGap = 0;
		String narArg = w.Size() > 2 ? w[2] : "";
		if (cmd == "finalquote" || cmd == "blackout")
		{
			NarStop(); VoiceStop(); scVoicePending = "";
			scStill = ""; scSpeaker = ""; scCardKey = "";
			scMode = cmd == "finalquote" ? 7 : 8;
			scWait = scMode == 7 ? 280 : 88;
			scText = scMode == 7 ? StringTable.Localize("$" .. arg) : "";
			if (scMode == 7) S_ChangeMusic("VREND");
			Console.PrintfEx(PRINT_NONOTIFY,"VRKENDING %s at=%d duration=%d",cmd,level.maptime,scWait);
			return true;
		}
		if (cmd == "card")
		{
			scMode = 2;
			scCardKey = arg;                                             // dev22: CARD_<key> is drawn instead when it exists
			scText = StringTable.Localize("$" .. arg);
			scSpeaker = "";
			if (NarHas(narArg)) scNar = narArg;
			return true;
		}
		if (cmd == "word")
		{
			scMode = 3;
			scText = StringTable.Localize("$" .. arg);
			scWait = 60;
			if (NarHas(narArg)) scNar = narArg;
			else A_StartSoundAtPlayer("misc/chat");
			return true;
		}
		if (cmd == "hallchase")
		{
			if (silent || !VrkMini.UseArcade()) return false;
			Array<String> opts;
			mini = VrkMini.Begin(VrkMini.M_ARCADE, 'hallchase', "", opts);
			mini.StartArcade("chase", "parliament");
			scMode = 6; scSpeaker = ""; scText = "";
			return true;
		}
		if (cmd == "skisession")
		{
			if (silent || !VrkMini.UseArcade()) return false;
			Array<String> opts;
			Name courseKey = "ski_" .. arg;
			mini = VrkMini.Begin(VrkMini.M_ARCADE, courseKey, "", opts);
			mini.StartArcade("ski", arg);
			scMode = 6; scSpeaker = ""; scText = "";
			return true;
		}
		if (cmd == "skiescape")                        // b12 QS: the ski chase back to the bus (web page "ski")
		{
			if (silent || !VrkMini.UseArcade()) return false;
			Array<String> opts;
			mini = VrkMini.Begin(VrkMini.M_ARCADE, 'skiescape', "", opts);
			mini.StartArcade("ski", "scandinavia");
			scMode = 6; scSpeaker = ""; scText = "";
			return true;
		}
		if (cmd == "aimbeam")
		{
			// Aim the beam: one call, VrkMini.AimBeam, so a different game can be swapped in there later
			if (silent) { MiniStore('aim', 2); return false; }
			mini = VrkMini.AimBeam(arg);
			scMode = 6; scSpeaker = ""; scText = "";
			if (NarDebug() || testScene > 0) Console.PrintfEx(PRINT_NONOTIFY, "VRKMINI start aimbeam %s", arg);
			return true;
		}
		if (cmd == "mini")
		{
			// mini KIND NAME TITLEKEY [ARGS...]: the scene waits for the mini-game; its result is kept under NAME
			if (silent || w.Size() < 4) { MiniStore(w.Size() > 2 ? w[2] : "mini", 1); return false; }
			Array<String> margs;
			for (int k = 4; k < w.Size(); k++) margs.Push(w[k]);
			mini = VrkMini.Begin(VrkMini.KindOf(w[1]), w[2], w[3], margs);
			scMode = 6;
			scSpeaker = "";
			scText = "";
			if (NarDebug() || testScene > 0) Console.PrintfEx(PRINT_NONOTIFY, "VRKMINI start %s %s", w[1], w[2]);
			return true;
		}
		if (cmd == "nar")
		{
			// a narration step: Vran's voice and the caption, nothing else; without a clip, the words in a plain box
			if (NarHas(arg))
			{
				scMode = 5;
				scNar = arg;
				scSpeaker = "";
				scText = "";
				return true;
			}
			cmd = "VRK_NAR_" .. arg;
		}
		if (cmd == "wait")
		{
			scMode = 4;
			scWait = arg.ToInt();
			return true;
		}
		// a line
		if (NarDebug() && cmd.Left(8) == "VRK_NAR_")
			Console.PrintfEx(PRINT_NONOTIFY, "VRKNAR no clip for %s: shown as a plain narration box", arg);
		Array<String> kx;
		cmd.Split(kx, "|");
		String full = StringTable.Localize("$" .. kx[0]);
		scExpr = kx.Size() > 1 ? kx[1] : "talk";
		scSpeaker = "";
		scText = full;
		int c = full.IndexOf(": ");
		if (c > 0 && c < 28)                                          // P6: was 16
		{
			String who = full.Left(c);
			if (who == who.MakeUpper())
			{
				scSpeaker = who;
				scText = full.Mid(c + 2);
			}
		}
		scMode = 1;
		scActor = SpeakerActor(scSpeaker);
		scVoicePending = "";
		if (lineKeys.Find(kx[0]) < lineKeys.Size())
		{
			// PT4 (B1): a line that has to wait behind a clip still playing is voiced when that clip ends
			if (NarBusy()) scVoicePending = kx[0];
			else VoiceLine(kx[0], scSpeaker);
		}
		else A_StartSoundAtPlayer("misc/chat");
		if (testScene > 0 || NarDebug()) Console.PrintfEx(PRINT_NONOTIFY, "VRKLINE %s %s (waits for a clip: %d)", scId, kx[0], NarBusy());
		return true;
	}

	// Vran's hand drops out of view while someone is talking.
	void HideHands(bool hide)
	{
		let p = Hero();
		if (p == null || p.player == null) return;
		let psp = p.player.FindPSprite(PSP_WEAPON);
		if (psp != null) psp.y = hide ? 200 : 32;
	}

	void A_StartSoundAtPlayer(Sound snd)
	{
		let p = Hero();
		if (p != null) p.A_StartSound(snd, CHAN_AUTO, CHANF_UI, 0.5);
	}

	void EndScene()
	{
		scActive = false;
		scMode = 0;
		scNar = "";
		scStill = "";
		Level.SetFrozen(false);
		HideHands(false);
		Name id = scId;
		scId = 'none';
		SceneEnded(id);
	}

	// Hold Use for a second: run the rest silently.
	void SkipScene()
	{
		VoiceStop();         // b7: a long clip (the cinema's dancing bag, 102 s) stops with the skip, not over the next scene
		if (narOwned) NarStop();
		scNar = "";
		int dyLightsUp = sc.Find("do lightsup");                                  // DIARY (b11)
		if (scId == 'film' && dyLightsUp >= scPos && dyLightsUp < sc.Size()) VrkDiary.Spoil("reel");   // DIARY (b11): the film skipped before THE END
		while (scPos < sc.Size())
		{
			if (sc[scPos].Left(11) == "finalquote ")
			{
				String lastCard = sc[scPos++];
				RunStep(lastCard, false);
				return;
			}
			RunStep(sc[scPos], true);
			scPos++;
		}
		EndScene();
	}

	clearscope int LineChars() const { return scTics * 2; }
	clearscope bool LineDone() const { return scMode != 1 || LineChars() >= scText.Length(); }

	void SceneTick()
	{
		if (!scActive) return;
		scTics++;
		HideHands(true);
		if (scMode == 7 || scMode == 8)
		{
			if (scTics >= scWait) Advance();
			return;
		}
		int btn = players[0].original_cmd.buttons;
		bool down = (btn & (BT_USE | BT_ATTACK)) != 0;
		bool pressed = down && !needRelease && !(prevButtons & (BT_USE | BT_ATTACK));
		if (!down) needRelease = false;
		if (btn & BT_USE) useHeld++; else useHeld = 0;
		prevButtons = btn;
		prevUseBtn = btn;
		if (scMode >= 20 && ext != null) { ext.SceneInput(btn, pressed); return; }       // P2:
		// (devfix) not while a mini-game is up: the Hold games are played by holding Use, and holding it a second
		// skipped the scene and scored the Hold as "too early" (the nap, and Aim the beam with the arcade off)
		if (useHeld >= 35 && scId != 'spark' && !(scMode == 6 && mini != null))
		{
			useHeld = 0;
			needRelease = true;
			SkipScene();
			return;
		}
		// test harness: advance by itself
		int autoAdv = CVar.FindCVar("vrk_autoadv").GetInt();
		bool hold = CVar.FindCVar("vrk_hold").GetBool();
		if (!hold && autoAdv > 0 && scTics >= autoAdv && scMode != 4) pressed = true;

		// a card, word or narration step with Vran's voice: wait for the clip (Use or Fire skips it)
		if (scNar.Length() > 0)
		{
			if (!scNarStarted)
			{
				if (NarBusy() && narCur != scNar)
				{
					if (pressed) NarStop();
					scTics = 0;
					return;
				}
				NarStart(scNar, true);
				scNarStarted = true;
				scTics = 0;
				return;
			}
			if (narCur == scNar)
			{
				if (pressed) { NarStop(); Advance(); }
				return;
			}
			scNarGap++;
			int gap = scMode == 2 ? 22 : (scMode == 3 ? 4 : 8);
			if (pressed || (!hold && scNarGap >= gap && (scMode != 3 || scTics >= scWait))) Advance();
			return;
		}
		// a spoken line waits while a clip from before the scene finishes (Use or Fire cuts the clip short)
		if (scMode == 1 && NarBusy())
		{
			if (pressed) NarStop();
			scTics = 0;
			return;
		}
		if (scMode == 1 && scVoicePending.Length() > 0) { String k = scVoicePending; scVoicePending = ""; VoiceLine(k, scSpeaker); }

		if (scMode == 6 && mini != null)
		{
			int mv = 0;
			int fm = players[0].original_cmd.forwardmove, sm = players[0].original_cmd.sidemove;
			int dirNow = fm > 0 ? -1 : (fm < 0 ? 1 : (sm > 0 ? 1 : (sm < 0 ? -1 : 0)));
			if (dirNow != 0 && miniMovePrev == 0) mv = dirNow;
			miniMovePrev = dirNow;
			// the harness: decide it straight away
			int forced = CVar.FindCVar("vrk_minires").GetInt();
			if (autoAdv > 0 && mini.result < 0 && scTics >= autoAdv) mini.result = forced >= 0 ? forced : 2;
			mini.Tick(down, (btn & (BT_USE | BT_ATTACK)) != 0 && !(prevMiniBtn & (BT_USE | BT_ATTACK)), mv);
			prevMiniBtn = btn;
			if (mini.Done())
			{
				MiniStore(mini.resultName, mini.result);
				mini = null;
				Advance();
			}
			return;
		}
		if (scMode == 4)
		{
			if (scTics >= scWait) Advance();
			return;
		}
		if (scMode == 3 && scTics >= scWait && !hold) { Advance(); return; }
		if (!pressed) return;
		if (scMode == 1 && !LineDone()) { scTics = 999; return; }
		Advance();
	}

	// =====================================================================================================
	// what scenes do
	// =====================================================================================================
	void SceneEvent(String ev)
	{
		VrkOALevel.SceneEventHook(ev);   // OA:
		let p6x = VrkP6Handler.Find(); if (p6x != null) { p6x.SceneEvent(ev); return; }   // P6:
		if (ev == "conduct" && ext != null) { ext.SetChoice("pmconduct", max(0, ext.Choice("pmconduct")) + 1); return; }
		if (ext != null && ext.chapter != null && ext.chapter.SceneEvent(ev)) return;    // P2:
		if (ev == "lightsup")
		{
			// the film is over: nothing to do here yet (the attendant scene follows)
			VrkDiary.Award("MAP01", "reel");      // DIARY (dev20)
		}
		else if (ev == "spark")
		{
			let v = Vran(Hero());
			if (v != null) v.WakeSpark();
		}
	}

	void SceneEnded(Name id)
	{
		VrkOALevel.SceneEndedHook(id);   // OA:
		let p6x = VrkP6Handler.Find(); if (p6x != null) { p6x.SceneEnded(id); return; }   // P6:
		if (ext != null && ext.SceneEnded(id)) return;                    // P2:
		let p = Hero();
		if (id == 'intro')
		{
			stage = ST_MEET;
			SaveCheckpoint();
			narPlayed.Push("V1_STREET");
		}
		else if (id == 'meet')
		{
			if (audrey != null) audrey.following = true;
			Door_Open(TAG_FRONT, 16);
			stage = ST_GOIN;
		}
		else if (id == 'marge')
		{
			Door_Open(TAG_TURNSTILE, 16);
			stage = ST_CONCOURSE;
		}
		else if (id == 'popcorn')
		{
			stage = ST_DEV;
		}
		else if (id == 'dev1' || id == 'dev1b')
		{
			if (stage == ST_DEV || stage == ST_CONCOURSE) stage = ST_SCOOP;
			if (stage == ST_SCOOP) Narrate("V1_SCOOP");
		}
		else if (id == 'dev2' || id == 'dev2b')
		{
			if (p != null)
			{
				p.TakeInventory("VrkScoop", 1);
				VrkDiary.Award("MAP01", "scoop");      // DIARY (dev20)
				p.GiveInventory("VrkBurrito", 1);
			}
			Door_Open(TAG_SCREEN1, 16);
			stage = ST_SEATS;
			if (glowSeats != null) glowSeats.SetGlowing(true);
		}
		else if (id == 'film')
		{
			if (p != null) { p.angle = 270; p.ClearInterpolation(); }
			StartBrawl();
		}
		else if (id == 'dm')
		{
			stage = ST_DM;
			if (manager != null) { manager.target = p; manager.SetStateLabel("See"); }
		}
		else if (id == 'spark')
		{
			if (manager != null) manager.EndMenace();
		}
		else if (id == 'key')
		{
			stage = ST_ESCAPE;
			SetMusic();
			SaveCheckpoint();
		}
		else if (id == 's2')
		{
			SpawnScreen2();
		}
		else if (id == 'ending')
		{
			VrkFinishArea();
		}
	}

	// =====================================================================================================
	// the quest
	// =====================================================================================================
	override void WorldTick()
	{
		tic++;
		if (ext != null) ext.EveryTick();                                  // P2:
		if (testScene > 0 && tic == 3) RunTest(testScene);
		if (testScene > 0) TestTick();
		if (flashTics > 0) flashTics--;
		if (checkpointNote > 0) checkpointNote--;
		if (lookTics > 0) lookTics--;
		if (hurtMeCooldown > 0) hurtMeCooldown--;
		HintTick();
		NarTick();
		CheatTick();
		if (clongTics > 0) clongTics--;
		SceneTick();
		KnockOutTick();
		BarkTick();
		VranBarkTick();
		FinishTick();
		if (scActive || koKind != 0 || finishTimer > 0) return;
		let p = Hero();
		if (p == null) return;

		if (ext != null && ext.chapter != null) { TalkTick(p); ext.chapter.Tick(p); return; }   // P2:
		NarrationTriggers(p);
		TalkTick(p);
		// the church door across the street from the cinema
		if (!churchSaid && stage <= ST_GOIN && p.pos.y < 140 && abs(p.pos.x - 512) < 160 && abs(Actor.DeltaAngle(p.angle, 270)) < 40)
		{ churchSaid = true; VranSay("$VRK_CHURCH_LINE"); }
		TipTick(p);
		switch (stage)
		{
		case ST_MEET:
			break;                 // the meeting starts when he walks up to her and presses E (TalkTick)
		case ST_CONCOURSE:
			if (p.pos.y > 960 && p.pos.y < 1290 && p.pos.x > 128 && p.pos.x < 896) StartScene('popcorn');
			break;
		case ST_BRAWL:
			BrawlTick();
			break;
		case ST_DMINTRO:
			DMIntroTick();
			break;
		case ST_ESCAPE:
		case ST_S2:
			EscapeTick(p);
			break;
		case ST_ALLEY:
			EscapeTick(p);
			break;
		}
	}

	// Narration that belongs to a place or a sight rather than a scene (the scenes start their own).
	void NarrationTriggers(PlayerPawn p)
	{
		if (stage == ST_MEET && audrey != null && p.Distance2D(audrey) < 1100
			&& abs(Actor.DeltaAngle(p.angle, p.AngleTo(audrey))) < 40 && p.CheckSight(audrey))
			Narrate("V1_AUDREY");
		if (stage == ST_GOIN && p.pos.y > 352) Narrate("V1_LOBBY");
		if (stage >= ST_GOIN && stage <= ST_SEATS && (tic % 8) == 0)
		{
			let it = ThinkerIterator.Create("VrkJeerLad");
			VrkJeerLad l;
			while ((l = VrkJeerLad(it.Next())) != null)
				if (l.health > 0 && p.Distance2D(l) < 340 && p.CheckSight(l)) { Narrate("V1_LADS"); break; }
		}
		if (stage == ST_ESCAPE && p.pos.x > 816 && p.pos.x < 1130 && p.pos.y > 2070 && p.pos.y < 2150)
		{
			throughFireExit = true;
			Narrate("V1_ESCAPE");
		}
	}

	// ---- Vran's spoken tips (voice/tips_ep1.json): once each, through the narration queue, never over a story line
	int idleTics, binPushTics, keyLooseTics, behindTics;

	bool AnyNear(Class<Actor> cls, PlayerPawn p, double r)
	{
		let it = ThinkerIterator.Create(cls);
		Actor a;
		while ((a = Actor(it.Next())) != null)
		{
			if (a is "Inventory" && Inventory(a).Owner != null) continue;
			if (a.health <= 0 && a.bShootable) continue;
			if (p.Distance2D(a) < r) return true;
		}
		return false;
	}

	void TipTick(PlayerPawn p)
	{
		bool moving = p.vel.xy.Length() > 0.5 || (p.player && (p.player.cmd.forwardmove || p.player.cmd.sidemove));
		if (moving) idleTics = 0; else idleTics++;
		bool idle10 = idleTics > 35 * 10;
		bool inS1 = p.pos.x > 128 && p.pos.x < 768 && p.pos.y > 1456 && p.pos.y < 2176;
		if (stage == ST_SCOOP && p.CountInv("VrkScoop") == 0 && idle10 && (p.pos.xy - (1208, 1240)).Length() < 260) Narrate("TIP_JUMP");
		if (stage == ST_MEET && idleTics > 35 * 10 && audrey && p.Distance2D(audrey) < 400) Narrate("TIP_TALK");
		if (NearestHostile(p, 300) != null) Narrate("TIP_PUNCH");
		if ((tic % 10) == 0 && stage < ST_BRAWL && (AnyNear("VrkCupPickup", p, 140) || AnyNear("VrkTubPickup", p, 140) || AnyNear("VrkSignPickup", p, 140))) Narrate("TIP_THROW");
		if ((tic % 10) == 0 && p.health < 50 && p.health > 0 && AnyNear("VrkFood", p, 1500)) Narrate("TIP_FOOD");
		if (level.maptime > 35 * 600 && idleTics > 35 * 3 && NearestHostile(p, 1000) == null) Narrate("TIP_VIEW");
		if (stage == ST_SEATS && inS1 && idle10) Narrate("TIP_SEATS");
		// the key lying there for 8 s
		if (stage == ST_ESCAPE && p.CountInv("VrkFireExitKey") == 0 && FindClass("VrkFireExitKey") != null) { if (++keyLooseTics > 35 * 8) Narrate("TIP_KEY"); }
		else keyLooseTics = 0;
		if (stage == ST_ESCAPE && !throughFireExit && p.CountInv("VrkFireExitKey") > 0 && inS1 && idle10) Narrate("TIP_EXIT");
		// pushing into a bin for 2 s
		bool pushing = p.player && p.player.cmd.forwardmove > 0 && p.vel.xy.Length() < 1.0;
		bool binAhead = false;
		if (pushing)
		{
			let it = ThinkerIterator.Create("VrkBin");
			Actor b;
			while ((b = Actor(it.Next())) != null)
				if (b.bSolid && p.Distance2D(b) < p.radius + b.radius + 20 && abs(Actor.DeltaAngle(p.angle, p.AngleTo(b))) < 45) { binAhead = true; break; }
		}
		if (binAhead) { if (++binPushTics > 70) Narrate("TIP_BIN"); } else binPushTics = 0;
		// the punches: taught once each, in a fight
		if (NearestHostile(p, 300) != null)
		{
			if (jabs >= 4 && hays == 0) Narrate("TIP_HAY");
			let ne = NearestHostile(p, 420);
			if (ne != null && p.Distance2D(ne) > 180 && lunges == 0 && jabs >= 2) Narrate("TIP_RUNPUNCH");
			if (p.pos.z > p.floorz + 12 && hammers == 0) Narrate("TIP_JUMPPUNCH");
		}
		// Audrey more than a room behind for 8 s
		if (audrey && audrey.following && !audrey.down && p.Distance2D(audrey) > 640) { if (++behindTics > 35 * 8) Narrate("TIP_AUDREY"); }
		else behindTics = 0;
	}

	// ---- E to talk: the nearest person (or the glowing seats) he is facing, in reach, who has something to say now
	Actor TalkableNow(PlayerPawn p)
	{
		let p6x = VrkP6Handler.Find(); if (p6x != null) return p6x.Talkable(p);   // P6:
		if (ext != null && ext.chapter != null) return ext.chapter.Talkable(p);   // P2:
		Actor best = null;
		double bd = 120;
		Array<Actor> cands;
		if (stage == ST_MEET && audrey != null) cands.Push(audrey);
		if (stage == ST_GOIN) cands.Push(FindClass("VrkMarge"));
		if (stage == ST_DEV || stage == ST_SCOOP) cands.Push(FindClass("VrkDev"));
		if (stage == ST_SEATS && glowSeats != null) cands.Push(glowSeats);
		for (int i = 0; i < cands.Size(); i++)
		{
			Actor a = cands[i];
			if (a == null) continue;
			double d = p.Distance2D(a) - a.radius;
			if (d > bd || abs(Actor.DeltaAngle(p.angle, p.AngleTo(a))) > 40 || !p.CheckSight(a)) continue;
			best = a; bd = d;
		}
		return best;
	}

	void TalkTick(PlayerPawn p)
	{
		talkTarget = TalkableNow(p);
		int btn = players[0].original_cmd.buttons;
		bool pressed = (btn & BT_USE) && !(prevUseBtn & BT_USE);
		prevUseBtn = btn;
		// Audrey and the seats are started from here (Marge and Dev also answer the engine's own Use)
		if (pressed && talkTarget != null)
		{
			if (talkTarget == glowSeats) UseGlowSeats(glowSeats);
			else TalkTo(talkTarget);
		}
	}

	// ---- the throwing explanation: 8 seconds, or until he throws something or presses Use; play goes on
	void HintTick()
	{
		if (hintTics <= 0) return;
		hintTics--;
		let p = Hero();
		if (p == null || p.player == null) return;
		let w = p.player.ReadyWeapon;
		if ((w is "VrkThrowWeapon" && hintTics < 35 * 8 - 20) || (p.player.cmd.buttons & BT_USE && hintTics < 35 * 8 - 20)) hintTics = min(hintTics, 15);
	}

	// Audrey objects when he hits her (she takes no damage); at most once every four seconds.
	void AudreyHitByVran()
	{
		if (hurtMeCooldown > 0) return;
		hurtMeCooldown = 140;
		barkCooldown = 0;
		Bark("$VRK_BARK_HURTME", true, audrey);
	}

	// ---- the crowd's lines (Canadian), text barks in speech boxes, sharing the bark rate limit
	static String CrowdLine(VrkCrowd c, bool hit = false)
	{
		{ String oa = VrkOALevel.CrowdLineHook(c, hit); if (oa.Length() > 0) return oa; }   // OA: founders, guard, manager
		if (c is "VrkDutyManager") return "$VRK_C_DM" .. random(1, 3);
		if (c is "VrkBigFella") return hit ? "$VRK_C_BIGHIT" : "$VRK_C_BIG" .. random(1, 3);
		if (c is "VrkHandbag") return "$VRK_C_BAG" .. random(1, 3);
		if (c is "VrkAttendant") return "$VRK_C_ATT" .. random(1, 3);
		if (!hit && random(0, 99) < 45) return "$VRK_C_CRUDE" .. random(1, 6);   // B8 (playtest five B3): the crude pool, said at Audrey
		return "$VRK_C_LAD" .. random(1, 5);
	}

	static String CrowdSpeaker(VrkCrowd c)
	{
		{ String oa = VrkOALevel.CrowdSpeakerHook(c); if (oa.Length() > 0) return oa; }   // OA:
		if (c is "VrkDutyManager") return "DUTY MANAGER";
		if (c is "VrkBigFella") return "BIG FELLA";
		if (c is "VrkHandbag") return "HANDBAG";
		if (c is "VrkAttendant") return "ATTENDANT";
		return "LAD";
	}

	void CrowdBark(VrkCrowd c, bool hit = false)
	{
		if (c == null || c.health <= 0 || NarBusy() || SceneOpen()) return;
		if (Bark(CrowdLine(c, hit), false, c)) barkCooldown = max(barkCooldown, 420);
	}

	// Locked doors that are not the way out say so once the key has dropped.
	override void WorldLinePreActivated(WorldEvent e)
	{
		let ln = e.ActivatedLine;
		if (ln == null || ln.special != 13) return;             // Door_LockedRaise
		if (stage < ST_DM || stage > ST_ESCAPE || throughFireExit) return;
		if (ln.args[3] == 220) return;                          // the fire exit itself
		e.ShouldActivate = false;
		barkCooldown = 0;
		Bark("$VRK_NOTTHEWAY", true);
	}

	// Called by Marge and Dev when Vran presses Use on them.
	bool TalkTo(Actor who)
	{
		if (ext != null && ext.chapter != null) return ext.chapter.TalkTo(who);   // P2:
		if (scActive || koKind != 0) return false;
		let p6x = VrkP6Handler.Find(); if (p6x != null) return p6x.TalkTo(who);   // P6:
		let p = Hero();
		if (who is "VrkAudrey")
		{
			if (stage == ST_MEET) { StartScene('meet'); return true; }
			return false;
		}
		if (who is "VrkMarge")
		{
			if (stage == ST_GOIN) { StartScene('marge'); return true; }
			return false;
		}
		if (who is "VrkDev")
		{
			bool scoop = p != null && p.CountInv("VrkScoop") > 0;
			if (stage == ST_DEV || stage == ST_SCOOP)
			{
				bool first = !devTalked;
				devTalked = true;
				if (ladsEarly && first) { StartScene(scoop ? 'dev2b' : 'dev1b'); return true; }
				if (stage == ST_SCOOP && scoop) { StartScene('dev2'); return true; }
				StartScene('dev1');
				return true;
			}
			return false;
		}
		return false;
	}

	bool UseGlowSeats(Actor seats)
	{
		if (stage != ST_SEATS || scActive) return false;
		StartFilm();
		return true;
	}

	void StartFilm(int startAt = 0)
	{
		let p = Hero();
		stage = ST_FILM;
		if (glowSeats != null) glowSeats.SetGlowing(false);
		Actor sv = FindSpot(SPOT_SEAT_VRAN);
		Actor sa = FindSpot(SPOT_SEAT_AUD);
		// the seat spot is inside the glowing seats' own block: with them solid he was pushed up and dropped back
		// every tic (the view went up and down quickly). They stop being solid once he sits.
		if (glowSeats != null) glowSeats.bSolid = false;
		if (p != null && sv != null)
		{
			p.vel = (0, 0, 0);
			if (p.player != null) { p.player.deltaviewheight = 0; p.player.viewheight = p.ViewHeight; p.player.vel = (0, 0); }
			p.SetOrigin((sv.pos.x, sv.pos.y, p.CurSector.floorplane.ZAtPoint(sv.pos.xy)), false);
			p.SetZ(level.PointInSector(sv.pos.xy).floorplane.ZAtPoint(sv.pos.xy));
			p.angle = sv.angle;
			p.pitch = 0;
			p.ClearInterpolation();
		}
		if (audrey != null && sa != null)
		{
			audrey.SetOrigin(sa.pos, false);
			audrey.angle = sa.angle;
			audrey.ClearInterpolation();
		}
		StartScene('film', startAt);
	}

	// ---- 4. the brawl in Screen 1
	void StartBrawl()
	{
		stage = ST_BRAWL;
		Door_Close(TAG_SCREEN1, 32);
		// PT4 (B4): after a knock-out in the Duty Manager fight the restart came back here with the stage door still
		// open (he opens it), so the restarted crowd could wander off backstage, out of sight, and still be counted
		Door_Close(TAG_STAGEDOOR, 64);
		audreyHud = true;
		waves.Clear();
		waves.Push("LLL"); waves.Push("BHA"); waves.Push("LLL"); waves.Push("BHA");
		int sk = G_SkillPropertyInt(SKILLP_ACSReturn);
		if (sk >= 3) waves.Push("LLH");
		if (sk >= 4) waves.Push("BLL");
		brawlTotal = 0;
		for (int i = 0; i < waves.Size(); i++) brawlTotal += waves[i].Length();
		brawlLeft = brawlTotal;
		if (brawlWatch != null) brawlWatch.Reset();        // PT4: a checkpoint restart starts the watch afresh
		waveIdx = 0;
		waveTimer = 0;
		dmTimer = 0;
		SetMusic();
		SaveCheckpoint();
		SpawnWave();
		Narrate("V1_BRAWL");
		if (!hintShown) { hintShown = true; Narrate("TIP_THROW"); }
		int ft = narPlayed.Find("TIP_FOOD");
		if (ft < narPlayed.Size()) narPlayed.Delete(ft);     // the food tip once per fight
	}

	Class<VrkCrowd> CrowdClass(int ch)
	{
		if (ch == 0x4C) return "VrkLad";          // L
		if (ch == 0x42) return "VrkBigFella";     // B
		if (ch == 0x48) return "VrkHandbag";      // H
		if (ch == 0x41) return "VrkAttendant";    // A
		return "VrkLad";
	}

	VrkCrowd SpawnCrowd(Class<VrkCrowd> cls, int spotKind, int fight, bool farFromHero = true)
	{
		let p = Hero();
		int n = CountSpots(spotKind);
		if (n == 0) return null;
		// try the spots in turn, preferring ones away from Vran
		for (int pass = 0; pass < 2; pass++)
		{
			for (int k = 0; k < n; k++)
			{
				Actor s = FindSpot(spotKind, (spotCursor + k) % n);
				if (s == null) continue;
				if (pass == 0 && farFromHero && p != null && p.Distance2D(s) < 256) continue;
				let c = VrkCrowd(Actor.Spawn(cls, s.pos));
				if (c == null) continue;
				if (!c.TestMobjLocation())
				{
					c.ClearCounters();
					c.Destroy();
					continue;
				}
				spotCursor = (spotCursor + k + 1) % n;
				c.angle = s.angle;
				c.fight = fight;
				c.target = p;
				c.SetStateLabel("See");
				return c;
			}
		}
		return null;
	}

	void SpawnWave()
	{
		if (waveIdx >= waves.Size()) return;
		String w = waves[waveIdx];
		for (int i = 0; i < w.Length(); i++)
		{
			let c = SpawnCrowd(CrowdClass(w.ByteAt(i)), SPOT_BRAWL, FIGHT_BRAWL);
			if (c == null) brawlLeft--;       // no room: do not count what never came
		}
		waveIdx++;
		waveTimer = 0;
	}

	int AliveInFight(int fight)
	{
		let it = ThinkerIterator.Create("VrkCrowd");
		VrkCrowd c;
		int n = 0;
		while ((c = VrkCrowd(it.Next())) != null) if (c.fight == fight && c.health > 0) n++;
		return n;
	}

	VrkWatch brawlWatch;           // PT4: the shared anti-soft-lock watchdog (vrk_watch.zs)

	// PT4: what is really left: those still up plus those in the waves still to come (never a count of the dead)
	int BrawlRealLeft()
	{
		int n = AliveInFight(FIGHT_BRAWL);
		for (int i = waveIdx; i < waves.Size(); i++) n += waves[i].Length();
		return n;
	}

	void BrawlTick()
	{
		waveTimer++;
		// the next wave: when at most one is still up and there has been a breather (6 s), or after 30 s regardless
		if (waveIdx < waves.Size() && ((AliveInFight(FIGHT_BRAWL) <= 1 && waveTimer > 35 * 6) || waveTimer > 35 * 30)) SpawnWave();
		// PT4 (B4): the count on screen is always what is really left
		int real = BrawlRealLeft();
		if (real != brawlLeft)
		{
			VrkWatch.Say(String.Format("brawl count %d corrected to %d", brawlLeft, real));
			brawlLeft = real;
		}
		// PT4 (A1): fighters out of the room, or 20 s with no hit, are brought to him; nobody to bring finishes it
		if (brawlWatch == null) brawlWatch = VrkWatch.Make("brawl");
		int act = brawlWatch.FightTick(FIGHT_BRAWL, brawlLeft, Hero(), (128, 1456), (768, 2240), scActive || koKind != 0);
		if (act == VrkWatch.A_COMPLETE)
		{
			if (waveIdx < waves.Size()) { VrkWatch.Say("brawl: nobody up, the next wave now"); SpawnWave(); brawlLeft = BrawlRealLeft(); }
			else
			{
				// whoever is still up somewhere unreachable goes home: the fight is over
				let it = ThinkerIterator.Create("VrkCrowd");
				VrkCrowd c;
				Array<VrkCrowd> gone;
				while ((c = VrkCrowd(it.Next())) != null) if (c.fight == FIGHT_BRAWL && c.health > 0) gone.Push(c);
				for (int i = 0; i < gone.Size(); i++) { gone[i].ClearCounters(); gone[i].Destroy(); }
				VrkWatch.Say(String.Format("brawl: objective completed by the watchdog (%d removed)", gone.Size()));
				brawlLeft = 0;
			}
		}
		if (brawlLeft <= 0 && AliveInFight(FIGHT_BRAWL) == 0)
		{
			stage = ST_DMINTRO;
			dmTimer = 0;
		}
	}

	// The stage door bangs open: the Duty Manager.
	void DMIntroTick()
	{
		dmTimer++;
		if (dmTimer == 40)
		{
			Actor s = FindSpot(SPOT_DM);
			if (s != null)
			{
				manager = VrkDutyManager(Actor.Spawn("VrkDutyManager", s.pos));
				if (manager != null)
				{
					manager.angle = s.angle;
					manager.fight = FIGHT_BRAWL + 100;
					manager.target = Hero();
					manager.SetStateLabel("See");
				}
			}
			Door_Open(TAG_STAGEDOOR, 64);
			if (manager != null) manager.A_StartSound("doors/dr2_open", CHAN_BODY);
		}
		// he kicks a concession trolley through the door ahead of him: two burritos spill out
		if (dmTimer == 52) SpillTrolley();
		if (dmTimer == 85) StartScene('dm');
	}

	void SpillTrolley()
	{
		let tr = Actor.Spawn("VrkTrolley", (150, 2208, -40));
		if (tr != null) { tr.vel = (9, frandom(-1, 1), 0); tr.A_StartSound("misc/gibbed", CHAN_BODY); }
		for (int i = 0; i < 2; i++)
		{
			let b = Actor.Spawn("VrkBurrito", (170, 2200 + i * 16, -16));
			if (b != null) { b.vel = (frandom(5, 9), frandom(-3, 3), 5); b.bDropped = true; }
		}
	}

	// Two Attendants, on the default difficulty and above only.
	void ManagerRadio(VrkDutyManager dm)
	{
		if (G_SkillPropertyInt(SKILLP_ACSReturn) < 2) return;
		// the backstage room has one spot: the two come out side by side from it, through the stage door
		Actor s = FindSpot(SPOT_DM);
		int made = 0;
		static const double ox[] = { 0, 0, 30, -30, 50 };
		static const double oy[] = { -28, 28, 0, 0, -40 };
		for (int k = 0; k < 5 && made < 2 && s != null; k++)
		{
			let c = VrkCrowd(Actor.Spawn("VrkAttendant", s.pos + (ox[k], oy[k], 0)));
			if (c == null) continue;
			if (!c.TestMobjLocation()) { c.ClearCounters(); c.Destroy(); continue; }
			c.fight = FIGHT_DMADDS; c.target = Hero(); c.angle = 0; c.SetStateLabel("See");
			made++;
		}
		if (testScene > 0 || NarDebug()) Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG radio: %d attendants came", made);
	}

	// How many people hold an attack turn right now (at most two at a time; see VrkCrowd.TakeTurn).
	int Attackers()
	{
		let it = ThinkerIterator.Create("VrkCrowd");
		VrkCrowd c;
		int n = 0;
		while ((c = VrkCrowd(it.Next())) != null) if (c.attackTics > 0 && c.health > 0) n++;
		return n;
	}

	void SparkBeat(VrkDutyManager dm)
	{
		manager = dm;
		StartScene('spark');
	}

	// b9 (playtest six item 3): the Duty Manager's fail-safe (VrkB9DMWatch): he is gone, out of the room, in a wall or
	// out of sight: the key in the middle of the room with the hint arrow over it, and the fight counts as won.
	void B9ManagerFailSafe(VrkDutyManager dm, Vector3 mid)
	{
		if (stage == ST_ESCAPE) return;
		if (dm != null && !dm.bDestroyed) dm.Destroy();
		if (manager == dm) manager = null;
		let k = Actor.Spawn("VrkFireExitKey", mid + (0, 0, 8));
		if (k != null) { k.bDropped = false; VrkB9HintArrow.Over(k); }
		stage = ST_ESCAPE;
		StartScene('key');
	}

	// Someone has been knocked out.
	void OnKnockedOut(VrkCrowd c)
	{
		VrkOALevel.KnockedOutHook(c);   // OA:
		let p6x = VrkP6Handler.Find(); if (p6x != null && p6x.KnockedOut(c)) return;   // P6:
		if (ext != null && ext.chapter != null && ext.chapter.KnockedOut(c)) return;   // P2:
		if (c.fight == FIGHT_BRAWL) brawlLeft = max(0, brawlLeft - 1);
		if (c is "VrkDutyManager")
		{
			barkCooldown = 0;
			Bark("$VRK_C_DMKO", true, c);
			let k = Actor.Spawn("VrkFireExitKey", c.pos + (0, 0, 24));
			if (k != null) { k.vel = (frandom(-2, 2), frandom(-2, 2), 6); k.bDropped = false; }
			VrkDiary.Award("MAP01", "nosign");      // DIARY (b11): the key from a won fight (not the b9 fail-safe)
			stage = ST_ESCAPE;
			StartScene('key');
			return;
		}
		if (random(0, 3) == 0) { clongActor = c; clongTics = 40; }
		// one in three drops half a burrito
		if (c.fight != 0 && random(0, 2) == 0 && VrkEnemySupply.Keep())
		{
			let f = Actor.Spawn("VrkBurritoHalf", c.pos + (0, 0, 16));
			if (f != null) { f.vel = (frandom(-2, 2), frandom(-2, 2), 4); f.bDropped = true; }
		}
		if (c.fight == FIGHT_BRAWL && brawlLeft == 0) { VranBark("CROWD", true); return; }
		// whoever is knocked out says sorry (in their own box); otherwise Vran or Audrey comment as before
		int r = random(0, 2);
		if (r == 0 && Bark(CrowdSpeaker(c) .. ": " .. StringTable.Localize("$VRK_C_SORRY"), false, c)) return;
		if (r == 1) { if (!VranBark("KO")) Bark("$VRK_BARK_KO", false); }
		else Bark("$VRK_BARK_KO", false);
	}

	// ---- 5. the way out
	void EscapeTick(PlayerPawn p)
	{
		// the store room: looking at the shelves
		if (!storeDone && p.pos.x > 784 && p.pos.x < 1056 && p.pos.y > 2250 && p.pos.y < 2432
			&& abs(Actor.DeltaAngle(p.angle, 90)) < 35 && audrey != null && p.Distance2D(audrey) < 500)
		{
			storeDone = true;
			StartScene('store');
			return;
		}
		// the back of Screen 2
		if (stage == ST_ESCAPE && p.pos.x > 1544 && p.pos.x < 2432 && p.pos.y > 1344 && p.pos.y < 2048)
		{
			stage = ST_S2;
			StartScene('s2');
			return;
		}
		// the alley
		if (stage == ST_S2 && p.pos.x > 2528)
		{
			stage = ST_ALLEY;
			SetMusic();
			Narrate("V1_ALLEY");
			if (ladsEarly) { barkCooldown = 0; Bark("$VRK_C_LADALLEY", true, FindClass("VrkAlleyLad")); }
		}
		// the bus stop with Audrey ends the fighting
		if (busStop != null && p.Distance2D(busStop) < 150 && audrey != null && !audrey.down && audrey.Distance2D(busStop) < 360)
		{
			EndFighting();
			stage = ST_END;
			SetMusic();
			StartScene('ending');
		}
	}

	void SpawnScreen2()
	{
		SetMusic();
		String crowd = "LHBLHA";
		if (G_SkillPropertyInt(SKILLP_ACSReturn) >= 3) crowd = crowd .. "LH";
		for (int i = 0; i < crowd.Length(); i++) SpawnCrowd(CrowdClass(crowd.ByteAt(i)), SPOT_S2, FIGHT_S2, false);
		Door_Open(TAG_SCREENEXIT, 16);
	}

	void EndFighting()
	{
		let it = ThinkerIterator.Create("VrkCrowd");
		VrkCrowd c;
		while ((c = VrkCrowd(it.Next())) != null)
		{
			if (c.health <= 0) continue;
			c.target = null;
			c.bFriendly = true;
			c.SetStateLabel("Spawn");
		}
	}

	// =====================================================================================================
	// music
	// =====================================================================================================
	void SetMusic()
	{
		String m = "VRMAP01";
		if (stage == ST_BRAWL || stage == ST_DMINTRO || stage == ST_DM || stage == ST_S2) m = "VRBOSS";
		if (stage == ST_END) m = "VREND";
		S_ChangeMusic(m);
	}

	// =====================================================================================================
	// checkpoints and knock-outs
	// =====================================================================================================
	void SaveCheckpoint()
	{
		let p = Hero();
		if (p == null) return;
		cpValid = true;
		cpStage = stage;
		cpPos = p.pos;
		cpAngle = p.angle;
		cpHealth = max(p.health, 60);
		cpCup = p.CountInv("VrkCupAmmo");
		cpTub = p.CountInv("VrkTubAmmo");
		cpSign = p.CountInv("VrkSignAmmo");
		if (stage > ST_MEET) checkpointNote = 70;
	}

	void VranKnockedOut(String msg)
	{
		if (koKind != 0) return;
		koKind = 1;
		koTics = 0;
		koMsg = StringTable.Localize(msg);
	}

	void AudreyKnockedOut()
	{
		if (koKind != 0) return;
		koKind = 2;
		VrkDiary.Spoil("nobodyout");      // DIARY (dev20): Audrey knocked down (Vran's own knock-out spoils it in VrkDiaryHandler)
		koTics = 0;
		koMsg = StringTable.Localize("$VRK_AUDREY_DOWN");
		// Vran says it himself (every time); the card waits for him
		narQueue.Clear();
		if (NarHas("V1_AUDREYDOWN")) NarStart("V1_AUDREYDOWN", false);
	}

	void KnockOutTick()
	{
		if (koKind == 0) return;
		koTics++;
		if (koTics == 50) Level.SetFrozen(true);
		if (koTics >= 160 && !(narCur == "V1_AUDREYDOWN" && koTics < 400))
		{
			RestoreCheckpoint();
			koKind = 0;
			if (!scActive) Level.SetFrozen(false);
		}
	}

	void ClearFight(int fight)
	{
		let it = ThinkerIterator.Create("VrkCrowd");
		VrkCrowd c;
		Array<VrkCrowd> gone;
		while ((c = VrkCrowd(it.Next())) != null) if (c.fight == fight) gone.Push(c);
		for (int i = 0; i < gone.Size(); i++)
		{
			gone[i].ClearCounters();
			gone[i].Destroy();
		}
	}

	void RestoreCheckpoint()
	{
		let p6x = VrkP6Handler.Find(); if (p6x != null) { p6x.Restore(); getUpTimer = 45; return; }   // P6:
		let p = Hero();
		let v = Vran(p);
		if (!cpValid || p == null) return;
		// put the fights back to how they were at the checkpoint
		if (cpStage <= ST_BRAWL)
		{
			ClearFight(FIGHT_BRAWL); ClearFight(FIGHT_DMADDS); ClearFight(FIGHT_BRAWL + 100);
			manager = null;
		}
		if (cpStage <= ST_ESCAPE) ClearFight(FIGHT_S2);
		// people placed in the map who were chasing him forget about it
		let it = ThinkerIterator.Create("VrkCrowd");
		VrkCrowd c;
		while ((c = VrkCrowd(it.Next())) != null)
		{
			if (c.fight != 0 || c.health <= 0) continue;
			if (c is "VrkJeerLad" && !VrkJeerLad(c).angry) continue;
			c.target = null;
			c.SetOrigin(c.SpawnPoint, false);
			c.SetStateLabel("Spawn");
		}
		let thrown = ThinkerIterator.Create("VrkThrown");
		Actor t;
		while ((t = Actor(thrown.Next())) != null) t.Destroy();
		stage = cpStage;
		if (v != null) v.Revive(cpPos, cpAngle, cpHealth);
		p.TakeInventory("VrkCupAmmo", 999); p.GiveInventory("VrkCupAmmo", cpCup);
		p.TakeInventory("VrkTubAmmo", 999); p.GiveInventory("VrkTubAmmo", cpTub);
		p.TakeInventory("VrkSignAmmo", 999); p.GiveInventory("VrkSignAmmo", cpSign);
		if (audrey != null)
		{
			audrey.Revive(p.pos, p.angle);
			audrey.PlaceNear(p);
		}
		if (stage == ST_BRAWL) StartBrawl();
		else SetMusic();
		getUpTimer = 45;
		if (stage == ST_ESCAPE) storeDone = storeDone;
		VrkOALevel.RestoreHook();   // OA:
	}

	// =====================================================================================================
	// barks: short lines during play that never stop it
	// =====================================================================================================
	// ---- Vran's barks: at most one every ten seconds, never over a story line, never the same line twice in a row
	static int VoiceCount(String cat)
	{
		if (cat == "EAT") return 6;
		if (cat == "SUSHI") return 4;
		if (cat == "LOW") return 7;
		if (cat == "UP") return 6;
		if (cat == "KO") return 8;
		if (cat == "CROWD") return 1;
		if (cat == "DECENT") return 8;
		if (cat == "RUDE") return 9;
		if (cat == "BYE") return 5;
		return 0;
	}

	bool VranBark(String cat, bool force = false)
	{
		if (scActive || koKind != 0) return false;
		if (NarBusy() || narQueue.Size() > 0) return false;     // he is already talking (narrating)
		if (vbarkCooldown > 0 && !force) return false;
		int n = VoiceCount(cat);
		if (n == 0) return false;
		String key;
		for (int tries = 0; tries < 6; tries++)
		{
			key = "$VRK_V_" .. cat .. random(1, n);
			if (key == "$VRK_V_BYE1") continue;            // the end card's recorded line already says it
			if (key != vbarkLast) break;
		}
		vbarkLast = key;
		String full = StringTable.Localize(key);
		int c = full.IndexOf(": ");
		vbarkText = c > 0 ? full.Mid(c + 2) : full;
		vbarkTics = BARK_SHOW;
		vbarkCooldown = 350;
		VoiceLine(key, "VRAN");
		return true;
	}

	// Vran has been hit: now and then he says what he thinks, and a little later says sorry (he means it).
	void VranHurt()
	{
		if (apologyTimer > 0 || random(0, 99) >= 22) return;
		if (VranBark("RUDE")) apologyTimer = 35 * 7;
	}

	void VranBarkTick()
	{
		if (vbarkTics > 0) vbarkTics--;
		if (vbarkCooldown > 0) vbarkCooldown--;
		if (apologyTimer > 0 && --apologyTimer == 0) VranBark("DECENT", true);
		if (getUpTimer > 0 && --getUpTimer == 0) VranBark("UP", true);
		let p = Hero();
		if (p == null) return;
		if (p.health < 30 && p.health > 0 && !lowVBarked)
		{
			// "Get your head in the game, kid." first, then the rest of the low-health pool
			if (!NarBusy() && narQueue.Size() == 0 && !scActive && koKind == 0 && vbarkLast != "$VRK_V_LOW6") { VranSay("$VRK_V_LOW6"); vbarkLast = "$VRK_V_LOW6"; lowVBarked = true; }
			else if (VranBark("LOW")) lowVBarked = true;
		}
		if (p.health >= 50) lowVBarked = false;
	}

	// The end of an area. Today: END OF EPISODE ONE has been shown, Vran signs off, back to the title.
	// Later the travel map goes here instead of ending the game.
	void VrkFinishArea()
	{
		Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG END OF EPISODE ONE card shown, signing off");
		let dc = CVar.FindCVar("vrk_done");
		if (dc != null && dc.GetString().IndexOf(level.MapName) < 0) dc.SetString(dc.GetString() .. level.MapName .. ",");
		VrkDiary.Award("MAP01", "nobodyout");      // DIARY (dev20): the cinema finished with nobody put down
		stage = ST_END;
		VranBark("BYE", true);
		finishTimer = 35 * 3;
		HideHands(true);
	}

	void FinishTick()
	{
		if (finishTimer <= 0) return;
		if (--finishTimer == 0 && !(ext != null && ext.AfterFinish())) Level.ExitLevel(0, false);   // P2: the travel map after the end card
	}

	Actor SpeakerActor(String who)
	{
		let talk = VrkTalk.Get(); if ((who == "GUARD" || who == "SECURITY" || who == "COMMISSIONAIRE") && talk != null && talk.waiting > 0 && talk.guard != null) return talk.guard;
		{ Actor oa = VrkOALevel.SpeakerHook(who); if (oa != null) return oa; }   // OA: Lexie, Rikki and the Foundry
		let p6x = VrkP6Handler.Find(); if (p6x != null) { Actor xa = p6x.SpeakerFor(who); if (xa != null) return xa; }   // P6:
		if (ext != null && ext.chapter != null) { Actor xa = ext.chapter.Speaker(who); if (xa != null) return xa; }   // P2:
		if (who == "AUDREY") return audrey;
		Class<Actor> cls = null;
		if (who == "MARGE") cls = "VrkMarge";
		else if (who == "DEV") cls = "VrkDev";
		else if (who == "ATTENDANT") cls = "VrkAttendant";
		else if (who == "DUTY MANAGER") cls = "VrkDutyManager";
		else if (who == "LAD") cls = "VrkLad";
		else if (who == "BIG FELLA") cls = "VrkBigFella";
		else if (who == "HANDBAG") cls = "VrkHandbag";
		if (cls == null) return null;
		// the nearest one still standing
		let p = Hero();
		let it = ThinkerIterator.Create(cls);
		Actor a, best = null;
		double bd = 1e9;
		while ((a = Actor(it.Next())) != null)
		{
			if (a.health <= 0 && best != null) continue;
			double d = p != null ? p.Distance2D(a) : 0;
			if (best == null || (best.health <= 0 && a.health > 0) || (d < bd && a.health > 0)) { best = a; bd = d; }
		}
		return best;
	}

	bool Bark(String key, bool important, Actor who = null)
	{
		if (scActive || koKind != 0) return false;
		if (barkCooldown > 0 && !important) return false;
		if (barkTics > 0 && important && barkCooldown > BARK_GAP - 70) return false;
		String full = StringTable.Localize(key);
		barkSpeaker = "";
		barkText = full;
		int c = full.IndexOf(": ");
		if (c > 0 && c < 28) { barkSpeaker = full.Left(c); barkText = full.Mid(c + 2); }
		barkActor = who != null ? who : SpeakerActor(barkSpeaker);
		barkTics = BARK_SHOW;
		barkCooldown = BARK_GAP;
		if (key.IndexOf("VRK_C_CRUDE") >= 0 && audrey != null && random(0, 1) == 0) b8AudAnswer = 60;   // B8: she answers about half of them
		b8InBark = true;
		VoiceLine(key.IndexOf(": ") > 0 ? "VRK_C_SORRY" : key, barkSpeaker);
		b8InBark = false;
		if (testScene > 0) Console.PrintfEx(PRINT_NONOTIFY, "VRKBARK %s", key);
		return true;
	}

	// ---- playtest four B2: Audrey hit. Screams often but not every time; never the same line twice running; the
	// email line (her real recorded one) is rare now.
	void AudreyHurt(Actor who)
	{
		if (scActive || koKind != 0) return;
		if (random(0, 99) >= 70) return;
		String key;
		if (random(0, 11) == 0) key = "$VRK_BARK_HIT";
		else
		{
			static const String hit[] = { "$VRK_AUDH_1", "$VRK_AUDH_2", "$VRK_AUDH_3", "$VRK_AUDH_4", "$VRK_AUDH_5",
				"$VRK_AUDH_6", "$VRK_AUDH_7", "$VRK_AUDH_8" };
			key = hit[random(0, 7)];
			for (int t = 0; t < 6 && key == lastShout; t++) key = hit[random(0, 7)];
		}
		if (key == lastShout) return;
		if (Bark(key, true, who)) lastShout = key;
	}
	bool fightOn;
	int afterFightTics;

	int b8AudAnswer;      // B8: tics until Audrey answers a crude line
	void BarkTick()
	{
		if (barkTics > 0) barkTics--;
		if (barkCooldown > 0) barkCooldown--;
		if (b8AudAnswer > 0 && --b8AudAnswer == 0 && audrey != null && !scActive)
		{
			barkCooldown = 0;
			Bark("$VRK_AUD_CRUDE" .. random(1, 2), true, audrey);
		}
		if (scActive || koKind != 0 || audrey == null || !audrey.following || audrey.down) return;
		let p = Hero();
		if (p == null) return;
		// low health
		// low health: her plasters line, as a plain bark (she does not heal him)
		if (p.health < 30 && !lowBarked) { if (Bark("$VRK_BARK_LOW", false)) lowBarked = true; }
		if (p.health >= 50) lowBarked = false;
		// someone coming: a shout from the pool (Shout picks one, informative when it can be)
		Actor near = NearestHostile(p, 420);
		if (near != null)
		{
			if (barkCooldown <= 0) Shout(p, near);
			followBarkTimer = 0;
			fightOn = true;
			afterFightTics = 0;
		}
		else
		{
			enemyBarked = false;
			cupBarked = false;
			// B2: a few seconds after a fight ends, now and then, one of her after-the-fight lines
			if (fightOn && ++afterFightTics >= 35 * 3)
			{
				fightOn = false;
				if (random(0, 1) == 0)
				{
					String ak = random(0, 1) ? "$VRK_AUDA_1" : "$VRK_AUDA_2";
					if (ak == lastShout) ak = ak == "$VRK_AUDA_1" ? "$VRK_AUDA_2" : "$VRK_AUDA_1";
					barkCooldown = 0;
					if (Bark(ak, false)) lastShout = ak;
				}
			}
			followBarkTimer++;
			if (followBarkTimer > 35 * 40)
			{
				followBarkTimer = 0;
				Bark(random(0, 1) ? "$VRK_BARK_FOLLOW1" : "$VRK_BARK_FOLLOW2", false);
			}
		}
	}

	Actor NearestHostile(Actor p, double r)
	{
		BlockThingsIterator it = BlockThingsIterator.Create(p, r);
		Actor best = null;
		double bd = r;
		while (it.Next())
		{
			let c = VrkCrowd(it.thing);
			if (c == null || c.health <= 0 || c.target == null || c.bFriendly) continue;
			double d = p.Distance2D(c);
			if (d < bd) { bd = d; best = c; }
		}
		return best;
	}

	// ---- Audrey's fight shouts (playtest three). Lines that say something true come first; never the same twice running.
	String lastShout;

	void Shout(PlayerPawn p, Actor near)
	{
		Array<String> pick;
		// someone behind him
		let it = ThinkerIterator.Create("VrkCrowd");
		VrkCrowd c;
		bool behind = false, big = false, tubNear = false, signNear = false;
		while ((c = VrkCrowd(it.Next())) != null)
		{
			if (c.health <= 0 || c.target != p || p.Distance2D(c) > 360) continue;
			if (abs(Actor.DeltaAngle(p.angle, p.AngleTo(c))) > 120) behind = true;
			if (c is "VrkBigFella" || c is "VrkDutyManager") big = true;
		}
		if (AnyNearOf(near, "VrkTubPickup", 120)) tubNear = true;
		if (AnyNearOf(near, "VrkSignPickup", 120)) signNear = true;
		if (behind) pick.Push("$VRK_SHOUT_1");
		if (big) pick.Push("$VRK_SHOUT_2");
		if (tubNear) pick.Push("$VRK_SHOUT_4");
		if (signNear) pick.Push("$VRK_SHOUT_5");
		if (p.CountInv("VrkCupAmmo") > 0) pick.Push("$VRK_SHOUT_7");
		if (p.health < 50 && AnyNear("VrkFood", p, 1200)) pick.Push("$VRK_SHOUT_8");
		if (stage == ST_BRAWL && brawlLeft > 0 && brawlLeft <= 3) pick.Push("$VRK_SHOUT_11");
		if (near is "VrkBigFella" && !VrkBigFella(near).threw) pick.Push("$VRK_BARK_ENEMY2");
		// the informative ones get a good chance; otherwise anything from the general pool
		if (pick.Size() == 0 || random(0, 2) == 0)
		{
			static const String gen[] = { "$VRK_SHOUT_3", "$VRK_SHOUT_6", "$VRK_SHOUT_9", "$VRK_SHOUT_10", "$VRK_SHOUT_12",
				"$VRK_SHOUT_13", "$VRK_SHOUT_14", "$VRK_BARK_ENEMY1",
				"$VRK_AUDS_1", "$VRK_AUDS_2", "$VRK_AUDS_3", "$VRK_AUDS_4" };   // B2: scared
			for (int i = 0; i < 12; i++) pick.Push(gen[i]);
		}
		String key = pick[random(0, pick.Size() - 1)];
		for (int t = 0; t < 6 && key == lastShout; t++) key = pick[random(0, pick.Size() - 1)];
		if (key == lastShout) return;
		if (Bark(key, false)) lastShout = key;
	}

	bool AnyNearOf(Actor who, Class<Actor> cls, double r)
	{
		if (who == null) return false;
		let it = ThinkerIterator.Create(cls);
		Actor a;
		while ((a = Actor(it.Next())) != null)
			if (!(a is "Inventory" && Inventory(a).Owner != null) && who.Distance2D(a) < r) return true;
		return false;
	}

	// one of his fixed lines, beside his face (text, and his voice when it is recorded)
	// E on a thing that only has something to say about itself (a picture on his wall): a plain line near the top of
	// the screen, in the game's small lettering, for four seconds (not anyone's speech box)
	void ShowLook(String key)
	{
		lookText = StringTable.Localize(key);
		lookTics = 35 * 4;
	}

	void VranSay(String key)
	{
		String full = StringTable.Localize(key);
		int c = full.IndexOf(": ");
		vbarkText = c > 0 ? full.Mid(c + 2) : full;
		vbarkTics = BARK_SHOW;
		vbarkCooldown = 350;
		VoiceLine(key, "VRAN");
	}

	void OnMini(Name n, int r) {}

	// ---- CLONG: now and then the word over someone going down
	Actor clongActor;
	int clongTics;

	// ---- the church door in the cinema street: he never goes in
	bool churchSaid;

	// ---- the mini-game kit: keep the result where the scene's "if NAME N" can read it
	int prevMiniBtn;
	void MiniStore(Name n, int r)
	{
		miniResult = r;
		if (r >= 1 && (n == 'ski_training' || n == 'ski_proving' || n == 'ski_escape'))
		{
			let last = VrkWebArcadeLast.Get();
			if (last != null && !last.timedOut && last.game == "ski") VrkSkiResilience.Award(Hero(),n);
		}
		if (ext != null) ext.SetChoice(n, r);
		if (NarDebug() || testScene > 0) Console.PrintfEx(PRINT_NONOTIFY, "VRKMINI %s = %d", n, r);
		OnMini(n, r);
	}

	// ---- the claw-machine Lads knocked out before Dev was spoken to (playtest three)
	bool devTalked;
	bool ladsEarly;

	void JeerLadDown()
	{
		let it = ThinkerIterator.Create("VrkJeerLad");
		VrkJeerLad l;
		while ((l = VrkJeerLad(it.Next())) != null) if (l.health > 0) return;
		if (devTalked || ladsEarly) return;
		ladsEarly = true;
		if (narPlayed.Find("V1_LADS") >= narPlayed.Size()) narPlayed.Push("V1_LADS");   // "I let it go" no longer true
		int q = narQueue.Find("V1_LADS");
		if (q < narQueue.Size()) narQueue.Delete(q);
		Narrate("V1_LADS_B");
	}

	// ---- the four punches and their tips
	int jabs, hays, lunges, hammers;
	void OnPunch(int kind)
	{
		if (kind == 0) jabs++;
		else if (kind == 1) hays++;
		else if (kind == 2) lunges++;
		else hammers++;
		if (testScene > 0) Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG punch %s", kind == 0 ? "jab" : (kind == 1 ? "haymaker" : (kind == 2 ? "running punch" : "jumping punch")));
	}

	void OnAudreyHeal(int amount)
	{
		botHeals++;
		if (testScene > 0) Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG audrey heals +%d (health now %d)", amount, Hero() ? Hero().health : -1);
	}

	void OnEat(bool sushi)
	{
		botFood++;
		if (!VranBark(sushi ? (random(0, 1) ? "SUSHI" : "EAT") : "EAT"))
		{
			if (audrey == null || !audrey.following) return;
			Bark(sushi ? (random(0, 2) ? "$VRK_BARK_SUSHI" : "$VRK_BARK_SUSHI2") : "$VRK_BARK_BURRITO", false);
		}
		else if (audrey != null && audrey.following && random(0, 1))
			Bark(sushi ? "$VRK_BARK_SUSHI" : "$VRK_BARK_BURRITO", false);
	}

	// =====================================================================================================
	// what the HUD asks
	// =====================================================================================================
	clearscope String ObjectiveText() const
	{
		{ String oa = VrkOALevel.ObjectiveHook(); if (oa.Length() > 0) return oa; }   // OA:
		let p6x = VrkP6Handler.Find(); if (p6x != null) return p6x.Objective();   // P6:
		if (ext != null && ext.chapter != null) return ext.chapter.Objective();   // P2:
		switch (stage)
		{
		case ST_MEET: return StringTable.Localize("$VRK_OBJ_MEET");
		case ST_GOIN: return StringTable.Localize("$VRK_OBJ_GOIN");
		case ST_CONCOURSE:
		case ST_DEV: return StringTable.Localize("$VRK_OBJ_POPCORN");
		case ST_SCOOP:
			if (players[0].mo != null && players[0].mo.CountInv("VrkScoop") > 0) return StringTable.Localize("$VRK_OBJ_SCOOPBACK");
			return StringTable.Localize("$VRK_OBJ_SCOOP");
		case ST_SEATS: return StringTable.Localize("$VRK_OBJ_SEATS");
		case ST_BRAWL: return String.Format(StringTable.Localize("$VRK_OBJ_BRAWL"), brawlLeft);
		case ST_DMINTRO:
		case ST_DM: return StringTable.Localize("$VRK_OBJ_DM");
		case ST_ESCAPE:
			if (!throughFireExit) return StringTable.Localize("$VRK_OBJ_FIREEXIT");
			return StringTable.Localize("$VRK_OBJ_ESCAPE");
		case ST_S2:
		case ST_ALLEY: return StringTable.Localize("$VRK_OBJ_ESCAPE");
		}
		return "";
	}

	clearscope static String PortraitFor(String speaker, String expr)
	{
		if (speaker == "VRAN") return "VPVRAN";
		if (speaker == "AUDREY")
		{
			static const String ex[] = { "neutral", "talk", "happy", "nervous", "blush", "innocent" };
			for (int i = 0; i < 6; i++) if (expr == ex[i]) return "VAUDF" .. i;
			return "VAUDF1";
		}
		if (speaker == "MARGE") return "VPMARG";
		if (speaker == "DEV") return "VPDEV";
		if (speaker == "ATTENDANT") return "VPATND";
		if (speaker == "DUTY MANAGER") return "VPMNGR";
		if (speaker == "LAD") return "VPLAD";
		if (speaker == "BIG FELLA") return "VPBIGF";
		if (speaker == "HANDBAG") return "VPHBAG";
		if (speaker == "DEPUTY MINISTER") return "VPDMIN";     // dev23: Quebec (DEPMIN_FACES)
		return "";
	}

	// =====================================================================================================
	// drawing: speech boxes beside the speaker, cutscene stills, cards, flashes, the objective plaque
	// =====================================================================================================
	// dev23: every speech bubble drawn this frame (x, y, w, h; screen pixels), so the narration caption can keep clear of them
	ui Array<double> d23Boxes;

	override void RenderOverlay(RenderEvent e)
	{
		d23Boxes.Clear();
		int sw = Screen.GetWidth(), sh = Screen.GetHeight();
		double vw = 640.0;
		double vh = vw * sh / sw;
		let pl = players[consoleplayer];
		let v = Vran(pl.mo);
		if (scActive && (scMode == 7 || scMode == 8))
		{
			Screen.Dim(0,1.0,0,0,sw,sh);
			if (scMode == 7) DrawCentred(scText,vw,vh,1.0,Font.CR_WHITE);
			return;
		}

		// the Attendant's torch
		if (v != null && v.dazzleTics > 0) Screen.Dim(0xFFFFF0, min(0.95, v.dazzleTics / 30.0), 0, 0, sw, sh);

		if (koKind != 0 && !scActive)
		{
			if (koTics < 50) Screen.Dim(0, koTics / 50.0, 0, 0, sw, sh);
			else
			{
				Screen.Dim(0, 1.0, 0, 0, sw, sh);
				if (koKind == 2 && narCur == "V1_AUDREYDOWN") DrawCaption(koMsg, NarWordIndex(), sh / 2, sw, sh, false);
				else DrawCentred(koMsg, vw, vh, 1.0, Font.CR_WHITE);
			}
			return;
		}

		if (finishTimer > 0 && !scActive)
		{
			// the sign-off: the end card stays up, his last word under it
			Screen.Dim(0, 1.0, 0, 0, sw, sh);
			DrawCaption(StringTable.Localize("$VRK_CARD_EPEND"), -1, sh / 2, sw, sh, false);
			if (vbarkTics > 0) Bubble("VRAN", vbarkText, (sw / 2, sh * 0.74), 1, min(1.0, vbarkTics / 20.0), sw, sh);
			return;
		}
		let p6x = VrkP6Handler.Find(); if (p6x != null && !scActive && p6x.DrawScreen(e, sw, sh)) { DrawNarration(sw, sh); return; }   // P6: the desk, the choices
		if (scActive) DrawScene(e, sw, sh, vw, vh);
		else
		{
			DrawObjective(sw, sh);
			DrawTalkPrompt(sw, sh);
			DrawThrowHint(sw, sh);
			if (barkTics > 0)
			{
				double a = min(1.0, barkTics / 20.0);
				Vector2 anc; int mode;
				[anc, mode] = AnchorFor(e, barkSpeaker, barkActor, sw, sh);
				Bubble(barkSpeaker, barkText, anc, mode, a, sw, sh);
			}
			if (vbarkTics > 0)
			{
				double a = min(1.0, vbarkTics / 20.0);
				Bubble("VRAN", vbarkText, (sw / 2, sh - ViewBottomFace(sh)), 5, a, sw, sh);
			}
			if (lookTics > 0) DrawLook(sw, sh);
			if (checkpointNote > 0)
			{
				String cp = StringTable.Localize("$VRK_CHECKPOINT");
				double cvw = min(vw, sw / SmallFontMin(sh)), cvh = cvw * sh / sw;   // b6: never smaller than the dialogue
				Screen.DrawText(NewSmallFont, Font.CR_GOLD, (cvw - NewSmallFont.StringWidth(cp)) / 2, 40 * cvh / vh, cp,
					DTA_VirtualWidthF, cvw, DTA_VirtualHeightF, cvh, DTA_Alpha, min(1.0, checkpointNote / 20.0));
			}
		}
		if (flashTics > 0) Screen.Dim(0xB8DCFF, flashTics / 30.0, 0, 0, sw, sh);
		if (!scActive) DrawClong(e, sw, sh);
		if (ext != null && !scActive) ext.Render(e, sw, sh);                // P2:
		DrawNarration(sw, sh);
		if (p6x != null) p6x.DrawAfter(e, sw, sh);                     // P6: Rikki's bar, the Correction's ripple
	}

	ui void DrawLook(int sw, int sh)
	{
		double vw = min(480.0, sw / SmallFontMin(sh)), vh = vw * sh / sw;   // b6: never smaller than the dialogue
		double a = min(1.0, lookTics / 15.0);
		BrokenLines bl = NewSmallFont.BreakLines(lookText, int(vw * 0.75));
		int n = bl.Count();
		double lh = NewSmallFont.GetHeight() + 2;
		double w = 0;
		for (int i = 0; i < n; i++) w = max(w, NewSmallFont.StringWidth(bl.StringAt(i)));
		double y0 = vh * 0.2;
		double bx = (vw - w) / 2 - 8, by = y0 - 5, bw = w + 16, bh = n * lh + 8;
		Screen.Dim(0, 0.55 * a, int(bx * sw / vw), int(by * sh / vh), int(bw * sw / vw), int(bh * sh / vh));
		for (int i = 0; i < n; i++)
		{
			String t = bl.StringAt(i);
			Screen.DrawText(NewSmallFont, Font.CR_WHITE, (vw - NewSmallFont.StringWidth(t)) / 2, y0 + i * lh, t,
				DTA_VirtualWidthF, vw, DTA_VirtualHeightF, vh, DTA_Alpha, a);
		}
	}

	// ---- the caption for Vran's narration: low on the screen, block capitals, the word being said in gold
	ui void DrawNarration(int sw, int sh)
	{
		if (narCur.Length() == 0) return;
		if (scActive && scMode == 2 && scNar == narCur) return;          // a card says it in the middle itself
		if (koKind == 2 && koTics >= 50) return;
		if (Cs24Motion.Caption(self, sw, sh)) return;                       // CS24 (dev24): key words lit over a shot
		double cy;
		if (scActive && scStill.Length() > 0)
		{
			double ph = (double(sw) / sh > 1.5) ? sh : sw / 1.5;
			cy = (sh - ph) / 2 + ph * 0.87;
		}
		else cy = ViewBottom(sh) - sh * 0.10;
		DrawCaption(narShown, NarWordIndex(), cy, sw, sh, true);
	}

	ui void DrawCaption(String text, int cur, double cy, int sw, int sh, bool band)
	{
		if (menuactive != Menu.Off) return;          // dev23: no caption through a menu (the Chapters menu showed the opening narration)
		Array<String> ws;
		String up = text.MakeUpper();
		up.Split(ws, " ", TOK_SKIPEMPTY);
		if (ws.Size() == 0) return;
		Font f = SpeechFont(sh);
		double ts = max(double(SpeechScale(sh)), min(sh / 400.0, sw / 640.0));
		double space = f.StringWidth(" ") * ts * 1.3;
		double maxw = sw * 0.84;
		Array<int> starts;
		Array<double> widths;
		double cw = 0;
		starts.Push(0);
		for (int i = 0; i < ws.Size(); i++)
		{
			double ww = f.StringWidth(ws[i]) * ts;
			if (cw > 0 && cw + space + ww > maxw) { widths.Push(cw); starts.Push(i); cw = ww; }
			else cw += (cw > 0 ? space : 0) + ww;
		}
		widths.Push(cw);
		double lh = (f.GetHeight() + 3) * ts;
		int firstLine = 0, lastLine = starts.Size();
		if (!scActive && band)
		{
			int currentLine = 0;
			for (int l = 1; l < starts.Size(); l++) if (cur >= starts[l]) currentLine = l;
			firstLine = (currentLine / 2) * 2;
			lastLine = min(firstLine + 2, starts.Size());
		}
		double th = (lastLine - firstLine) * lh;
		double bw = 0;
		for (int l = firstLine; l < lastLine; l++) bw = max(bw, widths[l]);
		double padx = 18 * ts, pady = 7 * ts;
		cy = clamp(cy, th / 2 + pady + 4, sh - th / 2 - pady - 4);
		// dev23: a narration caption never lies over a speech bubble: moved above the bubble it would cover (or below it
		// when there is no room above). At most four moves (one per bubble on screen), so it always ends.
		if (band)
		{
			double hx = bw / 2 + padx + 20 * ts, hy = th / 2 + pady + 8 * ts;      // the band's half size, outer layer
			for (int pass = 0; pass < 4; pass++)
			{
				bool moved = false;
				for (int b = 0; b + 3 < d23Boxes.Size(); b += 4)
				{
					double bx0 = d23Boxes[b], by0 = d23Boxes[b + 1], bx1 = bx0 + d23Boxes[b + 2], by1 = by0 + d23Boxes[b + 3];
					if (sw / 2 + hx <= bx0 || sw / 2 - hx >= bx1 || cy + hy <= by0 || cy - hy >= by1) continue;
					double up = by0 - hy - 2, down = by1 + hy + 2;
					cy = (up >= hy) ? up : (down <= sh - hy ? down : hy);
					moved = true;
				}
				if (!moved) break;
			}
		}
		if (band && !scActive)
		{
			double hudTop = min(ViewBottom(sh), sh - ViewBottomFace(sh));
			cy = min(cy, hudTop - th / 2 - pady - 8 * ts - 4);
		}
		double top = cy - th / 2;
		if (band)
		{
			// a soft dark band: three layers, the outer ones fainter
			for (int k = 2; k >= 0; k--)
			{
				double gx = padx + k * 10 * ts, gy = pady + k * 4 * ts;
				Screen.Dim(0x000000, k == 0 ? 0.5 : 0.18, int((sw - bw) / 2 - gx), int(top - gy), int(bw + 2 * gx), int(th + 2 * gy));
			}
		}
		for (int l = firstLine; l < lastLine; l++)
		{
			int i0 = starts[l], i1 = l + 1 < starts.Size() ? starts[l + 1] : ws.Size();
			double x = (sw - widths[l]) / 2, y = top + (l - firstLine) * lh + ts;
			for (int i = i0; i < i1; i++)
			{
				int col = i == cur ? Font.CR_GOLD : Font.CR_CREAM;
				Screen.DrawText(f, Font.CR_UNTRANSLATED, x + ts, y + ts, ws[i], DTA_ScaleX, ts, DTA_ScaleY, ts, DTA_Alpha, 0.85, DTA_Color, Color(255, 0, 0, 0));
				Screen.DrawText(f, Font.CR_UNTRANSLATED, x, y, ws[i], DTA_ScaleX, ts, DTA_ScaleY, ts, DTA_Color, VrkHudHandler.Col(col));
				x += f.StringWidth(ws[i]) * ts + space;
			}
		}
	}

	ui void DrawCentred(String txt, double vw, double vh, double alpha, int col)
	{
		// cards: larger words in the middle of black
		double cw = min(427.0, Screen.GetWidth() / SmallFontMin(Screen.GetHeight())), ch = cw * vh / vw;   // b6: never smaller than the dialogue
		BrokenLines bl = NewSmallFont.BreakLines(txt, int(cw - 60));
		int lh = NewSmallFont.GetHeight() + 3;
		double y = (ch - bl.Count() * lh) / 2;
		for (int i = 0; i < bl.Count(); i++)
		{
			String ln = bl.StringAt(i);
			Screen.DrawText(NewSmallFont, col, (cw - NewSmallFont.StringWidth(ln)) / 2, y + i * lh, ln,
				DTA_VirtualWidthF, cw, DTA_VirtualHeightF, ch, DTA_Alpha, alpha);
		}
	}

	// ---- where a speech box goes
	// mode: 0 speech box with a tail to the anchor, 1 narration (centred, no tail), 2 film subtitle (no tail),
	//       3 off the left edge, 4 off the right edge, 5 Vran (beside his face on the status bar),
	//       6 Vran in a first-person still (tail down to the bottom of the picture)
	ui double ViewBottom(int sh)
	{
		if (StatusBar != null && !automapactive && screenblocks <= 10) return StatusBar.GetTopOfStatusbar();
		return sh;
	}

	ui Vector2, bool Project(RenderEvent e, Vector3 p, int sw, int sh)
	{
		double vb = ViewBottom(sh);
		Vector3 d = p - e.ViewPos;
		double a = e.ViewAngle, pt = e.ViewPitch;
		Vector3 fwd = (cos(a) * cos(pt), sin(a) * cos(pt), -sin(pt));
		Vector3 rgt = (sin(a), -cos(a), 0);
		Vector3 up = (cos(a) * sin(pt), sin(a) * sin(pt), cos(pt));
		double zf = d dot fwd, xr = d dot rgt, yu = d dot up;
		double fov = players[consoleplayer].FOV;
		double f = (vb * 4.0 / 3.0 / 2.0) / tan(fov / 2);
		if (zf < 4) return ((xr >= 0 ? sw * 4 : -sw * 3), vb * 0.4), false;
		return (sw / 2 + f * xr / zf, vb / 2 - f * 1.2 * yu / zf), true;
	}

	ui Vector2, int AnchorFor(RenderEvent e, String speaker, Actor who, int sw, int sh)
	{
		if (speaker.Length() == 0) return (sw / 2, sh * 0.62), 1;
		if (speaker == "VRAN" || who == null) return (sw / 2, sh - ViewBottomFace(sh)), 5;
		Vector2 s; bool front;
		[s, front] = Project(e, who.pos + (0, 0, who.height * 0.92), sw, sh);
		double vb = ViewBottom(sh);
		if (s.x < 0) return (0, clamp(s.y, sh * 0.15, vb * 0.8)), 3;
		if (s.x > sw) return (sw, clamp(s.y, sh * 0.15, vb * 0.8)), 4;
		return (s.x, clamp(s.y, 0, vb)), 0;
	}

	// height above the screen bottom of the top of Vran's face medallion
	ui double ViewBottomFace(int sh)
	{
		double sbh = sh - ViewBottom(sh);
		if (sbh < 8) sbh = sh * 32.0 / 200.0;
		return sbh * 1.9;
	}

	// ---- the panels (9-slice from 192x96 pictures with a 24 px border)
	ui void Piece(TextureID t, double sx, double sy, double sw2, double sh2, double dx, double dy, double dw, double dh, double a)
	{
		if (dw <= 0 || dh <= 0) return;
		Screen.DrawTexture(t, false, dx, dy, DTA_SrcX, sx, DTA_SrcY, sy, DTA_SrcWidth, sw2, DTA_SrcHeight, sh2,
			DTA_DestWidthF, dw, DTA_DestHeightF, dh, DTA_Alpha, a, DTA_TopOffset, 0, DTA_LeftOffset, 0);
	}

	ui void Panel(String name, double x, double y, double w, double h, double b, double a)
	{
		TextureID t = TexMan.CheckForTexture(name, TexMan.Type_Any);
		if (!t.IsValid()) { Screen.Dim(0xF4EAD0, a, int(x), int(y), int(w), int(h)); return; }
		Vector2 ts = TexMan.GetScaledSize(t);
		double s = 24, mw = ts.x - 2 * s, mh = ts.y - 2 * s;
		b = min(b, min(w, h) / 2);
		Piece(t, 0, 0, s, s, x, y, b, b, a);
		Piece(t, s, 0, mw, s, x + b, y, w - 2 * b, b, a);
		Piece(t, ts.x - s, 0, s, s, x + w - b, y, b, b, a);
		Piece(t, 0, s, s, mh, x, y + b, b, h - 2 * b, a);
		Piece(t, s, s, mw, mh, x + b, y + b, w - 2 * b, h - 2 * b, a);
		Piece(t, ts.x - s, s, s, mh, x + w - b, y + b, b, h - 2 * b, a);
		Piece(t, 0, ts.y - s, s, s, x, y + h - b, b, b, a);
		Piece(t, s, ts.y - s, mw, s, x + b, y + h - b, w - 2 * b, b, a);
		Piece(t, ts.x - s, ts.y - s, s, s, x + w - b, y + h - b, b, b, a);
	}

	ui void Tri(Vector2 p1, Vector2 p2, Vector2 p3, Color c, double a)
	{
		let sh = new("Shape2D");
		sh.PushVertex(p1); sh.PushVertex(p2); sh.PushVertex(p3);
		sh.PushCoord((0, 0)); sh.PushCoord((1, 0)); sh.PushCoord((0, 1));
		sh.PushTriangle(0, 1, 2);
		Screen.DrawShapeFill(c, a, sh);
	}

	// A tail from the box edge point 'base' (width along 'along') to the tip.
	ui void Tail(Vector2 base, Vector2 along, Vector2 tip, double w, double a)
	{
		Vector2 b1 = base - along * w, b2 = base + along * w;
		Tri(b1 - along * 1.5, b2 + along * 1.5, tip, Color(255, 0xB0, 0x8A, 0x3E), a);
		Vector2 inset = (tip - base).Unit() * 2;
		Tri(b1 - inset * 1.2, b2 - inset * 1.2, tip - inset * 1.5, Color(255, 0xFB, 0xF5, 0xE6), a);
	}

	// ---- the speech lettering: the game's pixel typeface without its outline (fonts/vpx, made by tools/build_pk3.py),
	// drawn once in a flat colour at a whole-number scale (1 up to about 1000 pixels tall, then 2, 3...).
	ui Font SpeechFont(int sh, int step = 0)
	{
		// dev25 (Chris, 2 Dec 20:35: Caveat "looks cartoonish"): back to the pixel font vpx, a little bigger (SpeechScale /480)
		Font f = Font.GetFont('vpx');
		return f != null ? f : NewSmallFont;
	}

	ui int SpeechScale(int sh, int step = 0)
	{
		double base = min(sh, Screen.GetWidth() * 0.625);
		return max(1, int(base / 480.0 + 0.5) + step);       // dev25 (was /600): 2 from 720 tall, 3 from 1200
	}

	// b6 (Chris: "make the text readable"): the dialogue text's height in screen pixels. Cards, objectives, prompts,
	// captions and hints are never drawn smaller than this; the mini-game kit draws its titles and key prompts at twice it.
	ui double DialoguePx(int sh)
	{
		return SpeechFont(sh).GetHeight() * SpeechScale(sh);
	}
	// the scale NewSmallFont needs to be at least the dialogue size
	ui double SmallFontMin(int sh)
	{
		return DialoguePx(sh) / max(1, NewSmallFont.GetHeight());
	}

	ui void SpeechText(Font f, double x, double y, String s, Color c, double alpha, int sc = 1)
	{
		Screen.DrawText(f, Font.CR_UNTRANSLATED, floor(x), floor(y), s, DTA_Color, c, DTA_Alpha, alpha,
			DTA_ScaleX, sc, DTA_ScaleY, sc);
	}

	// A flat box with a thin brass line round it (speech: #fbf5e6; narration: dark blue).
	ui void FlatBox(double x, double y, double w, double h, bool dark, double alpha)
	{
		int line = 2;
		Screen.Dim(0xB08A3E, alpha, int(x), int(y), int(w), int(h));
		Screen.Dim(dark ? 0x1C2448 : 0xFBF5E6, alpha, int(x) + line, int(y) + line, int(w) - 2 * line, int(h) - 2 * line);
	}

	ui void Bubble(String speaker, String text, Vector2 anc, int mode, double alpha, int sw, int sh)
	{
		if (text.Length() == 0) return;
		double u = sh / 400.0;
		Font f = SpeechFont(sh);
		int sc = SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		double lh = floor(fh * 1.05 + 0.5);
		double pad = floor(fh * 0.6), padTop = floor(fh * 0.45);
		double maxw = sw * 0.45;
		BrokenLines bl = f.BreakLines(text, int((maxw - 2 * pad) / sc));
		double tw = 0;
		for (int i = 0; i < bl.Count(); i++) tw = max(tw, f.StringWidth(bl.StringAt(i)) * sc);
		double w = floor(max(tw + 2 * pad, 70 * u)), h = floor(bl.Count() * lh + padTop * 2 - (lh - fh));
		bool dark = mode == 1 || mode == 2;
		double x, y, gap = 14 * u, m = 8 * u;
		double vb = (mode == 6 || mode == 2) ? sh : ViewBottom(sh);
		Vector2 tipBase = (0, 0), along = (1, 0);
		bool tail = true;
		switch (mode)
		{
		case 1:  x = (sw - w) / 2; y = anc.y - h / 2; tail = false; break;
		case 2:  x = anc.x - w / 2; y = anc.y; tail = false; break;
		case 3:  x = m + gap; y = anc.y - h / 2; tipBase = (x, y + h / 2); along = (0, 1); break;
		case 4:  x = sw - m - gap - w; y = anc.y - h / 2; tipBase = (x + w, y + h / 2); along = (0, 1); break;
		case 5:  x = anc.x - w - 30 * u; y = anc.y - h - gap * 0.6; break;
		case 6:  x = anc.x - w / 2; y = anc.y - h - gap * 1.6; break;
		default:
			if (anc.x > sw / 2) x = anc.x - 18 * u - w; else x = anc.x + 18 * u;
			y = anc.y - h - gap;
			break;
		}
		bool below = false;
		if (mode == 0 && y < m + fh) { y = anc.y + gap; below = true; }
		x = floor(clamp(x, m, sw - w - m));
		y = floor(clamp(y, m + fh, max(m, vb - h - m)));
		if (tail && (mode == 0 || mode == 5 || mode == 6))
		{
			double bx = clamp(anc.x, x + 12 * u, x + w - 12 * u);
			tipBase = below ? (bx, y) : (bx, y + h);
			along = (1, 0);
		}
		if (tail)
		{
			Vector2 tip = anc;
			if (mode == 3) tip = (m, anc.y);
			if (mode == 4) tip = (sw - m, anc.y);
			Vector2 dv = tip - tipBase;
			double len = dv.Length();
			if (len > gap * 4) tip = tipBase + dv.Unit() * gap * 4;
			else if (len > 8 * u) tip = tipBase + dv.Unit() * (len - 6 * u);
			if (len > 1) Tail(tipBase, along, tip, 6 * u, alpha);
		}
		FlatBox(x, y, w, h, dark, alpha);
		d23Boxes.Push(x); d23Boxes.Push(y - fh); d23Boxes.Push(w); d23Boxes.Push(h + fh);   // dev23: the bubble and its name tab
		// soft dark grey-brown on the pale card; cream (the film: pale yellow) on dark blue
		Color tc = dark ? (mode == 2 ? Color(255, 0xF4, 0xE2, 0x9A) : Color(255, 0xF4, 0xEA, 0xD2)) : Color(255, 0x4A, 0x40, 0x38);
		for (int i = 0; i < bl.Count(); i++)
		{
			String ln = bl.StringAt(i);
			double lx = (mode == 1 || mode == 2) ? x + (w - f.StringWidth(ln) * sc) / 2 : x + pad;
			SpeechText(f, lx, y + padTop + i * lh, ln, tc, alpha, sc);
		}
		// the name on a small gold tab on the top edge
		if (speaker.Length() > 0 && mode != 2)
		{
			Font nf = SpeechFont(sh);
			double nfh = nf.GetHeight() * sc;
			double nw = nf.StringWidth(speaker) * sc + nfh * 0.8, nh = floor(nfh * 1.1);
			double nx = x + floor(nfh * 0.6), ny = y - floor(nh * 0.65);
			Screen.Dim(0x8A6420, alpha, int(nx), int(ny), int(nw), int(nh));
			Screen.Dim(0xD9B25A, alpha, int(nx) + 1, int(ny) + 1, int(nw) - 2, int(nh) - 2);
			SpeechText(nf, nx + nfh * 0.4, ny + (nh - nfh) / 2, speaker, Color(255, 0x3A, 0x2A, 0x18), alpha, sc);
		}
	}

	// the gauge on the television: it only ever moves after he has written (Spot the Correction, got right)
	ui void DrawConduct(double px, double py, double pw, double ph, int sw, int sh)
	{
		int v = ext != null ? max(0, ext.Choice("pmconduct")) : 0;
		Font f = SpeechFont(sh);
		int sc = SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		String t = StringTable.Localize("$VRK2_CONDUCT_GAUGE");    // dev23 (dev17 fix 1): the gauge's own key; $VRK2_CONDUCT is the status note's
		double w = max(f.StringWidth(t) * sc + fh, pw * 0.3), x = px + pw - w - fh, y = py + fh;
		// dev23: the drawn gauge (UI_CONDUCT: low, mid, high; its own title on it) when it is in the build
		String gl = v <= 1 ? "UICOND0" : (v <= 3 ? "UICOND1" : "UICOND2");
		if (VrkUiPic.Has(gl)) { double gh = fh * 6; double gw = gh * VrkUiPic.Aspect(gl); VrkUiPic.Draw(gl, px + pw - gw - fh, y, gw, gh); return; }
		FlatBox(x, y, w, fh * 2.8, true, 0.9);
		SpeechText(f, x + fh * 0.5, y + fh * 0.3, t, Color(255, 0xF2, 0xC8, 0x5A), 1.0, sc);
		double bx = x + fh * 0.5, bw = w - fh, by = y + fh * 1.5;
		Screen.Dim(0x0A0E22, 1.0, int(bx), int(by), int(bw), int(fh * 0.8));
		Screen.Dim(0x3E8E5A, 1.0, int(bx), int(by), int(bw * (0.2 + 0.2 * min(v, 4))), int(fh * 0.8));
	}

	ui void DrawClong(RenderEvent e, int sw, int sh)
	{
		if (clongTics <= 0 || clongActor == null) return;
		Font f = SpeechFont(sh);
		int cs = SpeechScale(sh) + 2;
		Vector2 s; bool front;
		[s, front] = Project(e, clongActor.pos + (0, 0, 40 + (40 - clongTics) * 0.8), sw, sh);
		if (!front) return;
		String t = StringTable.Localize("$VRK_CLONG");
		double w = f.StringWidth(t) * cs, a = min(1.0, clongTics / 12.0);
		// dev23: the drawn CLONG (UI_CLONG) when it is in the build
		double ch = sh * 0.12, cw = ch * VrkUiPic.Aspect("UICLONG");
		if (VrkUiPic.Draw("UICLONG", s.x - cw / 2, s.y - ch / 2, cw, ch, a)) return;
		SpeechText(f, s.x - w / 2 + cs, s.y + cs, t, Color(255, 0x20, 0x10, 0x08), a, cs);
		SpeechText(f, s.x - w / 2, s.y, t, Color(255, 0xF2, 0xC8, 0x5A), a, cs);
	}

	ui void DrawTalkPrompt(int sw, int sh)
	{
		if (talkTarget == null || automapactive) return;
		String t = StringTable.Localize(talkTarget is "VrkGlowSeats" ? "$VRK_PROMPT_SIT" : "$VRK_PROMPT_TALK");
		if (ext != null && ext.PromptFor(talkTarget).Length() > 0) t = ext.PromptFor(talkTarget);   // P2:
		let p6x = VrkP6Handler.Find(); if (p6x != null && p6x.PromptFor(talkTarget).Length() > 0) t = p6x.PromptFor(talkTarget);   // P6:
		Font f = SpeechFont(sh);
		int sc = SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		double w = f.StringWidth(t) * sc + fh * 1.2, h = floor(fh * 1.3);
		double x = floor((sw - w) / 2), y = floor(sh * 0.40);          // above the caption band, under the crosshair
		FlatBox(x, y, w, h, true, 0.9);
		SpeechText(f, x + fh * 0.6, y + (h - fh) / 2, t, Color(255, 0xF2, 0xC8, 0x5A), 1.0, sc);
	}

	// The throwing panel (shown while he says his throwing tip): the keys 2, 3, 4 and the three things, nothing more.
	ui void DrawThrowHint(int sw, int sh)
	{
		if (hintTics <= 0 || automapactive) return;
		double a = min(1.0, hintTics / 15.0);
		Font f = SpeechFont(sh);
		int sc = SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		double icon = floor(fh * 1.6), cell = icon + fh * 1.6, pad = floor(fh * 0.5);
		double w = cell * 3 + pad, h = icon + pad * 2;
		double x = floor(sw - w - fh), y = floor(sh * 0.05);
		FlatBox(x, y, w, h, true, a * 0.92);
		static const String keys[] = { "2", "3", "4" };
		static const String pics[] = { "TITMA0", "TITMB0", "TITMC0" };
		for (int i = 0; i < 3; i++)
		{
			double cx = x + pad + i * cell;
			SpeechText(f, cx, y + (h - fh) / 2, keys[i], Color(255, 0xF2, 0xC8, 0x5A), a, sc);
			TextureID t = TexMan.CheckForTexture(pics[i], TexMan.Type_Any);
			if (t.IsValid())
			{
				Vector2 ts = TexMan.GetScaledSize(t);
				double s2 = icon / max(ts.x, ts.y);
				Screen.DrawTexture(t, false, cx + fh * 1.0, y + pad, DTA_DestWidthF, ts.x * s2, DTA_DestHeightF, ts.y * s2,
					DTA_Alpha, a, DTA_TopOffset, 0, DTA_LeftOffset, 0);
			}
		}
	}

	ui void DrawObjective(int sw, int sh)
	{
		String obj = ObjectiveText();
		if (obj.Length() == 0 || automapactive) return;
		double u = sh / 400.0, ts = max(1.0, sh / 360.0);
		ts = max(ts, SmallFontMin(sh));                                    // b6: never smaller than the dialogue
		Font f = NewSmallFont;
		BrokenLines bl = f.BreakLines(obj, int(sw * 0.36 / ts));
		double tw = 0;
		for (int i = 0; i < bl.Count(); i++) tw = max(tw, f.StringWidth(bl.StringAt(i)) * ts);
		double lh = (f.GetHeight() + 1) * ts, pad = 9 * u;
		double x = 8 * u, y = 26 * u, w = tw + 2 * pad, h = bl.Count() * lh + 2 * pad;
		Panel("VBUBPL", x, y, w, h, 7 * u, 0.95);
		for (int i = 0; i < bl.Count(); i++)
			Screen.DrawText(f, Font.CR_GOLD, x + pad, y + pad + i * lh, bl.StringAt(i), DTA_ScaleX, ts, DTA_ScaleY, ts);
	}

	ui void DrawScene(RenderEvent e, int sw, int sh, double vw, double vh)
	{
		if (ext != null && ext.DrawScene(e, sw, sh)) return;              // P2:
		if (scMode == 2)
		{
			if (VrkB22Cards.DrawSceneCard(scCardKey, sw, sh, min(1.0, scTics / 12.0))) return;   // dev22 (DESIGN_HUD 0b)
			Screen.Dim(0, 1.0, 0, 0, sw, sh);
			if (scNar.Length() > 0) DrawCaption(scText, narCur == scNar ? NarWordIndex() : -1, sh / 2, sw, sh, false);
			else DrawCentred(scText, vw, vh, min(1.0, scTics / 12.0), Font.CR_WHITE);
			return;
		}
		bool still = scStill.Length() > 0;
		double px = 0, py = 0, pw = sw, ph = sh;
		if (still)
		{
			Screen.Dim(0, 1.0, 0, 0, sw, sh);
			if (double(sw) / sh > 1.5) { ph = sh; pw = sh * 1.5; px = (sw - pw) / 2; }
			else { pw = sw; ph = sw / 1.5; py = (sh - ph) / 2; }
			TextureID tex = TexMan.CheckForTexture(scStill, TexMan.Type_Any);
			if (Cs24Motion.Draw(self, px, py, pw, ph, e.FracTic)) {}                        // CS24 (dev24): a stop-motion shot
			else if (tex.IsValid())
				Screen.DrawTexture(tex, false, px, py, DTA_DestWidthF, pw, DTA_DestHeightF, ph);
			if (ext != null) ext.DrawOverStill(scStill, px, py, pw, ph);     // P2:
			let p6x = VrkP6Handler.Find(); if (p6x != null) p6x.DrawOverStill(scStill, px, py, pw, ph);   // P6: the talking head, the desk
		}
		if (scMode == 3)
		{
			// WHIFF: the word alone, large and bright, over the dark upper left of the picture (x 0-53%, y 0-40%)
			double a = min(1.0, scTics / 6.0);
			TextureID wt = TexMan.CheckForTexture("VWHIFF", TexMan.Type_Any);
			if (wt.IsValid())
			{
				Vector2 ws = TexMan.GetScaledSize(wt);
				double dw = pw * 0.46, dh = dw * ws.y / ws.x;
				double wx = px + pw * 0.035, wy = py + ph * 0.06;
				Screen.DrawTexture(wt, false, wx, wy, DTA_DestWidthF, dw, DTA_DestHeightF, dh, DTA_Alpha, a,
					DTA_TopOffset, 0, DTA_LeftOffset, 0);
			}
			else
			{
				double sc = pw * 0.40 / max(1, NewSmallFont.StringWidth(scText));
				Screen.DrawText(NewSmallFont, Font.CR_WHITE, px + pw * 0.04, py + ph * 0.08, scText, DTA_ScaleX, sc, DTA_ScaleY, sc, DTA_Alpha, a);
			}
			return;
		}
		if (still && scStill == "CSNEWS") DrawConduct(px, py, pw, ph, sw, sh);
		if (scMode == 6 && mini != null) { mini.Draw(self, sw, sh); return; }
		if (scMode != 1 || NarBusy()) return;

		// Show complete words immediately; scene timing and recorded speech still control advancement.
		String shown = scText;
		Vector2 anc; int mode;
		if (still)
		{
			Vector2 n = VrkScripts.StillAnchor(scStill, scSpeaker);
			if (scSpeaker.Length() == 0) { anc = (sw / 2, py + ph * 0.80); mode = 1; }
			else if (scSpeaker == "FILM") { anc = (px + pw * n.x, py + ph * n.y); mode = 2; }
			else if (n.y > 1.0) { anc = (px + pw * n.x, py + ph); mode = 6; }
			else { anc = (px + pw * n.x, py + ph * n.y); mode = 0; }
		}
		else { [anc, mode] = AnchorFor(e, scSpeaker, scActor, sw, sh); }
		Bubble(scSpeaker == "FILM" ? "" : scSpeaker, shown, anc, mode, 1.0, sw, sh);

		// continue marker and the skip hint
		double u = sh / 400.0;
		if (LineDone() && (scTics / 12) % 2 == 0)
			Screen.DrawText(NewSmallFont, Font.CR_GOLD, sw - 40 * u, sh - 28 * u, ">>", DTA_ScaleX, 1.5 * u, DTA_ScaleY, 1.5 * u);
		if (scId != 'spark')
		{
			String hint = StringTable.Localize("$VRK_SKIPHINT");
			double hu = max(u, SmallFontMin(sh));                              // b6: never smaller than the dialogue
			Screen.DrawText(NewSmallFont, Font.CR_GRAY, sw - NewSmallFont.StringWidth(hint) * hu - 10 * u, 6 * u, hint,
				DTA_ScaleX, hu, DTA_ScaleY, hu, DTA_Alpha, 0.8);
		}
	}

	// =====================================================================================================
	// the view key (KEYCONF binds V to "netevent vrk_view"), and developer aids
	// =====================================================================================================
	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Player < 0 || e.Player >= MAXPLAYERS || !playeringame[e.Player]) return;
		let p = players[e.Player].mo;
		if (e.Name ~== "vrk_view")
		{
			let v = Vran(p);
			if (v != null) v.CycleView();
		}
		else if (e.Name ~== "vrk_where" && p != null)
		{
			Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG pos %.0f %.0f %.0f angle %.0f stage %d", p.pos.x, p.pos.y, p.pos.z, p.angle, stage);
		}
	}

	// =====================================================================================================
	// God mode and scripted actions used in local playtests
	// =====================================================================================================
	Name lastScene;
	int cheatNar;

	static bool CheatOn(String cv) { let c = CVar.FindCVar(cv); return c != null && c.GetBool(); }

	void CheatTick()
	{
		let p = Hero();
		if (p == null || p.player == null) return;
		if (CheatOn("vrk_c_god")) p.player.cheats |= CF_GODMODE; else p.player.cheats &= ~CF_GODMODE;

	}

	void Cheat(String what)
	{
		let p = Hero();
		let v = Vran(p);
		if (p == null) return;
		Console.PrintfEx(PRINT_NONOTIFY, "VRKCHEAT %s", what);
		if (what == "heal") { p.A_SetHealth(max(p.health, 100)); return; }
		if (what == "ammo")
		{
			p.GiveInventory("VrkCupAmmo", 6); p.GiveInventory("VrkTubAmmo", 3); p.GiveInventory("VrkSignAmmo", 1);
			return;
		}
		if (what == "spark")
		{
			if (v == null) return;
			if (!v.spark) { v.WakeSpark(); return; }
			v.spark = false;
			p.GiveInventory("VrkFist", 1);
			p.TakeInventory("VrkSparkFist", 1);
			p.player.PendingWeapon = Weapon(p.FindInventory("VrkFist"));
			return;
		}
		if (what == "koall")
		{
			let it = ThinkerIterator.Create("VrkCrowd");
			Array<VrkCrowd> hit; VrkCrowd c;
			while ((c = VrkCrowd(it.Next())) != null)
				if (c.health > 0 && p.Distance2D(c) < 1400 && (p.CheckSight(c) || c.target != null) && !(c is "VrkJeerLad" && !VrkJeerLad(c).angry))
					hit.Push(c);
			for (int i = 0; i < hit.Size(); i++) if (hit[i] && hit[i].health > 0) hit[i].DamageMobj(null, p, 100000, 'Melee', DMG_FORCED);
			Console.PrintfEx(PRINT_NONOTIFY, "VRKCHEAT knocked out %d", hit.Size());
			return;
		}
		if (what == "doors")
		{
			static const int tags[] = { 5, 10, 20, 25, 50, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70 };
			for (int i = 0; i < 15; i++) Door_Open(tags[i], 64);
			p.GiveInventory("VrkFireExitKey", 1);
			return;
		}
		if (what == "nar")
		{
			if (narIds.Size() == 0) return;
			cheatNar = cheatNar % narIds.Size();
			narQueue.Clear();
			NarStart(narIds[cheatNar], false);
			Console.PrintfEx(PRINT_NONOTIFY, "VRKCHEAT narration %d %s", cheatNar, narIds[cheatNar]);
			cheatNar++;
			return;
		}
		if (what == "replay")
		{
			if (scActive || lastScene == 'none' || lastScene == '') return;
			if (lastScene == 'film') StartFilm(); else StartScene(lastScene);
			return;
		}
		if (what.Left(4) == "skip") CheatSkip(what.Mid(4).ToInt());
	}

	// Jump to a beat of the level: the same set-ups the test harness uses.
	void CheatSkip(int k)
	{
		if (ext != null && ext.chapter != null) { ext.chapter.Skip(k); return; }   // P2:
		let p = Hero();
		let v = Vran(p);
		if (scActive) SkipScene();
		NarStop(); narQueue.Clear();
		if (koKind != 0) { koKind = 0; Level.SetFrozen(false); }
		Door_Open(TAG_FRONT, 64); Door_Open(TAG_TURNSTILE, 64);
		if (k >= 2) Door_Open(TAG_SCREEN1, 64);
		if (k >= 3) { ClearFight(FIGHT_BRAWL); ClearFight(FIGHT_DMADDS); ClearFight(FIGHT_BRAWL + 100); manager = null; }
		AudreyFollowing();
		switch (k)
		{
		case 1: stage = ST_GOIN; Put(512, 420, 90); break;
		case 2: stage = ST_SEATS; if (glowSeats) glowSeats.SetGlowing(true); Put(448, 1660, 90); break;
		case 3: stage = ST_SEATS; StartFilm(); SkipScene(); break;
		case 4: stage = ST_SEATS; StartFilm(); SkipScene(); ClearFight(FIGHT_BRAWL); brawlLeft = 0; waveIdx = waves.Size(); Put(448, 2100, 90); break;
		case 5:
			throughFireExit = false;
			stage = ST_ESCAPE; audreyHud = true; if (v) v.WakeSpark(); p.GiveInventory("VrkFireExitKey", 1);
			Put(720, 2112, 0); SaveCheckpoint(); break;
		case 6: stage = ST_ESCAPE; audreyHud = true; if (v) v.WakeSpark(); Put(1600, 1792, 0); SaveCheckpoint(); break;
		case 7: stage = ST_S2; audreyHud = true; if (v) v.WakeSpark(); Door_Open(TAG_SCREENEXIT, 64); Put(2600, 1800, 90); SaveCheckpoint(); break;
		case 8: stage = ST_ALLEY; audreyHud = true; if (v) v.WakeSpark(); Put(2900, 2420, 0); break;
		}
		if (audrey) audrey.PlaceNear(p);
		SetMusic();
	}

	clearscope String RoomName(Vector2 at) const
	{
		let p6x = VrkP6Handler.Find(); if (p6x != null) return p6x.RoomName(at);   // P6:
		if (ext != null && ext.chapter != null) return ext.chapter.RoomName(at);   // P2:
		double x = at.x, y = at.y;
		if (y < 336) return "Street (under the marquee)";
		if (x < 112 && y > 2150 && y < 2260) return "Backstage (the Duty Manager)";
		if (x < 128 && y > 950 && y < 1290) return "Toilets";
		if (x >= 128 && x <= 832 && y < 912) return "Lobby (Marge)";
		if (x >= 128 && x <= 896 && y < 1440) return "Concourse (Dev)";
		if (x > 896 && x < 1260 && y > 950 && y < 1290) return "Arcade (the Lads, the claw machine)";
		if (x >= 128 && x <= 768 && y >= 1440 && y < 2176) return "Screen 1";
		if (x >= 128 && x <= 768 && y >= 2176 && y < 2240) return "Screen 1 stage";
		if (x > 768 && x <= 1120 && y >= 2080 && y < 2160) return "Staff corridor";
		if (x > 768 && x <= 1140 && y >= 2160 && y < 2440) return "Store room";
		if (x >= 1056 && x <= 1184 && y >= 1600 && y < 2080) return "Stairs and landing";
		if (x > 1184 && x < 1536 && y > 1560 && y < 1740) return "Projection booth";
		if (x >= 1128 && x < 1536 && y >= 1740 && y < 1830) return "Passage to Screen 2";
		if (x >= 1536 && x < 2448 && y >= 1344 && y <= 2048) return "Screen 2";
		if (x >= 2448 && x < 2528 && y >= 1600 && y <= 1792) return "Exit behind the screen";
		if (x >= 2528 && y < 2304) return "Alley";
		if (x >= 2528) return "Street corner (bus stop)";
		return "?";
	}

	// =====================================================================================================
	// test harness (vrk_scene CVar, set from the address: +set vrk_scene N). Does nothing unless it is set.
	// =====================================================================================================
	void Put(double x, double y, double ang)
	{
		let p = Hero();
		if (p == null) return;
		p.SetOrigin((x, y, p.pos.z), false);
		p.SetZ(p.CurSector.floorplane.ZAtPoint(p.pos.xy));
		p.angle = ang;
		p.pitch = 0;
		p.ClearInterpolation();
	}

	void AudreyFollowing()
	{
		if (audrey == null) return;
		audrey.following = true;
		audrey.PlaceNear(Hero());
	}

	Actor SpawnNear(Class<Actor> cls, double dist, double angOfs = 0)
	{
		let p = Hero();
		double a = p.angle + angOfs;
		let mo = Actor.Spawn(cls, p.pos + (cos(a) * dist, sin(a) * dist, 0));
		return mo;
	}

	void FirePlayerWeapon(Class<Weapon> wc, StateLabel st = "Fire")
	{
		let p = Hero();
		let w = Weapon(p.FindInventory(wc));
		if (w == null) return;
		p.player.ReadyWeapon = w;
		p.player.PendingWeapon = WP_NOCHANGE;
		p.player.SetPsprite(PSP_WEAPON, w.FindState(st));
	}

	void RunTest(int n)
	{
		if (ext != null && ext.RunTest(n)) return;                        // P2:
		let p = Hero();
		let v = Vran(p);
		Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG running test scene %d", n);
		if (n != 30) { Door_Open(TAG_FRONT, 64); Door_Open(TAG_TURNSTILE, 64); Door_Open(TAG_SCREEN1, 64); }
		switch (n)
		{
		case 1: StartScene('intro', CVar.FindCVar("vrk_step").GetInt()); break;
		case 2: stage = ST_MEET; Put(512, 190, 90); TalkTo(audrey); break;           // walk up and press E: the meeting
		case 3: stage = ST_GOIN; AudreyFollowing(); Put(640, 720, 0); TalkTo(FindClass("VrkMarge")); break;
		case 4: stage = ST_SCOOP; AudreyFollowing(); p.GiveInventory("VrkScoop", 1); Put(704, 1240, 90); TalkTo(FindClass("VrkDev")); break;
		case 5: stage = ST_SCOOP; AudreyFollowing(); Put(1040, 1150, 30); break;  // the arcade, the jeering Lads, the claw machine
		case 6: stage = ST_SEATS; AudreyFollowing(); StartFilm(CVar.FindCVar("vrk_step").GetInt()); break;
		case 7: stage = ST_SEATS; AudreyFollowing(); StartFilm(); SkipScene(); break;   // straight into the brawl
		case 8: stage = ST_SEATS; AudreyFollowing(); StartFilm(); SkipScene(); ClearFight(FIGHT_BRAWL); brawlLeft = 0; waveIdx = waves.Size(); Put(448, 2100, 90); break;
		case 9:
			stage = ST_DM; AudreyFollowing(); audreyHud = true; Put(448, 2000, 90);
			manager = VrkDutyManager(SpawnNear("VrkDutyManager", 160));
			if (manager) { manager.target = p; manager.A_SetHealth(210); manager.radioed = true; }
			break;
		case 10:
			stage = ST_ESCAPE; AudreyFollowing(); audreyHud = true; if (v) v.WakeSpark();
			p.GiveInventory("VrkFireExitKey", 1); Put(720, 2112, 0); SetMusic(); SaveCheckpoint(); break;
		case 11: stage = ST_ESCAPE; AudreyFollowing(); audreyHud = true; if (v) v.WakeSpark(); Put(920, 2200, 90); break;
		case 12: stage = ST_ESCAPE; AudreyFollowing(); audreyHud = true; if (v) v.WakeSpark(); Put(1600, 1792, 0); break;
		case 13: stage = ST_S2; AudreyFollowing(); audreyHud = true; if (v) v.WakeSpark(); Put(2600, 1800, 90); break;
		case 14: stage = ST_ALLEY; AudreyFollowing(); audreyHud = true; if (v) v.WakeSpark(); Put(2880, 2440, 0); break;
		case 15: stage = ST_SCOOP; AudreyFollowing(); Put(704, 1240, 90); break;        // jump test at the counter
		case 16:                                                                       // throw test
			stage = 99; AudreyFollowing(); Put(448, 1500, 90);
			p.GiveInventory("VrkTubAmmo", 3); p.GiveInventory("VrkCupAmmo", 6); p.GiveInventory("VrkSignAmmo", 1);
			for (int i = 0; i < 3; i++) { let c = VrkCrowd(SpawnNear("VrkLad", 260, -20 + i * 20)); if (c) c.fight = 9; }
			break;
		case 17:                                                                       // punch test
			stage = 99; AudreyFollowing(); Put(448, 1500, 90); p.A_SetHealth(500);
			{ let c = VrkCrowd(SpawnNear("VrkLad", 44)); if (c) { c.fight = 9; c.A_SetHealth(400); c.target = p; testActor = c; } }
			break;
		case 18:                                                                       // Audrey knocked out
			stage = ST_SEATS; AudreyFollowing(); StartFilm(); SkipScene(); break;
		case 19: stage = ST_SEATS; AudreyFollowing(); StartFilm(); SkipScene(); break;  // Vran knocked out
		case 20: stage = ST_GOIN; AudreyFollowing(); break;                               // follow, then a catch-up
		case 21: stage = ST_SEATS; AudreyFollowing(); if (glowSeats) glowSeats.SetGlowing(true); Put(448, 1700, 90); break;
		case 23: case 24: case 25:                                                     // a line from Audrey: in view, to one side, behind
			stage = ST_GOIN; Put(512, 500, 90);
			if (audrey)
			{
				double off = n == 23 ? 0 : (n == 24 ? 70 : 180);
				audrey.following = false;
				audrey.SetOrigin((512 + cos(90 + off) * 140, 500 + sin(90 + off) * 140, 0), false);
				audrey.angle = 270 + off;
			}
			StartScene('test_aud');
			break;
		case 26: stage = ST_GOIN; AudreyFollowing(); Put(512, 500, 90); StartScene('test_vran'); break;
		case 27: stage = ST_GOIN; AudreyFollowing(); Put(512, 500, 90); StartScene('test_narr'); break;
		case 28:                                                                       // a bark during play
			stage = ST_GOIN; Put(512, 500, 90);
			if (audrey) { audrey.following = false; audrey.SetOrigin((470, 680, 0), false); audrey.angle = 270; }
			break;
		case 30:                                                                       // look at a door (vrk_step), open it with vrk_hold 1
		{
			static const int dx[] = { 512, 512, 320, 200, 690, 880, 1440, 2300, 2620, 200, 1100 };
			static const int dy[] = { 210, 820, 1350, 2208, 2112, 2090, 1792, 1696, 1696, 1088, 1648 };
			static const int da[] = { 90, 90, 90, 180, 0, 90, 0, 0, 180, 180, 0 };
			int k = clamp(CVar.FindCVar("vrk_step").GetInt(), 0, 10);
			stage = 99;
			Put(dx[k], dy[k], da[k]);
			if (audrey) audrey.SetOrigin((-200, 1000, 0), false);
			break;
		}
		case 40:                                                                       // the Duty Manager fight, a scripted player
		case 41:                                                                       // the same, never healing
		case 42:                                                                       // the whole Screen 1 brawl, then him
		case 43:                                                                       // the same, never healing
		case 44:                                                                       // PT4: the brawl, knocked out twice mid-fight (vrk_step 1: Audrey instead)
		case 45:                                                                       // PT4: the watchdog: the crowd hidden backstage, one removed uncounted
			stage = ST_SEATS; AudreyFollowing(); StartFilm(); SkipScene();
			if (n <= 41) { ClearFight(FIGHT_BRAWL); brawlLeft = 0; waveIdx = waves.Size(); Put(448, 2000, 90); }
			if (n == 41 || n == 43) noAudreyHeal = true;
			botStart = 0; botDone = 0; botLowest = 100;
			Console.PrintfEx(PRINT_NONOTIFY, "VRKBOT start skill %d mode %s", G_SkillPropertyInt(SKILLP_ACSReturn), (n == 41 || n == 43) ? "never heals" : "jab and eat when low");
			break;
		case 46:                                                                       // b9: the Duty Manager punched while down (playtest five B1, six 3);
			stage = ST_DM; AudreyFollowing(); audreyHud = true; Put(448, 2000, 90);     // vrk_step 2: then he is removed, 3: then thrown out of the room
			manager = VrkDutyManager(SpawnNear("VrkDutyManager", 160));
			if (manager) manager.target = p;
			break;
		case 50: Put(512, 140, 90); p.A_SetHealth(30); break;                         // cheats, one after another
		case 60:                                                                       // the full run (scripted, not a human)
			p.player.cheats |= CF_GODMODE;
			frStep = 0; frWait = 0;
			Console.PrintfEx(PRINT_NONOTIFY, "VRKRUN start (scripted full run: teleports between beats, dialogue auto-advances)");
			StartScene('intro');
			break;
		case 61:                                                                       // the store room: the second lanyard dodge
			stage = ST_ESCAPE; AudreyFollowing(); audreyHud = true; if (v) v.WakeSpark(); Put(920, 2300, 90); AudreyFollowing(); break;
		case 64:                                                                       // the popcorn line on entering the concourse
			stage = ST_CONCOURSE; AudreyFollowing(); Put(500, 1000, 90); break;
		case 72: stage = 99; Put(96, 1088, 180); if (audrey) audrey.SetOrigin((-200, 1000, 0), false); break;   // the toilets from the door
		case 73: stage = 99; Put(1230, 1650, 0); break;                                                       // the booth
		case 74: stage = ST_GOIN; AudreyFollowing(); Put(560, 700, 0); break;                                 // Marge at her counter
		case 75: stage = 99; Put(-200, 1120, 30); break;                                                      // the toilets, urinals and sinks
		case 76: StartScene('ending', CVar.FindCVar("vrk_step").GetInt()); break;      // the ending from a step (18: the end card)
		case 77:                                                                       // the Duty Manager fight seen from above
			stage = ST_DM; AudreyFollowing(); audreyHud = true; Put(448, 1880, 90);
			manager = VrkDutyManager(SpawnNear("VrkDutyManager", 220));
			if (manager) manager.target = p;
			if (v && CVar.FindCVar("vrk_step").GetInt() == 1) { v.CycleView(); v.CycleView(); }
			break;
		case 78: stage = ST_S2; AudreyFollowing(); Door_Open(TAG_SCREENEXIT, 64); Put(2650, 1820, 270); break;   // the alley Lads smoking
		case 79: stage = ST_GOIN; Put(470, 640, 250); break;                                                        // the lobby posters
		case 80: stage = 99; Put(494, 1636, 0); break;
		case 82: stage = ST_MEET; Put(512, 120, 90); break;                                                        // PT4: Audrey in view, then E on her at once
		case 84: stage = 99; Put(512, 500, 90); if (audrey) audrey.SetOrigin((-200, 1000, 0), false); StartScene('test_mini'); break;   // B6: a mini-game (vrk_step 0 pick, 1 stop, 2 hold, 3 flash)
		case 83:                                                                       // B6: at the stage drinks, facing them; the test's real clicks punch (vrk_step 1: the kicked trolley)
			stage = 99;
			if (audrey) audrey.SetOrigin((-200, 1000, 0), false);
			if (CVar.FindCVar("vrk_step").GetInt() == 1) { Put(450, 2150, 90); Actor.Spawn("VrkTrolley", (450, 2200, -40)); }
			else Put(370, 2160, 90);
			break;
		case 81: stage = ST_MEET; Put(512, 100, 270); break;                                                       // the church door across the street                                                              // seats to break
		case 70:                                                                       // top-down view in the street
			stage = ST_GOIN; AudreyFollowing(); Put(512, 200, 45); if (audrey) audrey.SetOrigin((560, 230, 0), false);
			if (v) { v.CycleView(); v.CycleView(); }
			break;
		case 71:                                                                       // top-down view in the brawl
			stage = ST_SEATS; AudreyFollowing(); StartFilm(); SkipScene(); Put(448, 1900, 270); AudreyFollowing();
			if (v) { v.CycleView(); v.CycleView(); }
			break;
		case 22:                                                                       // all five, side by side
			Put(448, 1500, 90);
			{
				static const String who[] = { "VrkLad", "VrkBigFella", "VrkHandbag", "VrkAttendant", "VrkDutyManager" };
				for (int i = 0; i < 5; i++)
				{
					let c = VrkCrowd(Actor.Spawn(who[i], (448 - 160 + i * 80, 1700, p.pos.z)));
					if (c) { c.bDormant = true; c.angle = 270; c.fight = 9; }
				}
				if (audrey) { audrey.SetOrigin((448 + 240, 1640, audrey.pos.z), false); audrey.angle = 250; }
			}
			break;
		}
	}

	// A scripted player for the Duty Manager fight: walks at the nearest of them, only ever the plain jab, and (if
	// allowed) goes for the nearest food under 40 health. It does not dodge. Reports the result in the log.
	void BotTick(PlayerPawn p, Vran v, int t, bool eats)
	{
		if (botDone) return;
		if (botStart == 0 && (stage == ST_DM || (stage == ST_BRAWL && testScene >= 42))) botStart = t;
		if (stage == ST_DMINTRO && botDone == 0 && !botBrawlSaid && testScene >= 42)
		{
			botBrawlSaid = true;
			Console.PrintfEx(PRINT_NONOTIFY, "VRKBOT brawl over after %d s: health %d lowest %d heals %d food %d", (t - botStart) / 35, p.health, botLowest, botHeals, botFood);
		}
		if (botStart > 0 && (t - botStart) % 350 == 0)
			Console.PrintfEx(PRINT_NONOTIFY, "VRKBOT t %d health %d manager %d adds %d heals %d food %d", (t - botStart) / 35, p.health,
				manager ? manager.health : -1, AliveInFight(FIGHT_DMADDS), botHeals, botFood);
		if (koKind == 1)
		{
			botDone = 1;
			Console.PrintfEx(PRINT_NONOTIFY, "VRKBOT RESULT lose skill %d after %d s manager health %d heals %d food %d",
				G_SkillPropertyInt(SKILLP_ACSReturn), (t - botStart) / 35, manager ? manager.health : -1, botHeals, botFood);
			return;
		}
		if (botStart > 0 && (stage == ST_ESCAPE || (manager != null && manager.health <= 0)))
		{
			botDone = 1;
			Console.PrintfEx(PRINT_NONOTIFY, "VRKBOT RESULT win skill %d after %d s health %d lowest %d heals %d food %d",
				G_SkillPropertyInt(SKILLP_ACSReturn), (t - botStart) / 35, p.health, botLowest, botHeals, botFood);
			return;
		}
		if (scActive || koKind != 0 || p.health <= 0) return;
		if (botStart > 0) botLowest = min(botLowest, p.health);
		// never heals: no food anywhere (and Audrey keeps her plasters)
		if (!eats)
		{
			let fi = ThinkerIterator.Create("VrkFood");
			Array<Actor> gone; Actor f;
			while ((f = Actor(fi.Next())) != null) if (Inventory(f).Owner == null) gone.Push(f);
			for (int i = 0; i < gone.Size(); i++) gone[i].Destroy();
		}
		if (botFireWait > 0) botFireWait--;
		// food first when low (unless someone is right on him; food it cannot reach is given up after a second)
		Actor close = NearestHostile(p, 110);
		if (eats && p.health < 40 && close == null)
		{
			let it = ThinkerIterator.Create("VrkFood");
			Actor f, best = null;
			double bd = 1e9;
			while ((f = Actor(it.Next())) != null)
			{
				if (Inventory(f).Owner != null || f.bInvisible || botSkip.Find(f) < botSkip.Size()) continue;
				if (abs(f.pos.z - p.pos.z) > 40) continue;
				double d = p.Distance2D(f);
				if (d < bd) { bd = d; best = f; }
			}
			if (best != null && bd < 1200)
			{
				p.angle = p.AngleTo(best);
				Vector2 before = p.pos.xy;
				BotStep(p, best.pos.xy, 9);
				if ((p.pos.xy - before).Length() < 1) { if (++botStuck > 35) { botSkip.Push(best); botStuck = 0; } }
				else botStuck = 0;
				return;
			}
		}
		Actor foe = NearestHostile(p, 1500);
		if (foe == null && manager != null && manager.health > 0) foe = manager;
		if (foe == null) return;
		p.angle = p.AngleTo(foe);
		p.pitch = 0;
		double d = p.Distance2D(foe);
		if (d > 60) BotStep(p, foe.pos.xy, 8);
		if (d < 80 && botFireWait == 0 && p.player.WeaponState & WF_WEAPONREADY)
		{
			FirePlayerWeapon(v && v.spark ? "VrkSparkFist" : "VrkFist", "Fire");
			botFireWait = 14;
		}
	}

	void BotStep(PlayerPawn p, Vector2 to, double spd)
	{
		Vector2 dv = to - p.pos.xy;
		if (dv.Length() < 4) return;
		double a = atan2(dv.y, dv.x);
		static const double tries[] = { 0, 35, -35, 70, -70 };
		for (int i = 0; i < 5; i++)
			if (p.TryMove(p.pos.xy + (cos(a + tries[i]), sin(a + tries[i])) * spd, true)) return;
	}

	// The scripted full run: from the street to the end card, teleporting between the beats, every trigger in order.
	void FrNext(int wait = 20)
	{
		frStep++;
		frWait = wait;
		let p = Hero();
		Console.PrintfEx(PRINT_NONOTIFY, "VRKRUN step %d stage %d health %d room %s", frStep, stage, p ? p.health : -1, p ? RoomName(p.pos.xy) : "");
	}

	void FrPut(double x, double y, double ang)
	{
		Put(x, y, ang);
		if (audrey) audrey.PlaceNear(Hero());
	}

	void FullRunTick(PlayerPawn p, Vran v, int t)
	{
		if (scActive || koKind != 0) return;
		if (frWait > 0) { frWait--; return; }
		if (t - frLast > 35 * 120) { Console.PrintfEx(PRINT_NONOTIFY, "VRKRUN stuck at step %d stage %d", frStep, stage); frLast = t; }
		switch (frStep)
		{
		case 0: if (stage == ST_MEET && narQueue.Size() == 0 && !NarBusy()) { Put(512, 190, 90); TalkTo(audrey); frLast = t; FrNext(); } break;
		case 1: if (stage == ST_GOIN) { FrPut(512, 600, 90); FrNext(40); } break;
		case 2: if (!NarBusy() && narQueue.Size() == 0) { FrPut(640, 720, 0); TalkTo(FindClass("VrkMarge")); FrNext(); } break;
		case 3: if (stage == ST_CONCOURSE) { FrPut(500, 1000, 90); FrNext(); } break;
		case 4: if (stage == ST_DEV) { FrPut(704, 1240, 90); TalkTo(FindClass("VrkDev")); FrNext(); } break;
		case 5: if (stage == ST_SCOOP && !NarBusy() && narQueue.Size() == 0) { FrPut(1000, 1150, 20); FrNext(60); } break;
		case 6:
			if (NarBusy() || narQueue.Size() > 0) break;
			p.GiveInventory("VrkScoop", 1); FrPut(704, 1240, 90); TalkTo(FindClass("VrkDev")); FrNext(); break;
		case 7: if (stage == ST_SEATS) { FrPut(352, 1760, 90); UseGlowSeats(glowSeats); FrNext(); } break;
		case 8:
			if (stage == ST_BRAWL) { if ((t % 70) == 0) Cheat("koall"); }
			else if (stage == ST_DMINTRO || stage == ST_DM) FrNext(10);
			break;
		case 9:
			if (stage == ST_DM && manager != null && manager.health > 0)
			{
				manager.DamageMobj(null, p, manager.health - manager.maxHp / 3 + 2, 'Melee', DMG_FORCED);
				FrNext(10);
			}
			break;
		case 10:
			if (manager != null && manager.sparkDone && !manager.menacing) { manager.DamageMobj(null, p, 100000, 'Melee', DMG_FORCED); FrNext(); }
			break;
		case 11:
			if (stage == ST_ESCAPE) { p.GiveInventory("VrkFireExitKey", 1); FrPut(900, 2112, 0); FrNext(30); }
			break;
		case 12: if (!NarBusy() && narQueue.Size() == 0) { Put(920, 2300, 90); AudreyFollowing(); FrNext(); } break;
		case 13: if (storeDone) { FrPut(1600, 1792, 0); FrNext(); } break;
		case 14:
			if (stage == ST_S2) { Cheat("koall"); FrPut(2600, 1800, 90); FrNext(30); }
			break;
		case 15:
			if (stage == ST_ALLEY && !NarBusy() && narQueue.Size() == 0)
			{
				Cheat("koall");
				Put(2900, 2440, 0);
				if (audrey) { audrey.SetOrigin((2880, 2400, 0), false); audrey.ClearInterpolation(); }
				FrNext();
			}
			break;
		case 16: if (stage == ST_END) FrNext(); break;
		}
	}

	// PT4: the Screen 1 brawl soft-lock (Chris, 2 December): knocked out mid-brawl, back at the checkpoint, the count
	// said 5 left, then 3, with nobody in the room. The bot fights; after four knock-outs Vran (or with vrk_step 1,
	// Audrey) is knocked out, twice; the state of the fight is logged every five seconds.
	int pt4Kos, pt4KoAt;
	void PT4BrawlTest(PlayerPawn p, Vran v, int t)
	{
		if (koKind == 0 && botDone && (stage == ST_BRAWL || stage == ST_DMINTRO || stage == ST_DM)) { botDone = 0; botStart = 0; }
		BotTick(p, v, t, true);
		if (t % 175 == 0) PT4BrawlLog("t " .. t / 35);
		if (pt4Kos < 2 && koKind == 0 && stage == ST_BRAWL && !scActive && brawlLeft <= brawlTotal - 4 && t - pt4KoAt > 35 * 8)
		{
			pt4Kos++; pt4KoAt = t;
			PT4BrawlLog("before knock-out " .. pt4Kos);
			let c = VrkCrowd(FindClass("VrkLad"));
			if (CVar.FindCVar("vrk_step").GetInt() == 1 && audrey != null) audrey.DamageMobj(c, c, 500, 'Melee');
			else p.DamageMobj(c, c, 500, 'Melee');
		}
		if (pt4KoAt > 0 && t == pt4KoAt + 200) PT4BrawlLog("after restore " .. pt4Kos);
	}

	void PT4BrawlLog(String when)
	{
		let it = ThinkerIterator.Create("VrkCrowd");
		VrkCrowd c;
		String ps = "";
		int up = 0, down = 0;
		while ((c = VrkCrowd(it.Next())) != null)
		{
			if (c.fight != FIGHT_BRAWL) continue;
			if (c.health > 0) { up++; ps = ps .. String.Format(" [%s %.0f,%.0f %s]", c.GetTag(), c.pos.x, c.pos.y, RoomName(c.pos.xy)); }
			else down++;
		}
		Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG brawl %s: stage %d left %d total %d wave %d/%d alive %d down %d ko %d frozen %d sc %d:%s",
			when, stage, brawlLeft, brawlTotal, waveIdx, waves.Size(), up, down, koKind, Level.isFrozen(), scActive, ps);
	}

	Actor FindClass(Class<Actor> cls)
	{
		let it = ThinkerIterator.Create(cls);
		return Actor(it.Next());
	}

	void TestTick()
	{
		testTimer++;
		if (ext != null && ext.TestTick(testTimer)) return;               // P2:
		let p = Hero();
		let v = Vran(p);
		if (p == null) return;
		int t = testTimer;
		switch (testScene)
		{
		case 15:   // jump onto the counter
			if (t == 20) { p.vel.z = 8; p.Thrust(4, p.angle); }
			if (t == 60) Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG jump test z %.0f (counter top 40)", p.pos.z);
			break;
		case 16:   // throw a tub, a cup, the sign
			if (t == 30) FirePlayerWeapon("VrkThrowTub");
			if (t == 80) FirePlayerWeapon("VrkThrowCup");
			if (t == 120) FirePlayerWeapon("VrkThrowSign");
			if (t == 200) Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG throw test: tub %d cup %d sign %d left", p.CountInv("VrkTubAmmo"), p.CountInv("VrkCupAmmo"), p.CountInv("VrkSignAmmo"));
			break;
		case 17:   // jab, jab, heavy
			if (t == 40 || t == 70) { let c = testActor; Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG after jab: lad health %d", c ? c.health : -1); }
			if (t == 20 || t == 45) FirePlayerWeapon(v && v.spark ? "VrkSparkFist" : "VrkFist", "Fire");
			if (t == 80) FirePlayerWeapon("VrkFist", "Heavy");
			if (t == 110) { let c = testActor; Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG punch test: lad health %d", c ? c.health : -1); }
			if (t == 120 && v) v.WakeSpark();
			if (t == 150) FirePlayerWeapon("VrkSparkFist", "Heavy");
			if (t == 175) { let c = testActor; Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG spark punch: lad health %d", c ? c.health : -1); }
			if (t == 200 && testActor) { testActor.SetOrigin(p.pos + (cos(p.angle) * 50, sin(p.angle) * 50, 0), false); FirePlayerWeapon("VrkSparkFist", "Lunge"); }
			if (t == 230) { let c = testActor; Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG running punch: lad health %d", c ? c.health : -1); }
			if (t == 240 && testActor) { testActor.SetOrigin(p.pos + (cos(p.angle) * 44, sin(p.angle) * 44, 0), false); p.SetZ(p.pos.z + 30); p.vel.z = 2; FirePlayerWeapon("VrkSparkFist", "Hammer"); }
			if (t == 270) { let c = testActor; Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG jumping punch: lad health %d", c ? c.health : -1); }
			break;
		case 18:   // a Handbag knocks Audrey out
			if (t == 330 && audrey) audrey.DamageMobj(null, FindClass("VrkLad"), 500, 'Melee');
			if (t == 331) Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG audrey down %d ko %d", audrey ? audrey.down : -1, koKind);
			if (t == 520) Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG after restore: stage %d audrey down %d health %d", stage, audrey ? audrey.down : -1, audrey ? audrey.health : -1);
			break;
		case 19:   // Vran knocked out
			if (t == 330) { let c = FindClass("VrkLad"); p.DamageMobj(c, c, 500, 'Melee'); }
			if (t == 520) Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG after restore: stage %d health %d", stage, p.health);
			break;
		case 9:    // the Duty Manager: a hit takes him under a third (the spark), later a knock-out (the key)
			if (t == 60 && manager) manager.DamageMobj(null, p, 20, 'Melee');
			if (t == 420 && manager && manager.health > 0) manager.DamageMobj(null, p, 999, 'Melee');
			if (t == 600) Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG after manager: stage %d spark %d key on floor %d", stage, v ? v.spark : -1, FindClass("VrkFireExitKey") != null);
			break;
		case 30:
			if (t == 40 && CVar.FindCVar("vrk_hold").GetBool())
			{
				static const int tg[] = { 5, 10, 20, 25, 62, 63, 66, 50, 67, 61, 65 };
				Door_Open(tg[clamp(CVar.FindCVar("vrk_step").GetInt(), 0, 10)], 64);
			}
			break;
		case 71:
			if (t % 175 == 0)
			{
				let it = ThinkerIterator.Create("VrkTopFigure");
				VrkTopFigure f; int n = 0, shown = 0;
				while ((f = VrkTopFigure(it.Next())) != null) { n++; if (!f.bInvisible) shown++; }
				let ci = ThinkerIterator.Create("VrkCrowd"); VrkCrowd c; String ps = "";
				while ((c = VrkCrowd(ci.Next())) != null) if (c.fight == FIGHT_BRAWL) ps = ps .. String.Format(" (%.0f,%.0f %s)", c.pos.x, c.pos.y, c.CurState ? "ok" : "-");
				Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG top figures %d shown %d; brawl crowd:%s", n, shown, ps);
			}
			break;
		case 6:    // sitting must be steady: the eye height over the first two seconds
			if (t >= 5 && t <= 75 && t % 5 == 0 && p.player)
				Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG seated t %d z %.2f viewz %.2f velz %.2f", t, p.pos.z, p.player.viewz, p.vel.z);
			break;
		case 28:
			if (t % 140 == 30) { barkCooldown = 0; Bark("$VRK_BARK_FOLLOW2", true); }
			break;
		case 40:
		case 41:
		case 42:
		case 43:
			BotTick(p, v, t, testScene == 40 || testScene == 42);
			break;
		case 44:
			PT4BrawlTest(p, v, t);
			break;
		case 46:
			if (manager != null && !manager.bDestroyed && manager.health > 0)
			{
				if (t >= 70 && t <= 280 && t % 12 == 10) { manager.DamageMobj(p, p, 8, 'Melee'); manager.Thrust(10, p.angle); manager.KnockFlat(45); }
				if (t % 35 == 0) Console.PrintfEx(PRINT_NONOTIFY, "VRKB9 dm test t %d at %.0f %.0f health %d room %s", t, manager.pos.x, manager.pos.y, manager.health, RoomName(manager.pos.xy));
				int st9 = CVar.FindCVar("vrk_step").GetInt();
				if (t == 350 && st9 == 2) { Console.PrintfEx(PRINT_NONOTIFY, "VRKB9 dm test: removing him"); manager.Destroy(); }
				else if (t == 350 && st9 == 3) { Console.PrintfEx(PRINT_NONOTIFY, "VRKB9 dm test: throwing him out of the room"); manager.SetOrigin((1600, 1700, 0), false); }
			}
			if (t % 35 == 0 && t <= 700) Console.PrintfEx(PRINT_NONOTIFY, "VRKB9 dm test t %d stage %d key held %d key on floor %d", t, stage, p.CountInv("VrkFireExitKey"), FindClass("VrkFireExitKey") != null);
			break;
		case 83:                                                                       // the test's clicks also move the mouse: keep him facing the drinks
			p.angle = 90; p.pitch = 0;
			break;
		case 82:
			if (t == 50) { Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG meet: narration playing %s, queued %d", narCur, narQueue.Size()); Put(512, 190, 90); TalkTo(audrey); }
			break;
		case 45:
			if (t == 5) p.player.cheats |= CF_GODMODE;
			if (t % 175 == 0) PT4BrawlLog("t " .. t / 35);
			if (t == 140)
			{
				// everyone up goes backstage through the stage door and stands there, dormant: out of the room
				let it = ThinkerIterator.Create("VrkCrowd"); VrkCrowd c; int k = 0;
				while ((c = VrkCrowd(it.Next())) != null)
				{
					if (c.fight != FIGHT_BRAWL || c.health <= 0) continue;
					c.SetOrigin((40 + (k % 3) * 30, 2180 + (k / 3) * 30, -40), false); c.bDormant = true; c.target = null; c.SetStateLabel("Spawn"); k++;
				}
				PT4BrawlLog("hidden " .. k .. " backstage");
			}
			if (t == 700)
			{
				// one taken away without a knock-out: the count must correct itself
				let it = ThinkerIterator.Create("VrkCrowd"); VrkCrowd c;
				while ((c = VrkCrowd(it.Next())) != null) if (c.fight == FIGHT_BRAWL && c.health > 0) { c.ClearCounters(); c.Destroy(); break; }
				PT4BrawlLog("one removed uncounted");
			}
			break;
		case 60:
			FullRunTick(p, v, t);
			break;
		case 80:   // punch the seats beside him until they break
			if (t > 20 && t % 16 == 0 && t < 400) { p.angle = 0; FirePlayerWeapon("VrkFist", "Heavy"); }
			if (t == 420) { let it = ThinkerIterator.Create("VrkSeats"); VrkSeats st; int b = 0; while ((st = VrkSeats(it.Next())) != null) if (st.broken) b++; Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG seats broken %d", b); }
			break;
		case 50:   // every cheat one-shot in turn (the toggles are CVars: set them in the address)
		{
			static const int at[] = { 10, 40, 70, 110, 140, 170, 200, 280, 300, 330, 360, 390, 420, 450, 480, 510 };
			static const String what[] = { "heal", "ammo", "spark", "doors", "skip1", "skip2", "skip3", "koall", "skip4", "skip5", "skip6", "skip7", "skip8", "nar", "nar", "replay" };
			for (int i = 0; i < 16; i++)
			{
				if (t == at[i]) Cheat(what[i]);
				if (t == at[i] + 25)
					Console.PrintfEx(PRINT_NONOTIFY, "VRKCHEAT after %s: stage %d health %d cups %d tubs %d sign %d spark %d key %d room %s crowd up %d god %d noclip %d notarget %d scene %s",
						what[i], stage, p.health, p.CountInv("VrkCupAmmo"), p.CountInv("VrkTubAmmo"), p.CountInv("VrkSignAmmo"), v ? v.spark : -1,
						p.CountInv("VrkFireExitKey"), RoomName(p.pos.xy), AliveInFight(FIGHT_BRAWL), !!(p.player.cheats & CF_GODMODE),
						!!(p.player.cheats & CF_NOCLIP), !!(p.player.cheats & CF_NOTARGET), scId);
			}
			break;
		}
		case 20:   // leave her behind: she should catch up
			if (t == 20) Put(512, 1100, 90);
			if (t == 120 && audrey) Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG audrey distance %.0f", audrey.Distance2D(p));
			if (t == 140) Put(300, 1350, 180);
			if (t == 300 && audrey) Console.PrintfEx(PRINT_NONOTIFY, "VRKDBG audrey distance %.0f", audrey.Distance2D(p));
			break;
		}
	}
}

// Static: survives the title screen; sets up the menu cursor animation and other UI-side bits.
class VrkStaticHandler : StaticEventHandler
{
	// Vran says the name of the game over the title screen, once per session (vrk/nar/V1_TITLE).
	ui bool titleSaid;
	ui int titleTics;
	ui int sayTics;
	ui String doneSeen;
	ui bool doneInit;
	ui int analyticsTics, analyticsLastWorldTic;
	ui String analyticsLastMap;

	override void UiTick()
	{
		if (++analyticsTics >= 35)
		{
			analyticsTics = 0;
			bool inLevel = gamestate == GS_LEVEL && players[consoleplayer].mo != null;
			bool advancing = inLevel && (analyticsLastMap != level.MapName || analyticsLastWorldTic != level.maptime);
			let conduct = VrkConduct.Get();
			bool assisted = VrkConduct.CV("vrk_awards_blocked") > 0 || (conduct != null && conduct.blocked);
			Console.PrintfEx(PRINT_NONOTIFY, "VRKANALYTICS map=%s playing=%d assisted=%d",
				inLevel ? level.MapName : "NONE", advancing && menuactive == Menu.Off, assisted);
			analyticsLastMap = level.MapName;
			analyticsLastWorldTic = level.maptime;
		}
		// The Chapters page's progress (vrk_done, vrk_reached) must survive closing the browser: print it whenever it
		// changes, and the web page stores it and passes it back at the next start.
		let dc = CVar.FindCVar("vrk_done");
		let rc = CVar.FindCVar("vrk_reached");
		if (dc != null && rc != null)
		{
			String now = dc.GetString() .. "|" .. rc.GetString();
			if (!doneInit) { doneInit = true; doneSeen = now; }
			else if (now != doneSeen)
			{
				doneSeen = now;
				// the web page keeps these for the next session (web/engine/script.js reads this line; writeini crashed the
				// web build, so it is not used)
				Console.PrintfEx(PRINT_NONOTIFY, "VRKPERSIST vrk_done=%s", dc.GetString());
				Console.PrintfEx(PRINT_NONOTIFY, "VRKPERSIST vrk_reached=%s", rc.GetString());
			}
		}
		if (gamestate != GS_TITLELEVEL && gamestate != GS_DEMOSCREEN) return;
		if (sayTics > 0) sayTics--;
		if (titleSaid || ++titleTics < 25) return;
		titleSaid = true;
		sayTics = 60;
		S_StartSound("vrk/nar/V1_TITLE", 77, CHANF_UI, 1.0, ATTN_NONE);
		let cv = CVar.FindCVar("vrk_nardebug");
		if (cv != null && cv.GetBool())
			Console.PrintfEx(PRINT_NONOTIFY, "VRKNAR play V1_TITLE (title screen) lump %d", Wads.CheckNumForFullName("sounds/nar/V1_TITLE.ogg"));
	}

	override void RenderOverlay(RenderEvent e)
	{
		if (sayTics <= 0 || (gamestate != GS_TITLELEVEL && gamestate != GS_DEMOSCREEN)) return;
		int sw = Screen.GetWidth(), sh = Screen.GetHeight();
		double ts = max(1.0, sh / 240.0);
		String t = "VRANQUEST.";
		double w = NewSmallFont.StringWidth(t) * ts, y = sh * 0.86;
		Screen.Dim(0, 0.5, int((sw - w) / 2 - 18 * ts), int(y - 6 * ts), int(w + 36 * ts), int(NewSmallFont.GetHeight() * ts + 12 * ts));
		Screen.DrawText(NewSmallFont, Font.CR_GOLD, (sw - w) / 2, y, t, DTA_ScaleX, ts, DTA_ScaleY, ts);
	}
}
