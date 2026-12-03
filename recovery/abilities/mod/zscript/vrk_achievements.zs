// Persistent conduct and achievements. Test fixtures and cheat-assisted sessions never earn rewards.
class VrkConductMark : Inventory
{
    Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE }
}

class VrkMercyCache : VrkBurrito
{
    Default { Inventory.PickupMessage "Food left by someone you spared."; }
}

class VrkConduct : StaticEventHandler
{
    int earned, brutality, sadism, mercy, finFamilies, hitFamilies, visited, powers, finishes, spared;
    int runFinishes, runHits, tic, popup, popupTics, chapterFinishers;
    String ledger;
    bool loaded, blocked, visitedHere;
    String doneAtStart, previousMap;
    Array<int> notices;
    Array<Actor> watched, resolved;
    Array<int> watchHP, watchAge;

    static clearscope VrkConduct Get() { return VrkConduct(StaticEventHandler.Find("VrkConduct")); }
    static clearscope int CV(String name) { let c = CVar.FindCVar(name); return c != null ? c.GetInt() : 0; }
    static clearscope int Bits(int n) { int c = 0; for (int i = 0; i < 24; i++) if (n & (1 << i)) c++; return c; }
    static clearscope String Title(int i)
    {
        static const String names[] = {"First Chapter", "Further Afield", "Grand Tour", "Dark Current", "Human Pinball", "Elemental Variety", "Mixed Methods", "Final Word", "Full Repertoire", "Let Them Rise", "Restraint", "Hard Reputation"};
        return names[clamp(i, 0, 11)];
    }
    static clearscope String Description(int i)
    {
        static const String lines[] = {
            "Finish a chapter in ordinary play.", "Explore three different maps.", "Explore all twelve maps.",
            "Damage a hostile enemy with Force Lightning.", "Throw an enemy into another hostile enemy.",
            "Damage enemies with three different spell types.", "Land hits with fists, a blade, a firearm and a spell.",
            "Finish a knocked-down enemy with K.", "Perform finishers with fists, a blade, a gun butt and a staff.",
            "Allow three knocked-down enemies to recover without hurting them again.",
            "Finish a chapter after fighting, with no finishers ever recorded there.", "Perform ten valid finishers."};
        return lines[clamp(i, 0, 11)];
    }
    override void OnRegister() { popup = -1; mercy = 50; SetOrder(1010); }
    void Load()
    {
        if (loaded) return;
        loaded = true;
        let lc = CVar.FindCVar("vrk_conduct_seen"); ledger = lc != null ? lc.GetString() : "";
        let c = CVar.FindCVar("vrk_achievements");
        if (c == null || c.GetString().Length() == 0) return;
        Array<String> values; c.GetString().Split(values, ",");
        if (values.Size() < 10) return;
        if (values.Size() > 10) chapterFinishers = values[10].ToInt();
        earned = values[0].ToInt() & 4095;
        brutality = clamp(values[1].ToInt(), 0, 100); sadism = clamp(values[2].ToInt(), 0, 100); mercy = clamp(values[3].ToInt(), 0, 100);
        finFamilies = values[4].ToInt() & 15; hitFamilies = values[5].ToInt() & 15;
        visited = values[6].ToInt() & 4095; powers = values[7].ToInt() & 127;
        finishes = max(0, values[8].ToInt()); spared = max(0, values[9].ToInt());
    }
    void Save()
    {
        String value = String.Format("%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d", earned, brutality, sadism, mercy, finFamilies, hitFamilies, visited, powers, finishes, spared, chapterFinishers);
        let c = CVar.FindCVar("vrk_achievements"); if (c != null) c.SetString(value);
        Console.PrintfEx(PRINT_NONOTIFY, "VRKPERSIST vrk_achievements=%s", value);
    }
    bool Allowed(Actor p)
    {
        Load();
        if (level.MapName ~== "DPARENA") blocked = true;
        if (blocked) return false;
        static const String tests[] = {"vrk_awards_blocked", "p4_scene", "po_scene", "pq_fast", "b7_auto", "vrk_c_god", "vrk_scene", "vrk_step", "vrk_autoadv", "vrk_idle_test", "tk_test", "fin_test", "dp_test", "dp_bot", "dp_giveall", "dp_freefocus", "dp_rank", "hud_give", "hud_rank", "hud_seen", "p6_scene", "p6_auto", "pq_scene", "pq_step", "p5_scene", "p5_auto", "oa_scene", "oa_auto", "dy_test", "dy_purity"};
        for (int i = 0; i < tests.Size(); i++) if (CV(tests[i]) > 0) { blocked = true; break; }
        if (p != null && p.player != null && (p.player.cheats & (CF_GODMODE | CF_NOCLIP))) blocked = true;
        return !blocked && p != null && p.player != null && p.health > 0;
    }
    clearscope String ClaimKey(Actor a, String outcome)
    {
        String key = String.Format("%s_%s_%s_%d_%d_%d", outcome, level.MapName, a.GetClassName(), int(a.SpawnPoint.x), int(a.SpawnPoint.y), int(a.SpawnPoint.z));
        key.Replace("-", "m");
        return key;
    }
    clearscope bool Claimed(Actor a, String outcome)
    {
        return ("," .. ledger .. ",").IndexOf("," .. ClaimKey(a, outcome) .. ",") >= 0;
    }
    bool Claim(Actor a, String outcome)
    {
        String key = ClaimKey(a, outcome);
        if (Claimed(a, outcome)) return false;
        ledger = ledger.Length() > 0 ? ledger .. "," .. key : key;
        let c = CVar.FindCVar("vrk_conduct_seen"); if (c != null) c.SetString(ledger);
        Console.PrintfEx(PRINT_NONOTIFY, "VRKPERSIST vrk_conduct_seen=%s", ledger);
        return true;
    }
    void Award(int id)
    {
        if (id < 0 || id >= 12 || (earned & (1 << id))) return;
        earned |= 1 << id; notices.Push(id);
        Console.PrintfEx(PRINT_NONOTIFY, "VRKACH earned %d %s", id, Title(id));
        Save();
    }
    static void RecordFinisher(Actor p, Actor victim, int family)
    {
        let h = Get(); if (h == null || !h.Allowed(p) || victim == null || family < 0 || family > 3) return;
        h.runFinishes++;
        int map = level.MapName.Mid(3).ToInt() - 1; if (map >= 0 && map < 12) h.chapterFinishers |= 1 << map;
        h.Save();
        bool wasSpared = h.Claimed(victim, "S");
        if (!h.Claim(victim, "F")) return;
        h.resolved.Push(victim);
        h.brutality = min(100, h.brutality + 3); h.sadism = min(100, h.sadism + 2); h.mercy = max(0, h.mercy - 2 - (wasSpared ? 3 : 0));
        h.finFamilies |= 1 << family; h.finishes++;
        h.Award(7); if (h.finFamilies == 15) h.Award(8); if (h.finishes >= 10) h.Award(11);
        h.Save();
        Console.PrintfEx(PRINT_NONOTIFY, "VRKCONDUCT finish brutality=%d sadism=%d mercy=%d", h.brutality, h.sadism, h.mercy);
    }
    static void RecordChoice(Actor p, String choiceId, int mercyDelta, int brutalityDelta)
    {
        let h = Get(); if (h == null || !h.Allowed(p)) return;
        String token = "C_" .. level.MapName .. "_" .. choiceId;
        if (("," .. h.ledger .. ",").IndexOf("," .. token .. ",") >= 0) return;
        h.ledger = h.ledger.Length() > 0 ? h.ledger .. "," .. token : token;
        let c = CVar.FindCVar("vrk_conduct_seen"); if (c != null) c.SetString(h.ledger);
        Console.PrintfEx(PRINT_NONOTIFY, "VRKPERSIST vrk_conduct_seen=%s", h.ledger);
        h.mercy = clamp(h.mercy + mercyDelta, 0, 100);
        h.brutality = clamp(h.brutality + brutalityDelta, 0, 100);
        h.Save();
        Console.PrintfEx(PRINT_NONOTIFY, "VRKCONDUCT choice %s mercy=%d brutality=%d", choiceId, h.mercy, h.brutality);
    }
    static void RecordBodyCollision(Actor p, Actor other)
    {
        let h = Get(); if (h != null && h.Allowed(p) && other != null) h.Award(4);
    }
    override void WorldLoaded(WorldEvent e)
    {
        Load(); if (!e.IsSaveGame && previousMap.Length() > 0) CheckCompletion(previousMap);
        previousMap = level.MapName; tic = 0; visitedHere = false; watched.Clear(); watchHP.Clear(); watchAge.Clear(); resolved.Clear();
        if (!e.IsSaveGame) { runFinishes = 0; runHits = 0; }
        let c = CVar.FindCVar("vrk_done"); doneAtStart = c != null ? c.GetString() : "";
    }
    void CheckCompletion(String map)
    {
        if (!Allowed(players[0].mo)) return;
        let c = CVar.FindCVar("vrk_done"); String done = c != null ? c.GetString() : "";
        if (done == doneAtStart || done.IndexOf(map) < 0 || doneAtStart.IndexOf(map) >= 0) return;
        Award(0);
        int mapIndex = map.Mid(3).ToInt() - 1;
        if (mapIndex >= 0 && mapIndex < 12 && runHits > 0 && runFinishes == 0 && !(chapterFinishers & (1 << mapIndex)))
        { Award(10); mercy = min(100, mercy + 5); Save(); }
        doneAtStart = done;
    }
    override void WorldUnloaded(WorldEvent e) { CheckCompletion(level.MapName); }
    static bool Recovered(Actor a)
    {
        let c = VrkCrowd(a);
        return c != null && c.health > 0 && !c.bDormant && !VrkTKGrip.Held(c)
            && c.flatTics <= 0 && abs(c.pos.z - c.floorz) <= 8
            && !c.InStateSequence(c.CurState, c.FindState("Flat"))
            && !c.InStateSequence(c.CurState, c.FindState("GetUp"));
    }
    override void WorldThingDamaged(WorldEvent e)
    {
        let p = e.DamageSource;
        if (e.DamageType == 'VrkFinisher' || e.Damage <= 0 || e.Thing == null || e.Thing.player != null || !e.Thing.bIsMonster || e.Thing.bFriendly || e.Thing is "VrkDummy" || !Allowed(p)) return;
        runHits++;
        int oldPowers = powers;
        int spell = VrkDPHandler.SpellForType(e.DamageType);
        int family = 2;
        let w = p.player.ReadyWeapon;
        if (spell >= 0) { family = 3; powers |= 1 << spell; if (spell == 1) Award(3); if (Bits(powers) >= 3) Award(5); }
        else if (w is "VrkFist" || w is "VrkSparkFist") family = 0;
        else if (w is "VrkKnife" || w is "VrkCleaver" || w is "VrkChainsaw") family = 1;
        int old = hitFamilies; hitFamilies |= 1 << family;
        if (hitFamilies == 15) Award(6);
        if (old != hitFamilies || powers != oldPowers) Save();
    }
    void LeaveMercyCache(Actor sparedPerson)
    {
        String key = "R_" .. level.MapName;
        if (("," .. ledger .. ",").IndexOf("," .. key .. ",") >= 0) return;
        let cache = Actor.Spawn("VrkMercyCache", sparedPerson.pos);
        if (cache == null) return;
        ledger = ledger.Length() > 0 ? ledger .. "," .. key : key;
        let c = CVar.FindCVar("vrk_conduct_seen"); if (c != null) c.SetString(ledger);
        Console.PrintfEx(PRINT_NONOTIFY, "VRKPERSIST vrk_conduct_seen=%s", ledger);
        Console.PrintfEx(PRINT_NONOTIFY, "VRKMERCY cache left on %s", level.MapName);
    }
    void MercyTick(Actor p)
    {
        let it = BlockThingsIterator.Create(p, 640);
        for (int n = 0; n < 256 && watched.Size() < 256 && it.Next(); n++)
        {
            Actor a = it.thing;
            if (!VrkFinishers.IsDown(a) || a.FindInventory("VrkConductMark") != null || watched.Find(a) < watched.Size() || resolved.Find(a) < resolved.Size()) continue;
            watched.Push(a); watchHP.Push(a.health); watchAge.Push(0);
        }
        for (int i = int(watched.Size()) - 1; i >= 0; i--)
        {
            Actor a = watched[i]; watchAge[i] += 7;
            bool remove = a == null || a.health <= 0 || a.health < watchHP[i] || resolved.Find(a) < resolved.Size();
            if (!remove && Recovered(a))
            {
                if (watchAge[i] >= 35 && Claim(a, "S"))
                {
                    resolved.Push(a); a.GiveInventory("VrkConductMark", 1); spared++; mercy = min(100, mercy + 3);
                    if (spared >= 3) Award(9); Save(); LeaveMercyCache(a);
                    Console.PrintfEx(PRINT_NONOTIFY, "VRKCONDUCT spared count=%d mercy=%d", spared, mercy);
                }
                remove = true;
            }
            if (remove) { if (a != null && a.health > 0) a.GiveInventory("VrkConductMark", 1); watched.Delete(i); watchHP.Delete(i); watchAge.Delete(i); }
        }
    }
    override void WorldTick()
    {
        tic++;
        let p = players[0].mo;
        if (!Allowed(p)) { notices.Clear(); popupTics = 0; return; }
        if (level.isFrozen()) return;
        if (popupTics > 0) popupTics--;
        if (popupTics == 0 && notices.Size() > 0) { popup = notices[0]; notices.Delete(0); popupTics = 140; }
        if (!visitedHere && tic > 120 && (p.player.cmd.forwardmove != 0 || p.player.cmd.sidemove != 0))
        {
            int map = level.MapName.Mid(3).ToInt() - 1;
            if (map >= 0 && map < 12) { visited |= 1 << map; visitedHere = true; if (Bits(visited) >= 3) Award(1); if (visited == 4095) Award(2); Save(); }
        }
        if (tic % 7 == 0) MercyTick(p);
        if (tic % 35 == 0) CheckCompletion(level.MapName);
    }
    override bool InputProcess(InputEvent e)
    {
        if (e.Type == InputEvent.Type_KeyDown && e.KeyScan == 0x29) EventHandler.SendNetworkEvent("vrkach_debug");
        return false;
    }
    override void NetworkProcess(ConsoleEvent e)
    {
        if (e.Name == "vrkach_recovery_probe" && CV("tk_test") > 0)
        {
            blocked = true;
            let p = players[0].mo; if (p == null) return;
            let a = VrkCrowd(Actor.Spawn("VrkLad", p.pos + (128, 0, 0)));
            if (a == null) return;
            a.KnockFlat(350);
            bool flat = Recovered(a);
            a.bDormant = true; a.SetZ(a.floorz + 64);
            bool suspended = Recovered(a);
            a.bDormant = false; a.SetZ(a.floorz); a.flatTics = 0; a.SetStateLabel("GetUp");
            bool rising = Recovered(a);
            a.SetStateLabel("See");
            bool standing = Recovered(a);
            Console.PrintfEx(PRINT_NONOTIFY, "VRKACH recovery probe flat=%d suspended=%d rising=%d standing=%d", flat, suspended, rising, standing);
            a.Destroy();
        }
        if (e.Name == "vrkach_debug") blocked = true;
    }
    override void RenderOverlay(RenderEvent e)
    {
        if (popupTics <= 0 || popup < 0 || gamestate != GS_LEVEL || menuactive != Menu.Off) return;
        let scene = VrkHandler.Get(); if (scene != null && scene.SceneOpen()) return;
        int sw = Screen.GetWidth(), sh = Screen.GetHeight();
        Font font = VrkHudHandler.TFont(); double scale = max(1.5, sh / 400.0);
        String label = "ACHIEVEMENT: " .. Title(popup);
        scale = min(scale, (sw * 0.62) / max(1, font.StringWidth(label)));
        double width = font.StringWidth(label) * scale + 28, x = (sw - width) / 2, y = sh * 0.28;
        Screen.Dim(0x111319, 0.90, int(x), int(y), int(width), int(font.GetHeight() * scale + 20));
        Screen.DrawText(font, Font.CR_UNTRANSLATED, x + 14, y + 10, label, DTA_ScaleX, scale, DTA_ScaleY, scale, DTA_Color, Color(255,245,216,140));
    }
}

