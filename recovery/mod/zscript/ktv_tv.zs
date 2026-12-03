// Kevin TV (dev18; scripts and Chris's answers in KEVIN_TV.md at the project root).
// TVs across the game flick through fifteen channels, each a short parody of one of Kevin Spacey's screen roles,
// voiced by Hank Kevin (Hank's own voice doing his impression; Hank agreed, Chris, 2 Dec 2026).
//   - the living-room TV at home (MAP02, VrkTelevision): E gives a choice, the channels or the news. When the story
//     needs the news (Jake rings, the Prime Minister not yet seen) E plays the news as before (VrkHomeChapter.TalkTo).
//   - the TV in the bar window in Toronto (MAP06, the P5 spot SP_BAR): once Vran has said his baseball line, E there
//     flicks through the channels.
//   - more TV sets (VrkKtvSet), put in by VrkKtvHandler itself on the maps in VrkKtvHandler.Placements: no map file
//     and no level script changes.
// Each channel: a full-screen still (KTV*), Kevin's lines as captions with his voice, then an ordinary choice with no
// clock: Next channel / Turn it off. Each selection randomly chooses a different programme using saved
// history attached to that physical TV).
// Hooks in shared files (dev18/MERGE.md): one line in VrkHandler.StartScene, two in VrkHomeChapter (TalkTo, Prompt).

class VrkKtv play
{
	// dev34 (3 Dec): two late-night channels after Kevin's fifteen, each a few stills with a caption under each:
	// CH 16 Anthony Hopkins at home (KTVHOP1-3), CH 17 the Connoisseur, an original food host of our own (KTVCON1-4)
	const NCH = 17;
	clearscope static String Ch(int i)
	{
		static const String a[] = { "HOC", "KPAX", "SUPER", "SUSP", "BEAUTY", "SE7EN", "GLEN", "BABY", "BOSS",
			"LACONF", "BUGS", "MOON", "MARGIN", "SEA", "NIXON", "HOPKINS", "CONN" };
		return a[i];
	}
	clearscope static int NLines(int i) { static const int a[] = { 3, 3, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 3, 4 }; return a[i]; }
	clearscope static String Pic(int i)
	{
		static const String a[] = { "KTVHOC", "KTVKPAX", "KTVSUPER", "KTVSUSP", "KTVBEAUT", "KTVSE7EN", "KTVGLEN", "KTVBABY", "KTVBOSS",
			"KTVLACON", "KTVBUGS", "KTVMOON", "KTVMARG", "KTVSEA", "KTVNIXON", "KTVHOP1", "KTVCON1" };
		return a[i];
	}
	// dev34: a channel of several stills shows still n with its line n (1-based); "" for the one-still channels
	clearscope static String LinePic(int c, int n)
	{
		if (c == 15 && n >= 1 && n <= 3) return "KTVHOP" .. n;
		if (c == 16 && n >= 1 && n <= 4) return "KTVCON" .. n;
		return "";
	}

	clearscope static int ChannelOf(String still)
	{
		for (int i = 0; i < NCH; i++)
		{
			if (Pic(i) == still) return i;
			for (int n = 2; n <= NLines(i); n++) { String lp = LinePic(i, n); if (lp.Length() == 0) break; if (lp == still) return i; }
		}
		return -1;
	}

	// one channel's steps: its still, (the knock,) its lines, each with its own still where the channel has several
	static void ChannelSteps(int c, out Array<String> s)
	{
		s.Push("still " .. Pic(c));
		if (c == 0) s.Push("KTV_KNOCK");                // the President knocks twice on the desk
		for (int j = 1; j <= NLines(c); j++)
		{
			String lp = LinePic(c, j);
			if (j > 1 && lp.Length() > 0) s.Push("still " .. lp);
			s.Push(String.Format("KTV_%s_%d", Ch(c), j));
		}
	}

