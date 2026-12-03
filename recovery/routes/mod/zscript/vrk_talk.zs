class VrkTalkGuard : Actor
{
    bool cacheGiven, conversationDone;
    Default { Radius 14; Height 56; Scale 0.5; +SOLID +DONTTHRUST +NOTAUTOAIMED +FORCEXYBILLBOARD Tag "$TALK_TAG"; }
    States { Spawn: POGD A -1; Stop; }
}

class VrkTalkCar : VrkPOSuv {}

class VrkTalkScripts play
{
    static void Get(Name id, out Array<String> s)
    {
        if (id == 'talk_queue') { s.Push("TALK_QUEUE_OPEN"); s.Push("choose talk_queue TALK_Q_KIND TALK_Q_PRESS TALK_Q_PROOF"); }
        else if (id == 'talk_escort') { s.Push("TALK_ESCORT_OPEN"); s.Push("choose talk_escort TALK_E_KIND TALK_E_SKILL TALK_LEAVE_OPT"); }
        else if (id == 'talk_confirm') { s.Push("TALK_ESCORT_CONFIRM2"); s.Push("choose talk_confirm TALK_E_YES TALK_E_NO"); }
        else if (id == 'talk_hill') { s.Push("TALK_HILL_OPEN"); s.Push("choose talk_hill TALK_H_KIND TALK_H_HONEST TALK_H_THREAT"); }
        else if (id == 'talk_help') { s.Push("TALK_HILL_HELP"); s.Push("choose talk_help TALK_HELP_YES TALK_HELP_NO"); }
        else if (id == 'talk_reply')
        {
            let t = VrkTalk.Get(); if (t != null && t.reply.Length() > 0) s.Push(t.reply);
        }
    }
}

