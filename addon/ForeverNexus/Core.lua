local name, N = ...
N.version = "0.1.0-alpha"
N.icon = "Interface\\AddOns\\ForeverNexus\\Icon"
N.modules, N.providers, N.log = {}, {}, {}
local events, bus = {}, CreateFrame("Frame")

function N.copy(t)
    local result = {}
    for k,v in pairs(t or {}) do result[k] = v end
    return result
end

function N.defaults()
    return {language="auto", scale=1, minimap=true, extended=true, debug=false,
            angle=220, filters={}, items=true, x=0, y=0}
end

local function cleanFilters(input)
    local f = {}
    for _,k in ipairs({"quality","type","slot","class","weapon","armor","min","max","low","high"}) do
        local v = input[k]
        if type(v)=="number" and v>=0 and v<=999 and v==math.floor(v) then f[k]=v end
    end
    for key,values in pairs({sort={"name","id","level","ilvl","quality","sell"},
        wearable={"possible","check"},craft={"yes","none"},source={"v","d","c","q"}}) do
        for _,value in ipairs(values) do if input[key]==value then f[key]=value end end
    end
    f.reverse = input.reverse==true
    return f
end

local function migrate(db, character)
    db = type(db) == "table" and db or {}
    if (tonumber(db.schema) or 0) > 1 then return nil end
    if character then
        db.favorites = type(db.favorites) == "table" and db.favorites or {}
    else
        if not db.schema and db.locale then db.language = db.locale end
        for key,v in pairs(N.defaults()) do
            if type(db[key]) ~= type(v) then db[key] = v end
        end
        db.scale = math.min(1.5,math.max(.65,db.scale))
        db.filters = cleanFilters(db.filters)
        if db.language~="deDE" and db.language~="enUS" then db.language="auto" end
    end
    db.schema = 1
    return db
end

function N.configure()
    local account = migrate(type(ForeverNexusDB)=="table" and N.copy(ForeverNexusDB))
    local character = migrate(type(ForeverNexusCharacter)=="table" and N.copy(ForeverNexusCharacter), true)
    N.readOnly = not account or not character
    N.cfg, N.char = account or migrate({}), character or migrate({},true)
    if not N.readOnly then
        ForeverNexusDB, ForeverNexusCharacter = N.cfg, N.char
    else
        -- Preserve future schemas even when only one of the two is newer.
        N.cfg, N.char = N.copy(N.cfg), {favorites=N.copy(N.char.favorites)}
        print("Forever Nexus | newer saved data / neuerer Speicherstand: read only")
    end
    N.filters = N.copy(N.cfg.filters)
end

function N.debug(msg, force)
    if force or (N.cfg and N.cfg.debug) then
        if #N.log >= 40 then table.remove(N.log,1) end
        N.log[#N.log+1] = tostring(msg)
        print("|cff4edbc6Nexus|r "..tostring(msg))
    end
end

function N.safe(fn, ...)
    local ok, err = pcall(fn,...)
    if not ok then N.debug(err,true) end
end

function N.on(event, fn)
    if not events[event] then
        local ok = pcall(bus.RegisterEvent,bus,event)
        if not ok then return end
        events[event] = {}
    end
    table.insert(events[event],fn)
end
bus:SetScript("OnEvent",function(_,event,...)
    for _,fn in ipairs(events[event] or {}) do N.safe(fn,...) end
end)

function N.module(key, spec)
    assert(not N.modules[key],key)
    N.modules[key] = spec
end
function N.enable(key, enabled)
    local m = N.modules[key]
    if not m or m.active == enabled then return end
    m.active = enabled
    local fn = enabled and m.start or m.stop
    if fn then N.safe(fn) end
end

-- Optional providers return plain source notes. Failures are isolated per provider.
function N.provider(key, fn)
    assert(type(fn) == "function")
    N.providers[key] = fn
end
function N.notes(id, append)
    for key,fn in pairs(N.providers) do
        local ok, note = pcall(fn,id)
        if ok and type(note)=="string" then append(note)
        elseif not ok then N.debug(key.." unavailable") end
    end
end

function N.secret(v)
    return issecretvalue and issecretvalue(v)
end
function N.call(fn,...)
    if type(fn) ~= "function" then return end
    local ok,a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p = pcall(fn,...)
    if ok and not N.secret(a) then return a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p end
end

N.on("ADDON_LOADED",function(addon)
    if addon == name then N.configure() end
end)
