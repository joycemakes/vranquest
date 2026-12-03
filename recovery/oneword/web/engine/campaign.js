// Chapter access is shared by the web launcher and the chapter guide.
window.VrkCampaign = (() => {
    const localTest = ['localhost', '127.0.0.1', '[::1]', 'vrq-preview.test'].includes(location.hostname);
    const previous = {
        MAP01: null, MAP02: 'MAP01', MAP09: 'MAP02', MAP10: 'MAP09',
        MAP03: 'MAP10', MAP04: 'MAP03', MAP12: 'MAP04', MAP11: 'MAP04',
        MAP05: 'MAP11', MAP06: null, MAP07: 'MAP06', MAP08: null
    };
    function savedMaps(key) {
        try { return (localStorage.getItem('vranak:' + key) || '').split(','); }
        catch { return []; }
    }
    function canPlay(map) {
        if (!Object.hasOwn(previous, map)) return false;
        const done = savedMaps('vrk_done');
        return map === 'MAP01' || savedMaps('vrk_reached').includes(map)
            || done.includes(map) || done.includes(previous[map]);
    }
    return {localTest, canPlay};
})();
