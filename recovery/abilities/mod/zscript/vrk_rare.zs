// Scarce podcast keepsakes. Powers are fictional interpretations of the objects.
class PowerVrkRareLift : Powerup
{
    double liftTop;
    Default { Powerup.Duration -18; Powerup.Color "00 00 00", 0.14; Inventory.Icon "RRGLA0"; }
    override void InitEffect()
    {
        Super.InitEffect();
        if (Owner != null) liftTop = Owner.floorz + 48;
    }
    override void DoEffect()
    {
        if (Owner == null || Owner.player == null || Owner.health <= 0) return;
        let h = VrkHandler.Get();
        if (h != null && h.SceneOpen()) return;
        if (Owner.waterlevel > 1) return;
        // No flight flags or collision changes: walls and locked doors still block.
        bool rise = (Owner.player.cmd.buttons & BT_JUMP) != 0;
        if (rise && Owner.pos.z < liftTop && Owner.pos.z + Owner.height + 4 < Owner.ceilingz)
            Owner.vel.z = min(2.0, liftTop - Owner.pos.z);
        else if (Owner.pos.z > Owner.floorz + 1)
            Owner.vel.z = min(Owner.vel.z, -1.0);
    }
    override void Travelled() { Destroy(); }
}

class PowerVrkRareCoffee : Powerup
{
    Default { Powerup.Duration -20; Inventory.Icon "RRCFA0"; }
    override double GetSpeedFactor() { return 1.30; }
    override void Travelled() { Destroy(); }
}

class PowerVrkRareTea : Powerup
{
    int healClock;
    Default { Powerup.Duration -20; Inventory.Icon "RRTEA0"; }
    override void DoEffect()
    {
        if (Owner == null || Owner.player == null || Owner.health <= 0) return;
        let h = VrkHandler.Get();
        if (h != null && h.SceneOpen()) return;
        if (++healClock >= 35)
        {
            healClock = 0;
            if (Owner.health < 100)
            {
                Owner.health++;
                Owner.player.health = Owner.health;
            }
        }
    }
    override void Travelled() { Destroy(); }
}

class VrkRarePickup : PowerupGiver
{
    Default
    {
        Radius 16; Height 20; Scale 0.7;
        +INVENTORY.AUTOACTIVATE
        +INVENTORY.ALWAYSPICKUP
        -INVENTORY.INVBAR
        -COUNTITEM
        Inventory.PickupSound "";
        +FORCEXYBILLBOARD
    }
}
class VrkRareShades : VrkRarePickup
{
    Default
    {
        Powerup.Type "PowerVrkRareLift";
        Inventory.PickupMessage "RARE: Aviator shades. Levitate for 18s: hold Jump to rise, release to settle.";
        Tag "Rare aviator shades";
    }
    States { Spawn: RRGL A -1 Bright; Stop; }
}
class VrkRareCoffee : VrkRarePickup
{
    Default
    {
        Powerup.Type "PowerVrkRareCoffee";
        Inventory.PickupMessage "RARE: French-press coffee. Move 30% faster for 20s.";
        Tag "Rare French-press coffee";
    }
    States { Spawn: RRCF A -1 Bright; Stop; }
}
class VrkRareTea : VrkRarePickup
{
    Default
    {
        Powerup.Type "PowerVrkRareTea";
        Inventory.PickupMessage "RARE: Reviving tea. Recover one health each second for 20s, up to 100.";
        Tag "Rare reviving tea";
    }
    States { Spawn: RRTE A -1 Bright; Stop; }
}

class VrkRareHandler : EventHandler
{
    bool placed;
    override void WorldLoaded(WorldEvent e)
    {
        if (e.IsSaveGame) return;
        placed = false;
    }
    override void WorldTick()
    {
        if (placed || level.maptime < 3) return;
        placed = true;
        // Existing snack positions are walkable. Ordinary snacks remain in place.
        Actor item;
        if (level.MapName ~== "MAP02") item = Actor.Spawn("VrkRareCoffee", (70,1370,0));
        else if (level.MapName ~== "MAP03") item = Actor.Spawn("VrkRareTea", (-400,300,0));
        else if (level.MapName ~== "MAP06") item = Actor.Spawn("VrkRareShades", (80,1800,0));
        if (item != null)
        {
            item.SetZ(item.floorz);
            Console.PrintfEx(PRINT_NONOTIFY, "VRKRARE placed %s on %s at %.0f %.0f", item.GetClassName(), level.MapName, item.pos.x, item.pos.y);
        }
    }
    override void NetworkProcess(ConsoleEvent e)
    {
        if (e.Name != "vrkrare_probe" || e.Player < 0 || e.Player >= MAXPLAYERS || !playeringame[e.Player]) return;
        let p = players[e.Player].mo;
        if (p == null) return;
        let lift = Powerup(p.FindInventory("PowerVrkRareLift"));
        let coffee = Powerup(p.FindInventory("PowerVrkRareCoffee"));
        let tea = Powerup(p.FindInventory("PowerVrkRareTea"));
        Console.PrintfEx(PRINT_NONOTIFY, "VRKRARE probe map=%s health=%d x=%.1f y=%.1f z=%.1f floor=%.1f lift=%d coffee=%d tea=%d",
            level.MapName,p.health,p.pos.x,p.pos.y,p.pos.z,p.floorz,
            lift != null ? lift.EffectTics : 0,coffee != null ? coffee.EffectTics : 0,tea != null ? tea.EffectTics : 0);
    }
    override void RenderOverlay(RenderEvent e)
    {
        if (gamestate != GS_LEVEL || automapactive || !playeringame[consoleplayer]) return;
        let h = VrkHandler.Get();
        if (h != null && h.SceneOpen()) return;
        let p = players[consoleplayer].mo;
        if (p == null || p.health <= 0) return;
        Font f = VrkHudHandler.TFont();
        double scale = max(1.0, floor(Screen.GetHeight()/480.0));
        double y = Screen.GetHeight() * 0.61;
        static const String powers[] = { "PowerVrkRareLift", "PowerVrkRareCoffee", "PowerVrkRareTea" };
        static const String labels[] = { "LEVITATION | hold Jump", "COFFEE | +30% speed", "TEA | +1 health/s" };
        for (int i = 0; i < 3; i++)
        {
            let power = Powerup(p.FindInventory((Class<Inventory>)(powers[i])));
            if (power == null) continue;
            String text = String.Format("%s | %ds", labels[i], (power.EffectTics+34)/35);
            double sc = min(scale, Screen.GetWidth()*.70/max(1,f.StringWidth(text)));
            Screen.Dim(0x121516, 0.86, 12, int(y)-4, int(f.StringWidth(text)*sc)+16, int(f.GetHeight()*sc)+8);
            Screen.DrawText(f, Font.CR_UNTRANSLATED, 20, y, text,
                DTA_ScaleX, sc, DTA_ScaleY, sc, DTA_Color, Color(255,245,216,140));
            y += f.GetHeight()*sc + 12;
        }
    }
}
