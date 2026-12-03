// VrkWebArcade (named so because VrkArcade is already the cinema's arcade cabinet in vrk_items.zs): a web mini-game laid over the engine picture (dev10, the arcade bridge).
//
// USAGE
//   let a = VrkWebArcade.Start("aim", "passport");   // or ("bear", "") ; returns the running VrkWebArcade
//   ... then each tic (from a scene step, a thinker, a handler):
//   String r = a.Result();                          // "" while it runs; then "good", "fair" or "miss"
//   VrkWebArcade.Current() gives the one running (null when none); VrkWebArcade.Last() the result of the last one.
//
// HOW IT WORKS
//   Out:  Start prints the marker line   VRKARCADE <game> <which>   (PRINT_NONOTIFY: console and the page's log only).
//         The page (web/engine/arcade/bridge.js) sees it in Module.print, lays the mini-game over the canvas in an
//         iframe and takes the keyboard and mouse. While it runs the world is frozen here and the player cannot move.
//   Back: the page presses one of three keys that keyconf.arc binds to aliases setting the CVar vrk_arcade_result
//         (1 miss, 2 fair, 3 good). Tick reads it. If nothing comes back within TIMEOUT the result is "fair" and the
//         marker   VRKARCADE close   is printed so the page takes any overlay away: a broken bridge never blocks the story.
//   Games: "aim" (Aim the beam; which = passport, jeff, editor, pm) and "bear" (The bear on top).

class VrkWebArcade : Thinker
{
	const TIMEOUT = 35 * 100;     // 100 seconds: the beam allows 45 s, the bear about 40, plus loading and the closing line

	String game, which;
	int tics;
	int res;                      // -1 running, 0 miss, 1 fair, 2 good
	bool timedOut;
	bool wasFrozen;
	int savedCheats;

	static VrkWebArcade Current()
	{
		let it = ThinkerIterator.Create("VrkWebArcade", STAT_USER);
		VrkWebArcade a;
		while ((a = VrkWebArcade(it.Next())) != null) if (a.res < 0) return a;
		return null;
	}

	static VrkWebArcade Start(String game, String which = "")
	{
		let old = Current();
		if (old != null) old.Finish(1, true);           // only one at a time
		let a = new("VrkWebArcade");
		a.ChangeStatNum(STAT_USER);
		a.game = game;
		a.which = which;
		a.res = -1;
		let cv = CVar.FindCVar("vrk_arcade_result");
		if (cv != null) cv.SetInt(0);
		// hold the world and the player still while the page has the input
		a.wasFrozen = Level.IsFrozen();
		Level.SetFrozen(true);
		let p = players[consoleplayer].mo;
		if (p != null)
		{
			a.savedCheats = p.player.cheats & CF_TOTALLYFROZEN;
			p.player.cheats |= CF_TOTALLYFROZEN;
			p.vel = (0, 0, 0);
		}
		// the marker: game, hole ("-" when none) and the game's difficulty 1 (Just Here for the Film) to 5 (Immortal or
		// Bust), which the page gets as skill=N
		Console.PrintfEx(PRINT_NONOTIFY, "VRKARCADE %s %s %d", game, which == "" ? "-" : which, clamp(G_SkillPropertyInt(SKILLP_ACSReturn), 0, 4) + 1);
		return a;
	}

	String Result()
	{
		static const String names[] = { "miss", "fair", "good" };
		return res < 0 ? "" : names[res];
	}

	bool Running() { return res < 0; }

	void Finish(int r, bool quiet = false)
	{
		if (res >= 0) return;
		res = r;
		if (!wasFrozen) Level.SetFrozen(false);
		let p = players[consoleplayer].mo;
		if (p != null && !savedCheats) p.player.cheats &= ~CF_TOTALLYFROZEN;
		let cv = CVar.FindCVar("vrk_arcade_result");
		if (cv != null) cv.SetInt(0);
		if (!quiet)
			Console.PrintfEx(PRINT_NONOTIFY, "VRKARCADE result %s %s %s (%s after %d tics)", game, which, Result(),
				timedOut ? "timeout" : "key", tics);
		if (timedOut) Console.PrintfEx(PRINT_NONOTIFY, "VRKARCADE close");
		let w = VrkWebArcadeLast.Get();
		if (w != null) { w.game = game; w.which = which; w.res = res; w.timedOut = timedOut; }
	}

