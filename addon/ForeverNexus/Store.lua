local _, N = ...
local L = N.L
-- Record kinds: i item, n NPC or creature, o object, q quest, r recipe, d dungeon or raid, z zone,
-- t talent, a class ability, b talent build, g guide.
-- Rows are plain arrays (field order in data/manifest.json), relations are compact strings.
local packs = {
    {folder="ForeverNexus_Data", var="ForeverNexusData", kinds="ir"},
    {folder="ForeverNexus_World", var="ForeverNexusWorld", kinds="nodz"},
    {folder="ForeverNexus_Quests", var="ForeverNexusQuests", kinds="q"},
    {folder="ForeverNexus_Guides", var="ForeverNexusGuides", kinds="tabg"},
}
local packOf, moduleOf = {}, {i="items",r="recipes",n="npcs",o="npcs",z="map",d="dungeons",q="quests",t="classes",a="classes",b="classes",g="guides"}
for _,p in ipairs(packs) do for k in p.kinds:gmatch(".") do packOf[k]=p end end
N.kindModule = moduleOf
N.kindList = {"i","n","q","d","r","z","o","t","a","b","g"}
N.kindIndex = {}
for i,k in ipairs(N.kindList) do N.kindIndex[k]=i end
-- Column with the picture of a record. The other kinds use a symbol.
local picture = {i=9,t=11,a=8}
function N.picture(kind,row)
    local icon=row and picture[kind] and row[picture[kind]]
    return icon and icon>0 and icon or nil
end
local empty = {}

local function fold(value)
    return (value:lower():gsub("Ä","ä"):gsub("Ü","ü"):gsub("Ö","ö"):gsub("ẞ","ß"):gsub("ß","ss"))
end
N.fold = fold

-- Unpacking --------------------------------------------------------------
-- A pack holds texts of 80 records each: {first id, last id, Lua source}. A text is compiled when one of its records
-- is needed. That keeps loading short and saves the memory of everything that nobody looks at.
local compile = loadstring or load
local function open(db,kind,n)
    local chunk = db.chunks[kind][n]
    local source = chunk[3]
    if not source then return end
    chunk[3] = false
    db.left[kind] = db.left[kind]-1
    local fn, err = compile(source)
    if not fn then N.problem("packDamaged",kind.." "..chunk[1]..": "..tostring(err)) return end
    fn(db.rows[kind],db.rel[kind])
    if db.left[kind]==0 then setmetatable(db.rows[kind],nil) setmetatable(db.rel[kind],nil) end
    return true
end
local function finder(db,kind,field)
    return {__index=function(t,id)
        if type(id)~="number" then return end
        local list, low, high = db.chunks[kind], 1, #db.chunks[kind]
        while low<=high do
            local at = math.floor((low+high)/2)
            local chunk = list[at]
            if id<chunk[1] then high=at-1
            elseif id>chunk[2] then low=at+1
            else
                if chunk[3] then
                    open(db,kind,at)
                    return rawget(db[field][kind],id)
                end
                return
            end
        end
    end}
end
local function unpackNext(db,kind)
    if db.left[kind]==0 then return false end
    for n=db.next[kind],#db.chunks[kind] do
        if db.chunks[kind][n][3] then
            db.next[kind]=n+1
            open(db,kind,n)
            return true
        end
    end
    db.left[kind]=0
    return false
end
-- Sorted id lists and name tables arrive as text too and are read on first use.
local function numbers(text)
    local out, n = {}, 0
    for id in text:gmatch("%d+") do n=n+1 out[n]=tonumber(id) end
    return out
end
local function lazy(source,read)
    return setmetatable({},{source=source,__index=function(t,key)
        local text = source[key]
        if text==nil then return end
        local v = type(text)=="string" and read(text) or text
        source[key] = nil
        rawset(t,key,v)
        return v
    end})
end
-- Reads a long list in steps, for searches that spread over several frames. Nothing to do: nil.
local function reader(lists,key)
    local source = getmetatable(lists).source
    if rawget(lists,key) or type(source[key])~="string" then return end
    local out, n, more = {}, 0, source[key]:gmatch("%d+")
    return function()
        for _=1,2500 do
            local id = more()
            if not id then source[key]=nil rawset(lists,key,out) return true end
            n=n+1 out[n]=tonumber(id)
        end
    end
