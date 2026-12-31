"use strict";
// The police computer. The page holds a copy of the files and asks once a second for what is new (/api/news).
// Text always goes in as text, never as HTML: names and reports cannot run anything.
const S = { rev: 0, boot: "", live: {}, db: {}, local: false, lan: null, at: 0, ok: true, first: true, pin: false, waiting: {}, unseen: 0 };

// ---------------------------------------------------------------- small helpers
function h(tag, props, ...inside) {
  const e = document.createElement(tag), late = {};
  for (const [k, v] of Object.entries(props || {})) {
    if (v === undefined || v === null || v === false) continue;
    if (k.startsWith("on")) e.addEventListener(k.slice(2), v);
    else if (["value", "checked", "selected", "disabled", "required", "maxLength"].includes(k)) late[k] = v;
    else e.setAttribute(k, v === true ? "" : v);
  }
  for (const i of inside.flat(5)) if (i !== null && i !== undefined && i !== false) e.append(i);
  return Object.assign(e, late);
}
const arr = (v) => (Array.isArray(v) ? v : []); // the game writes an empty list as {}
const live = (key) => S.live[key];
const entry = (into, id) => S.db[into]?.[id];
const all = (into) => Object.entries(S.db[into] || {}).map(([id, v]) => ({ ...v, id }));
const sorted = (into, by = "created") => all(into).sort((a, b) => (b[by] || 0) - (a[by] || 0));
const some = (list) => (list.length ? list : h("div", { class: "empty" }, T("nothing")));
const chip = (text, kind) => h("span", { class: "chip " + (kind || "") }, text);
const money = (n) => (n < 0 ? "-$" : "$") + Math.abs(n || 0).toLocaleString(lang);
const go = (to) => { if (location.hash === to) draw(); else location.hash = to; };
const placeName = (code) => (!code || code === "none" ? "" : String(code).replace(/_/g, " ").replace(/\b\w/g, (c) => c.toUpperCase()));
const panel = (title, ...inside) => h("section", { class: "panel" }, title && h("h2", {}, title), inside);
const facts = (...pairs) => h("dl", {}, pairs.filter((p) => p && p[1] !== undefined && p[1] !== null && p[1] !== "").map(([k, v]) => [h("dt", {}, k), h("dd", {}, v)]));

function when(t) {
  if (!t) return "";
  const d = new Date(t), today = new Date().toDateString() === d.toDateString();
  return d.toLocaleString(lang, today ? { hour: "2-digit", minute: "2-digit" } : { day: "2-digit", month: "2-digit", hour: "2-digit", minute: "2-digit" });
}
function toast(text, bad, href) {
  const e = h(href ? "a" : "div", { class: "toast" + (bad ? " bad" : ""), href }, text);
  document.getElementById("toasts").append(e);
  setTimeout(() => e.remove(), 7000);
}

// ---------------------------------------------------------------- talking to the game
async function post(path, body) {
  try {
    const r = await fetch(path, { method: "POST", headers: { "X-VCPDFR": "1", "Content-Type": "application/json" }, body: JSON.stringify(body) });
    return await r.json();
  } catch { return { ok: false, why: "failed" }; }
}
async function order(id, value, page) { // an order for the game; its answer comes with the news
  const r = await post("/api/do", { id, value, page });
  if (r.ok && r.n) S.waiting[r.n] = Date.now();
  else if (!r.ok) toast(T(TEXT[r.why] ? r.why : "failed"), true);
  return r.ok;
}
const press = (page, id, i, v) => order("press", { id, i, v }, page); // a row of the radio: by its place i or its value v
async function save(into, id, value, filed) {
  const r = await post("/api/save", { into, id, value, filed: filed === true });
  if (r.ok) (S.db[into] ||= {})[id] = { created: Date.now(), ...entry(into, id), ...value };
  else toast(T(TEXT[r.why] ? r.why : "failed"), true);
  return r.ok;
}
const remover = (into, id, to) => h("button", { type: "button", class: "danger", onclick: async () => {
  if (!confirm(T("sure"))) return;
  if ((await post("/api/delete", { into, id })).ok) { delete S.db[into]?.[id]; go(to); } else toast(T("failed"), true);
} }, T("delete"));

async function news() {
  let changed = false;
  try {
    const r = await fetch(`/api/news?rev=${S.rev}&boot=${S.boot}`, { signal: AbortSignal.timeout(5000) });
    if (r.status === 401) { changed = !S.pin; S.pin = true; }
    else {
      const n = await r.json();
      if (n.whole) { S.live = {}; S.db = {}; }
      const fresh = [];
      Object.assign(S.live, n.live);
      for (const [into, id, value] of n.entries) {
        const c = (S.db[into] ||= {});
        if (value === null) delete c[id];
        else { if (into === "log" && !c[id]) fresh.push({ ...value, id }); c[id] = value; }
      }
      changed = S.pin || !S.ok || n.whole || n.entries.length > 0 || Object.keys(n.live).length > 0 || JSON.stringify(n.lan) !== JSON.stringify(S.lan);
      Object.assign(S, { rev: n.rev, boot: n.boot, local: n.local, lan: n.lan, ok: true, pin: false, at: Date.now() });
      if (n.live.state) setLanguage(n.live.state.lang);
      if (!S.first) fresh.sort((a, b) => a.created - b.created).slice(-4).forEach(speak);
      for (const a of arr(n.live.answers)) if (S.waiting[a.n]) { delete S.waiting[a.n]; if (a.text) toast(a.text, !a.ok); }
      S.first = false;
    }
  } catch { changed = S.ok; S.ok = false; }
  // never under somebody's hands: a form that is open stays as it is
  if (changed) { top_(); nav(); if (!document.querySelector("#main [data-edit]") && !(S.typing && Date.now() - S.typing < 1500)) draw(true); }
  setTimeout(news, S.ok ? 1000 : 3000);
}
function speak(l) {
  if (l.alert) toast(`${T("j_" + l.kind)}: ${lineText(l)}`, ["stolen", "warrant"].includes(l.verdict) || (l.kind === "id" && l.alert), linkOf(l));
}

