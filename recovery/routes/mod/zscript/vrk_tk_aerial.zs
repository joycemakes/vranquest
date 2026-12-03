// Only a successful Telekinesis attempt provokes this magical counterattack.
class VrkTKAerialRetaliation : Actor
{
    VrkP6Wizard wizard;
    Actor caster;
    int age, modeAtStart, resumeTics;
    State resumeState;
    bool oldGravity, restored;
    Vector3 aimedAt;
    Default { +NOINTERACTION +NOGRAVITY +INVISIBLE }
    States { Spawn: TNT1 A -1; Stop; }
    static bool Active(Actor a)
    {
        let it=ThinkerIterator.Create("VrkTKAerialRetaliation");
        for (int i=0;i<16;i++) { let r=VrkTKAerialRetaliation(it.Next()); if (r == null) break; if (r.wizard==a) return true; }
        return false;
    }
    static bool Trigger(Actor a,Actor p)
    {
        let w=VrkP6Wizard(a);
        if (w == null || (w.mode!=1 && w.mode!=2) || Active(a)) return false;
        let r=VrkTKAerialRetaliation(Actor.Spawn("VrkTKAerialRetaliation",w.pos));
        if (r == null) return false;
        r.wizard=w; r.caster=p; r.modeAtStart=w.mode;
        r.oldGravity=w.bNoGravity; r.resumeState=w.CurState; r.resumeTics=w.tics;
        r.aimedAt=p.pos+(0,0,p.height*.5);
        w.bNoGravity=true; w.vel=(0,0,0); w.tics=-1;
        let h=VrkDPHandler.Get(); if (h != null) h.Announce("The wizard breaks your grip! Move aside or take cover before his volley.",105,false);
        Console.PrintfEx(PRINT_NONOTIFY,"VRKTKAIR triggered mode=%d z=%.1f floor=%.1f",w.mode,w.pos.z,w.floorz);
        return true;
    }
    void Restore()
    {
        if (restored || wizard == null) return;
        restored=true;
        wizard.bNoGravity=oldGravity;
        wizard.vel=(0,0,min(0.0,wizard.vel.z));
        if (wizard.health>0 && wizard.mode==modeAtStart && wizard.CurState==resumeState) wizard.tics=resumeTics<0 ? -1 : max(1,resumeTics);
        Console.PrintfEx(PRINT_NONOTIFY,"VRKTKAIR recovered mode=%d z=%.1f floor=%.1f nogravity=%d",wizard.mode,wizard.pos.z,wizard.floorz,wizard.bNoGravity);
    }
    override void OnDestroy() { Restore(); Super.OnDestroy(); }
    void Volley()
    {
        if (wizard == null || caster == null || !wizard.CheckSight(caster)) { Console.PrintfEx(PRINT_NONOTIFY,"VRKTKAIR volley blocked by cover"); return; }
        Vector3 from=wizard.pos+(0,0,wizard.height*.7),delta=aimedAt-from;
        double distance=max(1.0,delta.xy.Length());
        for (int i=0;i<3;i++)
        {
            let shot=wizard.SpawnMissileAngle("VrkP6DarkBolt",atan2(delta.y,delta.x)+(i-1)*10,0);
            if (shot != null) { shot.SetZ(from.z); shot.vel.z=delta.z/max(1.0,distance/shot.Speed); }
        }
        Console.PrintfEx(PRINT_NONOTIFY,"VRKTKAIR volley at original aim");
    }
    override void Tick()
    {
        if (wizard == null || wizard.health<=0 || caster == null || caster.health<=0 || wizard.mode!=modeAtStart || wizard.bInvulnerable) { Destroy(); return; }
        let h=VrkHandler.Get(); if (h != null && (h.SceneOpen() || h.koKind!=0)) { Destroy(); return; }
        if (isFrozen()) return;
        if (wizard.CurState!=resumeState) { resumeState=wizard.CurState; resumeTics=wizard.tics; }
        wizard.tics=-1; wizard.vel=(0,0,0); age++;
        double oldZ=wizard.pos.z;
        if (age>14 && age<70)
        {
            double top=min(wizard.floorz+72,wizard.ceilingz-wizard.height-8);
            if (top>wizard.floorz) wizard.SetZ(min(top,wizard.pos.z+3));
        }
        else if (age>=70) wizard.SetZ(max(wizard.floorz,wizard.pos.z-4));
        if (!wizard.TestMobjLocation()) wizard.SetZ(oldZ);
        wizard.A_Face(caster,6);
        if (age%7==0) for (int i=0;i<6;i++) wizard.A_SpawnParticle(0xBB77FF,SPF_FULLBRIGHT,18,4,0,cos(i*60+age*5)*28,sin(i*60+age*5)*28,8,0,0,0.5);
        if (age==42) Volley();
        if (age>=105) Destroy();
    }
}

