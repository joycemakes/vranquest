// Optional secret-room curios. Collection, equip flags and cooldowns live in save-game inventory.
// Reusable Use actions return false deliberately, so the engine retains the single inventory item.
class VrkSecretCurio : Inventory
{
    int cooldown;
    Default
    {
        Radius 12; Height 20; Scale 0.6;
        Inventory.Amount 1; Inventory.MaxAmount 1;
        Inventory.PickupSound ""; Inventory.UseSound "";
        +INVENTORY.INVBAR +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE +INVENTORY.UNCLEARABLE
        +FORCEXYBILLBOARD -COUNTITEM
    }
    static bool Playable(Actor p)
    {
        if (p==null || p.player==null || p.health<=0 || gamestate!=GS_LEVEL || level.isFrozen()) return false;
        let h=VrkHandler.Get();
        return h==null || (!h.SceneOpen() && h.koKind==0);
    }
    static void Explain(String text)
    {
        let h=VrkHandler.Get(); if(h!=null)h.ShowLook(text);
        Console.PrintfEx(PRINT_NONOTIFY,"VRKCURIO %s",text);
    }
    virtual clearscope String Instructions() const { return "[ / ] select a curio. Enter uses it."; }
    override void AttachToOwner(Actor other)
    {
        Super.AttachToOwner(other);
        if(other!=null && other.player!=null)Explain(Instructions());
    }
    bool Ready()
    {
        if(!Playable(Owner))return false;
        if(cooldown>0)
        {
            Explain(String.Format("%s recharges in %ds. [ / ] select another item.",GetTag(),(cooldown+34)/35));
            return false;
        }
        return true;
    }
    override void DoEffect()
    {
        Super.DoEffect();
        if(Playable(Owner) && cooldown>0)cooldown--;
    }
}

class VrkPrismSpectacles : VrkSecretCurio
{
    bool equipped;
    Default
    {
        Inventory.Icon "PRSMA0";
        Inventory.PickupMessage "SECRET: Prism Spectacles. [ / ] select, Enter toggles the kaleidoscope.";
        Tag "Prism Spectacles";
    }
    States { Spawn: PRSM A -1 Bright; Stop; }
    override String Instructions() const
    {
        return "PRISM SPECTACLES: [ / ] select, Enter toggles mirrored peripheral vision. Your aim and text stay clear.";
    }
    override bool Use(bool pickup)
    {
        if(pickup || !Playable(Owner))return false;
        equipped=!equipped;
        Explain(equipped ? "Prism Spectacles ON. Enter with the spectacles selected switches them off." : "Prism Spectacles OFF. Your normal view is restored.");
        return false;
    }
}

