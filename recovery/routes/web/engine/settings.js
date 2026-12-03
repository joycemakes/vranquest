// b10: the sharper (1.5x) pictures by default? Decided by the frame-rate test on the Intel laptop (LIVE_BUILDER_NOTES.md).
window.VRK_HIRES_DEFAULT = false;
var GZDOOMSETTINGS = {
    CLOUDSAVEURL: "",

    // --- Autoload ---
    // Example:
    //   WADURL:  "wad/doom2.wad",
    //   MODURLS: "wad/brutal.pk3, wad/myhouse.pk3"
    WADURL: "wad/freedoom2.wad",
    // VRANAK: ?mod=wad/other.pk3 in the address loads a different build (for testing work in progress).
    // b10: the game is several files (the site takes no file over 100 MB; tools/split_pk3.py): NAME.pk3 (code, maps,
    // text, sounds), NAME_art.pk3 (sprites, textures), NAME_gfx.pk3 (stills, UI pictures), and NAME_hires.pk3 (the
    // 1.5x pictures, tools/build_hires_pk3.py) when the sharper pictures are on. ?build=NAME loads a test build's files;
    // ?hires=1 / ?hires=0 switch the sharper pictures on or off; with no ?build, the live game.
    MODURLS: (function () {
        var q = new URLSearchParams(location.search);
        if (VrkCampaign.localTest && q.get("mod")) return q.get("mod");
        var b = ((VrkCampaign.localTest && q.get("build")) || "vranak").replace(/[^A-Za-z0-9_\-]/g, "");
        var hires = window.VRK_HIRES_ON = q.get("hires") ? q.get("hires") == "1" : window.VRK_HIRES_DEFAULT;
        return "wad/" + b + ".pk3,wad/" + b + "_art.pk3,wad/" + b + "_gfx.pk3" + (hires ? ",wad/" + b + "_hires.pk3" : "");
    })()
};

window.GZDOOMSETTINGS = GZDOOMSETTINGS;

function postLoad() {
    if (window["myApp"] == null) return;

    window["myApp"].modReplacementHook = function () {

    };

    window["myApp"].gzDoomIniHook = function (text) {
        // Remove the gameplay automap key in fresh and saved configurations.
        // Browser Tab navigation between HTML controls remains available.
        text = text.replace(/^Tab=.*$/gmi, 'Tab=');
        // Retire only the former phone shortcut, preserving custom G bindings.
        text = text.replace(/^G=[ \t]*"?vrkhot_call"?[ \t]*\r?$/gmi, 'G=');
        // Migrate the old stock K action while retaining deliberate custom bindings.
        text = text.replace(/^K=[ \t]*"?oneliner"?[ \t]*\r?$/gmi, 'K=vrk_finish');
        // P opens the pause menu in fresh and returning game configurations.
        text = text.replace(/(^\[Doom\.Bindings\][^\S\r\n]*\r?\n)([\s\S]*?)(?=^\[|$(?![\s\S]))/gmi, function (_, heading, body) {
            body = body.replace(/^P=.*(?:\r?\n|$)/gmi, '');
            return heading + 'P=menu_main\n' + body;
        });
        // b10 (dev16): with the sharper pictures, crisp texture filtering (6), for returning players too
        if (window.VRK_HIRES_ON) text = text.replace(/^gl_texture_filter=\d+\r?$/m, 'gl_texture_filter=6');
        // b12 (QA2: pick-up and notify captions 7-12 px): the engine's notify text twice its default size
        // (con_scaletext 3 = 2x), once per browser and only while it is still the engine default (0), so a value
        // the player picks in the menu is never overridden, not even a later 0.
        var seeded = null;
        try { seeded = localStorage.getItem('vrk_textscale_b12'); } catch (e) { seeded = 'x'; }
        if (!seeded && /^con_scaletext=0\r?$/m.test(text)) {
            text = text.replace(/^con_scaletext=0(\r?)$/m, 'con_scaletext=3$1');
            try { localStorage.setItem('vrk_textscale_b12', '1'); } catch (e) { }
        }
        return text;
    };
}
window.postLoad = postLoad;
