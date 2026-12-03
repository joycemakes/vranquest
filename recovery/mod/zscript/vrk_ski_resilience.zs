// Each different completed course grants one permanent training rank, carried with the player.
class VrkSkiResilience : Inventory
{
    int courses, practiceTics;
    Default
    {
        Inventory.MaxAmount 1;
        +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE +INVENTORY.UNCLEARABLE
        -INVENTORY.INVBAR
    }
    clearscope int Rank() const
    {
        return ((courses & 1) != 0 ? 1 : 0) + ((courses & 2) != 0 ? 1 : 0) + ((courses & 4) != 0 ? 1 : 0);
    }
    static void Award(Actor p, Name course)
    {
        if (p == null) return;
        int mark = course == 'ski_training' ? 1 : (course == 'ski_proving' ? 2 : 4);
        let training = VrkSkiResilience(p.FindInventory("VrkSkiResilience"));
        if (training == null)
        {
            p.GiveInventory("VrkSkiResilience",1);
            training = VrkSkiResilience(p.FindInventory("VrkSkiResilience"));
        }
        if (training == null || (training.courses & mark) != 0) return;
        training.courses |= mark;
        Console.Printf("Mental constitution %d/3: recover %d Focus every two seconds.",training.Rank(),training.Rank());
        Console.PrintfEx(PRINT_NONOTIFY,"VRKSKI trained course=%s rank=%d",course,training.Rank());
    }
    override void DoEffect()
    {
        Super.DoEffect();
        if (Owner == null || Owner.player == null || Owner.health <= 0 || Level.IsFrozen()) return;
        let h = VrkHandler.Get();
        if (h != null && (h.SceneOpen() || h.koKind != 0)) return;
        if (++practiceTics < 70) return;
        practiceTics = 0;
        Owner.GiveInventory("VrkFocus",Rank());
    }
}