    static void Use(Actor tv)
    {
        let handler=VrkKtvHandler(EventHandler.Find("VrkKtvHandler"));
        if (handler!=null) handler.currentTv=tv;
    }
    static void Roll(VrkHandler h)
    {
        let handler=VrkKtvHandler(EventHandler.Find("VrkKtvHandler"));
        Actor tv=handler!=null ? handler.currentTv : null;
        if (tv==null && handler!=null && h.Hero()!=null) tv=handler.FindAim(h.Hero());
        int channel=random(0,NCH-1), previous=-1;
        if (tv!=null)
        {
            let memory=VrkKtvMemory(tv.FindInventory("VrkKtvMemory"));
            if (memory==null) { tv.GiveInventory("VrkKtvMemory",1); memory=VrkKtvMemory(tv.FindInventory("VrkKtvMemory")); }
            if (memory!=null)
            {
                if (memory.hasChannel && memory.lastChannel>=0 && memory.lastChannel<NCH)
                {
                    previous=memory.lastChannel; channel=random(0,NCH-2);
                    if (channel>=previous) channel++;
                }
                memory.lastChannel=channel; memory.hasChannel=true;
            }
        }
        h.sc.Clear(); h.scPos=0;
        ChannelSteps(channel,h.sc);
        if (h.ext!=null)
        {
            h.sc.Push("choose ktvnext KTV_OPT_NEXT KTV_OPT_OFF");
            h.sc.Push("if ktvnext 1 back -9999");
            h.sc.Push("ktvrandom");
        }
        Console.PrintfEx(PRINT_NONOTIFY,"KTVRANDOM tv=%s xyz=%.0f,%.0f previous=%d channel=%d",tv!=null ? tv.GetClassName() : 'None',tv!=null ? tv.pos.x : 0,tv!=null ? tv.pos.y : 0,previous,channel);
    }
    // A single programme is built only when Channels or Next is selected.
    static void Get(Name id,out Array<String> s)
    {
        if (id!='ktv' && id!='ktv_home') return;
        let h=VrkHandler.Get(); if (h==null) return;
        s.Clear();
        if (id=='ktv_home' && h.ext!=null)
        {
            s.Push("choose ktvwhat KTV_OPT_CHANNELS KTV_OPT_NEWS");
            Array<String> news; h.ext.Script('h_news',news);
            for (int i=0;i<news.Size();i++) s.Push("if ktvwhat 1 "..news[i]);
            s.Push("if ktvwhat 1 back -9999");
        }
        s.Push("ktvrandom");
    }

}

// Inventory belongs to the physical television and serialises with its savegame.
class VrkKtvMemory : Inventory
{
    int lastChannel;
    bool hasChannel;
    Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE +INVENTORY.UNCLEARABLE -INVENTORY.INVBAR }
}

// A television set put in by VrkKtvHandler (the same picture as the living-room TV at home).
class VrkKtvSet : Actor
{
	Default
	{
		Radius 16;
		Height 40;
		Scale 0.9;
		+SOLID
		+SHOOTABLE
		+NODAMAGE
		+NOBLOOD
		+DONTTHRUST
	}
	States
    {
    Spawn:
        TELE A -1 Bright;
        Stop;
    WallMount:
        KTWM A -1 Bright;
        Stop;
    }
}

class VrkKtvHandler : EventHandler
{
	Actor barSpot;
    Actor currentTv;
	Array<Actor> sets;
	Actor aim;               // the TV that E would switch on now (the prompt shows while set)
	int prevBtn;
	bool waitRelease;
	int testT;
	int exitTestStep;

	// drawn after the other handlers, so the channel caption sits on top of the scene's still
	override void OnRegister() { SetOrder(1000); }

	// Where the extra TVs go: map, x, y, the way the screen faces (degrees). Each stands against a wall, facing into
	// the room. "MAP05Q" is dev14's new Quebec (the Ministry waiting room): only put in when that level is there.
	static void Placements(out Array<String> maps, out Array<int> xs, out Array<int> ys, out Array<int> angs)
	{
		static const String m[] = { "MAP04", "MAP05Q", "MAP06", "MAP07", "MAP09", "MAP09", "MAP10", "MAP12" };
		static const int x[] = { 440, 40, 616, 344, 284, 1504, 1064, 24 };
		static const int y[] = { 900, 1500, 2840, 1072, 900, 900, 900, 560 };
		static const int a[] = { 0, 0, 180, 0, 0, 0, 180, 0 };
		for (int i = 0; i < 8; i++) { maps.Push(m[i]); xs.Push(x[i]); ys.Push(y[i]); angs.Push(a[i]); }
	}

