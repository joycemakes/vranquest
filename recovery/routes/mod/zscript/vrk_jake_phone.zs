class VrkJakeCallState : Inventory
{
    VrkP6PM opponent;
    Actor helper;
    int attempt, allyChoice;
    bool used;
    Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE }
}

class VrkJakePhone : VrkArsenalWeapon
{
    Default
    {
        Tag "Single-use ally phone";
        Inventory.PickupMessage "Ally phone: select and fire during the PM bout. Choose Jake, Rikki or Lexie. One ally per attempt.";
        Inventory.Icon "HZJPH";
        Weapon.SelectionOrder 9000;
        Weapon.Kickback 0;
    }
    States
    {
    Spawn: JPHN A -1; Stop;
    Ready: JPHN A 1 A_WeaponReady; Loop;
    Select: JPHN A 1 A_Raise(12); Loop;
    Deselect: JPHN A 1 A_Lower(12); Loop;
    Fire:
        JPHN B 6;
        JPHN C 8 { VrkJakePhoneSystem.Call(self); }
        JPHN D 6;
        Goto Ready;
    }
}

class VrkJakeBoutAlly : Actor
{
    Actor caller;
    VrkP6PM opponent;
    int age, budget, contributed, attackWait, pose, barkWait;
    int lastBark;
    Default
    {
        Health 120; Radius 16; Height 56; Mass 180; Scale 0.5;
        +SOLID +SHOOTABLE +FRIENDLY +NOBLOOD +FORCEXYBILLBOARD
        Tag "Jake: temporary assistance";
    }
    States { Spawn: DPJT A -1; Stop; }
    override void Die(Actor source, Actor inflictor, int damageflags, Name damageType)
    {
        VrkJakePhoneSystem.Tell("Jake has withdrawn. Finish the bout yourself.");
        Console.PrintfEx(PRINT_NONOTIFY, "VRKJAKE withdrew after %d damage", contributed);
        Destroy();
    }
    void Talk()
    {
        // Existing verified character recordings, selected from the complete mapped Jake library.
        static const String pool[] = { "P3_MEET_2", "P3_MEET_4", "P3_MEET_5", "P3_MEET_7", "P3_MEET_8", "P3_WALK_1", "P3_WALK_4", "P3_WALK_5", "P3_SPAR_1", "P3_BEEF_1", "P3_JAKE_L_1", "P3_JAKE_L_2", "P3_JAKE_L_3", "P3_JAKE_L_4", "P3_JAKE_L_5", "P3_JAKE_L_6", "P3_JAKE_L_7", "P3_JAKE_L_8", "DU_JAKE_GUILTY", "DU_JAKE_SWEDISH", "DU_JAKE_WHATDOYOU", "DU_FLATTER_3", "DU_FLATTER_5", "DP_J_TALK2", "OAQ_24_R", "PJ_TELL_2", "PJ_LANDED_1", "PJ_LANDED_2", "PJ_LANDED_4", "PJ_COUNTERED_2", "PJ_COUNTERED_3", "PJ_COUNTERED_4", "PJ_NOTREAL_1", "PJ_NOTREAL_2", "PJ_NOTREAL_3", "PJ_NOTREAL_4", "PJ_THROW_1", "PJ_THROW_2", "PJ_HURRY_1", "PJ_HURRY_2", "DU_JAKE_SICK" };
        let h = VrkHandler.Get(); if (h == null || h.SceneOpen() || h.NarBusy()) return;
        int k = random(0, pool.Size() - 1); if (k == lastBark) k = (k + 1) % pool.Size();
        if (h.Bark("$" .. pool[k], false, self)) { lastBark = k; barkWait = 210; }
    }
    override void Tick()
    {
        Super.Tick();
        if (isFrozen()) return;
        if (caller == null || caller.health <= 0 || opponent == null || !opponent.boxing || opponent.resting || ++age >= 700 || budget <= 0)
        {
            VrkJakePhoneSystem.Tell("Jake's help is over. The finish is yours.");
            Console.PrintfEx(PRINT_NONOTIFY, "VRKJAKE finished age=%d contribution=%d remaining=%d", age, contributed, budget);
            Destroy(); return;
        }
        if (barkWait > 0) barkWait--; else Talk();
        if (attackWait > 0) attackWait--;
        if (pose > 0) pose--;
        angle = AngleTo(opponent);
        if (Distance2D(opponent) > 58)
        {
            double direct = angle;
            bool moved = TryMove(pos.xy + (cos(direct), sin(direct)) * 3, true);
            for (int i = 0; i < 4 && !moved; i++)
            {
                double offset = i == 0 ? 45 : (i == 1 ? -45 : (i == 2 ? 90 : -90));
                moved = TryMove(pos.xy + (cos(direct + offset), sin(direct + offset)) * 3, true);
            }
            sprite = GetSpriteIndex("P3JK"); frame = (age / 6) % 2;
        }
        else
        {
            sprite = GetSpriteIndex("DPJT"); frame = 0;
            if (attackWait == 0 && CheckSight(opponent) && abs(pos.z - opponent.pos.z) < 48)
            {
                int before = opponent.roundHp;
                int hit = min(8, min(budget, max(0, before - 1)));
                if (hit > 0)
                {
                    opponent.DamageMobj(self, self, hit, 'VrkJakeAssist', DMG_THRUSTLESS);
                    int actual = max(0, before - opponent.roundHp);
                    budget -= actual; contributed += actual; pose = 8;
                    Console.PrintfEx(PRINT_NONOTIFY, "VRKJAKE punch damage=%d total=%d remaining=%d pm=%d", actual, contributed, budget, opponent.roundHp);
                }
                attackWait = 20;
            }
        }
        if (pose > 0) { sprite = GetSpriteIndex("P3JK"); frame = 6; }
    }
}