class VrkMoonstepBoots : VrkSecretCurio
{
    int flight, lift;
    double liftTop;
    bool leftFloor;
    Default
    {
        Inventory.Icon "MOONA0";
        Inventory.PickupMessage "SECRET: Moonstep Boots. [ / ] select, Enter makes one moonstep. Recharges in 12s.";
        Tag "Moonstep Boots";
    }
    States { Spawn: MOON A -1 Bright; Stop; }
    override String Instructions() const
    {
        return "MOONSTEP BOOTS: [ / ] select, Enter jumps from the floor and lands gently. Recharges in 12s. Hazards still hurt.";
    }
    override bool Use(bool pickup)
    {
        if(pickup || !Playable(Owner))return false;
        if(flight>0)
        {
            lift=0; Owner.vel.z=min(Owner.vel.z,0.0);
            Explain("Moonstep cancelled. Settling gently."); return false;
        }
        if(!Ready())return false;
        let p=Owner;
        if(p.waterlevel>0 || p.bNoGravity || abs(p.pos.z-p.floorz)>2 || abs(p.vel.z)>1 || p.ceilingz-p.pos.z-p.height<24)
        {
            Explain("Moonstep needs dry, solid ground and room overhead.");return false;
        }
        liftTop=min(p.pos.z+64,p.ceilingz-p.height-8);
        p.vel.z=8; lift=24; flight=175; cooldown=420; leftFloor=false;
        Explain("Moonstep! Steer normally. Enter again settles early. Recharges in 12s.");
        return false;
    }
    override void DoEffect()
    {
        Super.DoEffect();
        if(flight<=0)return;
        if(Owner==null || Owner.health<=0){flight=0;lift=0;return;}
        if(!Playable(Owner))return;
        let p=Owner;
        if(p.waterlevel>0 || p.bNoGravity){flight=0;lift=0;return;}
        if(p.pos.z>p.floorz+2)leftFloor=true;
        if(leftFloor && p.pos.z<=p.floorz+1 && p.vel.z<=0){flight=0;lift=0;return;}
        flight--;
        if(lift>0)
        {
            lift--;
            if(p.pos.z>=liftTop || p.pos.z+p.height+4>=p.ceilingz){lift=0;p.vel.z=min(p.vel.z,0.0);}
            else if(p.vel.z>0)p.vel.z=min(8.0,p.vel.z+0.45);
        }
        if(p.vel.z< -4)p.vel.z=-4;
    }
    override void ModifyDamage(int damage,Name damageType,out int newdamage,bool passive,Actor inflictor,Actor source,int flags)
    {
        if(passive && flight>0 && damageType=='Falling')newdamage=0;
    }
    override void Travelled(){flight=0;lift=0;leftFloor=false;}
}

class VrkPocketThunderclap : VrkSecretCurio
{
    bool armed;
    Default
    {
        Inventory.Icon "THCLA0";
        Inventory.PickupMessage "SECRET: Pocket Thunderclap. [ / ] select, Enter charges the next melee hit. Recharges in 30s.";
        Tag "Pocket Thunderclap";
    }
    States { Spawn: THCL A -1 Bright; Stop; }
    override String Instructions() const
    {
        return "POCKET THUNDERCLAP: Enter arms or disarms your next melee hit. Pushes ordinary enemies back, no bonus damage. Recharges in 30s.";
    }
    override bool Use(bool pickup)
    {
        if(pickup || !Playable(Owner))return false;
        if(armed){armed=false;Explain("Thunderclap disarmed. Enter arms it again.");return false;}
        if(!Ready())return false;
        armed=true;
        Explain("Thunderclap ARMED: your next melee hit pushes ordinary enemies back. Enter cancels. Bosses resist it.");
        return false;
    }
    void Strike(Actor victim)
    {
        if(!armed || !Playable(Owner) || !VrkDecoyLure.Eligible(victim))return;
        armed=false;cooldown=1050;
        int pushed=0;
        let it=BlockThingsIterator.Create(victim,144);
        for(int visited=0;visited<96 && pushed<8 && it.Next();visited++)
        {
            let a=it.thing;
            if(!VrkDecoyLure.Eligible(a) || a.Distance2D(victim)>144 || !victim.CheckSight(a) || !Owner.CheckSight(a))continue;
            double angle=Owner.AngleTo(a);
            a.vel.xy+=(cos(angle)*10,sin(angle)*10);
            a.vel.z=max(a.vel.z,2.0);
            a.A_SpawnParticle(0xB9E9FF,SPF_FULLBRIGHT,14,7,0,0,0,a.height*.5,0,0,.4);
            pushed++;
        }
        VrkAtmosphere.Impact(victim,2,4);
        Explain(String.Format("Thunderclap pushed %d. Recharges in 30s.",pushed));
        Console.PrintfEx(PRINT_NONOTIFY,"VRKCURIO thunderclap pushed=%d",pushed);
    }
}

