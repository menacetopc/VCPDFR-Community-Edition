-- Changement de tenue et armes : la demande part au plugin, sa reponse suffit, sinon une seconde demande, puis rien.
local T = require("vise_test")

local FINISHED = "vcpdfr.gear.uniform.done"
local asked: { any } = {}
vise.events.on("vcpdfr.gear.uniform", function(p) table.insert(asked, p) end)

local function fixture(call: any?): any
    local V: any, C: any = {}, {}
    table.clear(asked)
    require("vcpdfr/technique/native")({ C = C, V = V, log = vise.log, hint = function() end, is_dead = function() return false end,
        call = call or function() return false end, valid = function(h) return h ~= nil end, pos = function() return 0, 0, 0 end,
        dist_between = function() return 0 end, is_cop_quiet = function() return false end,
        hex = function(h: string): string return h end, on_duty = function() return true end })
    return V, C
end

T.test("tenue: la reponse du plugin libere l'habillage aussitot", function()
    local V = fixture()
    T.truthy(V.uniform_ready(0.1), "rien en attente")
    V.native_uniform(11, 12, 13, "14:9925C067")
    local q = asked[1]
    T.equal({ q.seq, q.own, q.dst, q.src, q.pieces }, { V.native_seq, 11, 12, 13, "14:9925C067" })
    T.equal(V.uniform_ready(0.1), false)
    vise.events.emit(FINISHED, { seq = q.seq - 1, ok = true })
    T.equal(V.uniform_ready(0.1), false, "reponse d'une ancienne demande")
    vise.events.emit(FINISHED, { seq = q.seq, ok = true })
    T.truthy(V.uniform_ready(0.1) and V.uniform_sure)
end)

