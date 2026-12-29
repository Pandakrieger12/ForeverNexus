local _, N = ...
local L, call = N.L, N.call
-- Turns a record into display entries for Flow.lua. No frames are touched here.
local SHOW, MOST = 8, 80
local bind = {[0]="bind0","bind1","bind2","bind3","bind4"}
local tag = {o="seen",d="listed",r="reference"}

function N.money(v)
    local g,s,c=math.floor(v/10000),math.floor(v/100)%100,v%100
    local out={}
    if g>0 then out[1]=g..L("gold") end
    if s>0 then out[#out+1]=s..L("silver") end
    if c>0 or #out==0 then out[#out+1]=c..L("copper") end
    return table.concat(out," ")
end
-- Profit or loss with a sign
function N.signed(v)
    return (v<0 and "-" or "+")..N.money(math.floor(math.abs(v)+.5))
end
local function range(a,b)
    if not a and not b then return "?" end
    if not a or not b or a==b then return tostring(a or b) end
    return a.."–"..b
end
local function mask(key,value)
    if not value or value==0 then return "?" end
    if value==-1 then return L("all") end
    local names={}
    for i=1,32 do if N.allowed(value,i) then names[#names+1]=N.label(key,i) end end
    return #names>0 and table.concat(names,", ") or "?"
end
local function percent(v) return string.format(v<1 and "%.2f%%" or "%.1f%%",v) end
local function duration(s)
    if s>=3600 then return string.format("%.1f h",s/3600) end
    if s>=60 then return string.format("%d min",math.floor(s/60+.5)) end
    return s.." s"
end
local roleNames={v="vendor",r="repair",t="trainer",f="flight",i="inn",b="bank",a="auction",s="stable",q="questgiver"}
local function roles(letters)
    local out={}
    for c in (letters or ""):gmatch(".") do if roleNames[c] then out[#out+1]=L("role_"..c) end end
    return table.concat(out,", ")
end
local states={done="status_done",ready="status_ready",active="status_active",open="status_open"}

-- One line for lists and tooltips.
function N.summary(kind,id)
    local r=N.row(kind,id)
    if not r then return end
    local rel=N.rel(kind,id)
    if kind=="i" then
        return N.label("type",r[6]).."  ·  "..L("ilvl").." "..(r[5] or "?")
    elseif kind=="n" then
        local out={}
        local title=N.german() and r[4] or r[3]
        if title then out[1]=title end
        out[#out+1]=L("level").." "..range(r[5],r[6])
        if (r[7] or 0)>0 then out[#out+1]=N.label("rank",r[7]) end
        if r[9] then out[#out+1]=N.label("side",r[9]) end
        return table.concat(out,"  ·  ")
    elseif kind=="q" then
        local zone=r[8] and N.name("z",r[8]) or r[9] and N.term("sort",r[9])
        return L("level").." "..(r[3] or "?")..(r[4] and "  ·  "..L("from").." "..r[4] or "")..(r[5] and "  ·  "..N.label("side",r[5]) or "")..(zone and "  ·  "..zone or "")
    elseif kind=="r" then return N.term("skill",r[3])..(r[4] and "  ·  "..r[4] or "")
    elseif kind=="d" then return L(r[3] and "raid" or "dungeon").."  ·  "..L("level").." "..range(r[4],r[5])
    elseif kind=="z" then return r[5] and L("level").." "..range(r[5],r[6]) or r[3] and r[3]~=947 and N.name("z",r[3]) or ""
    elseif kind=="o" then return r[3] and L("node_"..r[3])..(r[4] and "  ·  "..L("skill").." "..r[4] or "") or L("object") end
end

local function builder(ctx)
    local out={}
    local add={out=out}
    function add.text(text,role,font) if text and text~="" then out[#out+1]={t="text",text=text,role=role,font=font} end end
    function add.head(text) out[#out+1]={t="head",text=text} end
    function add.field(key,value) if value~=nil and value~="" then out[#out+1]={t="field",label=L(key),value=value} end end
    function add.link(kind,id,right,note,extra)
        local e={t="link",kind=kind,id=id,right=right,note=note}
        for k,v in pairs(extra or {}) do e[k]=v end
        out[#out+1]=e
    end
    function add.buttons(list) if #list>0 then out[#out+1]={t="buttons",list=list} end end
    -- Long sections start short. rows are functions, so hidden rows cost nothing.
    function add.section(key,title,rows,intro)
        if #rows==0 then return end
        add.head(title.."  ("..#rows..")")
        if intro then add.text(intro,"muted","small") end
        local limit=ctx.open[key] and MOST or SHOW
        if #rows<=limit+2 then limit=#rows end
        for i=1,math.min(#rows,limit) do rows[i]() end
        if #rows>limit then
            if ctx.open[key] then add.text(string.format(L("moreHidden"),#rows-limit),"muted","small")
            else add.buttons({{label=string.format(L("showMore"),#rows-limit),run=function() ctx.open[key]=true end}}) end
        end
    end
    function add.links(key,title,text,right)
        local rows={}
        for _,kind,id,rest in N.links(text) do
            rows[#rows+1]=function() add.link(kind,id,right and right(kind,id,rest)) end
        end
        add.section(key,title,rows)
    end
    return add
end

local function questRight(_,id)
    local r=N.row("q",id)
    local s=N.questState(id)
    return (s and s~="open" and L(states[s]).."  ·  " or "")..(r and r[3] and tostring(r[3]) or "")
end

-- Loot -------------------------------------------------------------------
local function lootNote(cell,row,rel)
    local rate,certainty=N.rate(cell)
    if not rate then return L("unknown") end
    return percent(rate).."  ("..cell[1].."/"..cell[2]..")", L(certainty).."  ·  "..L(N.dropKind(row,rel,cell))..(cell[3] and "  ·  "..N.term("skill",cell[3]) or "")
end
local function lootRows(add,text,item)
    local rows={}
    for _,kind,id,rest in N.links(text) do
        rows[#rows+1]=function()
            local cell=N.cells(rest)
            local i=item or id
            local right,note=lootNote(cell,N.row("i",i),N.rel("i",i))
            add.link(kind,id,right,note)
        end
    end
    return rows
end
-- price, stack, limited stock, restock seconds, extra costs, evidence
local function vendorRight(cell)
    local out={}
    if cell[1] then out[1]=N.money(cell[1])..((cell[2] or 1)>1 and " / "..cell[2] or "") end
    for code,n in tostring(cell[5] or ""):gmatch("(c?%d+)%*(%d+)") do
        local currency=code:match("^c(%d+)")
        if currency then
            local info=call(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo,tonumber(currency))
            out[#out+1]=n.." "..(type(info)=="table" and info.name or L("currency").." #"..currency)
        else out[#out+1]=n.." × "..N.name("i",tonumber(code)) end
    end
    return #out>0 and table.concat(out," + ") or L("priceUnknown")
end
local function vendorNote(cell)
    local out={}
    if cell[3] then out[1]=string.format(L("stock"),cell[3]) end
    if cell[4] then out[#out+1]=string.format(L("restock"),duration(cell[4])) end
    if cell[6]=="r" then out[#out+1]=L("reference") end
    return #out>0 and table.concat(out,"  ·  ") or nil
end

-- Items ------------------------------------------------------------------
local function stats(link)
    if not link or not C_Item or N.combat() then return end
    local raw = call(C_Item.GetItemStats,link)
    if type(raw)~="table" then return end
    local clean={}
    for k,v in pairs(raw) do
        if not N.secret(k) and not N.secret(v) and type(k)=="string" and type(v)=="number" then clean[k]=v end
    end
    return clean
end
-- Preserve the client's localized descriptions without parsing or guessing stats.
local function clientLines(id)
    if not C_TooltipInfo or N.combat() then return end
    local data=call(C_TooltipInfo.GetItemByID,id)
    if not data or N.secret(data.lines) or type(data.lines)~="table" then return end
    local lines={}
    for _,line in ipairs(data.lines) do
        if not N.secret(line) and not N.secret(line.type) and
            (line.type==0 or line.type==43 or line.type==44 or line.type==45 or line.type==46) then
            local a,b=line.leftText,line.rightText
            if not N.secret(a) and type(a)=="string" and a~="" then
                if not N.secret(b) and type(b)=="string" and b~="" then a=a.."  ·  "..b end
                lines[#lines+1]=a
            end
        end
    end
    if #lines>0 then return table.concat(lines,"\n") end
end
local function statList(t,other)
    local keys,lines = {},{}
    for k in pairs(t or {}) do keys[k]=true end
    for k in pairs(other or {}) do keys[k]=true end
    for k in pairs(keys) do
        local v, old = t[k] or 0, other and other[k] or 0
        local n = other and v-old or v
        if n~=0 then lines[#lines+1]=(_G[k] or k).." "..string.format("%+g",n) end
    end
    table.sort(lines)
    return table.concat(lines,"  ·  ")
end
local function byDistance(rows)
    local here=call(C_Map and C_Map.GetBestMapForUnit,"player")
    local side=N.player.side==1 and "A" or N.player.side==2 and "H"
    for _,v in ipairs(rows) do
        local row,s=N.row("n",v.id),N.place("n",v.id)
        v.order=(v.cell[6]=="r" and 4 or 0)+(s and s[1]==here and 0 or 1)+(side and row and row[9] and not row[9]:find(side,1,true) and 2 or 0)
    end
    table.sort(rows,function(a,b) if a.order~=b.order then return a.order<b.order end return a.id<b.id end)
    return rows
end

local describe={}
N.describe=describe
function describe.i(add,id,r,rel)
    local api=C_Item or {}
    local name,link,quality,ilvl,level,kind,sub,_,_,_,sell,_,_,binding,_,set = call(api.GetItemInfo,id)
    N.currentLink=link
    add.text("#"..id.."   ·   "..N.label("quality",quality or r[3]).."   ·   "..L("ilvl").." "..(ilvl or r[5] or "?"),"muted")
    add.text((kind or N.label("type",r[6])).."  ·  "..(sub or call(api.GetItemSubClassInfo,r[6],r[7]) or "#"..tostring(r[7]))..(r[8] and r[8]>0 and "  ·  "..N.label("slot",r[8]) or ""))
    if name and name~=N.title(r) then add.field("cache",name) end
    if not link then add.text(L("waiting"),"muted","small") end
    local b=binding or r[14]
    if b then add.field("bind",bind[b] and L(bind[b]) or "#"..b) end
    if (r[15] or 0)>0 then add.field("speed",string.format("%.2f s",r[15]/1000)) end
    if (set or r[16] or 0)>0 then add.field("set",N.term("set",set or r[16])) end
    if (r[24] or 1)>1 then add.field("stackSize",r[24]) end
    if (r[25] or 0)>0 then add.field("unique",r[25]==1 and L("yes") or r[25]) end
    if (r[26] or 0)>0 then add.field("container",r[26]) end
    local current=stats(link)
    if current then add.text(statList(current)) end
    if link and N.cfg.extended then
        local text=call(clientLines,id)
        if text then add.head(L("cache")) add.text(text) end
    end
    if (r[4] or 0)>0 or (r[10] and r[10]~=-1) or (r[11] and r[11]~=-1) or (r[12] or 0)>0 or (r[20] or 0)>0 then
        add.head(L("limits"))
        if (level or r[4] or 0)>0 then add.field("level",level or r[4]) end
        if r[10] and r[10]~=-1 then add.field("class",mask("class",r[10])) end
        if r[11] and r[11]~=-1 then add.field("race",mask("race",r[11])) end
        if (r[12] or 0)>0 then add.field("skill",N.term("skill",r[12]).." "..(r[13] or "?")) end
        if (r[20] or 0)>0 then add.field("reputation",N.term("faction",r[20]).."  ·  "..L("standing"..(r[21] or 0))) end
    end
    if N.slots[r[8]] and N.enabled("compare") then
        add.head(L("compare"))
        local any
        for _,slot in ipairs(N.slots[r[8]]) do
            local worn=N.player.gear[slot]
            if worn then
                any=true
                local title,oldLink,_,oldLevel=call(api.GetItemInfo,worn)
                add.field("equipped",title or tostring(worn))
                if oldLevel and (ilvl or r[5]) then add.field("ilvl",string.format("%+d",(ilvl or r[5])-oldLevel)) end
                local old=stats(oldLink)
                if old and current then add.text(statList(current,old)) end
            end
        end
        if not any then add.text(L("noGear"),"muted") end
    end
    describe.rating(add,id)
    describe.stock(add,id)
    describe.market(add,id)
    local farm=N.enabled("npcs") and N.farm(id) or {}
    if #farm>0 then
        add.head(L("farm"))
        add.text(L("farmRule"),"muted","small")
        for _,f in ipairs(farm) do
            add.link(f.kind,f.id,percent(100*f.rate),string.format(L("farmNote"),1/f.rate,f.tries,#f.spots).."  ·  "..(N.where(f.kind,f.id) or ""))
        end
    end
    add.section("d",L("loot"),lootRows(add,rel.d,id),L("rateRule"))
    if rel.w then add.text(string.format(L("worldDrop"),rel.w),"muted") end
    local rows={}
    for _,_,npc,rest in N.links(rel.b) do
        rows[#rows+1]=function() add.link("n",npc,L("rateUnknown"),N.name("d",tonumber(rest))) end
    end
    add.section("b",L("bossLoot"),rows)
    local sellers={}
    for _,_,npc,rest in N.links(rel.v) do sellers[#sellers+1]={id=npc,cell=N.cells(rest)} end
    if #sellers>0 then
        byDistance(sellers)
        rows={}
        for _,v in ipairs(sellers) do
            rows[#rows+1]=function()
                local note=vendorNote(v.cell)
                local where=N.where("n",v.id)
                add.link("n",v.id,vendorRight(v.cell),where and (note and note.."  ·  " or "")..where or note)
            end
        end
        add.section("v",L("vendors"),rows)
    end
    rows={}
    for _,_,q,rest in N.links(rel.q) do
        rows[#rows+1]=function()
            local cell=N.cells(rest)
            add.link("q",q,((cell[1] or 1)>1 and "× "..cell[1].."  " or "")..(cell[2]==1 and L("choice") or ""),cell[3]=="r" and L("reference") or nil)
        end
    end
    add.section("q",L("rewardFrom"),rows)
    -- Places named by WoWSims for items that no other source explains
    rows={}
    for _,k,i in N.links(rel.l) do rows[#rows+1]=function() add.link(k,i,L("rateUnknown"),L("source_l")) end end
    add.section("l",L("listedAt"),rows,L("listedRule"))
    if rel.how then
        add.head(L("otherWays"))
        for _,line in ipairs(N.ways(rel.how)) do add.text(line) end
    end
    if rel.c then add.links("c",L("madeBy"),rel.c,function(_,i) return N.summary("r",i) end) end
    if rel.t then add.links("t",L("teaches"),rel.t,function(_,i) return N.recipeKnown(i) and L("known") or nil end) end
    if rel.u then add.links("u",L("usedFor"),rel.u,function(_,i) return N.summary("r",i) end) end
    if rel["for"] then add.links("for",L("neededFor"),rel["for"],questRight) end
    if rel.starts then add.links("starts",L("startsQuest"),rel.starts,questRight) end
    add.section("loot",L("contains"),lootRows(add,rel.loot))
    if not (rel.d or rel.b or rel.v or rel.q or rel.c or rel.w or rel.l or rel.how) then add.head(L("sources")) add.text(L("noSource"),"muted") end
    if sell or r[17] or r[18] then
        add.head(L("prices"))
        if (sell or r[17] or 0)>0 then add.field("sell",N.money(sell or r[17])) end
        if r[18] then add.field("buy",N.money(r[18])..((r[19] or 1)>1 and " / "..r[19] or "")) end
    end
    N.notes(id,add.text)
    if r[23]~="" then add.field("conflict",r[23]) end
end

-- Where the characters of the account keep this item
function describe.stock(add,id)
    if not N.enabled("characters") then return end
    local c=N.stock.count(id)
    local vault=N.account.vault
    if c.own+c.vault+#c.others==0 then return end
    add.head(L("stockTitle"))
    local own={}
    for _,place in ipairs(N.stock.places) do if c[place]>0 then own[#own+1]={place,c[place]} end end
    if #own>0 then add.field("stockOwn",N.stock.where(own)) end
    if c.vault>0 then add.field("place_vault",c.vault.."  ·  "..N.ago(vault.t)) end
    for _,o in ipairs(c.others) do
        add.text(o.name..":  "..N.stock.where(o.where)..(o.reach and "" or "  ·  "..L("outOfReach")),o.reach and "ink" or "muted")
    end
end
-- Buying, crafting and farming side by side
function describe.market(add,id)
    if not N.enabled("economy") then return end
    local E,r=N.economy,N.row("i",id)
    local p,own=E.price(id),E.book().own[id]
    if r[14]==1 and not p or r[14]==4 then return end
    add.head(L("marketTitle"))
    if p then add.field("marketPrice",N.money(math.floor(p.v)).."  ·  "..E.priceNote(p))
        add.field("afterCut",N.money(math.floor(p.v*(1-E.cut))))
    else add.text(L("marketNone"),"muted","small") end
    local best,ways=E.cost(id),E.ways(id)
    for _,w in ipairs(ways) do
        if w.way~="market" then
            local mark=best and best.way==w.way and best.recipe==w.recipe and #ways>1
            local right=w.v and N.money(math.ceil(w.v)) or L("priceMissing")
            local note=mark and L("cheapest") or nil
            if w.way=="vendor" then
                local weak=w.reference and L("reference") or w.limited and string.format(L("stock"),w.limited)
                add.link("n",w.npc,right,(note and note..(weak and "  ·  " or "") or "")..(weak or ""),{text=L("way_vendor")..":  "..N.name("n",w.npc)})
            else add.link("r",w.recipe,right,note,{text=L("way_craft")..":  "..N.name("r",w.recipe)}) end
        end
    end
    local source=N.craft.source(id)
    if source then add.link("o",source.o,L("skill").." "..(source.skill or "?"),nil,{text=L("way_gather")..":  "..N.name("o",source.o)}) end
    add.out[#add.out+1]={t="input",label=L("ownPrice"),value=own and N.money(own) or "",commit=function(text)
        local v=E.parse(text)
        if v or text=="" then E.setOwn(id,v) end
    end}
    local buttons={}
    if N.enabled("crafting") then
        local need=E.book().need[id] or 0
        for _,n in ipairs({1,5,20}) do buttons[#buttons+1]={label="+"..n,tip=L("buyAdd"),run=function() N.craft.need(id,(E.book().need[id] or 0)+n) end} end
        if need>0 then buttons[#buttons+1]={label=string.format(L("buyRemove"),need),active=true,run=function() N.craft.need(id,0) end} end
        add.text(L("buyTitle"),"muted","small")
        add.buttons(buttons)
    end
end

-- "pvp;rep:510:6" -> readable lines
function N.ways(text)
    local out={}
    for part in (text or ""):gmatch("[^;]+") do
        local faction,standing=part:match("^rep:(%d+):(%d+)$")
        if faction then out[#out+1]=N.term("faction",tonumber(faction)).."  ·  "..L("standing"..(tonumber(standing)-1))
        else out[#out+1]=L("way_"..part) end
    end
    return out
end
-- Rating with the weights of the build in use
function describe.rating(add,id)
    local G=N.gear
    if not N.enabled("ratings") or N.combat() then return end
    local v=G.verdict(id)
    if not v then return end
    local wished=G.wished(id)
    add.head(L("ratingTitle"))
    if v.score then
        add.field("ratingFor",v.context.build.name)
        add.field("ratingScore",string.format("%.1f",v.score).."   ("..L("slot_"..v.slot)..", "..string.format(L("ratingGain"),v.gain)..")")
        if v.parts[1] then add.text(N.ui.explainStats(v.parts),"muted","small") end
        if not v.usable then add.text(L("ratingUnusable"),"accent","small") end
    else add.text(L(v.context and "ratingUnfit" or "noValues"),"muted","small") end
    if v.marks and v.marks.special then add.text(L("markSpecialLong"),"muted","small") end
    if v.marks and v.marks.random then add.text(L("markRandomLong"),"muted","small") end
    add.buttons({{label=L(wished and "wishRemove" or "wishAdd"),active=wished,run=function() G.wish(id) N.advisor.reset() end}})
end

-- NPCs -------------------------------------------------------------------
function describe.n(add,id,r,rel)
    add.text("#"..id.."   ·   "..N.summary("n",id),"muted")
    if r[8] then add.field("ctype",N.label("ctype",r[8])) end
    add.field("role",roles(r[10]))
    if r[14] then add.field("reputation",N.term("faction",r[14])) end
    if r[13] then add.field("health",r[13].."  ("..L("oneSample")..")") end
    if r[12] then add.field("respawn",duration(r[12])) end
    if rel["in"] then for _,_,d in N.links(rel["in"]) do add.link("d",d,L("inside")) end end
    add.place("n",id,rel)
    local rows={}
    for text in (rel.sells or ""):gmatch("[^;]+") do
        local item,rest=text:match("^i(%d+):?(.*)$")
        rows[#rows+1]=function()
            local cell=N.cells(rest)
            add.link("i",tonumber(item),vendorRight(cell),vendorNote(cell))
        end
    end
    add.section("sells",L("sells"),rows)
    if rel.starts then add.links("starts",L("startsQuests"),rel.starts,questRight) end
    if rel.ends then add.links("ends",L("endsQuests"),rel.ends,questRight) end
    if rel["for"] then add.links("for",L("targetOf"),rel["for"],questRight) end
    rows={}
    for spell,n,kick in (rel.cast or ""):gmatch("(%d+):?(%d*):?(%d*)") do
        rows[#rows+1]=function()
            add.out[#add.out+1]={t="link",icon="star",text=N.term("spell",tonumber(spell)),right=n~="" and n.."×" or nil,
                note=kick~="" and L("interruptible") or nil,go=function() N.spellTip(tonumber(spell)) end}
        end
    end
    add.section("cast",L("abilities"),rows,L("abilitiesRule"))
    add.section("loot",L("loot"),lootRows(add,rel.loot),L("rateRule"))
    if rel.boss then
        local text=rel.boss
        local known={}
        for _,_,i in N.links(rel.loot) do known[i]=true end
        rows={}
        for _,_,i in N.links(text) do if not known[i] then rows[#rows+1]=function() add.link("i",i,L("rateUnknown")) end end end
        add.section("boss",L("bossList"),rows)
    end
    if rel.teaches then add.links("teaches",L("teachesRecipes"),rel.teaches,function(_,i) return N.summary("r",i) end) end
end
function describe.o(add,id,r,rel)
    add.text("#"..id.."   ·   "..(N.summary("o",id) or ""),"muted")
    if r[6] then add.field("respawn",duration(r[6])) end
    add.place("o",id,rel)
    if rel.starts then add.links("starts",L("startsQuests"),rel.starts,questRight) end
    if rel.ends then add.links("ends",L("endsQuests"),rel.ends,questRight) end
    if rel["for"] then add.links("for",L("targetOf"),rel["for"],questRight) end
    add.section("loot",L("contains"),lootRows(add,rel.loot),L("rateRule"))
end

-- Quests -----------------------------------------------------------------
function describe.q(add,id,r,rel)
    add.text("#"..id.."   ·   "..N.summary("q",id),"muted")
    local state=N.questState(id)
    if state then
        local can,why=N.questBlock(id)
        add.field("status",L(states[state])..(state=="open" and (can and "  ·  "..L("canTake") or can==false and "  ·  "..L("block_"..why)) or ""))
    end
    local german=N.german()
    local text=german and r[19] or r[18]
    if text then add.text(text) elseif r[18] or r[19] then add.text((r[18] or r[19]).." ["..(r[18] and "EN" or "DE").."]") end
    if r[6] then add.field("race",mask("race",r[6])) end
    if r[7] then add.field("class",mask("class",r[7])) end
    if r[14] then add.field("skill",N.term("skill",r[14]).." "..(r[15] or "?")) end
    if r[16] then add.field("reputation",N.term("faction",r[16]).."  "..(r[17] or "")) end
    if r[10] then
        local marks={}
        for c in r[10]:gmatch(".") do marks[#marks+1]=L("flag_"..c) end
        add.text(table.concat(marks,"  ·  "),"muted","small")
    end
    if rel["in"] then for _,_,d in N.links(rel["in"]) do add.link("d",d,L("inside")) end end
    local rows={}
    for _,key in ipairs({"start","end"}) do
        for _,kind,i in N.links(rel[key]) do rows[#rows+1]=function() add.link(kind,i,L(key=="start" and "giver" or "ender"),N.where(kind,i)) end end
    end
    add.section("people",L("giverEnder"),rows)
    rows={}
    for _,key in ipairs({"kill","use","need"}) do
        for _,kind,i in N.links(rel[key]) do rows[#rows+1]=function() add.link(kind,i,L("goal_"..key)) end end
    end
    add.section("goals",L("goals"),rows)
    add.place("q",id,rel)
    if r[12] or r[13] or rel.reward or rel.rep then
        add.head(L("rewards"))
        if r[12] then add.field("xp",r[12]) end
        if r[13] then add.field("coins",N.money(r[13])) end
        for item,rest in (rel.reward or ""):gmatch("i(%d+):?([^;]*)") do
            local cell=N.cells(rest)
            add.link("i",tonumber(item),((cell[1] or 1)>1 and "× "..cell[1].."  " or "")..(cell[2]==1 and L("choice") or ""),cell[3]=="r" and L("reference") or nil)
        end
        local rep={}
        for f,v in (rel.rep or ""):gmatch("(%d+):(%-?%d+)") do rep[#rep+1]=N.term("faction",tonumber(f)).." "..string.format("%+d",v) end
        if #rep>0 then add.field("reputation",table.concat(rep,", ")) end
    end
    local path=N.chain(id)
    if #path>1 then
        rows={}
        for n,q in ipairs(path) do
            rows[#rows+1]=function() add.link("q",q,questRight(nil,q),nil,{text=n..".  "..N.name("q",q),role=q==id and "accent" or "ink",icon=N.questState(q)=="done" and "check" or "quest"}) end
        end
        add.section("chain",L("chain"),rows)
    end
    if N.count(rel.any)+N.count(rel.all)>1 then
        add.links("before",L(rel.all and "beforeAll" or "beforeAny"),rel.all or rel.any,questRight)
    end
    if N.count(rel.follow)>1 then add.links("follow",L("follow"),rel.follow,questRight) end
    if rel.exclusive then add.links("exclusive",L("exclusive"),rel.exclusive,questRight) end
end

-- Recipes ----------------------------------------------------------------
function describe.r(add,id,r,rel)
    add.text("#"..id.."   ·   "..N.term("skill",r[3]),"muted")
    local known=N.recipeKnown(id)
    add.field("status",known and L("known") or L(known==false and "notKnown" or "knownUnclear"))
    local at,guess=N.learnAt(r)
    if at then add.field("learnAt",(guess and "?  ("..string.format(L("learnGuess"),at)..")" or at)..(N.player.skills[r[3]] and "  ("..L("you").." "..N.player.skills[r[3]]..")" or "")) end
    if r[5] then add.field("skillSteps",table.concat({r[5] or "?",r[6] or "?",r[7] or "?"}," / ")) end
    if r[8] then add.head(L("product")) add.link("i",r[8],(r[9] or 1)>1 and "× "..r[9] or nil) end
    local rows={}
    for item,n in (rel.mats or ""):gmatch("i(%d+):(%d+)") do rows[#rows+1]=function() add.link("i",tonumber(item),"× "..n) end end
    add.section("mats",L("materials"),rows)
    describe.work(add,id)
    if rel.books then add.links("books",L("learnBook"),rel.books) end
    if rel.trainers then
        add.links("trainers",L("learnTrainer"),rel.trainers,function(_,i) return N.where("n",i) end)
    end
    if not rel.books and not rel.trainers then add.head(L("sources")) add.text(L("noTeacher"),"muted") end
end
-- Who can craft it, what it costs and what it earns
function describe.work(add,id)
    local C,E=N.craft,N.economy
    if N.enabled("characters") then
        local makers=C.makers(id)
        if #makers>0 then add.field("makers",table.concat(makers,", ")) end
    end
    if N.enabled("economy") then
        local v=E.recipe(id)
        add.head(L("costTitle"))
        if #v.missing>0 then
            local names={}
            for i=1,math.min(3,#v.missing) do names[i]=N.name("i",v.missing[i]) end
            add.text(string.format(L("costMissing"),table.concat(names,", ")..(#v.missing>3 and " …" or "")),"muted","small")
        else add.field("costMaterials",N.money(math.ceil(v.cost))) end
        if v.market then add.field("incomeMarket",N.money(math.floor(v.market)).."  ·  "..E.priceNote(v.price)) end
        if v.vendor then add.field("incomeVendor",N.money(math.floor(v.vendor))) end
        if v.profit then add.field("profit",N.signed(v.profit)) end
    end
    if N.enabled("crafting") then
        local e=C.entry(id)
        add.text(L("queueTitle")..(e and ":  "..e.n or "").."  ·  "..string.format(L("possibleNow"),C.possible(id)),"muted","small")
        local list={}
        for _,n in ipairs({1,5,20}) do list[#list+1]={label="+"..n,tip=L("queueAdd"),run=function() C.add(id,n) end} end
        if e then list[#list+1]={label=L("queueRemove"),active=true,run=function() C.set(id,0) end} end
        add.buttons(list)
    end
end

-- Dungeons and raids -----------------------------------------------------
function describe.d(add,id,r,rel,ctx)
    add.text(N.summary("d",id),"muted")
    add.text(L("levelRule"),"muted","small")
    add.place("d",id,rel,L("entrance"))
    local f=ctx.filters or {}
    if f.dslot or f.dquality then add.text(L("lootFilter").."  ·  "..(f.dslot and N.label("slot",f.dslot) or "").." "..(f.dquality and N.label("quality",f.dquality) or ""),"accent","small") end
    if rel.bosses then
        add.head(L("bosses").."  ("..N.count(rel.bosses:gsub(",[^;]*",""))..")")
        local n=0
        for group in rel.bosses:gmatch("[^;]+") do
            n=n+1
            local who,_,items=group:match("^([^:]*):?([^:]*):?(.*)$")
            for npc in who:gmatch("n(%d+)") do
                local key="boss"..npc
                local loot={}
                for i in items:gmatch("i(%d+)") do
                    i=tonumber(i)
                    local row=N.row("i",i)
                    if row and (not f.dslot or row[8]==f.dslot) and (not f.dquality or row[3]==f.dquality) then loot[#loot+1]=i end
                end
                npc=tonumber(npc)
                add.link("n",npc,L("level").." "..range(unpack({N.row("n",npc)[5],N.row("n",npc)[6]},1,2)),nil,{icon="boss",text=n..".  "..N.name("n",npc)})
                if #loot>0 then
                    local open=ctx.open[key] or (f.dslot or f.dquality) and ctx.open[key]~=false
                    add.buttons({{label=L(open and "hideLoot" or "showLoot").." ("..#loot..")",run=function() ctx.open[key]=not open end}})
                    if open then
                        local rates={}
                        for _,_,i,rest in N.links(N.rel("n",npc).loot) do rates[i]=N.cells(rest) end
                        for _,i in ipairs(loot) do
                            local right=rates[i] and lootNote(rates[i],N.row("i",i),N.rel("i",i)) or L("rateUnknown")
                            add.link("i",i,right,nil,{indent=20})
                        end
                    end
                end
            end
        end
    end
    if rel.rares then add.links("rares",L("rares"),rel.rares) end
    if rel.quests then add.links("quests",L("dungeonQuests"),rel.quests,questRight) end
end

-- Zones ------------------------------------------------------------------
function describe.z(add,id,r,rel)
    add.text(N.summary("z",id)..(r[5] and r[3] and r[3]~=947 and "  ·  "..N.name("z",r[3]) or ""),"muted")
    if r[5] then add.text(L("zoneRule"),"muted","small") end
    if N.enabled("map") then
        add.head(L("layers"))
        local list={}
        for _,layer in ipairs(N.map.layers) do
            local on=N.cfg.layers[layer.key]
            list[#list+1]={label=L("layer_"..layer.key),active=on,run=function() N.cfg.layers[layer.key]=not on N.map.refresh() end}
        end
        add.buttons(list)
    end
    add.links("d",L("dungeons"),rel.d,function(_,i) return N.summary("d",i) end)
    local function jump(page,filter,label) return {label=label,run=function() N.ui.browse(page,filter) end} end
    local lists={}
    if N.enabled("npcs") then
        lists[1]=jump("npcs",{zone=id},L("npcs").." ("..N.count(rel.n)..")")
        lists[2]=jump("vendors",{zone=id},L("vendors"))
    end
    if N.enabled("quests") then lists[#lists+1]=jump("quests",{qzone=id},L("quests").." ("..N.count(rel.q)..")") end
    if #lists>0 then add.head(L("inZone")) add.out[#add.out+1]={t="buttons",list=lists,refresh=false} end
    local nodes={}
    for _,_,o in N.links(rel.o) do
        local row=N.row("o",o)
        if row and (row[3]=="herb" or row[3]=="ore" or row[3]=="pool") then
            nodes[#nodes+1]={o,row[4] or 0}
        end
    end
    table.sort(nodes,function(a,b) if a[2]~=b[2] then return a[2]<b[2] end return a[1]<b[1] end)
    local rows={}
    for _,v in ipairs(nodes) do rows[#rows+1]=function() add.link("o",v[1],N.summary("o",v[1])) end end
    add.section("nodes",L("gathering"),rows)
end

local evidence={n=11,o=5,q=11,r=10,d=6}
local own={t=true,a=true,b=true,g=true}
-- ctx: {open={}, filters={}} belongs to the visible page. Returns entries, title, icon file or glyph.
function N.details(kind,id,ctx)
    ctx=ctx or {open={}}
    ctx.open=ctx.open or {}
    local row=N.row(kind,id)
    if not row then return {{t="text",text=L("missing")}},"#"..id end
    local add=builder(ctx)
    function add.place(k,i,rel,title)
        if not N.enabled("map") then return end
        local s,spots=N.place(k,i)
        if not s then return end
        add.head(title or L("position"))
        local maps,order={},{}
        for _,p in ipairs(spots) do
            if not maps[p[1]] then maps[p[1]]={n=0,seen=0,x=p[2],y=p[3]} order[#order+1]=p[1] end
            local m=maps[p[1]]
            m.n,m.seen=m.n+1,m.seen+(p[4] and 1 or 0)
        end
        for n,ui in ipairs(order) do
            if n>5 then add.text(string.format(L("moreHidden"),#order-5),"muted","small") break end
            local m=maps[ui]
            add.link("z",ui,string.format("%.1f, %.1f",m.x*100,m.y*100)..(m.n>1 and "  ·  "..m.n.." "..L("spots") or ""),
                m.seen>0 and string.format(L("spotsSeen"),m.seen) or L("posListed"))
        end
    end
    describe[kind](add,id,row,N.rel(kind,id),ctx)
    add.head(L("data"))
    local e=evidence[kind] and row[evidence[kind]]
    if e then add.text(L("evidence_"..e)) elseif kind=="i" then add.text(L(row[22]:find("f") and "evidence_client" or row[22]:find("s") and "evidence_sim" or "evidence_match")) end
    if own[kind] or kind=="i" and (N.rel("i",id).l or N.rel("i",id).how or N.rel("i",id).st) then
        add.text("WoWSims Forever (MIT)  ·  github.com/wowsims/forever","muted","small")
        if own[kind] then return add.out,N.title(row),N.picture(kind,row) end
    end
    add.text("ForeverDB (Fatedfr) "..N.pack("i").date.."  ·  WowAddons Community "..N.pack("i").pack,"muted","small")
    return add.out,N.title(row),kind=="i" and row[9] or nil
end

function N.link()
    local insert = ChatFrameUtil and ChatFrameUtil.InsertLink or ChatEdit_InsertLink
    if not N.currentLink or not call(insert,N.currentLink) then print("Forever Nexus · "..L("chat")) end
end
function N.spellTip(id)
    GameTooltip:SetOwner(UIParent,"ANCHOR_CURSOR")
    if not call(GameTooltip.SetSpellByID,GameTooltip,id) then GameTooltip:SetText(N.term("spell",id)) end
    GameTooltip:Show()
end
-- First known source as a single line. first: relation to prefer
function N.sourceLine(id,first)
    local rel=N.rel("i",id)
    for _,key in ipairs({first or "d","d","v","b","q","c"}) do
        local _,kind,i,rest=N.links(rel[key])()
        if kind then
            local name=N.peek(kind,i)
            local text=L("source_"..key)..(name and "  ·  "..N.title(name) or "")
            if key=="d" then text=text.."  ·  "..lootNote(N.cells(rest),N.peek("i",id),rel) end
            local n=N.count(rel[key])
            return text..(n>1 and "  (+"..(n-1)..")" or "")
        end
    end
    for _,kind,i in N.links(rel.l) do
        local name=N.peek(kind,i)
        if name then return N.title(name).."  ·  "..L("source_l") end
    end
    if rel.how then return N.ways(rel.how)[1] end
end