	// The office exit is x304..320,y1040..1104. Mount on its south (left) wall.
	static void MountOfficeTv(Actor tv)
	{
		if (tv == null || !(level.MapName ~== "MAP07")) return;
		tv.bSolid = false; tv.bShootable = false; tv.bNoGravity = true;
		tv.bWallSprite = true; tv.bForceXYBillboard = false;
		tv.A_SetSize(1,1);
		tv.scale = (0.5,0.5);
		tv.angle = 0;
		tv.SetStateLabel("WallMount");
		tv.SetOrigin((322,1008,104),false);
		tv.ClearInterpolation();
		if (KtvTest() > 0) Console.PrintfEx(PRINT_NONOTIFY,"KTVEXIT mounted x=322 y=1008 z=104 solid=%d shootable=%d wall=%d",tv.bSolid,tv.bShootable,tv.bWallSprite);
	}

	override void WorldLoaded(WorldEvent e)
	{
		barSpot = null;
        if (!e.IsSaveGame) currentTv=null;
		aim = null;
		testT = 0; exitTestStep = 0;
		sets.Clear();
		// a saved game (or a map come back to) already has its sets
		let it = ThinkerIterator.Create("VrkKtvSet");
		Actor a;
		for (int guard = 0; guard < 256 && (a = Actor(it.Next())) != null; guard++)
		{ MountOfficeTv(a); sets.Push(a); }
		if (sets.Size() > 0) return;
		String mn = level.MapName.MakeUpper();
		if (mn == "MAP05" && DevFourteenQuebec()) mn = "MAP05Q";
		Array<String> maps; Array<int> xs, ys, angs;
		Placements(maps, xs, ys, angs);
		for (int i = 0; i < maps.Size(); i++)
		{
			if (maps[i] != mn) continue;
			let tv = Actor.Spawn("VrkKtvSet", (xs[i], ys[i], 0));
			if (tv == null) continue;
			tv.SetZ(tv.floorz);
			tv.angle = angs[i];
			MountOfficeTv(tv);
			if (!tv.TestMobjLocation())
			{
				if (KtvTest() > 0) Console.PrintfEx(PRINT_NONOTIFY, "KTVTEST TV %d at %d %d does not fit: left out", i, xs[i], ys[i]);
				tv.Destroy();
				continue;
			}
			sets.Push(tv);
			if (KtvTest() > 0) Console.PrintfEx(PRINT_NONOTIFY, "KTVTEST TV %d put at %d %d facing %d (floor %d)", i, xs[i], ys[i], angs[i], int(tv.pos.z));
		}
	}

	// dev14's Quebec (the Ministry of Conformity) has its own clerks; the old MAP05 has none
	static bool DevFourteenQuebec()
	{
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		// dev23: the clerks only come with the alarm (an arena's crowd), so at the start there were none and the waiting
		// room got no TV: Quebec's own handler (or Jeff at the desk) is the sign now
		if (EventHandler.Find("VrkPQHandler") != null) return true;
		while ((a = Actor(it.Next())) != null) if (a.GetClassName() == 'VrkPQClerk' || a.GetClassName() == 'VrkPQJeff') return true;
		return false;
	}

	// Something of the level's own would answer E here: that wins, and the TV says nothing.
	bool LevelHasE(VrkHandler h)
	{
		if (h.talkTarget != null) return true;
		let p5 = VrkP5Handler(EventHandler.Find("VrkP5Handler"));
		if (p5 != null && p5.useTarget != null) return true;
		let p4 = VrkP4Handler(EventHandler.Find("VrkP4Handler"));
		if (p4 != null && p4.promptKind != 0) return true;
		let oa = VrkOALevel(EventHandler.Find("VrkOALevel"));
		if (oa != null && (oa.modal != 0 || oa.talkAim != null)) return true;
		let oh = VrkOAHandler(EventHandler.Find("VrkOAHandler"));
		if (oh != null && oh.aimKeypad != null) return true;
		let pq = VrkPQHandler.Get(); if (pq != null && pq.useTarget != null) return true;	// b11 (CODE_REVIEW B5)
		return false;
	}