end
local function prepare(db)
    if db.rows then return end
    db.rows, db.rel, db.left, db.next = {}, {}, {}, {}
    for kind,list in pairs(db.chunks) do
        db.left[kind], db.next[kind] = #list, 1
        db.rows[kind] = setmetatable({},finder(db,kind,"rows"))
        db.rel[kind] = setmetatable({},finder(db,kind,"rel"))
        db.order[kind] = lazy(db.order[kind],numbers)
    end
    db.names = lazy(db.names,function(text) local fn=compile(text) return fn and fn() or {} end)
end

-- Loading ----------------------------------------------------------------
-- Zones and dungeons stay readable while the NPC module is off, so loading only depends on the pack.
function N.pack(kind)
    local p = packOf[kind]
    if not p then return end
    if p.db then return p.db end
    if not _G[p.var] and not N.combat() and not p.failed then
        local ok, err = N.call(C_AddOns and C_AddOns.LoadAddOn or LoadAddOn,p.folder)
        if not ok then
            N.debug(p.folder..": "..tostring(err or "load failed"))
            -- Retrying on every link would stall the interface. A new window opening tries again.
            p.failed = true
        end
    end
    local db = _G[p.var]
    if type(db)=="table" and db.ready then
        if db.schema~=N.dataSchema then
            -- Happens when the packages come from different releases.
            if not p.failed then N.problem("packVersion",p.folder) end
            p.failed = true
            return
        end
        prepare(db)
        p.db = db
        return db
    end
end
-- All records of a kind, for loops over everything. Inside a background job the work spreads over frames.
function N.whole(kind)
    local db = N.pack(kind)
    if not db then return end
    while unpackNext(db,kind) do N.pause() end
    return db
end
-- Unpacks for at most the given time. True when nothing is left.
function N.warm(kind,milliseconds)
    local db = N.pack(kind)
    local start = debugprofilestop and debugprofilestop()
    while db and unpackNext(db,kind) do
        if start and debugprofilestop()-start>milliseconds then return db.left[kind]==0 end
    end
    return true
end
function N.retry() for _,p in ipairs(packs) do p.failed=nil end end
function N.loaded(kind) return packOf[kind].db end
function N.row(kind,id)
    local db = N.pack(kind)
    return db and db.rows[kind][id]
end
function N.rel(kind,id)
    local db = N.pack(kind)
    return db and db.rel[kind][id] or empty
end
-- Lookup without loading anything. Used by tooltips and map pins.
function N.peek(kind,id)
    local db = packOf[kind].db
    return db and db.rows[kind][id]
end

-- Parsing ----------------------------------------------------------------
-- "n54,q12" or "i25:3:49::p;i30:1:2" -> kind, id, first extra cells
function N.links(text)
    local nextToken = (text or ""):gmatch("[^,;]+")
    return function()
        local token = nextToken()
        if not token then return end
        local kind,id,rest = token:match("^(%l)(%d+):?(.*)$")
        return token,kind,tonumber(id),rest
    end
end
function N.cells(text)
    local out, n = {}, 0
    for cell in ((text or "")..":"):gmatch("([^:]*):") do
        n=n+1
        if cell~="" then out[n]=tonumber(cell) or cell end
    end
    return out
end
function N.count(text)
    if not text then return 0 end
    local _,n = text:gsub("[,;]","")
    return n+1
