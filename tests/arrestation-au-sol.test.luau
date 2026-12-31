-- @sans-script-principal
-- Apres le combat : Y fouille la personne au sol, Y encore la menotte. Morte ou assommee, elle reste au sol, mains dans le dos ;
-- seule une ambulance l'emmene.
local T = require("vise_test")

local PLAY = "TASK::PLAY_ENTITY_SCRIPTED_ANIM"

local function world()
    local w: any = { at = { me = { 0, 0, 1 }, ped = { 0, 1.5, 0.15 }, cop = { 0, 9, 1 } }, turn = { me = 0, ped = 0 }, state = { ped = "dead" }, calls = {},
        plays = {}, hints = {}, peds = { "ped" }, judged = {}, booked = {}, seed = 3, wakes = 1, fights = {}, cleared = {}, still = true, freed = {} }
    local C: any = { ANIMAL_MODELS = {}, ARREST_BLOCK = { 1, 2 }, UNARMED = 5 }
    local V: any = { nearby_peds = function() return table.clone(w.peds) end, result = function() end, keep_driver = function() end, cuff_props = {},
        clear_weapons = function(h) w.disarmed = h end, release_actor = function(h) w.released = h end,
        uncuff_ped = function(h) w.V.cuff_props[h] = nil end, change_rep = function(n) w.rep = n end }
    w.C, w.V = C, V
    V.ai = function(_, n, _, ped, p)
        table.insert(w.calls, n)
        if n == "PED::RESURRECT_PED" or n == "PED::_REMOVE_KNOCKED_OUT_STATE" then
            w.wakes -= 1
            if w.wakes <= 0 then w.state.ped = "clip" end
        elseif n == PLAY then
            table.insert(w.plays, { ped, buffer.readu32(p, 0x0C), buffer.readi32(p, 0x28), buffer.readf32(p, 0x10), buffer.readf32(p, 0x14) })
        end
        return true
    end
    V.record_for = function() return { name = "Ana Ray" } end
    local M: any = { C = C, V = V, log = function() end, hint = function(_, text) table.insert(w.hints, text) end,
        call = function(n, _, a, b, c, d)
            table.insert(w.calls, n)
            local st = w.state[a]
            if n == "PED::IS_PED_INCAPACITATED" then return true, st == "out" end
            if n == "PED::IS_PED_IN_COMBAT" then return true, w.fights[a] == true end
            if n == "STREAMING::HAS_ANIM_DICT_LOADED" then return true, w.no_clip ~= true end
            if n == "ENTITY::GET_ENTITY_MODEL" then return true, "0xCD" end
            if n == "ENTITY::GET_ENTITY_MAX_HEALTH" then return true, 200 end
            if n == "ENTITY::IS_ENTITY_PLAYING_ANIM" then return true, w.still end
            if n == "ENTITY::GET_ENTITY_HEADING" then return true, w.turn[a] end
            if n == "ENTITY::SET_ENTITY_HEADING" then if not (a == "me" and w.wall) then w.turn[a] = b end return true end
            if n == "ENTITY::SET_ENTITY_COORDS_NO_OFFSET" then if not (a == "me" and w.wall) then w.at[a] = { b, c, d } end return true end
            -- la tete vers l'est du bassin
            if n == "ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME" then return true, if b == C.BONE_HEAD then 2 else 1 end
            if n == "ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE" then return true, w.at.ped[1] + (if b == 2 then 0.7 else 0), w.at.ped[2], w.at.ped[3] end
            if n == "TASK::CLEAR_PED_TASKS" then table.insert(w.cleared, a) end
            if string.find(n, "::IS_PED_", 1, true) or n == "PED::WAS_PED_KNOCKED_OUT" then return true, false end
            return true
        end,
        valid = function(h) return w.at[h] ~= nil end, pos = function(h) local p = w.at[h]; return p[1], p[2], p[3] end,
        dist_between = function(a, b) local p, q = w.at[a], w.at[b]; return math.sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2) end,
        vehicle_of = function() return nil end, is_dead = function(h) return w.state[h] == "dead" end, is_cop_quiet = function(h) return h == "cop" end,
        player_ped = function() return "me" end, stop = function() return w.stop end, show_hud = function() return true end, taken = function() return false end,
        judge = function(s) table.insert(w.judged, s); return { name = s.record.name } end, mark = function() return 7 end, unmark = function(b) w.unmarked = b end,
        no_longer_needed = function(h) table.insert(w.freed, h) end, book = function(e) table.insert(w.booked, e) end,
        rand = function() w.seed = (w.seed * 16807) % 2147483647; return (w.seed - 1) / 2147483646 end }
    V.seize = function(list, r) w.bag = w.bag or {}; for _, e in list do table.insert(w.bag, e.id) end; r.evidence = 1 end
    V.choose_action = function() return if V.search_near ~= nil or V.arrest_near ~= nil then { what = "body" } else nil end
    V.update_crime_scene, V.update_evidence, V.leave_crime_scene, V.hide_evidence = function() end, function() end, function() end, function() end
    require("vcpdfr/controles/downed")(M)
    require("vcpdfr/controles/search")(M)
    function w.run(s) for _ = 1, math.ceil(s / 0.05 - 0.001) do V.update_search("me", 0.05) end end
    function w.count(n) local c = 0; for _, x in w.calls do if x == n then c += 1 end end; return c end
    function w.searched() w.run(0.3); T.truthy(V.body_button("me")); w.run(V.finds.work + 0.4) end
    function w.last(ped) for i = #w.plays, 1, -1 do if w.plays[i][1] == ped then return w.plays[i] end end return nil end
    return w, V, C
end

