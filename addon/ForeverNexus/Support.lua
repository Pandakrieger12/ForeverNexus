local _, N = ...
N.area = "core"
local L, call = N.L, N.call
-- Error notes, diagnosis report and resets. Nothing is ever sent, a report is only text to copy.
local P = {}
N.support = P
local LIMIT = 20
local packs = {"ForeverNexus_Data","ForeverNexus_World","ForeverNexus_Quests","ForeverNexus_Guides"}

-- Error notes ------------------------------------------------------------
-- Names of characters and realms and local folders never enter a note.
local function names()
    local list, seen = {}, {}
    local function add(v)
        if type(v)=="string" and #v>=3 and not seen[v] then seen[v]=true list[#list+1]=v end
    end
    local full, first = N.fullName()
    add(full) add(first) add(N.call(GetRealmName))
    if full and first and full~=first then add(full:sub(#first+2)) end
    for key,c in pairs(N.account and N.account.characters or {}) do
        add(c.name) add(key:match("^(.-)%-"))
        for part in (c.name or ""):gmatch("%S+") do add(part) end
    end
    table.sort(list,function(a,b) if #a~=#b then return #a>#b end return a<b end)
    return list
end
function P.clean(text)
    text = tostring(text or "")
    text = text:gsub("%a:[\\/][^%s\"']*[\\/]([%w_%.]+)","%1"):gsub("[^%s\"'%[]*[Aa]dd[Oo]ns[\\/]","")
    text = text:gsub("/home/[^/%s]+","<folder>"):gsub("/Users/[^/%s]+","<folder>"):gsub("[%w%.%-_]+@[%w%-]+%.[%w%.%-]+","<mail>")
    for _,name in ipairs(names()) do
        text = text:gsub(name:gsub("(%W)",function(c) return c:byte()<128 and "%"..c or c end),"<name>")
    end
    text = text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("[%c|]"," ")
    return text:sub(1,400)
end
local function notes()
    if not N.account then return {} end
    if type(N.account.errors)~="table" then N.account.errors={} end
    local list = N.account.errors
    for i=#list,1,-1 do
        local e = list[i]
        if type(e)~="table" or type(e.text)~="string" then table.remove(list,i)
        else e.n, e.at, e.version = tonumber(e.n) or 1, tonumber(e.at) or 0, tostring(e.version or "?") end
    end
    return list
end
P.notes = notes
-- The same trouble counts up instead of filling the list.
function P.record(msg)
    if not N.account or N.readOnly then return end
    local text, list = P.clean(msg), notes()
    for i,e in ipairs(list) do
        if e.text==text and e.version==N.version then
            e.n, e.at = (tonumber(e.n) or 1)+1, N.now()
            table.insert(list,1,table.remove(list,i))
            return
        end
    end
    table.insert(list,1,{text=text,n=1,at=N.now(),version=N.version})
    for i=#list,LIMIT+1,-1 do list[i]=nil end
end
function P.forget() if N.account and not N.readOnly then N.account.errors={} end end
-- The client names the add-on when it blocks a protected call or warns about a file.
for _,event in ipairs({"ADDON_ACTION_BLOCKED","ADDON_ACTION_FORBIDDEN"}) do
    N.on(event,function(folder,what)
        if N.secret(folder) or type(folder)~="string" or not folder:find("^ForeverNexus") then return end
        N.debug(event.." "..(N.secret(what) and "?" or tostring(what)),true)
    end)
end
N.on("LUA_WARNING",function(a,b)
    local text = type(b)=="string" and b or a
    if not N.secret(text) and type(text)=="string" and text:find("ForeverNexus",1,true) then N.debug("LUA_WARNING "..text,true) end
end)

-- Facts ------------------------------------------------------------------
local function meta(folder,field)
    local v = call(C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata,folder,field)
    return type(v)=="string" and v or nil
end
P.meta = meta
-- "ready", "loaded", "asleep" (present, loads when needed), "missing"
function P.packs()
    local out = {}
    for i,folder in ipairs(packs) do
        local kind = ({"i","n","q","t"})[i]
        local loaded = call(C_AddOns and C_AddOns.IsAddOnLoaded,folder)
        local there = call(C_AddOns and C_AddOns.DoesAddOnExist,folder)
        out[i] = {folder=folder,version=meta(folder,"Version"),state=loaded and (N.loaded(kind) and "ready" or "loaded") or there and "asleep" or "missing"}
    end
    return out
end
-- Memory in kilobytes of the add-on and its data packages. The client counts everything for this, so only on request.
function P.memory()
    local update, get = UpdateAddOnMemoryUsage, GetAddOnMemoryUsage
    if type(get)~="function" or N.combat() then return end
    call(update)
    local out, total = {}, 0
    for _,folder in ipairs({"ForeverNexus",unpack(packs)}) do
        local v = call(get,folder)
        if type(v)=="number" and v>0 then out[#out+1]={folder,v} total=total+v end
    end
    return out, total
end
-- Average milliseconds per frame as the client measures them, if its profiler is on.
function P.profiler()
    local api, metric = C_AddOnProfiler, Enum and Enum.AddOnProfilerMetric
    if not (api and metric and call(api.IsEnabled)) then return end
    local recent = call(api.GetAddOnMetric,"ForeverNexus",metric.RecentAverageTime)
    local peak = call(api.GetAddOnMetric,"ForeverNexus",metric.PeakTime)
    if type(recent)=="number" then return recent, type(peak)=="number" and peak or nil end
end
-- Work of the own functions, most expensive first: {area, calls, ms, longest}
function P.work()
    local out = {}
    for area,u in pairs(N.usage) do out[#out+1]={area,u.n,u.ms,u.top} end
    table.sort(out,function(a,b) if a[3]~=b[3] then return a[3]>b[3] end return a[1]<b[1] end)
    return out
end

-- Report -----------------------------------------------------------------
-- English on purpose, so everybody who reads an issue understands it.
function P.report()
    local out = {}
    local function add(...) out[#out+1]=string.format(...) end
    local version,build,_,interface = call(GetBuildInfo)
    add("Forever Nexus %s",N.version)
    add("Client %s (%s, %s), %s, language setting %s",tostring(version or "?"),tostring(build or "?"),tostring(interface or "?"),tostring(call(GetLocale) or "?"),N.cfg.language)
    local db = N.database
    add("Database %s, schema %d",db and (db.version or "?").." ("..tostring(db.date).." / "..tostring(db.pack)..")" or "not loaded",N.dataSchema)
    for _,p in ipairs(P.packs()) do add("  %s %s: %s",p.folder,p.version or "?",p.state) end
    add("Character: class %s, level %s, faction %s",tostring(N.player.token or "?"),tostring(N.player.level or "?"),tostring(N.player.faction or "?"))
    local on, off = {}, {}
    for _,m in ipairs(N.moduleOrder) do table.insert(N.enabled(m.key) and on or off,m.key) end
    add("Functions on: %s",table.concat(on,", "))
    add("Functions off: %s",#off>0 and table.concat(off,", ") or "none")
    local others = {}
    for _,a in ipairs(N.addons) do
        local state, folder = N.addonState(a.key)
        if state~="missing" then others[#others+1]=folder.." "..(meta(folder,"Version") or "?").." ("..state..(a.use and N.cfg.integrations[a.key]==false and ", switched off" or "")..")" end
    end
    add("Other add-ons: %s",#others>0 and table.concat(others,", ") or "none known")
    local changed = {}
    for key,v in pairs(N.defaults()) do
        if type(v)~="table" and N.cfg[key]~=v then changed[#changed+1]=key.."="..tostring(N.cfg[key]) end
    end
    table.sort(changed)
    add("Settings changed: %s",#changed>0 and table.concat(changed,", ") or "none")
    local seen, characters = 0, 0
    for _,b in pairs(N.account.books) do for _ in pairs(b.seen) do seen=seen+1 end end
    for _ in pairs(N.account.characters) do characters=characters+1 end
    add("Saved: %d characters, %d prices, read only %s",characters,seen,tostring(N.readOnly or false))
    local list, total = P.memory()
    if list then
        local parts = {}
        for i,v in ipairs(list) do parts[i]=string.format("%s %.1f",v[1]:gsub("ForeverNexus_?","").."",v[2]/1024) end
        add("Memory: %.1f MB (%s)",total/1024,table.concat(parts,", "):gsub("^ ","core "))
    end
    local recent, peak = P.profiler()
    if recent then add("Profiler: %.3f ms per frame, peak %.1f ms",recent,peak or 0) end
    for _,w in ipairs(P.work()) do add("  %s: %d calls, %.1f ms, longest %.1f ms",w[1],w[2],w[3],w[4]) end
    local errors = notes()
    add("Errors: %d",#errors)
    for _,e in ipairs(errors) do add("  %dx %s [%s] %s",tonumber(e.n) or 1,tostring(e.version or "?"),date and date("%Y-%m-%d",tonumber(e.at) or 0) or "",e.text) end
    return table.concat(out,"\n")
end

-- Resets -----------------------------------------------------------------
-- Settings of a function. cfg: keys of the profile, char: keys of the character. Collected data stays.
local parts = {
    map={cfg={"layers","waypoint"},after=function() N.map.focus=nil N.map.refresh() end},
    tooltips={cfg={"stockTip"}}, notify={cfg={"news"}},
    assistant={cfg={"start"},char={"hidden"}}, classes={char={"build","play"}}, ratings={char={"gearContent","gearFor"}},
    crafting={cfg={"subcraft"}}, economy={cfg={"price","watch"},after=function() N.economy.changed() end},
}
function P.reset(key)
    local part, fresh = parts[key] or {}, N.defaults()
    N.cfg.modules[key] = nil
    for _,k in ipairs(part.cfg or {}) do N.cfg[k]=fresh[k] end
    for _,k in ipairs(part.char or {}) do N.char[k]=(k=="hidden" or k=="play") and {} or nil end
    for field in pairs(N.cfg.filters) do
        local page = N.ui.pages[field:match("^(%a+)%.") or ""]
        if page and page.module==key then N.cfg.filters[field]=nil end
    end
    N.resetFilters()
    N.applyModules()
    if part.after then N.safe(part.after) end
    N.advisor.reset()
    N.gear.reset()
end
