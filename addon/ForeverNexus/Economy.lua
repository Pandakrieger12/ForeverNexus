local _, N = ...
N.area = "economy"
local L, call, K = N.L, N.call, N.stock
-- Prices and what follows from them: cost of materials, profit, what to sell, what to farm.
-- A number is only shown when every price behind it is known. Nothing is bought, sold or searched automatically.
local E = {stamp=0,cut=.05}
N.economy = E
local EPOCH = 1767225600 -- 1 January 2026
local OLD = 45

-- Every realm and faction has its own market, price notes, order list and shopping list.
function E.market()
    local p = N.player
    local faction = p.faction or call(UnitFactionGroup,"player")
    return (p.realm or N.world()).."-"..(faction=="Alliance" and "A" or faction=="Horde" and "H" or "?")
end
function E.book()
    local key = E.market()
    local all = N.account.books
    if not all[key] then all[key]={own={},seen={},queue={},need={}} end
    return all[key]
end
function E.changed()
    E.stamp = E.stamp+1
    E.prices, E.costs = {}, {}
    if N.advisor then N.advisor.reset() end
end
E.prices, E.costs = {}, {}

-- Prices -----------------------------------------------------------------
-- Seen prices are one number each: price * 100000 + hours since 2026.
local function pack(price) return math.floor(price)*100000+math.min(99999,math.max(0,math.floor((N.now()-EPOCH)/3600))) end
local function unpackSeen(v)
    local hours = v%100000
    return (v-hours)/100000, math.max(0,(N.now()-EPOCH)/3600-hours)/24
end
E.sources = {
    auctionator=function(id)
        if not N.integration("auctionator") then return end
        local v1 = Auctionator.API.v1
        local ok,price = pcall(v1.GetAuctionPriceByItemID,"ForeverNexus",id)
        if not ok or type(price)~="number" or price<=0 then return end
        local _,age = pcall(v1.GetAuctionAgeByItemID or function() end,"ForeverNexus",id)
        return price, type(age)=="number" and age or nil
    end,
    -- TradeSkillMaster documents this call. Its Forever version was never checked, so it is off until the player wants it.
    tsm=function(id)
        if not N.integration("tsm") then return end
        for _,source in ipairs({"DBMinBuyout","DBMarket"}) do
            local ok,price = pcall(TSM_API.GetCustomPriceValue,source,"i:"..id)
            if ok and type(price)=="number" and not N.secret(price) and price>0 then return price end
        end
    end,
    seen=function(id)
        local v = E.book().seen[id]
        if v then return unpackSeen(v) end
    end,
}
E.order = {"auctionator","tsm","seen"}
-- Market price of one unit: {v, by, age in days or nil}. Own prices win, then the fresher one.
function E.price(id)
    local hit = E.prices[id]
    if hit~=nil then return hit or nil end
    local best
    local own = E.book().own[id]
    if own then best={v=own,by="own"}
    else
        local want = N.cfg.price
        for _,key in ipairs(E.order) do
            if want=="auto" or want==key then
                local ok,price,age = pcall(E.sources[key],id)
                if ok and price and (not best or (age or 99)<(best.age or 99)) then best={v=price,by=key,age=age} end
            end
        end
    end
    E.prices[id] = best or false
    return best
end
function E.priceNote(p)
    if p.by=="own" then return L("price_own") end
    return L("price_"..p.by).."  ·  "..(p.age and (p.age<1 and L("today") or string.format(L("ageDays"),math.floor(p.age))) or L("ageUnknown"))
end
function E.setOwn(id,v)
    E.book().own[id] = v and v>0 and math.floor(v) or nil
    E.changed()
end
-- "1g 20s", "35s", "2G 5K" -> copper. Without a unit the text stays open.
function E.parse(text)
    text = tostring(text or ""):lower():gsub("%s+","")
    if text=="" then return nil end
    local total, rest = 0, text
    for n,unit in text:gmatch("(%d+)([gsck])") do
        total = total+tonumber(n)*(unit=="g" and 10000 or unit=="s" and 100 or 1)
        rest = rest:gsub(n..unit,"",1)
    end
    return rest=="" and total>0 and total<1e10 and total or nil
