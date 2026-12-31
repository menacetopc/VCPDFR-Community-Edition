-- VCPDFR: plugins of other authors, in the manner of LSPDFR. Each has a folder scripts/lib/vcpdfr_plugins/<Name>/ with a
-- plugin.luau that returns SDK.Plugin{...}; vcpdfr_core lists the folders (plugins.rs), nobody has to register anywhere.
--   fibers     code that waits runs in a tick routine of its own. VISE allows eight in all, three are kept for this:
--              one for the callout under way, two for GameFiber.StartNew. More wait in line.
--   callouts   a class in the list of dispatch. Offer, radio, police computer and HUD treat it like any other call.
--   events     compared four times a second, or told by the module it happens in
-- Whatever a plugin does wrong stays with the plugin: its error is written to vise.log with its name, the mod goes on.
-- The shapes are in sdk.luau, what Functions, World and Ped do in plugin_world.luau. Described in docs/PLUGIN-SDK.md.
-- Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.
local SDK = require("vcpdfr/sdk")

return function(M: any)
    local C: any, V: any = M.C, M.V
    local log, hint, valid = M.log, M.hint, M.valid

    C.PLUGINS_ON = true
    C.PLUGINS_OFF = {} -- names of folders to leave out
    C.PLUGIN_OFFER_S = 45 -- a prepared callout waits this long for a free moment
    C.PLUGIN_PREPARE_S = 25 -- the next call when a plugin does not get its one ready
    C.PLUGIN_ERRORS = 5 -- the same place may fail this often before it is switched off

    local plugins: { any } = {} -- { folder, main, name, on }
    V.plugins = plugins
    V.callout = nil -- the callout of a plugin under way: { obj, title, kind }
    local clock = 0.0

    -- ---------------------------------------------------------------------
    -- Mistakes
    -- ---------------------------------------------------------------------
    local ABORT = {} -- thrown into a fiber whose callout is over
    local errors: { [string]: number } = {}
    local function report(owner: any, where: string, err: any)
        local name = if owner ~= nil then owner.name else "?"
        local key = name .. "/" .. where
        errors[key] = (errors[key] or 0) + 1
        if errors[key] <= C.PLUGIN_ERRORS then log(string.format("plugin %s: %s: %s", name, where, tostring(err))) end
        if errors[key] == 1 then hint("PLUGIN", name .. " : erreur, voir vise.log.", 7) end
    end
    local function broken(owner: any, where: string): boolean
        return (errors[(if owner ~= nil then owner.name else "?") .. "/" .. where] or 0) >= C.PLUGIN_ERRORS
    end

    -- ---------------------------------------------------------------------
    -- Fibers
    -- ---------------------------------------------------------------------
    local current: any = nil -- the job whose code runs right now
    local urgent: { any } = {} -- the callout
    local queue: { any } = {} -- GameFiber.StartNew
    local running: { [number]: any } = {}
    local dead: { [number]: boolean } = {}

    local function sleep(ms: number)
        local me = current
        if me == nil then error("this has to wait: call it in a callout, in Initialize or in GameFiber.StartNew", 3) end
        ms = math.clamp(tonumber(ms) or 0, 0, 60000)
        me.wake = clock + ms / 1000
        current, SDK.Owner = nil, nil
        M.wait(ms)
        current, SDK.Owner = me, me.owner
        if me.stop then error(ABORT, 0) end
    end
    V.plugin_sleep = sleep
    function V.plugin_job(): any return current end

    local function run(job: any)
        current, SDK.Owner = job, job.owner
        local ok, err = pcall(job.fn)
        current, SDK.Owner = nil, nil
        if not ok and err ~= ABORT then
            report(job.owner, job.name, err)
            if job.failed ~= nil then job.failed() end
        end
    end
    -- called every tick by a tick routine of its own: takes one job and stays with it until it is done
    function V.plugin_fiber(slot: number)
        local job = nil
        if slot == 0 or dead[0] then job = table.remove(urgent, 1) end
        if job == nil and slot > 0 then job = table.remove(queue, 1) end
        if job == nil then return end
        running[slot], job.wake = job, clock
        run(job)
        running[slot] = nil
    end
    -- VISE stops a routine that calculates for too long, and it does not come back
    local function look_after_fibers()
        for slot, job in running do
            if clock > job.wake + 5 then
                running[slot], dead[slot] = nil, true
                report(job.owner, job.name, "calculated for too long without waiting and was stopped")
                if job.failed ~= nil then job.failed() end
            end
        end
    end

    function SDK.GameFiber.StartNew(fn: any, name: string?): any
        if type(fn) ~= "function" then error("GameFiber.StartNew needs a function", 2) end
        if #queue >= 60 then error("too many fibers are waiting", 2) end
        local job: any = { fn = fn, name = tostring(name or "fiber"), owner = SDK.Owner }
        table.insert(queue, job)
        return { Abort = function() job.stop = true; local i = table.find(queue, job); if i ~= nil then table.remove(queue, i) end end }
    end
    function SDK.GameFiber.Yield() sleep(0) end
    function SDK.GameFiber.Sleep(ms: number) sleep(ms) end
    -- waits until fn() is true; false when it took longer
    function SDK.GameFiber.WaitUntil(fn: any, most_ms: number?): boolean
        local till = clock + (most_ms or 60000) / 1000
        while not fn() do
            if clock >= till then return false end
            sleep(0)
        end
        return true
    end

    -- a function of a plugin that must not wait: events, Process, End, Finally
    local function guarded(owner: any, where: string, fn: any, ...: any): any
        if broken(owner, where) then return nil end
        local before, whose = current, SDK.Owner
        current, SDK.Owner = nil, owner
        local ok, result = pcall(fn, ...)
        current, SDK.Owner = before, whose
        if not ok then
            report(owner, where, result)
            return nil
        end
        return result
    end
    local function raise(name: string, ...: any)
        for _, l in table.clone(SDK.Events[name].list) do guarded(l.owner, name, l.fn, ...) end
    end
    V.plugin_event = raise

    -- ---------------------------------------------------------------------
    -- Callouts
    -- ---------------------------------------------------------------------
    local ready: any = nil -- prepared or on offer: { obj, kind, owner, t, shown }

    local function clean(obj: any) -- what the callout made and did not hand back
        for _, b in obj.Blips do M.remove_blip(b) end
        table.clear(obj.Blips)
        for _, e in obj.Made do
            if e.KeepAfterCallout ~= true and valid(e.Handle) and not V.plugin_in_use(e) then V.plugin_release(e.Handle) end
        end
        table.clear(obj.Made)
    end
    local function forget_offer(told: boolean)
        local r = ready
        if r == nil then return end
        ready = nil
        if V.offer_ready == r.offer then V.offer_ready = nil end
        if r.job ~= nil then r.job.stop = true end
        r.obj.State = SDK.CalloutAcceptanceState.Ended
        if told then
            guarded(r.owner, r.class.Info.Name .. ".OnCalloutNotAccepted", function() r.obj:OnCalloutNotAccepted() end)
            raise("OnCalloutNotAccepted", r.obj)
        end
        clean(r.obj)
    end

    -- ends the callout of a plugin, from inside or because the player gives it up
    function V.end_callout()
        local c = V.callout
        if c == nil then return end
        V.callout = nil
        c.obj.State = SDK.CalloutAcceptanceState.Ended
        c.job.stop = true
        guarded(c.owner, c.title .. ".End", c.class.End, c.obj)
        clean(c.obj)
        log("plugin callout over: " .. c.title)
        raise("OnCalloutFinished", c.obj)
        M.next_call()
    end

    local function new_callout(class: any): any
        local obj: any = setmetatable({ State = SDK.CalloutAcceptanceState.Pending, Checks = {}, Made = {}, Blips = {}, Name = class.Info.Name, FriendlyName = class.Info.Name,
            CalloutMessage = class.Info.Name, CalloutAdvisory = "" }, class)
        rawset(obj, "End", function() -- self:End() goes the whole way, also when the class has none of its own
            if V.callout ~= nil and V.callout.obj == obj then V.end_callout() end
            if current ~= nil and current.callout == obj then error(ABORT, 0) end
        end)
        return obj
    end

    local function accept(r: any)
        ready = nil
        for _, b in r.obj.Blips do M.remove_blip(b) end
        table.clear(r.obj.Blips)
        local obj, title = r.obj, r.class.Info.Name
        obj.State = SDK.CalloutAcceptanceState.Running
        local job: any = { name = title, owner = r.owner, callout = obj }
        job.fn = function()
            if obj:OnCalloutAccepted() == false then
                obj:End()
                return
            end
            while V.callout ~= nil and V.callout.obj == obj do
                obj:Process()
                sleep(0)
            end
        end
        job.failed = function() if V.callout ~= nil and V.callout.obj == obj then V.end_callout() end end
        V.callout = { obj = obj, title = r.offer.kind.title, kind = r.offer.kind, class = r.class, owner = r.owner, job = job }
        log("plugin callout accepted: " .. title)
        table.insert(urgent, job)
        raise("OnCalloutAccepted", obj)
    end

    -- dispatch picked it: the plugin gets it ready, then it is offered (V.offer_ready, main script)
    local function prepare(class: any, kind: any, owner: any)
        if ready ~= nil or V.callout ~= nil then return end
        local obj = new_callout(class)
        local r: any = { obj = obj, class = class, owner = owner, t = clock }
        ready = r
        local function drop(why: string)
            if ready == r then
                log(string.format("plugin callout %s not offered: %s", class.Info.Name, why))
                r.job = nil
                forget_offer(false)
                M.next_call()
            end
        end
        r.job = { name = class.Info.Name .. ".OnBeforeCalloutDisplayed", owner = owner, callout = obj, failed = function() drop("error") end }
        r.job.fn = function()
            if obj:OnBeforeCalloutDisplayed() == false then
                drop("the plugin said no")
                return
            end
            local me = V.tick_me
            for _, c in obj.Checks do
                local d = if me ~= nil and c.at ~= nil then M.place_dist(me, { x = c.at.X, y = c.at.Y, z = c.at.Z }) else 0
                if (c.min ~= nil and d < c.min) or (c.max ~= nil and d > c.max) then
                    drop("distance " .. math.floor(d))
                    return
                end
            end
            local offer = table.clone(kind)
            offer.title = string.sub(tostring(obj.FriendlyName), 1, 60)
            offer.brief = string.sub(tostring(obj.CalloutMessage), 1, 240)
            offer.accept = function() accept(r) end
            local at, place = obj.CalloutPosition, nil
            if at ~= nil then place = { x = at.X, y = at.Y, z = at.Z, name = C.PLACE_NAMES[V.voice_place(at.X, at.Y)] or "Leonida" } end
            r.offer, r.t, r.job = { kind = offer, place = place }, clock, nil
            V.offer_ready = r.offer
        end
        table.insert(urgent, r.job)
    end

    local function kind_id(owner: any, name: string): string
        return "plugin_" .. string.lower((string.gsub((if owner ~= nil then owner.name else "own") .. "_" .. name, "[^%w]+", "_")))
    end
    local function put(id: string, kind: any)
        for _, list in { C.CALLOUTS, C.SWAT_CALLOUTS } do
            for i = #list, 1, -1 do
                if list[i].id == id then table.remove(list, i) end
            end
        end
        if kind == nil then return end
        table.insert(C.CALLOUTS, kind)
        if kind.high_risk then table.insert(C.SWAT_CALLOUTS, kind) end
    end

    local F = SDK.Functions
    local known: { [string]: any } = {}
    -- may be called again on every start of the shift, as LSPDFR plugins do: the class takes its own place
    function F.RegisterCallout(class: any): boolean
        if type(class) ~= "table" or type(class.Info) ~= "table" then error("RegisterCallout needs a class of SDK.Callout", 2) end
        local owner = SDK.Owner
        local id = kind_id(owner, class.Info.Name)
        local kind: any = { id = id, title = class.Info.Name, brief = class.Info.Name, weight = class.Info.Probability, high_risk = class.Info.HighRisk or nil, family = "scene", plugin = true }
        kind.prepare = function() prepare(class, kind, owner) end
        if known[class.Info.Name] == nil then log("plugin callout: " .. class.Info.Name) end
        known[class.Info.Name] = kind
        put(id, kind)
        return true
    end
    function F.UnregisterCallout(class: any)
        local kind = known[class.Info.Name]
        if kind ~= nil then
            known[class.Info.Name] = nil
            put(kind.id, nil)
        end
    end
    function F.StartCallout(name: string): boolean
        local kind = known[name]
        if kind == nil or not M.on_duty() or V.callout ~= nil or ready ~= nil or M.offer() ~= nil or M.stop() ~= nil then return false end
        kind.prepare()
        return true
    end
    function F.StopCurrentCallout() V.end_callout() end
    function F.IsCalloutRunning(): boolean return V.callout ~= nil end
    function F.GetCurrentCallout(): any return if V.callout ~= nil then V.callout.obj else nil end

    -- ---------------------------------------------------------------------
    -- Finding and starting the plugins
    -- ---------------------------------------------------------------------
    local names: { string }? = nil -- still to load
    local function load(folder: string)
        local owner: any = { folder = folder, name = folder, on = false }
        table.insert(plugins, owner)
        SDK.Owner = owner
        local ok, main = pcall(M.require or require, "vcpdfr_plugins/" .. folder .. "/plugin")
        SDK.Owner = nil
        if ok and (type(main) ~= "table" or main.IsPlugin ~= true) then ok, main = false, "must return SDK.Plugin{...}" end
        if not ok then
            report(owner, "plugin.luau", main)
            return
        end
        owner.name, owner.main = main.Name, main
        if main.MinimumVersion ~= nil and V.version_below ~= nil and V.version_below(C.MOD_VERSION, tostring(main.MinimumVersion)) then
            report(owner, "plugin.luau", "needs VCPDFR " .. tostring(main.MinimumVersion))
            return
        end
        owner.on = true
        log(string.format("plugin: %s %s%s", main.Name, main.Version, if main.Author ~= "" then " by " .. main.Author else ""))
        table.insert(queue, { name = "Initialize", owner = owner, fn = function() main:Initialize() end, failed = function() owner.on = false end })
    end

    -- "1.2" is below "1.10"
    function V.version_below(a: string, b: string): boolean
        local x, y = {}, {}
        for n in string.gmatch(a, "%d+") do table.insert(x, tonumber(n)) end
        for n in string.gmatch(b, "%d+") do table.insert(y, tonumber(n)) end
        for i = 1, math.max(#x, #y) do
            local p, q = x[i] or 0, y[i] or 0
            if p ~= q then return p < q end
        end
        return false
    end

    vise.events.on("vcpdfr.core.plugins.found", function(list: any)
        if names ~= nil or type(list) ~= "string" then return end
        names = {}
        for name in string.gmatch(list, "%S+") do
            if string.match(name, "^[%w_%-]+$") ~= nil and table.find(C.PLUGINS_OFF, name) == nil and #names < 64 then table.insert(names, name) end
        end
    end)
    local asked = false
    vise.events.on("vcpdfr.core.pong", function(p: any)
        if not asked and C.PLUGINS_ON and string.find(" " .. tostring(p) .. " ", " plugins ", 1, true) ~= nil then
            asked = true
            vise.events.emit("vcpdfr.core.plugins.list", {})
        end
    end)

    -- ---------------------------------------------------------------------
    -- Every tick
    -- ---------------------------------------------------------------------
    local was: any = { duty = false }
    local look = 0.0
    local function watch()
        local duty = M.on_duty()
        if duty ~= was.duty then
            was.duty = duty
            if not duty then
                forget_offer(true)
                V.end_callout()
            end
            raise("OnOnDutyStateChanged", duty)
        end
        local s = M.stop()
        if s ~= was.stop then
            local old = was.stop
            if old ~= nil then
                if was.pursuit then raise("OnPursuitEnded", V.plugin_pursuit(old)) end
                raise("OnPulloverEnded", V.plugin_stop(old), false)
            end
            was.stop, was.stage, was.pursuit = s, nil, false
            if s ~= nil then raise("OnPulloverStarted", V.plugin_stop(s)) end
        end
        if s ~= nil and s.stage ~= was.stage then
            was.stage = s.stage
            local chase = s.stage == "pursuit" or s.stage == "foot_chase"
            if chase and not was.pursuit then
                raise("OnPursuitStarted", V.plugin_pursuit(s))
            elseif was.pursuit and not chase then
                raise("OnPursuitEnded", V.plugin_pursuit(s))
            end
            if s.stage == "stopped" then raise("OnPulloverDriverStopped", V.plugin_stop(s)) end
            was.pursuit = chase
        end
    end

    function V.update_plugins(dt: number)
        clock += dt
        look_after_fibers()
        if names ~= nil and #names > 0 then load(table.remove(names, 1) :: string) end -- one a tick
        local r = ready
        if r ~= nil and r.offer ~= nil then
            local shown = M.offer() == r.offer.kind
            if shown and not r.shown then
                r.shown = true
                if r.obj.AreaBlipPosition ~= nil then
                    local at = r.obj.AreaBlipPosition
                    table.insert(r.obj.Blips, M.point_blip({ x = at.X, y = at.Y, z = at.Z }))
                end
                guarded(r.owner, r.class.Info.Name .. ".OnCalloutDisplayed", function() r.obj:OnCalloutDisplayed() end)
                raise("OnCalloutDisplayed", r.obj)
            elseif r.shown and not shown then
                forget_offer(true) -- declined, or nobody answered
            elseif not r.shown and clock - r.t > C.PLUGIN_OFFER_S then
                forget_offer(true)
            end
        elseif r ~= nil and clock - r.t > C.PLUGIN_PREPARE_S then
            log("plugin callout " .. r.class.Info.Name .. " took too long to get ready")
            forget_offer(false)
        end
        look += dt
        if look >= 0.25 then
            look = 0
            watch()
        end
        for _, p in plugins do
            if p.on and p.main.Process ~= nil then guarded(p, "Process", p.main.Process, p.main) end
        end
    end

    function V.stop_plugins()
        forget_offer(true)
        V.end_callout()
        for _, p in plugins do
            if p.on then
                p.on = false
                guarded(p, "Finally", p.main.Finally, p.main)
            end
        end
    end

    local health = V.health
    if health ~= nil then
        function V.health(): any
            local h, on = health(), 0
            for _, p in plugins do on += if p.on then 1 else 0 end
            h.plugins = on
            return h
        end
    end
end
