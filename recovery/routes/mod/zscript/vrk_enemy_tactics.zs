// Readable special moves for existing ordinary enemies. No new arena occupants or loot.
class VrkEnemyTacticsState : Inventory
{
    int nextAt, flankUntil, turn;
    double side;
    Vector2 aimedAt;
    Actor bomb;
    Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE }
    static VrkEnemyTacticsState Of(Actor a)
    {
        let s = VrkEnemyTacticsState(a.FindInventory("VrkEnemyTacticsState"));
        if (s == null)
        {
            a.GiveInventory("VrkEnemyTacticsState",1);
            s = VrkEnemyTacticsState(a.FindInventory("VrkEnemyTacticsState"));
        }
        return s;
    }
}

class VrkEnemyTactics play
{
    static bool CanAct(Actor a)
    {
        if (a == null || a.health <= 0 || a.bFriendly || a.bBoss || VrkTKGrip.Held(a)) return false;
        let parliament = VrkP6Foe(a);
        if (parliament != null && (parliament.frozenTics > 0 || parliament.turnedTics != 0)) return false;
        let status = VrkDPStatus(a.FindInventory("VrkDPStatus"));
        if (status != null && (status.stun > 0 || status.frozen > 0 || status.turned != 0)) return false;
        let h = VrkHandler.Get();
        return h == null || (!h.SceneOpen() && h.koKind == 0);
    }
    static void Warn(Actor a,int kind,int time)
    {
        let icon = VrkEnemyWarning(Actor.Spawn("VrkEnemyWarning",a.pos+(0,0,a.height+12)));
        if (icon != null) { icon.master=a; icon.frame=kind; icon.life=time; }
    }
    static bool Step(Actor a,int mode)
    {
        if (!CanAct(a)) return a == null || !a.bFriendly;
        if (a.target == null || a.target.player == null || a.target.health <= 0) return false;
        let s = VrkEnemyTacticsState.Of(a);
        if (s == null) return false;
        double dist = a.Distance2D(a.target);
        int skill = VrkB9Balance.SkillNow();
        if (mode == 1 && s.flankUntil > level.maptime && dist > 80 && dist < 520 && a.CheckSight(a.target))
        {
            double angle = a.AngleTo(a.target)+s.side;
            Vector2 move = (cos(angle),sin(angle))*(2.0+skill*.15);
            if (!a.TryMove(a.pos.xy+move,false)) s.flankUntil=0;
            return s.flankUntil > level.maptime;
        }
        if (level.maptime < s.nextAt || !a.CheckSight(a.target)) return false;
        if (mode == 1 && dist > 100 && dist < 520)
        {
            s.side = (int(a.pos.x+a.pos.y)&1) == 0 ? 70 : -70;
            s.flankUntil=level.maptime+70;
            s.nextAt=level.maptime+280-skill*20;
            Warn(a,0,70);
            Console.PrintfEx(PRINT_NONOTIFY,"VRKTACTIC flank %s",a.GetClassName());
            return true;
        }
        if (mode == 2 && dist >= 120 && dist <= 300 && a.pos.z <= a.floorz+1)
        {
            s.aimedAt=a.target.pos.xy;
            s.nextAt=level.maptime+350-skill*25;
            Warn(a,1,28);
            a.SetStateLabel("TacticsJump");
            Console.PrintfEx(PRINT_NONOTIFY,"VRKTACTIC jump warning %s",a.GetClassName());
            return true;
        }
        if (mode == 3 && dist > 96 && dist < 520 && (s.bomb == null || s.bomb.bDestroyed))
        {
            s.aimedAt=a.target.pos.xy;
            s.nextAt=level.maptime+350-skill*25;
            s.turn++;
            bool plant = (s.turn%2)==0;
            Warn(a,plant ? 2 : 3,28);
            if (plant) a.SetStateLabel("TacticsPlant");
            else a.SetStateLabel("TacticsThrow");
            Console.PrintfEx(PRINT_NONOTIFY,"VRKTACTIC %s warning %s",plant ? "plant" : "throw",a.GetClassName());
            return true;
        }
        return false;
    }
    static void Jump(Actor a)
    {
        if (!CanAct(a)) return;
        let s=VrkEnemyTacticsState.Of(a);
        Vector2 delta=s.aimedAt-a.pos.xy;
        if (delta.Length()<8) return;
        a.vel.xy=delta.Unit()*min(6.0,delta.Length()/28.0);
        a.vel.z=7;
        Console.PrintfEx(PRINT_NONOTIFY,"VRKTACTIC jump launch %s",a.GetClassName());
    }
    static void Parcel(Actor a,bool thrown)
    {
        if (!CanAct(a)) return;
        let s=VrkEnemyTacticsState.Of(a);
        if (s.bomb != null && !s.bomb.bDestroyed) return;
        let bomb=VrkEnemyParcel(Actor.Spawn("VrkEnemyParcel",a.pos+(0,0,thrown ? 36 : 4)));
        if (bomb == null) return;
        bomb.target=a;
        bomb.fuse=140-VrkB9Balance.SkillNow()*7;
        if (thrown)
        {
            Vector2 delta=s.aimedAt-a.pos.xy;
            if (delta.Length()>1) bomb.vel.xy=delta.Unit()*min(6.0,delta.Length()/35.0);
            bomb.vel.z=5;
        }
        s.bomb=bomb;
        Console.PrintfEx(PRINT_NONOTIFY,"VRKTACTIC parcel %s fuse=%d",thrown ? "thrown" : "planted",bomb.fuse);
    }
}

