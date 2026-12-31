-- VCPDFR: what Functions, World, Game, Ped, Vehicle and Blip of the plugin SDK do. Only functions of the game that the mod
-- itself uses and has checked are behind them. Headings are degrees here, as in LSPDFR; the game counts in radians.
-- The shapes are in sdk.luau, fibers and callouts in plugins.luau. Described in docs/PLUGIN-SDK.md.
-- Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.
local SDK = require("vcpdfr/sdk")

return function(M: any)
    local C: any, V: any = M.C, M.V
    local call, log, hint, valid, pos, is_dead, vehicle_of, driver_of = M.call, M.log, M.hint, M.valid, M.pos, M.is_dead, M.vehicle_of, M.driver_of
    local F, World, Game = SDK.Functions, SDK.World, SDK.Game

    C.PLUGIN_MADE = 24 -- people and cars of one plugin callout at the same time

    -- ---------------------------------------------------------------------
    -- Blips
    -- ---------------------------------------------------------------------
    local COLORS = { Yellow = "BLIP_YELLOW", Red = "COLOR_RED", Blue = "COLOR_BLUE" }
    local Blip: any = {}
    Blip.__index = Blip
    local function blip(id: number?, at: any): any
        local b = setmetatable({ id = id, at = at }, Blip)
        local c = if V.callout ~= nil then V.callout.obj else nil
        if c ~= nil and id ~= nil then table.insert(c.Blips, id) end -- gone with the callout at the latest
        return b
    end
    function Blip:Exists(): boolean return self.id ~= nil end
    function Blip:Delete()
        if self.id ~= nil then M.remove_blip(self.id) end
        self.id = nil
        if self.route then V.clear_route() end
    end
    -- the route of the GPS to this place
    function Blip:EnableRoute()
        local at = if self.of ~= nil then self.of.Position else self.at
        if at ~= nil then
            self.route = true
            V.set_route(at.X, at.Y, at.Z)
        end
    end
    function SDK.Blip(position: any, color: string?): any
        return blip(M.point_blip({ x = position.X, y = position.Y, z = position.Z }, C[COLORS[color or "Yellow"] or "BLIP_YELLOW"]), position)
    end

    -- ---------------------------------------------------------------------
    -- Ped and Vehicle: the same handle is always the same object
    -- ---------------------------------------------------------------------
    local Ped, Vehicle, Tasks = {} :: any, {} :: any, {} :: any
    local objects: any = setmetatable({}, { __mode = "v" })

    local Entity: any = {}
    function Entity:Exists(): boolean return valid(self.Handle) end
    function Entity:Delete() V.delete_entity(self.Handle) end
    -- back to the game: walks or drives off, and disappears when nobody looks
    function Entity:Dismiss() V.plugin_release(self.Handle) end
    function Entity:DistanceTo(other: any): number
        local at = self.Position
        return if at ~= nil then at:DistanceTo(other) else math.huge
    end
    function Entity:AttachBlip(color: string?): any
        local b = blip(M.follow_blip(self.Handle, C[COLORS[color or "Red"] or "COLOR_RED"], if color == nil or color == "Red" then "suspect" else nil), nil)
        b.of = self
        return b
    end
    local read: { [string]: (string) -> any } = {
        Position = function(h) local x, y, z = pos(h); return if x ~= nil then SDK.Vector3(x, y, z) else nil end,
        Heading = function(h) local ok, r = call("ENTITY::GET_ENTITY_HEADING", "h->f32", h); return if ok then math.deg(r) % 360 else 0 end,
        Speed = function(h) return M.speed(h) end, -- metres a second
        Health = function(h) local ok, n = call("ENTITY::GET_ENTITY_HEALTH", "h->i32", h); return if ok then n else 0 end,
        Model = function(h) local ok, m = call("ENTITY::GET_ENTITY_MODEL", "h->u64", h); return if ok then m else nil end,
        IsDead = function(h) return not valid(h) or is_dead(h) end,
        IsAlive = function(h) return valid(h) and not is_dead(h) end,
        ForwardVector = function(h) local ok, x, y, z = call("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", h); return if ok then SDK.Vector3(x, y, z) else nil end,
    }
    local write: { [string]: (string, any) -> () } = {
        Position = function(h, v) call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, v.X, v.Y, v.Z, false, false, false, 0.0) end,
        Heading = function(h, v) call("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, math.rad(tonumber(v) or 0)) end,
        IsInvincible = function(h, v) call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", h, v == true) end,
        IsPositionFrozen = function(h, v) call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, v == true) end,
    }
    local ped_read: { [string]: (string, any) -> any } = {
        IsInAnyVehicle = function(h) return vehicle_of(h) ~= nil end,
        IsOnFoot = function(h) return valid(h) and vehicle_of(h) == nil end,
        CurrentVehicle = function(h) local v = vehicle_of(h); return if v ~= nil then SDK.Vehicle(v) else nil end,
        IsPlayer = function(h) return h == V.tick_me end,
        Tasks = function(_, self) return setmetatable({ of = self }, { __index = Tasks }) end,
    }
    local ped_write: { [string]: (string, any) -> () } = {
        -- does what it was told and nothing else
        BlockPermanentEvents = function(h, v) V.ai("keep", "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, v == true) end,
        KeepTasks = function(h, v) V.ai("keep", "PED::SET_PED_KEEP_TASK", "h,b->", h, v == true) end,
    }
    local car_read: { [string]: (string, any) -> any } = {
        Driver = function(h) local d = driver_of(h); return if d ~= nil then SDK.Ped(d) else nil end,
        LicensePlate = function(h) return V.plate_of(h) end,
        IsSirenOn = function(h) local ok, on = call("VEHICLE::IS_VEHICLE_SIREN_ON", "h->b", h); return ok and on == true end,
        IsDriveable = function(h) local ok, yes = call("VEHICLE::IS_VEHICLE_DRIVEABLE", "h,b,b->b", h, false, false); return ok and yes == true end,
        IsPoliceVehicle = function(h) return V.is_police_car(h) end,
    }
    local car_write: { [string]: (string, any) -> () } = {
        IsEngineOn = function(h, v) call("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", h, v == true, true, false) end,
        IsLocked = function(h, v) call("VEHICLE::SET_VEHICLE_DOORS_LOCKED", "h,i32->", h, if v == true then 2 else 1) end,
    }

    local function class(methods: any, more_read: any, more_write: any): any
        for name, fn in Entity do methods[name] = methods[name] or fn end
        return {
            __index = function(self: any, key: string): any
                if methods[key] ~= nil then return methods[key] end
                local r = more_read[key] or read[key]
                return if r ~= nil then r(rawget(self, "Handle"), self) else nil
            end,
            __newindex = function(self: any, key: string, value: any)
                local w = more_write[key] or write[key]
                if w ~= nil then
                    if valid(self.Handle) then w(self.Handle, value) end
                elseif more_read[key] ~= nil or read[key] ~= nil then
                    error(key .. " can only be read", 2)
                else
                    rawset(self, key, value) -- the plugin's own note on it
                end
            end,
        }
    end
    local function wrapper(methods: any, more_read: any, more_write: any, kind: string): (any) -> any
        local meta = class(methods, more_read, more_write)
        return function(handle: any): any
            if type(handle) == "table" then return handle end
            if handle == nil then return nil end
            local known = objects[handle]
            if known ~= nil and known.Kind == kind then return known end
            local made = setmetatable({ Handle = handle, Kind = kind }, meta)
            objects[handle] = made
            return made
        end
    end
    SDK.Ped = wrapper(Ped, ped_read, ped_write, "Ped")
    SDK.Vehicle = wrapper(Vehicle, car_read, car_write, "Vehicle")

    function Ped:WarpIntoVehicle(vehicle: any, seat: number?) call("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", self.Handle, vehicle.Handle, seat or -1) end
    -- pistol, smg, shotgun, rifle, knife, baton, taser
    function Ped:GiveWeapon(name: string): boolean return V.native_give(self.Handle, name, {}) == true end
    -- what a search of this person finds, `illegal` is a reason for an arrest
    function Ped:SetCarriedItem(text: string, illegal: boolean?)
        local r = V.plugin_record(self)
        if r ~= nil then r.carry = { text = tostring(text), arrest = illegal == true } end
    end
    function Vehicle:SetContraband(text: string, illegal: boolean?)
        local r = V.plugin_record(self)
        if r ~= nil then r.contraband = { text = tostring(text), arrest = illegal == true } end
    end

    local function task(group: string, name: string, sig: string): (any, ...any) -> boolean
        return function(self: any, ...: any): boolean
            local h = self.of.Handle
            return valid(h) and V.ai(group, name, sig, h, ...) == true
        end
    end
    local flee, fight, go_to = task("footflee", "TASK::TASK_FLEE_PED", "h,h,i32,u64->"), task("combat", "TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->"), task("event", "TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->")
    local wander, enter, leave = task("event", "TASK::TASK_VEHICLE_DRIVE_WANDER", "h,h,f32,u32,b->"), task("event", "TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->"), task("leave", "TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->")
    local stand, hands = task("event", "TASK::TASK_STAND_STILL", "h,i32->"), task("event", "TASK::TASK_HANDS_UP", "h,i32,h,i32,i32->")
    function Tasks:Clear() call("TASK::CLEAR_PED_TASKS", "h,b->", self.of.Handle, true) end
    function Tasks:ReactAndFlee(from: any) return flee(self, from.Handle, C.FOOT_FLEE_STYLE or 18, 0) end
    function Tasks:FightAgainst(target: any) return fight(self, target.Handle, 0, 16, 6000, 0) end
    function Tasks:FollowEntity(target: any, distance: number?) return go_to(self, target.Handle, -1, distance or 2.0, 2.0) end
    function Tasks:StandStill(ms: number) return stand(self, math.floor(ms)) end
    function Tasks:PutHandsUp(ms: number, facing: any?) return hands(self, math.floor(ms), if facing ~= nil then facing.Handle else V.tick_me, -1, 0) end
    function Tasks:EnterVehicle(vehicle: any, seat: number?) return enter(self, vehicle.Handle, -1, seat or -1, 1.0, 1) end
    function Tasks:LeaveVehicle() return leave(self, 0, 0) end
    -- speed in metres a second
    function Tasks:CruiseWithVehicle(vehicle: any, speed: number?) return wander(self, vehicle.Handle, (speed or 14) + 0.0, C.STYLE_NORMAL, false) end

    function V.plugin_release(h: string)
        if not valid(h) then return end
        V.keep_driver(h, false)
        M.no_longer_needed(h)
    end

    -- ---------------------------------------------------------------------
    -- World
    -- ---------------------------------------------------------------------
    local sleep = V.plugin_sleep
    local function model_key(model: any): string?
        if type(model) ~= "string" then return nil end
        if string.match(model, "^0?[xX]?%x+$") ~= nil and #model >= 16 then return "0x" .. string.upper(string.sub(model, -16)) end
        return vise.mm3_64(string.lower(model))
    end
    local function load_model(key: string): boolean
        call("STREAMING::REQUEST_MODEL", "u64->", key)
        for _ = 1, 200 do
            local ok, there = call("STREAMING::HAS_MODEL_LOADED", "u64->b", key)
            if ok and there == true then return true end
            sleep(25)
        end
        return false
    end
    local function keep(e: any): any
        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", e.Handle, true, true)
        local job = V.plugin_job()
        if job ~= nil and job.callout ~= nil then table.insert(job.callout.Made, e) end
        return e
    end
    local function room()
        local job = V.plugin_job()
        if job ~= nil and job.callout ~= nil and #job.callout.Made >= C.PLUGIN_MADE then error("this callout has made too many people and cars", 3) end
    end
    local pool: any = nil
    local function any_model(kind: string): string?
        if pool == nil then
            local ok, p = pcall(require, "vcpdfr/suspects/pool")
            pool = if ok and type(p) == "table" then p else {}
        end
        local list = if kind == "car" then (if pool.cars ~= nil then pool.cars.sedan else nil) elseif M.rand() < 0.5 then pool.peds_f else pool.peds_m
        return if list ~= nil and #list > 0 then list[math.floor(M.rand() * #list) + 1] else nil
    end
    -- asks again while the game is busy; true once it has taken the order
    local function asked(ask: () -> any): boolean
        for _ = 1, 60 do
            local taken = ask()
            if taken == 1 then return true end
            if taken ~= 0 then return false end
            sleep(50)
        end
        return false
    end

    -- model: a name of the game, a hash of 16 digits, or nil for anybody. nil when the game does not make it. Waits.
    function World.CreatePed(model: any, position: any, heading: number?): any
        room()
        sleep(0) -- also tells a caller that may not wait
        local key, me = model_key(model or any_model("ped")), V.tick_me
        if key == nil or me == nil or not load_model(key) then return nil end
        local before: { [string]: boolean } = {}
        for _, p in V.nearby_peds(me) do before[p] = true end
        local request: number? = nil
        local ok = asked(function()
            local fine, taken, req = pcall(V.create_ped, key, position.X, position.Y, position.Z, math.rad(heading or 0), true)
            request = req
            return if fine then taken else nil
        end)
        local h: string? = nil
        for _ = 1, if ok then 120 else 0 do
            local awake, why = pcall(sleep, 25)
            if not awake then
                if request ~= nil then V.created_ped(request, true) end -- the callout is over: give the order back
                error(why, 0)
            end
            if request ~= nil then
                local ped, over = V.created_ped(request)
                h = ped
                if over then break end
            else
                h = V.find_near(V.nearby_peds(me), key, position.X, position.Y, 12, false, before)
                if h ~= nil then break end
            end
        end
        call("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", key)
        if h == nil then
            log("plugin: no ped of model " .. tostring(model))
            return nil
        end
        V.show_spawned_ped(h)
        return keep(SDK.Ped(h))
    end
    function World.CreateVehicle(model: any, position: any, heading: number?): any
        room()
        sleep(0)
        local key, me = model_key(model or any_model("car")), V.tick_me
        if key == nil or me == nil or not load_model(key) then return nil end
        local before: { [string]: boolean } = {}
        for _, v in M.nearby_vehicles(me) do before[v] = true end
        local ok = asked(function()
            local fine, taken = call("VISE::_CREATE_VEHICLE", "u64,v3,f32->i32", key, position.X, position.Y, position.Z, math.rad(heading or 0))
            return if fine then taken else nil
        end)
        local h: string? = nil
        for _ = 1, if ok then 120 else 0 do
            sleep(25)
            h = V.find_near(M.nearby_vehicles(me), key, position.X, position.Y, C.SPAWN_FIND_R_M or 15, true, before)
            if h ~= nil then break end
        end
        call("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", key)
        if h == nil then
            log("plugin: no vehicle of model " .. tostring(model))
            return nil
        end
        return keep(SDK.Vehicle(h))
    end

    local node, facing = buffer.create(16), buffer.create(16)
    -- the nearest road: position and heading of the lane, or nil
    function World.GetNextPositionOnStreet(position: any): (any, number?)
        buffer.fill(node, 0, 0)
        buffer.fill(facing, 0, 0)
        local ok, found = call("PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING", "v3,buf,buf,i32->b", position.X, position.Y, position.Z, node, facing, 1)
        if not ok or found ~= true then return nil, nil end
        return SDK.Vector3(buffer.readf32(node, 0), buffer.readf32(node, 4), buffer.readf32(node, 8)), math.deg(buffer.readf32(facing, 0)) % 360
    end
    -- a shop, bank ... in reach, as dispatch picks them: position and name, or nil
    function World.GetRandomPlace(...: string): (any, string?)
        local kinds = { ... }
        local place = V.pick_call_place(V.tick_me, if #kinds > 0 then kinds else nil, true)
        if place == nil then return nil, nil end
        return SDK.Vector3(place.x, place.y, place.z), place.name
    end
    function World.GetNearbyPeds(): { any }
        local list = {}
        for _, h in if V.tick_me ~= nil then V.nearby_peds(V.tick_me) else {} do table.insert(list, SDK.Ped(h)) end
        return list
    end
    function World.GetNearbyVehicles(): { any }
        local list = {}
        for _, h in if V.tick_me ~= nil then M.nearby_vehicles(V.tick_me) else {} do table.insert(list, SDK.Vehicle(h)) end
        return list
    end
    function World.GetHour(): number
        local ok, h = call("CLOCK::GET_CLOCK_HOURS", "->i32")
        return if ok and type(h) == "number" then h else 12
    end

    -- ---------------------------------------------------------------------
    -- Game
    -- ---------------------------------------------------------------------
    Game.LocalPlayer = setmetatable({}, { __index = function(_, key: string): any
        if key == "Character" then return if V.tick_me ~= nil then SDK.Ped(V.tick_me) else nil end
        return nil
    end })
    function Game.DisplayNotification(text: string, title: string?, seconds: number?)
        hint(string.sub(string.upper(tostring(title or "Dispatch")), 1, 40), string.sub(tostring(text), 1, 240), math.clamp(seconds or 6, 2, 15))
    end
    function Game.DisplaySubtitle(text: string, ms: number?) Game.DisplayNotification(text, if V.callout ~= nil then V.callout.title else nil, (ms or 5000) / 1000) end
    function Game.LogTrivial(text: any) log(string.format("[%s] %s", if SDK.Owner ~= nil then SDK.Owner.name else "plugin", tostring(text))) end
    function Game.IsKeyDown(key: string): boolean return vise.input.just_pressed(key) == true end
    function Game.IsKeyDownRightNow(key: string): boolean return vise.input.is_down(key) == true end
    function Game.IsControllerButtonDown(button: string): boolean return vise.input.pad_just_pressed(button) == true end
    Game.Random = function(low: number, high: number): number return M.rand_int(low, high) end

    -- any function of the game by name and signature: true and the results, or false
    SDK.Natives.Call = call

    -- values that are saved, each plugin has its own
    SDK.Storage = {}
    local function slot(key: any): string
        if SDK.Owner == nil then error("Storage only works inside a plugin", 3) end
        return "plugin_" .. SDK.Owner.name .. "_" .. tostring(key)
    end
    function SDK.Storage.Get(key: string, default: any): any
        local value = V.store.get(slot(key))
        return if value == nil then default else value
    end
    function SDK.Storage.Set(key: string, value: any)
        if type(value) == "table" or type(value) == "function" or (type(value) == "string" and #value > 500) then error("Storage takes numbers, yes/no and short texts", 2) end
        V.store.set(slot(key), value)
    end

    -- ---------------------------------------------------------------------
    -- Functions: duty, scanner, backup
    -- ---------------------------------------------------------------------
    function F.IsPlayerOnDuty(): boolean return M.on_duty() end
    function F.GetVersion(): string return tostring(C.MOD_VERSION) end
    function F.IsVersionAtLeast(version: string): boolean return not V.version_below(tostring(C.MOD_VERSION), version) end
    function F.GetPlayerName(): string return if V.officer ~= nil then V.officer.name else "Officer" end
    -- id, name, badge, callsign, rank, xp, figures
    function F.GetCurrentOfficer(): any return if V.officer_card ~= nil then V.officer_card() else nil end
    function F.GetPlayerRank(): string return M.rank() end
    function F.GetPlayerExperience(): number return M.xp() end
    -- at most 500 at a time; the pay follows as for every call
    function F.AddExperience(points: number, reason: string?) M.add_xp(math.clamp(math.floor(tonumber(points) or 0), -500, 500), string.sub(tostring(reason or "plugin"), 1, 80)) end
    -- words of the radio voice, see scripts/vcpdfr/voice: "j_enroute copy"
    function F.PlayScannerAudio(clips: string)
        local ids = {}
        for id in string.gmatch(tostring(clips), "%S+") do
            if #ids < 12 then table.insert(ids, id) end
        end
        V.say(ids)
    end
    function F.PlayScannerAudioUsingPosition(clips: string, position: any) F.PlayScannerAudio(clips .. " place_" .. V.voice_place(position.X, position.Y)) end
    local UNITS = { LocalUnit = "assist", SwatTeam = "swat", Pursuit = "chase" }
    local SERVICES = { Ambulance = "ems", TowTruck = "tow" }
    -- the unit comes to the player, as when asked for over the radio
    function F.RequestBackup(_position: any, response: string?, unit: string?): boolean
        if not M.on_duty() or V.tick_me == nil then return false end
        unit = unit or "LocalUnit"
        if unit == "PrisonerTransport" or response == "SuspectTransporter" then
            M.transport()
        elseif unit == "AirUnit" then
            V.air_support_wait, V.air_support_want = 0, true
        elseif SERVICES[unit] ~= nil then
            V.want_service = SERVICES[unit]
        else
            V.request_backup(V.tick_me, if response == "Pursuit" then UNITS.Pursuit else UNITS[unit] or "assist")
        end
        return true
    end

    -- ---------------------------------------------------------------------
    -- Functions: who somebody is
    -- ---------------------------------------------------------------------
    -- the record behind a person or a car: the one of the stop, else the one the mod keeps for it
    function V.plugin_record(e: any): any
        local h = e.Handle
        local s = M.stop()
        if s ~= nil and (s.driver == h or s.vehicle == h) then return s.record end
        if e.Kind == "Vehicle" then return V.record_for(h, { id = "plugin" }, true) end
        local car = vehicle_of(h)
        return if car ~= nil and driver_of(car) == h then V.record_for(car, { id = "plugin" }, true) else V.record_for(h, { id = "plugin" }, false)
    end
    local function persona(r: any): any
        return { FullName = r.name, Age = r.age, Address = r.address, Wanted = r.warrant == true, WantedInformation = r.warrant_for, LicenseState = r.license, Citations = #r.priors,
            VehicleStolen = r.stolen == true, BloodAlcohol = r.bac }
    end
    function F.GetPersonaForPed(ped: any): any return persona(V.plugin_record(ped)) end
    -- only the fields you give change
    function F.SetPersonaForPed(ped: any, p: any)
        local r = V.plugin_record(ped)
        if type(p.FullName) == "string" and #p.FullName >= 3 then
            if r.owner == r.name then r.owner = string.sub(p.FullName, 1, 40) end
            r.name = string.sub(p.FullName, 1, 40)
        end
        if type(p.Age) == "number" then r.age = math.clamp(math.floor(p.Age), 16, 99) end
        if type(p.Address) == "string" then r.address = string.sub(p.Address, 1, 80) end
        if p.Wanted ~= nil then r.warrant, r.warrant_for = p.Wanted == true, if p.Wanted then tostring(p.WantedInformation or "Theft") else nil end
        if SDK.ELicenseState[p.LicenseState] ~= nil or p.LicenseState == "None" then r.license = p.LicenseState end
        if type(p.BloodAlcohol) == "number" then r.bac, r.dui = p.BloodAlcohol, p.BloodAlcohol >= C.LEGAL_BAC end
    end
    function F.GetVehicleOwnerName(vehicle: any): string return V.plugin_record(vehicle).owner end
    function F.SetVehicleOwnerName(vehicle: any, name: string) V.plugin_record(vehicle).owner = string.sub(tostring(name), 1, 40) end
    function F.SetVehicleStolen(vehicle: any, stolen: boolean) V.plugin_record(vehicle).stolen = stolen == true end
    function F.IsPedACop(ped: any): boolean return M.is_cop(ped.Handle) == true end
    function F.IsPedArrested(ped: any): boolean
        local s = M.stop()
        if s ~= nil and s.driver == ped.Handle and s.cuffed == true then return true end
        for _, p in M.prisoners() do
            if p.ped == ped.Handle then return true end
        end
        return V.is_secured ~= nil and V.is_secured(ped.Handle)
    end

    -- the mod is busy with it: a stop under way, a prisoner. The end of a callout leaves it alone
    function V.plugin_in_use(e: any): boolean
        local s = M.stop()
        return (s ~= nil and (s.driver == e.Handle or s.vehicle == e.Handle)) or (e.Kind == "Ped" and F.IsPedArrested(e))
    end

    -- ---------------------------------------------------------------------
    -- Functions: traffic stops and pursuits. The mod has one at a time.
    -- ---------------------------------------------------------------------
    local Pullover: any = {}
    Pullover.__index = Pullover
    local handles: any = setmetatable({}, { __mode = "k" })
    function V.plugin_stop(s: any): any
        local h = handles[s]
        if h == nil then
            h = setmetatable({ stop = s, Suspect = SDK.Ped(s.driver), Vehicle = if s.vehicle ~= s.driver then SDK.Vehicle(s.vehicle) else nil, OnFoot = s.foot == true }, Pullover)
            handles[s] = h
        end
        return h
    end
    function F.IsPlayerPerformingPullover(): boolean
        local s = M.stop()
        return s ~= nil and s.stage ~= "pursuit" and s.stage ~= "foot_chase"
    end
    function F.GetCurrentPullover(): any return if F.IsPlayerPerformingPullover() then V.plugin_stop(M.stop()) else nil end
    function F.GetPulloverSuspect(pullover: any): any return pullover.Suspect end
    function F.ForceEndCurrentPullover() if M.stop() ~= nil then M.clear_stop(true) end end

    local Pursuit: any = {}
    Pursuit.__index = Pursuit
    local pursuits: any = setmetatable({}, { __mode = "k" })
    function V.plugin_pursuit(s: any): any
        local p = pursuits[s]
        if p == nil then
            p = setmetatable({ stop = s, peds = { SDK.Ped(s.driver) } }, Pursuit)
            pursuits[s] = p
        end
        return p
    end
    function F.CreatePursuit(): any return setmetatable({ peds = {} }, Pursuit) end
    -- the first is the one who drives or runs; whoever sits in the same car comes along
    function F.AddPedToPursuit(pursuit: any, ped: any) table.insert(pursuit.peds, ped) end
    function F.GetPursuitPeds(pursuit: any): { any } return table.clone(pursuit.peds) end
    -- starts it. false when another stop or pursuit is under way or the suspect is gone
    function F.SetPursuitIsActiveForPlayer(pursuit: any, active: boolean): boolean
        if active == false then
            F.ForceEndPursuit(pursuit)
            return true
        end
        local ped, me = pursuit.peds[1], V.tick_me
        if pursuit.stop ~= nil or M.stop() ~= nil or me == nil or ped == nil or not ped.IsAlive then return false end
        local kind = { id = "plugin", title = if V.callout ~= nil then V.callout.title else "Pursuit", start_pursuit = true }
        local car = vehicle_of(ped.Handle)
        if car ~= nil then
            M.begin_stop(kind, car, ped.Handle, "locate")
            M.start_pursuit(M.stop(), me)
        else
            V.foot_found(me, kind, ped.Handle)
            local s = M.stop()
            s.stage, s.timer, s.ai_timer = "foot_chase", 0, 0
            s.record.evaded = true
            V.foot_flee_start(s, me)
        end
        pursuit.stop = M.stop()
        pursuits[pursuit.stop] = pursuit
        return true
    end
    function F.IsPursuitStillRunning(pursuit: any): boolean
        local s = M.stop()
        return s ~= nil and pursuit.stop == s and s.stage ~= "stopped" and not s.cuffed
    end
    function F.GetActivePursuit(): any
        local s = M.stop()
        return if s ~= nil and (s.stage == "pursuit" or s.stage == "foot_chase") then V.plugin_pursuit(s) else nil
    end
    function F.ForceEndPursuit(pursuit: any)
        if pursuit.stop ~= nil and M.stop() == pursuit.stop then M.clear_stop(true) end
    end

    -- ---------------------------------------------------------------------
    -- Functions: evidence and the police computer
    -- ---------------------------------------------------------------------
    -- goes into the officer's backpack. picture: a name in scripts/vcpdfr/items, without .png
    function F.SeizeEvidence(name: string, picture: string?, ped: any?)
        local id = tostring(picture or "evidence")
        V.seize({ { id = if string.match(id, "^[%w_]+$") ~= nil then id else "evidence", name = string.sub(tostring(name), 1, 60) } }, if ped ~= nil then V.plugin_record(ped) else nil)
    end
    function F.AddMdtMessage(title: string, text: string) if V.mdt_message ~= nil then V.mdt_message(tostring(title), tostring(text)) end end

    -- ---------------------------------------------------------------------
    -- What happens in other modules becomes an event
    -- ---------------------------------------------------------------------
    local function suspect(r: any): any
        local s = M.stop()
        return if s ~= nil and s.record == r then SDK.Ped(s.driver) else nil
    end
    local function after(name: string, tell: (...any) -> ())
        local old = V[name]
        if type(old) ~= "function" then return end
        V[name] = function(...): ...any
            local r = table.pack(old(...))
            tell(...)
            return table.unpack(r, 1, r.n)
        end
    end
    after("show_license", function(r) V.plugin_event("OnPedPresentedId", suspect(r), persona(r)) end)
    after("frisk", function(r) V.plugin_event("OnPedFrisked", suspect(r), persona(r)) end)
    after("cuff", function(s) V.plugin_event("OnPedArrested", SDK.Ped(s.driver), persona(s.record)) end)
    local tell = V.tell -- the police computer listens there as well
    function V.tell(what: string, ...: any)
        if tell ~= nil then tell(what, ...) end
        if what == "verdict" then
            local case, result = ...
            V.plugin_event("OnVerdict", { Name = case.name, Result = result, Charges = #case.charges })
        elseif what == "evidence" then
            local items, where = ...
            if where == "station" then V.plugin_event("OnEvidenceDelivered", #items) end
        end
    end
end