// Explicit developer-arena fixture. Actual player fire is required to trigger the response.
class VrkTKAerialTest : EventHandler
{
    Actor subject;
    int watchTics, kind;
    double startZ;
    bool acquired;
    override void NetworkProcess(ConsoleEvent e)
    {
        let cv=CVar.FindCVar("tk_test");
        if (e.Name!="vrktk_boss_test" || e.Player!=0 || !(level.MapName ~== "DPARENA") || cv==null || cv.GetInt()<=0) return;
        let p=players[0].mo; if (p==null) return;
        let blocked=CVar.FindCVar("vrk_awards_blocked"); if (blocked!=null) blocked.SetInt(1);
        let h=VrkHandler.Get();
        if (h!=null && h.SceneOpen()) h.EndScene();
        let arena=h!=null && h.ext!=null ? VrkDPArenaChapter(h.ext.chapter) : null;
        if (arena!=null && arena.horde!=null) { arena.horde.StopAll(); arena.horde=null; }
        if (subject!=null) subject.Destroy();
        kind=clamp(e.Args[0],1,2); acquired=false; watchTics=350;
        Class<Actor> cls=kind==1 ? "VrkT6ChiefSub" : "VrkP6Wizard";
        subject=Actor.Spawn(cls,p.pos+(cos(p.angle)*240,sin(p.angle)*240,0));
        if (subject==null) return;
        subject.SetZ(subject.floorz); subject.Speed=0; subject.target=p; startZ=subject.floorz;
        let chief=VrkT6ChiefSub(subject); if (chief!=null) { chief.coolA=9999; chief.coolB=9999; chief.SetStateLabel("See"); }
        let w=VrkP6Wizard(subject); if (w!=null) { w.Wake(1,1800); w.boltWait=9999; w.beamWait=9999; w.shoutWait=9999; w.rainWait=9999; }
        VrkSpells.Grant(p,"word",true); p.GiveInventory("VrkFocus",100);
        Console.PrintfEx(PRINT_NONOTIFY,"VRKTKAIR fixture kind=%d idleZ=%.1f nogravity=%d",kind,subject.pos.z,subject.bNoGravity);
    }
    override void WorldTick()
    {
        if (watchTics<=0 || subject==null) return;
        let p=players[0].mo; if (p==null) return;
        watchTics--;
        if (watchTics==340 && kind==2) { let w=VrkP6Wizard(subject); w.Wake(1,1800); w.boltWait=9999; w.beamWait=9999; w.shoutWait=9999; w.rainWait=9999; }
        let grip=VrkTKGrip.ForCaster(p);
        bool air=VrkTKAerialRetaliation.Active(subject);
        if (grip!=null || air) acquired=true;
        if (!acquired) { p.angle=p.AngleTo(subject); p.pitch=0; }
        else if (kind==1 && grip!=null && grip.phase==0) p.pitch=-25;
        if (watchTics%35==0) Console.PrintfEx(PRINT_NONOTIFY,"VRKTKAIR diagnostic eligible=%d shoot=%d dormant=%d monster=%d friendly=%d focus=%d",VrkTKGrip.Eligible(subject),subject.bShootable,subject.bDormant,subject.bIsMonster,subject.bFriendly,p.CountInv("VrkFocus"));
        if (watchTics%35==0) Console.PrintfEx(PRINT_NONOTIFY,"VRKTKAIR probe kind=%d acquired=%d z=%.1f floor=%.1f nogravity=%d grip=%d air=%d tics=%d",kind,acquired,subject.pos.z,subject.floorz,subject.bNoGravity,grip!=null,air,subject.tics);
    }
}
