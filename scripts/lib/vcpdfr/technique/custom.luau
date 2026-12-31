-- VCPDFR: your own settings and modules. They live in scripts/lib/vcpdfr_custom/, which no update touches.
--   settings.luau      other values for anything in the shared table C, and the list of your modules
--   <module>.luau      code of your own, called with a kit: hooks into every function, radio rows, calls, ticks
-- Described in docs/CUSTOMIZE.md; every setting with its default is in docs/reference/SETTINGS.md.
-- Nothing here may stop the mod: a wrong value is left out, a hook that fails is taken out, both are written to vise.log.
return function(M: any)
    local C: any, V: any, log = M.C, M.V, M.log
    local FOLDER = "vcpdfr_custom/"

    local function load(name: string): any
        if M.read ~= nil then return M.read(name) end -- the tests
        local ok, value = pcall(require, FOLDER .. name)
        if ok then return value end
        local why = tostring(value)
        -- not there is the normal case; a file with a mistake is worth a line
        if string.find(why, "not found", 1, true) == nil and string.find(why, "no such", 1, true) == nil and string.find(why, "no module", 1, true) == nil
            and string.find(why, "missing module", 1, true) == nil then
            log("custom: " .. name .. " not loaded: " .. why)
        end
        return nil
    end

    -- ---------------------------------------------------------------------
    -- Settings: a value of ours takes the place of the default in the moment a module sets it
    -- ---------------------------------------------------------------------
    local file = load("settings")
    if file ~= nil and type(file) ~= "table" then
        log("custom: settings.luau must return a table")
        file = nil
    end
    local wanted: any = {}
    for name, value in (if file ~= nil and type(file.settings) == "table" then file.settings else {}) do
        if type(name) == "string" then wanted[name] = value end
    end

    local used: { [string]: boolean } = {}
    local function is_list(t: any): boolean
        return #t > 0 or next(t) == nil
    end

    -- the value to take: ours when it fits the default. Tables with names are merged, lists replaced.
    local function fit(name: string, default: any, own: any): any
        if type(own) ~= type(default) then
            log(string.format("custom: %s must be a %s, the default stays", name, type(default)))
            return default
        end
        if type(own) == "number" and (own ~= own or math.abs(own) == math.huge) then
            log("custom: " .. name .. " is not a usable number, the default stays")
            return default
        end
        if type(own) ~= "table" or is_list(default) then return own end
        local out = table.clone(default)
        for key, value in own do
            if default[key] == nil then out[key] = value else out[key] = fit(name .. "." .. tostring(key), default[key], value) end
        end
        return out
    end

    setmetatable(C, { __newindex = function(t: any, name: any, value: any)
        local own = wanted[name]
        if own ~= nil and value ~= nil then
            used[name] = true
            value = fit(name, value, own)
            wanted[name] = value -- also when a module sets it twice, see V.custom_ready
        end
        rawset(t, name, value)
    end })

    -- ---------------------------------------------------------------------
    -- Hooks into the functions of V
    -- ---------------------------------------------------------------------
    local function guarded(who: string, fn: any): any
        local broken = false
        return function(...): ...any
            if broken then return nil end
            local r = table.pack(pcall(fn, ...))
            if r[1] then return table.unpack(r, 2, r.n) end
            broken = true
            log("custom: " .. who .. " failed and is off now: " .. tostring(r[2]))
            return nil
        end
    end

    local function hookable(name: string): any
        local fn = V[name]
        if type(fn) ~= "function" then
            log("custom: there is no function '" .. tostring(name) .. "'")
            return nil
        end
        return fn
    end

    -- before: gets the arguments; returning false skips the function
    local function before(name: string, fn: any)
        local original = hookable(name)
        if original == nil then return end
        local mine = guarded("before " .. name, fn)
        V[name] = function(...): ...any
            if mine(...) == false then return nil end
            return original(...)
        end
    end

    -- after: gets what the function returned, then its arguments; returning something replaces the first result
    local function after(name: string, fn: any)
        local original = hookable(name)
        if original == nil then return end
        local mine = guarded("after " .. name, fn)
        V[name] = function(...): ...any
            local r = table.pack(original(...))
            local own = mine(r[1], ...)
            if own ~= nil then r[1], r.n = own, math.max(r.n, 1) end
            return table.unpack(r, 1, r.n)
        end
    end

    -- replace: gets the old function first; when it fails, the old one runs from then on
    local function replace(name: string, fn: any)
        local original = hookable(name)
        if original == nil then return end
        local broken = false
        V[name] = function(...): ...any
            if not broken then
                local r = table.pack(pcall(fn, original, ...))
                if r[1] then return table.unpack(r, 2, r.n) end
                broken = true
                log("custom: replacement of " .. name .. " failed, the old one is back: " .. tostring(r[2]))
            end
            return original(...)
        end
    end

    -- ---------------------------------------------------------------------
    -- Rows in the radio, page "Extensions"
    -- ---------------------------------------------------------------------
    local rows: { any } = {}
    local ticks: { any } = {}

    -- o: title, text, on_duty (default true: only on duty), action(me) may return a short answer
    local function add_action(o: any): boolean
        if type(o) ~= "table" or type(o.title) ~= "string" or type(o.action) ~= "function" or #rows >= 40 then
            log("custom: add_action needs a title and an action")
            return false
        end
        table.insert(rows, { title = string.sub(o.title, 1, 40), text = string.sub(tostring(o.text or o.title), 1, 160), on_duty = o.on_duty ~= false,
            action = guarded("action '" .. o.title .. "'", o.action) })
        return true
    end
    V.add_action = add_action

    function V.custom_rows(s: any, row: any): { any }
        local list = {}
        for i, r in rows do
            table.insert(list, row(r.title, "custom", r.text, s.duty or not r.on_duty, i))
        end
        return list
    end
    function V.custom_action(i: any, me: string): string?
        local r = rows[i]
        local answer = if r ~= nil then r.action(me) else nil
        return if type(answer) == "string" then answer else nil
    end

    -- ---------------------------------------------------------------------
    -- Start: called once when every module of the mod is loaded
    -- ---------------------------------------------------------------------
    function V.custom_ready(kit: any)
        setmetatable(C, nil)
        local n = 0
        for name, value in wanted do
            if used[name] then
                C[name], n = value, n + 1
            else
                log("custom: there is no setting '" .. name .. "'")
            end
        end
        local names = if file ~= nil and type(file.modules) == "table" then file.modules else {}
        local loaded = 0
        for _, name in names do
            local start = if type(name) == "string" and string.match(name, "^[%w_]+$") ~= nil then load(name) else nil
            if type(start) == "function" then
                local own = table.clone(kit)
                own.C, own.V = C, V
                own.log = function(text: any) log("[" .. name .. "] " .. tostring(text)) end
                own.before, own.after, own.replace, own.add_action = before, after, replace, add_action
                own.on_tick = function(fn: any) table.insert(ticks, guarded("tick of " .. name, fn)) end
                local ok, why = pcall(start, own)
                if ok then loaded += 1 else log("custom: module " .. name .. " failed: " .. tostring(why)) end
            else
                log("custom: module '" .. tostring(name) .. "' must return a function")
            end
        end
        V.custom_summary = string.format("%d settings, %d modules", n, loaded)
        if n + loaded > 0 then log("custom: " .. V.custom_summary) end
    end

    function V.custom_tick(me: string?, dt: number)
        for _, fn in ticks do fn(me, dt) end
    end
end
