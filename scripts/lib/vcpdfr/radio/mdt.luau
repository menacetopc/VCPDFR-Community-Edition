-- VCPDFR: the police computer (MDT) in the browser, the side of the game. The plugin vcpdfr_core runs the page and keeps the
-- files (plugins-source/vcpdfr_core/src/mdt); this module tells it what happens and carries out what the page asks for.
--   out   facts, one small event each: people, cars, cases, evidence, calls, photos, shifts and what is true right now
--   in    orders. A button on the page is a row of the radio: the same check, the same action, nothing the radio cannot do
-- The page only knows what the officer found out: papers after the ID check, a car after its plate was run.
-- Other modules report through V.tell(what, ...); it is missing without this module, so they ask first.
-- Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.
local store = require("vcpdfr/technique/store")
local Items = require("vcpdfr/controles/items")

return function(M: any)
    local C: any, V: any = M.C, M.V
    local log, hint, valid, vehicle_of = M.log, M.hint, M.valid, M.vehicle_of

    C.MDT_ON = true -- false: no page. The database goes on, it keeps your progress
    C.MDT_PORT = 8765 -- the next nine are tried as well
    C.MDT_REPORT_XP = 20 -- for the arrest report of a case, once
    C.MDT_SENDS = 4 -- messages a tick
    C.ALPR_EVERY_S = 3
    C.ALPR_RANGE_M = 32
    C.ALPR_WARRANT, C.ALPR_STOLEN = 0.02, 0.015 -- chance for a car nobody asked about yet

    V.mdt = { db = false, url = nil :: string?, address = "", pin = "", watched = false, alpr = store.get("mdt_alpr") ~= false }
    local mdt = V.mdt

    -- ---------------------------------------------------------------------
    -- Out
    -- ---------------------------------------------------------------------
    local out: { any } = {}
    local usable = true -- false: the plugin is missing or too old
    local session = (tonumber(store.get("mdt_session")) or 0) + 1
    store.set("mdt_session", session)
    local counter = 0
    local function new_id(letter: string): string -- never the same again, also after a restart
        counter += 1
        return string.format("%s%dn%d", letter, session, counter)
    end

    -- at most n bytes, never half a letter
    local function cut(value: any, n: number): string
        local text = tostring(value or "")
        if #text <= n then return text end
        while n > 0 and string.byte(text, n + 1) >= 0x80 and string.byte(text, n + 1) < 0xC0 do n -= 1 end
        return string.sub(text, 1, n)
    end
    local function tr(text: any): string
        return cut(if V.locale ~= nil then V.locale.text(text) else text, 300)
    end

    local function push(message: any)
        if usable and #out < 1500 then table.insert(out, message) end
    end
    local function put(into: string, id: string, value: any) push({ op = "put", into = into, id = cut(id, 78), value = value }) end
    local function add(into: string, id: string, list: string, value: any) push({ op = "add", into = into, id = cut(id, 78), list = list, value = value }) end
    local function live(key: string, value: any) push({ op = "live", key = key, value = value }) end
    -- kind: call, stop, plate, id, search, ticket, arrest, evidence, photo, verdict, xp, duty, report, note; alert = the page speaks up
    local function journal(kind: string, text: string, more: any?)
        local entry = more or {}
        entry.kind, entry.text = kind, cut(text, 400)
        put("log", new_id("l"), entry)
    end
    -- rows of any number, in parts that fit into an event
    local function send_list(key: string, rows: { any })
        local parts, part, size = {}, {}, 0
        for _, r in rows do
            local n = 60
            for k, v in r do n += #k + 6 + (if type(v) == "string" then #v * 1.1 else 8) end
            if size + n > 2800 and #part > 0 then
                table.insert(parts, part)
                part, size = {}, 0
            end
            table.insert(part, r)
            size += n
        end
        table.insert(parts, part)
        for i, p in parts do push({ op = "list", key = key, part = i, of = #parts, value = p }) end
    end

    local call_now: any = nil -- the entry in "calls" under way: { id, ... }
    local function here(): string
        return if V.area_of ~= nil then V.area_of(V.tick_me) else ""
    end

    -- ---------------------------------------------------------------------
    -- People and cars
    -- ---------------------------------------------------------------------
    local function person(r: any)
        local d = V.doc_data(r)
        local priors = {}
        for i = math.max(1, #r.priors - 9), #r.priors do table.insert(priors, tr(r.priors[i])) end
        put("people", r.name, { age = r.age, address = cut(r.address, 120), license = r.license, dob = d.dob, dl = d.dl, exp = d.exp,
            warrant = r.warrant == true, warrant_for = if r.warrant then tr(r.warrant_for or "") else "", priors = priors, seen = here() })
    end
    local function history(r: any, kind: string, text: string, more: any?)
        if r == nil or type(r.name) ~= "string" then return end
        local entry = more or {}
        entry.kind, entry.text = kind, cut(text, 300)
        if call_now ~= nil then entry.call = call_now.id end
        add("people", r.name, "history", entry)
    end
    local function verdict(r: any): string
        return if r.stolen then "stolen" elseif r.warrant then "warrant" elseif r.registration ~= "Valid" or r.insurance ~= "Valid" then "papers" else "ok"
    end
    local function car(r: any, model: string?)
        put("cars", r.plate, { owner = r.owner, registration = r.registration, insurance = r.insurance, stolen = r.stolen == true, model = model,
            reg_exp = V.doc_data(r).reg_exp, verdict = verdict(r), warrant = r.warrant == true, seen = here() })
    end

    local show_license, show_registration = V.show_license, V.show_registration
    function V.show_license(r: any)
        show_license(r)
        person(r)
        journal("id", r.name, { who = r.name, alert = r.warrant == true })
        live("id", { name = r.name, n = new_id("i") })
    end
    function V.show_registration(r: any)
        show_registration(r)
        car(r)
        journal("plate", r.plate, { plate = r.plate, verdict = verdict(r), alert = r.stolen == true })
    end
    for name, field in { breath_test = "bac", drug_test = "drugs" } do
        local old = V[name]
        if old ~= nil then
            V[name] = function(r: any, ...: any)
                old(r, ...)
                local bad = if field == "bac" then (r.bac or 0) >= (C.LEGAL_BAC or 0.08) else r.drugs == true
                history(r, name, if field == "bac" then string.format("%.2f %%", r.bac or 0) else "", { bad = bad })
            end
        end
    end

    -- ---------------------------------------------------------------------
    -- Plate reader: reads the cars around while somebody looks at the page (central.luau keeps the files)
    -- ---------------------------------------------------------------------
    local reads: { any } = {}
    local function read_out(f: any, quiet: boolean)
        car(f.rec, f.name)
        local v = verdict(f.rec)
        for i, r in reads do
            if r.plate == f.plate then
                table.remove(reads, i)
                break
            end
        end
        table.insert(reads, 1, { plate = f.plate, model = f.name or "", verdict = v })
        if #reads > 14 then table.remove(reads) end
        send_list("alpr", reads)
        if not quiet or v == "stolen" or v == "warrant" then
            journal("plate", f.plate, { plate = f.plate, verdict = v, alert = v == "stolen" or v == "warrant" })
        end
    end
    V.plate_filed = read_out
    local alpr_wait = 0.0
    local function plate_reader(me: string, dt: number)
        alpr_wait -= dt
        if alpr_wait > 0 or not mdt.alpr or not mdt.watched or V.read_plate == nil or not M.on_duty() or M.stop() ~= nil or V.shootout ~= nil then return end
        alpr_wait = C.ALPR_EVERY_S
        local mine = vehicle_of(me)
        if mine == nil then return end
        for _, h in M.nearby_vehicles(me) do
            if h ~= mine and valid(h) and not V.is_police_car(h) and not V.is_cycle(h) and M.driver_of(h) ~= nil and M.dist_between(me, h) <= C.ALPR_RANGE_M then
                if V.read_plate(h) then return end -- one at a time; false: read before
            end
        end
    end

    -- ---------------------------------------------------------------------
    -- Cases: who, what for, the evidence (by its mark), the verdict
    -- ---------------------------------------------------------------------
    local owed: { [string]: boolean } = {} -- cases whose arrest report is still to be written
    do
        local saved = store.get("mdt_reports")
        for id, open in (if type(saved) == "table" then saved else {}) do
            if open == true then owed[id] = true end
        end
    end
    local function charges(case: any): { any }
        local list = {}
        for i, c in case.charges do
            if i <= 12 then table.insert(list, { text = tr(c.text), proven = c.proven == true, how = if c.how ~= nil then tr(c.how) else nil }) end
        end
        return list
    end
    local make_case = V.make_case
    if make_case ~= nil then
        function V.make_case(r: any): any
            local case = make_case(r)
            case.mdt = new_id("c")
            put("cases", case.mdt, { name = r.name, charges = charges(case), status = "custody", department = if V.department ~= nil then V.department.id else nil, token = case.evidence, scene = case.scene,
                call = if call_now ~= nil then call_now.id else nil, title = if call_now ~= nil then call_now.title else nil, area = here() })
            local n = 0
            for _ in owed do n += 1 end
            if n >= 40 then table.clear(owed) end
            owed[case.mdt] = true
            store.set("mdt_reports", owed)
            return case
        end
    end

    -- what the judge says: money, months. The game itself has no sentence, only charges
    local function sentence(severity: number, complete: boolean): any
        local low, high = ({ 200, 1500, 5000 })[severity], ({ 1500, 6000, 25000 })[severity]
        local from, to = ({ 0, 2, 24 })[severity], ({ 0, 18, 144 })[severity]
        if not complete then high, to = (low + high) / 2, (from + to) / 2 end
        return { fine = math.floor(M.rand_int(math.floor(low / 50), math.floor(high / 50))) * 50, months = if to > 0 then M.rand_int(from, math.floor(to)) else 0 }
    end

    -- ---------------------------------------------------------------------
    -- News from the other modules
    -- ---------------------------------------------------------------------
    local tell: { [string]: (...any) -> () } = {
        ticket = function(r: any, text: string, fine: number, right: boolean)
            history(r, "ticket", tr(text), { fine = fine, bad = not right })
            if r.plate ~= nil then add("cars", r.plate, "history", { kind = "ticket", text = tr(text), who = r.name, fine = fine }) end
            journal("ticket", tr(text), { who = r.name, fine = fine, plate = r.plate })
        end,
        arrest = function(r: any, right: boolean, case: any)
            history(r, "arrest", "", { bad = not right, case = if case ~= nil then case.mdt else nil })
            journal("arrest", r.name, { who = r.name, case = if case ~= nil then case.mdt else nil })
            if right then person(r) end
        end,
        release = function(r: any)
            history(r, "release", "")
            journal("release", r.name, { who = r.name })
        end,
        booked = function(case: any)
            if case ~= nil and case.mdt ~= nil then put("cases", case.mdt, { booked = true }) end
        end,
        search = function(r: any, title: string, items: { any })
            local names, bad = {}, false
            for i, item in items do
                if i <= 8 then table.insert(names, tr(item.name)) end
                bad = bad or item.illegal == true
            end
            local text = table.concat(names, ", ")
            history(r, "search", text, { bad = bad })
            journal("search", text, { who = r.name, bad = bad })
        end,
        evidence = function(items: { any }, where: string) -- trunk, station, lost
            for _, item in items do
                if item.uid ~= nil then put("evidence", item.uid, { status = where }) end
            end
            journal("evidence", "", { where = where, count = #items })
        end,
        -- result: charged, part (something was missing), dismissed
        verdict = function(case: any, result: string, severity: number)
            local id = case.mdt or new_id("c")
            local value: any = { name = case.name, status = result, charges = charges(case), scene = case.scene, severity = severity }
            if result ~= "dismissed" and case.name ~= "X" then
                local s = sentence(severity, result == "charged")
                value.fine, value.months = s.fine, s.months
            end
            if case.mdt == nil then value.area = here() end
            put("cases", id, value)
            if case.name ~= "X" then
                add("people", case.name, "history", { kind = "verdict", text = result, case = id, fine = value.fine, months = value.months, bad = result == "dismissed" })
            end
            journal("verdict", case.name, { who = case.name, case = id, result = result, alert = true })
        end,
    }
    function V.tell(what: string, ...: any)
        local ok, err = pcall(tell[what], ...)
        if not ok then log("mdt: " .. what .. ": " .. tostring(err)) end
    end

    -- a piece of evidence gets its number (evidence.luau); shot = the photo taken of it
    function V.file_evidence(item: any, shot: string?): string
        local uid = new_id("e")
        put("evidence", uid, { item = item.id, name = tr(item.name or Items.NAMES[item.id] or item.id), who = item.who, token = item.token, scene = item.scene,
            status = "hand", photo = shot, area = here(), call = if call_now ~= nil then call_now.id else nil })
        return uid
    end

    -- the game's picture as it is now; returns its number
    function V.take_picture(): string?
        if not usable or not mdt.db then return nil end
        local id = new_id("p")
        vise.events.emit("vcpdfr.core.mdt.photo", { id = id })
        put("photos", id, { area = here(), call = if call_now ~= nil then call_now.id else nil, who = if M.stop() ~= nil then M.stop().record.name else nil })
        return id
    end

    local note = V.note
    function V.note(event: string, a: any, b: any)
        local shift = V.shift
        note(event, a, b)
        if event == "xp" then
            journal("xp", "", { xp = a, pay = b or 0 })
        elseif event == "booked" then
            V.tell("booked", a)
        elseif event == "duty" then
            journal("duty", "", { on = a == true })
            if a ~= true and type(shift) == "table" and (shift.secs or 0) > 30 then
                put("shifts", new_id("s"), { secs = math.floor(shift.secs), xp = shift.xp, pay = shift.pay, arrests = shift.arrests, citations = shift.citations,
                    warnings = shift.warnings, pursuits = shift.pursuits, cases_ok = shift.cases_ok, cases_lost = shift.cases_lost, mistakes = shift.mistakes, rep = V.rep,
                    department = if V.department ~= nil then V.department.id else nil })
            end
        end
    end

    -- ---------------------------------------------------------------------
    -- Calls, and what is true right now
    -- ---------------------------------------------------------------------
    local offered: any = nil -- the call on offer, by its entry
    local function follow_calls(state: any)
        local offer = M.offer()
        if offer ~= nil and (offered == nil or offered.kind ~= offer) then
            offered = { kind = offer, id = new_id("k"), title = tr(offer.title) }
            local place = V.offer_place
            put("calls", offered.id, { title = offered.title, brief = tr(offer.brief), place = if place ~= nil then tr(place.name) else nil, area = here(), status = "offered",
                risk = offer.shootout ~= nil or offer.high_risk == true })
            journal("call", offered.title, { call = offered.id, alert = true })
        elseif offer == nil and offered ~= nil then
            local taken = state.activity ~= "patrol" and state.activity ~= "none"
            put("calls", offered.id, { status = if taken then "active" else "missed" })
            if taken then call_now = offered end
            offered = nil
        end
        local busy = state.activity ~= "patrol" and state.activity ~= "none" and state.activity ~= "offer"
        if busy and call_now == nil and state.call_title ~= nil then -- started without an offer: a stop of our own, a mission from the radio
            call_now = { id = new_id("k"), title = tr(state.call_title) }
            put("calls", call_now.id, { title = call_now.title, area = here(), status = "active", own = true })
        elseif not busy and offer == nil and call_now ~= nil and not (V.evidence_due ~= nil and V.evidence_due()) then
            put("calls", call_now.id, { status = "done" })
            call_now = nil
        end
    end

    local function now(state: any)
        local s = M.stop()
        local x, y = nil, nil
        if V.tick_me ~= nil and M.pos ~= nil then x, y = M.pos(V.tick_me) end
        local duties: any = { duty = state.duty, activity = state.activity, rank = tr(state.rank), xp = state.xp, money = state.money, reputation = state.reputation,
            prisoners = state.prisoners, area = here(), lang = if V.locale ~= nil then V.locale.current() else "en", mod = C.MOD_VERSION,
            evidence_due = V.evidence_due ~= nil and V.evidence_due(), alpr = mdt.alpr, call = if call_now ~= nil then call_now.id else nil,
            offer = if offered ~= nil then offered.id else nil, department = state.department, department_name = state.department_name,
            zone = if x ~= nil and V.zone_at ~= nil then V.zone_at(x, y) else nil, in_zone = V.in_zone == nil or V.in_zone(x, y), x = if x ~= nil then math.floor(x / 50) * 50 else nil, y = if y ~= nil then math.floor(y / 50) * 50 else nil, bolo = if V.bolo ~= nil then V.bolo.plate .. "  " .. tr(V.bolo.clue) else nil }
        if s ~= nil then
            local r = s.record
            duties.stop = { stage = s.stage, plate = if not s.foot then r.plate else nil, name = if r.checked then r.name else nil, title = tr(s.kind.title), foot = s.foot == true,
                cuffed = s.cuffed == true }
        end
        live("state", duties)
        local sh = V.shift
        if type(sh) == "table" then
            live("shift", { secs = math.floor((sh.secs or 0) / 10) * 10, xp = sh.xp, pay = sh.pay, arrests = sh.arrests, citations = sh.citations, warnings = sh.warnings,
                pursuits = sh.pursuits, cases_ok = sh.cases_ok, cases_lost = sh.cases_lost, mistakes = sh.mistakes })
        end
    end

    -- ---------------------------------------------------------------------
    -- In: orders of the page
    -- ---------------------------------------------------------------------
    local answers: { any } = {}
    local function answer(n: any, ok: boolean, text: string?)
        table.insert(answers, { n = n, ok = ok, text = tr(text or "") })
        if #answers > 5 then table.remove(answers, 1) end
        send_list("answers", answers)
    end
    local function show_page(category: string)
        local title, rows, parent = V.radio_page(category)
        if rows == nil then return end
        local list = {}
        for i, r in rows do
            if r.id ~= "bind" then -- a key can only be pressed in the game
                table.insert(list, { i = i, id = r.id, label = tr(r.label), text = tr(r.description or ""), on = r.enabled == true, badge = if r.badge ~= nil then tr(r.badge) else nil,
                    page = if r.id == "page" then r.value else nil })
            end
        end
        live("title:" .. category, { title = tr(title), parent = parent })
        send_list("page:" .. category, list)
    end

    local orders: { [string]: (any, any, string) -> () } = {
        page = function(o: any) if type(o.value) == "string" then show_page(o.value) end end,
        press = function(o: any, _, me: string)
            local v = o.value
            if type(v) ~= "table" or type(o.page) ~= "string" then return end
            local ok, text = V.radio_press(o.page, v.i, v.id, v.v, me)
            answer(o.n, ok, text)
            show_page(o.page)
        end,
        plate = function(o: any)
            local want = string.upper((string.gsub(tostring(o.value), "[^%w]", "")))
            for h, plate in V.plates or {} do
                if (string.gsub(plate, "[^%w]", "")) == want and valid(h) and V.read_plate ~= nil then
                    V.read_plate(h, true)
                    answer(o.n, true, "")
                    return
                end
            end
            answer(o.n, false, "Plaque inconnue du fichier.")
        end,
        alpr = function(o: any)
            mdt.alpr = o.value == true
            store.set("mdt_alpr", mdt.alpr)
        end,
        photo = function(o: any)
            local id = V.take_picture()
            if id ~= nil then journal("photo", "", { photo = id }) end
            answer(o.n, id ~= nil, if id ~= nil then "Photo enregistree." else "Photo impossible.")
        end,
        fines = function()
            local list = {}
            for _, from in { C.OFFENSES or {}, C.FOOT_OFFENSES or {} } do
                for _, o in from do table.insert(list, { text = tr(o.text), fine = o.fine }) end
            end
            send_list("fines", list)
        end,
        health = function() if V.health ~= nil then live("health", V.health()) end end,
        report = function(o: any)
            local v = o.value
            if type(v) ~= "table" then return end
            journal("report", cut(v.title, 90), { report = v.id, case = v.case })
            vise.events.emit("vcpdfr.mdt.report", { id = v.id, type = v.type, title = v.title, case = v.case }) -- docs/API.md
            if v.type == "arrest" and type(v.case) == "string" and owed[v.case] then
                owed[v.case] = nil
                store.set("mdt_reports", owed)
                M.add_xp(C.MDT_REPORT_XP, "rapport d'arrestation")
            end
        end,
    }

    -- for modules with a page of their own (carriere/departments.luau)
    V.mdt_put, V.mdt_answer = put, answer
    function V.mdt_order(id: string, fn: (any) -> ()) orders[id] = fn end
    function V.mdt_drop(into: string, id: string) push({ op = "drop", into = into, id = id }) end

    local todo: { any } = {}
    vise.events.on("vcpdfr.core.mdt.do", function(o: any)
        if type(o) == "table" and #todo < 40 then table.insert(todo, o) end
    end)
    vise.events.on("vcpdfr.core.mdt.watched", function(p: any)
        mdt.watched = type(p) == "table" and p.on == true
    end)
    vise.events.on("vcpdfr.core.mdt.up", function(p: any)
        if type(p) ~= "table" or type(p.port) ~= "number" then return end
        local first = mdt.url == nil
        mdt.url, mdt.address, mdt.pin = string.format("http://localhost:%d", p.port), tostring(p.address or ""), tostring(p.pin or "")
        if first then log("mdt: " .. mdt.url) end
    end)
    vise.events.on("vcpdfr.core.mdt.db", function() mdt.db = true end) -- the database is open
    local started = false
    vise.events.on("vcpdfr.core.pong", function(p: any)
        if started then return end
        if string.find(" " .. tostring(p) .. " ", " mdt ", 1, true) ~= nil then
            started = true
            vise.events.emit("vcpdfr.core.mdt.start", { port = C.MDT_PORT, serve = C.MDT_ON ~= false })
        end
    end)

    -- the row in the radio
    function V.mdt_open(): string
        if mdt.url == nil then return "Ordinateur de police indisponible." end
        vise.events.emit("vcpdfr.core.mdt.open", {})
        return mdt.url
    end
    -- for other mods (technique/api.luau): a line in the journal, with a notice on the page
    function V.mdt_message(title: string, text: string)
        journal("note", cut(title, 60) .. ": " .. cut(text, 300), { alert = true })
    end

    local slow, age, told = 0.0, 0.0, false
    -- every tick, on duty or not
    function V.update_mdt(me: string?, dt: number)
        age += dt
        if not started and age > 30 and usable then
            usable = false
            table.clear(out)
            log("mdt: off, the plugin vcpdfr_core is missing or too old")
        end
        if not usable then return end
        if me ~= nil then
            for i = 1, math.min(#todo, 3) do
                local o = table.remove(todo, 1)
                local run = orders[tostring(o.id)]
                if run ~= nil then
                    local ok, err = pcall(run, o, nil, me)
                    if not ok then
                        log("mdt: order " .. tostring(o.id) .. ": " .. tostring(err))
                        answer(o.n, false, "Operation impossible.")
                    end
                end
            end
            plate_reader(me, dt)
        end
        slow += dt
        if slow >= 0.5 and V.api_state ~= nil then
            slow = 0
            local state = V.api_state()
            follow_calls(state)
            if #out < 20 then now(state) end
            if not told and mdt.url ~= nil and state.duty ~= "off" then
                told = true
                hint("ORDINATEUR DE POLICE", "Ouvrez " .. mdt.url .. " dans votre navigateur, ou depuis la radio.", 9)
            end
        end
        if not mdt.db then return end -- the plugin is still starting
        for _ = 1, math.min(#out, C.MDT_SENDS) do
            local message = table.remove(out, 1)
            local ok, err = pcall(function() vise.events.emit("vcpdfr.core.mdt.put", message) end)
            if not ok then log("mdt: not sent: " .. tostring(message.into or message.key) .. ": " .. tostring(err)) end
        end
    end
end
