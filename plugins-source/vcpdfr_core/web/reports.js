"use strict";
// The kinds of reports, the form to write one and the editor for kinds of your own.
// A field: [name, type, choices]. Types: text long number date time choice check person car case. Fields of the mod are translated (f_name),
// fields of your own carry their label.
const REPORTS = {
  incident: [["officer", "text"], ["date", "date"], ["time", "time"], ["place", "text"], ["other", "text"], ["force", "check"], ["injured", "number"], ["text", "long"]],
  arrest: [["officer", "text"], ["date", "date"], ["time", "time"], ["place", "text"], ["case", "case"], ["person", "person"], ["charges", "long"], ["found", "long"], ["force", "check"], ["text", "long"]],
  ticket: [["officer", "text"], ["date", "date"], ["time", "time"], ["place", "text"], ["person", "person"], ["car", "car"], ["offence", "offence"], ["fine", "number"], ["text", "long"]],
  stop: [["officer", "text"], ["date", "date"], ["time", "time"], ["place", "text"], ["person", "person"], ["car", "car"], ["reason", "text"], ["result", "choice", ["o_warned", "o_ticket", "o_arrest", "o_release"]], ["text", "long"]],
  search: [["officer", "text"], ["date", "date"], ["time", "time"], ["place", "text"], ["person", "person"], ["car", "car"], ["reason", "text"], ["found", "long"], ["text", "long"]],
  impound: [["officer", "text"], ["date", "date"], ["time", "time"], ["place", "text"], ["car", "car"], ["person", "person"], ["reason", "text"], ["text", "long"]],
  accident: [["officer", "text"], ["date", "date"], ["time", "time"], ["place", "text"], ["person", "person"], ["car", "car"], ["other", "text"], ["injured", "number"], ["text", "long"]],
  death: [["officer", "text"], ["date", "date"], ["time", "time"], ["place", "text"], ["person", "person"], ["force", "check"], ["reason", "text"], ["text", "long"]],
  patrol: [["officer", "text"], ["date", "date"], ["time", "time"], ["arrests", "number"], ["citations", "number"], ["pursuits", "number"], ["text", "long"]],
};
const FIELD_TYPES = ["text", "long", "number", "date", "choice", "check", "person", "car", "case"];

const two = (n) => String(n).padStart(2, "0");
const typeName = (type) => (REPORTS[type] ? T("r_" + type) : entry("layouts", type)?.name || type);
const fieldName = (f) => f.label || (TEXT["f_" + f.key] ? T("f_" + f.key) : T(f.key));

function fieldsOf(type) {
  if (REPORTS[type]) return REPORTS[type].map(([key, kind, choices]) => ({ key, kind, choices: (choices || []).map((c) => [c, T(c)]) }));
  return arr(entry("layouts", type)?.fields).map((f, i) => ({ key: "x" + i, kind: f.kind, label: f.label, choices: arr(f.choices).map((c) => [c, c]) }));
}

// What the game already knows goes into a new report. `from`: { case, person, car }
function prefill(type, from) {
  const now = new Date(), me = entry("profile", "me") || {}, s = live("state") || {}, shift = live("shift") || {};
  const file = from.case && entry("cases", from.case);
  const person = from.person || file?.name || s.stop?.name || "";
  const things = file ? evidenceOf(file) : all("evidence").filter((e) => person && e.who === person);
  return {
    officer: [me.name, me.badge].filter(Boolean).join(", "), date: `${now.getFullYear()}-${two(now.getMonth() + 1)}-${two(now.getDate())}`, time: `${two(now.getHours())}:${two(now.getMinutes())}`,
    place: placeName(file?.area || s.area), person, car: from.car || s.stop?.plate || "", case: from.case || "",
    charges: file ? arr(file.charges).map((c) => c.text).join("\n") : "", found: things.map((e) => e.name).join("\n"),
    arrests: shift.arrests ?? "", citations: shift.citations ?? "", pursuits: shift.pursuits ?? "",
  };
}

function control(f, value, change) {
  const on = (e) => change(f.kind === "check" ? e.target.checked : e.target.value);
  const id = "f-" + f.key;
  if (f.kind === "long") return h("textarea", { id, value: value || "", oninput: on, maxLength: 12000 });
  if (f.kind === "check") return h("input", { id, type: "checkbox", checked: value === true, onchange: on });
  if (f.kind === "choice") return h("select", { id, onchange: on }, h("option", { value: "" }, ""), f.choices.map(([v, t]) => h("option", { value: v, selected: v === value }, t)));
  if (f.kind === "case") {
    return h("select", { id, onchange: on }, h("option", { value: "" }, ""),
      sorted("cases").filter((c) => c.name !== "X").slice(0, 80).map((c) => h("option", { value: c.id, selected: c.id === value }, `${c.name}, ${when(c.created)}`)));
  }
  const list = { person: () => sorted("people").map((p) => p.id), car: () => sorted("cars").map((c) => c.id), offence: () => arr(live("fines")).map((o) => o.text) }[f.kind];
  if (list) return [h("input", { id, value: value || "", list: id + "-l", oninput: on, maxLength: 200 }), h("datalist", { id: id + "-l" }, list().slice(0, 200).map((v) => h("option", { value: v })))];
  return h("input", { id, type: { number: "number", date: "date", time: "time" }[f.kind] || "text", value: value ?? "", oninput: on, maxLength: 300 });
}

