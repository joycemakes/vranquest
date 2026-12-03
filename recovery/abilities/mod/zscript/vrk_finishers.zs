// K is a deliberate close-range finishing action, never a corpse interaction.
class VrkFinishers : EventHandler
{
    PlayerPawn hero;
    VrkCrowd victim, nearby;
    Weapon weapon;
    int elapsed, family, cooldown, tic, healthAtStart, fixtureFamily;
    double savedY;
    bool active, landed;
    Vector3 startAt;

    static clearscope bool IsDown(Actor a)
    {
        let c = VrkCrowd(a);
        if (c == null || c.health <= 0 || c.player != null || !c.bShootable || c.bFriendly || c.bDormant || c.bInvulnerable) return false;
        if (VrkSpells.IsBoss(c) || c is "VrkDutyManager" || c is "VrkP6PM") return false;
        return c.flatTics > 0 && abs(c.pos.z - c.floorz) <= 8 && c.InStateSequence(c.CurState, c.FindState("Flat"));
    }
    static int TestMode()
    {
        let c = CVar.FindCVar("fin_test"); return c != null ? c.GetInt() : 0;
    }
    VrkCrowd FindVictim(PlayerPawn p)
    {
        if (p == null) return null;
        VrkCrowd best = null; double distance = 96;
        let it = BlockThingsIterator.Create(p, 128);
        for (int n = 0; n < 256 && it.Next(); n++)
        {
            let a = VrkCrowd(it.thing);
            if (!IsDown(a) || abs(a.pos.z - p.pos.z) > 48 || !p.CheckSight(a)) continue;
            if (abs(Actor.DeltaAngle(p.angle, p.AngleTo(a))) > 70) continue;
            double d = p.Distance2D(a);
            if (d < distance) { distance = d; best = a; }
        }
        return best;
    }
    int FamilyFor(PlayerPawn p)
    {
        let w = p.player.ReadyWeapon;
        if (w is "VrkKnife" || w is "VrkCleaver" || w is "VrkChainsaw") return 1;
        if (w is "VrkArsenalWeapon") return 2;
        let b = VrkSpells.Book(p);
        if (w is "VrkP5Staff" || (w is "VrkSpell" && !(w is "VrkSpellBeam") && b != null && b.robe > 0)) return 3;
        return 0;
    }
    void End()
    {
        if (hero != null && hero.player != null)
        {
            let ps = hero.player.FindPSprite(PSP_WEAPON);
            if (ps != null && hero.player.ReadyWeapon == weapon) { ps.y = savedY; ps.oldy = savedY; }
        }
        if (active) Console.PrintfEx(PRINT_NONOTIFY, "VRKFIN end family %d landed %d", family, landed);
        active = false; elapsed = 0; victim = null; weapon = null; hero = null; cooldown = 14;
    }
    void Begin(PlayerPawn p)
    {
        if (active || cooldown > 0 || p == null || p.player == null || p.health <= 0) return;
        let h = VrkHandler.Get();
        if (h == null || h.SceneOpen() || h.koKind != 0 || h.finishTimer > 0 || level.isFrozen()) return;
        if (p.player.cheats & (CF_FROZEN | CF_TOTALLYFROZEN)) return;
        if (!p.player.onground || (p.player.cmd.buttons & (BT_ATTACK | BT_ALTATTACK))) return;
        let target = FindVictim(p);
        if (target == null) return;
        hero = p; victim = target; weapon = p.player.ReadyWeapon;
        family = FamilyFor(p); elapsed = 0; landed = false; active = true;
        healthAtStart = p.health;
        startAt = p.pos;
        p.vel = (0, 0, 0);
        let ps = p.player.FindPSprite(PSP_WEAPON); savedY = ps != null ? ps.y : 32;
        victim.flatTics = max(victim.flatTics, 40);
        Console.PrintfEx(PRINT_NONOTIFY, "VRKFIN begin family %d target %s hp %d", family, victim.GetClassName(), victim.health);
    }
    override bool InputProcess(InputEvent e)
    {
        // Own input for one short action without sharing another system's freeze flags.
        if (!active) return false;
        if (e.Type == InputEvent.Type_Mouse) return true;
        return e.Type == InputEvent.Type_KeyDown && e.KeyScan != InputEvent.Key_Escape;
    }
    override void NetworkProcess(ConsoleEvent e)
    {
        if (e.Name != "vrk_finish" || e.Player < 0 || e.Player >= MAXPLAYERS || !playeringame[e.Player]) return;
        Begin(players[e.Player].mo);
    }
    override void WorldLoaded(WorldEvent e) { End(); nearby = null; tic = 0; }
    override void WorldTick()
    {
        tic++;
        if (cooldown > 0) cooldown--;
        let p = players[0].mo;
        if (TestMode() > 0 && level.MapName == "MAP08") Fixture(p);
        if (!active) { if (tic % 3 == 0) nearby = FindVictim(p); return; }
        let h = VrkHandler.Get();
        if (hero == null || hero.player == null || hero.health <= 0 || hero.health < healthAtStart || hero.player.ReadyWeapon != weapon || (hero.player.cheats & (CF_FROZEN | CF_TOTALLYFROZEN)) || h == null || h.SceneOpen()) { End(); return; }
        if (!landed && (!IsDown(victim) || hero.Distance2D(victim) > 104 || !hero.CheckSight(victim) || abs(hero.pos.z - victim.pos.z) > 48)) { End(); return; }
        hero.SetOrigin((startAt.xy, hero.pos.z), true); hero.vel.xy = (0, 0);
        elapsed++;
        let ps = hero.player.FindPSprite(PSP_WEAPON);
        if (ps != null) { ps.y = 240; ps.oldy = 240; }
        if (elapsed == 16)
        {
            bool oldNoBlood = victim.bNoBlood;
            victim.bNoBlood = true;
            let pf = VrkP6Foe(victim);
            bool oldNoRaise = pf != null && pf.noRaise;
            if (pf != null) pf.noRaise = true;
            victim.DamageMobj(hero, hero, victim.health + 10000, 'VrkFinisher', DMG_THRUSTLESS);
            if (victim == null) { End(); return; }
            landed = victim.health <= 0;
            if (landed)
            {
                VrkSpells.Shake(hero, 2, 5);
                if (TestMode() == 0) VrkConduct.RecordFinisher(hero, victim, family);
                Console.PrintfEx(PRINT_NONOTIFY, "VRKFIN impact family %d target %s hp %d", family, victim.GetClassName(), victim.health);
            }
            else { victim.bNoBlood = oldNoBlood; if (pf != null) pf.noRaise = oldNoRaise; End(); return; }
        }
        if (elapsed >= 36) End();
    }
    override void RenderOverlay(RenderEvent e)
    {
        if (gamestate != GS_LEVEL || menuactive != Menu.Off) return;
        if (!active)
        {
            if (nearby == null || nearby.health <= 0) return;
            String hint = "K: finish the knocked-down enemy";
            int sw = Screen.GetWidth(), sh = Screen.GetHeight();
            Screen.DrawText(SmallFont, Font.CR_GOLD, (sw - SmallFont.StringWidth(hint)) / 2, VrkHudHandler.BarTop(sh) - 18, hint);
            return;
        }
        if (hero == null || Vran(hero) == null || Vran(hero).viewMode != 0) return;
        static const String prefixes[] = { "FNFST", "FNBLD", "FNGUN", "FNSTF" };
        static const String frames[] = { "A", "B", "C", "D" };
        int frame = elapsed < 9 ? 0 : (elapsed < 16 ? 1 : (elapsed < 24 ? 2 : 3));
        TextureID pic = TexMan.CheckForTexture(prefixes[family] .. frames[frame], TexMan.Type_Any);
        if (!pic.IsValid()) return;
        int sw = Screen.GetWidth(), sh = Screen.GetHeight();
        double h = min(sh * 0.66, sw / 1.6), w = h * 1.6;
        Screen.DrawTexture(pic, false, (sw - w) / 2, VrkHudHandler.BarTop(sh) - h,
            DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_LeftOffset, 0, DTA_TopOffset, 0);
    }
    void Fixture(PlayerPawn p)
    {
        if (p == null || p.player == null || active) return;
        int mode = TestMode();
        if (tic != 105) return;
        let h = VrkHandler.Get(); if (h != null && h.SceneOpen()) h.EndScene();
        p.SetOrigin((576, 480, 0), false); p.angle = 90; p.pitch = 25;
        p.A_SetHealth(100);
        static const String weapons[] = { "VrkFist", "VrkKnife", "VrkPistol", "VrkSpellIce" };
        fixtureFamily = clamp(mode - 1, 0, 3);
        p.GiveInventory(weapons[fixtureFamily], 1);
        if (fixtureFamily == 3) VrkSpells.SetRobe(p, 1);
        p.player.PendingWeapon = Weapon(p.FindInventory(weapons[fixtureFamily]));
        let c = VrkCrowd(Actor.Spawn("VrkLad", (576, 548, 0)));
        if (c != null) { c.KnockFlat(35 * 20); c.target = p; }
        Console.PrintfEx(PRINT_NONOTIFY, "VRKFINFIX ready family %d: press K", fixtureFamily);
    }
}