class VrkEnemyWarning : Actor
{
    int life;
    Default { +NOINTERACTION +NOGRAVITY +FORCEXYBILLBOARD Scale 0.65; }
    States
    {
    Spawn:
        EVTW A -1 Bright;
        Stop;
    }
    override void Tick()
    {
        if (master == null || master.health <= 0 || --life <= 0) { Destroy(); return; }
        SetOrigin(master.pos+(0,0,master.height+12),false);
    }
}

class VrkEnemyParcel : Actor
{
    int fuse;
    Default
    {
        Health 8; Radius 8; Height 12; Scale 0.65; Mass 80;
        +SHOOTABLE +NOBLOOD +DONTTHRUST
        -SOLID -COUNTKILL
        BounceType "Doom";
        BounceFactor 0.3;
        WallBounceFactor 0.3;
        Tag "Arcane charge: shoot to disarm";
    }
    States
    {
    Spawn:
        EVBM A -1 Bright;
        Stop;
    }
    override int DamageMobj(Actor inflictor,Actor source,int damage,Name mod,int flags,double angle)
    {
        if (damage>0) { Console.PrintfEx(PRINT_NONOTIFY,"VRKTACTIC parcel disarmed"); Destroy(); }
        return 0;
    }
    override void Tick()
    {
        if (target == null || target.health <= 0 || target.bFriendly) { Destroy(); return; }
        let h=VrkHandler.Get();
        if (h != null && (h.SceneOpen() || h.koKind != 0)) return;
        Super.Tick();
        if (bDestroyed) return;
        frame=(fuse/(fuse<35 ? 3 : 10))%2;
        if (--fuse>0) return;
        // Only players can be hurt. Walls block the blast and range has a falloff.
        for (int i=0;i<MAXPLAYERS;i++)
        {
            if (!playeringame[i]) continue;
            let p=players[i].mo;
            if (p == null || p.health<=0 || abs(p.pos.z-pos.z)>80 || !CheckSight(p)) continue;
            double dist=Distance2D(p);
            if (dist>=96) continue;
            int damage=max(1,int((12+VrkB9Balance.SkillNow()*2)*(1-dist/96)));
            p.DamageMobj(self,target,damage,'TacticsBomb');
        }
        for (int i=0;i<12;i++) A_SpawnParticle(0xFFB347,SPF_FULLBRIGHT,18,4,0,0,0,8,cos(i*30)*2,sin(i*30)*2,2);
        Console.PrintfEx(PRINT_NONOTIFY,"VRKTACTIC parcel burst");
        Destroy();
    }
}

class VrkEnemyTacticsTest : EventHandler
{
    Actor fixture;
    VrkEnemyParcel aimCharge;
    int aimTics;
    override void WorldTick()
    {
        if (aimTics <= 0 || !(level.MapName ~== "DPARENA")) return;
        aimTics--;
        let p=players[0].mo;
        if (p == null || p.player == null || aimCharge == null || aimCharge.bDestroyed) { aimTics=0; return; }
        p.angle=p.AngleTo(aimCharge);
        p.pitch=atan2(p.pos.z+p.player.viewheight-(aimCharge.pos.z+6),max(1.0,p.Distance2D(aimCharge)));
        p.vel=(0,0,0);
    }
    override void NetworkProcess(ConsoleEvent e)
    {
        if (e.Name != "vrktactics_test" || e.Player != 0 || !(level.MapName ~== "DPARENA")) return;
        let blocked=CVar.FindCVar("vrk_awards_blocked");
        if (blocked != null) blocked.SetInt(1);
        let p=players[0].mo;
        if (p == null) return;
        let h=VrkHandler.Get();
        let arena=h != null && h.ext != null ? VrkDPArenaChapter(h.ext.chapter) : null;
        if (arena != null && arena.horde != null) { arena.horde.StopAll(); arena.horde=null; }
        if (fixture != null) fixture.Destroy();
        int kind=clamp(e.Args[0],1,5);
        Class<Actor> cls=kind==1 ? "VrkT6Intern" : (kind==2 ? "VrkPQTranslator" : "VrkT6SubEditor");
        let a=Actor.Spawn(cls,p.pos+(cos(p.angle)*220,sin(p.angle)*220,0));
        if (a == null) return;
        a.SetZ(a.floorz);
        if (!a.TestMobjLocation()) { a.Destroy(); Console.PrintfEx(PRINT_NONOTIFY,"VRKTACTIC fixture blocked: choose clear floor"); return; }
        fixture=a;
        a.target=p;
        if (kind==5)
        {
            a.bDormant=true;
            aimCharge=VrkEnemyParcel(Actor.Spawn("VrkEnemyParcel",p.pos+(cos(p.angle)*96,sin(p.angle)*96,4)));
            if (aimCharge == null) return;
            aimCharge.SetZ(aimCharge.floorz+4);
            aimCharge.target=a; aimCharge.fuse=175; aimTics=175;
            p.GiveInventory("VrkPistol",1); p.GiveInventory("VrkBullets",20);
            p.A_SelectWeapon("VrkPistol",SWF_SELECTPRIORITY);
            Console.PrintfEx(PRINT_NONOTIFY,"VRKTACTIC fixture kind=5: aim held on charge, fire normally");
            return;
        }
        let s=VrkEnemyTacticsState.Of(a);
        s.nextAt=0;
        if (kind==4) s.turn=1;
        a.SetStateLabel("See");
        Console.PrintfEx(PRINT_NONOTIFY,"VRKTACTIC fixture kind=%d",kind);
    }
}
