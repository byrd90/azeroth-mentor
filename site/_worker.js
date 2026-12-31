// am.byrd90.com site worker (rewritten Dec 31 2026 after the original was lost with the workspace).
// It serves the counters (/api/stats), takes error reports (/api/report), joins the two halves of the addon zip,
// hands out AM Updater as a download, and counts each PC running AM Updater once per day without keeping its address.
// Everything else is a plain file of the site. Every database step is optional: if it fails, the file is still served.
const CURSE = "https://api.cfwidget.com/wow/addons/azeroth-mentor-new-player-guide";
const now = () => Math.floor(Date.now() / 1000);
const dayOf = (t) => new Date(t * 1000).toISOString().slice(0, 10);
const hex = (buf) => [...new Uint8Array(buf)].map((b) => b.toString(16).padStart(2, "0")).join("");
const text = (body, status = 200, extra = {}) => new Response(body, { status, headers: { "content-type": "text/plain; charset=utf-8", "cache-control": "no-store", "x-content-type-options": "nosniff", ...extra } });

async function bump(env, k) {
  if (!env.DB) return;
  try { await env.DB.prepare("INSERT INTO counts(k,n) VALUES(?1,1) ON CONFLICT(k) DO UPDATE SET n=n+1").bind(k).run(); } catch (e) {}
}
// users who checked in at least twice that day, half an hour or more apart ("counted from its second hourly check")
const USERS = "at - first >= 1800";
// today's random key; when a new day starts, yesterday's number is kept and its key and scrambled addresses are thrown away
async function todayKey(env, day) {
  let row = await env.DB.prepare("SELECT key FROM days WHERE day=?1").bind(day).first();
  if (row && row.key) return row.key;
  const old = await env.DB.prepare("SELECT day FROM days WHERE key IS NOT NULL AND day<?1").bind(day).all();
  for (const r of old.results || []) {
    const c = await env.DB.prepare(`SELECT COUNT(*) c FROM seen WHERE day=?1 AND ${USERS}`).bind(r.day).first();
    await env.DB.batch([
      env.DB.prepare("UPDATE days SET n=?2, key=NULL WHERE day=?1").bind(r.day, (c && c.c) || 0),
      env.DB.prepare("DELETE FROM seen WHERE day=?1").bind(r.day),
    ]);
  }
  await env.DB.prepare("DELETE FROM seen WHERE day<?1").bind(day).run();
  const key = crypto.randomUUID();
  await env.DB.prepare("INSERT INTO days(day,key,n) VALUES(?1,?2,0) ON CONFLICT(day) DO UPDATE SET key=COALESCE(days.key, excluded.key)").bind(day, key).run();
  row = await env.DB.prepare("SELECT key FROM days WHERE day=?1").bind(day).first();
  return row && row.key;
}
async function checkIn(request, env) {
  if (!env.DB) return;
  try {
    const t = now(), day = dayOf(t), key = await todayKey(env, day);
    const ip = request.headers.get("cf-connecting-ip") || "";
    if (!key || !ip) return;
    const h = hex(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(key + "|" + ip))).slice(0, 16);
    await env.DB.prepare("INSERT INTO seen(day,h,at,first) VALUES(?1,?2,?3,?3) ON CONFLICT(day,h) DO UPDATE SET at=excluded.at").bind(day, h, t).run();
  } catch (e) {}
}
async function refreshCurse(env, t) {
  try {
    await env.DB.prepare("INSERT INTO counts(k,n) VALUES('curseAt',?1) ON CONFLICT(k) DO UPDATE SET n=excluded.n").bind(t).run();      // first, so a slow answer is not asked for twice
    const r = await fetch(CURSE, { headers: { "user-agent": "am.byrd90.com" } });
    if (!r.ok) return;
    const d = await r.json();
    const total = d && d.downloads && Number(d.downloads.total);
    const m = d && d.download && /(\d+\.\d+\.\d+)/.exec(String(d.download.display || d.download.name || ""));
    const st = [];
    if (Number.isFinite(total) && total > 0) st.push(env.DB.prepare("INSERT INTO counts(k,n) VALUES('curse',?1) ON CONFLICT(k) DO UPDATE SET n=MAX(n, excluded.n)").bind(Math.floor(total)));
    if (m) st.push(env.DB.prepare("INSERT INTO counts(k,n) VALUES('curseVer',?1) ON CONFLICT(k) DO UPDATE SET n=excluded.n").bind(m[1]));
    if (st.length) await env.DB.batch(st);
  } catch (e) {}
}
async function stats(env, ctx) {
  const out = { curse: 0, version: "", site: 0, app: 0, updates: 0, now: 0, today: 0, yesterday: 0, since: "" };
  if (env.DB) {
    try {
      const t = now(), day = dayOf(t), yday = dayOf(t - 86400), c = {};
      const rows = await env.DB.prepare("SELECT k, n FROM counts").all();
      for (const r of rows.results || []) c[r.k] = r.n;
      out.curse = Number(c.curse) || 0; out.version = String(c.curseVer || ""); out.site = Number(c.zip) || 0; out.app = Number(c.app) || 0; out.updates = Number(c.updates) || 0;
      const a = await env.DB.prepare(`SELECT COUNT(*) c FROM seen WHERE day=?1 AND ${USERS}`).bind(day).first();
      const b = await env.DB.prepare(`SELECT COUNT(*) c FROM seen WHERE day=?1 AND ${USERS} AND at>=?2`).bind(day, t - 4500).first();
      const y = await env.DB.prepare("SELECT n FROM days WHERE day=?1").bind(yday).first();
      const s = await env.DB.prepare("SELECT MIN(day) d FROM days").first();
      out.today = (a && a.c) || 0; out.now = (b && b.c) || 0; out.yesterday = (y && y.n) || 0; out.since = (s && s.d) || "";
      if (t - (Number(c.curseAt) || 0) > 3600) ctx.waitUntil(refreshCurse(env, t));
    } catch (e) {}
  }
  return new Response(JSON.stringify(out), { headers: { "content-type": "application/json", "cache-control": "public, max-age=60", "x-content-type-options": "nosniff" } });
}
async function report(request, env) {
  if (request.method !== "POST") return text("Send the report with POST.", 405);
  if (!env.DB) return text("Reports cannot be taken right now. Please try again later.", 503);
  let body = "";
  try { body = (await request.text()).replace(/\r\n/g, "\n").trim(); } catch (e) {}
  if (!body) return text("The report is empty.", 400);
  if (body.length > 40000) return text("The report is too long.", 413);
  try {
    const t = now(), day = dayOf(t);
    const n = await env.DB.prepare("SELECT COUNT(*) c FROM reports WHERE day=?1").bind(day).first();
    if (n && n.c >= 500) return text("Too many reports today. Please try again tomorrow.", 429);
    const m = /Mentor (\d+(?:\.\d+){1,3})/.exec(body);
    const id = hex(crypto.getRandomValues(new Uint8Array(6)));
    await env.DB.batch([
      env.DB.prepare("INSERT INTO reports(id,day,ver,text) VALUES(?1,?2,?3,?4)").bind(id, day, m ? m[1] : "", body),
      env.DB.prepare("DELETE FROM reports WHERE day<?1").bind(dayOf(t - 180 * 86400)),      // reports are kept for 180 days
    ]);
    return text("ok " + id);
  } catch (e) { return text("Could not save the report. Please try again later.", 500); }
}
async function asset(env, request, path) { const u = new URL(request.url); u.pathname = path; u.search = ""; return env.ASSETS.fetch(new Request(u.toString(), { method: "GET" })); }
async function zip(request, env, ctx, name) {
  // a missing file comes back as the home page (status 200), so a real file is one that is not a web page
  const real = (r) => r.ok && !/text\/html/i.test(r.headers.get("content-type") || "");
  let all;
  const whole = await asset(env, request, "/updates/" + name);
  if (real(whole)) all = new Uint8Array(await whole.arrayBuffer());      // published in one piece (the GitHub workflow)
  else {                                                                // published in two halves (uploads through the dashboard)
    const p1 = await asset(env, request, "/updates/" + name + ".p1");
    const more = await asset(env, request, "/updates/" + name + ".more");
    if (!real(p1) || !real(more)) return null;
    const url = (await more.text()).trim();
    if (!/^https:\/\/[a-z0-9-]+\.byrd90-am\.pages\.dev\/updates\/[A-Za-z0-9_.-]+\.p2$/.test(url)) return null;
    const p2 = await fetch(url);
    if (!p2.ok) return text("The download is not ready. Please try again in a minute.", 503);
    const a = new Uint8Array(await p1.arrayBuffer()), b = new Uint8Array(await p2.arrayBuffer());
    all = new Uint8Array(a.length + b.length); all.set(a, 0); all.set(b, a.length);
  }
  const headers = { "content-type": "application/zip", "content-length": String(all.length), "content-disposition": `attachment; filename="${name}"`, "cache-control": "max-age=14400", "x-content-type-options": "nosniff" };
  if (request.method === "HEAD") return new Response(null, { headers });
  ctx.waitUntil(bump(env, /^AMUpdater\//.test(request.headers.get("user-agent") || "") ? "updates" : "zip"));
  return new Response(all, { headers });
}
export default {
  async fetch(request, env, ctx) {
    const url = new URL(request.url), p = url.pathname, get = request.method === "GET" || request.method === "HEAD";
    try {
      if (p === "/api/stats" && get) return await stats(env, ctx);
      if (p === "/api/report") return await report(request, env);
      if (p.startsWith("/api/")) return text("Not found.", 404);
      if (get && p === "/updates/latest.txt" && /^AMUpdater\//.test(request.headers.get("user-agent") || "")) ctx.waitUntil(checkIn(request, env));
      const m = get && /^\/updates\/([A-Za-z0-9_.-]+\.zip)$/.exec(p);
      if (m) { const r = await zip(request, env, ctx, m[1]); if (r) return r; }
      if (get && p === "/updates/AMUpdater.exe") {
        const r = await env.ASSETS.fetch(request);
        if (r.ok) {
          if (request.method === "GET") ctx.waitUntil(bump(env, "app"));
          const h = new Headers(r.headers); h.set("content-type", "application/octet-stream"); h.set("content-disposition", "attachment; filename=AMUpdater.exe"); h.set("cache-control", "no-store"); h.set("x-content-type-options", "nosniff");
          return new Response(r.body, { status: r.status, headers: h });
        }
        return r;
      }
    } catch (e) {}
    return env.ASSETS.fetch(request);
  },
};
