// Keep normal counter timing, with readable pixel lettering and one level time.
class VrkTallyScreen : RavenStatusScreen
{
    void TallyText(String text, double x, double y, int align = 0, bool gold = false)
    {
        Font f = VrkHudHandler.TFont();
        text = StringTable.Localize(text);
        double sc = min(1.0, 220.0 / max(1, f.StringWidth(text)));
        double width = f.StringWidth(text) * sc;
        if (align == 1) x -= width;
        else if (align == 2) x -= width / 2;
        Screen.DrawText(f, Font.CR_UNTRANSLATED, x + 1, y + 1, text,
            DTA_VirtualWidth, 320, DTA_VirtualHeight, 200, DTA_KeepRatio, true,
            DTA_ScaleX, sc, DTA_ScaleY, sc, DTA_Color, Color(255, 0, 0, 0));
        Screen.DrawText(f, Font.CR_UNTRANSLATED, x, y, text,
            DTA_VirtualWidth, 320, DTA_VirtualHeight, 200, DTA_KeepRatio, true,
            DTA_ScaleX, sc, DTA_ScaleY, sc,
            DTA_Color, gold ? Color(255, 245, 206, 111) : Color(255, 251, 245, 230));
    }
    void TallyCount(int value, int total, int y)
    {
        if (value < 0) return;
        String text = wi_percents ? String.Format("%d%%", total == 0 ? 100 : value * 100 / total)
            : String.Format("%d/%d", value, total);
        TallyText(text, 265, y, 1);
    }
    override void drawStats()
    {
        TallyText(lnametexts[0], 160, 10, 2, true);
        TallyText("$WI_FINISHED", 160, 31, 2, true);
        TallyText("$TXT_IMKILLS", 55, 65);
        TallyText("$TXT_IMITEMS", 55, 90);
        TallyText("$TXT_IMSECRETS", 55, 115);
        if (sp_state >= 2) TallyCount(cnt_kills[0], wbs.maxkills, 65);
        if (sp_state >= 4) TallyCount(cnt_items[0], wbs.maxitems, 90);
        if (sp_state >= 6) TallyCount(cnt_secret[0], wbs.maxsecret, 115);
        let conduct = VrkConduct.Get();
        if (conduct != null && sp_state >= 8)
        {
            TallyText(String.Format("Brutality %d  Sadism %d  Mercy %d", conduct.brutality, conduct.sadism, conduct.mercy), 160, 139, 2);
            TallyText(String.Format("Points %d", VrkConduct.Bits(conduct.earned) * 100 + (conduct.finishes + conduct.spared) * 10), 160, 181, 2, true);
        }
        if (sp_state >= 8 && cnt_time >= 0)
        {
            TallyText("$TXT_IMTIME", 55, 160);
            TallyText(String.Format("%d:%02d", cnt_time / 60, cnt_time % 60), 265, 160, 1);
        }
    }
}