end

-- Vendors: the best confirmed offer. Limited stock and reference entries only count when nothing better exists.
local vendors, vendorSide = {}, nil
function E.vendor(id)
    if vendorSide~=N.player.side then vendors,vendorSide={},N.player.side end
    if vendors[id]~=nil then return vendors[id] or nil end
    local best
    local side = N.player.side==1 and "A" or N.player.side==2 and "H" or nil
    for _,_,npc,rest in N.links(N.rel("i",id).v) do
        local c = N.cells(rest)
        local row = N.row("n",npc)
        if c[1] and not c[5] and row and not (side and row[9] and not row[9]:find(side,1,true)) then
            local o = {v=c[1]/(c[2] or 1),npc=npc,limited=c[3],reference=c[6]=="r"}
            o.rank = (o.reference and 2 or 0)+(o.limited and 1 or 0)
            if not best or o.rank<best.rank or o.rank==best.rank and (o.v<best.v or o.v==best.v and npc<best.npc) then best=o end
        end
    end
    vendors[id] = best or false
    return best
end
-- What a vendor pays for one unit
function E.sell(id)
    local r = N.row("i",id)
    local live = select(11,call(C_Item and C_Item.GetItemInfo,id))
    local v = type(live)=="number" and live or r and r[17]
    return v and v>0 and v or nil
end

