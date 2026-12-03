import type { VisitorEnv } from "./visitors";

export const maps = ["MAP01", "MAP02", "MAP09", "MAP10", "MAP03", "MAP04", "MAP11", "MAP05", "MAP06", "MAP07", "MAP08"];
const statuses = new Set(["loading", "title", "playing", "paused", "background", "stalled"]);
// Accept only collector categories, never raw exception messages or URLs.
const startupErrors = new Set([
  "Engine script failed to load", "Game data could not download", "WebAssembly runtime failed",
  "WebGL graphics failed", "Out of memory", "Game script error", "Game engine stopped",
  "JavaScript startup error", "Unexpected startup promise rejection",
]);
const integer = (value: unknown, max: number) => typeof value === "number" && Number.isFinite(value) ? Math.max(0, Math.min(max, Math.floor(value))) : 0;

export async function recordActivity(env: VisitorEnv, visitId: string, input: Record<string, unknown>, at: number) {
  const db = env.DB!;
  const visit = await db.prepare("SELECT player_id, visited_at, last_seen, seq FROM visits WHERE id = ?").bind(visitId)
    .first<{player_id: string | null; visited_at: number; last_seen: number; seq: number}>();
  if (!visit?.player_id) return 404;
  const seq = integer(input.seq, 10000000);
  if (!seq || seq <= visit.seq) return 204;
  if (visit.seq && at - visit.last_seen < 2) return 429;
  const elapsed = integer(input.elapsedMs, Math.max(0, at - visit.visited_at + 5) * 1000);
  const focused = integer(input.focusedMs, elapsed), play = integer(input.playMs, focused);
  const map = typeof input.map === "string" && /^MAP(?:0[1-9]|1[0-2])$/.test(input.map) ? input.map : "";
  const assisted = input.assisted === true ? 1 : 0;
  // Older collectors omit diagnostics. Preserve their stored values and retain
  // evidence that the engine ran even when a later heartbeat cannot observe it.
  const status = typeof input.status === "string" && statuses.has(input.status) ? input.status : null;
  const startupError = typeof input.startupError === "string" && startupErrors.has(input.startupError) ? input.startupError : null;
  const engineSeen = input.engineSeen === true ? 1 : 0;
  // All updates are one transaction. Cumulative counters and the sequence guard
  // make retries, out-of-order heartbeats and concurrent requests idempotent.
  const statements = [db.prepare(`UPDATE players SET
    elapsed_ms = elapsed_ms + MAX(0, ? - (SELECT elapsed_ms FROM visits WHERE id = ?)),
    focused_ms = focused_ms + MAX(0, ? - (SELECT focused_ms FROM visits WHERE id = ?)),
    play_ms = play_ms + MAX(0, ? - (SELECT play_ms FROM visits WHERE id = ?)),
    last_seen = MAX(last_seen, ?), assisted = MAX(assisted, ?)
    WHERE id = ? AND EXISTS (SELECT 1 FROM visits WHERE id = ? AND seq < ?)`)
    .bind(elapsed, visitId, focused, visitId, play, visitId, at, assisted, visit.player_id, visitId, seq)];
  const levels = Array.isArray(input.levels) ? input.levels.slice(0, 12) : [];
  const seen = new Set<string>();
  for (const value of levels) {
    if (!value || typeof value !== "object") continue;
    const level = value as {map?: unknown; score?: unknown};
    if (typeof level.map !== "string" || !maps.includes(level.map) || seen.has(level.map)) continue;
    seen.add(level.map);
    statements.push(db.prepare(`INSERT INTO player_levels (player_id, map, score, completed_at)
      SELECT ?, ?, ?, ? FROM visits WHERE id = ? AND seq < ?
      ON CONFLICT(player_id, map) DO UPDATE SET score = MAX(player_levels.score, excluded.score)`)
      .bind(visit.player_id, level.map, integer(level.score, 100000), at, visitId, seq));
  }
  statements.push(db.prepare(`UPDATE visits SET elapsed_ms = MAX(elapsed_ms, ?), focused_ms = MAX(focused_ms, ?),
    play_ms = MAX(play_ms, ?), last_seen = ?, current_map = ?, seq = ?,
    status = COALESCE(?, status), startup_error = COALESCE(?, startup_error), engine_seen = MAX(engine_seen, ?)
    WHERE id = ? AND seq < ?`)
    .bind(elapsed, focused, play, at, map, seq, status, startupError, engineSeen, visitId, seq));
  await db.batch(statements);
  return 204;
}

export async function readAnalytics(env: VisitorEnv) {
  const db = env.DB!;
  const generatedAt = Math.floor(Date.now() / 1000);
  const since = generatedAt - 90 * 86400;
  const [summary, players, visits, levels] = await Promise.all([
    db.prepare(`SELECT COUNT(*) AS players, COALESCE(SUM(sessions),0) AS sessions,
      COALESCE(SUM(CASE WHEN sessions > 1 THEN 1 ELSE 0 END),0) AS returning_players,
      COALESCE(SUM(elapsed_ms),0) AS elapsed_ms, COALESCE(SUM(focused_ms),0) AS focused_ms,
      COALESCE(SUM(play_ms),0) AS play_ms FROM players`).first(),
    db.prepare(`SELECT p.*, COALESCE(l.levels,0) AS levels, COALESCE(l.score,0) AS score,
      (SELECT country FROM visits WHERE player_id=p.id ORDER BY visited_at DESC LIMIT 1) AS country,
      (SELECT ip FROM visits WHERE player_id=p.id ORDER BY visited_at DESC LIMIT 1) AS ip
      FROM players p LEFT JOIN (SELECT player_id, COUNT(*) AS levels, SUM(score) AS score FROM player_levels GROUP BY player_id) l
      ON l.player_id=p.id ORDER BY levels DESC, score DESC, p.last_seen DESC, p.id LIMIT 1000`).all(),
    db.prepare(`SELECT id, visited_at, ip, country, region, city, name, browser, player_id,
      last_seen, elapsed_ms, focused_ms, play_ms, current_map, status, startup_error, engine_seen FROM visits
      WHERE visited_at >= ? ORDER BY visited_at DESC, last_seen DESC, id LIMIT 1000`).bind(since).all(),
    db.prepare(`SELECT l.* FROM player_levels l JOIN players p ON p.id=l.player_id
      WHERE p.id IN (SELECT p2.id FROM players p2 LEFT JOIN player_levels x ON x.player_id=p2.id
        GROUP BY p2.id ORDER BY COUNT(x.map) DESC, COALESCE(SUM(x.score),0) DESC, p2.last_seen DESC, p2.id LIMIT 1000)`).all(),
  ]);
  return {summary, players: players.results, visits: visits.results, levels: levels.results, totalLevels: maps.length, generatedAt};
}