// ---------------------------------------------------------------- shared pieces
const V_KIND = { stolen: "bad", warrant: "bad", papers: "warn", ok: "good" };
const doc = (value) => chip(T(value || "None"), value === "Valid" ? "good" : "bad");
const statusOf = (c) => (c.status === "custody" && c.booked ? "waiting" : c.status || "custody");
const STATUS = { custody: "info", waiting: "warn", charged: "good", part: "warn", dismissed: "bad" };
const caseName = (c) => (c.name === "X" ? T("unknown_person") : c.name);
const evidenceOf = (c) => all("evidence").filter((e) => (c.token && e.token === c.token) || (c.scene && e.scene === c.scene)).sort((a, b) => a.created - b.created);

function lineText(l) {
  if (l.kind === "xp") return `${l.xp >= 0 ? "+" : ""}${l.xp} XP${l.pay ? "  " + money(l.pay) : ""}`;
  if (l.kind === "duty") return T(l.on ? "switched_on" : "switched_off");
  if (l.kind === "verdict") return `${l.who === "X" ? T("unknown_person") : l.who}: ${T("s_" + l.result)}`;
  if (l.kind === "evidence") return `${l.count} · ${T("where_" + l.where)}`;
  if (l.kind === "search") return `${l.who}: ${l.text || T("nothing_found")}`;
  if (l.kind === "ticket") return `${l.who}: ${l.text}, ${money(l.fine)}`;
  if (l.kind === "plate") return `${l.plate}: ${T("v_" + l.verdict)}`;
  return l.text || "";
}
function linkOf(l) {
  const to = l.case ? ["cases", l.case] : l.report ? ["reports", l.report] : l.plate && entry("cars", l.plate) ? ["cars", l.plate] : l.who && entry("people", l.who) ? ["people", l.who] : l.call ? ["calls", l.call] : null;
  return to ? `#/${to[0]}/${encodeURIComponent(to[1])}` : l.photo ? "#/evidence" : undefined;
}
const journalLine = (l) => { const href = linkOf(l); return h(href ? "a" : "div", { class: "item", href }, h("span", { class: "chip" }, T("j_" + l.kind)), h("span", { class: "grow" }, lineText(l)), h("span", { class: "t" }, when(l.created || l.t))); };

const FACE = "M12 12a5 5 0 1 0 0-10 5 5 0 0 0 0 10Zm0 2c-5 0-10 2.6-10 6.5V24h20v-3.5C22 16.6 17 14 12 14Z";
function face() {
  const s = document.createElementNS("http://www.w3.org/2000/svg", "svg"), p = document.createElementNS("http://www.w3.org/2000/svg", "path");
  s.setAttribute("viewBox", "0 0 24 24"); s.setAttribute("aria-hidden", "true"); p.setAttribute("d", FACE); s.append(p);
  return s;
}
const idCard = (name, p) => h("div", { class: "card" }, h("div", { class: "face" }, face()), h("div", { class: "body" }, h("div", { class: "band" }, "LEONIDA · " + T("license")), h("div", { class: "name" }, name),
  h("dl", {}, [["born", `${p.dob} (${p.age})`], ["address", p.address], ["number", p.dl], ["expires", p.exp]].map(([k, v]) => [h("dt", {}, T(k)), h("dd", {}, v)])),
  h("div", { class: "row", style: "margin-top:8px;color:var(--text)" }, doc(p.license), p.warrant && chip(`${T("warrant")}: ${p.warrant_for || ""}`, "bad"))));
const carFacts = (plate, c) => facts([T("model"), c.model], [T("owner"), entry("people", c.owner) ? h("a", { href: "#/people/" + encodeURIComponent(c.owner) }, c.owner) : c.owner], [T("registration"), h("span", { class: "row" }, doc(c.registration), c.reg_exp)],
  [T("insurance"), doc(c.insurance)], [T("area"), placeName(c.seen)]);

function big(src) {
  const d = h("dialog", { onclick: () => d.close(), onclose: () => d.remove() }, h("img", { src, alt: "" }));
  document.body.append(d); d.showModal();
}
function thing(e) {
  const shot = e.photo && entry("photos", e.photo)?.ok ? `/photos/${e.photo}.jpg` : null;
  return h("div", { class: "thing " + (e.status || "") }, h("img", { src: shot || `/items/${e.item}.png`, class: shot ? "shot" : "", alt: e.name, onclick: shot ? () => big(shot) : undefined, onerror: (x) => { x.target.src = "/items/evidence.png"; } }),
    h("div", {}, h("b", {}, e.name), h("div", { class: "muted" }, T("where_" + (e.status || "hand"))), h("div", { class: "muted" }, e.who ? `${T("found_on")} ${e.who}` : e.scene ? T("crime_scene") : "")));
}
const snapshots = (list) => list.filter((p) => p.ok).map((p) => h("div", { class: "thing" }, h("img", { class: "shot", src: `/photos/${p.id}.jpg`, alt: T("j_photo"), onclick: () => big(`/photos/${p.id}.jpg`) }), h("div", {}, h("b", {}, T("j_photo")), h("div", { class: "muted" }, when(p.created)))));
// photos taken by hand, without a piece of evidence of their own
const loosePhotos = () => { const used = new Set(all("evidence").map((e) => e.photo)); return sorted("photos").filter((p) => !used.has(p.id)); };

