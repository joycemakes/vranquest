// The campaign tally uses the same pixel type as the menus and shows level time once.
class VrkTallyScreen : RavenStatusScreen
{
    override void drawStats()
    {
        drawLF();
        Font textFont = Font.GetFont('vpx');
        if (textFont == null) textFont = content.mFont;
        let colour = content.mColor;
        DrawText(textFont, colour, 50, 65, "$TXT_IMKILLS", shadow:true);
        DrawText(textFont, colour, 50, 90, "$TXT_IMITEMS", shadow:true);
        DrawText(textFont, colour, 50, 115, "$TXT_IMSECRETS", shadow:true);
        if (sp_state >= 2) drawPercent(textFont, 270, 65, cnt_kills[0], wbs.maxkills, true, colour);
        if (sp_state >= 4) drawPercent(textFont, 270, 90, cnt_items[0], wbs.maxitems, true, colour);
        if (sp_state >= 6) drawPercent(textFont, 270, 115, cnt_secret[0], wbs.maxsecret, true, colour);
        if (sp_state >= 8)
        {
            DrawText(textFont, colour, 85, 160, "$TXT_IMTIME", shadow:true);
            drawTimeFont(textFont, 249, 160, cnt_time, colour);
        }
    }
}
