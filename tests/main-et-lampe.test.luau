-- @sans-script-principal
-- La main sur l'etui, ce qu'en pensent les gens, et la lampe aux vitres d'une voiture arretee.
local T = require("vise_test")

local function world(rec: any?, s: any?)
    local w: any = { hints = {}, plays = 0, rolls = {}, at = 2, v = 0, hour = 23, weapon = 0, area = "driver", rep = 0, on = false, armed = false }
    local C: any = { NATIVE_WEAPONS = { flashlight = { key = 0xEBA4BBDE } }, SEARCH_ORDER = { "driver", "passenger", "rear", "trunk" }, SEARCH_AREAS = { driver = "Siege conducteur", passenger = "Siege passager" } }
    local V: any = { cuff_want = {}, shift = {}, play_arm = function() w.plays += 1; w.on = true end, native_has = function() return w.no_gun ~= true end, defies = function() return w.defies == true end,
        persona_of = function(r) return r.persona end, is_armed = function(r) return r.gun == true end, change_rep = function(n) w.rep += n end, search_area = function() return w.area, 0 end }
    w.C, w.V = C, V
    w.s = s or { driver = "drv", vehicle = "car", stage = "stopped" }
    w.s.record = rec or { name = "Bo", persona = "polite" }
    require("vcpdfr/controles/readiness")({ C = C, V = V, log = function(t) w.log = t end, hint = function(_, t) table.insert(w.hints, t) end, valid = function() return true end, is_dead = function() return false end,
        dist_between = function() return w.at end, vehicle_of = function() return w.car end, speed = function() return w.v end, rand = function() return table.remove(w.rolls, 1) or 0 end, pick = function(t) return t[1] end, stop = function() return w.s end,
        call = function(n, _, a, b)
            if n == "STREAMING::DOES_ANIM_DICT_EXIST" or n == "STREAMING::HAS_ANIM_DICT_LOADED" then return true, true end
            if n == "ENTITY::IS_ENTITY_PLAYING_ANIM" then return true, w.on end
            if n == "TASK::STOP_ANIM_TASK" then w.on = false end
            if n == "WEAPON::IS_PED_ARMED" then return true, w.armed end
            if n == "CLOCK::GET_CLOCK_HOURS" then return true, w.hour end
            if n == "WEAPON::GET_CURRENT_PED_WEAPON" then buffer.writeu32(b, 0, w.weapon) return true, true end
            return true, false
        end })
    function w.run(t) for n = 1, math.ceil(t / 0.05 - 0.001) do if n % 20 == 0 then T.wait(16) end V.update_readiness("me", 0.05) end end
    function w.press() V.want_holster = true; w.run(0.1) end
    return w, V, C
end

T.test("etui: une pression pose la main, une autre l'enleve, et ce qui l'enleve seul", function()
    local w, V = world()
    w.at = 50
    w.press()
    T.equal({ V.hand_ready(), w.plays, w.on }, { true, 1, true } :: any)
    w.press()
    T.equal({ V.hand_ready(), w.on }, { false, false })
    for _, change in { { "v", 5, 0 }, { "armed", true, false }, { "car", "patrol", nil } } do
        w.press()
        T.truthy(V.hand_ready())
        w[change[1]] = change[2]
        w.run(0.1)
        T.equal({ V.hand_ready(), w.on }, { false, false }, change[1])
        w[change[1]] = change[3]
    end
    w.no_gun = true
    w.press()
    T.equal({ V.hand_ready(), w.hints[#w.hints] }, { false, "Vous ne portez pas d'arme de poing." } :: any)
end)

T.test("etui: les gens se calment, une fois par controle, et trop souvent sans raison se plaint", function()
    local w, V = world()
    w.press()
    w.run(1.5)
    T.equal({ w.s.compliant, w.hints[1], w.rep }, { true, "(garde les mains bien visibles)", 0 } :: any)
    w.run(5)
    T.equal(#w.hints, 1)
    for _ = 1, 2 do
        w.s = { driver = "drv", vehicle = "car", stage = "stopped", record = { name = "Al", persona = "chatty" } }
        w.run(1.5)
    end
    T.equal(w.rep, -1, "la troisieme personne sans reproche")
    w.s = { driver = "drv", vehicle = "car", stage = "stopped", record = { name = "Al", persona = "chatty", warrant = true } }
    w.run(1.5)
    T.equal(w.rep, -1, "recherche : une bonne raison")
end)

T.test("etui: une personne armee se rend ou sort son arme", function()
    local w = world({ name = "Bo", persona = "cocky", gun = true })
    w.rolls = { 0.1 }
    w.press(); w.run(1.5)
    T.equal({ w.s.compliant, w.s.armed_done, w.s.armed }, { true, true, nil } :: any)
    w = world({ name = "Bo", persona = "cocky", gun = true })
    w.rolls = { 0.9 }
    w.press(); w.run(1.5)
    T.equal({ w.s.compliant, w.s.armed.fight, w.s.armed_done }, { nil, true, false } :: any, "au volant")
    w = world({ name = "Bo", persona = "cocky", gun = true }, { driver = "drv", foot = true, stage = "stopped" })
    w.rolls = { 0.9 }
    w.press(); w.run(1.5)
    T.equal(w.s.surprise.what, "gun")
    w = world({ name = "Bo", persona = "panicked", warrant = true }, { driver = "drv", foot = true, stage = "stopped" })
    w.rolls = { 0.9 }
    w.press(); w.run(1.5)
    T.equal(w.s.surprise.what, "run")
    w = world()
    w.defies = true
    w.press(); w.run(1.5)
    T.equal({ w.s.compliant, #w.hints }, { nil, 0 } :: any, "trop tard")
end)

T.test("lampe: la nuit, a la bonne vitre, ce qui est visible se voit", function()
    local item = { text = "un sachet", arrest = true }
    local function car() return { name = "Bo", persona = "polite", contraband = item, spot = "passenger" } end
    local w = world(car())
    w.weapon = 0xEBA4BBDE
    w.run(2)
    T.equal(w.hints[1], "Siege conducteur : rien de visible.")
    w.run(4)
    T.equal(#w.hints, 1, "une fois par vitre")
    w.area = "passenger"
    w.run(2)
    T.equal({ w.hints[2], w.s.record.seen_area }, { "Siege passager : vous voyez un sachet. Vous avez une raison de fouiller.", "passenger" })
    for _, change in { { "hour", 12 }, { "weapon", 0 }, { "at", 9 }, { "car", "patrol" } } do
        w = world(car())
        w.weapon, w.area = 0xEBA4BBDE, "passenger"
        w[change[1]] = change[2]
        w.run(3)
        T.equal(#w.hints, 0, change[1])
    end
    w = world(car())
    w.weapon, w.area, w.rolls = 0xEBA4BBDE, "passenger", { 0.9 }
    w.run(2)
    T.equal(w.hints[1], "Siege passager : rien de visible.", "cache")
end)