-- Cheapest way to get one unit without farming: vendor, market or crafting by a known recipe.
local visiting, cycle = {}, false
local function mats(recipe)
    local out = {}
    for item,n in (N.rel("r",recipe).mats or ""):gmatch("i(%d+):(%d+)") do out[#out+1]={tonumber(item),tonumber(n)} end
    return out
end
E.mats = mats
function E.ways(id)
    local out = {}
    if next(visiting)==nil then cycle=false end
    local v = E.vendor(id)
    if v then out[#out+1]={way="vendor",v=v.v,npc=v.npc,weak=v.rank>0,limited=v.limited,reference=v.reference} end
    local p = E.price(id)
    if p then out[#out+1]={way="market",v=p.v,price=p} end
    if visiting[id] then cycle=true return out end
    visiting[id] = true
    for _,_,recipe in N.links(N.rel("i",id).c) do
        if N.craft.maker(recipe) then
            local sum = 0
            for _,m in ipairs(mats(recipe)) do
                local c = E.cost(m[1])
                sum = sum and c and sum+c.v*m[2] or nil
            end
            out[#out+1]={way="craft",v=sum and sum/(N.row("r",recipe)[9] or 1),recipe=recipe}
        end
    end
    visiting[id] = nil
    return out
end
function E.cost(id)
    local hit = E.costs[id]
    if hit~=nil then return hit or nil end
    local outer = next(visiting)==nil
    if outer then cycle=false end
    local best
    for _,w in ipairs(E.ways(id)) do
        if w.v and (not best or (best.weak and not w.weak) or (not w.weak or best.weak) and w.v<best.v) then best=w end
    end
    -- A result cut short by a circle of recipes is only right for this question.
    if outer or not cycle then E.costs[id] = best or false end
    return best
end

-- Crafting ---------------------------------------------------------------
-- cost and profit per craft. missing lists materials without any price.
function E.recipe(id)
    local r = N.row("r",id)
    local out = {id=id,item=r[8],count=r[9] or 1,cost=0,missing={},age=0}
    for _,m in ipairs(mats(id)) do
        local c = E.cost(m[1])
        if c then
            out.cost = out.cost+c.v*m[2]
            if c.price then out.age=math.max(out.age,c.price.by=="own" and 0 or c.price.age or 99) end
        else out.missing[#out.missing+1]=m[1] end
    end
    local p, sell = r[8] and E.price(r[8]), r[8] and E.sell(r[8])
    if p then
        out.price = p
        out.market = p.v*out.count*(1-E.cut)
        out.age = math.max(out.age,p.by=="own" and 0 or p.age or 99)
    end
    if sell then out.vendor=sell*out.count end
    out.income = math.max(out.market or 0,out.vendor or 0)
    out.via = (out.market or 0)>=(out.vendor or 0) and out.market and "market" or "vendor"
    if #out.missing==0 and out.income>0 then out.profit=out.income-out.cost end
    return out
end
-- Known recipes by profit. scope: only this character, or everyone reachable.
function E.profits(everyone,done)
    local key = (everyone and "all" or "me")..E.stamp..":"..(K.stamp or 0)..":"..E.market()
    if E.profitKey==key then return E.profitList end
    if N.combat() or N.busy("profit") then return end
    N.job("profit",function()
        local out, n = {list={},unpriced=0,known=0}, 0
        local d = N.whole("r")
        for id,r in pairs(d and N.pack("i") and N.pack("n") and d.rows.r or {}) do
            n = n+1
            local who = N.craft.maker(id)
            if who and (everyone or who=="me") then
                out.known = out.known+1
                local v = E.recipe(id)
                v.who = who
                if v.profit then out.list[#out.list+1]=v else out.unpriced=out.unpriced+1 end
            end
            if n%40==0 then N.pause() end
        end
        table.sort(out.list,function(a,b) if a.profit~=b.profit then return a.profit>b.profit end return a.id<b.id end)
        return out
    end,function(list) E.profitKey,E.profitList=key,list done() end)
end

-- Selling ----------------------------------------------------------------
-- Bag content with both ways to turn it into money. Bound items only have a vendor value.
function E.sales()
    local found, out = {}, {vendor=0,market=0,junk=0}
    local api = C_Container
    if not api or N.combat() then return end
    for bag=0,5 do
        for slot=1,math.min(200,N.is("number",(call(api.GetContainerNumSlots,bag))) or 0) do
            local i = call(api.GetContainerItemInfo,bag,slot)
            local id = type(i)=="table" and N.is("number",i.itemID)
            if id and N.row("i",id) then
                local bound = N.is("boolean",i.isBound) or false
                local key = id*2+(bound and 1 or 0)
                local e = found[key]
                if not e then e={id=id,n=0,bound=bound,quality=N.is("number",i.quality),worthless=N.is("boolean",i.hasNoValue)} found[key]=e out[#out+1]=e end
                e.n = e.n+(N.is("number",i.stackCount) or 1)
            end
        end
    end
    local keep = N.craft.wanted()
    for _,e in ipairs(out) do
        local sell, p = not e.worthless and E.sell(e.id), not e.bound and E.price(e.id)
        e.vendor, e.price = sell and sell*e.n or 0, p or nil
        e.market = p and p.v*e.n*(1-E.cut) or 0
        e.best = math.max(e.vendor,e.market)
        e.keep = keep[e.id]
        if not e.keep then
            if e.quality==0 then out.junk=out.junk+e.vendor end
            if e.market>e.vendor then out.market=out.market+e.market else out.vendor=out.vendor+e.vendor end
        end
    end
    table.sort(out,function(a,b) if a.best~=b.best then return a.best>b.best end if a.id~=b.id then return a.id<b.id end return a.bound and not b.bound end)
    return out
end

-- Farming ----------------------------------------------------------------
-- Money an average loot is worth: the better of vendor and market
function E.worth(id)
    local sell, p = E.sell(id) or 0, E.price(id)
    local market = p and p.v*(1-E.cut) or 0
    return math.max(sell,market), market>sell
end
-- Creatures around the own level by loot value. Uses the same samples as the gold guide.
function E.farm(done)
    local key = (N.player.level or 1)..":"..E.stamp
    if E.farmKey==key then return E.farmList end
    if N.combat() or N.busy("farm") then return end
    N.job("farm",function() return N.advisor.loot(N.player.level or 1,E.worth) end,function(list) E.farmKey,E.farmList=key,list done() end)
end

-- Watching the auction house ---------------------------------------------
-- Only results the player calls up are noted. The neutral houses have their own prices and are left out.
local neutral = {[1434]=true,[1446]=true,[1452]=true}
local function watching() return N.enabled("economy") and N.cfg.watch and not N.readOnly and not E.neutral end
local function note(found)
    local seen, any = E.book().seen, false
    for id,price in pairs(found) do
        local old, age = seen[id], nil
        if old then old,age=unpackSeen(old) end
        -- Several pages of one search belong together, the lowest price counts.
        seen[id] = pack(old and age*24<1 and math.min(old,price) or price)
        any = true
    end
    if any then N.soon("prices",1,E.changed) end
end
E.note = note
local pages = 0
local function results(list)
    if type(list)~="table" or #list==0 then return end
    pages = pages+1
    N.job("prices"..pages,function()
        local found = {}
        for n,v in ipairs(list) do
            v = N.is("table",v) or {}
            local key, price = N.is("table",v.itemKey), N.is("number",v.minPrice)
            local id = key and N.is("number",key.itemID)
            if id and price and price>0 and (N.is("number",v.totalQuantity) or 0)>0 then found[id]=math.min(found[id] or price,price) end
            if n%100==0 then N.pause() end
        end
        return found
    end,note)
end
N.on("AUCTION_HOUSE_SHOW",function()
    E.atHouse = true
    E.neutral = neutral[call(C_Map and C_Map.GetBestMapForUnit,"player") or 0]
end)
N.on("AUCTION_HOUSE_CLOSED",function() E.atHouse=nil end)
N.on("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED",function() if watching() then results(call(C_AuctionHouse and C_AuctionHouse.GetBrowseResults)) end end)
N.on("AUCTION_HOUSE_BROWSE_RESULTS_ADDED",function(added) if watching() then results(added) end end)
N.on("COMMODITY_SEARCH_RESULTS_UPDATED",function(id)
    if not watching() or type(id)~="number" then return end
    local first = call(C_AuctionHouse and C_AuctionHouse.GetCommoditySearchResultInfo,id,1)
    local price = type(first)=="table" and N.is("number",first.unitPrice)
    if price and price>0 then note({[id]=price}) end
end)

-- Old notes go at login, so the saved file stays small.
function E.start()
    for _,book in pairs(N.account.books) do
        local n, list = 0, {}
        for id,v in pairs(book.seen) do
            local _,age = unpackSeen(v)
            if age>OLD then book.seen[id]=nil else n=n+1 list[n]={id,age} end
        end
        if n>6000 then
            table.sort(list,function(a,b) return a[2]<b[2] end)
            for i=6001,n do book.seen[list[i][1]]=nil end
        end
    end
    -- Auctionator reports its own scans.
    if not E.registered and N.addonState("auctionator")=="ready" and type(Auctionator.API.v1.RegisterForDBUpdate)=="function" then
        E.registered = pcall(Auctionator.API.v1.RegisterForDBUpdate,"ForeverNexus",function() N.soon("prices",2,E.changed) end)
    end
    E.changed()
end

-- Hands the shopping list to Auctionator. Runs on a click only.
function E.canSend()
    local v1 = N.integration("auctionator") and Auctionator.API.v1
    return v1 and type(v1.CreateShoppingList)=="function" and type(v1.ConvertToSearchString)=="function" or false
end
function E.send(list)
    if not E.canSend() or #list==0 then return false end
    local v1, terms = Auctionator.API.v1, {}
    for _,e in ipairs(list) do
        -- The auction house knows the name in the client's own language.
        local name = call(C_Item and C_Item.GetItemInfo,e.id) or N.name("i",e.id)
        local ok,term = pcall(v1.ConvertToSearchString,"ForeverNexus",{searchString=name,isExact=true,quantity=e.n})
        if ok and type(term)=="string" then terms[#terms+1]=term end
    end
    return #terms>0 and pcall(v1.CreateShoppingList,"ForeverNexus","Forever Nexus",terms) or false
end
