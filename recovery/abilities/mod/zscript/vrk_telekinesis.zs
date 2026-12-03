// A carried body keeps its real identity, health and death callbacks.
// No damage is dealt during acquisition or holding. Only released impacts hurt.
class VrkTKGrip : Actor
{
    Actor body, caster;
    State savedState;
    int savedTics, age, phase, flightTics, rank;
    bool oldGravity, oldDormant;
    double reach;
    Vector3 momentum;

    Default { +NOINTERACTION +NOGRAVITY +INVISIBLE }
    States { Spawn: TNT1 A -1; Stop; }

    static bool StaleVoice(String key)
    {
        return key == "DP_J_V3_2" || key == "DP_J_WORD1" || key == "DP_J_WORD2" || key == "DP_J_WORD3" || key == "DP_J_WORD5"
            || key == "DP_J_RANK_WORD_2" || key == "DP_J_RANK_WORD_3" || key == "DP_J_RANK_BEAM_2" || key == "DP_J_RANK_BEAM_3";
    }
    static VrkTKGrip ForCaster(Actor p)
    {
        let it = ThinkerIterator.Create("VrkTKGrip");
        VrkTKGrip g;
        for (int visited = 0; visited < 64 && (g = VrkTKGrip(it.Next())) != null; visited++) if (g.caster == p) return g;
        return null;
    }
    static bool Held(Actor a)
    {
        let it = ThinkerIterator.Create("VrkTKGrip");
        VrkTKGrip g;
        for (int visited = 0; visited < 64 && (g = VrkTKGrip(it.Next())) != null; visited++) if (g.body == a) return true;
        return false;
    }
    static bool Eligible(Actor a)
    {
        if (!VrkSpells.IsFoe(a) || a.bDormant || a.bInvulnerable || Held(a) || VrkTKAerialRetaliation.Active(a)) return false;
        if (!(a is "VrkFoe") && !(a is "VrkCrowd") && !(a is "VrkDummy")) return false;
        // Scripted duels and protected characters retain their own resolution.
        if (a is "VrkP5Editor" || a is "VrkP6Speaker" || a is "VrkP6PM") return false;
        return true;
    }
    static void Begin(Actor p)
    {
        if (p == null || p.player == null || ForCaster(p) != null) return;
        let h = VrkHandler.Get();
        if (h != null && h.scActive) return;
        Actor a = VrkSpells.AimedFoe(p, 640, 9);
        if (!Eligible(a)) return;
        if (!VrkSpells.Pay(p, 8)) { VrkSpells.Fizzle(p, 5); return; }
        if (VrkTKAerialRetaliation.Trigger(a,p)) return;
        let g = VrkTKGrip(Actor.Spawn("VrkTKGrip", p.pos));
        if (g == null) return;
        g.body = a; g.caster = p; g.rank = VrkSpells.Rank(p, "word");
        g.savedState = a.CurState; g.savedTics = a.tics;
        g.oldGravity = a.bNoGravity; g.oldDormant = a.bDormant;
        g.reach = clamp(p.Distance2D(a), 120, 480);
        a.bNoGravity = true; a.bDormant = true; a.tics = -1; a.vel = (0, 0, 0);
        Console.PrintfEx(PRINT_NONOTIFY, "VRKTK hold %s hp %d", a.GetClassName(), a.health);
    }
    void Restore()
    {
        if (body == null) return;
        body.bNoGravity = oldGravity;
        body.bDormant = oldDormant;
        if (body.health > 0 && body.CurState == savedState) body.tics = savedTics < 0 ? -1 : max(1, savedTics);
    }
    override void OnDestroy() { Restore(); Super.OnDestroy(); }
    void Release(bool throwing)
    {
        if (body == null || caster == null) { Destroy(); return; }
        phase = 1; flightTics = 0;
        double speed = throwing ? 22 + rank * 4 : 0;
        if ((!(body is "VrkDummy") && VrkSpells.IsBoss(body))) speed *= 0.7;
        momentum = (cos(caster.angle) * cos(caster.pitch) * speed,
                    sin(caster.angle) * cos(caster.pitch) * speed,
                    -sin(caster.pitch) * speed + (throwing ? 3 : 0));
        Console.PrintfEx(PRINT_NONOTIFY, "VRKTK %s %s hp %d", throwing ? "throw" : "drop", body.GetClassName(), body.health);
    }
    void Impact(Actor other, double speed)
    {
        Actor a = body, p = caster;
        Restore(); body = null;
        int damage = clamp(int(speed * (2 + rank)), 0, 160);
        if (a != null && damage > 0 && speed >= 5)
        {
            if (other != null && Eligible(other))
            {
                int beforeHP = other.health;
                other.DamageMobj(a, p, damage, 'VrkWord', DMG_THRUSTLESS);
                if (other.health < beforeHP) VrkConduct.RecordBodyCollision(p, other);
            }
            // Ordinary damage preserves the final wizard's staged defeat contract.
            a.DamageMobj(p, p, damage, 'VrkWord', DMG_THRUSTLESS);
            Console.PrintfEx(PRINT_NONOTIFY, "VRKTK impact %s damage %d other %s", a.GetClassName(), damage, other ? other.GetClassName() : 'world');
        }
        Destroy();
    }
    override void Tick()
    {
        Super.Tick();
        if (isFrozen()) return;
        if (body == null || body.health <= 0 || caster == null || caster.health <= 0 || caster.player == null) { Destroy(); return; }
        let h = VrkHandler.Get();
        if (h != null && h.scActive) { Destroy(); return; }
        body.vel = (0, 0, 0);
        // A hit may have changed the suspended actor to Pain. Resume that state on release.
        if (body.CurState != savedState) { savedState=body.CurState; savedTics=body.tics; }
        body.tics = -1;
        if (phase == 0)
        {
            age++;
            if (!(caster.player.ReadyWeapon is "VrkSpellWord")) { Release(false); return; }
            if (caster.player.cmd.buttons & BT_ALTATTACK) { Release(true); return; }
            if (!(caster.player.cmd.buttons & BT_ATTACK) || age > ((!(body is "VrkDummy") && VrkSpells.IsBoss(body)) ? 70 : 210 + rank * 35)) { Release(false); return; }
            if (age % 12 == 0 && !VrkSpells.Pay(caster, 1)) { Release(false); return; }
            if (!caster.CheckSight(body) || caster.Distance2D(body) > 768) { Release(false); return; }
            Vector3 aim = VrkSpells.EyeOf(caster) + (cos(caster.angle) * cos(caster.pitch), sin(caster.angle) * cos(caster.pitch), -sin(caster.pitch)) * reach;
            aim.z -= body.height * 0.45;
            Vector3 delta = aim - body.pos;
            double length = delta.Length(), speed = (!(body is "VrkDummy") && VrkSpells.IsBoss(body)) ? 8 : 16;
            if (length > speed) delta *= speed / length;
            // Small physical steps cannot drag a victim through a wall or another body.
            for (int i = 0; i < 4; i++)
            {
                double minZ = body.floorz + 12, maxZ = body.ceilingz - body.height - 2;
                if (minZ > maxZ) { Release(false); return; }
                double z = clamp(body.pos.z + delta.z / 4, minZ, maxZ);
                body.SetZ(z);
                if (!body.TryMove(body.pos.xy + delta.xy / 4, true)) break;
            }
            if (age % 4 == 0) body.A_SpawnParticle(0xB4E8FF, SPF_FULLBRIGHT, 10, 3, 0, 0, 0, body.height + 6, 0, 0, 0.2);
            return;
        }
        if (++flightTics > 105) { Destroy(); return; }
        momentum.z -= 0.65;
        double stepCount = max(1, ceil(momentum.Length() / 4));
        Vector3 step = momentum / stepCount;
        for (int i = 0; i < int(stepCount); i++)
        {
            if (!body.TryMove(body.pos.xy + step.xy, true)) { Impact(body.BlockingMobj, momentum.Length()); return; }
            double z = body.pos.z + step.z;
            if (z <= body.floorz) { body.SetZ(body.floorz); Impact(null, abs(momentum.z)); return; }
            if (z + body.height >= body.ceilingz) { Impact(null, momentum.Length()); return; }
            body.SetZ(z);
        }
    }
}

