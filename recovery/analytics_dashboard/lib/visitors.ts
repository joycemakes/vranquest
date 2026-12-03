export type Visit = { id: string; visited_at: number; ip: string; country: string; region: string; city: string; name: string; browser: string };
export type VisitorEnv = { DB?: D1Database; OWNER_EMAIL?: string };
const retentionSeconds = 90 * 24 * 60 * 60;

export function isOwner(headers: Headers, env: VisitorEnv): boolean {
  return Boolean(env.OWNER_EMAIL && headers.get("oai-authenticated-user-id") &&
    headers.get("oai-authenticated-user-email")?.toLowerCase() === env.OWNER_EMAIL.toLowerCase());
}

export async function readVisits(env: VisitorEnv) {
  if (!env.DB) throw new Error("Visitor storage is unavailable");
  return (await env.DB.prepare("SELECT id, visited_at, ip, country, region, city, name, browser FROM visits WHERE visited_at >= ? ORDER BY visited_at DESC LIMIT 500")
    .bind(Math.floor(Date.now() / 1000) - retentionSeconds).all<Visit>()).results;
}
