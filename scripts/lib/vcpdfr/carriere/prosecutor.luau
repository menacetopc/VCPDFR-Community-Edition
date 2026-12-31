-- VCPDFR: the prosecution. When the evidence of a call reaches the station, each case is weighed: how serious is the crime, how
-- much speaks against the person? Enough: charges, and a bonus on experience and pay that grows with the crime, in full only when
-- everything was secured. Too little: no charges, and nothing at all, not even for the arrest (case.pay, kept back until now).
-- Cases without evidence to hand in (a breath test, a warrant) go to court at once, as before (career.luau).
-- Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.
local Items = require("vcpdfr/controles/items")

return function(M: any)
    local C: any, V: any, log, hint = M.C, M.V, M.log, M.hint

    -- light, medium, serious
    C.CASE_NEED = { 1, 2, 3 } -- pieces of evidence for charges, never more than the case has to offer
    C.CASE_BONUS = { 40, 120, 260 } -- experience, the pay follows
    C.CASE_PARTIAL = 0.5 -- of it when something is missing
    C.CASE_SEVERITY = { -- what somebody had on them, by picture (controles/items.luau)
        pistol = 3, shotgun = 3, cocaine = 2, meth = 2, deal = 2, electronics = 2, stolen_bag = 2, bank_cards = 2, fake_ids = 2, plates = 2,
        burglar_tools = 2, weed = 1, pills = 1, shop_goods = 1, knife = 1,
    }
    local BY_CHARGE = { { "Assault", 3 }, { "Vehicle theft", 2 }, { "Fleeing", 2 }, { "Driving under", 2 }, { "Crime reported", 2 } }

    function V.case_severity(case: any): number
        local worst = if case.scene ~= nil then 3 else 1
        for _, c in case.charges do
            if c.bag then
                worst = math.max(worst, C.CASE_SEVERITY[Items.id_of(c.text)] or 1)
            else
                for _, k in BY_CHARGE do
                    if string.sub(c.text, 1, #k[1]) == k[1] then worst = math.max(worst, k[2]) end
                end
            end
        end
        return worst
    end

    -- pieces: what arrived for this person; scene: { secured, total } of the shooting, or nil
    function V.prosecute(case: any, pieces: number, scene: any)
        local complete = true
        local seen, there = 0, 0 -- there: what could have been secured at all
        local watched = 0
        for _, c in case.charges do
            if c.bag or c.how ~= nil then there += 1 else watched = 1 end
            if not c.proven then
                complete = false
            elseif not c.bag then
                if c.how ~= nil then pieces += 1 else seen = 1 end -- a test; what the officer saw counts once
            end
        end
        pieces += seen
        there += watched
        if scene ~= nil then
            pieces += scene.secured
            there += scene.total
            complete = complete and scene.secured >= scene.total
        end
        local severity = V.case_severity(case)
        local need = math.clamp(there, 1, C.CASE_NEED[severity])
        log(string.format("prosecution: %s, severity %d, %d of %d pieces, complete %s", case.name, severity, pieces, need, tostring(complete)))
        if pieces < need then
            V.note("case", false)
            if V.tell ~= nil then V.tell("verdict", case, "dismissed", severity) end
            hint("PARQUET", string.format("Pas de poursuites contre %s : %d preuves sur %d necessaires. Aucune prime.", case.name, pieces, need), 9)
            return
        end
        V.note("case", true, complete)
        if V.tell ~= nil then V.tell("verdict", case, if complete then "charged" else "part", severity) end
        local bonus, pay = C.CASE_BONUS[severity], case.pay or 0
        if complete then
            M.add_xp(pay + bonus, "dossier complet contre " .. case.name)
            hint("PARQUET", string.format("%s est poursuivi. Toutes les preuves sont la : prime complete.", case.name), 8)
        else
            M.add_xp(pay + math.floor(bonus * C.CASE_PARTIAL + 0.5), "dossier incomplet contre " .. case.name)
            hint("PARQUET", string.format("%s est poursuivi, mais des preuves manquent : demi-prime.", case.name), 8)
        end
    end
end