// A truce belongs to this bell and does not alter the shared freeze, stun or mind-control status.
class VrkMercyHush : Inventory
{
    Actor caster;
    int left;
    Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE -INVENTORY.INVBAR }
    static bool Peaceful(Actor p)
    {
        if(!VrkSecretCurio.Playable(p))return false;
        let bell=VrkMercyBell(p.FindInventory("VrkMercyBell"));
        return bell!=null && bell.peace>0 && !(p.player.cmd.buttons & (BT_ATTACK|BT_ALTATTACK));
    }
    override void DoEffect()
    {
        Super.DoEffect();
        if(Owner==null || Owner.health<=0 || !Peaceful(caster) || --left<=0){Destroy();return;}
        Owner.vel.xy=(0,0);
        if(Owner.tics>=0 && Owner.tics<2)Owner.tics=2;
        if(level.maptime%14==0)Owner.A_SpawnParticle(0xE9D58B,SPF_FULLBRIGHT,18,3,0,0,0,Owner.height+5,0,0,.4);
    }
    override void ModifyDamage(int damage,Name damageType,out int newdamage,bool passive,Actor inflictor,Actor source,int flags)
    {
        if(passive && source==caster && Peaceful(caster))newdamage=0;
    }
}

class VrkMercyBell : VrkSecretCurio
{
    int peace;
    Default
    {
        Inventory.Icon "MRBLA0";
        Inventory.PickupMessage "SECRET: Mercy Bell. [ / ] select, Enter rings a four-second truce. Recharges in 40s.";
        Tag "Mercy Bell";
    }
    States { Spawn: MRBL A -1 Bright; Stop; }
    override String Instructions() const
    {
        return "MERCY BELL: Enter pauses nearby ordinary foes for 4s. Attack to end the truce. Bosses ignore it. Recharges in 40s.";
    }
    override bool Use(bool pickup)
    {
        if(pickup || !Playable(Owner))return false;
        if(peace>0){peace=0;Explain("The truce ends.");return false;}
        if(!Ready())return false;
        int calmed=0;
        let it=BlockThingsIterator.Create(Owner,384);
        for(int visited=0;visited<192 && calmed<12 && it.Next();visited++)
        {
            let a=it.thing;
            if(!VrkDecoyLure.Eligible(a) || Owner.Distance2D(a)>384 || !Owner.CheckSight(a))continue;
            a.GiveInventory("VrkMercyHush",1);
            let hush=VrkMercyHush(a.FindInventory("VrkMercyHush"));if(hush==null)continue;
            hush.caster=Owner;hush.left=140;
            a.SetStateLabel("See");a.vel.xy=(0,0);
            calmed++;
        }
        if(calmed==0){Explain("No ordinary foes nearby to hear the bell. Charge kept.");return false;}
        peace=140;cooldown=1400;
        Explain("Four-second truce. Walk away now. Attack or use the bell again to end it. Recharges in 40s.");
        Console.PrintfEx(PRINT_NONOTIFY,"VRKCURIO bell calmed=%d",calmed);
        return false;
    }
    override void DoEffect()
    {
        Super.DoEffect();
        if(peace<=0)return;
        if(!Playable(Owner) || (Owner.player.cmd.buttons & (BT_ATTACK|BT_ALTATTACK)))peace=0;
        else peace--;
    }
    override void ModifyDamage(int damage,Name damageType,out int newdamage,bool passive,Actor inflictor,Actor source,int flags)
    {
        if(!passive || source==null || !VrkMercyHush.Peaceful(Owner))return;
        let hush=VrkMercyHush(source.FindInventory("VrkMercyHush"));
        if(hush!=null && hush.caster==Owner && hush.left>0)newdamage=0;
    }
    override void Travelled(){peace=0;}
}

// Geometry integration spawns this at a clue marker with args[0] set to the reward index.
class VrkSecretClue : Actor
{
    bool read;
    Default { Radius 1; Height 1; +NOINTERACTION +NOGRAVITY +INVISIBLE }
    States { Spawn: TNT1 A -1; Stop; }
    static clearscope String Words(int index)
    {
        static const String clues[]={
            "A rainbow leaks from the garage's quiet wall. Press E at the odd panel; there may be a listening room behind it.",
            "Old bootprints lead to a loose cabin panel. Press E beside it. Jake kept something for practising your landing.",
            "A low rumble comes from lost property. Try E at the vault panel; nobody has claimed the little thunder tin.",
            "Beyond the inspection booth, a brass bell waits in a quiet alcove. Try E at the unusual panel."};
        return clues[clamp(index,0,3)];
    }
    override void Tick()
    {
        Super.Tick();if(read || level.maptime%7)return;
        let p=players[0].mo;
        if(!VrkSecretCurio.Playable(p) || p.Distance2D(self)>112 || abs(p.pos.z-pos.z)>72 || !p.CheckSight(self))return;
        read=true;VrkSecretCurio.Explain(Words(args[0]));
    }
}

