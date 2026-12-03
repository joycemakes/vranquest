// MAP08's dry committee crates. Deliberately separate from VrkBurnPatch: this
// environmental fire can clear a crowd without bypassing a story boss phase.
class VrkParliamentKindling : Actor
{
    int station, phase, age, kills;
    Actor lighter;
    bool spokeLighting, spokeClear;
    const WARN_TICS = 44;
    const BURN_TICS = 210;
    const FIRE_RADIUS = 220;

    Default
    {
        Health 1000000;
        Radius 20;
        Height 48;
        Mass 10000;
        Scale 1.0;
        +SHOOTABLE +NOBLOOD +DONTTHRUST +FORCEXYBILLBOARD
        -SOLID
        Tag "Dry committee crates: E or shoot to ignite";
    }
    States { Spawn: P6HW D -1; Stop; }

    static clearscope bool SafeTarget(Actor a)
    {
        let foe = VrkP6Foe(a);
        return foe != null && a.health > 0 && a.player == null && a.bShootable
            && !a.bFriendly && !a.bBoss && !(a is "VrkP6Boss")
            && !a.bInvulnerable && !a.bDormant && foe.turnedTics <= 0;
    }
    static bool Playable()
    {
        let h = VrkHandler.Get();
        return level.MapName ~== "MAP08" && h != null && !h.SceneOpen()
            && h.koKind == 0 && h.finishTimer == 0 && !level.isFrozen();
    }
    bool Ignite(Actor p)
    {
        if (phase != 0 || p == null || p.player == null || p.health <= 0 || !Playable()) return false;
        lighter = p; phase = 1; age = 0;
        Console.PrintfEx(PRINT_NONOTIFY, "VRKPARLIAMENTFIRE armed station=%d", station);
        return true;
    }
    override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
    {
        // Enemy fire and explosions never start a chain reaction without Vran.
        Actor p = source;
        if (p == null && inflictor != null) p = inflictor.target;
        if (damage > 0 && p != null && p.player != null) Ignite(p);
        return 0;
    }
    void BurnCrowd()
    {
        let it = BlockThingsIterator.Create(self, FIRE_RADIUS);
        for (int i = 0; i < 256 && it.Next(); i++)
        {
            let a = it.thing;
            if (!SafeTarget(a) || Distance2D(a) > FIRE_RADIUS || abs(a.pos.z-pos.z) > 80 || !CheckSight(a)) continue;
            let foe = VrkP6Foe(a);
            foe.noRaise = true;
            // The normal damage/death path updates the live arena and spell tally.
            a.DamageMobj(self, lighter, a.health+10000, 'VrkEmber', DMG_THRUSTLESS);
            if (a.health <= 0) kills++;
        }
    }
    void StartFlames()
    {
        for (int i = 0; i < 7; i++)
        {
            double radius = i == 0 ? 0 : 135;
            double theta = (i-1)*60;
            let flame = VrkParliamentFlame(Spawn("VrkParliamentFlame", pos+(cos(theta)*radius, sin(theta)*radius, 0)));
            if (flame == null) continue;
            flame.SetZ(flame.floorz+2);
            // Never draw a flame through the gallery floor, a pit or a wall.
            if (abs(flame.pos.z-pos.z) > 80 || !CheckSight(flame)) { flame.Destroy(); continue; }
            flame.fuel = self;
        }
    }
    override void Tick()
    {
        Super.Tick();
        if (bDestroyed || phase == 0 || !Playable()) return;
        if (!spokeLighting) spokeLighting = VrkParliamentFire.Say(station >= 5 ? "$P8_FIRE_DOOR" : "$P8_FIRE_LIGHT");
        if (kills >= 2 && !spokeClear) spokeClear = VrkParliamentFire.Say("$P8_FIRE_CLEAR");
        if (phase == 3) return;
        age++;
        if (phase == 1)
        {
            bBright = (age/5)%2 == 0;
            if (age%7 == 0)
                for (int i = 0; i < 8; i++) A_SpawnParticle(0xFFA84A, SPF_FULLBRIGHT, 18, 3, 0, cos(i*45)*42, sin(i*45)*42, 24, 0, 0, 0.3);
            if (age >= WARN_TICS) { phase = 2; age = 0; bBright = true; bShootable = false; StartFlames(); }
            return;
        }
        if (age%7 == 1) BurnCrowd();
        if (age >= BURN_TICS)
        {
            phase = 3; bBright = false;
            A_SetRenderStyle(0.45, STYLE_Translucent);
            Console.PrintfEx(PRINT_NONOTIFY, "VRKPARLIAMENTFIRE spent station=%d kills=%d", station, kills);
        }
    }
}

// Reuse the game's drawn Ember fire without the unrestricted burn-patch damage.
class VrkParliamentFlame : Actor
{
    VrkParliamentKindling fuel;
    Default
    {
        Radius 1; Height 24; Scale 0.9; Alpha 0.9; RenderStyle "Add";
        +NOBLOCKMAP +NOGRAVITY +FORCEXYBILLBOARD +BRIGHT
        -SOLID -SHOOTABLE
    }
    States { Spawn: DPBN ABCD 4 Bright; Loop; }
    override void Tick()
    {
        Super.Tick();
        if (fuel == null || fuel.phase != 2) Destroy();
    }
}

class VrkParliamentFire : EventHandler
{
    Array<VrkParliamentKindling> stations;
    VrkParliamentKindling nearFuel;
    bool warning, burning;
    bool committeeSaid, chargesSaid, hintSaid;
    int warningTics;

