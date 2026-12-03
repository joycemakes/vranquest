// Short impact feedback and a single bounded weather source around the player.
class VrkAtmosphere : EventHandler
{
    int nextShake;
    ui int savedShake, savedRain;
    ui bool settingsSeen;
    override void UiTick()
    {
        let shake=CVar.FindCVar("vrk_impactshake"); let rain=CVar.FindCVar("vrk_rain");
        if (shake==null || rain==null) return;
        int motion=clamp(shake.GetInt(),0,2), wet=rain.GetBool() ? 1 : 0;
        if (!settingsSeen || motion!=savedShake) Console.PrintfEx(PRINT_NONOTIFY,"VRKPERSIST vrk_impactshake=%d",motion);
        if (!settingsSeen || wet!=savedRain) Console.PrintfEx(PRINT_NONOTIFY,"VRKPERSIST vrk_rain=%d",wet);
        settingsSeen=true; savedShake=motion; savedRain=wet;
    }
    static bool Quiet()
    {
        let h=VrkHandler.Get();
        return gamestate!=GS_LEVEL || menuactive!=Menu.Off || level.isFrozen()
            || (h!=null && (h.SceneOpen() || h.koKind!=0));
    }
    static void Impact(Actor at,int strength,int duration)
    {
        let cv=CVar.FindCVar("vrk_impactshake");
        int setting=cv!=null ? clamp(cv.GetInt(),0,2) : 2;
        let p=players[0].mo;
        if (setting==0 || at==null || p==null || p.health<=0 || Quiet() || p.Distance2D(at)>520) return;
        let h=VrkAtmosphere(EventHandler.Find("VrkAtmosphere"));
        if (h==null || level.maptime<h.nextShake) return;
        h.nextShake=level.maptime+12;
        double amount=min(1.0,max(0.2,strength*0.2))*(setting==1 ? 0.45 : 1.0);
        p.A_QuakeEx(amount,amount,amount*0.35,clamp(duration,3,8),0,64,"",QF_SCALEDOWN);
    }
    override void WorldLoaded(WorldEvent e) { nextShake=0; }
    override void WorldThingDamaged(WorldEvent e)
    {
        if (e.Thing==players[0].mo && e.Damage>=8 && e.DamageType!='VrkBeam') Impact(e.Thing,2,5);
    }
    override void WorldTick()
    {
        let cv=CVar.FindCVar("vrk_rain");
        if ((cv!=null && !cv.GetBool()) || Quiet() || level.maptime%2!=0) return;
        if (!(level.MapName~=="MAP01" || level.MapName~=="MAP05" || level.MapName~=="MAP06"
            || level.MapName~=="MAP09" || level.MapName~=="MAP10")) return;
        let p=players[0].mo; if (p==null || p.health<=0 || p.CurSector==null || p.CurSector.GetTexture(Sector.ceiling)!=skyflatnum) return;
        int live=0; let it=ThinkerIterator.Create("VrkRainDrop");
        while (live<96 && it.Next()!=null) live++;
        for (int i=0;i<3 && live<96;i++)
        {
            Vector2 xy=p.pos.xy+(frandom(-384,384),frandom(-384,384));
            let s=level.PointInSector(xy);
            if (s==null || s.GetTexture(Sector.ceiling)!=skyflatnum) continue;
            double floor=s.floorplane.ZAtPoint(xy),top=min(s.ceilingplane.ZAtPoint(xy)-8,p.pos.z+320);
            if (top<=floor+24) continue;
            let d=VrkRainDrop(Actor.Spawn("VrkRainDrop",(xy,frandom(max(floor+24,top-160),top))));
            if (d!=null) { d.floorAt=floor; d.vel=(1.0,0,-18); live++; }
        }
    }
}
