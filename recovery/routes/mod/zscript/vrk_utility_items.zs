// Three scarce utility items. Ordinary Inventory persists between chapters.
class VrkBackstagePass : Inventory
{
    Default
    {
        Radius 12; Height 16; Scale 0.8; Inventory.MaxAmount 1;
        Inventory.Icon "BKPSA0"; Inventory.PickupSound ""; Inventory.UseSound "";
        Inventory.PickupMessage "Backstage pass: kept in ITEMS. Show it during a guard conversation.";
        Tag "Backstage pass";
        +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE +INVENTORY.UNCLEARABLE
        -INVENTORY.INVBAR -COUNTITEM +FORCEXYBILLBOARD
    }
    States { Spawn: BKPS A -1 Bright; Stop; }
}
class PowerVrkInsulated : Powerup
{
    Default { Powerup.Duration -20; Inventory.Icon "INSGA0"; }
    override void Travelled() { Destroy(); }
}
class VrkInsulatedGloves : PowerupGiver
{
    Default
    {
        Radius 12; Height 16; Scale 0.8;
        Powerup.Type "PowerVrkInsulated";
        Inventory.PickupSound ""; Inventory.UseSound ""; Inventory.Icon "INSGA0";
        Inventory.PickupMessage "Insulated gloves: lightning costs 1 health per second for 20s. Focus cost is unchanged.";
        Tag "Insulated gloves";
        +INVENTORY.AUTOACTIVATE +INVENTORY.ALWAYSPICKUP
        -INVENTORY.INVBAR -COUNTITEM +FORCEXYBILLBOARD
    }
    States { Spawn: INSG A -1 Bright; Stop; }
}
class VrkPocketDecoy : Inventory
{
    Default
    {
        Radius 12; Height 16; Scale 0.8; Inventory.MaxAmount 1;
        Inventory.Icon "DCRDA0"; Inventory.PickupSound ""; Inventory.UseSound "";
        Inventory.PickupMessage "Pocket decoy: [ and ] select inventory, Enter deploys. Distracts nearby ordinary enemies for 12s.";
        Tag "Pocket decoy";
        +INVENTORY.INVBAR -COUNTITEM +FORCEXYBILLBOARD
    }
    States { Spawn: DCRD A -1 Bright; Stop; }
    override bool Use(bool pickup)
    {
        let p=Owner;
        if (p == null || p.player == null || p.health<=0) return false;
        let h=VrkHandler.Get(); if (h != null && (h.SceneOpen() || h.koKind!=0)) return false;
        let it=ThinkerIterator.Create("VrkDecoyLure");
        for (int i=0;i<32;i++) { let old=VrkDecoyLure(it.Next()); if (old == null) break; if (old.caster==p) return false; }
        let lure=VrkDecoyLure(Actor.Spawn("VrkDecoyLure",p.pos+(cos(p.angle)*48,sin(p.angle)*48,0)));
        if (lure == null) return false;
        lure.SetZ(lure.floorz);
        if (abs(lure.pos.z-p.pos.z)>24 || !lure.TestMobjLocation() || !p.CheckSight(lure)) { lure.Destroy(); return false; }
        lure.caster=p; lure.life=420;
        Console.PrintfEx(PRINT_NONOTIFY,"VRKITEM decoy deployed life=420");
        return true;
    }
}
class VrkDecoyLure : Actor
{
    Actor caster;
    int life, age;
    Array<Actor> drawn, oldTargets;
    Default
    {
        Radius 8; Height 20; Scale 0.9; Health 1;
        +SHOOTABLE +INVULNERABLE +NOBLOOD +FORCEXYBILLBOARD
        -SOLID -COUNTKILL
        Tag "Pocket decoy";
    }
    States { Spawn: DCRD A -1 Bright; Stop; }
    static bool Eligible(Actor a)
    {
        if (!VrkSpells.IsFoe(a) || VrkSpells.IsBoss(a) || a.bDormant || a.bInvulnerable || VrkTKGrip.Held(a)) return false;
        if (!(a is "VrkFoe") && !(a is "VrkCrowd")) return false;
        if (a is "VrkDutyManager" || a is "VrkP5Editor" || a is "VrkP6Speaker" || a is "VrkP6PM") return false;
        let crowd=VrkCrowd(a); if (crowd != null && crowd.flatTics>0) return false;
        let parliament=VrkP6Foe(a); if (parliament != null && (parliament.frozenTics>0 || parliament.turnedTics!=0)) return false;
        let st=VrkDPStatus(a.FindInventory("VrkDPStatus"));
        return st == null || (st.frozen<=0 && st.stun<=0 && st.turned==0);
    }
    void RestoreTargets()
    {
        int restored=0;
        for (int i=0;i<drawn.Size() && i<32;i++)
        {
            let a=drawn[i]; if (a == null || a.health<=0 || a.target!=self || a.bFriendly) continue;
            let old=oldTargets[i];
            a.target=old != null && old.health>0 && old.bShootable ? old : (caster != null && caster.health>0 ? caster : null);
            restored++;
        }
        Console.PrintfEx(PRINT_NONOTIFY,"VRKITEM decoy expired restored=%d",restored);
        drawn.Clear(); oldTargets.Clear();
    }
    void Release() { RestoreTargets(); Destroy(); }
    override void OnDestroy() { if (drawn.Size()>0) RestoreTargets(); Super.OnDestroy(); }
    override void Tick()
    {
        if (caster == null || caster.health<=0 || --life<=0) { Release(); return; }
        let h=VrkHandler.Get(); if (h != null && (h.SceneOpen() || h.koKind!=0)) { Release(); return; }
        Super.Tick();
        if (++age%7) return;
        for (int i=0;i<drawn.Size() && i<32;i++)
        {
            let a=drawn[i]; if (Eligible(a) && Distance2D(a)<640) a.target=self;
        }
        let it=BlockThingsIterator.Create(self,512);
        for (int n=0;n<256 && drawn.Size()<32 && it.Next();n++)
        {
            let a=it.thing;
            if (!Eligible(a) || Distance2D(a)>512 || !a.CheckSight(self) || drawn.Find(a)<drawn.Size()) continue;
            if (a.target != null && a.target.player == null) continue;
            drawn.Push(a); oldTargets.Push(a.target); a.target=self; a.SetStateLabel("See");
            Console.PrintfEx(PRINT_NONOTIFY,"VRKITEM decoy lured %s",a.GetClassName());
        }
        for (int i=0;i<4;i++) A_SpawnParticle(0x67D7EF,SPF_FULLBRIGHT,14,3,0,cos(i*90+age*4)*14,sin(i*90+age*4)*14,18,0,0,0.4);
    }
}
class VrkUtilityItems : EventHandler
{
    bool placed;
    override void WorldLoaded(WorldEvent e) { if (!e.IsSaveGame) placed=false; }
    override void WorldUnloaded(WorldEvent e)
    {
        let it=ThinkerIterator.Create("VrkDecoyLure");
        for (int i=0;i<32;i++) { let lure=VrkDecoyLure(it.Next()); if (lure == null) break; lure.Release(); }
    }
    override void WorldTick()
    {
        if (placed || level.maptime<3) return;
        placed=true;
        Actor item;
        if (level.MapName ~== "MAP05") item=Actor.Spawn("VrkBackstagePass",(1200,320,0));
        else if (level.MapName ~== "MAP06") item=Actor.Spawn("VrkPocketDecoy",(80,1600,8));
        else if (level.MapName ~== "MAP09") item=Actor.Spawn("VrkInsulatedGloves",(196,560,0));
        if (item == null) return;
        item.SetZ(item.floorz);
        if (!item.TestMobjLocation()) { Console.PrintfEx(PRINT_NONOTIFY,"VRKITEM placement blocked %s",item.GetClassName()); item.Destroy(); return; }
        Console.PrintfEx(PRINT_NONOTIFY,"VRKITEM placed %s xyz=%.0f,%.0f,%.0f",item.GetClassName(),item.pos.x,item.pos.y,item.pos.z);
    }
    override void NetworkProcess(ConsoleEvent e)
    {
        if (e.Name!="vrkitem_probe" || e.Player!=0) return;
        let p=players[0].mo; if (p == null) return;
        let gloves=Powerup(p.FindInventory("PowerVrkInsulated"));
        let beam=p.player != null ? VrkSpellBeam(p.player.ReadyWeapon) : null;
        Console.PrintfEx(PRINT_NONOTIFY,"VRKITEM probe pass=%d decoy=%d insulated=%d health=%d held=%d",p.FindInventory("VrkBackstagePass")!=null,p.FindInventory("VrkPocketDecoy")!=null,gloves != null ? gloves.EffectTics : 0,p.health,beam != null ? beam.held : 0);
    }
    override void RenderOverlay(RenderEvent e)
    {
        if (gamestate!=GS_LEVEL || menuactive!=Menu.Off) return;
        let p=players[consoleplayer].mo; if (p == null || p.health<=0) return;
        let h=VrkHandler.Get(); if (h != null && h.SceneOpen()) return;
        let power=Powerup(p.FindInventory("PowerVrkInsulated"));
        String label="";
        if (power != null) label=String.Format("INSULATED | lightning: 1 health/s | %ds",(power.EffectTics+34)/35);
        else if (p.FindInventory("VrkPocketDecoy") != null) label="POCKET DECOY | [ / ] select | Enter deploy";
        if (label.Length()==0) return;
        double scale=min(2.0,Screen.GetWidth()*.8/max(1,SmallFont.StringWidth(label)));
        Screen.DrawText(SmallFont,Font.CR_GOLD,16,Screen.GetHeight()*.56,label,DTA_ScaleX,scale,DTA_ScaleY,scale);
    }
}