	override void WorldTick()
	{
		let h = VrkHandler.Get();
		if (h == null) return;
		let p = h.Hero();
		if (p == null || p.player == null) return;
		int btn = players[0].original_cmd.buttons;          // as VrkHandler reads them: cmd goes stale while a scene freezes the level
		bool useDown = (btn & BT_USE) != 0;
		// After any scene, E must be let go first, or the press that turned the channels off (or E held to skip them)
		// would start them again at once.
		if (h.scActive) waitRelease = true;
		else if (!useDown) waitRelease = false;
		bool pressed = useDown && !(prevBtn & BT_USE) && !waitRelease;
		prevBtn = btn;
		TestTick(h, p);
		aim = null;
		if (h.SceneOpen() || h.koKind != 0 || p.health <= 0 || automapactive) return;	// b11 (CODE_REVIEW B6)
		aim = FindAim(p);
		if (aim == null) return;
		if (LevelHasE(h)) { aim = null; return; }
		if (pressed)
		{
            VrkKtv.Use(aim);
			aim = null;
			if (KtvTest() > 0) Console.PrintfEx(PRINT_NONOTIFY, "KTVTEST TV used at %d %d (%s)", int(p.pos.x), int(p.pos.y), level.MapName);
			h.StartScene('ktv');
		}
	}

	// the TV he is standing at and looking at: one of the sets, or (Toronto) the bar window once the baseball line is said
	Actor FindAim(PlayerPawn p)
	{
		// The high office set is decoration; E belongs to the exit and companions.
		if (level.MapName ~== "MAP07") return null;
		Actor best = null;
		double bd = 1e9;
		for (int i = 0; i < sets.Size(); i++)
		{
			let tv = sets[i];
			if (tv == null || abs(tv.pos.z - p.pos.z) > 64) continue;
			double d = p.Distance2D(tv) - tv.radius;
			if (d > 130 || abs(Actor.DeltaAngle(p.angle, p.AngleTo(tv))) > 45 || !p.CheckSight(tv)) continue;
			if (d < bd) { bd = d; best = tv; }
		}
		if (best != null || level.MapName != "MAP06") return best;
		let p5 = VrkP5Handler(EventHandler.Find("VrkP5Handler"));
		if (p5 == null || !p5.barDone) return null;
		if (barSpot == null) barSpot = FindBar();
		if (barSpot == null || p.Distance2D(barSpot) > 220 || abs(Actor.DeltaAngle(p.angle, 180)) > 50) return null;   // facing the window (west)
		return barSpot;
	}

	Actor FindBar()
	{
		let it = ThinkerIterator.Create("VrkP5Spot");
		Actor a;
		while ((a = Actor(it.Next())) != null) if (a.args[0] == VrkP5Handler.SP_BAR) return a;
		return null;
	}

	override void RenderOverlay(RenderEvent e)
	{
		let h = VrkHandler.Get();
		if (h == null || automapactive) return;
		int sw = Screen.GetWidth(), sh = Screen.GetHeight();
		if (h.scActive)
		{
			int c = VrkKtv.ChannelOf(h.scStill);
			if (c >= 0) DrawChannel(h, c, sw, sh);
			return;
		}
		if (aim != null) DrawPrompt(h, StringTable.Localize("$KTV_PROMPT_BAR"), sw, sh);
	}

	// the same box as the other prompts (VrkP5Handler.DrawPrompt)
	ui void DrawPrompt(VrkHandler vh, String t, int sw, int sh)
	{
		Font f = vh.SpeechFont(sh);
		int sc = vh.SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		double w = f.StringWidth(t) * sc + fh * 1.2, bh = floor(fh * 1.3);
		double x = floor((sw - w) / 2), y = floor(sh * 0.56);
		vh.FlatBox(x, y, w, bh, true, 0.9);
		vh.SpeechText(f, x + fh * 0.6, y + (bh - fh) / 2, t, Color(255, 0xF2, 0xC8, 0x5A), 1.0, sc);
	}

