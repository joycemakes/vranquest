import { readVisits, type VisitorEnv } from "./visitors";
import { readAnalytics, recordActivity } from "./player-analytics";
export type AnalyticsEnv = VisitorEnv & { VISITOR_PASSWORD?: string; TOKEN_SECRET?: string };
type Claim = { scope: "visit" | "report" | "player"; id: string; exp: number };
const origins = new Set(["https://vranquest.com", "https://www.vranquest.com", "https://joycemakes.github.io", "https://vranquest-analytics.chrisgroz.chatgpt.site"]);
const enc = new TextEncoder();
const now = () => Math.floor(Date.now() / 1000);
const b64 = (bytes: Uint8Array) => btoa(String.fromCharCode(...bytes)).replace(/=/g, "").replace(/\+/g, "-").replace(/\//g, "_");
const unb64 = (s: string) => Uint8Array.from(atob(s.replace(/-/g, "+").replace(/_/g, "/")), ch => ch.charCodeAt(0));
async function key(env: AnalyticsEnv) {
  if (!env.TOKEN_SECRET) throw new Error("Missing signing key");
  return crypto.subtle.importKey("raw", enc.encode(env.TOKEN_SECRET), { name: "HMAC", hash: "SHA-256" }, false, ["sign", "verify"]);
}
export async function signToken(claim: Claim, env: AnalyticsEnv) {
  const data = b64(enc.encode(JSON.stringify(claim)));
  return data + "." + b64(new Uint8Array(await crypto.subtle.sign("HMAC", await key(env), enc.encode(data))));
}
export async function verifyToken(token: string, scope: Claim["scope"], env: AnalyticsEnv): Promise<Claim | null> {
  try {
    if (token.length > 700) return null;
    const [data, signature, extra] = token.split(".");
    if (extra || !data || !signature || !await crypto.subtle.verify("HMAC", await key(env), unb64(signature), enc.encode(data))) return null;
    const claim = JSON.parse(new TextDecoder().decode(unb64(data))) as Claim;
    return claim.scope === scope && claim.exp > now() && typeof claim.id === "string" ? claim : null;
  } catch { return null; }
}
function ipFrom(request: Request) {
  const ip = request.headers.get("cf-connecting-ip") || "";
  return ip.length <= 64 && /^[0-9a-f:.]+$/i.test(ip) ? ip : "";
}
async function body(request: Request) {
  if (Number(request.headers.get("content-length") || 0) > 4096) throw new Error("Too large");
  const text = await request.text();
  if (text.length > 4096) throw new Error("Too large");
  return text ? JSON.parse(text) : {};
}
const clean = (value: unknown, length = 100) => typeof value === "string" ? value.replace(/[\u0000-\u001f\u007f]/g, "").trim().slice(0, length) : "";
export async function locate(request: Request, env: AnalyticsEnv, ip: string) {
  const cf = (request as Request & { cf?: { country?: string; region?: string; city?: string } }).cf;
  const place = { country: clean(cf?.country || request.headers.get("cf-ipcountry")), region: clean(cf?.region || request.headers.get("cf-region")), city: clean(cf?.city || request.headers.get("cf-ipcity")) };
  if (place.country && place.city) return place;
  const cached = await env.DB!.prepare("SELECT country, region, city FROM visits WHERE ip = ? AND country <> '' AND visited_at > ? ORDER BY visited_at DESC LIMIT 1")
    .bind(ip, now() - 7 * 86400).first<{country: string; region: string; city: string}>();
  if (cached?.country) return cached;
  try {
    // The lookup receives only the edge IP. Player names and credentials stay here.
    const response = await fetch("https://ipwho.is/" + encodeURIComponent(ip) + "?fields=success,country_code,region,city", { signal: AbortSignal.timeout(3000) });
    if (response.ok) {
      const data = await response.json() as {success?: boolean; country_code?: string; region?: string; city?: string};
      if (data.success) return {country: clean(data.country_code), region: clean(data.region), city: clean(data.city)};
    }
  } catch { /* A location failure must not lose the visit. */ }
  return place;
}
function browserName(ua: string) {
  const browser = /Edg\//.test(ua) ? "Edge" : /Firefox\//.test(ua) ? "Firefox" : /Chrome\//.test(ua) ? "Chrome" : /Safari\//.test(ua) ? "Safari" : "Other";
  const os = /Android/.test(ua) ? "Android" : /iPhone|iPad/.test(ua) ? "iOS" : /Windows/.test(ua) ? "Windows" : /Macintosh/.test(ua) ? "macOS" : /Linux/.test(ua) ? "Linux" : "";
  return [browser, os].filter(Boolean).join(" / ");
}
async function passwordMatches(input: string, expected: string) {
  const a = new Uint8Array(await crypto.subtle.digest("SHA-256", enc.encode(input)));
  const b = new Uint8Array(await crypto.subtle.digest("SHA-256", enc.encode(expected)));
  let diff = 0; for (let i = 0; i < a.length; i++) diff |= a[i] ^ b[i];
  return diff === 0;
}

export async function visitorApi(request: Request, env: AnalyticsEnv): Promise<Response> {
  const route = new URL(request.url).pathname;
  const origin = request.headers.get("origin") || "";
  const headers = new Headers({ "Cache-Control": "no-store", "Vary": "Origin", "X-Content-Type-Options": "nosniff" });
  const reply = (value: unknown, status = 200) => new Response(value === null ? null : JSON.stringify(value), { status, headers: new Headers([...headers, ["Content-Type", "application/json"]]) });
  if (origin && !origins.has(origin)) return reply({ error: "Origin not allowed" }, 403);
  if (origin) {
    headers.set("Access-Control-Allow-Origin", origin);
    headers.set("Access-Control-Allow-Methods", "GET, POST, OPTIONS");
    headers.set("Access-Control-Allow-Headers", "Authorization, Content-Type");
    headers.set("Access-Control-Max-Age", "600");
  }
  if (request.method === "OPTIONS") return reply(null, 204);
  if (!env.DB) return reply({ error: "Temporarily unavailable" }, 503);
  const bearer = (request.headers.get("authorization") || "").replace(/^Bearer /, "");
  if (route === "/api/visits" || route === "/api/analytics") {
    if (request.method !== "GET") return reply(null, 405);
    if (!await verifyToken(bearer, "report", env)) return reply({ error: "Enter the report password to view visitors" }, 401);
    return reply(route === "/api/analytics" ? await readAnalytics(env) : { visits: await readVisits(env) });
  }
  if (request.method !== "POST") return reply(null, 405);
  if (!origin) return reply(null, 403);
  const ip = ipFrom(request);
  if (!ip) return reply({ error: "Address unavailable" }, 503);
  const at = now();
  if (route === "/collect") {
    const input = await body(request);
    const returning = await verifyToken(typeof input.playerToken === "string" ? input.playerToken : "", "player", env);
    const playerId = returning?.id || crypto.randomUUID();
    const recent = await env.DB.prepare("SELECT COUNT(*) AS n FROM visits WHERE ip = ? AND visited_at >= ?").bind(ip, at - 3600).first<{ n: number }>();
    if ((recent?.n || 0) >= 120) return reply(null, 429);
    const place = await locate(request, env, ip);
    const id = crypto.randomUUID();
    const token = await signToken({ scope: "visit", id, exp: at + 86400 }, env);
    const playerToken = await signToken({ scope: "player", id: playerId, exp: at + 365 * 86400 }, env);
    await env.DB.batch([
      env.DB.prepare(`INSERT INTO players (id, first_seen, last_seen, sessions) VALUES (?, ?, ?, 1)
        ON CONFLICT(id) DO UPDATE SET last_seen = MAX(players.last_seen, excluded.last_seen), sessions = players.sessions + 1`)
        .bind(playerId, at, at),
      env.DB.prepare("INSERT INTO visits (id, visited_at, ip, country, region, city, name, browser, player_id, last_seen) VALUES (?, ?, ?, ?, ?, ?, '', ?, ?, ?)")
        .bind(id, at, ip, place.country, place.region, place.city, browserName(request.headers.get("user-agent") || ""), playerId, at),
      env.DB.prepare("DELETE FROM visits WHERE visited_at < ?").bind(at - 90 * 86400),
    ]);
    return reply({ token, playerToken, playerId });
  }
  if (route === "/name") {
    const claim = await verifyToken(bearer, "visit", env);
    if (!claim) return reply(null, 401);
    const input = await body(request);
    const name = clean(input.name, 60);
    if (!name) return reply({ error: "Enter a name" }, 400);
    await env.DB.batch([
      env.DB.prepare("UPDATE visits SET name = ? WHERE id = ?").bind(name, claim.id),
      env.DB.prepare("UPDATE players SET name = ? WHERE id = (SELECT player_id FROM visits WHERE id = ?)").bind(name, claim.id),
    ]);
    return reply(null, 204);
  }
  if (route === "/activity") {
    const claim = await verifyToken(bearer, "visit", env);
    if (!claim) return reply(null, 401);
    return reply(null, await recordActivity(env, claim.id, await body(request), at));
  }
  if (route === "/login") {
    if (!env.VISITOR_PASSWORD || !env.TOKEN_SECRET) return reply(null, 503);
    const attempts = await env.DB.prepare("SELECT COUNT(*) AS n FROM login_attempts WHERE ip = ? AND at > ?").bind(ip, at - 900).first<{ n: number }>();
    if ((attempts?.n || 0) >= 8) return reply({ error: "Too many attempts. Try again in 15 minutes." }, 429);
    await env.DB.batch([
      env.DB.prepare("INSERT INTO login_attempts (id, ip, at) VALUES (?, ?, ?)").bind(crypto.randomUUID(), ip, at),
      env.DB.prepare("DELETE FROM login_attempts WHERE at < ?").bind(at - 900),
    ]);
    const input = await body(request);
    if (typeof input.password !== "string" || !await passwordMatches(input.password, env.VISITOR_PASSWORD)) return reply({ error: "Incorrect password" }, 401);
    return reply({ token: await signToken({ scope: "report", id: crypto.randomUUID(), exp: at + 7200 }, env) });
  }
  return reply(null, 404);
}