class VrkTalk : EventHandler
{
    VrkTalkGuard guard;
    String reply;
    int place, waiting, afterReply, cooldown, walkStep, walkTic, stuck, helpArmed, distractTics;
    Actor distracted, oldTarget;
    bool nearGuard, escorting, waitSaid, gateSaid, testReady, skipping;
    static clearscope VrkTalk Get() { return VrkTalk(EventHandler.Find("VrkTalk")); }
    override void OnRegister() { SetOrder(-500); }
    override void WorldLoaded(WorldEvent e)
    {
        if (e.IsSaveGame) return;
        place = level.MapName == "MAP10" ? 1 : (level.MapName == "MAP06" ? 2 : (level.MapName == "MAP07" ? 3 : 0));
        skipping = false; guard = null; nearGuard = false; waiting = 0; escorting = false; cooldown = 0; testReady = false;
        if (place == 0) return;
        let it = ThinkerIterator.Create("VrkTalkGuard"); guard = VrkTalkGuard(it.Next());
        if (guard == null)
        {
            Vector3 at = place == 1 ? (928, 584, 0) : (place == 2 ? (560, 192, 8) : (720, 272, 0));
            guard = VrkTalkGuard(Actor.Spawn("VrkTalkGuard", at));
            if (guard != null) guard.SetZ(guard.floorz);
            if (place == 2) Actor.Spawn("VrkTalkCar", (832, 456, 0));
        }
    }
    override void WorldUnloaded(WorldEvent e)
    {
        if (distracted != null && distracted.target == guard) distracted.target = oldTarget != null && oldTarget.health > 0 ? oldTarget : Actor(players[0].mo);
        if (guard != null) { guard.bShootable = false; guard.bInvulnerable = false; }
        distractTics = 0; helpArmed = 0; distracted = null; oldTarget = null;
    }
    bool Safe(PlayerPawn p)
    {
        let h = VrkHandler.Get();
        if (p == null || p.health <= 0 || h == null || h.SceneOpen() || h.koKind != 0 || h.finishTimer > 0) return false;
        let it = BlockThingsIterator.Create(p, 224);
        for (int n = 0; n < 128 && it.Next(); n++)
        {
            let a = it.thing;
            if (VrkSpells.IsFoe(a) && a.target == p && !a.bDormant && p.CheckSight(a)) return false;
        }
        return true;
    }
    void Say(String key, int next = 0)
    {
        reply = key; afterReply = next; waiting = 4;
        let h = VrkHandler.Get(); if (h != null) h.StartScene('talk_reply');
    }
    void Supplies(PlayerPawn p, String kind = "VrkBurrito")
    {
        if (guard == null || guard.cacheGiven) return;
        guard.cacheGiven = true;
        Actor.Spawn(kind, guard.pos + (32, 0, 0));
    }
    void DistractionTick(PlayerPawn p)
    {
        if (guard == null || p == null || level.isFrozen()) return;
        if (distractTics > 0)
        {
            distractTics--;
            if (distracted != null && distracted.health > 0) { distracted.target = guard; distracted.reactiontime = max(distracted.reactiontime, 2); }
            if (distractTics == 0 || distracted == null || distracted.health <= 0)
            {
                if (distracted != null && distracted.target == guard) distracted.target = oldTarget != null && oldTarget.health > 0 ? oldTarget : Actor(p);
                guard.bShootable = false; guard.bInvulnerable = false; distracted = null; oldTarget = null; distractTics = 0;
                Console.PrintfEx(PRINT_NONOTIFY, "VRKTALK distraction ended, original target restored");
            }
            return;
        }
        if (helpArmed <= 0) return;
        helpArmed--;
        let it = BlockThingsIterator.Create(p, 640);
        for (int i = 0; i < 128 && it.Next(); i++)
        {
            let a = it.thing;
            if (!VrkSpells.IsFoe(a) || VrkSpells.IsBoss(a) || a.bDormant || a.bInvulnerable || !p.CheckSight(a)) continue;
            if (!(a is "VrkCrowd") || a is "VrkDutyManager" || a is "VrkP6PM") continue;
            distracted = a; oldTarget = a.target; a.target = guard; guard.bShootable = true; guard.bInvulnerable = true;
            distractTics = 280; helpArmed = 0;
            Console.PrintfEx(PRINT_NONOTIFY, "VRKTALK distraction began %s for 8 seconds", a.GetClassName());
            return;
        }
    }
    void Resolve(PlayerPawn p)
    {
        let h = VrkHandler.Get(); if (h == null || h.ext == null) { waiting = 0; return; }
        int state = waiting; waiting = 0;
        if (state == 1)
        {
            int pick = h.ext.Choice("talk_queue"); guard.conversationDone = true;
            if (pick == 0) { VrkConduct.RecordChoice(p, "talk_queue_kind", 2, 0); Supplies(p); Say("TALK_QUEUE_KIND"); }
            else if (pick == 1) { VrkConduct.RecordChoice(p, "talk_queue_pressure", -2, 2); guard.conversationDone = true; Say("TALK_QUEUE_PRESS"); }
            else if (pick == 2) { Supplies(p); p.GiveInventory("VrkFocus", 15); Say("TALK_QUEUE_PROOF"); }
        }
        else if (state == 2)
        {
            int pick = h.ext.Choice("talk_escort");
            let c = VrkConduct.Get(); bool pass = p.FindInventory("VrkBackstagePass") != null;
            if (pick == 2) { Say("TALK_LEAVE"); return; }
            if (pick == 0 && (pass || (c != null && c.mercy >= 55)))
            { if (pass) { Supplies(p); VrkVentRoutes.RevealNearest(p); } Say(pass ? "TALK_PASS2" : "TALK_ESCORT_KIND", 1); }
            else if (pick == 1 && VrkSpells.Rank(p, "ice") >= 2) Say("TALK_ESCORT_SKILL", 1);
            else Say("TALK_ESCORT_NO");
        }
        else if (state == 3)
        {
            int pick = h.ext.Choice("talk_hill"); guard.conversationDone = true; let c = VrkConduct.Get();
            if (pick == 0 && c != null && c.mercy >= 55) { Supplies(p, "VrkRareTea"); Say("TALK_HILL_KIND", 3); }
            else if (pick == 2) { guard.conversationDone = true; VrkConduct.RecordChoice(p, "talk_hill_threat", -2, 2); Say("TALK_HILL_THREAT2"); }
            else { Supplies(p); VrkConduct.RecordChoice(p, "talk_hill_honest", 1, 0); Say("TALK_HILL_HONEST2", 3); }
        }
        else if (state == 4)
        {
            if (afterReply == 1) { afterReply = 0; waiting = 5; h.StartScene('talk_confirm'); }
            else if (afterReply == 2) { afterReply = 0; escorting = true; walkStep = 0; walkTic = 0; waitSaid = false; gateSaid = false; }
            else if (afterReply == 3) { afterReply = 0; waiting = 6; h.StartScene('talk_help'); }
            else cooldown = 35 * 10;
        }
        else if (state == 6)
        {
            if (h.ext.Choice("talk_help") == 0) helpArmed = 35 * 180;
            cooldown = 35 * 10;
        }
        else if (state == 5)
        {
            if (h.ext.Choice("talk_confirm") == 0) Say("TALK_ESCORT_GO", 2);
            else Say("TALK_LEAVE");
        }
    }
    void EscortTick(PlayerPawn p)
    {
        let h = VrkHandler.Get();
        if (guard == null || p == null || p.health <= 0 || h == null) { escorting = false; return; }
        if (h.SceneOpen()) return;
        walkTic++;
        if (p.Distance2D(guard) > 160 || !p.CheckSight(guard))
        {
            guard.frame = 0;
            if (!waitSaid) { h.Bark("$TALK_WAIT", true, guard); waitSaid = true; Console.PrintfEx(PRINT_NONOTIFY, "VRKTALK escort waiting for player"); }
            return;
        }
        waitSaid = false;
        static const double wx[] = {560, 600, 720, 832};
        static const double wy[] = {320, 384, 384, 384};
        if (walkStep < 4)
        {
            if (walkStep >= 2) { Door_Open(690, 16); if (!gateSaid) { h.Bark("$TALK_CLEAR", true, guard); gateSaid = true; } }
            Vector2 delta = (wx[walkStep], wy[walkStep]) - guard.pos.xy;
            if (delta.Length() < 8) { walkStep++; stuck = 0; Console.PrintfEx(PRINT_NONOTIFY, "VRKTALK escort waypoint %d", walkStep); return; }
            guard.angle = atan2(delta.y, delta.x);
            Vector2 step = delta / delta.Length() * min(2.0, delta.Length());
            if (guard.TryMove(guard.pos.xy + step, true)) { guard.SetZ(guard.floorz); stuck = 0; }
            else stuck++;
            guard.frame = 1 + (walkTic / 8) % 2;
            if (stuck == 175) h.Bark("$TALK_WAIT", true, guard);
            return;
        }
        guard.frame = 0;
        if (p.pos.x < 784 || p.pos.y < 320 || p.pos.y > 448 || p.Distance2D(guard) > 96) return;
        let skipped = CVar.FindCVar("vrk_skipped");
        if (skipped != null)
        {
            String value = skipped.GetString(); if (value.IndexOf("MAP06") < 0) value = value .. "MAP06,";
            skipped.SetString(value); Console.PrintfEx(PRINT_NONOTIFY, "VRKPERSIST vrk_skipped=%s", value);
        }
        // The ordinary MAP07 WorldLoaded path supplies the Archmage kit and starts its arrival scene.
        escorting = false; skipping = true; VrkWorld.Get().Open("OTTAWA"); VrkWorld.Get().Reveal("OTTAWA");
        Console.PrintfEx(PRINT_NONOTIFY, "VRKTALK physical escort exit MAP06 -> MAP07 skipped, not completed");
        Level.ChangeLevel("MAP07", 0, CHANGELEVEL_NOINTERMISSION);
    }
    override void WorldTick()
    {
        let p = players[0].mo; let h = VrkHandler.Get();
        if (cooldown > 0) cooldown--;
        if (guard == null || p == null || h == null) { nearGuard = false; return; }
        if (waiting > 0 && !h.SceneOpen()) Resolve(p);
        if (escorting) EscortTick(p);
        DistractionTick(p);
        nearGuard = !escorting && waiting == 0 && cooldown == 0 && !guard.conversationDone && p.Distance2D(guard) < 112 && p.CheckSight(guard) && Safe(p);
        if (nearGuard) guard.angle = guard.AngleTo(p);
    }
    override bool InputProcess(InputEvent e)
    {
        if (nearGuard && e.Type == InputEvent.Type_KeyDown && e.KeyScan == 0x12)
        { EventHandler.SendNetworkEvent("vrk_talk"); return true; }
        return false;
    }
    override void NetworkProcess(ConsoleEvent e)
    {
        if (e.Name == "vrktalk_test" && VrkConduct.CV("talk_test") > 0 && guard != null)
        {
            let blocked = CVar.FindCVar("vrk_awards_blocked"); if (blocked != null) blocked.SetInt(1);
            let p = players[0].mo; let h = VrkHandler.Get();
            if (p == null || h == null) return;
            if (h.SceneOpen()) h.EndScene(); h.NarStop();
            p.SetOrigin((guard.pos.x - 64, guard.pos.y, guard.pos.z), false); p.angle = 0; p.pitch = 0;
            if (e.Args[0] == 1) p.GiveInventory("VrkBackstagePass", 1);
            if (e.Args[0] == 2) { helpArmed = 35 * 180; let foe = Actor.Spawn("VrkLad", p.pos + (256, 0, 0)); if (foe != null) foe.target = p; }
            Console.PrintfEx(PRINT_NONOTIFY, "VRKTALK fixture ready place %d pass %d", place, p.FindInventory("VrkBackstagePass") != null);
            return;
        }
        if (e.Name != "vrk_talk" || e.Player != 0 || !nearGuard || !Safe(players[0].mo)) return;
        let h = VrkHandler.Get(); if (h == null || h.ext == null) return;
        waiting = place; nearGuard = false;
        h.StartScene(place == 1 ? 'talk_queue' : (place == 2 ? 'talk_escort' : 'talk_hill'));
    }
    override void RenderOverlay(RenderEvent e)
    {
        if (gamestate != GS_LEVEL || menuactive != Menu.Off || (!nearGuard && !escorting && distractTics == 0)) return;
        String line = distractTics > 0 ? "The guard is distracting a patrol. Move now." : (escorting ? "Follow the guard to the service car. He waits if you fall behind." : "E: talk to the security liaison");
        Screen.DrawText(SmallFont, Font.CR_GOLD, (Screen.GetWidth() - SmallFont.StringWidth(line)) / 2, VrkHudHandler.BarTop(Screen.GetHeight()) - 18, line);
    }
}