const departments = () => all("departments").sort((a, b) => a.order - b.order);
const department = () => all("departments").find((d) => d.active);

// ---------------------------------------------------------------- pages
const duty = () => live("state")?.duty && live("state").duty !== "off";

function overview() {
  const s = live("state");
  if (!s) return h("div", { class: "empty" }, T("waiting_game"));
  const offer = s.offer && entry("calls", s.offer), call = s.call && entry("calls", s.call), shown = live("id")?.name, name = s.stop?.name || (s.stop && shown === s.stop.name ? shown : null);
  const person = name && entry("people", name), car = s.stop?.plate && entry("cars", s.stop.plate);
  return [h("h1", {}, T("home")), h("div", { class: "grid" },
    offer && h("section", { class: "panel offer wide" }, h("h2", {}, T("offer")), h("div", { class: "big" }, offer.title), h("p", {}, offer.brief), offer.place && h("p", { class: "muted" }, offer.place),
      h("div", { class: "row" }, h("button", { class: "main", onclick: () => press("central", "accept") }, T("accept")), h("button", { onclick: () => press("central", "decline") }, T("decline")))),
    panel(T("current_call"), call ? [h("div", { class: "big" }, call.title), h("p", {}, call.brief), h("div", { class: "row" }, chip(T(s.activity === "patrol" ? "c_active" : s.activity), s.activity === "pursuit" || s.activity === "shootout" ? "bad" : "info"), h("a", { href: "#/calls/" + call.id }, T("journal")))] : h("p", { class: "muted" }, T("no_call")),
      s.evidence_due && h("p", { class: "gap" }, chip(T("evidence"), "warn"), " ", T("evidence_due")),
      call && s.activity !== "patrol" && h("div", { class: "gap" }, h("button", { onclick: () => press("central", "end") }, T("end_call")))),
    s.stop && h("section", { class: "panel" + (person?.warrant || car?.stolen ? " alarm" : "") }, h("h2", {}, T("person_here")),
      person ? [idCard(name, person), h("p", { class: "gap" }, h("a", { href: "#/people/" + encodeURIComponent(name) }, T("history")))] : h("p", { class: "muted" }, T("ask_id")),
      s.stop.plate && h("div", { class: "gap" }, h("div", { class: "row" }, h("b", { class: "big" }, s.stop.plate), car && chip(T("v_" + car.verdict), V_KIND[car.verdict])), car && carFacts(s.stop.plate, car))),
    duty() && panel(T("quick"), h("div", { class: "row" }, [["backup", "support", "unit", "assist"], ["ambulance", "support", "service", "ems"], ["tow", "support", "service", "tow"], ["transport", "support", "transport"], ["check_plate", "plates", "plate_check"]].map(([t, page, id, v]) =>
      h("button", { onclick: () => press(page, id, undefined, v) }, T(t))), h("button", { onclick: () => order("photo") }, T("photo")))),
    panel(T("this_shift"), figures(live("shift") || {})),
    h("section", { class: "panel wide" }, h("h2", {}, T("journal")), h("div", { class: "list" }, some(sorted("log").filter((l) => l.kind !== "xp").slice(0, 12).map(journalLine)))))];
}
const figures = (f) => facts([T("time"), T("minutes", Math.floor((f.secs || 0) / 60))], ["XP", f.xp ?? 0], [T("pay"), money(f.pay)], [T("arrests"), f.arrests ?? 0], [T("citations"), f.citations ?? 0], [T("pursuits"), f.pursuits ?? 0], [T("won"), f.cases_ok ?? 0], [T("lost_cases"), f.cases_lost ?? 0]);

const C_KIND = { offered: "warn", active: "info", done: "good", missed: "" };
const calls = () => [h("h1", {}, T("calls")), h("div", { class: "list" }, some(sorted("calls").slice(0, 150).map((c) => h("a", { class: "item", href: "#/calls/" + c.id }, h("div", { class: "grow" }, h("b", {}, c.title), h("div", { class: "muted small" }, [c.place, placeName(c.area)].filter(Boolean).join(" · "))),
  chip(T("c_" + c.status), C_KIND[c.status]), h("span", { class: "t" }, when(c.created))))))];
function callFile(id) {
  const c = entry("calls", id);
  if (!c) return some([]);
  const until = c.status === "done" ? c.changed : Infinity;
  const lines = sorted("log").filter((l) => l.created >= c.created - 500 && l.created <= until + 1500).reverse(), files = sorted("cases").filter((x) => x.call === id), shots = all("photos").filter((p) => p.call === id && p.ok);
  return [h("h1", {}, c.title), h("div", { class: "grid" }, panel(null, h("p", {}, c.brief), facts([T("f_date"), when(c.created)], [T("f_place"), c.place], [T("area"), placeName(c.area)]), h("div", { class: "gap" }, chip(T("c_" + c.status), C_KIND[c.status]))),
    files.length > 0 && panel(T("cases"), h("div", { class: "list" }, files.map(caseLine))), shots.length > 0 && panel(T("j_photo"), h("div", { class: "things" }, snapshots(shots))),
    h("section", { class: "panel wide" }, h("h2", {}, T("journal")), h("div", { class: "list" }, some(lines.map(journalLine)))))];
}