class VrkRikkiBoutAlly : Actor
{
    Actor caller;
    VrkP6PM opponent;
    int age, waypoint, hackTics, pulseTics, budget, contributed;
    Default { Health 100; Radius 12; Height 56; Scale 0.5; +SOLID +SHOOTABLE +FRIENDLY +NOBLOOD +FORCEXYBILLBOARD Tag "Rikki: computer support"; }
    States { Spawn: P6RK A -1; Stop; }
    override void Die(Actor source, Actor inflictor, int damageflags, Name damageType)
    { VrkJakePhoneSystem.Tell("Rikki has withdrawn. Her computer support is over."); Destroy(); }
    override void Tick()
    {
        Super.Tick(); if (isFrozen()) return;
        if (caller == null || caller.health <= 0 || opponent == null || !opponent.boxing || opponent.resting || ++age > 1050 || budget <= 0)
        { Console.PrintfEx(PRINT_NONOTIFY, "VRKPHONE Rikki ended contribution=%d", contributed); Destroy(); return; }
        static const int wx[] = {640, 640, 1120, 1280, 1456};
        static const int wy[] = {1160, 1280, 1384, 1384, 1384};
        if (waypoint < 5)
        {
            Vector2 delta = (wx[waypoint], wy[waypoint]) - pos.xy;
            if (delta.Length() <= 8) { waypoint++; return; }
            angle = atan2(delta.y, delta.x);
            bool moved = TryMove(pos.xy + delta.Unit() * min(6.0, delta.Length()), true);
            for (int i = 0; i < 4 && !moved; i++)
            {
                double offset = i == 0 ? 45 : (i == 1 ? -45 : (i == 2 ? 90 : -90));
                moved = TryMove(pos.xy + (cos(angle + offset), sin(angle + offset)) * 4, true);
            }
            frame = 1 + (age / 6) % 2;
            return;
        }
        angle = 90; frame = 3;
        if (hackTics < 140)
        {
            hackTics++;
            if (hackTics == 1) { VrkJakePhoneSystem.Tell("Rikki is hacking the computer: four seconds."); Console.PrintfEx(PRINT_NONOTIFY, "VRKPHONE Rikki hacking physical terminal"); }
            if (hackTics % 7 == 0) A_SpawnParticle(0x66CCFF, SPF_FULLBRIGHT, 12, 3, 0, 0, 60, 44, 0, 0, 0.3);
            return;
        }
        pulseTics++;
        if (pulseTics % 35 == 20) { VrkJakePhoneSystem.Tell("Computer discharge charging: Justin is the target."); A_SpawnParticle(0x77CCFF, SPF_FULLBRIGHT, 18, 8, 0, 0, 60, 44, 0, 0, 0); }
        if (pulseTics % 35 != 0) return;
        int before = opponent.roundHp, hit = min(10, min(budget, max(0, before - 1)));
        if (hit <= 0) return;
        VrkJakePhoneSystem.Tell("Computer discharge incoming. Rikki targets Justin only.");
        VrkSpells.Bolt((1456, 1448, 44), opponent.pos + (0, 0, opponent.height * .6), true);
        opponent.DamageMobj(self, self, hit, 'VrkRikkiAssist', DMG_THRUSTLESS);
        int actual = max(0, before - opponent.roundHp); budget -= actual; contributed += actual;
        Console.PrintfEx(PRINT_NONOTIFY, "VRKPHONE computer arc damage=%d total=%d remaining=%d pm=%d", actual, contributed, budget, opponent.roundHp);
    }
}

