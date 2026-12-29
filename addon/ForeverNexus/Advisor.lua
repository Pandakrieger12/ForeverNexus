local _, N = ...
N.area = "assistant"
local L, X, G = N.L, N.talents, N.gear
-- Collects recommendations. Every entry says why it is there and can be hidden until the next level.
local A = {sources={}}
N.advisor = A
-- group: goal that raises the entry. needs: module that supplies it. fn(add) runs inside a background job.
function A.source(key,needs,group,fn) A.sources[#A.sources+1]={key=key,needs=needs,group=group,fn=fn} end

local function level() return N.player.level or 1 end
local function goal(key) return type(N.char.play.goals)=="table" and N.char.play.goals[key]==true end
local function text(key,...) return string.format(L(key),...) end

-- Quest facts, collected once per refresh
local function quests()
    local out={ready={},open={},active=0,done=0,zones={}}
    local d=N.whole("q")
    if not d then return out end
    local n=0
    for _,id in ipairs(d.order.q.level) do
        n=n+1
        local r=d.rows.q[id]
        local state=N.questState(id)
        if state=="ready" then out.ready[#out.ready+1]=id
        elseif state=="active" then out.active=out.active+1
        elseif state=="done" then out.done=out.done+1
        elseif state=="open" and r[3] and r[3]>=level()-6 and r[3]<=level()+3 and not (r[10] or ""):find("e",1,true) and N.questBlock(id)==true then
            out.open[id]=true
        end
        if n%25==0 then N.pause() end
    end
    return out
end
-- Zones by quests that can be taken now: {id, open quests, fits}. Without quest facts only the level counts.
local function zones(facts)
    local out,d={},N.whole("z")
    if not d then return out end
    for id,r in pairs(d.rows.z) do
        if r[4]==3 and r[5] then
            local open=0
            for _,_,q in N.links(N.rel("z",id).q) do if facts.open[q] then open=open+1 end end
            local fits=r[5]<=level()+2 and (r[6] or r[5])>=level()-1
            if open>0 or fits then out[#out+1]={id=id,open=open,fits=fits,score=open+(fits and 6 or 0)} end
        end
        N.pause()
    end
    table.sort(out,function(a,b) if a.score~=b.score then return a.score>b.score end return a.id<b.id end)
    return out
end
-- Dungeons in reach with the number of listed upgrades
local function dungeons(plan)
    local out,d={},N.whole("d")
    if not d then return out end
    for id,r in pairs(d.rows.d) do
        local low,high=r[4],r[5] or r[4] and r[4]+4
        if low and level()>=low-1 and (level()<=high+2 or r[3]==1) then
            local entry={id=id,raid=r[3]==1,low=low,high=high,upgrades={},quests=0}
            if plan then
                for i in (N.rel("d",id).bosses or ""):gmatch("i(%d+)") do
                    i=tonumber(i)
                    local row=N.row("i",i)
                    for _,key in ipairs(row and G.byType[row[8]] or {}) do
                        if G.usable(i,row) and G.fits(plan.context,key,i,row) then
                            local slot=plan.slots[key]
                            local w=slot.worn[1]
                            local worst=w and w.score or 0
                            if slot.worn[2]~=nil then worst=math.min(worst,slot.worn[2] and slot.worn[2].score or 0) end
                            if key=="main" and row[8]==17 then worst=plan.hands.worn end
                            local score=G.score(G.values(i),plan.context,G.slot[key].slots[1],w and w.used)
                            if score and not slot.vague and score>worst*1.02+.5 then
                                if entry.upgrades[#entry.upgrades]~=i then entry.upgrades[#entry.upgrades+1]=i end
                                break
                            end
                        end
                    end
                end
            end
            for _,_,q in N.links(N.rel("d",id).quests) do
                if N.questState(q)=="open" and N.questBlock(q)==true or N.questState(q)=="active" then entry.quests=entry.quests+1 end
            end
            out[#out+1]=entry
        end
        N.pause()
    end
    table.sort(out,function(a,b)
        local x,y=#a.upgrades+a.quests*2,#b.upgrades+b.quests*2
        if x~=y then return x>y end
        if a.low~=b.low then return a.low>b.low end
        return a.id<b.id
    end)
    return out
end
A.dungeons=dungeons
local crafting={[164]=true,[165]=true,[171]=true,[197]=true,[202]=true,[333]=true,[185]=true,[129]=true}
local primary={[164]=true,[165]=true,[171]=true,[197]=true,[202]=true,[333]=true,[182]=true,[186]=true,[393]=true}
A.crafting,A.primary=crafting,primary
-- Recipes that still raise the skill, and trainer recipes that can be learned now
function A.recipes(skill)
    local rank=N.player.skills[skill]
    local d=N.whole("r")
    local out={useful={},learn={},all=0,known=0}
    if not d then return out end
    local n=0
    for id,r in pairs(d.rows.r) do
        if r[3]==skill then
            out.all=out.all+1
            local known=N.recipeKnown(id)
            if known then out.known=out.known+1 end
            if rank then
                if (N.learnAt(r) or 0)<=rank and (r[7] or 0)>rank then
                    local chance=rank<(r[5] or 0) and 1 or rank<(r[6] or 0) and 2 or 3
                    out.useful[#out.useful+1]={id=id,known=known,chance=chance,mats=N.count(N.rel("r",id).mats)}
                end
                if known==false and r[4] and N.learnAt(r)<=rank and N.rel("r",id).trainers then out.learn[#out.learn+1]=id end
            end
        end
        n=n+1
        if n%80==0 then N.pause() end
    end
    table.sort(out.useful,function(a,b)
        if (a.known==true)~=(b.known==true) then return a.known==true end
        if a.chance~=b.chance then return a.chance<b.chance end
        if a.mats~=b.mats then return a.mats<b.mats end
        return a.id<b.id
    end)
    table.sort(out.learn)
    return out
end

-- Sources ----------------------------------------------------------------
A.source("talent","classes",nil,function(add)
    local step,build,state=X.next()
    if not state or state.unspent==0 or not step then return end
    local r=N.row("t",step.id)
    add{priority=100,icon=r[11],title=text("adv_talent",N.title(r),step.rank,r[8]),reason=text("adv_talent_why",state.unspent,build.name),go=function() N.ui.show("talents") end}
end)
A.source("direction","classes",nil,function(add)
    local _,_,fixed,d=X.direction()
    if fixed or not d or N.char.build or d.certainty=="sure" and not d.roleOpen then return end
    if d.certainty=="none" and level()<X.first then return end
    add{priority=70,icon="star",title=L("adv_direction"),reason=L("adv_direction_"..(d.roleOpen and d.certainty~="unclear" and "role" or d.certainty)),go=function() N.ui.show("talents") end}
end)
A.source("ready","quests","level",function(add,facts)
    local n=#facts.quests.ready
    if n==0 then return end
    local first=facts.quests.ready[1]
    local _,kind,id=N.links(N.rel("q",first)["end"])()
    add{priority=90,icon="check",kind="q",id=first,title=n==1 and text("adv_ready",N.name("q",first)) or text("adv_ready_more",N.name("q",first),n-1),
        reason=L("adv_ready_why")..(kind and N.where(kind,id) and "  ·  "..N.name(kind,id)..", "..N.where(kind,id) or "")}
end)
A.source("trainer","classes",nil,function(add)
    local list,cost=X.trainable()
    if not list or #list==0 then return end
    local names={}
    for i=1,math.min(3,#list) do names[i]=N.name("a",list[i].id) end
    add{priority=80,icon=N.row("a",list[1].id)[8],title=text("adv_trainer",#list),reason=table.concat(names,", ")..(#list>3 and " …" or "").."  ·  "..text("adv_trainer_why",N.money(cost)),
        go=function() N.ui.browse("classes",{gclass=X.class(),learn="learnable"}) end}
end)
A.source("chain","quests",nil,function(add)
    for token in pairs(N.char.favorites) do
        local q=tonumber(token:match("^q(%d+)$"))
        if q and N.questState(q)=="open" then
            local _,why=N.questBlock(q)
            if why=="before" then
                for _,step in ipairs(N.chain(q)) do
                    if step~=q and N.questState(step)~="done" then
                        add{key="chain"..q,priority=65,icon="quest",kind="q",id=step,title=text("adv_chain",N.name("q",step)),reason=text("adv_chain_why",N.name("q",q))}
                        break
                    end
                end
            end
        end
    end
end)
A.source("gear","ratings",nil,function(add,facts)
    local plan=facts.plan
    if not plan then return end
    local list={}
    for _,s in ipairs(G.slots) do
        local e=plan.slots[s.key]
        if e.upgrades[1] and not e.vague then list[#list+1]={slot=s,e=e,best=e.upgrades[1]} end
    end
    -- An easy source counts more than the last point of rating.
    local ease={quest=1.3,vendor=1.3,craft=1.1,mob=.9,world=.6,dungeon=1,listed=.5,raid=.5,pvp=.5}
    for _,v in ipairs(list) do v.weight=v.best.gain*(ease[v.best.origin] or .5) end
    table.sort(list,function(a,b) if a.weight~=b.weight then return a.weight>b.weight end return a.slot.key<b.slot.key end)
    for i=1,math.min(3,#list) do
        local v=list[i]
        local source=G.sourceText(v.best)
        add{key="gear"..v.slot.key,priority=62-i*2,kind="i",id=v.best.id,title=text("adv_gear",L("slot_"..v.slot.key),N.name("i",v.best.id)),
            reason=text(v.e.worn[1] and "adv_gear_why" or "adv_gear_empty",v.best.gain).."  ·  "..source,
            go=function() N.ui.gear.select(v.slot.key) N.ui.show("gear") end}
    end
end)
A.source("zone","quests","level",function(add,facts)
    if level()>=60 then return end
    for i=1,2 do
        local z=facts.zones[i]
        if z and (i==1 or z.open>=4) then
            local r=N.row("z",z.id)
            add{key="zone"..z.id,priority=56-i*4,icon="map",kind="z",id=z.id,title=text("adv_zone",N.name("z",z.id)),
                reason=text("adv_zone_why",z.open,r[5],r[6] or r[5]),go=function() N.ui.browse("quests",{qzone=z.id,status="available"}) end}
        end
    end
end)
A.source("dungeon","dungeons","dungeons",function(add,facts)
    local n=0
    for _,d in ipairs(facts.dungeons) do
        if not d.raid and (#d.upgrades>0 or d.quests>0) and n<2 then
            n=n+1
            add{key="dungeon"..d.id,priority=50-n*3,icon="dungeon",kind="d",id=d.id,title=text("adv_dungeon",N.name("d",d.id)),reason=text("adv_dungeon_why",#d.upgrades,d.quests)}
        end
    end
end)
A.source("raid","dungeons","raids",function(add,facts)
    if level()<60 then return end
    local build=X.build()
    local cells,have=G.reference(build)
    if cells and have<#cells then
        add{priority=55,icon="dungeon",title=text("adv_set",have,#cells),reason=text("adv_set_why",build.name),go=function() N.ui.gear.select("set") N.ui.show("gear") end}
    end
end)
A.source("profession","recipes","professions",function(add)
    local main,n=0,0
    for skill,rank in pairs(N.player.skills) do
        if primary[skill] then main=main+1 end
        if crafting[skill] and n<2 then
            local r=A.recipes(skill)
            if #r.learn>0 then
                n=n+1
                add{key="learn"..skill,priority=42,icon="recipe",title=text("adv_recipes",#r.learn,N.term("skill",skill)),reason=text("adv_recipes_why",rank),
                    go=function() N.ui.browse("recipes",{skill=skill,known="learnable",taught="trainer"}) end}
            end
        end
    end
    -- Without any answer about skills nothing can be said about missing professions.
    if main<2 and next(N.player.skills)~=nil and level()>=5 and N.enabled("guides") then
        add{key="nojob",priority=34,icon="recipe",kind="g",id=9,title=L(main==0 and "adv_nojob" or "adv_onejob"),reason=L("adv_nojob_why")}
    end
end)
A.source("goals","guides","gold",function(add)
    if goal("gold") then add{key="gold",priority=30,icon="vendor",kind="g",id=8,title=L("adv_gold"),reason=L("adv_goal_why")} end
end)
A.source("pvp","classes","pvp",function(add)
    local build=X.build()
    if goal("pvp") and build and build.use~="pvp" then
        add{key="pvpbuild",priority=36,icon="star",title=L("adv_pvp"),reason=L("adv_goal_why"),go=function() N.ui.show("talents") end}
    end
end)
A.source("wish","ratings",nil,function(add)
    local n,first=0,nil
    for _,id in ipairs(G.wishes()) do
        if not G.owned(id) then
            n=n+1
            local r=N.row("i",id)
            if not first and r and (r[4] or 0)<=level() then first=id end
        end
    end
    if first then
        local source=N.sourceLine(first)
        add{key="wish"..first,priority=48,kind="i",id=first,title=text("adv_wish",N.name("i",first)),reason=(source or L("noSource"))..(n>1 and "  ·  "..text("adv_wish_more",n-1) or "")}
    end
end)

-- Value of an average loot around the own level: {{id, value, tries, market, coins, skin}}. Own background job, once per level.
-- Coins and skinning count, single lucky finds do not.
local gold={}
-- worth(id, row) -> money for one unit, true when it is a market price. Runs inside a job.
function A.loot(at,worth)
    local d,out,n=N.whole("n"),{},0
    local skins=N.player.skills[393]~=nil
    for id,r in pairs(d and N.pack("i") and d.rows.n or {}) do
        n=n+1
        local low=r[5] or r[6]
        if low and low>=at-6 and low<=at and (r[7] or 0)==0 and N.rel("n",id).loot and N.rel("n",id).pos then
            local value,tries,market,skin=0,0,0,0
            for _,kind,i,rest in N.links(N.rel("n",id).loot) do
                local cell=N.cells(rest)
                local item=N.row("i",i)
                if kind=="i" and cell[1] and not cell[3] and cell[1]>=3 and cell[2]>=20 and item then
                    local unit,traded=worth(i,item)
                    if unit>0 then
                        value=value+unit*cell[1]/cell[2]
                        if traded then market=market+unit*cell[1]/cell[2] end
                        tries=math.max(tries,cell[2])
                    end
                end
            end
            if skins then
                for _,kind,i,rest in N.links(N.rel("n",id).skins) do
                    local cell=N.cells(rest)
                    local item=N.row("i",i)
                    if kind=="i" and item and cell[1] then
                        local unit,traded=worth(i,item)
                        skin=skin+unit*cell[1]/10000
                        if traded then market=market+unit*cell[1]/10000 end
                    end
                end
            end
            local coins=(r[16] or 0)>=20 and r[15] or 0
            value=value+skin+coins
            if tries>=100 and value>0 then out[#out+1]={id=id,value=value,tries=tries,market=market,coins=coins,skin=skin} end
        end
        if n%60==0 then N.pause() end
    end
    table.sort(out,function(a,b) if a.value~=b.value then return a.value>b.value end return a.id<b.id end)
    for i=#out,13,-1 do out[i]=nil end
    return out
end
-- How far a sample can be trusted, as a locale key
function A.trust(tries) return tries>=2000 and "trustHigh" or tries>=500 and "trustMiddle" or "trustLow" end
-- Dungeons around the own level by coins and vendor value per hour of the recorded runs: {{id, hour, runs, minutes}}
function A.runs(at)
    local out,d={},N.pack("d")
    at=at or level()
    for _,id in ipairs(d and d.order.d.id or {}) do
        local r=N.row("d",id)
        local worth=(r[9] or 0)+(r[10] or 0)
        if r[3]~=1 and r[4] and r[4]<=at and (r[5] or r[4]+4)+4>=at and (r[7] or 0)>=10 and (r[8] or 0)>0 and worth>0 then
            out[#out+1]={id=id,hour=worth*60/r[8],runs=r[7],minutes=r[8]}
        end
    end
    table.sort(out,function(a,b) if a.hour~=b.hour then return a.hour>b.hour end return a.id<b.id end)
    return out
end
-- "average per loot, 812 samples (well covered)  ·  coins 12c  ·  skinning 40c"
function A.lootNote(v)
    local out=string.format(L("goldNote"),v.tries).." ("..L(A.trust(v.tries))..")"
    if v.coins>0 then out=out.."  ·  "..string.format(L("ofCoins"),N.money(v.coins)) end
    if v.skin>.5 then out=out.."  ·  "..string.format(L("ofSkin"),N.money(math.floor(v.skin+.5))) end
    return out
end
function A.runNote(v) return string.format(L("runNote"),v.minutes,v.runs) end
function A.gold(done)
    local at=level()
    if gold[at] then return gold[at] end
    if N.wait("gold") or N.combat() then return end
    N.job("gold",function() return A.loot(at,function(_,item) return item[17] or 0 end) end,function(list) gold[at]=list done() end)
end

-- Refresh ----------------------------------------------------------------
local stale=true
function A.reset() stale=true end
-- Facts for guides. Starts the work once when nothing is there yet.
function A.known()
    if not A.facts then A.request(function() N.ui.refresh() end) end
    return A.facts
end
local function hidden(key)
    local at=N.char.hidden[key]
    return at~=nil and at>=level()
end
function A.hide(key) N.char.hidden[key]=level() A.arrange() end
function A.unhide() for key in pairs(N.char.hidden) do N.char.hidden[key]=nil end A.arrange() end
function A.arrange()
    if not A.found then return end
    A.list,A.hiddenCount={},0
    for _,e in ipairs(A.found) do
        if hidden(e.key) then A.hiddenCount=A.hiddenCount+1 else A.list[#A.list+1]=e end
    end
end
local function collect()
    local facts={quests=N.enabled("quests") and quests() or {ready={},open={},active=0,done=0},zones={},dungeons={}}
    if N.enabled("quests") then facts.zones=zones(facts.quests) end
    facts.plan=N.enabled("ratings") and G.current or nil
    if N.enabled("dungeons") then facts.dungeons=dungeons(facts.plan) end
    local out={}
    for _,s in ipairs(A.sources) do
        if N.enabled(s.needs) then
            s.fn(function(e)
                e.key=e.key or s.key
                e.priority=e.priority+(s.group and goal(s.group) and 18 or 0)
                e.goal=s.group and goal(s.group) and s.group or nil
                out[#out+1]=e
            end,facts)
        end
        N.pause()
    end
    table.sort(out,function(a,b) if a.priority~=b.priority then return a.priority>b.priority end return a.key<b.key end)
    facts.found=out
    return facts
end
-- Starts the work in the background and calls done when the list is new.
function A.request(done)
    if N.combat() then return end
    if N.enabled("ratings") and not G.request(function() stale=true A.request(done) end) and N.wait("gear") then A.pending=true return end
    if not stale and (A.found or A.broken) then return end
    if N.wait("advisor") then return end
    stale,A.pending,A.broken=false,true,nil
    N.job("advisor",collect,function(facts)
        A.pending=nil
        A.found,A.facts=facts.found,facts
        A.arrange()
        done()
    end,function()
        A.pending,A.broken=nil,true
        done()
    end)
end
for _,event in ipairs({"QUEST_ACCEPTED","QUEST_REMOVED","QUEST_TURNED_IN","PLAYER_LEVEL_UP","SKILL_LINES_CHANGED","PLAYER_EQUIPMENT_CHANGED","TRAIT_CONFIG_UPDATED",
    "PLAYER_TALENT_UPDATE","TRADE_SKILL_LIST_UPDATE","SPELLS_CHANGED"}) do
    N.on(event,A.reset)
end