// one career for each department, the game keeps it (carriere/departments.luau)
const LIFE = ["shifts", "secs", "calls", "arrests", "citations", "warnings", "pursuits", "shootouts", "evidence", "won", "lost", "force", "earned", "best_shift"];
const lifeText = (k, n) => (k === "secs" ? T("hours", Math.floor(n / 3600), two(Math.floor(n / 60) % 60)) : k === "earned" ? money(n) : k === "best_shift" ? `${n} XP` : String(n));
const RANKS = [[0, "Cadet"], [250, "Officer I"], [500, "Officer II"], [750, "Officer III"], [1250, "Senior Officer"], [2500, "Corporal"], [3750, "Sergeant"], [5000, "Lieutenant"], [8000, "Captain"]];
function progress(xp) { // on the way to the next rank
  const next = RANKS.find(([n]) => n > xp);
  if (!next) return null;
  return h("div", { class: "gap" }, h("div", { class: "muted small" }, `${xp} / ${next[0]} XP · ${next[1]}`), h("div", { class: "steps" }, h("i", { style: `width:${(xp / next[0]) * 100}%` })));
}
// the patrol zones: every place takes the colour of the station it is nearest to, as the game does it (V.zone_at)
const COLOURS = ["#2f7cff", "#ff6fae", "#35b57a", "#ffc067", "#9db4c8", "#d8b15a", "#9b7bff", "#ff8a4c", "#4fd0e0", "#c4e06a", "#e05b63", "#6fa8ff", "#b9c7d6", "#8fd694", "#f2e07a", "#c98b5e", "#d48bff"];
function zoneMap(only) {
  const list = departments().filter((d) => d.x !== undefined), zones = list.filter((d) => !d.everywhere), s = live("state") || {};
  if (!zones.length) return null;
  const near = (x, y) => zones.reduce((a, d) => { const n = (d.x - x) ** 2 + (d.y - y) ** 2; return n < a[1] ? [d, n] : a; }, [null, Infinity])[0];
  const points = PLACES.map(([x, y]) => [x * 10, y * 10]), xs = [...points, ...list.map((d) => [d.x, d.y])], pad = 500;
  const x0 = Math.min(...xs.map((p) => p[0])) - pad, x1 = Math.max(...xs.map((p) => p[0])) + pad, y0 = Math.min(...xs.map((p) => p[1])) - pad, y1 = Math.max(...xs.map((p) => p[1])) + pad + 640;
  const NS = "http://www.w3.org/2000/svg", el = (tag, props, text) => { const e = document.createElementNS(NS, tag); for (const [k, v] of Object.entries(props)) e.setAttribute(k, v); if (text) e.textContent = text; return e; };
  const svg = el("svg", { viewBox: `${x0} ${-y1} ${x1 - x0} ${y1 - y0}`, class: "map", role: "img", "aria-label": T("zones") }), mine = only ? entry("departments", only) : department();
  for (const [x, y] of points) { const d = near(x, y), on = mine?.everywhere || d === zones.find((z) => z.id === mine?.id); svg.append(el("circle", { cx: x, cy: -y, r: on ? 95 : 70, fill: COLOURS[(d.order - 1) % COLOURS.length], opacity: on ? 1 : 0.38 })); }
  for (const d of list) {
    const y = -d.y - (d.everywhere ? 640 : 0); // shares its building with the sheriff of the county
    const x = d.x - (zones.some((o) => o.order > d.order && !d.everywhere && Math.hypot(o.x - d.x, o.y - d.y) < 500) ? 460 : 0); // next to each other, both to be seen
    const a = el("a", { href: "#/career/" + d.id }); a.append(el("title", {}, d.name), el("circle", { cx: x, cy: y, r: 270, fill: "#0a131c", stroke: COLOURS[(d.order - 1) % COLOURS.length], "stroke-width": d.id === mine?.id ? 95 : 45 }), el("text", { x, y: y + 60, "text-anchor": "middle", "font-size": 175, "font-weight": 700, fill: "#eef5fb" }, d.short));
    svg.append(a);
  }
  if (s.x !== undefined) svg.append(el("circle", { cx: s.x, cy: -s.y, r: 150, fill: "#fff", stroke: "#e8343e", "stroke-width": 70 }));
  return svg;
}
const ask = (text, id, value) => async () => { if (confirm(text)) order(id, value); };
function careers() {
  const list = departments(), me = department(), busy = duty();
  if (!me) return h("div", { class: "empty" }, T("waiting_game"));
  const undo = list.find((d) => d.undo);
  return [h("h1", {}, T("career")), h("section", { class: "panel officer on" }, h("img", { class: "portrait", src: "/items/jason.png", alt: "" }), h("div", { class: "grow" }, h("div", { class: "big" }, "Jason Duval"), h("div", { class: "muted" }, `${me.rank} · ${me.name}`),
      h("div", { class: "row gap" }, chip(`${me.xp} XP`, "info"), chip(money(me.money)), chip(`${T("reputation")} ${Math.round(me.rep)}/100`)), progress(me.xp))),
    h("p", { class: "muted gap" }, T("career_info")), panel(T("zones"), zoneMap(), h("p", { class: "muted small" }, T("zones_info"))), busy && h("p", {}, chip(T("off_duty_only"), "warn")),
    h("div", { class: "grid gap" }, list.map((d) => h("a", { class: "panel officer" + (d.active ? " on" : ""), href: "#/career/" + d.id }, h("div", { class: "badge" }, d.short), h("div", { class: "grow" }, h("div", { class: "row split" }, h("b", { class: "name" }, d.name), d.active && chip(T("playing"), "good")),
      h("div", { class: "muted" }, d.figures?.shifts ? `${d.rank} · ${d.xp} XP · ${T("shifts")} ${d.figures.shifts}` : T("not_started")))))),
    h("div", { class: "row gap" }, undo && h("button", { disabled: busy, onclick: () => order("career_undo") }, `${T("undo_reset")}: ${undo.name}`), h("button", { class: "danger", disabled: busy, onclick: ask(T("sure_all"), "career_reset", "all") }, T("reset_all")))];
}
function careerFile(id) {
  const d = entry("departments", id);
  if (!d) return some([]);
  const busy = duty(), f = d.figures || {}, closed = (f.won || 0) + (f.lost || 0), files = sorted("cases").filter((c) => c.department === id), shifts = sorted("shifts").filter((x) => x.department === id);
  return [h("div", { class: "row split" }, h("h1", {}, d.name), h("div", { class: "row noprint" }, !d.active && h("button", { class: "main", disabled: busy, onclick: () => order("department", id) }, T("change_here")),
      h("button", { class: "danger", disabled: busy, onclick: ask(T("sure_reset", d.name), "career_reset", id) }, T("reset")), h("a", { class: "button", href: "#/career" }, T("back")))), busy && h("p", {}, chip(T("off_duty_only"), "warn")),
    h("div", { class: "grid" }, panel(T("rank"), h("div", { class: "big" }, d.rank), progress(d.xp), h("div", { class: "gap" }, facts(["XP", d.xp], [T("money"), money(d.money)], [T("reputation"), `${Math.round(d.rep || 0)}/100`], [T("swat_duty"), d.xp >= (d.swat_xp || 0) ? T("swat_open") : T("swat_from", d.swat_rank)]))),
      panel(T("zones"), zoneMap(id)), d.uniforms?.length > 0 && panel(T("uniforms"), h("div", { class: "row" }, d.uniforms.map((u) => chip(u)))), panel(T("stats"), h("dl", {}, LIFE.map((k) => [h("dt", {}, T("l_" + k)), h("dd", {}, lifeText(k, f[k] || 0))])), closed > 0 && h("div", { class: "gap" }, `${T("won")}: ${Math.round((f.won / closed) * 100)} %`, h("div", { class: "steps" }, h("i", { style: `width:${(f.won / closed) * 100}%` })))),
      files.length > 0 && panel(T("cases"), h("div", { class: "list" }, files.slice(0, 12).map(caseLine))),
      shifts.length > 0 && panel(T("shifts"), h("div", { class: "list" }, shifts.slice(0, 12).map((x) => h("div", { class: "item" }, h("span", { class: "grow" }, `${T("minutes", Math.floor((x.secs || 0) / 60))} · ${x.xp} XP · ${T("arrests")} ${x.arrests || 0}`), h("span", { class: "t" }, when(x.created)))))))];
}