	// the channel number and title in the top left corner of the picture, as a TV shows them
	ui void DrawChannel(VrkHandler h, int c, int sw, int sh)
	{
		double px = 0, py = 0, pw = sw, ph = sh;            // the still's rectangle, as VrkHandler.DrawScene places it
		if (double(sw) / sh > 1.5) { ph = sh; pw = sh * 1.5; px = (sw - pw) / 2; }
		else { pw = sw; ph = sw / 1.5; py = (sh - ph) / 2; }
		Font f = h.SpeechFont(sh);
		int sc = h.SpeechScale(sh);
		double fh = f.GetHeight() * sc;
		String t = StringTable.Localize("$KTV_CH_" .. VrkKtv.Ch(c));
		double w = f.StringWidth(t) * sc + fh * 1.2, bh = floor(fh * 1.4);
		double x = floor(px + pw * 0.03), y = floor(py + ph * 0.04);
		h.FlatBox(x, y, w, bh, true, 0.75);
		h.SpeechText(f, x + fh * 0.6, y + (bh - fh) / 2, t, Color(255, 0x9C, 0xF0, 0x8C), 1.0, sc);
	}

    override void NetworkProcess(ConsoleEvent e)
    {
        if (e.Name!="ktvrandom_probe" || e.Player!=0 || KtvTest()<=0) return;
        for (int i=0;i<sets.Size() && i<8;i++)
        {
            let tv=sets[i]; if (tv==null) continue;
            let memory=VrkKtvMemory(tv.FindInventory("VrkKtvMemory"));
            Console.PrintfEx(PRINT_NONOTIFY,"KTVRANDOM probe set=%d xyz=%.0f,%.0f has=%d last=%d",i,tv.pos.x,tv.pos.y,memory!=null && memory.hasChannel,memory!=null && memory.hasChannel ? memory.lastChannel : -1);
        }
        if (currentTv!=null)
        {
            let memory=VrkKtvMemory(currentTv.FindInventory("VrkKtvMemory"));
            Console.PrintfEx(PRINT_NONOTIFY,"KTVRANDOM probe current=%s xyz=%.0f,%.0f has=%d last=%d",currentTv.GetClassName(),currentTv.pos.x,currentTv.pos.y,memory!=null && memory.hasChannel,memory!=null && memory.hasChannel ? memory.lastChannel : -1);
        }
    }

	// ---- test harness (dev18): +set ktv_test N
	//   1  any map: the channels start by themselves (from code) after 2 s
	//   2  MAP02: a week on (HS_SUGGEST), Vran in front of the living-room TV; it is used from code after 20 s (ktv_home)
	//   3  MAP02: Jake rings, the Prime Minister not yet seen (HS_JAKE): the TV must play the news directly, as before
	//   4  MAP06: the baseball line marked as said, Vran put facing the bar window; the test driver presses E for real
	//   5  any map with sets: Vran put in front of set number ktv_tv (default 0), facing it, again every 5 s while no
	//      scene is up; the test driver presses E for real
	clearscope static int KtvTest() { let c = CVar.FindCVar("ktv_test"); return c != null ? c.GetInt() : 0; }