class VrkSecretRewards : EventHandler
{
    bool placed;
    ui int prismSent,prismClock;
    ui bool prismKnown;
    override void WorldThingDamaged(WorldEvent e)
    {
        let p=e.DamageSource;
        if(e.Damage<=0 || p==null || p.player==null || e.Thing==null || e.DamageType=='VrkFinisher')return;
        let w=p.player.ReadyWeapon;
        if(w==null || !w.bMeleeWeapon || p.Distance2D(e.Thing)>112)return;
        if(e.DamageType!='Melee' && e.DamageType!='VrkSpark')return;
        let clap=VrkPocketThunderclap(p.FindInventory("VrkPocketThunderclap"));
        if(clap!=null)clap.Strike(e.Thing);
    }
    override void WorldLoaded(WorldEvent e){if(!e.IsSaveGame)placed=false;}
    override void WorldTick()
    {
        if(placed || level.maptime<4)return;
        placed=true;
        static const String classes[]={"VrkPrismSpectacles","VrkMoonstepBoots","VrkPocketThunderclap","VrkMercyBell"};
        let marks=ThinkerIterator.Create("VrkSpot");
        for(int visited=0;visited<512;visited++)
        {
            let spot=Actor(marks.Next());if(spot==null)break;
            int kind=spot.args[0];
            if(kind>=1701 && kind<=1704)
            {
                int index=kind-1701;
                let p=players[0].mo;
                if(p!=null && p.FindInventory((Class<Inventory>)(classes[index]))!=null)continue;
                let reward=Actor.Spawn((Class<Actor>)(classes[index]),(spot.pos.xy,spot.floorz));
                if(reward==null)continue;
                reward.SetZ(reward.floorz);
                if(!reward.TestMobjLocation())
                {
                    Console.PrintfEx(PRINT_NONOTIFY,"VRKCURIO placement blocked %s",classes[index]);reward.Destroy();continue;
                }
                Console.PrintfEx(PRINT_NONOTIFY,"VRKCURIO placed %s map=%s xyz=%.0f,%.0f,%.0f",classes[index],level.MapName,reward.pos.x,reward.pos.y,reward.pos.z);
            }
            else if(kind>=1711 && kind<=1714)
            {
                let clue=VrkSecretClue(Actor.Spawn("VrkSecretClue",(spot.pos.xy,spot.floorz)));
                if(clue!=null)clue.args[0]=clamp(spot.args[1],0,3);
            }
        }
    }
    override void UiTick()
    {
        int active=0;
        if(gamestate==GS_LEVEL && menuactive==Menu.Off && !automapactive && playeringame[consoleplayer])
        {
            let p=players[consoleplayer].mo;let h=VrkHandler.Get();
            if(p!=null && p.health>0 && !level.isFrozen() && (h==null || (!h.SceneOpen() && h.koKind==0)))
            {
                let prism=VrkPrismSpectacles(p.FindInventory("VrkPrismSpectacles"));
                active=prism!=null && prism.equipped ? 1 : 0;
            }
        }
        if(!prismKnown || active!=prismSent || (active && ++prismClock>=35))
        {
            Console.PrintfEx(PRINT_NONOTIFY,"VRKPRISM %d",active);
            prismKnown=true;prismSent=active;prismClock=0;
        }
    }
    override void WorldUnloaded(WorldEvent e){Console.PrintfEx(PRINT_NONOTIFY,"VRKPRISM 0");}
}
