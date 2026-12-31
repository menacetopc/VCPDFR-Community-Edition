-- VCPDFR: characters. Each officer has a name, a badge and a career of their own: rank, money, reputation, weapons, uniform,
-- military service and figures for their whole life. The one you play uses the saved values every module knows ("xp",
-- "duty_pay" ...). Changing puts them aside as "officer_<id>" and brings back those of the other one, so no module has to
-- know that there are several. What was there before this module belongs to the first officer.
-- Changed off duty only: in the radio (page "officers") or in the police computer, where names are written.
-- Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.
local store = require("vcpdfr/technique/store")

return function(M: any)
    local C: any, V: any = M.C, M.V
    local log, hint = M.log, M.hint

    C.OFFICERS_MAX = 8 -- all of VCPDFR has 64 KB to save in

    -- the values that belong to one officer
    local KEYS = { "xp", "arrests", "citations", "pursuits_won", "duty_pay", "reputation", "misconduct", "armory", "uniform_pick", "swat_uniform_pick",
        "uniform_pieces", "mil_xp", "mil_stats" }
    -- figures for life: how the page and the radio name them, in this order
    local FIGURES = { { "shifts", "Services effectues" }, { "secs", "Temps de service" }, { "calls", "Interventions" }, { "arrests", "Arrestations" }, { "citations", "Contraventions" },
        { "warnings", "Avertissements" }, { "pursuits", "Poursuites" }, { "shootouts", "Fusillades securisees" }, { "evidence", "Preuves deposees" }, { "won", "Affaires gagnees" },
        { "lost", "Affaires perdues" }, { "force", "Fautes graves" }, { "earned", "Argent gagne" }, { "best_shift", "Meilleur service" } }

    local function clean(value: any, most: number): string
        local text = string.gsub(string.gsub(tostring(value or ""), "[|~<>]", ""), "[%s%c]+", " ")
        text = string.match(text, "^ ?(.-) ?$") or ""
        if #text <= most then return text end
        while most > 0 and string.byte(text, most + 1) >= 0x80 and string.byte(text, most + 1) < 0xC0 do most -= 1 end -- never half a letter
        return string.sub(text, 1, most)
    end

    -- ---------------------------------------------------------------------
    -- The list
    -- ---------------------------------------------------------------------
    local all: any = store.get("officers")
    if type(all) ~= "table" or type(all.list) ~= "table" or #all.list == 0 then all = nil end

    local function find(id: any): (any, number?)
        for i, o in if all ~= nil then all.list else {} do
            if o.id == id then return o, i end
        end
        return nil, nil
    end
    local function new_officer(name: string?): any
        local taken = {}
        for _, o in if all ~= nil then all.list else {} do taken[o.badge] = true end
        local badge = ""
        repeat badge = tostring(M.rand_int(1000, 9999)) until not taken[badge]
        local next_id = if all ~= nil then (tonumber(all.next) or #all.list) + 1 else 1
        if all ~= nil then all.next = next_id end
        return { id = "o" .. next_id, name = name or (M.pick(C.FIRST_NAMES) .. " " .. M.pick(C.LAST_NAMES)), badge = badge, callsign = "", note = "", tally = {} }
    end
    local function number(key: string, default: number): number
        local n = store.get(key)
        return if type(n) == "number" then n else default
    end
    if all == nil then
        local first = new_officer(nil)
        first.tally = { arrests = number("arrests", 0), citations = number("citations", 0), pursuits = number("pursuits_won", 0) } -- counted before there were characters
        all = { active = first.id, next = 1, list = { first } }
        store.set("officers", all)
        log("characters: " .. first.name .. " has the career so far")
    end
    if find(all.active) == nil then all.active = all.list[1].id end
    for _, o in all.list do
        if type(o.tally) ~= "table" then o.tally = {} end
        o.name = if clean(o.name, 40) ~= "" then clean(o.name, 40) else "Officer"
    end
    V.officer = find(all.active)

    local function save() store.set("officers", all) end

    -- what the list shows of somebody who is not on duty: a copy of the values taken when they left
    local function sum_up(o: any)
        o.xp, o.money, o.rep = M.xp(), V.pay, V.rep
        local uniform = C.UNIFORMS ~= nil and C.UNIFORMS[V.uniform_pick] or nil
        o.department = if uniform ~= nil then uniform.name else nil
    end

    -- ---------------------------------------------------------------------
    -- Changing
    -- ---------------------------------------------------------------------
    -- the saved values are those of the active one again: every module takes them
    local function take_over()
        V.rep = math.clamp(number("reputation", C.REP_START), 0, 100)
        V.pay = number("duty_pay", C.PAY_START)
        V.misconduct = number("misconduct", 0)
        local armory = store.get("armory")
        V.armory = if type(armory) == "table" then armory else {}
        V.armory.owned, V.armory.carry = V.armory.owned or {}, V.armory.carry or {}
        V.uniform_pick = number("uniform_pick", 1)
        if C.UNIFORMS == nil or C.UNIFORMS[V.uniform_pick] == nil or C.UNIFORMS[V.uniform_pick].swat_only then V.uniform_pick = 1 end
        V.swat_uniform_pick = number("swat_uniform_pick", 4)
        local pieces = store.get("uniform_pieces")
        V.pieces = if type(pieces) == "table" then pieces else {}
        M.set_career({ xp = number("xp", 0), arrests = number("arrests", 0), citations = number("citations", 0), pursuits_won = number("pursuits_won", 0) })
        if V.new_shift ~= nil then V.shift = V.new_shift() end
        if V.forget_orders ~= nil then V.forget_orders() end
        if V.mil_career ~= nil then V.mil_career() end
    end
    local function bring_back(id: string)
        local kept = store.get("officer_" .. id)
        if type(kept) ~= "table" then kept = {} end
        for _, key in KEYS do
            if kept[key] == nil then store.remove(key) else store.set(key, kept[key]) end
        end
    end
    if all.loading then -- the game stopped in the middle of a change: finish it
        log("characters: finishing the change to " .. V.officer.name)
        bring_back(all.active)
        all.loading = nil
        save()
        take_over()
    end

    -- nil: possible now. Else the reason, in words for the player
    function V.officer_refusal(): string?
        if M.on_duty() or V.mil_on then return "Quittez d'abord le service." end
        if #M.prisoners() > 0 then return "Conduisez d'abord vos detenus au commissariat." end
        if V.evidence_due ~= nil and V.evidence_due() then return "Deposez d'abord les preuves au commissariat." end
        return nil
    end

    function V.change_officer(id: any): (boolean, string)
        local to = find(id)
        if to == nil then return false, "Personnage inconnu." end
        if to == V.officer then return true, to.name end
        local why = V.officer_refusal()
        if why ~= nil then return false, why end
        local from = V.officer
        local kept = {}
        for _, key in KEYS do kept[key] = store.get(key) end
        sum_up(from)
        -- first everything is put aside, then the mark, then the values: whenever the game stops, nothing is lost
        store.set("officer_" .. from.id, kept)
        all.active, all.loading = to.id, true
        save()
        store.flush()
        bring_back(to.id)
        store.flush()
        all.loading = nil
        save()
        store.remove("officer_" .. to.id)
        store.flush()
        V.officer = to
        take_over()
        sum_up(to)
        log(string.format("characters: %s -> %s, %d XP", from.name, to.name, to.xp))
        hint("PERSONNAGE", string.format("%s, matricule %s, %s.", to.name, to.badge, M.rank()), 6)
        vise.events.emit("vcpdfr.officer", { id = to.id, name = to.name, before = from.id }) -- docs/API.md
        if V.plugin_event ~= nil then V.plugin_event("OnOfficerChanged", V.officer_card()) end
        V.show_officers()
        return true, to.name
    end

    -- ---------------------------------------------------------------------
    -- Making, changing, removing
    -- ---------------------------------------------------------------------
    local function write(o: any, v: any): string?
        if v.name ~= nil then
            local name = clean(v.name, 40)
            if #name < 2 then return "Le nom est trop court." end
            o.name = name
        end
        if v.badge ~= nil then o.badge = clean(v.badge, 12) end
        if v.callsign ~= nil then o.callsign = clean(v.callsign, 16) end
        if v.note ~= nil then o.note = clean(v.note, 400) end
        return nil
    end
    function V.create_officer(v: any?): (boolean, string)
        if #all.list >= C.OFFICERS_MAX then return false, "Vous avez deja le maximum de personnages." end
        local o = new_officer(nil)
        local why = if type(v) == "table" then write(o, v) else nil
        if why ~= nil then return false, why end
        o.xp, o.money, o.rep = 0, C.PAY_START, C.REP_START
        table.insert(all.list, o)
        save()
        log("characters: new, " .. o.name)
        V.show_officers()
        return true, o.name
    end
    function V.edit_officer(id: any, v: any): (boolean, string)
        local o = find(id)
        if o == nil or type(v) ~= "table" then return false, "Personnage inconnu." end
        local why = write(o, v)
        if why ~= nil then return false, why end
        save()
        V.show_officers()
        return true, o.name
    end
    function V.remove_officer(id: any): (boolean, string)
        local o, i = find(id)
        if o == nil then return false, "Personnage inconnu." end
        if o == V.officer then return false, "Choisissez d'abord un autre personnage." end
        table.remove(all.list, i)
        store.remove("officer_" .. o.id)
        save()
        log("characters: removed, " .. o.name)
        if V.mdt_drop ~= nil then V.mdt_drop("officers", o.id) end
        return true, o.name
    end

    -- for other mods and plugins: a copy, changing it changes nothing
    function V.officer_card(): any
        local o = V.officer
        return { id = o.id, name = o.name, badge = o.badge, callsign = o.callsign, rank = M.rank(), xp = M.xp(), figures = table.clone(o.tally) }
    end

    -- ---------------------------------------------------------------------
    -- Figures for life
    -- ---------------------------------------------------------------------
    local function count(what: string, n: number?)
        local t = V.officer.tally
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
                count("secs", math.floor(shift.secs or 0))
                V.officer.tally.best_shift = math.max(tonumber(V.officer.tally.best_shift) or 0, shift.xp or 0)
                sum_up(V.officer)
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
        if type(p) ~= "table" or V.mil_on or p.call == "self" then return end
        local free = { offer = true, patrol = true, none = true }
        if free[p.before] and not free[p.activity] and p.call ~= nil then
            count("calls")
            save()
        end
    end)

    local function figure(o: any, key: string): string
        local n = tonumber(o.tally[key]) or 0
        if key == "secs" then return string.format("%d H %02d", math.floor(n / 3600), math.floor(n / 60) % 60) end
        if key == "earned" then return string.format("$%d", n) end
        if key == "best_shift" then return string.format("%d XP", n) end
        return tostring(math.floor(n))
    end

    -- ---------------------------------------------------------------------
    -- Radio
    -- ---------------------------------------------------------------------
    function V.officer_rows(category: string, _s: any, row: any): { any }
        local list = {}
        if category == "officer_stats" then
            table.insert(list, row("Grade", "none", V.officer.name, true, "rank", M.rank()))
            for _, f in FIGURES do table.insert(list, row(f[2], "none", V.officer.name, true, f[1], figure(V.officer, f[1]))) end
            return list
        end
        local why = V.officer_refusal()
        table.insert(list, row("Statistiques du personnage", "page", V.officer.name, true, "officer_stats"))
        for _, o in all.list do
            local on = o == V.officer
            table.insert(list, row(o.name, "officer", if on then "Votre personnage actuel." elseif why ~= nil then why else string.format("Matricule %s, %d XP. Validez pour jouer ce personnage.", o.badge, o.xp or 0),
                on or why == nil, o.id, if on then "ON" else M.rank_of(o.xp or 0)))
        end
        table.insert(list, row("Nouveau personnage", "officer_new", "Commence comme Cadet. Le nom se change dans l'ordinateur de police.", #all.list < C.OFFICERS_MAX))
        return list
    end
    function V.officer_action(id: string, value: any): string
        local _, text = (if id == "officer_new" then V.create_officer else V.change_officer)(value)
        return text
    end

    -- ---------------------------------------------------------------------
    -- Police computer
    -- ---------------------------------------------------------------------
    local shown: { [string]: string } = {}
    function V.show_officers()
        if V.mdt_put == nil then return end
        for _, o in all.list do
            local on = o == V.officer
            if on then sum_up(o) end
            local parts = { o.name, o.badge, o.callsign, o.note, tostring(o.xp), tostring(o.money), tostring(o.rep), tostring(on), tostring(o.photo), tostring(o.department) }
            for _, f in FIGURES do table.insert(parts, tostring(o.tally[f[1]])) end
            local mark = table.concat(parts, "|")
            if shown[o.id] ~= mark then
                if shown[o.id] == nil and o.photo ~= nil then V.mdt_put("photos", o.photo, { portrait = true }) end -- used: not among the oldest that have to go
                shown[o.id] = mark
                local figures = {}
                for _, f in FIGURES do figures[f[1]] = tonumber(o.tally[f[1]]) or 0 end
                V.mdt_put("officers", o.id, { name = o.name, badge = o.badge, callsign = o.callsign, note = o.note, xp = o.xp or 0, money = o.money or 0, rep = o.rep or 0,
                    rank = M.rank_of(o.xp or 0), active = on, department = o.department or "", photo = o.photo or "", figures = figures })
            end
        end
    end
    if V.mdt_order ~= nil then
        local function answer(o: any, ok: boolean, text: string) V.mdt_answer(o.n, ok, text) end
        V.mdt_order("officer_pick", function(o: any) answer(o, V.change_officer(o.value)) end)
        V.mdt_order("officer_new", function(o: any) answer(o, V.create_officer(o.value)) end)
        V.mdt_order("officer_edit", function(o: any)
            local v = o.value
            if type(v) == "table" then answer(o, V.edit_officer(v.id, v)) end
        end)
        V.mdt_order("officer_remove", function(o: any) answer(o, V.remove_officer(o.value)) end)
        -- the game's picture as it is now becomes the portrait of the one you play
        V.mdt_order("officer_photo", function(o: any)
            local id = V.take_picture()
            if id ~= nil then
                V.officer.photo = id
                save()
                V.show_officers()
            end
            answer(o, id ~= nil, if id ~= nil then "Photo enregistree." else "Photo impossible.")
        end)
    end

    local wait = 0.0
    function V.update_officers(dt: number)
        wait -= dt
        if wait <= 0 then
            wait = 3
            V.show_officers()
        end
    end
end
