/* Persist consecutive failures across the host's fresh iframe for each replay. */
function thirdTryPass(encounter, won) {
    const key = 'vrq.attempts.' + encounter;
    try {
        const misses = won ? 0 : 1 + (Number(sessionStorage.getItem(key)) || 0);
        if (misses === 0 || misses >= 3) sessionStorage.removeItem(key);
        else sessionStorage.setItem(key, String(misses));
        return misses >= 3;
    } catch {
        // The game hosts its arcade pages on the same origin. Its window survives an iframe replay.
        let host = window;
        try { if (window.parent.document) host = window.parent; } catch {}
        const attempts = host.vrqAssistAttempts || (host.vrqAssistAttempts = new Map());
        const misses = won ? 0 : 1 + (attempts.get(key) || 0);
        if (misses === 0 || misses >= 3) attempts.delete(key);
        else attempts.set(key, misses);
        return misses >= 3;
    }
}
