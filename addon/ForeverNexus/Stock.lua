local _, N = ...
N.area = "characters"
local L, call = N.L, N.call
-- What the characters of this account own: bags, bank, mail, gold, professions and learned recipes.
-- Bank and mail are only read while they are open. A closed bank never clears what was saved.
local K = {own={bags={},bank={},mail={}}}
N.stock = K
K.places = {"bags","bank","mail"}
local professions = {[164]=true,[165]=true,[171]=true,[197]=true,[202]=true,[333]=true,[182]=true,[186]=true,[393]=true,[185]=true,[129]=true,[356]=true}
K.professions = professions
local DAY = 86400

function N.now()
    local v = call(GetServerTime) or call(time)
    return type(v)=="number" and v or 0
end
-- "today", "3 days ago" for a saved time
function N.ago(at)
    if type(at)~="number" or at<=0 then return L("never") end
    local gone = math.max(0,N.now()-at)
    if gone<3600 then return L("justNow") end
    if gone<DAY then return string.format(L("hoursAgo"),math.floor(gone/3600)) end
    return string.format(L("daysAgo"),math.floor(gone/DAY))
end
local function any() return N.enabled("characters") or N.enabled("crafting") or N.enabled("economy") end
local function entry() return N.enabled("characters") and not N.readOnly and N.account and N.remember() or nil end

-- Reading ----------------------------------------------------------------
-- Adds the content of one bag. nil means the client does not answer completely yet.
local function read(bag,items)
    local api = C_Container
    local size = api and call(api.GetContainerNumSlots,bag)
    -- Without a slot for a reagent bag the client may not answer for it at all.
    if size==nil and bag==5 then size=0 end
    if type(size)~="number" or size>200 then return end
    local free = 0
    for slot=1,size do
        local info = call(api.GetContainerItemInfo,bag,slot)
        local id = type(info)=="table" and N.is("number",info.itemID)
        if id then items[id]=(items[id] or 0)+(N.is("number",info.stackCount) or 1)
        elseif call(api.HasContainerItem,bag,slot) then return
        else free=free+1 end
    end
    return size, free
end
local function readAll(list)
    local items, slots, free = {}, 0, 0
    for _,bag in ipairs(list) do
        local a,b = read(bag,items)
        if not a then return end
        slots, free = slots+a, free+b
    end
    return items, slots, free
end
local function put(place,items)
    K.own[place] = items
    local e = entry()
    if e then
        e.stock = e.stock or {}
        e.stock[place] = {t=N.now(),items=N.copy(items)}
    end
    return e
end
local function changed()
    K.stamp = (K.stamp or 0)+1
    if N.advisor then N.advisor.reset() end
    local view = N.ui and N.ui.views[N.ui.page or ""]
    if view and view.stock and view.frame and view.frame:IsVisible() then view.refresh() end
end

local tries = 0
function K.bags()
    if not any() then return end
    if N.combat() then K.waiting=true return end
    local items, slots, free = readAll({0,1,2,3,4,5})
    if not items or slots==0 then
        -- Right after login the bags may still be loading.
        tries = tries+1
        if tries<6 then N.soon("bags",2,K.bags) end
        return
    end
    tries = 0
    if not K.start then K.save() end
    K.slots, K.free = slots, free
    local e = put("bags",items)
    if e then e.slots, e.free = slots, free end
    changed()
end
-- Bank tabs of this character (0) and of the account (2). Both are only visible at a bank.
function K.bank()
    if not K.atBank or not any() or N.combat() then return end
    local api = C_Bank
    local function tabs(kind,first)
        if api and api.CanViewBank and not call(api.CanViewBank,kind) then return end
        local list = api and call(api.FetchPurchasedBankTabIDs,kind)
        if type(list)=="table" then return #list>0 and list or nil end
        if first then list={} for i=0,8 do list[i+1]=first+i end return list end
    end
    local own = tabs(0,6)
    local items, slots = nil, 0
    if own then items,slots = readAll(own) end
    if items and slots>0 then put("bank",items) end
    local shared = tabs(2)
    if shared then items,slots = readAll(shared) else items=nil end
    if items and slots>0 and N.enabled("characters") and not N.readOnly then
        local money = call(api.FetchDepositedMoney,2)
        N.account.vault = {t=N.now(),items=items,money=type(money)=="number" and money or nil,by=N.player.name}
    end
    changed()