class VrkAchievementPage ui
{
    static void Draw(VrkArsenalMenu m, double alpha, int id)
    {
        let h = VrkConduct.Get();
        bool earned = h != null && (h.earned & (1 << id));
        double scale = max(1.5, Screen.GetHeight() / 400.0);
        double x = m.bx + m.bw * 0.08, y = m.by + m.bh * 0.13, w = m.bw * 0.84;
        y = m.Para("ACHIEVEMENTS", x, y, w, scale * 1.3, Font.CR_BLACK, alpha, true) + 12;
        String icon = String.Format("ACHE%02d", id + 1);
        if (TexMan.CheckForTexture(icon, TexMan.Type_Any).IsValid()) m.Tex(icon, x + w * 0.36, y, w * 0.28, w * 0.28, earned ? alpha : alpha * 0.25);
        y += w * 0.28 + 12;
        y = m.Para(VrkConduct.Title(id), x, y, w, scale * 1.2, Font.CR_BLACK, alpha, true) + 8;
        y = m.Para(earned ? "EARNED" : "NOT YET EARNED", x, y, w, scale, earned ? Font.CR_DARKGREEN : Font.CR_DARKGRAY, alpha, true) + 8;
        y = m.Para(VrkConduct.Description(id), x, y, w, scale, Font.CR_BLACK, alpha, true) + 12;
        if (h != null)
            m.Para(String.Format("Brutality %d   Sadism %d   Mercy %d", h.brutality, h.sadism, h.mercy), x, y, w, scale, Font.CR_BLUE, alpha, true);
    }
}