end
-- "1429*8=473,360,..." -> list of {map, x, y, seen} with fractions of the map
function N.spots(text)
    local out = {}
    for ui,seen,cells in (text or ""):gmatch("(%d+)%*?(%d*)=([%d,]+)") do
        local known, n = tonumber(seen) or 0, 0
        for x,y in cells:gmatch("(%d+),(%d+)") do
            n=n+1
            out[#out+1]={tonumber(ui),tonumber(x)/1000,tonumber(y)/1000,n<=known}
        end
    end
    return out
end

-- Names ------------------------------------------------------------------
function N.title(row)
    if N.german() then return row[2] or (row[1].." [EN]") end
    return row[1]
end
-- The German client knows names that the sources lack. They are only added to the copy in memory.
local ask = {i=function(id) return C_Item and C_Item.GetItemNameByID,id end, q=function(id) return C_QuestLog and C_QuestLog.GetTitleForQuestID,id end}
function N.localize(kind,id,row)
    if row and not row[2] and ask[kind] and GetLocale and GetLocale()=="deDE" then
        local text = N.call(ask[kind](id))
        if type(text)=="string" and text~="" and not text:find("|",1,true) then row[2]=text end
    end
    return row
end
function N.name(kind,id)
    local row = N.localize(kind,id,N.row(kind,id))
    return row and N.title(row) or ("#"..id)
end
local tablePack = {skill="i",set="i",faction="i",spell="n",sort="q"}
-- {English, German, school, cast time in ms, effect letters}
function N.spellInfo(id)
    local db = N.pack("n")
    return db and db.names.spell[id]
end
-- Date since which no source names the record any more
function N.stale(kind,id)
    local db = N.pack(kind)
    return db and db.stale and db.stale[kind..id]
end
-- Blizzard changes that make older numbers of a record doubtful: {{date, text}, ...}
function N.hotfixes(kind,id)
    local out, db = {}, N.loaded("n")
    for _,f in pairs(db and db.hotfix or empty) do
        for _,k,i in N.links(f[3]) do if k==kind and i==id then out[#out+1]=f end end
    end
    table.sort(out,function(a,b) return a[1]<b[1] end)
    return out
end
-- Skill a recipe needs. Some records carry a 1 although the recipe only turns yellow at 200 or 300.
-- Such a value cannot be right, so the yellow mark counts. The second result says that it was replaced.
function N.learnAt(r)
    if r[4] and r[5] and r[5]-r[4]>=80 then return r[5],true end
    return r[4],false
end
function N.term(group,id)
    local db = N.pack(tablePack[group])
    local v = db and db.names[group] and db.names[group][id]
    if group=="spell" then
        local live = N.call(C_Spell and C_Spell.GetSpellName,id)
        if type(live)=="string" and live~="" then return live end
    end
    if not v then return "#"..id end
    return N.german() and v[2] or v[1] or v[2] or ("#"..id)
end

local function fallback(v,id)
    if type(v)~="string" or v=="" then return "#"..tostring(id or "?") end
    return v
end
local creature = {"beast","dragonkin","demon","elemental","giant","undead","humanoid","critter","mechanical"}
local labels = {
    side=function(v) return L(v==1 and "alliance" or v==2 and "horde" or v=="A" and "alliance" or v=="H" and "horde" or "both") end,
    rank=function(v) return L("rank"..v) end,
    ctype=function(v) return creature[v] and L(creature[v]) or "#"..v end,
    zone=function(v) return N.name("z",v) end,
    skill=function(v) return N.term("skill",v) end,
    category=function(v) return N.term("sort",v) end,
    continent=function(v) return N.name("z",v) end,
    tree=function(v) return N.talents.treeName(v) end,
}
-- Several pages offer the same filter under their own key.
local alias = {qclass="class",gclass="class",qzone="zone",qside="side",qevidence="evidence",dslot="slot",dquality="quality"}
N.filterName = setmetatable({stock="offer",learn="ability"},{__index=function(_,key) return alias[key] or key end})
function N.label(key,id)
    key=alias[key] or key
    if id==nil then return L("all") end
    local api = C_Item or {}
    if key=="quality" then return fallback(_G["ITEM_QUALITY"..id.."_DESC"],id) end
    if key=="type" then return fallback(N.call(api.GetItemClassInfo,id),id) end
    if key=="slot" then return fallback(N.call(api.GetItemInventorySlotInfo,id),id) end
    if key=="armor" or key=="weapon" then
        return fallback(N.call(api.GetItemSubClassInfo,key=="armor" and 4 or 2,id),id)
    end
    if key=="class" or key=="race" then
        local info = C_CreatureInfo and N.call(key=="class" and C_CreatureInfo.GetClassInfo or C_CreatureInfo.GetRaceInfo,id)
        return fallback(type(info)=="table" and (N.is("string",info.className) or N.is("string",info.raceName)),id)
    end
    if labels[key] then return labels[key](id) end
    return L(key.."_"..tostring(id))
end

-- Filters ----------------------------------------------------------------
-- Each entry: test(id, row, rel, value). Pages choose which ones they offer.
local itemColumn = {type=6,quality=3,slot=8}
local F = {}
N.tests = F
for key,col in pairs(itemColumn) do F[key]=function(_,r,_,v) return r[col]==v end end
F.armor=function(_,r,_,v) return r[6]==4 and r[7]==v end
F.weapon=function(_,r,_,v) return r[6]==2 and r[7]==v end
F.class=function(_,r,_,v) return N.allowed(r[10],v) end
F.source=function(_,_,l,v) return l[v]~=nil end
F.craft=function(_,_,l,v) return (l.c~=nil)==(v=="yes") end
F.wearable=function(i,r,_,v) return N.wear(i,r,v=="check") end
-- NPCs
F.rank=function(_,r,_,v) return (r[7] or 0)==v end
F.ctype=function(_,r,_,v) return r[8]==v end
F.side=function(_,r,_,v) return r[9]~=nil and r[9]:find(v,1,true)~=nil end
F.role=function(_,r,l,v)
    if v=="boss" then return l["in"]~=nil and l.boss~=nil or r[7]==3 end
    if v=="hostile" then return r[9]==nil end
    return r[10]~=nil and r[10]:find(v,1,true)~=nil
end
F.zone=function(_,_,l,v) return l.pos~=nil and (";"..l.pos):find(";"..v.."[%*=]")~=nil end
F.evidence=function(_,r,_,v) return r[11]==v end
F.stock=function(_,r,l,v)
    if v=="reputation" then return r[14]~=nil end
    if v=="limited" then return l.sells~=nil and l.sells:find("i%d+:%d*:%d*:%d+")~=nil end
    return l.sells~=nil and l.sells:find(":o",1,true)~=nil
end
-- Quests
F.qside=function(_,r,_,v) return r[5]==nil or r[5]==v end
F.qzone=function(i,r,_,v)
    if r[8]==v then return true end
    local list=N.rel("z",v).q
    if not list then return false end
    if N.zoneSetFor~=v then
        N.zoneSetFor, N.zoneSet = v, {}
        for _,_,q in N.links(list) do N.zoneSet[q]=true end
    end
    return N.zoneSet[i]==true
end
F.category=function(_,r,_,v) return r[9]==v end
F.qclass=function(_,r,_,v) return r[7]~=nil and N.allowed(r[7],v)==true end
F.qevidence=function(_,r,_,v) return r[11]==v end
F.status=function(i,_,_,v)
    if v=="available" then return N.questState(i)=="open" and N.questBlock(i)==true end
    local s=N.questState(i)
    return s==v or v=="active" and s=="ready"
end
F.kindof=function(_,r,l,v)
    if v=="chain" then return l.any~=nil or l.all~=nil or l.follow~=nil end
    if v=="dungeon" then return l["in"]~=nil end
    if v=="reward" then return l.reward~=nil end
    return r[10]~=nil and r[10]:find(v,1,true)~=nil
end
-- Recipes
F.skill=function(_,r,_,v) return r[3]==v end
F.known=function(i,r,_,v)
    local k=N.recipeKnown(i)
    if v=="known" then return k==true end
    if v=="unknown" then return k~=true end
    if v=="twinks" then return N.craft.maker(i)~=nil and k~=true end
    local rank=N.player.skills[r[3]]
    return k~=true and rank~=nil and r[4]~=nil and N.learnAt(r)<=rank
end
F.taught=function(_,_,l,v)
    if v=="book" then return l.books~=nil elseif v=="trainer" then return l.trainers~=nil end
    return l.books==nil and l.trainers==nil
end
-- Dungeons. Slot and quality look through the boss loot lists.
F.size=function(_,r,_,v) return (r[3]==1)==(v=="raid") end
local function bossLoot(id,test)
    local l=N.rel("d",id)
    for i in (l.bosses or ""):gmatch("i(%d+)") do
        local r=N.row("i",tonumber(i))
        if r and test(r) then return true end
    end
    return false
end
F.dslot=function(i,_,_,v) return bossLoot(i,function(r) return r[8]==v end) end
F.dquality=function(i,_,_,v) return bossLoot(i,function(r) return r[3]==v end) end
F.continent=function(_,r,_,v) return r[3]==v end
-- Classes and guides. Trainer spells belong to a skill line, lines belong to a talent tree.
local lines = {[26]=11,[256]=12,[257]=13,[594]=21,[267]=22,[184]=23,[50]=31,[163]=32,[51]=33,[253]=41,[38]=42,[39]=43,[613]=51,[56]=52,[78]=53,
    [375]=71,[373]=72,[374]=73,[237]=81,[8]=82,[6]=83,[355]=91,[354]=92,[593]=93,[574]=111,[134]=112,[573]=113}
N.lineTree = lines
F.gclass=function(_,r,_,v,kind) return r[kind=="g" and 4 or 3]==v end
F.tree=function(_,r,_,v,kind) return (kind=="a" and lines[r[4]] or kind~="a" and r[4])==v end
F.form=function(_,_,_,v,kind) return kind==v end
F.group=function(_,r,_,v) return r[3]==v end
F.learn=function(i,r,_,v,kind)
    if kind~="a" then return false end
    for _,rank in ipairs(N.talents.ranks(i)) do
        if v=="known" and rank.known then return true end
        if v=="learnable" and rank.known==false and r[3]==N.player.classID and rank.level<=(N.player.level or 1) then return true end
        if v=="later" and rank.level>(N.player.level or 1) then return true end
    end
    return false
end
-- Mixed lists
F.mixed=function(kind,id,row,rel,v)
    if v=="vendor" then return kind=="n" and rel.sells~=nil end
    if v=="boss" then return kind=="n" and rel["in"]~=nil and rel.boss~=nil end
    if v=="material" then return kind=="i" and rel.u~=nil end
    return kind==v
end

-- Minimum and maximum ranges as {column for minimum, column for maximum}
N.spans = {i={level={4,4},ilvl={5,5}}, n={level={5,6}}, q={level={3,3}}, r={rank={4,4}}, d={level={4,5}}, z={level={5,6}}, a={level={5,5}}}

-- Searching --------------------------------------------------------------
-- Results are single numbers (id * 20 + kind index), so long lists stay cheap.
function N.code(kind,id) return id*20+N.kindIndex[kind] end
function N.decode(code)
    local k=code%20
    return N.kindList[k], (code-k)/20
end
function N.token(kind,id) return kind..id end
function N.favorite(kind,id) return N.char.favorites[kind..id]==true end
function N.toggleFavorite(kind,id)
    local fav = N.char.favorites
    fav[kind..id] = not fav[kind..id] or nil
end

local keys = {}
for _,k in ipairs(N.kindList) do keys[k]={} end
function N.forget(kind)
    for k in pairs(keys) do if not kind or k==kind then keys[k]={} end end
end
local function text(kind,i,r)
    local cache=keys[kind]
    local s=cache[i]
    if not s then
        s=fold(r[1].."\n"..(r[2] or ""))
        if kind=="n" and r[3] then s=s.."\n"..fold(r[3].."\n"..(r[4] or "")) end
        cache[i]=s
    end
    return s
end

local function span(r,limits,f)
    for name,col in pairs(limits) do
        local low,high=f[name.."Min"],f[name.."Max"]
        if low and (not r[col[2]] or r[col[2]]<low) or high and (not r[col[1]] or r[col[1]]>high) then return false end
    end
    return true
end

-- page: {kinds=, filters=, base=}. Returns a step function that yields a result list when done.
function N.query(q,page,f,favorites)
    q = fold(q:match("^%s*(.-)%s*$"))
    local id = tonumber(q:match("^#?(%d+)$"))
    local sources, tests = {}, {}
    for key in pairs(f) do
        if F[key] and key~="mixed" then tests[#tests+1]=key end
    end
    local wanted
    if favorites then
        wanted={}
        for token in pairs(N.char.favorites) do wanted[token:sub(1,1)]=true end
    end
    for _,kind in ipairs(page.kinds) do
        local db = (not wanted or wanted[kind]) and N.enabled(moduleOf[kind]) and N.pack(kind)
        if db then
            local order = f.sort or page.sort or "name"
            if order=="name" then order = N.german() and "de" or "en" end
            local list
            if favorites then
                list={}
                for token in pairs(N.char.favorites) do
                    local k,n=token:match("^(%l)(%d+)$")
                    if k==kind and db.rows[kind][tonumber(n)] then list[#list+1]=tonumber(n) end
                end
                local rows=db.rows[kind]
                table.sort(list,function(a,b) return N.title(rows[a])<N.title(rows[b]) end)
            elseif id then list = db.rows[kind][id] and {id} or {} end
            -- Reading a sorted list takes a few milliseconds, so it waits for its turn.
            sources[#sources+1]={cold=not list,kind=kind,list=list or {},order=order,orders=db.order[kind],rows=db.rows[kind],rel=db.rel[kind],limits=N.spans[kind] or empty}
        end
    end
    local exact, first, rest = {}, {}, {}
    local source, cursor, seen = 1, 1, 0
    local mixed = #page.kinds>1
    local function finish()
        for _,part in ipairs({first,rest}) do for _,code in ipairs(part) do exact[#exact+1]=code end end
        return exact
    end
    return function()
        local start = debugprofilestop and debugprofilestop()
        for _=1,900 do
            local s=sources[source]
            while s and not s.cold and cursor>#s.list do source,cursor=source+1,1 s=sources[source] end
            if not s then return finish() end
            if s.cold then
                -- The first search over a kind unpacks it in small steps.
                if not N.warm(s.kind,2) then return end
                s.reader = s.reader or reader(s.orders,s.order)
                if s.reader and not s.reader() then return end
                s.list,s.cold = s.orders[s.order] or s.orders.id,nil
                if start and debugprofilestop()-start>1.8 then return end
            end
            local i = s.list[f.reverse and (#s.list-cursor+1) or cursor]
            cursor, seen = cursor+1, seen+1
            local r, l = s.rows[i], s.rel[i] or empty
            local ok = true
            local where
            if not id and q~="" then
                where = text(s.kind,i,r):find(q,1,true)
                ok = where~=nil
            end
            if ok and page.base then ok = page.base(i,r,l) and true or false end
            if ok and next(s.limits) then ok = span(r,s.limits,f) end
            if ok and f.mixed then ok = F.mixed(s.kind,i,r,l,f.mixed) end
            if ok then
                for _,key in ipairs(tests) do
                    if not F[key](i,r,l,f[key],s.kind) then ok=false break end
                end
            end
            if ok then
                local code = i*20+N.kindIndex[s.kind]
                if where and mixed then
                    -- Exact names first, then names that start with the text
                    local own=text(s.kind,i,r)
                    if own==q or own:find(q.."\n",1,true)==1 or own:sub(-#q-1)=="\n"..q then exact[#exact+1]=code
                    elseif where==1 or own:sub(where-1,where-1)=="\n" then first[#first+1]=code
                    else rest[#rest+1]=code end
                else rest[#rest+1]=code end
            end
            if start and seen%64==0 and debugprofilestop()-start>1.8 then break end
        end
    end
end

-- Filter menus: fixed lists or values that occur in the data.
local fixed = {
    source={"d","b","v","q","c","w","l"},craft={"yes","none"},wearable={"possible","check"},
    rank={0,1,4,2,3},ctype={1,2,3,4,5,6,7,8,9},side={"A","H"},role={"v","r","t","f","i","b","a","s","q","boss","hostile"},
    evidence={"o","d"},qevidence={"o","d"},stock={"confirmed","limited","reputation"},
    qside={1,2},status={"available","active","ready","done","open"},kindof={"chain","dungeon","reward","p","e"},
    known={"known","learnable","unknown","twinks"},taught={"trainer","book","none"},size={"dungeon","raid"},continent={1414,1415,947},
    mixed={"i","n","vendor","boss","q","d","r","material","z","o","t","a","b","g"},
    form={"b","t","a"},learn={"learnable","known","later"},group={"class","role","level","raid","stats","profession","gold"},
}
local cached = {}
function N.choices(key)
    local result={}
    if fixed[key] then for _,v in ipairs(fixed[key]) do result[#result+1]=v end return result end
    if key=="tree" or key=="gclass" then
        local d=N.pack("t")
        for class in pairs(d and d.classes or empty) do
            if key=="gclass" then result[#result+1]=class
            else for n=1,3 do result[#result+1]=class*10+n end end
        end
        local own=N.player.classID
        table.sort(result,function(a,b)
            local x,y=(key=="tree" and math.floor(a/10) or a)==own,(key=="tree" and math.floor(b/10) or b)==own
            if x~=y then return x end
            return a<b
        end)
        return result
    end
    if key=="class" or key=="qclass" then
        for i=1,32 do
            if N.call(C_CreatureInfo and C_CreatureInfo.GetClassInfo,i) then result[#result+1]=i end
        end
        if #result==0 and N.player.classID then result[1]=N.player.classID end
        return result
    end
    if key=="zone" or key=="qzone" then
        local db=N.pack("z")
        for _,i in ipairs(db and db.order.z[N.german() and "de" or "en"] or empty) do
            if db.rows.z[i][4]==3 and (key=="zone" or db.rel.z[i] and db.rel.z[i].q) then result[#result+1]=i end
        end
        return result
    end
    if cached[key] then return cached[key] end
    local kind,column=unpack(({type={"i",6},quality={"i",3},slot={"i",8},armor={"i",7},weapon={"i",7},
        dslot={"i",8},dquality={"i",3},skill={"r",3},category={"q",9}})[key])
    local db, found = N.pack(kind), {}
    if not db then return result end
    N.whole(kind)
    for _,r in pairs(db.rows[kind]) do
        if r[column] and (key~="weapon" or r[6]==2) and (key~="armor" or r[6]==4) then found[r[column]]=true end
    end
    for v in pairs(found) do result[#result+1]=v end
    table.sort(result)
    cached[key]=result
    return result
end

-- Loot -------------------------------------------------------------------
-- hits, tries, profession, origin -> percent and the certainty class of the number
function N.rate(cell)
    if not cell[1] or not cell[2] then return nil,"unknown" end
    return 100*cell[1]/cell[2], cell[2]>=100 and "measured" or "estimated"
end
function N.dropKind(row,rel,cell)
    if row and row[6]==12 then return "dropQuest" end
    if cell[1] and cell[1]==cell[2] and cell[2]>=20 then return "dropAlways" end
    if rel and rel.w then return "dropWorld" end
    return "dropRandom"
end

-- Farm suggestions need at least 20 looted sources and a known position.
function N.farm(id)
    local best={}
    for _,kind,src,rest in N.links(N.rel("i",id).d) do
        local cell=N.cells(rest)
        if (kind=="n" or kind=="o") and not cell[3] and cell[2]>=20 then
            local pos=N.rel(kind,src).pos
            if pos then best[#best+1]={kind=kind,id=src,rate=cell[1]/cell[2],tries=cell[2],spots=N.spots(pos)} end
        end
    end
    table.sort(best,function(a,b) return a.rate>b.rate or a.rate==b.rate and a.id<b.id end)
    for i=#best,4,-1 do best[i]=nil end
    return best
end

-- Quest chains: follow the first prerequisite back, then successors forward while the path is unambiguous.
function N.chain(id)
    local path, seen = {id}, {[id]=true}
    local function first(text) for _,_,q in N.links(text) do if not seen[q] then return q end end end
    local at=id
    while #path<40 do
        local rel=N.rel("q",at)
        at=first(rel.any) or first(rel.all)
        if not at then break end
        seen[at]=true
        table.insert(path,1,at)
    end
    at=id
    while #path<60 do
        local rel=N.rel("q",at)
        if N.count(rel.follow)~=1 then break end
        at=first(rel.follow)
        if not at then break end
        seen[at]=true
        path[#path+1]=at
    end
    return path
end

-- Best known position: own map first, then observed spots.
function N.place(kind,id)
    local spots
    if kind=="q" then
        local rel=N.rel("q",id)
        for _,k,i in N.links(rel.start) do
            if k~="i" then
                spots=N.spots(N.rel(k,i).pos)
                if spots[1] then break end
            end
        end
        if not (spots and spots[1]) then spots=N.spots(rel.pos) end
    elseif kind=="n" and not N.rel("n",id).pos and N.rel("n",id)["in"] then
        local inside=N.rel("n",id)["in"]:match("d(%d+)")
        spots=N.spots(N.rel("d",tonumber(inside)).pos)
    else spots=N.spots(N.rel(kind,id).pos) end
    if not spots or not spots[1] then return end
    local here=N.call(C_Map and C_Map.GetBestMapForUnit,"player")
    for _,s in ipairs(spots) do if s[1]==here then return s,spots end end
    return spots[1],spots
end
function N.where(kind,id)
    local s=N.place(kind,id)
    if s then return N.name("z",s[1]).."  "..string.format("%.1f, %.1f",s[2]*100,s[3]*100) end
end