// Recessed MAP08 sectors use P6SPIKES. Normal damage invokes each enemy's KO logic.
class VrkSpikePits : EventHandler
{
    int rescueWait;
    override void WorldTick()
    {
        if (level.MapName != "MAP08" || level.isFrozen()) return;
        if (rescueWait > 0) rescueWait--;
        let it = ThinkerIterator.Create("Actor");
        Actor a;
        for (int visited = 0; visited < 4096 && (a = Actor(it.Next())) != null; visited++)
        {
            if (a.health <= 0 || a.CurSector == null || TexMan.GetName(a.floorpic) != "P6SPIKES") continue;
            if (a.pos.z > a.floorz + 22 || VrkTKGrip.Held(a)) continue;
            if (a.player != null)
            {
                if (rescueWait > 0) continue;
                rescueWait = 35;
                a.SetOrigin((512, 560, 0), false); a.vel = (0, 0, 0);
                a.DamageMobj(null, null, 25, 'Falling', DMG_THRUSTLESS);
                Console.PrintfEx(PRINT_NONOTIFY, "VRKTK pit player rescued");
            }
            else if (VrkSpells.IsFoe(a))
            {
                let w = VrkP6Wizard(a);
                let pf = VrkP6Foe(a); if (pf != null) pf.noRaise = true;
                a.DamageMobj(players[0].mo, players[0].mo, a.health + 1000, 'VrkWord', DMG_THRUSTLESS);
                if (w != null && w.health > 0) { w.SetOrigin((512, 1000, 0), false); w.vel = (0, 0, 0); }
                Console.PrintfEx(PRINT_NONOTIFY, "VRKTK pit enemy %s hp %d", a.GetClassName(), a.health);
            }
        }
    }
}