T.test("tenue: sans reponse ou apres un refus, une seconde demande, puis l'attente s'arrete", function()
    for _, refuse in { false, true } do
        local V, C = fixture()
        V.native_uniform(21, 22, 23)
        if refuse then vise.events.emit(FINISHED, { seq = V.native_seq, ok = false }) end
        T.equal(V.uniform_ready(if refuse then 0.05 else C.UNIFORM_ANSWER_S), false)
        T.equal({ #asked, asked[2].own, asked[2].seq }, { 2, 21, asked[1].seq + 1 })
        T.equal(V.uniform_ready(C.UNIFORM_ANSWER_S / 2), false)
        T.truthy(V.uniform_ready(C.UNIFORM_ANSWER_S))
        T.equal({ #asked, V.uniform_sure }, { 2, false })
    end
end)

T.test("armes: VISE donne l'arme, et la demande est repetee tant qu'il refuse", function()
    local tries, given, has, taken = 0, nil, false, 0
    local V, C = fixture(function(name, _, ...)
        if name == "VISE::_GIVE_ITEM_TO_PED" then
            tries += 1
            given = { ... }
            return true, taken
        end
        if name == "WEAPON::HAS_PED_GOT_WEAPON" then return true, has end
        return true, false
    end)
    local got
    T.truthy(V.native_give("ped", "pistol", { on_done = function(ok) got = ok end }))
    T.equal(given, { "ped", C.NATIVE_WEAPONS.pistol.key, 1, 2 })
    V.update_native("me", 0.1)
    T.equal({ tries, #V.give_queue }, { 2, 1 })
    taken = 1
    V.update_native("me", 0.1)
    T.equal({ tries, #V.give_queue }, { 3, 0 })
    has = true
    V.update_native("me", 0.1)
    T.equal({ got, #V.native_jobs, tries }, { true, 0, 3 })
    V.native_item("ped", 77)
    T.equal(given, { "ped", 77, 1, 0 }, "un objet ne prend qu'une place libre")
end)

T.test("armes: le Taser passe par l'inventaire, puis par le don normal si le plugin refuse ou se tait", function()
    for _, refuse in { true, false } do
        local gives, seq = 0, nil
        local V, C = fixture(function(name)
            if name == "VISE::_GIVE_ITEM_TO_PED" then gives += 1; return true, 1 end
            return true, false
        end)
        vise.events.on("vcpdfr.gear.acquire", function(p) seq = p.seq end)
        V.native_give("me", "taser", { fit = "keep" })
        T.equal({ gives, seq }, { 0, V.native_seq })
        if refuse then
            vise.events.emit("vcpdfr.gear.acquire.done", { seq = seq, ok = false })
            V.update_native("me", 0.01)
        else
            V.update_native("me", 0.5)
            T.equal(gives, 0)
            V.update_native("me", C.ACQUIRE_WAIT_S)
        end
        T.equal(gives, 1)
        V.update_native("me", 0.1)
        T.equal(gives, 1, "une seule fois")
        V.story_ped = "officer"
        V.native_give("me", "taser")
        T.equal(gives, 2, "le corps d'un policier prend le don normal")
    end
end)

T.test("tenue: Lucia ne recoit pas la copie de Jason, et chacun retrouve ses vetements", function()
    local V: any, C: any, duty, on = { nearby_peds = function() return {} end }, {}, true, {}
    require("vcpdfr/carriere/uniform")({ C = C, V = V, log = function() end, hint = function() end,
        vehicle_of = function() end, is_dead = function() return false end, valid = function() return true end,
        call = function() return false end, on_duty = function() return duty end })
    V.outfit_put_on = function(coll) table.insert(on, coll); return true end
    V.outfit_release = function() end
    V.outfit_copy = function(ped) return if ped == "lucia" then 21 else 11 end
    V.uniform_owner("jason", nil) -- le jeu n'a pas encore repondu
    V.uniform_owner("jason", "jason")
    V.own_coll, V.cop_coll, V.uniform_worn = 11, 12, true
    V.uniform_owner("lucia", "lucia")
    T.equal({ V.own_coll == nil, V.cop_coll == nil, V.uniform_worn, V.uniform_retry }, { true, true, false, 1 })
    V.wear_uniform("lucia")
    T.equal({ #on, V.own_coll }, { 0, 21 }, "sa propre copie, rien de Jason")
    V.cop_coll = 22
    duty = false -- fin de service, puis retour a Jason encore en uniforme
    V.uniform_owner("jason", "jason")
    T.equal({ on[1], V.cop_coll }, { 11, 12 })
    V.uniform_owner("lucia", "lucia")
    T.equal(V.cop_coll, 22)
end)

T.test("tenue: le gilet refait l'uniforme depuis un policier, jamais depuis une copie du joueur", function()
    local C: any, V: any = {}, { nearby_peds = function() return { "cop" } end }
    local copied, on, filled = {}, {}, 0
    require("vcpdfr/carriere/uniform")({ C = C, V = V, log = function() end, hint = function() end,
        vehicle_of = function() end, is_dead = function() return false end, valid = function() return true end,
        call = function(name)
            if name == "ENTITY::GET_ENTITY_MODEL" then return true, C.UNIFORMS[V.uniform_pick].m end
            return false
        end, on_duty = function() return true end })
    V.outfit_copy = function(ped) table.insert(copied, ped); return 30 + #copied end
    V.outfit_put_on = function(coll) table.insert(on, coll); return true end
    V.outfit_release = function() end
    V.give_armour = function() filled += 1 end
    V.own_coll, V.cop_coll, V.uniform_worn, V.vest_item, V.vest_want = 11, 12, true, 0x63EEBFA8, true
    V.update_uniform("me", 0.1)
    T.equal({ V.vest_want, #copied, #on }, { false, 0, 0 }, "la tenue portee n'est pas recopiee")
    T.equal(V.fetch.ped, "cop", "le policier modele est repris")

    -- ses propres vetements : la copie du joueur suffit, et un second gilet ne lui met pas l'uniforme
    V.fetch, V.uniform_worn, V.cop_coll, V.vest_want = nil, false, nil, true
    V.update_uniform("me", 0.1)
    T.equal({ copied[1], #on, V.fetch == nil }, { "me", 1, true })
    V.uniform_worn, V.vest_want = true, true
    V.update_uniform("me", 0.1)
    T.equal({ #on, V.fetch == nil }, { 1, true })

    -- uniforme pas confirme par un plugin : la copie du joueur n'est pas remise, il garde ce qu'il porte
    V.uniform_ready = function() return true end
    for _, sure in { false, true } do
        table.clear(on)
        V.dress, V.fetch, V.cop_coll, V.vest_fill, V.uniform_sure, V.head_job = nil, nil, 40, true, sure, { t = 0 }
        V.update_uniform("me", 0.1)
        T.equal(on, if sure then { 40 } else {})
    end
end)

T.test("tenue: seule la reponse positive du plugin confirme l'uniforme", function()
    local V = fixture()
    for _, ok in { false, true } do
        V.native_uniform(11, 12, 13)
        vise.events.emit(FINISHED, { seq = V.native_seq, ok = ok })
        T.equal(V.uniform_sure, ok)
    end
end)