class VrkBoutPhoneScripts play
{
    static void Get(Name id, out Array<String> s)
    {
        if (id == 'bout_phone') s.Push("choose boutphone PHONE_PICK_JAKE PHONE_PICK_RIKKI PHONE_PICK_LEXIE");
        else if (id == 'bout_lexie_podcast')
        {
            s.Push("still CSPOD1"); s.Push("PHONE_LEXIE_1");
            s.Push("PHONE_LEXIE_2"); s.Push("PHONE_LEXIE_3");
        }
    }
}

class VrkJakePhoneSystem : EventHandler
{
    String message;
    int messageTics, menuAttempt, menuSerial;
    Actor menuCaller;
    VrkP6PM menuOpponent;
    bool choosing, podcast;
    ui int selected, uiSerial;
    ui double pointerX, pointerY;
    override void OnRegister() { SetOrder(2000); }
    static VrkJakeCallState StateFor(Actor p)
    {
        if (p == null) return null;
        let callState = VrkJakeCallState(p.FindInventory("VrkJakeCallState"));
        if (callState == null) { p.GiveInventory("VrkJakeCallState", 1); callState = VrkJakeCallState(p.FindInventory("VrkJakeCallState")); }
        return callState;
    }
    static void Tell(String line)
    {
        let h = VrkJakePhoneSystem(EventHandler.Find("VrkJakePhoneSystem"));
        if (h != null) { h.message = line; h.messageTics = 175; }
    }
    static void Grant(Actor p)
    {
        if (p == null || p.FindInventory("VrkJakePhone") != null) return;
        p.GiveInventory("VrkJakePhone", 1);
        Tell("Ally phone is on the hotbar. Fire to choose one ally during the PM bout.");
    }
    static void BeginAttempt(Actor p, VrkP6PM pm)
    {
        if (p == null || pm == null) return;
        let callState = StateFor(p); if (callState == null) return;
        if (callState.opponent == pm && callState.attempt == pm.attemptId) { if (!callState.used) Grant(p); return; }
        Grant(p);
        if (callState.helper != null) callState.helper.Destroy();
        callState.opponent = pm; callState.attempt = pm.attemptId; callState.used = false; callState.helper = null; callState.allyChoice = -1;
        Console.PrintfEx(PRINT_NONOTIFY, "VRKJAKE attempt %d available", callState.attempt);
    }
    static bool ActiveBout(Actor p)
    {
        let h = VrkP6Handler.Find();
        return p != null && p.player != null && p.health > 0 && h != null && h.stage == VrkP6Handler.S_BOUT && h.pm != null && h.pm.boxing && !h.pm.resting;
    }
    static void Call(Actor p)
    {
        let h = VrkP6Handler.Find(); let common = VrkHandler.Get();
        if (!ActiveBout(p) || common == null || common.SceneOpen()) { Tell("Use the ally phone during the Prime Minister bout."); return; }
        BeginAttempt(p, h.pm); let callState = StateFor(p);
        if (callState.used) { Tell("Your one ally has been called for this attempt."); return; }
        let system = VrkJakePhoneSystem(EventHandler.Find("VrkJakePhoneSystem")); if (system == null || system.choosing) return;
        system.menuCaller = p; system.menuOpponent = h.pm; system.menuAttempt = h.pm.attemptId; system.choosing = true; system.menuSerial++;
        common.StartScene('bout_phone');
    }
    static void Consume(Actor p, VrkJakeCallState callState, int choice)
    {
        callState.used = true; callState.allyChoice = choice;
        let fists = Weapon(p.FindInventory("VrkFist")); if (fists != null) p.player.PendingWeapon = fists;
        p.TakeInventory("VrkJakePhone", 1);
        Console.PrintfEx(PRINT_NONOTIFY, "VRKPHONE consumed attempt=%d ally=%d", callState.attempt, choice);
    }
    void ConfirmChoice(int choice)
    {
        let p = menuCaller;
        if (!ActiveBout(p) || menuOpponent == null || menuOpponent.attemptId != menuAttempt || choice < 0 || choice > 2) return;
        let callState = StateFor(p); if (callState == null || callState.used) return;
        if (choice == 2)
        {
            Consume(p, callState, choice); podcast = true;
            let common = VrkHandler.Get(); if (common != null) common.StartScene('bout_lexie_podcast');
            return;
        }
        Actor helper = null;
        for (int i = 0; i < 8; i++)
        {
            double angle = p.angle + 90 + i * 45;
            helper = Actor.Spawn(choice == 0 ? "VrkJakeBoutAlly" : "VrkRikkiBoutAlly", p.pos + (cos(angle) * 64, sin(angle) * 64, 0));
            if (helper == null) continue;
            helper.SetZ(helper.floorz);
            if (helper.TestMobjLocation() && p.CheckSight(helper)) break;
            helper.Destroy(); helper = null;
        }
        if (helper == null) { Tell("Give your ally room to enter. The phone is still available."); return; }
        callState.helper = helper; Consume(p, callState, choice);
        int budget = max(1, max(menuOpponent.maxRoundHp, menuOpponent.roundHp) / 4);
        let jake = VrkJakeBoutAlly(helper); let rikki = VrkRikkiBoutAlly(helper);
        if (jake != null) { jake.caller = p; jake.opponent = menuOpponent; jake.budget = budget; jake.lastBark = -1; }
        if (rikki != null) { rikki.caller = p; rikki.opponent = menuOpponent; rikki.budget = budget; }
        Tell(choice == 0 ? "Jake joins briefly. His damage is capped at 25%. You land the finish." : "Rikki is heading for the computer. Protect her while she hacks.");
        Console.PrintfEx(PRINT_NONOTIFY, "VRKPHONE ally=%d budget=%d health=%d", choice, budget, helper.health);
    }
    ui int HoverCard()
    {
        double sw = Screen.GetWidth(), sh = Screen.GetHeight();
        double left = sw * .08, width = sw * .26, gap = sw * .03;
        if (pointerY < sh * .24 || pointerY > sh * .74) return -1;
        for (int i = 0; i < 3; i++) if (pointerX >= left + i * (width + gap) && pointerX <= left + i * (width + gap) + width) return i;
        return -1;
    }
    override bool UiProcess(UiEvent e)
    {
        if (!choosing) return false;
        if (e.Type == UiEvent.Type_MouseMove || e.Type == UiEvent.Type_LButtonDown)
        {
            pointerX = e.MouseX; pointerY = e.MouseY;
            int hover = HoverCard(); if (hover >= 0) selected = hover;
            if (e.Type == UiEvent.Type_LButtonDown && hover < 0 && pointerX >= Screen.GetWidth() * .35 && pointerX <= Screen.GetWidth() * .65 && pointerY >= Screen.GetHeight() * .79 && pointerY <= Screen.GetHeight() * .87)
                EventHandler.SendNetworkEvent("vrkphone_confirm", selected);
        }
        else if (e.Type == UiEvent.Type_RButtonDown) EventHandler.SendNetworkEvent("vrkphone_cancel");
        else if (e.Type == UiEvent.Type_WheelUp) selected = (selected + 2) % 3;
        else if (e.Type == UiEvent.Type_WheelDown) selected = (selected + 1) % 3;
        else if (e.Type == UiEvent.Type_KeyDown)
        {
            if (e.KeyChar == 27) EventHandler.SendNetworkEvent("vrkphone_cancel");
            else if (e.KeyChar == 13) EventHandler.SendNetworkEvent("vrkphone_confirm", selected);
            else if (e.KeyChar == UiEvent.Key_Left || e.KeyChar == UiEvent.Key_Up) selected = (selected + 2) % 3;
            else if (e.KeyChar == UiEvent.Key_Right || e.KeyChar == UiEvent.Key_Down) selected = (selected + 1) % 3;
        }
        return true;
    }
    override bool InputProcess(InputEvent e)
    {
        if (!choosing) return false;
        if (e.Type == InputEvent.Type_Mouse)
        {
            pointerX = clamp(pointerX + e.MouseX, 0, Screen.GetWidth()); pointerY = clamp(pointerY + e.MouseY, 0, Screen.GetHeight());
            int hover = HoverCard(); if (hover >= 0) selected = hover;
            return true;
        }
        if (e.Type != InputEvent.Type_KeyDown) return false;
        int k = e.KeyScan;
        if (k == InputEvent.Key_Escape || k == InputEvent.Key_Mouse2) EventHandler.SendNetworkEvent("vrkphone_cancel");
        else if (k == 0xcb || k == 0xc8 || k == InputEvent.Key_MWheelUp) selected = (selected + 2) % 3;
        else if (k == 0xcd || k == 0xd0 || k == InputEvent.Key_MWheelDown) selected = (selected + 1) % 3;
        else if (k == 0x1c) EventHandler.SendNetworkEvent("vrkphone_confirm", selected);
        else if (k == InputEvent.Key_Mouse1)
        {
            int hover = HoverCard(); if (hover >= 0) selected = hover;
            else if (pointerX >= Screen.GetWidth() * .35 && pointerX <= Screen.GetWidth() * .65 && pointerY >= Screen.GetHeight() * .79 && pointerY <= Screen.GetHeight() * .87)
                EventHandler.SendNetworkEvent("vrkphone_confirm", selected);
        }
        return true;
    }
    override void NetworkProcess(ConsoleEvent e)
    {
        if (!choosing || e.Player != 0) return;
        if (e.Name != "vrkphone_cancel" && e.Name != "vrkphone_confirm") return;
        let common = VrkHandler.Get(); choosing = false;
        if (common == null || common.scId != 'bout_phone') return;
        common.EndScene();
        if (e.Name == "vrkphone_confirm") ConfirmChoice(e.Args[0]);
        else Tell("Call cancelled. The phone is still available.");
    }
    ui void ChoiceText(String line, double x, double y, double width, int colour = Font.CR_UNTRANSLATED)
    {
        double scale = min(max(1.25, Screen.GetHeight() / 440.0), width / max(1, SmallFont.StringWidth(line)));
        Screen.DrawText(SmallFont, colour, x + (width - SmallFont.StringWidth(line) * scale) / 2, y, line, DTA_ScaleX, scale, DTA_ScaleY, scale);
    }
    ui void DrawChoice()
    {
        int sw = Screen.GetWidth(), sh = Screen.GetHeight();
        if (uiSerial != menuSerial) { uiSerial = menuSerial; selected = 0; pointerX = sw * .21; pointerY = sh * .45; }
        Screen.Dim(0x10131C, .98, 0, 0, sw, sh);
        ChoiceText("ONE PHONE. ONE ALLY.", sw * .15, sh * .1, sw * .7, Font.CR_GOLD);
        ChoiceText("Highlight a portrait, then press CALL or Enter. Escape keeps the phone.", sw * .08, sh * .17, sw * .84);
        static const String names[] = {"JAKE", "RIKKI", "LEXIE"};
        static const String portraits[] = {"ALLYJ", "ALLYR", "ALLYL"};
        static const String line1[] = {"Fights beside you", "Hacks the computer", "Broadcasts a podcast"};
        static const String line2[] = {"Up to 25% boss damage", "Up to 25% boss damage", "Removes Justin's office"};
        static const String line3[] = {"You land the finish", "Protect her while hacking", "Weakens him; you finish"};
        double left = sw * .08, width = sw * .26, gap = sw * .03, top = sh * .24, height = sh * .5;
        double pulse = .55 + .25 * sin(MSTime() / 5.0);
        for (int i = 0; i < 3; i++)
        {
            double x = left + i * (width + gap); bool on = i == selected;
            if (on) for (int g = 3; g > 0; g--) Screen.Dim(0xF1C45D, pulse / (g + 2), int(x - g * 3), int(top - g * 3), int(width + g * 6), int(height + g * 6));
            Screen.Dim(on ? 0x493B24 : 0x242A36, 1, int(x), int(top), int(width), int(height));
            TextureID face = TexMan.CheckForTexture(portraits[i] .. (on ? "1" : "0"), TexMan.Type_Any);
            double ph = height * .62, pw = ph * 160.0 / 180.0;
            if (face.IsValid()) Screen.DrawTexture(face, false, x + (width - pw) / 2, top + height * .04, DTA_DestWidthF, pw, DTA_DestHeightF, ph, DTA_LeftOffset, 0, DTA_TopOffset, 0);
            ChoiceText(names[i], x + 6, top + height * .67, width - 12, on ? Font.CR_GOLD : Font.CR_WHITE);
            ChoiceText(line1[i], x + 6, top + height * .76, width - 12);
            ChoiceText(line2[i], x + 6, top + height * .84, width - 12);
            ChoiceText(line3[i], x + 6, top + height * .92, width - 12);
            if (on) for (int n = 0; n < 5; n++)
            {
                double y = top + height * .05 + ((int(MSTime() / 12) + n * 43) % 180) / 180.0 * height * .55;
                Screen.Dim(0xFFE5A0, .75, int(x + 5), int(y), 12, 2); Screen.Dim(0xFFE5A0, .75, int(x + width - 17), int(y), 12, 2);
            }
        }
        Screen.Dim(0xB78A36, 1, int(sw * .35), int(sh * .79), int(sw * .3), int(sh * .08));
        ChoiceText("CALL " .. names[selected], sw * .35, sh * .815, sw * .3, Font.CR_BLACK);
        ChoiceText("SINGLE USE: the phone is consumed only when you confirm a valid ally.", sw * .08, sh * .91, sw * .84);
        Screen.Dim(0xFFF4CC, 1, int(pointerX - 4), int(pointerY), 9, 2); Screen.Dim(0xFFF4CC, 1, int(pointerX), int(pointerY - 4), 2, 9);
    }
    override void WorldTick()
    {
        IsUiProcessor = choosing; RequireMouse = choosing;
        if (messageTics > 0) messageTics--;
        let common = VrkHandler.Get();
        if (choosing && common != null && (!common.SceneOpen() || common.scId != 'bout_phone')) { choosing = false; Tell("Call cancelled. The phone is still available."); }
        if (podcast && common != null && !common.SceneOpen())
        {
            podcast = false;
            if (ActiveBout(menuCaller) && menuOpponent != null && menuOpponent.attemptId == menuAttempt)
            { menuOpponent.ApplyDisgrace(); Tell("Justin has lost his office. He is still fighting. Finish it yourself."); Console.PrintfEx(PRINT_NONOTIFY, "VRKPHONE Lexie removed authority"); }
        }
        if (!(level.MapName ~== "MAP07")) return;
        let h = VrkP6Handler.Find(); let p = players[0].mo;
        // Existing saves acquire the specific phone without resetting a spent call.
        if (h != null && h.stage == VrkP6Handler.S_BOUT && h.pm != null && h.pm.boxing) BeginAttempt(p, h.pm);
    }
    override void WorldUnloaded(WorldEvent e)
    {
        choosing = false; podcast = false;
        let p = players[0].mo; if (p == null) return;
        let callState = VrkJakeCallState(p.FindInventory("VrkJakeCallState"));
        if (callState != null && callState.helper != null) { callState.helper.Destroy(); callState.helper = null; }
    }
    override void RenderOverlay(RenderEvent e)
    {
        if (gamestate != GS_LEVEL || menuactive != Menu.Off) return;
        if (choosing) { DrawChoice(); return; }
        if (messageTics <= 0) return;
        let h = VrkHandler.Get(); if (h != null && h.SceneOpen()) return;
        double scale = min(2.0, Screen.GetWidth() * .92 / max(1, SmallFont.StringWidth(message)));
        Screen.DrawText(SmallFont, Font.CR_GOLD, (Screen.GetWidth() - SmallFont.StringWidth(message) * scale) / 2, Screen.GetHeight() * .62, message, DTA_ScaleX, scale, DTA_ScaleY, scale);
    }
}