let query = "", whose = "";
function lookup() {
  const found = h("div", { class: "grid gap" });
  const fill = () => {
    const q = query.trim().toLowerCase(), plain = (t) => t.toLowerCase().replace(/[^\p{L}\p{N}]/gu, "");
    const hit = (e) => !q || plain(e.id).includes(plain(q));
    const people = sorted("people", "changed").filter(hit).slice(0, 40), cars = sorted("cars", "changed").filter((c) => hit(c) || (q && (c.owner || "").toLowerCase().includes(q))).slice(0, 40);
    found.replaceChildren(
      panel(T("people"), h("div", { class: "list" }, some(people.map((p) => h("a", { class: "item", href: "#/people/" + encodeURIComponent(p.id) }, h("b", { class: "grow" }, p.id), p.warrant && chip(T("warrant"), "bad"), h("span", { class: "t" }, when(p.changed))))))),
      panel(T("cars"), h("div", { class: "list" }, some(cars.map((c) => h("a", { class: "item", href: "#/cars/" + encodeURIComponent(c.id) }, h("div", { class: "grow" }, h("b", {}, c.id), h("div", { class: "muted small" }, c.model)), chip(T("v_" + c.verdict), V_KIND[c.verdict]))))),
        q && !cars.length && /\d/.test(q) && h("div", { class: "gap" }, h("button", { onclick: () => order("plate", query) }, T("ask_dispatch")))));
  };
  fill();
  return [h("h1", {}, T("lookup")), h("input", { id: "q", type: "search", value: query, placeholder: T("search_hint"), "aria-label": T("search_hint"), maxLength: 80, oninput: (e) => { query = e.target.value; S.typing = Date.now(); fill(); } }), h("p", { class: "muted small gap" }, T("lookup_info")), found];
}
function personFile(id) {
  const p = entry("people", id);
  if (!p) return some([]);
  const files = sorted("cases").filter((c) => c.name === id), past = arr(p.history).slice().reverse();
  const text = (e) => (e.kind === "verdict" ? T("s_" + e.text) + penalty(e, " · ") : e.kind === "drug_test" ? T(e.bad ? "positive" : "negative") : (e.kind === "search" && !e.text ? T("nothing_found") : e.text) + (e.fine ? ", " + money(e.fine) : ""));
  return [h("div", { class: "row split" }, h("h1", {}, id), h("div", { class: "row" }, h("a", { class: "button", href: "#/reports/new/arrest?person=" + encodeURIComponent(id) }, T("r_arrest")), h("a", { class: "button", href: "#/reports/new/stop?person=" + encodeURIComponent(id) }, T("r_stop")))),
    h("div", { class: "grid" }, h("section", { class: "panel" + (p.warrant ? " alarm" : "") }, p.dl ? idCard(id, p) : h("p", { class: "muted" }, T("ask_id"))), panel(T("priors"), some(arr(p.priors).map((t) => h("p", {}, t)))),
      files.length > 0 && panel(T("cases"), h("div", { class: "list" }, files.map(caseLine))),
      panel(T("history"), h("div", { class: "list" }, some(past.map((e) => h(e.case ? "a" : "div", { class: "item", href: e.case ? "#/cases/" + e.case : undefined }, h("span", { class: "chip" + (e.bad ? " bad" : "") }, T("j_" + e.kind)), h("span", { class: "grow" }, text(e)), h("span", { class: "t" }, when(e.t))))))))];
}
function carFile(id) {
  const c = entry("cars", id);
  if (!c) return some([]);
  return [h("div", { class: "row split" }, h("h1", {}, id), h("a", { class: "button", href: "#/reports/new/impound?car=" + encodeURIComponent(id) }, T("r_impound"))), h("div", { class: "grid" }, h("section", { class: "panel" + (c.stolen ? " alarm" : "") }, h("p", {}, chip(T("v_" + c.verdict), V_KIND[c.verdict])), carFacts(id, c)),
    panel(T("history"), h("div", { class: "list" }, some(arr(c.history).slice().reverse().map((e) => h("div", { class: "item" }, h("span", { class: "grow" }, `${e.who}: ${e.text}`), money(e.fine), h("span", { class: "t" }, when(e.t))))))))];
}
function reader() {
  const on = live("state")?.alpr;
  return [h("div", { class: "row split" }, h("h1", {}, T("alpr")), h("button", { class: on ? "main" : "", "aria-pressed": String(!!on), onclick: () => order("alpr", !on) }, T(on ? "switched_on" : "switched_off"))), h("p", { class: "muted" }, T("alpr_info")),
    h("div", { class: "list" }, some(arr(live("alpr")).map((r) => h("a", { class: "item", href: "#/cars/" + encodeURIComponent(r.plate) }, h("b", { class: "big" }, r.plate), h("span", { class: "grow muted" }, r.model), chip(T("v_" + r.verdict), V_KIND[r.verdict])))))];
}

