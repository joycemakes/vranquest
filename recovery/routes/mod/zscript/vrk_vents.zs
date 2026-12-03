// Optional service ducts connect two positions on the same existing floor.
class VrkVentMouth : Actor
{
    int route, end;
    Vector3 landing;
    String destination;
    Default { Radius 1; Height 48; +NOGRAVITY +WALLSPRITE -SOLID }
    States
    {
    Spawn:
        VENT A -1;
        Stop;
    Marked:
        VENT A -1 Bright;
        Stop;
    }
}

class VrkVentRoutes : EventHandler
{
    Array<VrkVentMouth> mouths;
    VrkVentMouth nearVent, fromVent, toVent;
    PlayerPawn traveller;
    Vector3 entry;
    int elapsed, hp, cooldown, messageTics, previousButtons;
    bool crawling;
    String message;

    static bool RevealNearest(Actor p)
    {
        let h=VrkVentRoutes(EventHandler.Find("VrkVentRoutes"));
        if (h == null || p == null || h.mouths.Size()==0) return false;
        VrkVentMouth best=null; double dist=1e9;
        for (int i=0;i<h.mouths.Size() && i<8;i++)
        {
            let v=h.mouths[i]; if (v == null) continue;
            double d=p.Distance2D(v)+abs(p.pos.z-v.pos.z);
            if (d<dist) { best=v; dist=d; }
        }
        if (best == null) return false;
        best.SetStateLabel("Marked");
        String where=level.MapName ~== "MAP05" ? "Translation Pool: low on the west wall." : (level.MapName ~== "MAP06" ? "Archive floor: low on the west wall, near the lift end." : "Server floor: low on the south wall, by the front aisle.");
        h.Tell("Service vent marked. "..where); h.messageTics=245;
        Console.PrintfEx(PRINT_NONOTIFY,"VRKVENT guard revealed route=%d end=%d",best.route,best.end);
        return true;
    }
    bool Busy()
    {
        let h=VrkHandler.Get();
        return h == null || h.SceneOpen() || h.koKind != 0 || h.finishTimer > 0 || level.isFrozen();
    }
    void Mouth(int route,int end,Vector3 at,double facing,Vector3 landing,String destination)
    {
        VrkVentMouth mouth=null;
        let it=ThinkerIterator.Create("VrkVentMouth");
        for (int i=0;i<32;i++)
        {
            let found=VrkVentMouth(it.Next()); if (found == null) break;
            if (found.route==route && found.end==end) { mouth=found; break; }
        }
        if (mouth == null) mouth=VrkVentMouth(Actor.Spawn("VrkVentMouth",at));
        if (mouth == null) return;
        mouth.route=route; mouth.end=end; mouth.angle=facing; mouth.landing=landing; mouth.destination=destination;
        mouth.frame=0; mouths.Push(mouth);
    }
    override void WorldLoaded(WorldEvent e)
    {
        crawling=false; traveller=null; fromVent=null; toVent=null; nearVent=null;
        mouths.Clear(); cooldown=35; previousButtons=0;
        if (level.MapName ~== "MAP05")
        {
            Mouth(1,0,(9002,480,8),0,(9056,480,0),"the far translation booths");
            Mouth(1,1,(9002,1300,8),0,(9056,1300,0),"the translation entrance");
        }
        else if (level.MapName ~== "MAP06")
        {
            Mouth(2,0,(4802,176,1544),0,(4856,176,1536),"the archive's rear aisle");
            Mouth(2,1,(4802,624,1544),0,(4856,624,1536),"the archive entrance");
        }
        else if (level.MapName ~== "MAP09")
        {
            Mouth(3,0,(3000,258,8),90,(3000,308,0),"the rear server aisle");
            Mouth(3,1,(2930,960,8),0,(2984,960,0),"the front server aisle");
        }
    }
    VrkVentMouth Nearest(PlayerPawn p)
    {
        VrkVentMouth best=null; double distance=88;
        for (int i=0;i<mouths.Size() && i<8;i++)
        {
            let v=mouths[i];
            if (v == null || abs(v.pos.z-p.pos.z)>48 || !p.CheckSight(v)) continue;
            double d=p.Distance2D(v);
            if (d>=distance || abs(Actor.DeltaAngle(p.angle,p.AngleTo(v)))>55) continue;
            best=v; distance=d;
        }
        return best;
    }
    bool Exposed(PlayerPawn p)
    {
        let it=BlockThingsIterator.Create(p,160);
        for (int i=0;i<256 && it.Next();i++)
        {
            let a=it.thing;
            if (VrkSpells.IsFoe(a) && p.Distance2D(a)<160 && p.CheckSight(a)) return true;
        }
        return false;
    }
    void Tell(String s) { message=s; messageTics=105; }
    void Begin(PlayerPawn p,VrkVentMouth v)
    {
        if (p == null || v == null || Busy() || cooldown>0 || Exposed(p)) { Tell("Too exposed. Break away before entering the vent."); return; }
        toVent=null;
        for (int i=0;i<mouths.Size() && i<8;i++) if (mouths[i] != null && mouths[i].route==v.route && mouths[i].end!=v.end) toVent=mouths[i];
        if (toVent == null) return;
        traveller=p; fromVent=v; entry=p.pos; hp=p.health; elapsed=0; crawling=true;
        fromVent.frame=1; toVent.frame=1;
        Console.PrintfEx(PRINT_NONOTIFY,"VRKVENT begin route=%d end=%d",v.route,v.end);
    }
    void EndCrawl(String why)
    {
        if (fromVent != null) fromVent.frame=0;
        if (toVent != null) toVent.frame=0;
        crawling=false; traveller=null; fromVent=null; toVent=null; cooldown=70;
        if (why.Length()>0) Tell(why);
    }
    bool Arrive()
    {
        if (traveller == null || toVent == null) return false;
        static const int offsetX[]={0,24,-24,0,0};
        static const int offsetY[]={0,0,0,24,-24};
        for (int i=0;i<5;i++)
        {
            Vector3 at=toVent.landing+(offsetX[i],offsetY[i],0);
            traveller.SetOrigin(at,false);
            if (traveller.TestMobjLocation())
            {
                traveller.angle=toVent.angle; traveller.pitch=0; traveller.vel=(0,0,0); traveller.ClearInterpolation();
                Console.PrintfEx(PRINT_NONOTIFY,"VRKVENT arrived route=%d end=%d xyz=%.0f,%.0f,%.0f",toVent.route,toVent.end,at.x,at.y,at.z);
                return true;
            }
        }
        traveller.SetOrigin(entry,false); traveller.ClearInterpolation();
        return false;
    }
    override bool InputProcess(InputEvent e)
    {
        if (!crawling) return false;
        if (e.Type==InputEvent.Type_KeyDown && e.KeyScan==InputEvent.Key_Escape)
        {
            EventHandler.SendNetworkEvent("vrkvent_cancel"); return true;
        }
        return e.Type==InputEvent.Type_Mouse || e.Type==InputEvent.Type_KeyDown;
    }
    override void WorldTick()
    {
        if (cooldown>0) cooldown--; if (messageTics>0) messageTics--;
        let p=players[0].mo;
        if (p == null || p.player == null) { if (crawling) EndCrawl(""); return; }
        int buttons=p.player.cmd.buttons;
        bool used=(buttons & BT_USE) && !(previousButtons & BT_USE); previousButtons=buttons;
        if (crawling)
        {
            if (traveller == null || traveller.health<=0 || traveller.health<hp || Busy()) { EndCrawl("The crawl was interrupted."); return; }
            traveller.SetOrigin(entry,false); traveller.vel=(0,0,0);
            if (++elapsed>=105) { bool arrived=Arrive(); EndCrawl(arrived ? "You emerge quietly." : "The far grille is blocked. Try again when it clears."); }
            return;
        }
        nearVent=Busy() ? null : Nearest(p);
        if (used && nearVent != null && !(buttons & (BT_ATTACK|BT_ALTATTACK))) Begin(p,nearVent);
    }
    override void NetworkProcess(ConsoleEvent e)
    {
        if (e.Player != 0) return;
        if (e.Name=="vrkvent_cancel" && crawling) { EndCrawl("You back out of the vent."); return; }
        let test=CVar.FindCVar("vent_test");
        if (e.Name!="vrkvent_test" || test == null || test.GetInt()<=0 || mouths.Size()==0) return;
        let blocked=CVar.FindCVar("vrk_awards_blocked"); if (blocked != null) blocked.SetInt(1);
        let p=players[0].mo; if (p == null) return;
        let v=mouths[clamp(e.Args[0],0,int(mouths.Size())-1)];
        let h=VrkHandler.Get(); if (h != null && h.SceneOpen()) h.EndScene();
        p.SetOrigin(v.landing,false); p.angle=v.angle+180; p.pitch=15; p.vel=(0,0,0); p.ClearInterpolation(); cooldown=0;
        Console.PrintfEx(PRINT_NONOTIFY,"VRKVENT fixture route=%d end=%d: press E",v.route,v.end);
    }
    override void RenderOverlay(RenderEvent e)
    {
        if (gamestate!=GS_LEVEL || menuactive!=Menu.Off) return;
        int sw=Screen.GetWidth(),sh=Screen.GetHeight();
        String text="";
        if (crawling && fromVent != null)
        {
            TextureID pic=TexMan.CheckForTexture("VENTCRWL",TexMan.Type_Any);
            if (pic.IsValid())
            {
                double w=max(double(sw),sh*1.6)*(1+elapsed*.0005),height=w/1.6;
                Screen.DrawTexture(pic,false,(sw-w)/2,(sh-height)/2+sin(elapsed*12)*2,DTA_DestWidthF,w,DTA_DestHeightF,height,DTA_LeftOffset,0,DTA_TopOffset,0);
            }
            else Screen.Dim(0x10151A,0.97,0,0,sw,sh);
            double shade=elapsed<10 ? 1-elapsed/10.0 : (elapsed>95 ? (elapsed-95)/10.0 : 0);
            if (shade>0) Screen.Dim(0x000000,shade,0,0,sw,sh);
            text="Crawling to "..fromVent.destination.."...";
            Screen.Dim(0x10151A,0.85,int(sw*.2),int(sh*.8),int(sw*.6),8);
            Screen.Dim(0xBBA45B,1,int(sw*.2),int(sh*.8),int(sw*.6*elapsed/105.0),8);
        }
        else if (messageTics>0) text=message;
        else if (nearVent != null && cooldown==0) text="E: optional vent route to "..nearVent.destination;
        if (text.Length()==0) return;
        double scale=min(2.0,sw*.88/max(1,SmallFont.StringWidth(text)));
        Screen.DrawText(SmallFont,Font.CR_GOLD,(sw-SmallFont.StringWidth(text)*scale)/2,sh*.86,text,DTA_ScaleX,scale,DTA_ScaleY,scale);
    }
}
