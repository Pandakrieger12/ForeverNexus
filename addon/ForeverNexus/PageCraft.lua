local _, N = ...
local U, L = N.ui, N.L
local K, E, C, A = N.stock, N.economy, N.craft, N.advisor
-- Professions: skill route, order list, shopping list, pairs and gathering routes.
local P = {icon="recipe",module="crafting",key="queue",stock=true}
U.views.crafting = P
U.crafting = P

local function money(v) return N.money(math.max(0,math.floor(v+.5))) end
local function join(...)
    local out={}
    for i=1,select("#",...) do local v=select(i,...) if v and v~="" then out[#out+1]=v end end
    return table.concat(out,"  ·  ")
end
local function redraw() if P.frame and P.frame:IsVisible() then P.draw(true) end end
function P.select(key)
    P.key=key
    P.redraw=nil
    if P.frame and P.frame:IsVisible() then P.draw() end
end

-- Left --------------------------------------------------------------------
local function own()
    local out={}
    for id,rank in pairs(N.player.skills) do if K.professions[id] then out[#out+1]={id=id,rank=rank} end end
    table.sort(out,function(a,b)
        if (A.primary[a.id] or false)~=(A.primary[b.id] or false) then return A.primary[a.id]==true end
        return a.id<b.id
    end)
    return out
end
P.own=own
local function menu()
    local list={{t="title",text=L("crafting")}}
    local function entry(key,text,right,icon,note)
        list[#list+1]={t="link",text=text,right=right,icon=icon,note=note,active=P.key==key,go=function() P.select(key) end}
    end
    local mine=own()
    for _,p in ipairs(mine) do
        local cap=N.player.caps and N.player.caps[p.id] or 300
        list[#list+1]={t="link",text=N.term("skill",p.id),right=p.rank.." / "..cap,icon=C.gathering[p.id] and "node" or "recipe",active=P.key==p.id,go=function() P.select(p.id) end}
    end
    if #mine==0 then list[#list+1]={t="text",text=L("noJobs"),role="muted"} end
    list[#list+1]={t="head",text=L("planning")}
    entry("queue",L("queueTitle"),tostring(#C.queue()),"check")
    local plan=N.pack("i") and N.pack("r") and C.plan()
    entry("buy",L("buyTitle"),plan and tostring(plan.missing) or "–","vendor")
    entry("pairs",L("pairsTitle"),nil,"star")
    local friends=N.enabled("characters") and K.list() or {}
    local any
    for _,c in ipairs(friends) do
        if not c.own then
            local names={}
            for id,rank in pairs(c.data.skills or {}) do if A.primary[id] then names[#names+1]=N.term("skill",id).." "..rank end end
            table.sort(names)
            if #names>0 then
                if not any then any=true list[#list+1]={t="head",text=L("otherCharacters")} end
                list[#list+1]={t="link",icon="npc",text=c.data.name or c.key,note=table.concat(names,", ")..(c.reach and "" or "  ·  "..L("outOfReach")),go=function() U.characters.select(c.key) U.show("characters") end}
            end
        end
    end
    return list
end

-- Lists -------------------------------------------------------------------
local function wayText(e)
    local b=e.best
    if not b then return L("priceMissing") end
    local text=L("way_"..b.way).." "..money(b.v)
    local out={text}
    for _,w in ipairs(E.ways(e.id)) do
        if w.way~=b.way and w.v then out[#out+1]=L("way_"..w.way).." "..money(w.v) end
    end
    if b.weak then out[#out+1]=L(b.reference and "reference" or "stock_limited") end
    return table.concat(out,"  ·  ")
end
local function queueView()
    local list={{t="title",text=L("queueTitle")},{t="text",text=L("queueNote"),role="muted",font="small"}}
    local queue=C.queue()
    list[#list+1]={t="buttons",refresh=false,list={{label=L("queueFind"),run=function() U.browse("recipes",{known="known"}) end},
        {label=L("queueTwinks"),enabled=N.enabled("characters") and #K.friends()>0,run=function() U.browse("recipes",{known="twinks"}) end}}}
    if #queue==0 and next(E.book().need)==nil then
        list[#list+1]={t="text",text=L("queueEmpty"),role="muted"}
        return list
    end
    for _,e in ipairs(queue) do
        if N.row("r",e.r) then
            local who=C.makers(e.r)
            list[#list+1]={t="link",kind="r",id=e.r,right="× "..e.n,note=join(string.format(L("possibleNow"),C.possible(e.r)),#who>0 and table.concat(who,", ") or L("notKnown")),
                act={icon="close",tip=L("queueRemove"),run=function() C.set(e.r,0) P.left:refresh() end}}
            list[#list+1]={t="buttons",list={{label="-1",run=function() C.add(e.r,-1) P.left:refresh() end},{label="+1",run=function() C.add(e.r,1) P.left:refresh() end},{label="+5",run=function() C.add(e.r,5) P.left:refresh() end}}}
        end
    end
    local plan=C.plan()
    list[#list+1]={t="toggle",label=L("subcraft"),value=N.cfg.subcraft,set=function(v) N.cfg.subcraft=v C.changed() P.left:refresh() end}
    if #plan.steps>#queue then
        list[#list+1]={t="head",text=L("stepsTitle")}
        for i,s in ipairs(plan.steps) do
            list[#list+1]={t="link",kind="r",id=s.r,text=i..".  "..N.name("r",s.r),right="× "..s.n,note=s.sub and L("stepSub") or nil}
        end
    end
    list[#list+1]={t="head",text=L("materials")}
    for _,e in ipairs(plan.lines) do
        list[#list+1]={t="link",kind="i",id=e.id,right=(e.need-e.missing).." / "..e.need,role=e.missing>0 and "ink" or "muted",
            note=join(e.own>0 and string.format(L("fromOwn"),e.own),e.away>0 and string.format(L("fromTwinks"),e.away),e.made>0 and string.format(L("fromCraft"),e.made),e.missing>0 and string.format(L("fromMissing"),e.missing))}
    end
    if plan.missing>0 and N.enabled("economy") then
        list[#list+1]={t="field",label=L("missingCost"),value=money(plan.cost)..(plan.unpriced>0 and "  ·  "..string.format(L("unpriced"),plan.unpriced) or "")}
    end
    list[#list+1]={t="buttons",list={{label=L("buyTitle"),run=function() P.select("buy") end},{label=L("listsClear"),run=function() C.clear() P.left:refresh() end}}}
    return list
end
local order={"vendor","market","craft","gather","farm","other"}
local function buyView()
    local list={{t="title",text=L("buyTitle")},{t="text",text=L("buyNote"),role="muted",font="small"}}
    local groups,all=C.shopping()
    if #all==0 then
        list[#list+1]={t="text",text=L(#C.plan().lines>0 and "buyDone" or "buyEmpty")}
        return list
    end
    local need=E.book().need
    for _,key in ipairs(order) do
        local group=groups[key]
        if #group>0 then
            local sum=0
            for _,e in ipairs(group) do sum=sum+(e.cost or 0) end
            list[#list+1]={t="head",text=L("buy_"..key)..(sum>0 and "  ·  "..money(sum) or "")}
            for _,e in ipairs(group) do
                local note, kind, id
                if key=="vendor" then kind,id="n",e.best.npc note=join(N.name("n",id),N.where("n",id))
                elseif key=="gather" then
                    local s=C.source(e.id)
                    kind,id="o",s.o
                    note=join(N.name("o",id),N.where("o",id))
                elseif key=="farm" then
                    local f=N.farm(e.id)[1]
                    kind,id=f.kind,f.id
                    note=join(N.name(kind,id),string.format(L("farmLoots"),e.missing/f.rate),N.where(kind,id))
                elseif key=="other" then note=N.sourceLine(e.id) or L("noSource") end
                local act
                if kind and N.enabled("map") and N.place(kind,id) then act={icon="pin",tip=L("waypoint"),run=function() N.map.go(kind,id) end}
                elseif need[e.id] then act={icon="close",tip=L("remove"),run=function() C.need(e.id,0) P.left:refresh() end} end
                list[#list+1]={t="link",kind="i",id=e.id,right="× "..e.missing..(e.cost and "  ·  "..money(e.cost) or ""),note=join(note,N.enabled("economy") and (e.best and wayText(e)) or nil),act=act}
            end
        end
    end
    local plan=C.plan()
    list[#list+1]={t="gap"}
    if N.enabled("economy") then
        list[#list+1]={t="field",label=L("total"),value=money(plan.cost)..(plan.unpriced>0 and "  ·  "..string.format(L("unpriced"),plan.unpriced) or "")}
        list[#list+1]={t="buttons",list={{label=L("sendAuctionator"),enabled=E.canSend(),tip=L("sendTip"),run=function()
            print("Forever Nexus · "..L(E.send(all) and "sent" or "sendFailed"))
        end}}}
    end
    local lines={}
    for i,e in ipairs(all) do lines[i]=e.n.."x "..N.name("i",e.id) end
    list[#list+1]={t="input",label=L("copyList"),value=table.concat(lines,", "),copy=true}
    return list
end

-- Skill -------------------------------------------------------------------
local function routeView(list,skill)
    local rank=N.player.skills[skill] or 1
    local cap=N.player.caps and N.player.caps[skill]
    local options={}
    for _,v in ipairs({75,150,225,300}) do if v>rank then options[#options+1]={v,tostring(v)} end end
    if #options==0 then list[#list+1]={t="text",text=L("routeDone")} return end
    list[#list+1]={t="head",text=L("routeTitle")}
    local want=P.target
    if not want or want<=rank then want=options[1][1] end
    list[#list+1]={t="choice",label=L("routeTo"),options=options,value=want,set=function(v) P.target=v end}
    if cap and cap>0 and cap<want then list[#list+1]={t="text",text=string.format(L("routeCap"),cap),role="accent",font="small"} end
    local r=C.route(skill,want,redraw)
    if not r then list[#list+1]={t="text",text=L(N.combat() and "combat" or "working"),role="muted"} return end
    list[#list+1]={t="text",text=L("routeNote"),role="muted",font="small"}
    if skill==186 then list[#list+1]={t="text",text=L("routeMining"),role="muted",font="small"} end
    for _,s in ipairs(r.list) do
        if s.gap then list[#list+1]={t="text",text=string.format(L("routeGap"),s.from,s.to),role="accent"}
        else list[#list+1]={t="link",kind="r",id=s.r,right=s.from.."–"..s.to.."  ·  × "..s.crafts,
            note=join(L("how_"..s.how),s.cost and money(s.cost) or L("priceMissing")),act={icon="check",tip=L("routeTake"),run=function() C.add(s.r,s.crafts) P.left:refresh() end}} end
    end
    if r.crafts>0 then
        if N.enabled("economy") then list[#list+1]={t="field",label=L("costMaterials"),value=(r.priced and "" or L("atLeast").." ")..money(r.cost)} end
        list[#list+1]={t="buttons",list={{label=L("routeAll"),tip=L("routeAllTip"),run=function()
            for _,s in ipairs(r.list) do if s.r then C.add(s.r,s.crafts) end end
            P.select("queue")
        end}}}
    end
end
local function fieldView(list,skill)
    list[#list+1]={t="head",text=L("fieldsTitle")}
    list[#list+1]={t="text",text=L("fieldsNote"),role="muted",font="small"}
    local trip=C.trip
    if trip then
        list[#list+1]={t="text",text=string.format(L("tripNow"),N.name("z",trip.zone),trip.at,#trip.points),role="accent"}
        list[#list+1]={t="buttons",list={{label=L("back"),run=function() C.go(-1) end},{label=L("tripNext"),active=true,run=function() C.go(1) end},
            {label=L("showMap"),run=function()
                local nodes={}
                for o in pairs(trip.nodes) do nodes[#nodes+1]={kind="o",id=o} end
                N.map.show("z",trip.zone,nodes)
            end},{label=L("tripEnd"),run=function() C.trip=nil N.map.focus=nil N.map.refresh() end}}}
    end
    local fields=C.fields(skill)
    if #fields==0 then list[#list+1]={t="text",text=L("fieldsNone"),role="muted"} end
    for i,z in ipairs(fields) do
        if i>12 then break end
        local names={}
        for o,n in pairs(z.nodes) do names[#names+1]={N.name("o",o),n} end
        table.sort(names,function(a,b) if a[2]~=b[2] then return a[2]>b[2] end return a[1]<b[1] end)
        for n,v in ipairs(names) do names[n]=v[1].." "..v[2] end
        for n=#names,6,-1 do names[n]=nil end
        list[#list+1]={t="link",kind="z",id=z.zone,active=trip and trip.zone==z.zone or false,right=string.format(L("fieldsSpots"),z.spots),note=table.concat(names,", "),
            go=function() U.open("z",z.zone) end,act={icon="pin",tip=L("tripStart"),run=function() C.travel(z.zone,z.nodes) end}}
    end
end
local function skillView()
    local skill=P.key
    local rank=N.player.skills[skill]
    local list={{t="title",text=N.term("skill",skill)}}
    if not rank then list[2]={t="text",text=L("notLearnedJob"),role="muted"} return list end
    local cap=N.player.caps and N.player.caps[skill]
    list[2]={t="bar",label=L("skill"),value=rank/300,text=rank.." / 300"}
    if cap and cap<300 and rank>=cap-10 then list[#list+1]={t="text",text=string.format(L("capSoon"),cap),role="accent"} end
    if not (N.pack("r") and N.pack("i") and N.pack("o")) then list[#list+1]={t="text",text=L(N.combat() and "combat" or "missing"),role="muted"} return list end
    local crafts={}
    for _,s in ipairs(C.skills) do crafts[s]=true end
    if crafts[skill] then
        local r=A.recipes(skill)
        list[#list+1]={t="bar",label=L("recipesKnown"),value=r.all>0 and r.known/r.all or 0,text=r.known.." / "..r.all}
        if r.known==0 then list[#list+1]={t="text",text=L("knownUnclear"),role="muted",font="small"} end
        if #r.learn>0 then
            list[#list+1]={t="buttons",refresh=false,list={{label=string.format(L("learnNow"),#r.learn),run=function() U.browse("recipes",{skill=skill,known="learnable",taught="trainer"}) end}}}
        end
        routeView(list,skill)
        list[#list+1]={t="buttons",refresh=false,list={{label=string.format(L("allRecipes"),r.all),run=function() U.browse("recipes",{skill=skill}) end}}}
    end
    if C.gathering[skill] then fieldView(list,skill)
    elseif not crafts[skill] then list[#list+1]={t="text",text=L("noRoute"),role="muted"} end
    if N.enabled("guides") then
        for _,id in ipairs(N.pack("g") and N.pack("g").order.g.id or {}) do
            if N.row("g",id)[5]==skill then list[#list+1]={t="link",kind="g",id=id,note=L("guideNote")} end
        end
    end
    return list
end
local function pairsView()
    local list={{t="title",text=L("pairsTitle")},{t="text",text=string.format(L("pairsNote"),N.player.class or "?"),role="muted",font="small",after=8}}
    if not (N.pack("r") and N.pack("i")) then list[#list+1]={t="text",text=L(N.combat() and "combat" or "missing"),role="muted"} return list end
    for _,c in ipairs(C.pairs()) do
        local have,partner=N.player.skills[c.skill],c.partner and N.player.skills[c.partner]
        list[#list+1]={t="link",icon="recipe",text=N.term("skill",c.skill)..(c.partner and "  +  "..N.term("skill",c.partner) or ""),active=have~=nil and (not c.partner or partner~=nil),
            right=string.format(L("pairsWear"),c.wear),go=function() U.browse("recipes",{skill=c.skill}) end,
            note=c.partner and string.format(L("pairsFeed"),100*c.share+.5,N.term("skill",c.partner)) or L("pairsFree")}
    end
    list[#list+1]={t="head",text=L("pairsGather")}
    list[#list+1]={t="text",text=L("pairsGatherNote")}
    return list
end

function P.draw(keep)
    if not N.pack("i") and P.key~="pairs" then
        local function empty() return {{t="title",text=L("crafting")},{t="text",text=L(N.combat() and "combat" or "missing"),role="muted"}} end
        P.left:show(menu,keep) P.right:show(empty) return
    end
    P.left:show(menu,keep)
    P.right:show(P.key=="queue" and queueView or P.key=="buy" and buyView or P.key=="pairs" and pairsView or skillView,keep)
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
function P.show(keep)
    -- A profession that was unlearned leaves no empty page.
    if type(P.key)=="number" and not N.player.skills[P.key] then P.key="queue" end
    P.draw(keep)
end
function P.theme() P.draw(true) end
