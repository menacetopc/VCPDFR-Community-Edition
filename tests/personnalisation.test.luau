-- @sans-script-principal
-- Les reglages et modules du joueur (docs/CUSTOMIZE.md) : pris quand ils conviennent, sans jamais arreter le mod.
local T = require("vise_test")

-- `files` remplace le dossier vcpdfr_custom
local function world(files: any)
    local w: any = { logs = {}, C = {}, V = {} }
    local load = require("vcpdfr/technique/custom")
    load({ C = w.C, V = w.V, log = function(t) table.insert(w.logs, t) end, read = function(name)
        if files[name] == nil then return nil end
        return files[name]
    end })
    function w.logged(text) for _, l in w.logs do if string.find(l, text, 1, true) then return true end end return false end
    return w
end

T.test("reglages: une valeur du joueur prend la place, si elle convient", function()
    local w = world({ settings = { settings = { NEAR_M = 9, NAME = 5, REP = { good = 7, extra = 1, bad = "x" }, LIST = { 4 }, TWICE = 3, TYPO = 1 } } })
    local C = w.C
    C.NEAR_M, C.FAR_M = 2, 80
    C.NAME = "police"
    C.REP = { good = 1, bad = -1 }
    C.LIST = { 1, 2, 3 }
    C.TWICE = 1
    C.TWICE = 2 -- le meme nom, fixe deux fois par le mod
    T.equal({ C.NEAR_M, C.FAR_M, C.NAME, C.REP, C.LIST }, { 9, 80, "police", { good = 7, bad = -1, extra = 1 }, { 4 } })
    w.V.custom_ready({})
    T.equal({ C.TWICE, C.TYPO }, { 3 })
    T.truthy(w.logged("NAME must be a string") and w.logged("REP.bad must be a number") and w.logged("no setting 'TYPO'"))
    C.LATER = 1
    T.equal(C.LATER, 1)
end)

T.test("modules: accroches avant, apres, a la place ; une erreur ne coute que l'accroche", function()
    local seen = {}
    local w = world({ settings = { modules = { "mine", "broken", "absent", "../x" } }, broken = function() error("oups") end, mine = function(kit)
        kit.before("open", function(a) table.insert(seen, a); return a ~= "no" end)
        kit.after("open", function(r, a) return r .. "!" .. a end)
        kit.replace("count", function(old, n) if n == 13 then error("x") end return old(n) * 10 end)
        kit.after("frail", function() error("x") end)
        kit.after("nothing", function() end)
        kit.on_tick(function(me, dt) table.insert(seen, me .. dt) end)
        kit.on_tick(function() error("tick") end)
        kit.add_action({ title = "Cafe", action = function(me) return "ok " .. me end })
        kit.add_action({ title = "Hors service", on_duty = false, action = function() error("x") end })
        kit.add_action({ title = "sans action" })
    end })
    local V = w.V
    V.open = function(a) return "open " .. a end
    V.count = function(n) return n end
    V.frail = function() return 1, nil, 3 end
    V.custom_ready({ hint = true })
    T.equal({ V.open("x"), V.open("no") }, { "open x!x" })
    T.equal({ V.count(2), V.count(13), V.count(2) }, { 20, 13, 2 }, "l'ancienne fonction revient")
    T.equal({ V.frail() }, { 1, nil, 3 } :: any)
    T.equal({ V.frail() }, { 1, nil, 3 } :: any)
    V.custom_tick("me", 1)
    V.custom_tick("me", 1)
    T.equal(seen, { "x", "no", "me1", "me1" })
    local rows = V.custom_rows({ duty = false }, function(title, id, _, on, value) return { title, id, on, value } end)
    T.equal(rows, { { "Cafe", "custom", false, 1 }, { "Hors service", "custom", true, 2 } })
    T.equal({ V.custom_action(1, "me"), V.custom_action(2, "me"), V.custom_action(9, "me") }, { "ok me" })
    for _, text in { "module broken failed", "'absent' must return a function", "'../x' must return a function", "no function 'nothing'", "after frail failed", "tick of mine failed" } do
        T.truthy(w.logged(text), text)
    end
    T.equal(V.custom_summary, "0 settings, 1 modules")
end)

T.test("sans fichier du joueur, rien ne change", function()
    local w = world({})
    w.C.A = 1
    w.V.custom_ready({})
    w.V.custom_tick(nil, 1)
    T.equal({ w.C.A, #w.logs, #w.V.custom_rows({ duty = true }, function() end) }, { 1, 0, 0 })
end)
