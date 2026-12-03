# VRANQUEST visitors

A password-protected visitor list at https://vranquest.com/visitors/ with a Sites collector and D1 storage.

The hosting edge supplies the IP address and approximate country, region and city. Each visit includes a timestamp and a coarse browser/device label. Players enter a name before starting. A signed receipt attaches that self-reported name to the correct visit. A separate signed player token stored in the browser recognises return visits and name changes. It does not identify people across devices or cleared browser storage.

The browser sends cumulative time and progress every 15 seconds and on focus, visibility and page-exit events. Focused window time counts only a visible focused tab. Active play additionally requires advancing gameplay with menus closed and input within 90 seconds, or a focused mini-game. Large timer gaps do not accrue focused play. Counters use monotonic browser time, are bounded by server-observed session length and update transactionally with sequence guards, so retries and stale requests cannot double-count time.

Players retain lifetime totals. The leaderboard counts actual completed maps from vrk_done, excluding the Basement hub, and sums each completed level's best diary score. Chapter unlocks do not count. Known cheat use is sticky and labelled Assisted. Rankings are client-reported and are not suitable for prizes or adversarial competition. Imported local progress can include earlier play, while time measurements begin with this update.

When hosting does not pass through location metadata, the server resolves the IP through the HTTPS ipwho.is free endpoint. Only the IP is sent, with no name or credential. Successful results are reused for seven days. The provider's free limit is 1,000 lookups per day; an unavailable lookup leaves location unknown without discarding the visit.

Configure VISITOR_PASSWORD and TOKEN_SECRET through Sites runtime secrets. Public files contain no password or administrative credential. The direct Sites homepage and vranquest.com/visitors use the same password and report UI. Every report API request requires a signed token issued after server-side password verification, including requests from the signed-in owner account. Tokens expire after two hours and remain in tab session storage until logout. Visit receipts cannot read reports. Password attempts are limited to eight per IP per 15 minutes. The collector accepts the game origins and allows up to 120 visits per IP per hour.

The host permits anonymous collection and password login. Report routes authorise each request separately. /api/analytics supplies totals, up to 1,000 players and the latest 1,000 visits. The original /api/visits endpoint remains compatible. Visit records older than 90 days are excluded and deleted on subsequent collection; player totals and best level results persist. Migrations are managed by Sites D1. No data is moved to Render.
