// Opt-in test fixtures only. No automation runs in a normal game.
class VrkTKTest : EventHandler
{
    int tic, mode;
    Actor first, second;
    bool turned, raised;
    override void WorldLoaded(WorldEvent e)
    {
        tic = 0; first = null; second = null; turned = false; raised = false;
        let c = CVar.FindCVar("tk_test"); mode = c != null ? c.GetInt() : 0;
    }
    override void WorldTick()
    {
        if (mode <= 0 || level.MapName != "MAP08") return;
        let p = players[0].mo;
        if (p == null || p.player == null) return;
        tic++;
        let h = VrkHandler.Get();
        if ((mode <= 2 || mode == 5 || mode == 6) && h != null && h.scActive) h.EndScene();
        if (mode >= 1 && mode <= 3) p.player.cheats |= CF_GODMODE;
        if (tic == 70)
        {
            p.SetOrigin((512, 480, 0), false); p.angle = 90; p.pitch = 0; p.vel = (0, 0, 0);
            if (mode == 5)
            {
                let ph = VrkP6Handler.Find();
                if (ph != null) { ph.stage = -999; ph.pending = 'none'; if (ph.speaker != null) ph.speaker.Hide(true); }
                let it = ThinkerIterator.Create("VrkP6Foe");
                Actor a;
                for (int n = 0; n < 1024 && (a = Actor(it.Next())) != null; n++) a.Destroy();
                p.player.cheats &= ~CF_GODMODE;
                p.A_SetHealth(100);
                if (h != null) { h.NarStop(); h.VoiceStop(); }
                Console.PrintfEx(PRINT_NONOTIFY, "VRKTKFIX ready mode 5 empty room");
            }
            if (mode <= 2)
            {
                p.SetOrigin((576, 480, 0), false);
                first = Actor.Spawn("VrkDummy", (576, 680, 0));
                second = Actor.Spawn("VrkDummy", (576, 940, 0));
                VrkSpells.Grant(p, mode == 1 ? "word" : "beam", true);
                p.A_SetHealth(mode == 2 ? 10 : 100);
                p.GiveInventory("VrkFocus", 100);
                Console.PrintfEx(PRINT_NONOTIFY, "VRKTKFIX ready mode %d", mode);
            }
        }
        // DevTools' first pointer-lock click can contain an absolute mouse warp.
        // Hold the fixture's starting aim until acquisition; the grip then drives its drag test.
        if ((mode == 1 || mode == 2) && tic > 70 && VrkTKGrip.ForCaster(p) == null)
        {
            p.angle = 90; p.pitch = 0;
        }
        if (mode == 1)
        {
            let g = VrkTKGrip.ForCaster(p);
            if (g != null && g.phase == 0)
            {
                if (!turned && g.age >= 35) { p.angle = 110; p.pitch = -25; turned = true; }
                if (!raised && g.age >= 70) { p.angle = 90; p.pitch = 0; raised = true; }
            }
        }
        if (mode == 3 && tic == 105)
        {
            let ph = VrkP6Handler.Find();
            Actor boss = ph != null ? ph.boss : null;
            if (ph != null && ph.wiz != null && ph.wiz.mode > 0) boss = ph.wiz;
            if (boss != null) { first = boss; boss.SetOrigin((304, 800, -128), false); boss.vel = (0, 0, 0); }
            second = Actor.Spawn("VrkFoeThug", (720, 800, -128));
            Console.PrintfEx(PRINT_NONOTIFY, "VRKTKFIX pit boss %s", boss ? boss.GetClassName() : 'none');
        }
        if (mode == 6 && tic == 70)
        {
            first = Actor.Spawn("VrkFoeThug", (400, 800, 0));
            if (first != null) first.tics = -1;
            p.SetOrigin((448, 640, 0), false); p.angle = 110; p.pitch = 15;
            Console.PrintfEx(PRINT_NONOTIFY, "VRKTKFIX knockoff ready at 400 800 z0");
        }
        if (mode == 6 && tic == 105 && first != null)
        {
            first.Thrust(12, 180); first.vel.z = 3;
            Console.PrintfEx(PRINT_NONOTIFY, "VRKTKFIX knockoff physical thrust 12 west");
        }
        if (mode == 4 && tic == 105) { p.SetOrigin((304, 800, -128), false); p.vel = (0, 0, 0); }
        if (tic > 70 && tic % 35 == 0)
        {
            let g = VrkTKGrip.ForCaster(p);
            Console.PrintfEx(PRINT_NONOTIFY, "VRKTKFIX mode %d t %d hp %d first %d second %d grip %d xyz %.0f %.0f %.0f",
                mode, tic, p.health, first ? first.health : -1, second ? second.health : -1, g != null ? g.phase : -1,
                first ? first.pos.x : 0, first ? first.pos.y : 0, first ? first.pos.z : 0);
        }
    }
}
