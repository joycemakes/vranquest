import { env } from "cloudflare:workers";
import { requireChatGPTUser } from "./chatgpt-auth";
import { readVisits, type VisitorEnv } from "../lib/visitors";
export const dynamic = "force-dynamic";
export default async function Home() {
  const user = await requireChatGPTUser("/");
  const config = env as VisitorEnv;
  if (!config.OWNER_EMAIL || user.email.toLowerCase() !== config.OWNER_EMAIL.toLowerCase()) {
    return <main><h1>Private visitor list</h1><p>Sign in with the site owner's account to view this page.</p><a href="/signout-with-chatgpt?return_to=%2F" target="_top">Switch account</a></main>;
  }
  const visits = await readVisits(config);
  const countries = new Intl.DisplayNames(["en-GB"], { type: "region" });
  return <main>
    <header><div><p className="eyebrow">VRANQUEST</p><h1>Website visitors</h1></div><a className="button" href="/">Refresh</a></header>
    <p className="intro">The latest {visits.length} visits to vranquest.com. Locations are approximate.</p>
    <div className="table-wrap"><table><thead><tr><th>Visit time (UK)</th><th>Name</th><th>IP address</th><th>Country</th><th>City / region</th></tr></thead><tbody>
      {visits.map(visit => <tr key={visit.id}>
        <td>{new Date(visit.visited_at * 1000).toLocaleString("en-GB", { timeZone: "Europe/London", dateStyle: "medium", timeStyle: "short" })}</td>
        <td>{visit.name || "Not entered"}</td>
        <td className="ip">{visit.ip}</td>
        <td>{/^[A-Z]{2}$/.test(visit.country) ? countries.of(visit.country) : "Unknown"}</td>
        <td>{[visit.city, visit.region].filter(Boolean).filter((part, i, all) => all.indexOf(part) === i).join(", ") || "Unknown"}</td>
      </tr>)}
      {!visits.length && <tr><td colSpan={5} className="empty">No visits recorded yet.</td></tr>}
    </tbody></table></div>
    <footer>Private to your account. Showing up to 500 visits from the last 90 days. An IP address can be shared by several people.</footer>
  </main>;
}
