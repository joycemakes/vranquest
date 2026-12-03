# VRANQUEST visitors

A password-protected visitor list at https://vranquest.com/visitors/ with a Sites collector and D1 storage.

The hosting edge supplies the IP address and approximate country, region and city. Each visit includes a timestamp and a coarse browser/device label. Players enter a name before starting. A signed receipt attaches that self-reported name to the correct visit. No play-time events or persistent browser identifiers are collected.

When hosting does not pass through location metadata, the server resolves the IP through the HTTPS ipwho.is free endpoint. Only the IP is sent, with no name or credential. Successful results are reused for seven days. The provider's free limit is 1,000 lookups per day; an unavailable lookup leaves location unknown without discarding the visit.

Configure OWNER_EMAIL, VISITOR_PASSWORD and TOKEN_SECRET through Sites runtime secrets. Public files contain no password or administrative credential. Reports require a signed report token issued after server-side password verification, or the signed-in owner account. Tokens expire after two hours and remain in tab session storage until logout. Visit receipts cannot read reports. Password attempts are limited to eight per IP per 15 minutes. The collector accepts the game origins and allows up to 120 visits per IP per hour.

The host permits anonymous collection and password login. Report routes authorise each request separately. The list shows up to 500 recent visits. Records older than 90 days are excluded and deleted on subsequent collection. Migrations are managed by Sites D1.