const caseLine = (c) => h("a", { class: "item", href: "#/cases/" + c.id }, h("div", { class: "grow" }, h("b", {}, caseName(c)), h("div", { class: "muted small" }, arr(c.charges).map((x) => x.text).join(", ") || c.title)), chip(T("s_" + statusOf(c)), STATUS[statusOf(c)]), h("span", { class: "t" }, when(c.created)));
const cases = () => [h("h1", {}, T("cases")), h("div", { class: "list" }, some(sorted("cases").map(caseLine)))];
const penalty = (c, before = "") => { const p = [c.fine && `${T("fine")} ${money(c.fine)}`, c.months && (c.months >= 24 ? T("prison_years", Math.round(c.months / 12)) : T("prison", c.months))].filter(Boolean); return p.length ? before + p.join(" · ") : ""; };
function caseFile(id) {
  const c = entry("cases", id);
  if (!c) return some([]);
  const status = statusOf(c), things = evidenceOf({ ...c }), papers = sorted("reports").filter((r) => r.case === id), over = ["charged", "part", "dismissed"].includes(status);
  return [h("div", { class: "row split" }, h("h1", {}, caseName(c)), h("div", { class: "row noprint" }, c.name !== "X" && !papers.some((r) => r.type === "arrest") && h("a", { class: "button", href: "#/reports/new/arrest?case=" + id }, T("write_arrest")), h("button", { onclick: () => print() }, T("print")))),
    h("div", { class: "grid" },
      h("section", { class: `panel verdict ${over ? status : ""}` }, h("h2", {}, T("verdict")), h("div", { class: "big" }, T("s_" + status)), h("p", {}, penalty(c)), facts([T("f_date"), when(c.created)], [T("area"), placeName(c.area)], [T("calls"), c.call && entry("calls", c.call) && h("a", { href: "#/calls/" + c.call }, entry("calls", c.call).title)],
        [T("f_person"), entry("people", c.name) && h("a", { href: "#/people/" + encodeURIComponent(c.name) }, c.name)])),
      panel(T("charges"), h("div", { class: "list" }, some(arr(c.charges).map((x) => h("div", { class: "item" }, h("div", { class: "grow" }, x.text, x.how && h("div", { class: "muted small" }, x.how)), chip(T(x.proven ? "proven" : "not_proven"), x.proven ? "good" : "bad")))))),
      h("section", { class: "panel wide" }, h("h2", {}, T("pictures")), h("div", { class: "things" }, some([...things.map(thing), ...snapshots(loosePhotos().filter((p) => c.call && p.call === c.call))]))),
      papers.length > 0 && panel(T("reports"), h("div", { class: "list" }, papers.map((r) => h("a", { class: "item", href: "#/reports/" + r.id }, h("span", { class: "grow" }, r.title), h("span", { class: "t" }, when(r.created)))))))];
}
const evidence = () => { const loose = snapshots(loosePhotos()); return [h("h1", {}, T("evidence")), ["hand", "trunk", "station", "lost"].map((where) => { const list = sorted("evidence").filter((e) => (e.status || "hand") === where).slice(0, 80); return list.length > 0 && h("section", { class: "gap" }, h("h2", {}, `${T("where_" + where)} (${list.length})`), h("div", { class: "things" }, list.map(thing))); }),
  loose.length > 0 && h("section", { class: "gap" }, h("h2", {}, T("j_photo")), h("div", { class: "things" }, loose)), !all("evidence").length && !loose.length && some([])]; };

