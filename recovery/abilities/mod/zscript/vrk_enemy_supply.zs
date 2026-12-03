// One additional roll per enemy supply drop. Existing rolls and quantities stay intact.
class VrkEnemySupply play
{
    static int RetainPercent()
    {
        int skill = VrkB9Balance.SkillNow();
        return skill >= 4 ? 20 : (skill == 3 ? 35 : 50);
    }
    static bool Keep() { return random[VrkEnemySupply](0,99) < RetainPercent(); }
    static bool IsSupply(Class<Actor> what)
    {
        return what == "VrkBullets" || what == "VrkShells" || what == "VrkNails"
            || what == "VrkFireworks" || what == "VrkFuel"
            || what == "VrkBurritoHalf" || what == "VrkBurrito" || what == "VrkBurritoGiant";
    }
}