T.test("au sol: Y fouille, puis Y menotte ; morte ou assommee, la personne ne se releve pas", function()
    for _, how in { "dead", "out" } do
        local w, V, C = world()
        w.state.ped, w.fights.ped = "up", true
        w.run(0.3) -- le combat
        T.equal({ V.search_near, V.arrest_near }, {}, "debout")
        w.state.ped = how
        w.searched()
        T.equal({ V.search_near == nil, V.arrest_near }, { true, "ped" })
        T.truthy(V.body_button("me"))
        T.equal({ w.disarmed, w.released, V.finds == nil }, { "ped", "ped", true } :: any)
        w.run(0.1)
        -- des qu'elle n'est plus morte pour le jeu, dans le meme tick : la premiere pose, a plat, figee
        T.equal({ w.plays[1][1], w.plays[1][2], w.plays[1][4], w.plays[1][5] }, { "ped", C.PRONE_VIC, 0, 0 })
        T.equal(w.count("PED::RESURRECT_PED"), if how == "dead" then 1 else 0)
        w.run(0.2)
        T.equal({ w.last("ped")[5], w.last("me")[2] }, { 1, C.PRONE_ATT })
        T.near(w.at.ped[1], 0, 0.001); T.near(w.at.ped[2], 1.5, 0.001) -- le corps reste ou il est
        T.near(w.turn.ped, -math.pi / 2, 0.001) -- la tete reste a l'est
        T.equal(#w.cleared, 1, "seulement apres la fouille")
        w.run(C.PRONE_FREE_S)
        T.equal(#w.cleared, 2, "l'agent est libre avant la fin")
        T.equal(#V.secured, 0)
        w.run(C.PRONE_HOLD_S - C.PRONE_FREE_S + 0.1)
        T.equal({ #V.secured, V.securing == nil, w.last("ped")[3], w.last("ped")[5] }, { 1, true, -1, 0 }, "la pose est figee")
        T.near(w.last("ped")[4], 0.794, 0.001)
        T.equal(V.cuff_props.ped.lying, true)
        local s = w.judged[1]
        T.equal({ #w.judged, s.driver, s.record.attacked, s.record.frisked }, { 1, "ped", true, true })
        w.run(0.5)
        T.equal({ V.search_near, V.arrest_near }, {}, "Y n'a plus rien a faire")
    end
end)

T.test("au sol: l'agent se place a cote comme le veut l'animation", function()
    local w, V, C = world()
    w.searched()
    V.body_button("me")
    w.run(0.15)
    local h = w.turn.me
    local dx, dy = w.at.ped[1] - w.at.me[1], w.at.ped[2] - w.at.me[2]
    T.near(dx * math.cos(h) + dy * math.sin(h), C.PRONE_SIDE, 0.001)
    T.near(-dx * math.sin(h) + dy * math.cos(h), C.PRONE_AHEAD, 0.001)
    T.near((w.turn.ped - h - C.PRONE_TURN + math.pi) % (2 * math.pi) - math.pi, 0, 0.001)
    -- contre un mur : la personne est menottee quand meme, l'agent ne traverse rien
    w, V, C = world()
    w.wall = true
    w.searched()
    V.body_button("me")
    w.run(C.PRONE_HOLD_S + 1)
    T.equal({ #V.secured, w.last("me") }, { 1 })
end)

T.test("au sol: le jeu refuse l'animation ou laisse la personne morte : menottee quand meme, comme elle est tombee", function()
    for _, change in { function(w) w.no_clip = true end, function(w) w.wakes = 99 end } do
        local w, V, C = world()
        change(w)
        w.searched()
        V.body_button("me")
        w.run(4)
        T.equal({ #V.secured, V.secured[1].limp, #w.judged }, { 1, true, 1 } :: any)
        T.truthy(w.count("PED::RESURRECT_PED") <= C.WAKE_TRIES)
        w.run(3)
        T.equal(#V.secured, 1)
    end
end)

T.test("au sol: la pose tient, une seule ambulance vient, puis l'affaire est classee", function()
    local w, V, C = world()
    w.searched()
    V.body_button("me")
    w.run(C.PRONE_HOLD_S + 0.5)
    local n = #w.plays
    w.run(2)
    T.equal(#w.plays, n)
    w.still = false
    w.run(1.1)
    T.truthy(#w.plays > n, "bousculee : la pose revient")
    local e = V.next_patient("me")
    T.equal(e.ped, "ped")
    e.coming = true
    T.equal(V.next_patient("me"), nil)
    w.at.me = { 0, 400, 1 }
    w.run(1.1)
    T.equal(#V.secured, 1, "l'ambulance est en route")
    V.patient_taken(e)
    T.equal({ #V.secured, w.booked[1] == e, V.cuff_props.ped }, { 0, true })
end)

T.test("au sol: abandonnee loin sans ambulance, ou fin de service", function()
    local w, V, C = world()
    w.searched()
    V.body_button("me")
    w.run(C.PRONE_HOLD_S + 0.5)
    w.at.me = { 0, 400, 1 }
    w.run(1.1)
    T.equal({ #V.secured, w.rep, w.unmarked, w.freed[1] }, { 0, -6, 7, "ped" } :: any)
    w, V, C = world()
    w.searched()
    V.body_button("me")
    w.run(2)
    V.leave_search()
    T.equal({ V.securing == nil, w.freed[1], w.cleared[#w.cleared] }, { true, "ped", "me" } :: any)
end)

T.test("au sol: le collegue plus proche garde Y", function()
    local w, V = world()
    w.searched()
    V.talk_ready, V.cop_near = true, "cop"
    w.run(0.3)
    T.equal(V.arrest_near, "ped", "le corps est plus pres que le collegue")
    w.at.cop = { 0.5, 0, 1 }
    w.run(0.3)
    T.equal(V.arrest_near, nil, "Y parle au collegue")
end)