function radio(page = "root") {
  if (!(S.asked?.page === page && Date.now() - S.asked.t < 2500)) { S.asked = { page, t: Date.now() }; post("/api/do", { id: "page", value: page }); }
  const head = live("title:" + page), rows = arr(live("page:" + page));
  return [h("div", { class: "row split" }, h("h1", {}, head?.title || T("radio")), h("div", { class: "row" }, page !== "root" && h("a", { class: "button", href: "#/radio/" + (head?.parent || "root") }, T("back")), h("button", { onclick: () => post("/api/do", { id: "page", value: page }) }, T("refresh")))),
    h("div", { class: "list" }, some(rows.map((r) => { const inside = [h("div", { class: "grow" }, h("b", {}, r.label), h("div", { class: "muted small" }, r.text)), r.badge && chip(r.badge, r.badge === "ON" ? "good" : ""), r.page && h("span", { "aria-hidden": "true" }, "›")];
      return r.page && r.on ? h("a", { class: "item", href: "#/radio/" + encodeURIComponent(r.page) }, inside) : h("button", { class: "item", disabled: !r.on || !!r.page, onclick: () => press(page, r.id, r.i) }, inside); })))];
}

const notes = () => [h("div", { class: "row split" }, h("h1", {}, T("notes")), h("a", { class: "button", href: "#/notes/new" }, T("new_note"))), h("div", { class: "list" }, some(sorted("notes", "changed").map((n) => h("a", { class: "item", href: "#/notes/" + n.id }, h("span", { class: "grow" }, (n.text || "").split("\n")[0].slice(0, 90)), h("span", { class: "t" }, when(n.changed))))))];
function noteForm(id) {
  const old = id !== "new" && entry("notes", id), key = old ? id : "n" + Date.now().toString(36), box = h("textarea", { style: "min-height:50vh", value: old?.text || "", "aria-label": T("notes"), maxLength: 20000 });
  return [h("h1", {}, T(old ? "notes" : "new_note")), h("form", { "data-edit": true, onsubmit: async (e) => { e.preventDefault(); if (box.value.trim() && (await save("notes", key, { text: box.value }))) { toast(T("saved")); go("#/notes"); } } }, box,
    h("div", { class: "row gap" }, h("button", { class: "main", type: "submit" }, T("save")), old && remover("notes", key, "#/notes"), h("a", { class: "button", href: "#/notes" }, T("back"))))];
}

function stats() {
  const shifts = sorted("shifts").filter((x) => !whose || x.department === whose), keys = ["secs", "xp", "pay", "arrests", "citations", "warnings", "pursuits", "cases_ok", "cases_lost", "mistakes"], sum = Object.fromEntries(keys.map((k) => [k, shifts.reduce((n, s) => n + (s[k] || 0), 0)]));
  const cols = [["time", (s) => T("minutes", Math.floor((s.secs || 0) / 60))], ["XP", (s) => s.xp], ["pay", (s) => money(s.pay)], ["arrests", (s) => s.arrests], ["citations", (s) => s.citations], ["pursuits", (s) => s.pursuits], ["won", (s) => s.cases_ok], ["lost_cases", (s) => s.cases_lost], ["mistakes", (s) => s.mistakes]];
  const closed = sum.cases_ok + sum.cases_lost;
  const who = h("select", { "aria-label": T("career"), style: "width:auto", onchange: (e) => { whose = e.target.value; draw(true); } }, h("option", { value: "" }, T("everybody")), departments().filter((d) => d.figures?.shifts).map((d) => h("option", { value: d.id, selected: d.id === whose }, d.name)));
  return [h("div", { class: "row split" }, h("h1", {}, T("stats")), departments().length > 1 && who), h("div", { class: "grid" }, panel(T("this_shift"), figures(live("shift") || {})), panel(`${T("totals")} (${shifts.length})`, figures(sum), closed > 0 && h("div", { class: "gap" }, `${T("won")}: ${Math.round((sum.cases_ok / closed) * 100)} %`, h("div", { class: "steps" }, h("i", { style: `width:${(sum.cases_ok / closed) * 100}%` })))),
    h("section", { class: "panel wide", style: "overflow:auto" }, shifts.length ? h("table", {}, h("thead", {}, h("tr", {}, h("th", {}, T("f_date")), cols.map(([k]) => h("th", { class: "num" }, T(k))))), h("tbody", {}, shifts.slice(0, 60).map((s) => h("tr", {}, h("td", {}, when(s.created)), cols.map(([, f]) => h("td", { class: "num" }, f(s) ?? 0)))))) : some([])))];
}
const codes = () => [h("h1", {}, T("codes")), h("div", { class: "panel" }, h("table", {}, h("tbody", {}, CODES.map(([c, t]) => h("tr", {}, h("td", {}, h("b", {}, c)), h("td", {}, t))))))];

function settings() {
  const health = live("health");
  if (!health || Date.now() - (S.health || 0) > 8000) { S.health = Date.now(); post("/api/do", { id: "health" }); }
  return [h("h1", {}, T("settings")), h("div", { class: "grid" },
    S.local && panel(T("phone"), h("p", { class: "muted" }, T("phone_info")), h("button", { class: S.lan?.on ? "main" : "", "aria-pressed": String(!!S.lan?.on), onclick: () => order("lan", !S.lan?.on) }, T(S.lan?.on ? "switched_on" : "switched_off")), S.lan?.on && h("div", { class: "gap" }, h("div", { class: "big" }, S.lan.address || "?"), h("div", { class: "big" }, "PIN " + S.lan.pin))),
    health && panel(T("health"), facts(["VCPDFR", health.version], ["API", health.api], ["VISE", health.vise], ["vcpdfr_core", health.core], ["vcpdfr_gear", health.gear], ["vcpdfr_ui", health.ui], ["Plugins", health.plugins], [T("calls"), `${health.callouts} (+${health.foreign_callouts})`])))];
}