    static bool Say(String key)
    {
        let h = VrkHandler.Get();
        if (h == null || !VrkParliamentKindling.Playable() || h.NarBusy() || h.VoiceBusy()
            || h.narQueue.Size() > 0 || h.vbarkCooldown > 0) return false;
        h.VranSay(key); h.vbarkCooldown = 210;
        return true;
    }

    void Place(int id, Vector3 at)
    {
        VrkParliamentKindling fuel = null;
        let it = ThinkerIterator.Create("VrkParliamentKindling");
        for (int i = 0; i < 32; i++)
        {
            let found = VrkParliamentKindling(it.Next()); if (found == null) break;
            if (found.station == id) { fuel = found; break; }
        }
        if (fuel == null)
        {
            fuel = VrkParliamentKindling(Actor.Spawn("VrkParliamentKindling", at));
            if (fuel == null) return;
            fuel.station = id; fuel.SetZ(fuel.floorz);
            if (abs(fuel.pos.z-at.z) > 8 || fuel.ceilingz-fuel.pos.z < fuel.height)
            {
                Console.PrintfEx(PRINT_NONOTIFY, "VRKPARLIAMENTFIRE skipped invalid station=%d", id);
                fuel.Destroy(); return;
            }
        }
        stations.Push(fuel);
    }
    override void WorldLoaded(WorldEvent e)
    {
        stations.Clear(); nearFuel = null; warning = false; burning = false;
        if (!(level.MapName ~== "MAP08")) return;
        // Outer bench floors are 48 units high. Gallery floor is 176. These
        // avoid stairs, spike pits, the centre aisle and the exit doors.
        Place(1, (208, 520, 48)); Place(2, (816, 640, 48));
        Place(3, (208, 1000, 48)); Place(4, (816, 1000, 48));
        Place(5, (260, 1520, 176)); Place(6, (740, 1520, 176));
    }
    VrkParliamentKindling Nearest(Actor p)
    {
        if (p == null || p.health <= 0 || !VrkParliamentKindling.Playable()) return null;
        VrkParliamentKindling best = null; double range = 112;
        for (int i = 0; i < stations.Size() && i < 8; i++)
        {
            let fuel = stations[i];
            if (fuel == null || fuel.phase != 0 || abs(fuel.pos.z-p.pos.z) > 64 || !p.CheckSight(fuel)) continue;
            double distance = p.Distance2D(fuel);
            if (distance >= range || abs(Actor.DeltaAngle(p.angle, p.AngleTo(fuel))) > 45) continue;
            best = fuel; range = distance;
        }
        return best;
    }
    override void WorldTick()
    {
        let p = players[0].mo;
        nearFuel = Nearest(p); warning = false; burning = false; warningTics = 0;
        if (p == null || p.health <= 0 || !VrkParliamentKindling.Playable()) return;
        let chapter = VrkP6Handler.Find();
        if (chapter != null && chapter.stage >= chapter.S_WHIP && chapter.stage <= chapter.S_BOSS3)
        {
            if (!committeeSaid) committeeSaid = Say("$P8_FIRE_COMMITTEE");
            else if (!chargesSaid && p.CountInv("VrkCorrectionCharge") == 3) chargesSaid = Say("$P8_CORRECTION_THREE");
            else if (!hintSaid && nearFuel != null) hintSaid = Say("$P8_FIRE_HINT");
        }
        for (int i = 0; i < stations.Size() && i < 8; i++)
        {
            let fuel = stations[i];
            if (fuel == null || p.Distance2D(fuel) > 700 || abs(p.pos.z-fuel.pos.z) > 96 || !p.CheckSight(fuel)) continue;
            if (fuel.phase == 1) { warning = true; warningTics = max(warningTics, VrkParliamentKindling.WARN_TICS-fuel.age); }
            if (fuel.phase == 2) burning = true;
        }
    }
    override bool InputProcess(InputEvent e)
    {
        if (nearFuel != null && e.Type == InputEvent.Type_KeyDown && e.KeyScan == 0x12)
        {
            EventHandler.SendNetworkEvent("vrk_parliament_ignite");
            return true;
        }
        return false;
    }
    override void NetworkProcess(ConsoleEvent e)
    {
        if (e.Name != "vrk_parliament_ignite" || e.Player != 0) return;
        let p = players[0].mo;
        let fuel = Nearest(p);
        if (fuel != null) fuel.Ignite(p);
    }
    override void RenderOverlay(RenderEvent e)
    {
        if (gamestate != GS_LEVEL || menuactive != Menu.Off) return;
        String text = "";
        if (warning) text = String.Format("IGNITING IN %.1fs | Nearby hostile guards will burn", warningTics/35.0);
        else if (burning) text = "FIRE ACTIVE | Lure the guards towards the burning crates";
        else if (nearFuel != null) text = "E: ignite crates | Ember or a shot also works | Clears nearby guards";
        if (text.Length() == 0) return;
        double scale = min(2.0, Screen.GetWidth()*0.88/max(1, SmallFont.StringWidth(text)));
        double width = SmallFont.StringWidth(text)*scale;
        Screen.DrawText(SmallFont, warning ? Font.CR_RED : Font.CR_GOLD, (Screen.GetWidth()-width)/2,
            VrkHudHandler.BarTop(Screen.GetHeight())-30*scale, text, DTA_ScaleX, scale, DTA_ScaleY, scale);
    }
}
