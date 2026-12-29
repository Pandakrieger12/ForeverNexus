local name, N = ...
N.version = "0.6.0-alpha"
N.schema = 2      -- saved settings
N.dataSchema = 3  -- data packages
N.issues = "https://github.com/Pandakrieger12/ForeverNexus/issues"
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
            news="major", start="dashboard", measure=false, modules={}, integrations={}, waypoint="auto",
            price="auto", watch=true, subcraft=true, stockTip=true,
            layers={focus=true, dungeon=true, vendor=false, trainer=false, flight=false, quest=false, boss=false, herb=false, ore=false}}
end
local choices = {
    language={auto=true}, theme={}, accent={theme=true},
    news={major=true,all=true,off=true}, waypoint={auto=true,native=true},
    start={dashboard=true,search=true}, price={auto=true,auctionator=true,tsm=true,seen=true}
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
        key = type(key)=="number" and "i"..key or key
        if on and type(key)=="string" and key:find("^[inqdrzotabg]%d+$") then favorites[key]=true end
    end
    db.favorites = favorites
    local recipes = {}
    for id,on in pairs(type(db.recipes)=="table" and db.recipes or {}) do if type(id)=="number" and on==true then recipes[id]=true end end
    db.recipes = recipes
    db.play = type(db.play)=="table" and db.play or {}
    -- Up to v0.2 the spec was a placeholder name of the client. Now it is the number of a talent tree.
    if type(db.play.spec)~="number" then db.play.spec=nil end
    if type(db.build)~="string" then db.build=nil end
    for k,kinds in pairs({wish={"number","boolean"},hidden={"string","number"}}) do
        local list = {}
        for key,v in pairs(type(db[k])=="table" and db[k] or {}) do if type(key)==kinds[1] and type(v)==kinds[2] then list[key]=v end end
        db[k] = list
    end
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

-- Identity ---------------------------------------------------------------
-- Forever names no realm. Every ruleset is a world of its own with separate auction house and mail, and a character
-- has a first name and a surname. The ruleset therefore takes the place of the realm.
local function ruleset()
    local rules = Enum and Enum.GameRule
    if not (rules and C_GameRules and C_GameRules.IsGameRuleActive) then return end
    local on, known = {}, false
    for key,name in pairs({hardcore="HardcoreRuleset",rp="RPRuleset",pvp="PvPRuleset"}) do
        if rules[name]~=nil then
            local v = N.call(C_GameRules.IsGameRuleActive,rules[name])
            if v~=nil then known, on[key] = true, v end
        end
    end
    if not known then return end
    return on.hardcore and "Hardcore" or on.rp and on.pvp and "RP-PvP" or on.rp and "RP" or on.pvp and "PvP" or "Normal"
end
function N.world()
    local realm = N.call(GetRealmName)
    if type(realm)=="string" and realm~="" then
        -- Technical names such as "CAMWOWUS2Realm10RP" end with the ruleset.
        local tail = realm:match("^%u[%w]*Realm%d+(%a*)$")
        if not tail then return realm end
        return ruleset() or ({RP="RP",PVP="PvP",RPPVP="RP-PvP",HC="Hardcore"})[tail:upper()] or "Normal"
    end
    return ruleset() or ""
end
-- First name and surname. Older clients answer with the realm in the second place.
function N.fullName()
    local first, last = N.call(UnitName,"player")
    if type(first)~="string" or first=="" then return end
    if type(last)~="string" or N.secret(last) or last=="" or last==N.call(GetRealmName) or last==N.call(GetNormalizedRealmName) then last=nil end
    return last and first.." "..last or first, first
end
-- One entry per character. It exists for the copy dialog and holds that character's own settings, if any.
function N.characterKey()
    local who = N.fullName()
    return who and (who.."-"..N.world()) or nil
end
-- Up to v0.4 the key was the first name and the empty realm. The entry moves once if exactly one fits.
function N.adopt()
    if N.readOnly then return end
    local key, all = N.characterKey(), N.account.characters
    local _, first = N.fullName()
    local realm = N.call(GetRealmName) or ""
    if not key then return end
    local _, class = N.call(UnitClass,"player")
    local old = first.."-"..realm
    local e = all[old]
    if old~=key and e and not all[key] and (not e.class or e.class==class) and (e.level or 1)<=(N.call(UnitLevel,"player") or 60) then
        all[key], all[old] = e, nil
        e.name, e.realm = N.fullName(), N.world()
    end
    -- Order and shopping list follow. Prices of a market without a name could belong to another ruleset.
    for _,side in ipairs({"A","H"}) do
        local from, to = realm.."-"..side, N.world().."-"..side
        local book = N.account.books[from]
        if from~=to and book and not N.account.books[to] then
            if realm=="" then book.seen, book.own = {}, {} end
            N.account.books[to], N.account.books[from] = book, nil
        end
    end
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
-- force marks an error. It is kept for the support page, the chat only gets one short hint per session.
local told
function N.debug(msg, force)
    local loud = N.cfg and N.cfg.debug
    if not (force or loud) then return end
    if #N.log >= 40 then table.remove(N.log,1) end
    N.log[#N.log+1] = tostring(msg)
    if loud then print("|cff4edbc6Nexus|r "..tostring(msg)) end
    if force then
        if N.support then N.support.record(msg) end
        if not told and N.L then
            told = true
            print("|cff4edbc6Forever Nexus|r  "..N.L("problemHint"))
        end
    end
end
-- Known trouble with a text of its own: problem_<key>
function N.problem(key, detail)
    N.debug((N.L and N.L("problem_"..key) or key).."  "..tostring(detail or ""),true)
end

-- Optional measuring of the own work, see the support page. Costs nothing while it is off.
N.usage, N.area = {}, "core"
function N.note(area, spent)
    local u = N.usage[area] or {n=0,ms=0,top=0}
    N.usage[area] = u
    u.n, u.ms = u.n+1, u.ms+spent
    if spent>u.top then u.top=spent end
end
function N.track(area, fn, ...)
    if not (N.cfg and N.cfg.measure and debugprofilestop) then return fn(...) end
    local start = debugprofilestop()
    local a,b,c,d = fn(...)
    N.note(area,debugprofilestop()-start)
    return a,b,c,d
end
function N.safe(fn, ...)
    local ok, err = pcall(fn,...)
    if not ok then N.debug(err,true) end
    return ok
end
function N.secret(v)
    return issecretvalue and issecretvalue(v)
end
-- Protected values never leave this function: a protected first answer counts as no answer, later ones become nil.
local function open(n,v,...)
    if n==0 then return end
    if N.secret(v) then v=nil end
    return v,open(n-1,...)
end
local function answer(ok,first,...)
    if not ok or N.secret(first) then return end
    local n = select("#",...)
    if n==0 then return first end
    return first,open(n,...)
end
function N.call(fn,...)
    if type(fn) ~= "function" then return end
    return answer(pcall(fn,...))
end
-- A field of a table the client returned: the value when it has the expected type, otherwise nil.
function N.is(kind,v)
    if N.secret(v) or type(v)~=kind then return end
    return v
end

-- Events -----------------------------------------------------------------
function N.on(event, fn)
    if not events[event] then
        local ok = pcall(bus.RegisterEvent,bus,event)
        if not ok then return end
        events[event] = {}
    end
    -- N.area names the file that is loading right now, so measured time can be shown by function.
    table.insert(events[event],{fn,N.area})
end
bus:SetScript("OnEvent",function(_,event,...)
    for _,e in ipairs(events[event] or {}) do N.safe(N.track,e[2],e[1],...) end
end)
-- Collapse bursts of events into one call.
local waiting = {}
function N.soon(key, delay, fn)
    if waiting[key] then return end
    waiting[key]=true
    local function run() waiting[key]=nil N.safe(fn) end
    if C_Timer and C_Timer.After then C_Timer.After(delay,run) else run() end
end

-- Background work --------------------------------------------------------
-- One coroutine per key. It pauses after two milliseconds per frame.
local worker = CreateFrame("Frame")
local jobs = {}
local started = 0
local areas = {gear="ratings",preview="ratings",advisor="assistant",gold="economy",profit="economy",farm="economy",route="crafting"}
function N.pause()
    if coroutine.running() and (not debugprofilestop or debugprofilestop()-started>2) then coroutine.yield() end
end
-- failed runs instead of done after an error. A replaced or awaited job refreshes the open page at the end.
function N.job(key,fn,done,failed)
    jobs[key] = {run=coroutine.create(fn),done=done,failed=failed,again=jobs[key]~=nil,area=areas[key] or "economy"}
    worker:SetScript("OnUpdate",function()
        local current, job = next(jobs)
        if not current then worker:SetScript("OnUpdate",nil) return end
        started = debugprofilestop and debugprofilestop() or 0
        local ok, result = N.track(job.area,coroutine.resume,job.run)
        if ok and coroutine.status(job.run)~="dead" then return end
        if jobs[current]==job then jobs[current]=nil end
        if not ok then
            N.debug(result,true)
            if job.failed then N.safe(job.failed) end
        elseif job.done then N.safe(job.done,result) end
        if job.again then N.safe(N.ui.refresh) end
    end)
end
-- Someone else needs the result of a running job as well. Answers false when nothing runs.
function N.wait(key)
    if jobs[key] then jobs[key].again=true end
    return jobs[key]~=nil
end
function N.busy(key) return jobs[key]~=nil end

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
