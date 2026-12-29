local name, N = ...
N.version = "0.4.0-alpha"
N.schema = 2
N.icon = "Interface\\AddOns\\ForeverNexus\\Icon"
N.media = "Interface\\AddOns\\ForeverNexus\\Media\\"
N.modules, N.moduleOrder, N.providers, N.log = {}, {}, {}, {}
local events, bus = {}, CreateFrame("Frame")

function N.copy(t)
    local result = {}
    for k,v in pairs(t or {}) do result[k] = type(v)=="table" and N.copy(v) or v end
    return result
end
function N.combat()
    return InCombatLockdown and InCombatLockdown() and true or false
end

-- Settings ---------------------------------------------------------------
-- Every option has a default here. New options reach existing profiles through fill().
function N.defaults()
    return {language="auto", scale=1, minimap=true, extended=true, debug=false,
            angle=220, filters={}, x=0, y=0,
            theme="modern", accent="theme", font=12, alpha=1, compact=false, qualityText=false,
            news="major", start="dashboard", modules={}, integrations={}, waypoint="auto",
            price="auto", watch=true, subcraft=true, stockTip=true,
            layers={focus=true, dungeon=true, vendor=false, trainer=false, flight=false, quest=false, boss=false, herb=false, ore=false}}
end
local choices = {
    language={auto=true}, theme={}, accent={theme=true},
    news={major=true,all=true,off=true}, waypoint={auto=true,native=true},
    start={dashboard=true,search=true}, price={auto=true,auctionator=true,seen=true}
}
N.valid = choices
local ranges = {scale={.65,1.5}, font={10,16}, alpha={.5,1}}