	override void Tick()
	{
		if (res >= 0) { if (++tics > 35 * 5) Destroy(); return; }
		tics++;
		let cv = CVar.FindCVar("vrk_arcade_result");
		int v = cv != null ? cv.GetInt() : 0;
		// A responsive long-form game keeps its retry and pause screen alive.
		if (v == 4 && (game == "ski" || game == "chase"))
		{
			cv.SetInt(0);
			tics = 0;
			return;
		}
		if (v >= 1 && v <= 3) { Finish(v - 1); return; }
		if (tics > ((game == "form" || game == "ski" || game == "chase") ? 35 * 300 : TIMEOUT))
			 { timedOut = true; Finish(1); }
	}

	static String Last() { let w = VrkWebArcadeLast.Get(); return w != null && w.res >= 0 ? w.Result() : ""; }
}

// the last result, kept for the level
class VrkWebArcadeLast : Thinker
{
	String game, which;
	int res;
	bool timedOut;

	static VrkWebArcadeLast Get()
	{
		let it = ThinkerIterator.Create("VrkWebArcadeLast", STAT_STATIC + 0);
		let w = VrkWebArcadeLast(it.Next());
		if (w == null) { w = new("VrkWebArcadeLast"); w.ChangeStatNum(STAT_STATIC); w.res = -1; }
		return w;
	}
	String Result() { static const String names[] = { "miss", "fair", "good" }; return res < 0 ? "" : names[clamp(res, 0, 2)]; }
}

// Test harness only (dev10): +set vrk_arc_test N starts a mini-game 2 seconds into the map and shows the result on screen.
//   1 aim passport, 2 aim jeff, 3 aim editor, 4 aim pm, 5 bear, 6 paws (the bear pin). Does nothing while vrk_arc_test is 0.
class VrkWebArcadeTest : EventHandler
{
	VrkWebArcade run;
	bool started;
	String shown;
	int shownAt;
	override void WorldLoaded(WorldEvent e)
	{
		if (!e.IsSaveGame) return;
		let current = VrkWebArcade.Current();
		if (current == null || !current.Running()) return;
		current.tics = 0;
		Console.PrintfEx(PRINT_NONOTIFY,"VRKARCADE %s %s %d",current.game,
			current.which == "" ? "-" : current.which,clamp(G_SkillPropertyInt(SKILLP_ACSReturn),0,4)+1);
	}

	override void WorldTick()
	{
		let cv = CVar.FindCVar("vrk_arc_test");
		int n = cv != null ? cv.GetInt() : 0;
		if (n <= 0) return;
		if (!started && level.time > 70)
		{
			started = true;
			static const String games[] = { "aim", "aim", "aim", "aim", "bear", "paws" };
			static const String holes[] = { "passport", "jeff", "editor", "pm", "", "" };
			int i = clamp(n - 1, 0, 5);
			run = VrkWebArcade.Start(games[i], holes[i]);
		}
		if (run != null && !run.Running() && shown == "")
		{
			shown = String.Format("ARCADE RESULT: %s (%s)", run.Result(), run.timedOut ? "timeout" : "key from page");
			shownAt = level.time;
			Console.Printf("%s", shown);
		}
	}

	override void RenderOverlay(RenderEvent e)
	{
		if (shown == "") return;
		Screen.DrawText(BigFont, Font.CR_GOLD, 40, 60, shown, DTA_VirtualWidth, 640, DTA_VirtualHeight, 400, DTA_KeepRatio, true);
	}
}