function reportList() {
  const kinds = [...Object.keys(REPORTS), ...sorted("layouts").map((l) => l.id)];
  return [h("h1", {}, T("reports")),
    h("div", { class: "panel" }, h("h2", {}, T("new_report")), h("div", { class: "row" }, kinds.map((k) => h("a", { class: "button", href: `#/reports/new/${encodeURIComponent(k)}` }, typeName(k))))),
    h("div", { class: "list gap" }, some(sorted("reports").map((r) => h("a", { class: "item", href: "#/reports/" + r.id },
      h("div", { class: "grow" }, h("b", {}, typeName(r.type)), h("div", { class: "muted small" }, [r.values?.person, r.values?.car, r.values?.place].filter(Boolean).join(" · "))),
      chip(r.filed ? T("filed") : T("draft"), r.filed ? "good" : "warn"), h("span", { class: "t" }, when(r.created)))))),
    h("div", { class: "panel gap" }, h("h2", {}, T("own_layouts")), h("div", { class: "list" }, sorted("layouts").map((l) => h("a", { class: "item", href: "#/layouts/" + l.id }, h("span", { class: "grow" }, l.name)))),
      h("div", { class: "gap" }, h("a", { class: "button", href: "#/layouts/new" }, T("new_layout"))))];
}

function reportForm(id, type, from) {
  const old = id && entry("reports", id);
  if (id && !old) return some([]);
  type = old ? old.type : type;
  const key = id || "r" + Date.now().toString(36), values = old ? { ...old.values } : {}, fields = fieldsOf(type);
  if (!old) {
    const known = prefill(type, from);
    for (const f of fields) if (REPORTS[type] && known[f.key] !== undefined && known[f.key] !== "") values[f.key] = known[f.key];
  }
  if (type === "ticket") order("fines");
  const store = async (filed) => {
    const title = [typeName(type), values.person || values.car].filter(Boolean).join(", ");
    if (await save("reports", key, { type, title, case: values.case || "", filed, values }, filed && !old?.filed)) {
      toast(T("saved"));
      go("#/reports" + (filed ? "" : "/" + key));
    }
  };
  const boxes = fields.map((f) => {
    const change = (v) => {
      values[f.key] = v;
      if (f.kind === "offence") {
        const known = arr(live("fines")).find((o) => o.text === v), fine = document.getElementById("f-fine");
        if (known && fine) fine.value = values.fine = known.fine;
      }
    };
    return h("label", { class: f.kind === "check" ? "check" : f.kind === "long" ? "wide" : "" }, h("span", {}, fieldName(f)), control(f, values[f.key], change));
  });
  return [h("div", { class: "row split" }, h("h1", {}, typeName(type)), old && chip(old.filed ? T("filed") : T("draft"), old.filed ? "good" : "warn")),
    h("form", { class: "panel form", "data-edit": true, onsubmit: (e) => { e.preventDefault(); store(true); } }, boxes,
      h("div", { class: "row wide noprint" }, h("button", { class: "main", type: "submit" }, old?.filed ? T("save") : T("file_report")), !old?.filed && h("button", { type: "button", onclick: () => store(false) }, T("save_draft")),
        h("button", { type: "button", onclick: () => print() }, T("print")), old && remover("reports", key, "#/reports"), h("a", { class: "button", href: "#/reports" }, T("back"))))];
}

function layoutForm(id) {
  const old = id !== "new" && entry("layouts", id);
  if (id !== "new" && !old) return some([]);
  const key = old ? id : "y" + Date.now().toString(36);
  const me = { name: old?.name || "", fields: arr(old?.fields).map((f) => ({ ...f, choices: arr(f.choices).join(", ") })) };
  if (!me.fields.length) me.fields.push({ label: "", kind: "text", choices: "" });
  const rows = h("div", { class: "list wide" });
  const draw = () => rows.replaceChildren(...me.fields.map((f, i) => h("div", { class: "row" },
    h("input", { style: "flex:2 1 160px;width:auto", value: f.label, placeholder: T("field_name"), "aria-label": T("field_name"), maxLength: 80, oninput: (e) => (f.label = e.target.value) }),
    h("select", { style: "flex:1 1 130px;width:auto", "aria-label": T("field_type"), onchange: (e) => { f.kind = e.target.value; draw(); } }, FIELD_TYPES.map((t) => h("option", { value: t, selected: t === f.kind }, T("t_" + t)))),
    f.kind === "choice" && h("input", { style: "flex:2 1 160px;width:auto", value: f.choices, placeholder: T("field_options"), "aria-label": T("field_options"), maxLength: 600, oninput: (e) => (f.choices = e.target.value) }),
    h("button", { type: "button", "aria-label": T("delete"), onclick: () => { me.fields.splice(i, 1); draw(); } }, "✕"))));
  draw();
  const store = async (e) => {
    e.preventDefault();
    const fields = me.fields.filter((f) => f.label.trim()).map((f) => ({ label: f.label.trim(), kind: f.kind, choices: f.kind === "choice" ? f.choices.split(",").map((c) => c.trim()).filter(Boolean) : [] }));
    if (me.name.trim() && fields.length && (await save("layouts", key, { name: me.name.trim(), fields }))) { toast(T("saved")); go("#/reports"); }
  };
  return [h("h1", {}, T(old ? "own_layouts" : "new_layout")), h("form", { class: "panel form", "data-edit": true, onsubmit: store },
    h("label", { class: "wide" }, h("span", {}, T("layout_name")), h("input", { value: me.name, required: true, maxLength: 80, oninput: (e) => (me.name = e.target.value) })), rows,
    h("div", { class: "row wide" }, h("button", { type: "button", disabled: false, onclick: () => { if (me.fields.length < 40) me.fields.push({ label: "", kind: "text", choices: "" }); draw(); } }, T("add_field")),
      h("button", { class: "main", type: "submit" }, T("save")), old && remover("layouts", key, "#/reports"), h("a", { class: "button", href: "#/reports" }, T("back"))))];
}
