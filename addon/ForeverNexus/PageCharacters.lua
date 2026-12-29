local _, N = ...
local U, T, L = N.ui, N.theme, N.L
local K, E = N.stock, N.economy
-- All characters of the account: progress, gold, professions and where every item is.
local P = {icon="npc",module="characters",stock=true,text="",more={}}
U.views.characters = P
U.characters = P

local function money(v) return N.money(math.max(0,math.floor((v or 0)+.5))) end
local function join(...)
    local out={}
    for i=1,select("#",...) do local v=select(i,...) if v and v~="" then out[#out+1]=v end end
    return table.concat(out,"  ·  ")
end
function P.select(key)
    P.key,P.text,P.sure,P.more=key,"",nil,{}
    if P.frame and P.frame:IsVisible() then P.draw() end
end
local function find(key)
    for _,c in ipairs(K.list()) do if c.key==key then return c end end
end

local function menu()
    local list={{t="title",text=L("characters")}}
    local all,week=K.gold(7)
    list[#list+1]={t="field",label=L("goldAll"),value=money(all)..(week and week~=0 and "  ("..N.signed(week)..", "..L("weekShort")..")" or "")}
    list[#list+1]={t="input",label=L("findItem"),value=P.text,set=function(text)
        P.text=text
        N.soon("findItem",.2,function() if P.frame and P.frame:IsVisible() then P.right:show(P.view) end end)
    end}
    local chars=K.list()
    if N.combat() and #chars==0 then list[#list+1]={t="text",text=L("combat"),role="muted"} end
    for _,c in ipairs(chars) do
        local d=c.data
        list[#list+1]={t="link",icon="npc",text=d.name or c.key,right=money(d.money),active=P.text=="" and P.key==c.key,
            note=join((d.className or "?").." "..(d.level or "?"),c.own and L("thisCharacter") or N.ago(d.seen),not c.reach and d.realm or nil),go=function() P.select(c.key) end}
    end
    if N.account.vault then
        list[#list+1]={t="link",icon="item",text=L("place_vault"),right=N.account.vault.money and money(N.account.vault.money) or nil,note=N.ago(N.account.vault.t),active=P.text=="" and P.key=="vault",go=function() P.select("vault") end}
    end
    list[#list+1]={t="gap"}
    list[#list+1]={t="text",text=L("charactersNote"),role="muted",font="small"}
    return list
end

-- Items of one place, best quality first. value: sum of the vendor prices
local function items(list,key,title,place,note)
    if not place then return end
    local ids={}
    for id in pairs(place.items) do ids[#ids+1]=id end
    K.sort(ids)
    list[#list+1]={t="head",text=title.."  ("..#ids..")"}
    list[#list+1]={t="text",text=join(L("asOf").." "..N.ago(place.t),note),role="muted",font="small"}
    local limit=P.more[key] and 200 or 10
    for i,id in ipairs(ids) do
        if i>limit then
            if P.more[key] then list[#list+1]={t="text",text=string.format(L("moreHidden"),#ids-limit),role="muted",font="small"}
            else list[#list+1]={t="buttons",list={{label=string.format(L("showMore"),#ids-limit),run=function() P.more[key]=true end}}} end
            break
        end
        local r=N.row("i",id)
        list[#list+1]={t="link",kind=r and "i" or nil,id=r and id or nil,text=not r and "#"..id or nil,icon="item",go=not r and function() end or nil,right="× "..place.items[id]}
    end
end
local function character(c)
    local d=c.data
    local list={{t="title",text=d.name or c.key},{t="text",text=join((d.className or "?").."  "..L("level").." "..(d.level or "?"),d.race,d.realm,d.side and N.label("side",d.side)),role="muted"}}
    list[#list+1]={t="text",text=c.own and L("thisCharacter") or L("lastSeen").." "..N.ago(d.seen),role="muted",font="small",after=8}
    if (d.level or 60)<60 and d.xp then
        list[#list+1]={t="bar",label=string.format(L("xpTo"),d.level+1),value=d.xp,text=string.format("%d %%",100*d.xp)..(d.rest and "  ·  "..string.format(L("rested"),100*d.rest) or "")}
    end
    list[#list+1]={t="field",label=L("goldNow"),value=money(d.money)}
    if d.ilvl then list[#list+1]={t="field",label=L("averageLevel"),value=d.ilvl} end
    if d.slots then list[#list+1]={t="field",label=L("bagSpace"),value=string.format(L("bagFree"),d.free or 0,d.slots)} end
    local known=0
    for _ in (d.recipes or ""):gmatch("%d+") do known=known+1 end
    local jobs={}
    for id,rank in pairs(d.skills or {}) do jobs[#jobs+1]={id,rank} end
    table.sort(jobs,function(a,b) if a[2]~=b[2] then return a[2]>b[2] end return a[1]<b[1] end)
    if #jobs>0 then
        list[#list+1]={t="head",text=L("professions")}
        for _,j in ipairs(jobs) do list[#list+1]={t="bar",label=N.term("skill",j[1]),value=j[2]/300,text=j[2].." / "..(d.caps and d.caps[j[1]] or 300)} end
        list[#list+1]={t="field",label=L("recipesKnown"),value=known>0 and known or L("recipesUnread")}
    end
    local stock=d.stock or {}
    if stock.mail and (stock.mail.count or 0)>0 then
        list[#list+1]={t="head",text=L("place_mail")}
        local m=stock.mail
        local days=m.expires and (m.expires-N.now())/86400
        list[#list+1]={t="text",text=join(string.format(L("mailCount"),m.count),m.money and money(m.money),days and (days>0 and string.format(L("mailExpires"),math.max(1,math.floor(days+.5))) or L("mailGone"))),role=days and days<=5 and "accent" or "ink"}
    end
    if d.gear and next(d.gear) then
        local gear={}
        for slot,id in pairs(d.gear) do gear[#gear+1]={slot,id} end
        table.sort(gear,function(a,b) return a[1]<b[1] end)
        list[#list+1]={t="head",text=L("gear").."  ("..#gear..")"}
        if P.more.gear then for _,g in ipairs(gear) do if N.row("i",g[2]) then list[#list+1]={t="link",kind="i",id=g[2],right=L("ilvl").." "..(N.row("i",g[2])[5] or "?")} end end
        else list[#list+1]={t="buttons",list={{label=L("showGear"),run=function() P.more.gear=true end}}} end
    end
    items(list,"bags",L("place_bags"),stock.bags)
    items(list,"bank",L("place_bank"),stock.bank)
    if stock.mail and next(stock.mail.items) then items(list,"mail",L("place_mail"),stock.mail,stock.mail.more and string.format(L("mailMore"),stock.mail.more)) end
    if c.own and not stock.bank then list[#list+1]={t="text",text=L("bankVisit"),role="muted",font="small"} end
    if not c.own then
        list[#list+1]={t="gap"}
        list[#list+1]={t="buttons",list={{label=L(P.sure and "deleteSure" or "forgetCharacter"),active=P.sure,run=function()
            if not P.sure then P.sure=true return end
            K.forget(c.key)
            P.select(N.characterKey())
        end}}}
    end
    return list
end
local function search()
    local list={{t="title",text=L("findTitle")}}
    local found,total=K.find(P.text,40)
    if total==0 then list[2]={t="text",text=L("findNone"),role="muted"} return list end
    for _,id in ipairs(found) do
        local c=K.count(id)
        local own,parts={},{}
        for _,place in ipairs(K.places) do if c[place]>0 then own[#own+1]={place,c[place]} end end
        if #own>0 then parts[1]=(N.player.name or "?")..": "..K.where(own) end
        if c.vault>0 then parts[#parts+1]=L("place_vault").." "..c.vault end
        for _,o in ipairs(c.others) do parts[#parts+1]=o.name..": "..K.where(o.where) end
        local r=N.row("i",id)
        local sum=c.own+c.vault
        for _,o in ipairs(c.others) do sum=sum+o.n end
        list[#list+1]={t="link",kind=r and "i" or nil,id=r and id or nil,text=not r and "#"..id or nil,icon="item",go=not r and function() end or nil,right="× "..sum,note=table.concat(parts,"  ·  ")}
    end
    if total>#found then list[#list+1]={t="text",text=string.format(L("moreHidden"),total-#found),role="muted",font="small"} end
    return list
end
function P.view()
    if not N.pack("i") then return {{t="title",text=L("characters")},{t="text",text=L(N.combat() and "combat" or "missing"),role="muted"}} end
    if P.text~="" then return search() end
    if P.key=="vault" and N.account.vault then
        local v=N.account.vault
        local list={{t="title",text=L("place_vault")}}
        if v.money then list[2]={t="field",label=L("goldNow"),value=money(v.money)} end
        items(list,"vault",L("place_vault"),v,v.by)
        return list
    end
    local c=find(P.key) or K.list()[1]
    if not c then return {{t="title",text=L("characters")},{t="text",text=L("charactersEmpty"),role="muted"}} end
    P.key=c.key
    return character(c)
end

function P.draw(keep)
    P.right:show(P.view,keep)
    P.left:show(menu,keep)
end
function P.create(root)
    local f=U.box("Frame",root,193,78,910,605)
    P.frame=f
    U.rect(f,6,6,320,594,"panel","BACKGROUND",{fade=true})
    U.rect(f,336,6,568,594,"panel","BACKGROUND",{fade=true})
    P.left=U.flow(f,20,20,294,566,"panel")
    P.right=U.flow(f,352,20,538,566,"panel")
end
function P.refresh() P.draw(true) end
function P.show(keep) P.draw(keep) end
function P.theme() P.draw(true) end
