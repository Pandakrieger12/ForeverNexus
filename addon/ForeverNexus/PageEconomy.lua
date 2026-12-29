local _, N = ...
local U, L = N.ui, N.L
local K, E, C = N.stock, N.economy, N.craft
-- Economy: overview, crafting profit, what to sell, what to farm, and where the prices come from.
local P = {icon="vendor",module="economy",key="profit",stock=true}
U.views.economy = P
U.economy = P

local function money(v) return N.money(math.max(0,math.floor(v+.5))) end
local function redraw() if P.frame and P.frame:IsVisible() then P.draw(true) end end
function P.select(key)
    P.key=key
    if P.frame and P.frame:IsVisible() then P.draw() end
end
local function join(...)
    local out={}
    for i=1,select("#",...) do local v=select(i,...) if v and v~="" then out[#out+1]=v end end
    return table.concat(out,"  ·  ")
end
local function pending() return {t="text",text=L(N.combat() and "combat" or "working"),role="muted"} end
-- Number of notes and the age of the newest one
local function notes()
    local n,newest=0,0
    for _,v in pairs(E.book().seen) do n=n+1 newest=math.max(newest,v%100000) end
    return n,n>0 and 1767225600+newest*3600 or nil
end
local function hasPrices()
    return N.integration("auctionator") or N.integration("tsm") or next(E.book().seen)~=nil or next(E.book().own)~=nil
end

local function menu()
    local list={{t="title",text=L("economy")}}
    local own=N.call(GetMoney)
    if type(own)=="number" then
        list[#list+1]={t="field",label=L("goldNow"),value=money(own)}
        if K.start and K.start~=own then list[#list+1]={t="field",label=L("goldSession"),value=N.signed(own-K.start)} end
    end
    if N.enabled("characters") then
        local all,week=K.gold(7)
        list[#list+1]={t="field",label=L("goldAll"),value=money(all)}
        if week and week~=0 then list[#list+1]={t="field",label=L("goldWeek"),value=N.signed(week)} end
    end
    list[#list+1]={t="gap",size=6}
    for _,v in ipairs({{"profit","recipe"},{"sell","item"},{"farm","node"},{"prices","gear"}}) do
        list[#list+1]={t="link",text=L("eco_"..v[1]),icon=v[2],active=P.key==v[1],go=function() P.select(v[1]) end}
    end
    if N.enabled("crafting") then
        list[#list+1]={t="link",text=L("buyTitle"),icon="vendor",go=function() U.crafting.key="buy" U.show("crafting") end}
    end
    list[#list+1]={t="head",text=L("priceSources")}
    list[#list+1]={t="text",text="Auctionator  ·  "..L("state_"..N.addonState("auctionator")),role="muted",font="small"}
    local n,at=notes()
    list[#list+1]={t="text",text=string.format(L("seenCount"),n)..(at and "  ·  "..N.ago(at) or ""),role="muted",font="small"}
    if not hasPrices() then list[#list+1]={t="text",text=L("pricesHow"),role="accent",font="small"} end
    return list
end

local function profitView()
    local list={{t="title",text=L("eco_profit")},{t="text",text=L("profitNote"),role="muted",font="small"}}
    if N.enabled("characters") and #K.friends()>0 then
        list[#list+1]={t="choice",options={{false,L("scopeMe")},{true,L("scopeAll")}},value=P.everyone or false,set=function(v) P.everyone=v end}
    end
    if not N.pack("r") then list[#list+1]={t="text",text=L(N.combat() and "combat" or "missing"),role="muted"} return list end
    local r=E.profits(P.everyone,redraw)
    if not r then list[#list+1]=pending() return list end
    if r.known==0 then list[#list+1]={t="text",text=L("knownUnclear")} return list end
    if #r.list==0 then list[#list+1]={t="text",text=L("profitNone")} end
    for i,v in ipairs(r.list) do
        if i>25 then break end
        if i==1 or (v.profit>0)~=(r.list[i-1].profit>0) then list[#list+1]={t="head",text=L(v.profit>0 and "profitGain" or "profitLoss")} end
        list[#list+1]={t="link",kind="r",id=v.id,right=N.signed(v.profit),
            note=join(string.format(L("profitLine"),money(v.cost),money(v.income),L("sell_"..v.via)),v.age>7 and L(v.age>=99 and "ageUnknown" or "oldPrices") or nil,type(v.who)=="table" and v.who.data.name or nil),
            act=N.enabled("crafting") and {icon="check",tip=L("queueAdd"),run=function() C.add(v.id,1) end} or nil}
    end
    if r.unpriced>0 then list[#list+1]={t="text",text=string.format(L("profitUnpriced"),r.unpriced),role="muted",font="small"} end
    return list
end
local function sellView()
    local list={{t="title",text=L("eco_sell")},{t="text",text=L("sellNote"),role="muted",font="small"}}
    if not N.pack("i") then list[#list+1]={t="text",text=L(N.combat() and "combat" or "missing"),role="muted"} return list end
    local s=E.sales()
    if not s then list[#list+1]=pending() return list end
    if s.junk>0 then list[#list+1]={t="field",label=L("sellJunk"),value=money(s.junk)} end
    if s.vendor>0 then list[#list+1]={t="field",label=L("sellVendor"),value=money(s.vendor)} end
    if s.market>0 then list[#list+1]={t="field",label=L("sellMarket"),value=money(s.market)} end
    local keep={}
    local n=0
    for _,e in ipairs(s) do
        if e.keep then keep[#keep+1]=e
        elseif e.best>0 and N.row("i",e.id) then
            n=n+1
            if n==1 then list[#list+1]={t="head",text=L("sellTitle")} end
            if n<=40 then
                local market=e.market>e.vendor
                list[#list+1]={t="link",kind="i",id=e.id,right=(e.n>1 and "× "..e.n.."  ·  " or "")..money(e.best),
                    note=join(L(market and "sell_market" or "sell_vendor"),market and e.vendor>0 and L("way_vendor").." "..money(e.vendor) or nil,e.price and E.priceNote(e.price) or nil,e.bound and L("bound") or nil)}
            end
        end
    end
    if n==0 then list[#list+1]={t="text",text=L("sellNothing"),role="muted"} end
    if #keep>0 then
        list[#list+1]={t="head",text=L("sellKeep")}
        for _,e in ipairs(keep) do list[#list+1]={t="link",kind="i",id=e.id,right="× "..e.n} end
    end
    return list
end
local function farmView()
    local list={{t="title",text=L("eco_farm")},{t="text",text=L("farmNote2"),role="muted",font="small"}}
    if not (N.pack("n") and N.pack("i")) then list[#list+1]={t="text",text=L(N.combat() and "combat" or "missing"),role="muted"} return list end
    for _,skill in ipairs({182,186}) do
        if N.player.skills[skill] then
            local fields=C.fields(skill)
            list[#list+1]={t="head",text=N.term("skill",skill)}
            for i=1,math.min(3,#fields) do
                local z=fields[i]
                list[#list+1]={t="link",kind="z",id=z.zone,right=z.value>0 and string.format(L("fieldsValue"),money(z.value/z.spots)) or string.format(L("fieldsSpots"),z.spots),note=z.value>0 and string.format(L("fieldsSpots"),z.spots) or nil,
                    act=N.enabled("map") and {icon="pin",tip=L("tripStart"),run=function() C.travel(z.zone,z.nodes) end} or nil}
            end
        end
    end
    local runs=N.enabled("dungeons") and N.advisor.runs() or {}
    if #runs>0 then
        list[#list+1]={t="head",text=L("runGold")}
        list[#list+1]={t="text",text=L("runGoldNote"),role="muted",font="small"}
        for i=1,math.min(3,#runs) do list[#list+1]={t="link",kind="d",id=runs[i].id,right=string.format(L("perHour"),money(runs[i].hour)),note=N.advisor.runNote(runs[i])} end
    end
    list[#list+1]={t="head",text=L("farmMobs")}
    local found=E.farm(redraw)
    if not found then list[#list+1]=pending() return list end
    if #found==0 then list[#list+1]={t="text",text=L("nothingFits"),role="muted"} end
    for _,v in ipairs(found) do
        list[#list+1]={t="link",kind="n",id=v.id,right=money(v.value),note=join(N.advisor.lootNote(v),v.market>0 and string.format(L("farmMarket"),money(v.market)) or nil,N.where("n",v.id))}
    end
    return list
end
local function pricesView()
    local list={{t="title",text=L("eco_prices")},{t="text",text=L("pricesText")}}
    for _,e in ipairs(U.settings.economy()) do if e.t~="text" then list[#list+1]=e end end
    list[#list+1]={t="text",text=L("cutNote"),role="muted",font="small"}
    list[#list+1]={t="head",text=L("ownPrices")}
    local own={}
    for id in pairs(E.book().own) do own[#own+1]=id end
    if N.pack("i") then K.sort(own) end
    if #own==0 then list[#list+1]={t="text",text=L("ownPricesNone"),role="muted"} end
    for i,id in ipairs(own) do
        if i>60 then list[#list+1]={t="text",text=string.format(L("moreHidden"),#own-60),role="muted",font="small"} break end
        if N.row("i",id) then list[#list+1]={t="link",kind="i",id=id,right=money(E.book().own[id]),act={icon="close",tip=L("remove"),run=function() E.setOwn(id) end}} end
    end
    local n=notes()
    if n>0 then
        list[#list+1]={t="buttons",list={{label=string.format(L("seenClear"),n),run=function() E.book().seen={} E.changed() P.left:refresh() end}}}
    end
    return list
end

local views={profit=profitView,sell=sellView,farm=farmView,prices=pricesView}
function P.draw(keep)
    P.left:show(menu,keep)
    P.right:show(views[P.key],keep)
end
function P.create(root)
    local f=U.box("Frame",root,193,78,910,605)
    P.frame=f
    U.rect(f,6,6,300,594,"panel","BACKGROUND",{fade=true})
    U.rect(f,316,6,588,594,"panel","BACKGROUND",{fade=true})
    P.left=U.flow(f,20,20,274,566,"panel")
    P.right=U.flow(f,332,20,558,566,"panel")
end
function P.refresh() P.draw(true) end
function P.show(keep) P.draw(keep) end
function P.theme() P.draw(true) end