	void TestTick(VrkHandler h, PlayerPawn p)
	{
		int n = KtvTest();
		if (n <= 0) return;
        let blocked=CVar.FindCVar("vrk_awards_blocked"); if (blocked!=null) blocked.SetInt(1);
		testT++;
		if (testT % 175 == 0)
		{
			let memory=currentTv!=null ? VrkKtvMemory(currentTv.FindInventory("VrkKtvMemory")) : null;
            int x=memory!=null && memory.hasChannel ? memory.lastChannel : -1;
			Console.PrintfEx(PRINT_NONOTIFY, "KTVTEST t=%d scene=%s active=%d still=%s lastchannel=%d aim=%d at %d %d", testT,
				h.scId, h.scActive, h.scStill, x, aim != null, int(p.pos.x), int(p.pos.y));
		}
		if (n == 6 && level.MapName ~== "MAP07")
		{
			if (testT == 70)
			{
				let ph = VrkP6Handler.Find();
				if (ph != null) ph.SceneEnded('p6_deskdone0');
				h.Put(376,1072,180);
				Console.PrintfEx(PRINT_NONOTIFY,"KTVEXIT start: ordinary desk completion opens west and lawn doors");
			}
			// Test only: dismiss an unrelated first-use spell card before walking.
			if (testT >= 140 && h.SceneOpen() && h.scId != 'ktv') h.EndScene();
			if (testT >= 140 && exitTestStep < 3 && !h.SceneOpen())
			{
				Vector2 goal = exitTestStep == 0 ? (240,1072) : (exitTestStep == 1 ? (240,1024) : (96,1024));
				Vector2 delta = goal - p.pos.xy;
				if (delta.Length() < 5)
				{
					exitTestStep++;
					Console.PrintfEx(PRINT_NONOTIFY,"KTVEXIT walked step%d at %.1f %.1f without E",exitTestStep,p.pos.x,p.pos.y);
					if (exitTestStep == 3) Console.PrintfEx(PRINT_NONOTIFY,"KTVEXIT PASS office to lawn with collision, no channel scene");
				}
				else p.TryMove(p.pos.xy + delta.Unit()*min(4.0,delta.Length()),false);
			}
			if (testT == 700 && exitTestStep < 3) Console.PrintfEx(PRINT_NONOTIFY,"KTVEXIT FAIL blocked at %.1f %.1f step%d",p.pos.x,p.pos.y,exitTestStep);
			return;
		}
		if (n == 1 && testT == 70) { Console.PrintfEx(PRINT_NONOTIFY, "KTVTEST start ktv"); h.StartScene('ktv'); }
		if ((n == 2 || n == 3) && level.MapName == "MAP02" && h.ext != null)
		{
			let ch = VrkHomeChapter(h.ext.chapter);
			if (ch == null) return;
			if (testT == 70) ch.SkipTo(n == 2 ? VrkHomeChapter.HS_SUGGEST : VrkHomeChapter.HS_JAKE);
			// after the test driver's first click (which jumps the pointer, and the pointer moves a choice's selection)
			if (testT == 105 && ch.tv != null) h.Put(ch.tv.pos.x - 80, ch.tv.pos.y - 40, VectorAngle(80, 40));
			if (testT == 700 && ch.tv != null && !h.scActive)
			{
				h.Put(ch.tv.pos.x - 80, ch.tv.pos.y - 40, VectorAngle(80, 40));
				Console.PrintfEx(PRINT_NONOTIFY, "KTVTEST living-room TV used at stage %d (prompt: %s)", ch.stage, ch.Prompt(ch.tv));
				ch.TalkTo(ch.tv);
				Console.PrintfEx(PRINT_NONOTIFY, "KTVTEST scene now %s", h.scId);
			}
		}
		// (again every 5 s while no scene is up: the test driver's first click jumps the pointer and turns the view)
		bool again = testT == 105 || (testT > 105 && testT % 175 == 0 && !h.scActive);
		if (n == 4 && level.MapName == "MAP06" && again)
		{
			let p5 = VrkP5Handler(EventHandler.Find("VrkP5Handler"));
			let bar = FindBar();
			if (p5 != null && bar != null)
			{
				p5.barDone = true;
				h.Put(bar.pos.x + 120, bar.pos.y, 180);
				Console.PrintfEx(PRINT_NONOTIFY, "KTVTEST put facing the bar window at %d %d", int(bar.pos.x + 120), int(bar.pos.y));
			}
			else Console.PrintfEx(PRINT_NONOTIFY, "KTVTEST no Part 5 handler (%d) or no bar spot (%d)", p5 != null, bar != null);
		}
		if (n == 5 && again)
		{
			let c = CVar.FindCVar("ktv_tv");
			int k = c != null ? c.GetInt() : 0;
			if (k < 0 || k >= sets.Size() || sets[k] == null) { Console.PrintfEx(PRINT_NONOTIFY, "KTVTEST no TV %d on %s (%d here)", k, level.MapName, sets.Size()); return; }
			let tv = sets[k];
			double fx = tv.pos.x + 80 * cos(tv.angle), fy = tv.pos.y + 80 * sin(tv.angle);
			h.Put(fx, fy, tv.angle + 180);
			Console.PrintfEx(PRINT_NONOTIFY, "KTVTEST put in front of TV %d at %d %d, facing it", k, int(fx), int(fy));
		}
	}
}