end
-- Mail with cash on delivery does not belong to the character yet.
function K.mail()
    if not K.atMail or not any() or N.combat() then return end
    local shown, total = call(GetInboxNumItems)
    if type(shown)~="number" or shown>1000 then return end
    local items, money, first, count = {}, 0, nil, 0
    for i=1,shown do
        local _,_,_,_,gold,cod,days,n = call(GetInboxHeaderInfo,i)
        local value = false
        gold, cod, n = N.is("number",gold), N.is("number",cod), N.is("number",n)
        if (cod or 0)==0 then
            if (gold or 0)>0 then money=money+gold value=true end
            for a=1,(n or 0)>0 and 16 or 0 do
                local _,id,_,have = call(GetInboxItem,i,a)
                if type(id)=="number" then items[id]=(items[id] or 0)+(N.is("number",have) or 1) value=true end
            end
        end
        if value then
            count = count+1
            if type(days)=="number" then first=math.min(first or days,days) end
        end
    end
    local e = put("mail",items)
    if e then
        local m = e.stock.mail
        m.money, m.count = money>0 and money or nil, count
        m.expires = first and N.now()+math.floor(first*DAY) or nil
        m.more = type(total)=="number" and total>shown and total-shown or nil
    end
    changed()
end

-- Level, gold, professions. Cheap, so it runs at login, on changes and once at logout.
function K.save()
    local e, p = entry(), N.player
    if not e or not p.name then return end
    e.realm, e.side, e.classID, e.race, e.seen = p.realm, p.side, p.classID, p.race, N.now()
    e.className = p.class
    local money = call(GetMoney)
    if type(money)=="number" and not N.secret(money) then
        K.start = K.start or money
        e.money = money
        e.gold = type(e.gold)=="table" and e.gold or {}
        local today = math.floor(N.now()/DAY)
        e.gold[today] = money
        for day in pairs(e.gold) do if type(day)~="number" or day<today-40 then e.gold[day]=nil end end
    end
    local xp, most, rest = call(UnitXP,"player"), call(UnitXPMax,"player"), call(GetXPExhaustion)
    e.xp = type(xp)=="number" and type(most)=="number" and most>0 and math.floor(1000*xp/most+.5)/1000 or nil
    e.rest = type(rest)=="number" and type(most)=="number" and most>0 and math.floor(1000*rest/most+.5)/1000 or nil
    local ilvl = call(GetAverageItemLevel)
    e.ilvl = type(ilvl)=="number" and ilvl>0 and math.floor(ilvl*10+.5)/10 or nil
    e.skills, e.caps = {}, {}
    for id,rank in pairs(p.skills) do if professions[id] then e.skills[id]=rank e.caps[id]=p.caps and p.caps[id] or nil end end
    e.gear = {}
    for slot,link in pairs(p.gear) do
        local id = type(link)=="number" and link or type(link)=="string" and tonumber(link:match("item:(%d+)"))
        if id then e.gear[slot]=id end
    end
    local known = {}
    for id,on in pairs(N.char.recipes) do if on and type(id)=="number" then known[#known+1]=id end end
    table.sort(known)
    e.recipes = #known>0 and table.concat(known,",") or nil
    K.sets = nil
end

-- Other characters -------------------------------------------------------
-- Goods and gold can only move between characters of the same realm and faction.
function K.reach(e) return e.realm==N.player.realm and e.side==N.player.side and e.side~=nil end
-- Characters with saved data: {key, data, own, reach}, own character first
function K.list()
    local out, own = {}, N.characterKey()
    if not N.enabled("characters") then return out end
    for key,e in pairs(N.account.characters) do
        if e.seen then out[#out+1]={key=key,data=e,own=key==own,reach=K.reach(e)} end
    end
    table.sort(out,function(a,b)
        if a.own~=b.own then return a.own end
        if a.reach~=b.reach then return a.reach end
        if (a.data.level or 0)~=(b.data.level or 0) then return (a.data.level or 0)>(b.data.level or 0) end
        return a.key<b.key
    end)
    return out
end
-- Twinks the current character can trade with by mail
function K.friends()
    local out = {}
    for _,c in ipairs(K.list()) do if c.reach and not c.own then out[#out+1]=c end end
    return out
end
function K.knows(c,recipe)
    K.sets = K.sets or {}
    local set = K.sets[c.key]
    if not set then
        set = {}
        for id in (type(c.data.recipes)=="string" and c.data.recipes or ""):gmatch("%d+") do set[tonumber(id)]=true end
        K.sets[c.key]=set
    end
    return set[recipe]==true
end
local function held(e,id)
    local n, where = 0, {}
    for _,place in ipairs(K.places) do
        local p = e.stock and e.stock[place]
        local have = p and p.items and p.items[id]
        if have then n=n+have where[#where+1]={place,have} end
    end
    return n, where
end
function K.vault(id)
    local v = N.enabled("characters") and N.account.vault
    return v and v.items[id] or 0
end
-- own: bags, bank, mail of this character. vault: account bank. others: {name, class, n, where}
function K.count(id)
    local out = {bags=K.own.bags[id] or 0,bank=K.own.bank[id] or 0,mail=K.own.mail[id] or 0,vault=K.vault(id),others={},away=0}
    out.own = out.bags+out.bank+out.mail
    for _,c in ipairs(K.list()) do
        if not c.own then
            local n,where = held(c.data,id)
            if n>0 then
                out.others[#out.others+1]={key=c.key,name=c.data.name or c.key,class=c.data.class,n=n,where=where,reach=c.reach}
                if c.reach then out.away=out.away+n end
            end
        end
    end
    out.total = out.own+out.vault+out.away
    return out
end
function K.where(list)
    local out = {}
    for i,v in ipairs(list) do out[i]=L("place_"..v[1]).." "..v[2] end
    return table.concat(out,", ")
end
-- One line for tooltips. Reads plain tables only.
function K.line(id)
    local c = K.count(id)
    if c.total==0 then return end
    local out = {}
    for _,place in ipairs(K.places) do if c[place]>0 then out[#out+1]=L("place_"..place).." "..c[place] end end
    if c.vault>0 then out[#out+1]=L("place_vault").." "..c.vault end
    for i,o in ipairs(c.others) do
        if o.reach then
            if #out>=6 then out[#out+1]="…" break end
            out[#out+1]=o.name.." "..o.n
        end
    end
    return table.concat(out,"  ·  ")
end
-- Every item of the account whose name contains the text: {id, count table}
function K.find(text,limit)
    text = N.fold((text or ""):match("^%s*(.-)%s*$"))
    local ids, out = {}, {}
    local function collect(items) for id in pairs(items or {}) do ids[id]=true end end
    for _,c in ipairs(K.list()) do for _,p in ipairs(K.places) do collect(c.data.stock and c.data.stock[p] and c.data.stock[p].items) end end
    for _,p in ipairs(K.places) do collect(K.own[p]) end
    if N.enabled("characters") and N.account.vault then collect(N.account.vault.items) end
    for id in pairs(ids) do
        local r = N.row("i",id)
        if text=="" or tostring(id)==text or r and N.fold(r[1].."\n"..(r[2] or "")):find(text,1,true) then out[#out+1]=id end
    end
    K.sort(out)
    local total = #out
    for i=#out,(limit or 60)+1,-1 do out[i]=nil end
    return out, total
end
-- Best quality first, then by name
function K.sort(list)
    table.sort(list,function(a,b)
        local x,y = N.row("i",a),N.row("i",b)
        if (x~=nil)~=(y~=nil) then return x~=nil end
        if x then
            if (x[3] or 0)~=(y[3] or 0) then return (x[3] or 0)>(y[3] or 0) end
            local s,t = N.title(x),N.title(y)
            if s~=t then return s<t end
        end
        return a<b
    end)
    return list
end
-- Gold of all reachable characters and its change over a number of days
function K.gold(days)
    local now, before, known = 0, 0, false
    local day = days and math.floor(N.now()/DAY)-days
    for _,c in ipairs(K.list()) do
        if c.reach and c.data.money then
            now = now+c.data.money
            local best
            for d in pairs(day and c.data.gold or {}) do if d<=day and (not best or d>best) then best=d end end
            before = before+(best and c.data.gold[best] or c.data.money)
            known = known or best~=nil
        end
    end
    return now, known and now-before or nil
end
function K.forget(key)
    local e = N.account.characters[key]
    if not e or key==N.characterKey() then return end
    if e.settings then
        N.account.characters[key]={name=e.name,class=e.class,level=e.level,settings=e.settings}
    else N.account.characters[key]=nil end
    K.sets = nil
    changed()
end

-- Events -----------------------------------------------------------------
-- The last known bank and mail of this character return after a login.
function K.restore()
    local e = N.enabled("characters") and N.account.characters[N.characterKey() or ""]
    for _,place in ipairs({"bank","mail"}) do
        local p = e and type(e.stock)=="table" and e.stock[place]
        K.own[place] = p and type(p.items)=="table" and N.copy(p.items) or K.own[place]
    end
    K.save()
    N.soon("bags",1,K.bags)
end
N.on("BAG_UPDATE_DELAYED",function() N.soon("bags",1,K.bags) if K.atBank then N.soon("bank",1,K.bank) end end)
N.on("PLAYER_MONEY",function() N.soon("money",1,function() K.save() changed() end) end)
N.on("PLAYER_REGEN_ENABLED",function() if K.waiting then K.waiting=nil N.soon("bags",1,K.bags) end end)
N.on("BANKFRAME_OPENED",function() K.atBank=true N.soon("bank",.5,K.bank) end)
N.on("PLAYERBANKSLOTS_CHANGED",function() if K.atBank then N.soon("bank",1,K.bank) end end)
N.on("BANKFRAME_CLOSED",function() K.atBank=nil end)
N.on("MAIL_SHOW",function() K.atMail=true end)
N.on("MAIL_INBOX_UPDATE",function() if K.atMail then N.soon("mail",.5,K.mail) end end)
N.on("MAIL_CLOSED",function() K.atMail=nil end)
N.on("TRADE_SKILL_LIST_UPDATE",function() N.soon("saveRecipes",1.5,function() K.save() changed() end) end)
for _,event in ipairs({"PLAYER_LEVEL_UP","SKILL_LINES_CHANGED","PLAYER_EQUIPMENT_CHANGED"}) do N.on(event,function() N.soon("save",1,K.save) end) end
N.on("PLAYER_LOGOUT",function() K.save() end)
