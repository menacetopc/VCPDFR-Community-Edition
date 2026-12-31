-- VCPDFR: the career of Jason Duval, one for each department. Whoever starts in Vice Beach is a Cadet there, no matter what
-- he is in Vice City: rank, money, reputation, weapons, uniform and the figures belong to the department.
-- Each department has a patrol zone: the land nearer to its station than to any other. Dispatch calls only there. The Highway
-- Patrol has all of Leonida, and so has SWAT duty.
-- The department on duty uses the saved values every module knows ("xp", "duty_pay" ...). Changing puts them aside as
-- "career_<id>" and brings back those of the other, so no module has to know that there are several.
-- Everything is copied into the database of vcpdfr_core (plugins-source/vcpdfr_core/src/mdt/file.rs) a moment later. When the
-- save file of the mod is gone, the careers come back from there.
-- Changed and reset off duty only: at a station when going on duty, in the radio, or in the police computer.
-- Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.
local store = require("vcpdfr/technique/store")

return function(M: any)
    local C: any, V: any = M.C, M.V
    local log, hint = M.log, M.hint

    C.OFFICER_NAME = "Jason Duval"
    C.ZONES_ON = true -- false: calls everywhere, whatever the department
    C.ZONE_WAIT_S = 6 -- outside for this long before dispatch says so
    C.SWAT_RANK = "Sergeant" -- SWAT duty from this rank on, in the department being played. A name of C.RANKS; "Cadet": for everybody
    C.CONFIRM_S = 12 -- a reset has to be confirmed within this time

    -- station: C.BUILTIN_STATIONS (vcpdfr.luau). The uniforms name their department themselves: C.UNIFORMS (uniform.luau)
    C.DEPARTMENTS = {
        { id = "vice_city", name = "Vice City Police Department", short = "VCPD", station = "vice_city_pd" },
        { id = "vice_beach", name = "Vice Beach Police Department", short = "VBPD", station = "vice_beach_pd" },
        { id = "vice_dade", name = "Vice-Dale Police Department", short = "VDPD", station = "vice_dale_pd" },
        { id = "key_lento", name = "Key Lento Police Department", short = "KLPD", station = "key_lento_pd" },
        { id = "highway", name = "Leonida Highway Patrol", short = "LHP", station = "leonida_highway_patrol", everywhere = true },
        { id = "leonard", name = "Leonard County Sheriff's Office", short = "LCSO", station = "leonard_county_so" },
        { id = "mariana", name = "Mariana County Sheriff's Department", short = "MCSD", station = "mariana_county_so" },
        { id = "hamlet", name = "Hamlet Police Department", short = "HPD", station = "hamlet_pd" },
        { id = "port_gellhorn", name = "Port Gellhorn Police Department", short = "PGPD", station = "port_gellhorn_pd" },
        { id = "ambrosia", name = "Ambrosia Police Department", short = "APD", station = "ambrosia_pd" },
        { id = "capri", name = "Capri Police Department", short = "CPD", station = "capri_pd" },
        { id = "watson_bay", name = "Watson Bay Police Department", short = "WBPD", station = "watson_bay_pd" },
        { id = "coast_guard", name = "National Coast Guard", short = "NCG", station = "coast_guard_southwind" },
        { id = "belville", name = "Belville Police Department", short = "BVPD", station = "belville_pd" },
        { id = "waning_sands", name = "Waning Sands Police Department", short = "WSPD", station = "waning_sands_pd" },
        { id = "kelly", name = "Kelly County Sheriff's Office", short = "KCSO", station = "kelly_county_so" },
        -- one building in Moreau for both, the land around it is Lummox County
        { id = "lummox", name = "Lummox County Sheriff's Office", short = "LMSO", station = "leonida_highway_patrol" },
    }
    -- the values that belong to one career
    local KEYS = { "xp", "arrests", "citations", "pursuits_won", "duty_pay", "reputation", "misconduct", "armory", "uniform_pick", "swat_uniform_pick",
        "uniform_pieces", "mil_xp", "mil_stats" }
    -- figures of a whole career, in the order they are shown
    local FIGURES = { { "shifts", "Services effectues" }, { "secs", "Temps de service" }, { "calls", "Interventions" }, { "arrests", "Arrestations" }, { "citations", "Contraventions" },
        { "warnings", "Avertissements" }, { "pursuits", "Poursuites" }, { "shootouts", "Fusillades securisees" }, { "evidence", "Preuves deposees" }, { "won", "Affaires gagnees" },
        { "lost", "Affaires perdues" }, { "force", "Fautes graves" }, { "earned", "Argent gagne" }, { "best_shift", "Meilleur service" } }

    local function find(id: any): any
        for _, d in C.DEPARTMENTS do
            if d.id == id then return d end
        end
        return nil
    end
    local function number(key: string, default: number): number
        local n = store.get(key)
        return if type(n) == "number" then n else default
    end

    -- ---------------------------------------------------------------------
    -- Uniforms: every department wears its own
    -- ---------------------------------------------------------------------
    local owner: { [number]: string } = {}
    for i, u in C.UNIFORMS or {} do owner[i] = u.dept end
    local function first_uniform(id: string): number
        for i in C.UNIFORMS or {} do
            if owner[i] == id and not C.UNIFORMS[i].swat_only then return i end
        end
        return 1
    end

    -- ---------------------------------------------------------------------
    -- What is saved: { active, fresh, careers = { [id] = { tally, xp, money, rep } } }
    -- ---------------------------------------------------------------------
    local all: any = store.get("departments")
    local lost = false -- nothing saved at all: the database may know more
    if type(all) ~= "table" or type(all.careers) ~= "table" or find(all.active) == nil then
        local played = number("xp", 0) > 0 or number("arrests", 0) > 0
        lost = not played
        all = { active = owner[number("uniform_pick", 1)] or C.DEPARTMENTS[1].id, careers = {}, fresh = not played or nil }
        all.careers[all.active] = { tally = { arrests = number("arrests", 0), citations = number("citations", 0), pursuits = number("pursuits_won", 0) } } -- counted before there were departments
        store.set("departments", all)
        if played then log("departments: the career so far belongs to " .. all.active) end
    end
    local function career(id: string): any
        local c = all.careers[id]
        if type(c) ~= "table" then
            c = {}
            all.careers[id] = c
        end
        if type(c.tally) ~= "table" then c.tally = {} end
        return c
    end
    local function save() store.set("departments", all) end
    V.department = find(all.active)

    -- what the lists show of a department nobody works for at the moment
    local function sum_up()
        local c = career(all.active)
        c.xp, c.money, c.rep = M.xp(), V.pay, V.rep
    end

    -- ---------------------------------------------------------------------
    -- Changing
    -- ---------------------------------------------------------------------
    -- The locker offers the uniforms of the department. Of the NOOSE equipment it lends mask, vest and gloves (row.only), which
    -- carry no badge. Anything else saved earlier goes back to the standard uniform.
    function V.uniform_allowed(i: number, row: any?): boolean
        return owner[i] == all.active or (owner[i] == nil and row ~= nil and row.only ~= nil)
    end
    function V.standard_uniform(): number return first_uniform(all.active) end
    local function own_uniform()
        if not V.uniform_allowed(V.uniform_pick) then
            V.uniform_pick = first_uniform(all.active)
            store.set("uniform_pick", V.uniform_pick)
        end
        local dropped = false
        for _, row in C.SHOP or {} do
            local from = (V.pieces or {})[row.id]
            if from ~= nil and from ~= 0 and not V.uniform_allowed(from, row) then
                V.pieces[row.id] = nil
                dropped = true
            end
        end
        if dropped then store.set("uniform_pieces", V.pieces) end
    end

    -- the saved values are those of the active department again: every module takes them
    local function take_over()
        V.department = find(all.active)
        V.rep = math.clamp(number("reputation", C.REP_START), 0, 100)
        V.pay = number("duty_pay", C.PAY_START)
        V.misconduct = number("misconduct", 0)
        local armory = store.get("armory")
        V.armory = if type(armory) == "table" then armory else {}
        V.armory.owned, V.armory.carry = V.armory.owned or {}, V.armory.carry or {}
        V.uniform_pick = number("uniform_pick", first_uniform(all.active))
        V.swat_uniform_pick = number("swat_uniform_pick", 4)
        local pieces = store.get("uniform_pieces")
        V.pieces = if type(pieces) == "table" then pieces else {}
        own_uniform()
        M.set_career({ xp = number("xp", 0), arrests = number("arrests", 0), citations = number("citations", 0), pursuits_won = number("pursuits_won", 0) })
        if V.new_shift ~= nil then V.shift = V.new_shift() end
        if V.forget_orders ~= nil then V.forget_orders() end
        if V.mil_career ~= nil then V.mil_career() end
        sum_up()
    end
    local function values(): any
        local kept = {}
        for _, key in KEYS do kept[key] = store.get(key) end
        return kept
    end
    local function put_back(kept: any)
        if type(kept) ~= "table" then kept = {} end
        for _, key in KEYS do
            if kept[key] == nil then store.remove(key) else store.set(key, kept[key]) end
        end
        if kept.uniform_pick == nil then store.set("uniform_pick", first_uniform(all.active)) end
    end
    if all.loading then -- the game stopped in the middle of a change: finish it
        log("departments: finishing the change to " .. all.active)
        put_back(store.get("career_" .. all.active))
        all.loading = nil
        save()
        take_over()
    end
    own_uniform()

    -- nil: possible now. Else the reason, in words for the player
    local function refusal(): string?
        if M.on_duty() or V.mil_on then return "Quittez d'abord le service." end
        if #M.prisoners() > 0 then return "Conduisez d'abord vos detenus au commissariat." end
        if V.evidence_due ~= nil and V.evidence_due() then return "Deposez d'abord les preuves au commissariat." end
        return nil
    end

    local function told(text: string)
        hint("CARRIERE", text, 7)
        vise.events.emit("vcpdfr.department", { id = all.active, name = V.department.name, rank = M.rank(), xp = M.xp() }) -- docs/API.md
        if V.plugin_event ~= nil then V.plugin_event("OnDepartmentChanged", V.career_card()) end
        V.show_careers()
    end

    function V.change_department(id: any): (boolean, string)
        local to = find(id)
        if to == nil then return false, "Service inconnu." end
        if id == all.active then return true, to.name end
        local why = refusal()
        if why ~= nil then return false, why end
        local from = all.active
        sum_up()
        all.fresh = nil
        -- first everything is put aside, then the mark, then the values: whenever the game stops, nothing is lost
        store.set("career_" .. from, values())
        all.active, all.loading = id, true
        save()
        store.flush()
        put_back(store.get("career_" .. id))
        store.flush()
        all.loading = nil
        save()
        store.remove("career_" .. id)
        store.flush()
        take_over()
        log(string.format("departments: %s -> %s, %d XP", from, id, M.xp()))
        told(string.format("%s, %s : %s.", C.OFFICER_NAME, M.rank(), to.name))
        return true, to.name
    end

    -- The first shift ever: the station decides. Later the player does.
    local function at_station(station: any): { any } -- two may share a building
        local list = {}
        for _, d in C.DEPARTMENTS do
            if station ~= nil and d.station == station.builtin then table.insert(list, d) end
        end
        return list
    end
    V.departments_at = at_station
    function V.career_fresh(): boolean return all.fresh == true end
    function V.start_career(station: any)
        if not all.fresh then return end
        local d = at_station(station)[1]
        all.fresh = nil
        if d ~= nil and d.id ~= all.active then
            all.careers = { [d.id] = { tally = {} } }
            all.active = d.id
            store.set("uniform_pick", first_uniform(d.id))
            take_over()
        end
        save()
        told(string.format("%s, %s : %s.", C.OFFICER_NAME, M.rank(), V.department.name))
    end

    -- ---------------------------------------------------------------------
    -- Patrol zones
    -- ---------------------------------------------------------------------
    local at: { [string]: any } = {} -- where the stations stand
    for _, d in C.DEPARTMENTS do
        for _, st in C.BUILTIN_STATIONS or {} do
            if st.builtin == d.station then at[d.id] = { x = st.x, y = st.y } end
        end
    end
    function V.zone_at(x: number, y: number): string?
        local best, best_d = nil, math.huge
        for _, d in C.DEPARTMENTS do
            local p = at[d.id]
            if p ~= nil and not d.everywhere then
                local far = (p.x - x) ^ 2 + (p.y - y) ^ 2
                if far < best_d then best, best_d = d.id, far end
            end
        end
        return best
    end
    -- does the department being played answer calls here?
    function V.in_zone(x: number?, y: number?): boolean
        if not C.ZONES_ON or x == nil or y == nil or V.department.everywhere or V.duty_mode == "swat" then return true end
        local zone = V.zone_at(x, y :: number)
        return zone == nil or zone == all.active
    end
    local outside, told_out = 0.0, false
    -- on duty, a few times a second: tells when the zone is left and entered again
    local function watch_zone(dt: number)
        local x, y = M.position()
        if not M.on_duty() or V.mil_on or x == nil then
            outside, told_out = 0, false
            return
        end
        if V.in_zone(x, y) then
            if told_out then hint("ZONE DE PATROUILLE", "De retour dans votre zone. Le central vous transmet de nouveau des appels.", 5) end
            outside, told_out = 0, false
            return
        end
        outside += dt
        if outside >= C.ZONE_WAIT_S and not told_out then
            told_out = true
            local zone = find(V.zone_at(x, y :: number))
            hint("ZONE DE PATROUILLE", string.format("Vous quittez votre zone. Ici patrouille : %s. Pas d'appels jusqu'a votre retour.", if zone ~= nil then zone.name else "?"), 8)
        end
    end

    -- ---------------------------------------------------------------------
    -- Starting again
    -- ---------------------------------------------------------------------
    -- id of a department, or "all". The last single one can be taken back.
    function V.reset_career(id: any): (boolean, string)
        local why = refusal()
        if why ~= nil then return false, why end
        if id == "all" then
            for _, d in C.DEPARTMENTS do store.remove("career_" .. d.id) end
            store.remove("career_undo")
            all.careers = {}
            put_back(nil)
            log("departments: everything reset")
        elseif find(id) ~= nil then
            local active = id == all.active
            if active then sum_up() end
            store.set("career_undo", { id = id, kept = if active then values() else store.get("career_" .. id), career = career(id) })
            all.careers[id] = nil
            if active then put_back(nil) else store.remove("career_" .. id) end
            log("departments: reset, " .. id)
        else
            return false, "Service inconnu."
        end
        save()
        store.flush()
        take_over()
        told(if id == "all" then "Toute la progression est effacee." else string.format("Progression effacee : %s.", (find(id) :: any).name))
        return true, "Progression effacee."
    end
    function V.undo_reset(): (boolean, string)
        local undo = store.get("career_undo")
        if type(undo) ~= "table" or find(undo.id) == nil then return false, "Rien a annuler." end
        local why = refusal()
        if why ~= nil then return false, why end
        all.careers[undo.id] = undo.career
        if undo.id == all.active then
            put_back(undo.kept)
        elseif undo.kept ~= nil then
            store.set("career_" .. undo.id, undo.kept)
        end
        store.remove("career_undo")
        save()
        store.flush()
        take_over()
        log("departments: reset taken back, " .. undo.id)
        told(string.format("Progression retablie : %s.", (find(undo.id) :: any).name))
        return true, "Progression retablie."
    end

    -- ---------------------------------------------------------------------
    -- SWAT duty has to be earned
    -- ---------------------------------------------------------------------
    local function swat_xp(): number
        for _, r in C.RANKS or {} do
            if r.name == C.SWAT_RANK then return r.xp end
        end
        return 0
    end
    -- nil: allowed. Else the reason, in words for the player
    function V.swat_refusal(): string?
        local missing = swat_xp() - M.xp()
        if missing <= 0 then return nil end
        return string.format("Service SWAT : a partir du grade %s dans ce service. Encore %d XP.", C.SWAT_RANK, missing)
    end

    -- for other mods and plugins: a copy, changing it changes nothing
    function V.career_card(): any
        return { name = C.OFFICER_NAME, department = all.active, department_name = V.department.name, rank = M.rank(), xp = M.xp(), money = V.pay, reputation = V.rep,
            figures = table.clone(career(all.active).tally) }
    end

    -- ---------------------------------------------------------------------
    -- Figures
    -- ---------------------------------------------------------------------
    local function count(what: string, n: number?)
        local t = career(all.active).tally
        t[what] = (tonumber(t[what]) or 0) + (n or 1)
    end
    local note = V.note
    function V.note(event: string, a: any, b: any)
        local shift = V.shift
        note(event, a, b)
        if V.mil_on then return end
        if event == "xp" then
            if (tonumber(b) or 0) > 0 then count("earned", b) end
        elseif event == "duty" then
            if a == true and not V.resuming then
                count("shifts")
            elseif a ~= true and type(shift) == "table" then
                local t = career(all.active).tally
                count("secs", math.floor(shift.secs or 0))
                t.best_shift = math.max(tonumber(t.best_shift) or 0, shift.xp or 0)
                sum_up()
            end
        elseif event == "booked" then count("arrests")
        elseif event == "ticket" and a then count("citations")
        elseif event == "release" and a == "warn" then count("warnings")
        elseif event == "pursuit" then count("pursuits")
        elseif event == "secured" then count("shootouts")
        elseif event == "force" and a ~= "review" then count("force")
        else return end
        save()
    end
    local tell = V.tell
    function V.tell(what: string, ...: any)
        if tell ~= nil then tell(what, ...) end
        if what == "verdict" then
            local case, result = ...
            if case.name ~= "X" then
                count(if result == "dismissed" then "lost" else "won")
                save()
            end
        elseif what == "evidence" then
            local items, where = ...
            if where == "station" then
                count("evidence", #items)
                save()
            end
        end
    end
    vise.events.on("vcpdfr.call", function(p: any)
        if type(p) ~= "table" or V.mil_on or p.call == nil or p.call == "self" then return end
        local free = { offer = true, patrol = true, none = true }
        if free[p.before] and not free[p.activity] then
            count("calls")
            save()
        end
    end)

    local function figure(key: string): string
        local n = tonumber(career(all.active).tally[key]) or 0
        if key == "secs" then return string.format("%d H %02d", math.floor(n / 3600), math.floor(n / 60) % 60) end
        if key == "earned" then return string.format("$%d", n) end
        if key == "best_shift" then return string.format("%d XP", n) end
        return tostring(math.floor(n))
    end

    -- ---------------------------------------------------------------------
    -- Radio
    -- ---------------------------------------------------------------------
    local clock = 0.0
    local confirm: any = nil -- { id, t }
    function V.career_rows(category: string, _s: any, row: any): { any }
        local list = {}
        if category == "career_stats" then
            table.insert(list, row("Grade", "none", V.department.name, true, "rank", M.rank()))
            for _, f in FIGURES do table.insert(list, row(f[2], "none", V.department.name, true, f[1], figure(f[1]))) end
            return list
        end
        local why = refusal()
        if category == "career_reset" then
            local sure = function(id: string): string? return if confirm ~= nil and confirm.id == id then "SUR ?" else nil end
            table.insert(list, row("Recommencer dans ce service", "career_reset", why or ("Efface grade, argent, armes et chiffres : " .. V.department.name), why == nil, all.active, sure(all.active)))
            table.insert(list, row("Tout effacer", "career_reset", why or "Efface la progression dans tous les services.", why == nil, "all", sure("all")))
            table.insert(list, row("Annuler le dernier effacement", "career_undo", why or "Retablit la progression effacee en dernier.", why == nil and store.get("career_undo") ~= nil))
            return list
        end
        table.insert(list, row("Statistiques", "page", V.department.name, true, "career_stats"))
        for _, d in C.DEPARTMENTS do
            local on, c = d.id == all.active, all.careers[d.id]
            table.insert(list, row(d.name, "department", if on then "Votre service actuel." elseif why ~= nil then why elseif d.everywhere then "Zone : tout Leonida. Validez pour y continuer votre carriere."
                    else "Zone autour de ce poste. Validez pour y continuer votre carriere.",
                on or why == nil, d.id, if on then "ON" else M.rank_of(if c ~= nil then c.xp or 0 else 0)))
        end
        table.insert(list, row("Effacer la progression", "page", "Recommencer dans un service ou partout.", true, "career_reset"))
        return list
    end
    function V.career_action(id: string, value: any): string
        local _, text
        if id == "department" then
            _, text = V.change_department(value)
        elseif id == "career_undo" then
            _, text = V.undo_reset()
        elseif confirm == nil or confirm.id ~= value then
            confirm = { id = value, t = clock }
            return "Validez encore une fois pour effacer."
        else
            confirm = nil
            _, text = V.reset_career(value)
        end
        return text
    end

    -- ---------------------------------------------------------------------
    -- Police computer and database
    -- ---------------------------------------------------------------------
    local shown: { [string]: string } = {}
    local uniforms: { [string]: { string } } = {} -- names for the page
    for i, u in C.UNIFORMS or {} do
        if owner[i] ~= nil then
            uniforms[u.dept] = uniforms[u.dept] or {}
            table.insert(uniforms[u.dept], u.name)
        end
    end
    function V.show_careers()
        if V.mdt_put == nil then return end
        sum_up()
        local undo = store.get("career_undo")
        for i, d in C.DEPARTMENTS do
            local c = all.careers[d.id] or { tally = {} }
            local parts = { tostring(d.id == all.active), tostring(c.xp), tostring(c.money), tostring(c.rep), tostring(type(undo) == "table" and undo.id == d.id) }
            local figures = {}
            for _, f in FIGURES do
                figures[f[1]] = tonumber(c.tally[f[1]]) or 0
                table.insert(parts, tostring(figures[f[1]]))
            end
            local mark = table.concat(parts, "|")
            if shown[d.id] ~= mark then
                shown[d.id] = mark
                V.mdt_put("departments", d.id, { name = d.name, short = d.short, order = i, active = d.id == all.active, xp = c.xp or 0, money = c.money or C.PAY_START, rep = c.rep or C.REP_START,
                    rank = M.rank_of(c.xp or 0), undo = parts[5] == "true", figures = figures,
                    x = if at[d.id] ~= nil then math.floor(at[d.id].x) else nil, y = if at[d.id] ~= nil then math.floor(at[d.id].y) else nil, everywhere = d.everywhere == true, swat_rank = C.SWAT_RANK, swat_xp = swat_xp(), uniforms = uniforms[d.id] })
            end
        end
    end
    if V.mdt_order ~= nil then
        local function order(id: string, fn: (any) -> (boolean, string))
            V.mdt_order(id, function(o: any) V.mdt_answer(o.n, fn(o.value)) end)
        end
        order("department", V.change_department)
        order("career_reset", V.reset_career) -- the page asks first
        order("career_undo", V.undo_reset)
    end

    -- a value as text, the same for the same content
    local function mark_of(v: any): string
        if type(v) ~= "table" then return type(v) .. tostring(v) end
        local keys = {}
        for k in v do table.insert(keys, k) end
        table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
        local out = {}
        for _, k in keys do table.insert(out, tostring(k) .. "=" .. mark_of(v[k])) end
        return "{" .. table.concat(out, ",") .. "}"
    end
    local copied: { [string]: string } = {}
    local turn = 0
    -- one value at a time goes into the database, when it has changed. { v = nil }: there is none
    local function copy_next()
        turn = turn % (#KEYS + 1) + 1
        local id, key, value = all.active, KEYS[turn], nil
        if key == nil then
            id, key = "_list", "departments"
            sum_up()
            value = all
        else
            value = store.get(key)
        end
        local mark = mark_of(value)
        if copied[id .. key] ~= mark then
            copied[id .. key] = mark
            if key == "departments" then -- every department by itself, so no event gets too long
                V.mdt_put("careers", "_list", { active = { v = all.active } })
                for _, d in C.DEPARTMENTS do V.mdt_put("careers", d.id, { career = { v = all.careers[d.id] } }) end
            else
                V.mdt_put("careers", id, { [key] = { v = value } })
            end
        end
    end

    local back: any = nil -- what comes out of the database: [id][key] = value
    vise.events.on("vcpdfr.core.mdt.db", function(p: any)
        if lost and type(p) == "table" and (tonumber(p.careers) or 0) > 0 and not M.on_duty() then
            back = {}
            vise.events.emit("vcpdfr.core.mdt.restore", {})
        end
        lost = false
    end)
    vise.events.on("vcpdfr.core.mdt.career", function(p: any)
        if back == nil or type(p) ~= "table" then return end
        if not p.done then
            if type(p.id) == "string" and type(p.key) == "string" and type(p.value) == "table" then
                back[p.id] = back[p.id] or {}
                back[p.id][p.key] = p.value.v
            end
            return
        end
        local found = back
        back = nil
        local active = if found._list ~= nil then found._list.active else nil
        if find(active) == nil or found[active] == nil or M.on_duty() then return end
        all = { active = active, careers = {} }
        for _, d in C.DEPARTMENTS do
            local f = found[d.id]
            if f ~= nil then
                if type(f.career) == "table" then all.careers[d.id] = f.career end
                f.career = nil
                if d.id ~= active and next(f) ~= nil then store.set("career_" .. d.id, f) end
            end
        end
        put_back(found[active])
        save()
        store.flush()
        take_over()
        log("departments: careers restored from the database, " .. active)
        told("Votre progression a ete retablie depuis la base de donnees.")
    end)

    local wait = 0.0
    function V.update_careers(dt: number)
        clock += dt
        if confirm ~= nil and clock - confirm.t > C.CONFIRM_S then confirm = nil end
        wait -= dt
        if wait > 0 then return end
        wait = 0.5
        watch_zone(0.5)
        if V.mdt_put == nil or lost or back ~= nil then return end -- first see what the database has
        copy_next()
        if turn == 1 then V.show_careers() end
    end
end
