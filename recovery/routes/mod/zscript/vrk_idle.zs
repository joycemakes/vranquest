// Cosmetic first-person idles. Movement, looking, damage and combat cancel immediately.
class VrkIdleHands : EventHandler
{
    int quietTics, pose, poseTics, nextPose, lastHealth, testDone;
    double lastAngle, lastPitch, savedView, savedWeaponY;
    Vran actor;
    Weapon heldWeapon;

    bool Quiet(Vran p)
    {
        if (p == null || p.player == null || p.health <= 0 || p.knockedOut || p.viewMode != 0) return false;
        if (p.player.camera != p || !p.player.onground || abs(p.vel.z) > 0.1 || p.vel.xy.Length() > 0.2) return false;
        if (p.player.cmd.buttons != 0 || p.player.cmd.forwardmove != 0 || p.player.cmd.sidemove != 0 || p.player.cmd.yaw != 0 || p.player.cmd.pitch != 0) return false;
        if (p.angle != lastAngle || p.pitch != lastPitch || p.health < lastHealth) return false;
        if (p.player.cheats & (CF_FROZEN | CF_TOTALLYFROZEN)) return false;
        let vh = VrkHandler.Get();
        if (vh != null && (vh.SceneOpen() || vh.scActive || vh.koKind != 0 || vh.finishTimer > 0)) return false;
        let hh = VrkHudHandler.Get();
        let st = VrkHudHandler.St(p);
        if (st != null && st.tut >= 1 && st.tut <= 3) return false;
        let pq = VrkPQHandler.Get();
        if (pq != null && pq.Busy()) return false;
        if (p.player.PendingWeapon != null && p.player.PendingWeapon != WP_NOCHANGE) return false;
        if (pose > 0 && p.player.ReadyWeapon != heldWeapon) return false;
        // Never start or continue a little performance while a nearby foe can see us.
        let it = BlockThingsIterator.Create(p, 640);
        for (int n = 0; n < 256 && it.Next(); n++)
        {
            let a = it.thing;
            if (a != p && VrkSpells.IsFoe(a) && a.health > 0 && p.Distance2D(a) < 640 && p.CheckSight(a)) return false;
        }
        return true;
    }

    void EndPose()
    {
        if (pose > 0 && actor != null && actor.player != null)
        {
            if (pose == 3 && !actor.knockedOut)
            {
                actor.player.viewheight = savedView;
                actor.player.deltaviewheight = 0;
            }
            let ps = actor.player.FindPSprite(PSP_WEAPON);
            if (ps != null && actor.player.ReadyWeapon == heldWeapon) { ps.y = savedWeaponY; ps.oldy = savedWeaponY; }
            Console.PrintfEx(PRINT_NONOTIFY, "VRKIDLE end %d view=%.1f", pose, actor.player.viewheight);
        }
        pose = 0; poseTics = 0; quietTics = 0; heldWeapon = null;
    }

    override void WorldTick()
    {
        let p = Vran(players[0].mo);
        if (p != actor) { EndPose(); actor = p; lastHealth = p != null ? p.health : 0; }
        if (p == null || p.player == null) return;
        bool ready = Quiet(p);
        lastAngle = p.angle; lastPitch = p.pitch; lastHealth = p.health;
        if (!ready) { EndPose(); return; }
        if (pose == 0)
        {
            quietTics++;
            let cv = CVar.FindCVar("vrk_idle_test");
            int test = cv != null ? cv.GetInt() : 0;
            if (test == 0) testDone = 0;
            bool force = test >= 1 && test <= 3 && testDone != test;
            if (!force && quietTics < 35 * (nextPose == 2 ? 24 : 12)) return;
            pose = force ? test : nextPose + 1;
            if (force) testDone = test;
            nextPose = pose % 3;
            heldWeapon = p.player.ReadyWeapon;
            savedView = p.player.viewheight;
            let ps = p.player.FindPSprite(PSP_WEAPON);
            savedWeaponY = ps != null ? ps.y : 32;
            Console.PrintfEx(PRINT_NONOTIFY, "VRKIDLE start %d", pose);
        }
        poseTics++;
        int duration = pose == 3 ? 210 : (pose == 1 ? 105 : 70);
        if (poseTics >= duration) { EndPose(); return; }
        let ps = p.player.FindPSprite(PSP_WEAPON);
        if (ps != null) { ps.y = 240; ps.oldy = 240; }
        if (pose == 3)
        {
            double h;
            if (poseTics < 35) h = savedView + (18 - savedView) * poseTics / 35.0;
            else if (poseTics < 175) h = 18 - 7 * (1 - cos((poseTics - 35) * 360.0 / 70)) / 2;
            else h = 18 + (savedView - 18) * (poseTics - 175) / 35.0;
            p.player.viewheight = h;
            p.player.deltaviewheight = 0;
        }
    }

    override bool InputProcess(InputEvent e)
    {
        if (pose > 0 && (e.Type == InputEvent.Type_KeyDown || e.Type == InputEvent.Type_Mouse)) SendNetworkEvent("vrk_idle_cancel");
        return false;
    }
    override void NetworkProcess(ConsoleEvent e)
    {
        if (e.Name == "vrk_idle_cancel") EndPose();
    }
    override void RenderOverlay(RenderEvent e)
    {
        if (pose == 0 || gamestate != GS_LEVEL || menuactive != Menu.Off || actor == null || actor.viewMode != 0) return;
        int frame;
        if (pose == 1) frame = min(5, poseTics / 18);
        else if (pose == 2) frame = min(5, poseTics / 12);
        else if (poseTics < 35) frame = poseTics < 18 ? 0 : 1;
        else if (poseTics >= 175) frame = 5;
        else { int part = (poseTics - 35) % 70; frame = part < 18 ? 2 : (part < 36 ? 3 : 4); }
        String name = String.Format("IDLE%s%d", pose == 1 ? "W" : (pose == 2 ? "N" : "P"), frame);
        TextureID pic = TexMan.CheckForTexture(name, TexMan.Type_Any);
        if (!pic.IsValid()) return;
        int sw = Screen.GetWidth(), sh = Screen.GetHeight();
        double bottom = VrkHudHandler.BarTop(sh), h = min(sh * 0.62, sw * 0.58), w = h * 1.5;
        double blend = min(1.0, poseTics / 8.0);
        Screen.DrawTexture(pic, false, (sw - w) / 2, bottom - h + (1-blend) * h,
            DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_LeftOffset, 0, DTA_TopOffset, 0);
    }
}