function login() {
  const box = h("input", { inputMode: "numeric", autocomplete: "off", "aria-label": "PIN", maxLength: 6, style: "font-size:28px;text-align:center;letter-spacing:8px" });
  return h("form", { class: "panel login", "data-edit": true, onsubmit: async (e) => { e.preventDefault(); const r = await post("/api/login", { pin: box.value.trim() }); if (r.ok) { document.getElementById("main").replaceChildren(); S.rev = 0; S.boot = ""; } else toast(T(TEXT[r.why] ? r.why : "failed"), true); } },
    h("h1", {}, T("pin_title")), h("p", { class: "muted" }, T("pin_where")), box, h("div", { class: "gap" }, h("button", { class: "main", type: "submit" }, "OK")));
}

// ---------------------------------------------------------------- frame
const PAGES = ["home", "career", "calls", "lookup", "alpr", "cases", "evidence", "reports", "radio", "notes", "stats", "codes", "settings"];
const HOME_OF = { people: "lookup", cars: "lookup", layouts: "reports" };
function where() {
  const [path, ask] = location.hash.replace(/^#\/?/, "").split("?");
  return { parts: path.split("/").map((p) => { try { return decodeURIComponent(p); } catch { return p; } }), ask: Object.fromEntries(new URLSearchParams(ask || "")) };
}
function view() {
  const { parts: [page, id, more], ask } = where();
  if (S.pin) return login();
  switch (page) {
    case "career": return id ? careerFile(id) : careers();
    case "calls": return id ? callFile(id) : calls();
    case "lookup": return lookup();
    case "people": return personFile(id);
    case "cars": return carFile(id);
    case "alpr": return reader();
    case "cases": return id ? caseFile(id) : cases();
    case "evidence": return evidence();
    case "reports": return id === "new" ? reportForm(null, more, ask) : id ? reportForm(id) : reportList();
    case "layouts": return layoutForm(id);
    case "radio": return radio(id);
    case "notes": return id ? noteForm(id) : notes();
    case "stats": return stats();
    case "codes": return codes();
    case "settings": return settings();
    default: return overview();
  }
}
function draw(quiet) {
  const main = document.getElementById("main"), scroll = main.scrollTop, focus = document.activeElement?.id, at = focus === "q" ? document.activeElement.selectionStart : 0;
  main.replaceChildren(...[view()].flat(5).filter(Boolean));
  if (quiet) { main.scrollTop = scroll; if (focus === "q") { const q = document.getElementById("q"); q?.focus(); q?.setSelectionRange(at, at); } } else { main.scrollTop = 0; main.focus(); }
}
function top_() {
  const s = live("state") || {}, me = department();
  document.getElementById("top").replaceChildren(h("div", { class: "brand" }, "VCPDFR MDT", h("small", { class: "less" }, "Leonida")), ...(s.duty ? [chip(T(s.duty), duty() ? "good" : ""), duty() && chip(T(s.activity), ["pursuit", "shootout"].includes(s.activity) ? "bad" : s.activity === "offer" ? "warn" : "info"),
    h("span", { class: "fact" }, placeName(s.area)), duty() && s.in_zone === false && chip(T("out_of_zone"), "warn"), s.bolo && chip("BOLO " + s.bolo, "warn"), h("span", { class: "grow" }), h("span", { class: "fact less" }, T("rank") + " ", h("b", {}, s.rank)), h("span", { class: "fact" }, h("b", {}, `${s.xp} XP`)), h("span", { class: "fact less" }, T("reputation") + " ", h("b", {}, `${Math.round(s.reputation ?? 0)}/100`)),
    s.prisoners > 0 && h("span", { class: "fact" }, T("prisoners") + " ", h("b", {}, s.prisoners))] : [h("span", { class: "grow" })]).filter(Boolean), h("span", { class: "fact" }, h("b", {}, me ? `Jason Duval · ${me.short}` : "")), ...(S.ok ? [] : [chip(T("lost"), "bad")]));
}
function nav() {
  const now = where().parts[0] || "home", due = all("evidence").filter((e) => ["hand", "trunk"].includes(e.status || "hand")).length, open = all("cases").filter((c) => ["custody", "waiting"].includes(statusOf(c))).length;
  const count = { evidence: due, cases: open, calls: live("state")?.offer ? 1 : 0 };
  document.getElementById("nav").replaceChildren(...(S.pin ? [] : PAGES.map((p) => h("a", { href: "#/" + p, class: (HOME_OF[now] || now) === p ? "on" : "", "aria-current": (HOME_OF[now] || now) === p ? "page" : undefined }, T(p), count[p] > 0 && h("span", { class: "count" }, count[p])))));
}
addEventListener("hashchange", () => { S.typing = 0; nav(); draw(); });
setLanguage((navigator.languages || []).map((l) => LANGS.find((x) => x === l || x === l.slice(0, 2) || (l.startsWith("zh") && x === "zh-CN"))).find(Boolean) || "en");
top_(); nav(); draw(true); news();
setInterval(() => { if (where().parts[0] === "radio") post("/api/do", { id: "page", value: where().parts[1] || "root" }); }, 4000);