local function cleanFilters(input)
    local f = {}
    for k,v in pairs(input) do
        if type(k)=="string" and k:find("^%a+%.%a+$") and (type(v)=="number" and v==math.floor(v) or type(v)=="string" and #v<20 or v==true) then f[k]=v end
    end
    return f
end
local function fill(settings)
    local s = type(settings)=="table" and settings or {}
    for key,v in pairs(N.defaults()) do
        if type(s[key]) ~= type(v) then s[key] = v
        elseif key=="layers" then
            for layer,on in pairs(v) do if type(s.layers[layer])~="boolean" then s.layers[layer]=on end end
        end
    end
    for key,r in pairs(ranges) do s[key]=math.min(r[2],math.max(r[1],s[key])) end
    for key,allowed in pairs(choices) do
        if next(allowed,next(allowed)) and not allowed[s[key]] then s[key]=N.defaults()[key] end
    end
    s.filters = cleanFilters(s.filters)
    return s
end
N.fill = fill

-- Schema 1 (v0.1) stored its options directly in the account table.
local function upgrade(db)
    local old = N.copy(db)
    local s = {}
    for _,k in ipairs({"language","scale","minimap","extended","debug","angle","x","y"}) do s[k]=old[k] end
    s.language = s.language or old.locale
    s.modules = {items=old.items~=false}
    -- v0.1 knew one page. Its filters move to the item page, ranges get the new names.
    local filters = {}
    local names = {min="levelMin",max="levelMax",low="ilvlMin",high="ilvlMax"}
    for k,v in pairs(type(old.filters)=="table" and old.filters or {}) do
        if type(k)=="string" then filters["items."..(names[k] or k)]=v end
    end
    s.filters = filters
    return {settings=s, characters={}, setup="0.1.0", lastVersion="0.1.0-alpha"}
end

-- Keeps only number -> number pairs. Damaged entries must not reach the calculations.
local function numbers(input)
    local out = {}
    for k,v in pairs(type(input)=="table" and input or {}) do if type(k)=="number" and type(v)=="number" and v>0 then out[k]=v end end
    return out
end
local function store(input)
    if type(input)~="table" then return end
    local out = numbers(nil)
    for _,k in ipairs({"t","money","count","expires","more"}) do if type(input[k])=="number" then out[k]=input[k] end end
    if type(input.by)=="string" then out.by=input.by end
    out.items = numbers(input.items)
    return out
end
-- One book per market: own prices, seen prices, order list and shopping list
local function cleanBooks(input)
    local out = {}
    for key,b in pairs(type(input)=="table" and input or {}) do
        if type(key)=="string" and type(b)=="table" then
            local queue = {}
            for _,e in ipairs(type(b.queue)=="table" and b.queue or {}) do
                if type(e)=="table" and type(e.r)=="number" and type(e.n)=="number" and e.n>0 then queue[#queue+1]={r=e.r,n=math.min(999,math.floor(e.n))} end
            end
            out[key] = {own=numbers(b.own),seen=numbers(b.seen),need=numbers(b.need),queue=queue}
        end
    end
    return out
end
local function cleanCharacter(c)
    for _,k in ipairs({"money","seen","xp","rest","ilvl","slots","free","side","classID","level"}) do if type(c[k])~="number" then c[k]=nil end end
    for _,k in ipairs({"name","class","className","race","realm","recipes"}) do if type(c[k])~="string" then c[k]=nil end end
    for _,k in ipairs({"skills","caps","gear","gold"}) do c[k]=c[k]~=nil and numbers(c[k]) or nil end
    local stock = type(c.stock)=="table" and c.stock or nil
    c.stock = stock and {bags=store(stock.bags),bank=store(stock.bank),mail=store(stock.mail)} or nil
end

local function migrateAccount(db)
    db = type(db)=="table" and N.copy(db) or {}
    local schema = tonumber(db.schema) or 0
    if schema > N.schema then return nil end
    if schema < 2 and next(db) then db = upgrade(db) end
    db.settings = fill(db.settings)
    db.characters = type(db.characters)=="table" and db.characters or {}
    for key,c in pairs(db.characters) do
        if type(c)~="table" then db.characters[key]=nil
        else
            c.settings=c.settings and fill(c.settings) or nil
            cleanCharacter(c)
        end
    end
    db.books, db.vault = cleanBooks(db.books), store(db.vault)
    -- Own talent builds are shared by all characters.
    local builds={}
    for n,b in pairs(type(db.builds)=="table" and db.builds or {}) do
        if type(n)=="number" and type(b)=="table" and type(b.class)=="number" and type(b.talents)=="string" and b.talents:find("^[%d%-]+$") and type(b.name)=="string" then builds[n]=b end
    end
    db.builds=builds
    if type(db.setup)~="string" then db.setup=nil end
    if type(db.lastVersion)~="string" then db.lastVersion=nil end
    db.schema = N.schema
    return db
end

local function migrateCharacter(db)
    db = type(db)=="table" and N.copy(db) or {}
    local schema = tonumber(db.schema) or 0
    if schema > N.schema then return nil end
    local favorites = {}
    for key,on in pairs(type(db.favorites)=="table" and db.favorites or {}) do
        -- v0.1 keyed favourites by plain item id
        if on then favorites[type(key)=="number" and "i"..key or key]=true end
    end
    db.favorites = favorites
    db.recipes = type(db.recipes)=="table" and db.recipes or {}
    db.play = type(db.play)=="table" and db.play or {}
    -- Up to v0.2 the spec was a placeholder name of the client. Now it is the number of a talent tree.
    if type(db.play.spec)~="number" then db.play.spec=nil end
    if type(db.build)~="string" then db.build=nil end
    for _,k in ipairs({"wish","hidden"}) do db[k]=type(db[k])=="table" and db[k] or {} end
    db.known = db.known==true or schema==1
    db.schema = N.schema
    return db
end

function N.configure()
    local account, character = migrateAccount(ForeverNexusDB), migrateCharacter(ForeverNexusCharacter)
    N.readOnly = not account or not character
    N.account, N.char = account or migrateAccount(), character or migrateCharacter()
    if not N.readOnly then
        ForeverNexusDB, ForeverNexusCharacter = N.account, N.char
    else
        print("Forever Nexus | newer saved data / neuerer Speicherstand: read only")
    end
    N.profile()
end

-- One entry per character. It exists for the copy dialog and holds that character's own settings, if any.
function N.characterKey()
    local who, realm = N.call(UnitName,"player"), N.call(GetRealmName)
    return who and (who.."-"..(realm or "")) or nil
end
function N.profile()
    local key = N.characterKey()
    local entry = key and N.account.characters[key]
    N.cfg = entry and entry.settings or N.account.settings
    N.own = entry and entry.settings and true or false
    N.resetFilters()
end
-- Saved as "page.key", used as N.filters[page][key].
function N.resetFilters()
    N.filters = {}
    for key,v in pairs(N.cfg.filters) do
        local page,field = key:match("^(%a+)%.(%a+)$")
        if page then
            N.filters[page] = N.filters[page] or {}
            N.filters[page][field] = v
        end
    end
end
function N.saveFilters()
    local out = {}
    for page,list in pairs(N.filters) do
        for field,v in pairs(list) do if v then out[page.."."..field] = v end end
    end
    N.cfg.filters = out
end
function N.remember()
    local key = N.characterKey()
    if not key then return end
    local entry = N.account.characters[key] or {}
    N.account.characters[key] = entry
    entry.name, entry.class, entry.level = N.player.name, N.player.token, N.player.level
    return entry
end
-- source: nil = account settings, otherwise a settings table to copy into a private profile
function N.useProfile(source)
    local entry = N.remember()
    if entry then entry.settings = source and fill(N.copy(source)) or nil end
    N.profile()
    N.applyModules()
end

-- Diagnostics ------------------------------------------------------------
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
    return ok
end
function N.secret(v)
    return issecretvalue and issecretvalue(v)
end
function N.call(fn,...)
    if type(fn) ~= "function" then return end
    local ok,a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p = pcall(fn,...)
    if ok and not N.secret(a) then return a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p end
end

-- Events -----------------------------------------------------------------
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
-- Collapse bursts of events into one call.
local waiting = {}
function N.soon(key, delay, fn)
    if waiting[key] then return end
    waiting[key]=true
    local function run() waiting[key]=nil N.safe(fn) end
    if C_Timer and C_Timer.After then C_Timer.After(delay,run) else run() end
end

-- Modules ----------------------------------------------------------------
-- spec: since, planned, default, pages, start, stop. Texts use the keys mod_<key> and mod_<key>_tip.
-- Settings, setup assistant and update overview list whatever is registered here.
function N.module(key, spec)
    assert(not N.modules[key],key)
    spec.key = key
    N.modules[key] = spec
    N.moduleOrder[#N.moduleOrder+1] = spec
end
function N.enabled(key)
    local m = N.modules[key]
    if not m or m.planned then return false end
    local v = N.cfg.modules[key]
    if v==nil then return m.default~=false end
    return v
end
function N.setModule(key, on)
    N.cfg.modules[key] = on and true or false
    N.applyModules()
end
function N.applyModules()
    for _,m in ipairs(N.moduleOrder) do
        local on = N.enabled(m.key)
        if m.active ~= on then
            m.active = on
            local fn = on and m.start or m.stop
            if fn then N.safe(fn) end
        end
    end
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

-- "0.3.0-alpha" -> comparable number. Pre-release suffixes do not count.
function N.versionNumber(text)
    local a,b,c = tostring(text or ""):match("^(%d+)%.(%d+)%.(%d+)")
    return a and a*1000000+b*1000+c or 0
end

N.on("ADDON_LOADED",function(addon)
    if addon == name then N.configure() end
end)
