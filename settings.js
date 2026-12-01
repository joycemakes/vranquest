var GZDOOMSETTINGS = {
    CLOUDSAVEURL: "",

    // --- Autoload ---
    // Example:
    //   WADURL:  "wad/doom2.wad",
    //   MODURLS: "wad/brutal.pk3, wad/myhouse.pk3"
    WADURL: "wad/freedoom2.wad",
    // VRANAK: ?mod=wad/other.pk3 in the address loads a different build (for testing work in progress)
    MODURLS: (new URLSearchParams(location.search).get("mod") || "wad/vranak.pk3")
};

window.GZDOOMSETTINGS = GZDOOMSETTINGS;

function postLoad() {
    if (window["myApp"] == null) return;

    window["myApp"].modReplacementHook = function () {

    };

    window["myApp"].gzDoomIniHook = function (text) {
        return text;
    };
}
window.postLoad = postLoad;
