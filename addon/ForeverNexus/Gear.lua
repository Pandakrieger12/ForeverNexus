local _, N = ...
N.area = "ratings"
local L, call = N.L, N.call
-- Rates equipment with the stat weights of a build, the purpose and the level. Effects with a known average count as an
-- estimate, every other special effect is only marked.
local G = {}
N.gear = G
-- Slots of the planner: client slots, inventory types
G.slots = {
    {key="head",slots={1},types={1}},{key="neck",slots={2},types={2}},{key="shoulder",slots={3},types={3}},
    {key="back",slots={15},types={16}},{key="chest",slots={5},types={5,20}},{key="wrist",slots={9},types={9}},
    {key="hands",slots={10},types={10}},{key="waist",slots={6},types={6}},{key="legs",slots={7},types={7}},{key="feet",slots={8},types={8}},
    {key="finger",slots={11,12},types={11}},{key="trinket",slots={13,14},types={12}},
    {key="main",slots={16},types={13,17,21}},{key="off",slots={17},types={13,14,22,23}},{key="ranged",slots={18},types={15,25,26,28}},
}
G.slot = {}
local byType = {}
for _,s in ipairs(G.slots) do
    G.slot[s.key]=s
    for _,t in ipairs(s.types) do byType[t]=byType[t] or {} table.insert(byType[t],s.key) end
end
G.byType = byType
-- Reference sets count the seventeen places in this order.
local setSlots = {1,2,3,15,5,9,10,6,7,8,11,12,13,14,16,17,18}
G.setSlots = setSlots

-- Armour and weapon skills of the classes. Forever adds one-handed axes for rogues.
local armor = {[1]=4,[2]=4,[3]=3,[4]=2,[5]=1,[7]=3,[8]=1,[9]=1,[11]=2}
local relic = {[6]={[1]=true,[2]=true,[7]=true},[7]={[2]=true},[8]={[11]=true},[9]={[7]=true}}
local function set(text) local t={} for v in text:gmatch("%d+") do t[tonumber(v)]=true end return t end
local weapon = {[1]=set("0 1 2 3 4 5 6 7 8 10 13 15 16 18"),[2]=set("0 1 4 5 6 7 8"),[3]=set("0 1 2 3 6 7 8 10 13 15 16 18"),
    [4]=set("0 2 3 4 7 13 15 16 18"),[5]=set("4 10 15 19"),[7]=set("0 1 4 5 10 13 15"),[8]=set("7 10 15 19"),[9]=set("7 10 15 19"),[11]=set("4 5 10 13 15")}
local dual = {[1]=20,[3]=20,[4]=10}
function G.usable(id,r,level)
    local p=N.player
    level=level or p.level or 1
    if not byType[r[8]] or (r[4] or 0)>level or N.allowed(r[10],p.classID)==false or N.allowed(r[11],p.raceID)==false then return false end
    if r[12] and r[12]>0 and (p.skills[r[12]] or 0)<(r[13] or 0) then return false end
    local class=p.classID
    if r[6]==2 then return weapon[class]~=nil and weapon[class][r[7]]==true end
    if r[6]~=4 then return false end
    local kind=r[7]
    if kind==0 or r[8]==16 then return true end
    if relic[kind] then return relic[kind][class]==true end
    local best=armor[class] or 1
    -- Mail and plate are learned at level 40.
    if best>=3 and level<40 then best=best-1 end
    return kind<=best
end

-- Values -----------------------------------------------------------------
local live = {STRENGTH_SHORT="S",AGILITY_SHORT="A",STAMINA_SHORT="T",INTELLECT_SHORT="I",SPIRIT_SHORT="P",HEALING_DONE_SHORT="h",SPELL_HEALING_DONE_SHORT="h",
    SPELL_DAMAGE_DONE_SHORT="d",SPELL_POWER_SHORT="d",ATTACK_POWER_SHORT="k",RANGED_ATTACK_POWER_SHORT="g",FERAL_ATTACK_POWER_SHORT="l",HIT_RATING_SHORT="H",
    CRIT_RATING_SHORT="C",HASTE_RATING_SHORT="E",ARMOR_PENETRATION_RATING_SHORT="z",EXPERTISE_RATING_SHORT="x",DEFENSE_SKILL_RATING_SHORT="D",BLOCK_RATING_SHORT="b",
    BLOCK_VALUE_SHORT="B",DODGE_RATING_SHORT="o",PARRY_RATING_SHORT="p",MANA_REGENERATION_SHORT="j",HEALTH_REGENERATION_SHORT="i"}
local function numbers(text)
    local out={}
    for k,v in text:gmatch("(%a)(%-?%d+)") do out[k]=(out[k] or 0)+tonumber(v) end
    if out.W then out.W=out.W/10 end
    return out
end
-- "S10W539!*S36": fixed values, then marks, then the average gain of a temporary effect. The gain is kept in ["*"].
local function parse(text)
    local fixed,gain=text:match("^([^%*]*)%*?(.*)$")
    local out=numbers(fixed)
    if gain~="" then out["*"]=numbers(gain) end
    return out
end
-- link: a worn item can carry a random suffix that only the client knows.
function G.values(id,link)
    local text=N.rel("i",id).st
    local random=text and text:find("~",1,true)
    if link and type(link)=="string" and (not text or random) and C_Item and not N.combat() then
        local raw=call(C_Item.GetItemStats,link)
        if type(raw)=="table" then
            local out,any={},nil
            for key,v in pairs(raw) do
                if not N.secret(key) and not N.secret(v) and type(key)=="string" and type(v)=="number" then
                    local letter=live[key:match("^ITEM_MOD_(.+)$") or ""]
                    if key=="RESISTANCE0_NAME" then letter="m" elseif key=="ITEM_MOD_DAMAGE_PER_SECOND_SHORT" then letter="W" end
                    if letter then out[letter]=(out[letter] or 0)+v any=true end
                end
            end
            if any then
                out["*"]=text and parse(text)["*"]
                return out,{live=true,special=text and text:find("!",1,true)~=nil,effect=out["*"]~=nil}
            end
        end
    end
    if not text then return nil,{} end
    local values=parse(text)
    return values,{special=text:find("!",1,true)~=nil,random=random~=nil,effect=values["*"]~=nil}
end

-- Build in use -----------------------------------------------------------
-- What the gear is for. The weights of the simulations hold for raids at level 60, every other purpose changes them.
G.purposes = {"auto","level","dungeon","raid","pvp"}
-- Lowest worth of stamina compared with the main stat, and the ratings an opponent of that kind needs:
-- own level when levelling and in PvP, up to two levels higher in dungeons, three in raids.
local aims = {
    level={stamina=.25,melee={H=50,x=50},spell={H=40}}, dungeon={stamina=.15,melee={H=60,x=60},spell={H=60}},
    raid={stamina=0,melee={H=80,x=65},spell={H=170}}, pvp={stamina=.6,melee={H=50,x=50},spell={H=40}},
}
-- Ratings that turn into a percentage. Their worth grows with the strength of the character.
G.shares = {H=true,C=true,E=true,x=true,o=true,p=true,b=true,D=true}
-- Purpose, and whether it was worked out instead of chosen
function G.purpose(level,build)
    local want=N.char.gearFor
    level=level or N.player.level or 1
    if aims[want] and (want~="raid" or level>=60) then return want,false end
    local play=N.char.play
    local goals=type(play.goals)=="table" and play.goals or {}
    if play.content=="pvp" or build and build.use=="pvp" then return "pvp",true end
    if level<60 then return goals.dungeons and "dungeon" or "level",true end
    return (goals.raids or N.char.gearContent=="all") and "raid" or "dungeon",true
end
-- Strength of typical gear at a level as a share of raid gear, 0 to 1
function G.strength(level,purpose)
    local d=N.pack("t")
    if purpose=="raid" or not d or not d.curve then return 1 end
    return d.curve[math.max(1,math.min(#d.curve,level))] or 1
end
-- {build, style, weights, limits, purpose, automatic, level, strength}
function G.context(build,purpose,level)
    build=build or N.talents.build()
    local style=N.talents.style(build)
    if not style then return end
    level=level or N.player.level or 1
    local automatic
    if not purpose then purpose,automatic=G.purpose(level,build) end
    local aim,strength=aims[purpose],G.strength(level,purpose)
    local w=N.copy(style.weights)
    for letter in pairs(G.shares) do if w[letter] then w[letter]=w[letter]*strength end end
    local main=math.max(w.S or 0,w.A or 0,w.d or 0,w.h or 0)
    if aim.stamina>0 then w.T=math.max(w.T or 0,aim.stamina*main) end
    -- Between fights spirit saves a caster the breaks for drinking.
    if purpose=="level" and (w.d or w.h) and not w.S then w.P=math.max(w.P or 0,.15*main) end
    return {build=build,style=style,weights=w,limits=style.cap and aim[style.cap] or {},purpose=purpose,automatic=automatic,level=level,strength=strength}
end
local function handKey(slot) return slot==18 and "rg" or slot==17 and "oh" or "mh" end
-- values -> points and parts {letter, amount, points, lost, estimated}. used: rating the other slots already give.
function G.score(values,context,slot,used)
    if not values then return end
    local total,parts=0,{}
    local function count(list,estimated)
        for letter,v in pairs(list) do
            local weight=context.weights[letter=="W" and handKey(slot) or letter]
            if letter~="*" and weight and weight~=0 then
                local limit,amount=context.limits[letter],v
                if limit and used then amount=math.max(0,math.min(v,limit-(used[letter] or 0)-(estimated and values[letter] or 0))) end
                total=total+amount*weight
                parts[#parts+1]={letter,v,amount*weight,v-amount,estimated}
            end
        end
    end
    count(values)
    if values["*"] then count(values["*"],true) end
    table.sort(parts,function(a,b) if a[3]~=b[3] then return a[3]>b[3] end return a[1]<b[1] end)
    return total,parts
end

-- What changes with an item: {letter, difference, points}, biggest change first. old: values of everything it replaces.
function G.compare(values,context,slot,used,old)
    local points,amount,list={},{},{}
    local function add(from,sign,place)
        local _,parts=G.score(from,context,place,used)
        for _,v in ipairs(parts or {}) do
            -- Weapon damage of the two hands has different weights.
            local letter=v[1]=="W" and handKey(place) or v[1]
            points[letter]=(points[letter] or 0)+sign*v[3]
            amount[letter]=(amount[letter] or 0)+sign*v[2]
        end
    end
    add(values,1,slot)
    for place,v in pairs(old) do add(v,-1,place) end
    for letter,v in pairs(points) do if math.abs(v)>.05 then list[#list+1]={letter,amount[letter],v} end end
    table.sort(list,function(a,b)
        local x,y=math.abs(a[3]),math.abs(b[3])
        if x~=y then return x>y end
        return a[1]<b[1]
    end)
    return list
end

-- Worn equipment ---------------------------------------------------------
local function itemID(v) return type(v)=="number" and v or type(v)=="string" and tonumber(v:match("item:(%d+)")) or nil end
G.itemID = itemID
function G.enchant(link) return type(link)=="string" and tonumber(link:match("item:%d+:(%d+)")) or nil end
-- {[client slot]={id, link, values, marks, score, parts}} plus the sum of capped ratings
function G.worn(context)
    local out,sum={},{}
    for _,s in ipairs(G.slots) do
        for _,slot in ipairs(s.slots) do
            local link=N.player.gear[slot]
            local id=itemID(link)
            if id and N.row("i",id) then
                local values,marks=G.values(id,link)
                out[slot]={id=id,link=link,values=values,marks=marks}
                for letter in pairs(context.limits) do sum[letter]=(sum[letter] or 0)+(values and values[letter] or 0) end
            end
        end
    end
    for slot,w in pairs(out) do
        w.used={}
        for letter in pairs(context.limits) do w.used[letter]=(sum[letter] or 0)-(w.values and w.values[letter] or 0) end
        w.score,w.parts=G.score(w.values,context,slot,w.used)
    end
    return out,sum
end

-- Something better than a white item is worn there, but its values are unknown. Then no gain can be named.
function G.unsure(worn,slot)
    local w=worn[slot]
    if w then return w.score==nil and (N.row("i",w.id)[3] or 1)>1 end
    return N.player.gear[slot]~=nil
end

-- Candidates -------------------------------------------------------------
-- Items with values by planner slot. Built once, the numbers stay small.
local index
local function build()
    if index then return index end
    local d=N.whole("i")
    if not d then return end
    local out,n={},0
    for _,s in ipairs(G.slots) do out[s.key]={} end
    for id,rel in pairs(d.rel.i) do
        n=n+1
        if rel.st then
            local r=d.rows.i[id]
            for _,key in ipairs(byType[r[8]] or {}) do out[key][#out[key]+1]=id end
        end
        if n%200==0 then N.pause() end
    end
    index=out
    return out
end
-- Where the character can get an item, from easy to hard: origin, quest id, reference only.
-- "later" and "closed" mean: not at this level, or only from quests or vendors this character cannot use.
local origins={"quest","vendor","craft","world","mob","dungeon","listed","pvp","raid","later","closed","unknown"}
G.origins=origins
local function isRaid(id) local r=N.row("d",id) return r and r[3]==1 end
-- "raid" or "dungeon" when a quest leads there: by its place, its targets, the things it needs or the quests before it.
local places={}
local function questPlace(q,depth)
    if places[q]~=nil then return places[q] end
    if depth>8 then return false end
    places[q]=false
    local rel,found=N.rel("q",q),false
    local function add(raid) if raid then found="raid" elseif found~="raid" then found="dungeon" end end
    local function creature(n)
        local inside=N.rel("n",n)["in"]
        if not inside or N.rel("n",n).pos then return end
        local raid=true
        for _,_,d in N.links(inside) do raid=raid and isRaid(d) end
        return raid and "raid" or "dungeon"
    end
    -- The easiest place where a thing drops counts.
    local function thing(i)
        local item,best=N.rel("i",i),nil
        if item.v or item.c or item.w or item.q or item.how then return end
        -- An epic, soulbound thing nobody recorded so far: assume the harder case instead of promising an easy quest.
        local r=N.row("i",i)
        if r and (r[3] or 0)>=4 and r[14]==1 and not (item.b or item.d or item.l) then return "raid" end
        for _,_,_,rest in N.links(item.b) do if not isRaid(tonumber(rest) or 0) then best="dungeon" else best=best or "raid" end end
        for _,kind,n in N.links(item.d) do
            local place=kind=="n" and creature(n)
            if not place then return end
            if place=="dungeon" then best=place else best=best or place end
        end
        return best
    end
    for _,_,d in N.links(rel["in"]) do add(isRaid(d)) end
    for _,kind,n in N.links(rel.kill) do local place=kind=="n" and creature(n) if place then add(place=="raid") end end
    for _,key in ipairs({"need","start"}) do
        for _,kind,i in N.links(rel[key]) do local place=kind=="i" and thing(i) if place then add(place=="raid") end end
    end
    for _,_,b in N.links(rel.all) do local place=questPlace(b,depth+1) if place then add(place=="raid") end end
    -- One of several quests before it is enough, so the easiest counts.
    local any
    for _,_,b in N.links(rel.any) do
        local place=questPlace(b,depth+1)
        if not place then any=nil break end
        if place=="dungeon" or not any then any=place end
    end
    if any then add(any=="raid") end
    places[q]=found
    return found
end
function G.questPlace(q) return questPlace(q,1) end
function G.origin(id,level)
    local rel,r,p=N.rel("i",id),N.row("i",id),N.player
    level=level or p.level or 1
    local early,shut,maybe
    for _,_,q,rest in N.links(rel.q) do
        local row=N.row("q",q)
        if row and not (row[5] and p.side and row[5]~=p.side) and not (row[6] and N.allowed(row[6],p.raceID)==false)
            and not (row[7] and N.allowed(row[7],p.classID)==false) and N.questState(q)~="done" then
            local from=math.max(row[4] or 1,(row[3] or 1)-4)
            if from<=level then
                -- Rewards of that strength belong to raid quests.
                local strong=(r[5] or 0)>=66 or (r[3] or 0)>=5
                local place=strong and "raid" or G.questPlace(q) or "quest"
                -- The easiest quest counts, a confirmed one before a reference.
                local weight=(place=="raid" and 4 or place=="dungeon" and 2 or 0)+(rest:sub(-1)=="r" and 1 or 0)
                if not maybe or weight<maybe[1] then maybe={weight,place,q} end
            else early=true end
        else shut=true end
    end
    if maybe then return maybe[2],maybe[3],maybe[1]%2==1 end
    -- Some items name no required level. Then the item level tells when their source is in reach.
    -- A few name a level far below their strength.
    local fair=math.min(60,(r[5] or 1)-5)
    if ((r[4] or 0)==0 or r[4]+12<fair) and fair>level then return "later" end
    -- Honour and battleground marks are the price of PvP rewards.
    local listed,honor
    local side=p.side==1 and "A" or p.side==2 and "H"
    for _,_,npc,rest in N.links(rel.v) do
        local cell=N.cells(rest)
        local cost=tostring(cell[5] or "")
        local row=N.row("n",npc)
        if side and row and row[9] and not row[9]:find(side,1,true) then shut=true
        elseif cell[6]=="r" then listed=true
        elseif cost:find("c1792*",1,true) or cost:find("2055[89]%*") or cost:find("20560*",1,true) then honor=true
        else return "vendor" end
    end
    if honor then return "pvp" end
    if rel.c then return "craft" end
    local raid,dungeon
    for _,_,_,rest in N.links(rel.b) do if isRaid(tonumber(rest) or 0) then raid=true else dungeon=true end end
    for _,kind,npc in N.links(rel.d) do
        for _,_,d in N.links(kind=="n" and N.rel("n",npc)["in"] or nil) do if isRaid(d) then raid=true else dungeon=true end end
    end
    if dungeon then return "dungeon" end
    if raid then return "raid" end
    if rel.d then return "mob" end
    if rel.w then return "world" end
    for _,kind,i in N.links(rel.l) do if kind=="d" then return isRaid(i) and "raid" or "dungeon" end end
    if rel.how and rel.how:find("pvp",1,true) then return "pvp" end
    if rel.how and rel.how:find("world",1,true) then return "world" end
    if listed or rel.l or rel.how then return "listed",nil,listed end
    return early and "later" or shut and "closed" or "unknown"
end
local firstKey={vendor="v",craft="c",mob="d",dungeon="b",raid="b"}
function G.sourceText(e)
    local r=N.row("i",e.id)
    local rep=(r[20] or 0)>0 and "  ·  "..N.term("faction",r[20])..": "..L("standing"..(r[21] or 0)) or ""
    if e.quest then return L("source_q").."  ·  "..N.name("q",e.quest)..(e.origin~="quest" and "  ·  "..L("origin_"..e.origin) or "")..(e.reference and "  ·  "..L("reference") or "")..rep end
    return (N.sourceLine(e.id,firstKey[e.origin]) or L("origin_"..e.origin))..rep
end
-- Content choices of the planner: which origins count
G.content = {solo={quest=true,vendor=true,craft=true,world=true,mob=true}}
G.content.dungeon = N.copy(G.content.solo) G.content.dungeon.dungeon=true G.content.dungeon.listed=true
G.content.all = N.copy(G.content.dungeon) G.content.all.raid=true G.content.all.pvp=true
G.contentOrder = {"solo","dungeon","all"}

local fits = {
    two=function(key,r) if key=="main" then return r[8]==17 end return key~="off" end,
    dual=function(key,r) if key=="main" then return r[8]~=17 end if key=="off" then return r[6]==2 end return true end,
    shield=function(key,r) if key=="main" then return r[8]~=17 end if key=="off" then return r[8]==14 end return true end,
    dagger=function(key,r) if key=="main" or key=="off" then return r[6]==2 and r[7]==15 and r[8]~=17 end return true end,
}
function G.fits(context,key,id,r)
    local rule=fits[context.style.weapon]
    if rule and not rule(key,r) then return false end
    -- Auto shot needs a bow, a gun or a crossbow.
    if key=="ranged" and N.player.classID==3 and r[7]~=2 and r[7]~=3 and r[7]~=18 then return false end
    if key=="off" and r[6]==2 then
        local class,level=N.player.classID,N.player.level or 1
        if not dual[class] or dual[class]>level then return false end
    end
    return true
end
-- Best items for one slot: {id, score, parts, marks, origin}. Runs inside a job or directly.
function G.best(context,key,options)
    options=options or {}
    local list=build()
    if not list then return {} end
    local slot=G.slot[key].slots[1]
    local worn=options.worn or G.worn(context)
    local used=worn[slot] and worn[slot].used or {}
    local found={}
    for n,id in ipairs(list[key]) do
        local r=N.row("i",id)
        if (r[3] or 0)<=5 and G.usable(id,r,options.level) and G.fits(context,key,id,r) then
            local values,marks=G.values(id)
            local score=G.score(values,context,slot,used)
            if score and score>0 then found[#found+1]={id=id,score=score,marks=marks} end
        end
        if n%60==0 then N.pause() end
    end
    table.sort(found,function(a,b) if a.score~=b.score then return a.score>b.score end return a.id<b.id end)
    local allowed,out=G.content[options.content or "dungeon"],{}
    for n,e in ipairs(found) do
        e.origin,e.quest,e.reference=G.origin(e.id,options.level)
        -- Strong pieces from a mere list or reputation belong to the raid level. Without raids they stay out.
        local high=e.origin=="listed" and not allowed.raid and (N.row("i",e.id)[5] or 0)>=66
        if allowed[e.origin] and not high then
            out[#out+1]=e
            if #out>=(options.count or 8) then break end
        end
        if n%40==0 then N.pause() end
    end
    return out
end
-- Sums up both hands, so a two-handed weapon competes with a pair.
function G.hands(main,off)
    local one,two
    for _,e in ipairs(main) do
        local big=N.row("i",e.id)[8]==17
        if big then two=two or e else one=one or e end
    end
    local pair=(one and one.score or 0)+(off[1] and off[1].score or 0)
    return one,two,pair,two and two.score or 0
end

-- Plan for all slots: {slots={key={best=, worn=, gain=}}, total, possible}
function G.plan(options)
    options=options or {}
    local context=G.context(options.build,options.purpose,options.level)
    if not context then return end
    local worn,sum=G.worn(context)
    local plan={context=context,worn=worn,ratings=sum,slots={},total=0,possible=0,content=options.content}
    for _,s in ipairs(G.slots) do
        local count=(s.key=="finger" or s.key=="trinket") and 10 or s.key=="main" and 40 or 8
        local best=G.best(context,s.key,{worn=worn,content=options.content,level=options.level,count=count})
        local entry={key=s.key,best=best,worn={},gain=0,score=0,top=0}
        for n,slot in ipairs(s.slots) do
            local w=worn[slot]
            entry.worn[n]=w or false
            entry.score=entry.score+(w and w.score or 0)
        end
        plan.slots[s.key]=entry
        N.pause()
    end
    local function wearing(entry,id) for _,w in ipairs(entry.worn) do if w and w.id==id then return true end end end
    for _,s in ipairs(G.slots) do
        local e=plan.slots[s.key]
        e.upgrades={}
        -- Rings and trinkets replace the weaker of the two.
        local weakest
        e.vague=true
        for n,w in ipairs(e.worn) do
            local v=w and w.score or 0
            if G.unsure(worn,s.slots[n]) then e.unsure=true
            else
                e.vague=false
                if not weakest or v<weakest then weakest,e.replace=v,s.slots[n] end
            end
        end
        for _,b in ipairs(e.best) do
            b.gain=b.score-(weakest or 0)
            if b.gain>0 and not wearing(e,b.id) then e.upgrades[#e.upgrades+1]=b end
        end
        for n=1,#s.slots do e.top=e.top+(e.best[n] and e.best[n].score or 0) end
        -- A unique ring cannot be worn twice, the list has every item only once.
        e.top=math.max(e.top,e.score)
        e.gain=e.upgrades[1] and e.upgrades[1].gain or 0
    end
    -- Hands: judge pairs, not single weapons.
    local main,off=plan.slots.main,plan.slots.off
    local one,two,pair,big=G.hands(main.best,off.best)
    local holding=main.score+off.score
    plan.hands={one=one,off=off.best[1],two=two,pair=pair,big=big,worn=holding,better=big>pair and "two" or "pair"}
    local wornTwo=main.worn[1] and N.row("i",main.worn[1].id)[8]==17
    for _,b in ipairs(main.upgrades) do
        local isTwo=N.row("i",b.id)[8]==17
        if isTwo and not wornTwo then b.gain=b.score-holding
        elseif not isTwo and wornTwo then b.gain=b.score+(off.best[1] and off.best[1].score or 0)-holding b.pair=true end
    end
    local kept={}
    for _,b in ipairs(main.upgrades) do if b.gain>0 then kept[#kept+1]=b end end
    table.sort(kept,function(a,b) if a.gain~=b.gain then return a.gain>b.gain end return a.id<b.id end)
    main.unsure=main.unsure or off.unsure
    main.vague=main.unsure
    main.upgrades,main.gain=kept,kept[1] and kept[1].gain or 0
    if wornTwo then off.upgrades,off.gain,off.blocked={},0,true end
    local top=math.max(pair,big,holding)
    main.top,off.top=top,0
    main.score,off.score=holding,0
    off.joined=true
    for _,e in pairs(plan.slots) do if not e.unsure then plan.total=plan.total+e.score plan.possible=plan.possible+e.top end end
    return plan
end
-- Why an upgrade of the plan is one: the differences to what it replaces
function G.reason(plan,key,e)
    local entry,worn=plan.slots[key],plan.worn
    local slot=entry.replace or G.slot[key].slots[1]
    local old={}
    if worn[slot] and worn[slot].values then old[slot]=worn[slot].values end
    if N.row("i",e.id)[8]==17 and worn[17] and worn[17].values then old[17]=worn[17].values end
    return G.compare(G.values(e.id),plan.context,slot,worn[slot] and worn[slot].used,old)
end
-- The current plan is shared by the gear page, the dashboard and item pages.
local stamp
local function signature(content)
    local p,build=N.player,N.talents.build()
    local out={content,p.level or 0,build and build.token..build.digits or "",(G.purpose(nil,build))}
    for slot=1,18 do out[#out+1]=tostring(p.gear[slot] or "") end
    return table.concat(out,"|")
end
function G.choice() local c=N.char.gearContent return G.content[c] and c or "dungeon" end
function G.request(done)
    if N.combat() or not N.enabled("ratings") then return end
    local want=signature(G.choice())
    if stamp==want then return G.current end
    if G.wanted==want and N.wait("gear") then return end
    if G.broken==want then return end
    G.wanted=want
    N.job("gear",function() return G.plan({content=G.choice()}) end,function(plan)
        G.current,stamp=plan or nil,want
        if done then done() else N.ui.refresh() end
    end,function()
        -- The same request would fail again. A change of equipment, level or settings tries anew.
        G.broken=want
        if done then done() else N.ui.refresh() end
    end)
end
local previews={}
function G.reset() stamp,previews,G.broken=nil,{},nil end
-- A finished quest gives its reward only once.
N.on("QUEST_TURNED_IN",function() G.reset() end)
-- One item against the worn one: {score, gain, slot, marks, usable}. Cheap enough for item pages and tooltips.
function G.verdict(id)
    local r=N.row("i",id)
    if not r or not byType[r[8]] then return end
    local context=G.current and G.current.context or G.context()
    if not context then return end
    local values,marks=G.values(id)
    if not values then return {marks=marks} end
    local worn=G.current and G.current.worn or G.worn(context)
    local out={marks=marks,context=context,usable=G.usable(id,r)}
    -- Already worn, possibly in the second slot: no gain to promise.
    for _,w in pairs(worn) do if w.id==id then out.wearing=true end end
    for _,key in ipairs(byType[r[8]]) do
        if G.fits(context,key,id,r) then
            for _,slot in ipairs(G.slot[key].slots) do
                local w=worn[slot]
                local score,parts=G.score(values,context,slot,w and w.used)
                local old=w and w.score or 0
                -- A two-handed weapon replaces both hands.
                if r[8]==17 and worn[17] then old=old+(worn[17].score or 0) end
                if key=="off" and worn[16] and N.row("i",worn[16].id)[8]==17 then old=nil end
                if old and (G.unsure(worn,slot) or r[8]==17 and G.unsure(worn,17)) then
                    out.unsure=true
                    if not out.score then out.score,out.parts,out.slot=score,parts,key end
                elseif old and (not out.gain or score-old>out.gain) then out.gain,out.score,out.parts,out.slot,out.worn=score-old,score,parts,key,w and w.id end
            end
        end
    end
    return out
end
-- Best items for a chosen level, worked out on demand for one slot.
function G.preview(key,level,content,done)
    local context=G.context(nil,nil,level)
    if not context then return {} end
    local token=table.concat({key,level,content,context.purpose,context.build.token,context.build.digits},"|")
    if previews[token] then return previews[token] end
    if N.combat() then return end
    N.job("preview",function() return G.best(context,key,{worn={},level=level,content=content,count=10}) end,function(list)
        previews[token]=list
        done()
    end)
end

-- Enchants ---------------------------------------------------------------
function G.enchants(context,key,count)
    local d=N.pack("t")
    local s=G.slot[key]
    if not d or not s then return {} end
    local out={}
    local slot=s.slots[1]
    local worn=N.player.gear[slot]
    local r=worn and N.row("i",itemID(worn) or 0)
    for _,e in ipairs(d.enchants) do
        local place,kind=e[2],e[3] or 0
        local ok=place==slot
        if place==16 then
            if kind==1 then ok=key=="main" and (not r or r[8]==17)
            elseif kind==2 then ok=key=="off" and (not r or r[8]==14)
            elseif kind==5 then ok=key=="off" and (not r or r[8]==23)
            else ok=key=="main" or key=="off" and r~=nil and r[6]==2 end
        end
        if ok and e[10] then
            ok=false
            for _,c in ipairs(e[10]) do if c==N.player.classID then ok=true end end
        end
        if ok then
            local values=parse(e[9])
            local score,parts=G.score(values,context,slot)
            if score and score>0 then out[#out+1]={effect=e[1],en=e[4],de=e[5],item=e[6],recipe=e[7],score=score,parts=parts,values=values} end
        end
    end
    table.sort(out,function(a,b) if a.score~=b.score then return a.score>b.score end return a.effect<b.effect end)
    for i=#out,(count or 4)+1,-1 do out[i]=nil end
    return out
end
function G.enchantName(effect)
    local d=N.pack("t")
    for _,e in ipairs(d and d.enchants or {}) do if e[1]==effect then return N.german() and e[5] or e[4],e end end
end

-- Reference sets ---------------------------------------------------------
-- {{slot, id, enchant, have}}, number of worn pieces
function G.reference(build,later)
    local d=N.pack("t")
    local info=d and build and build.id and d.build[build.id]
    local key=info and (later and info.later or info.gear)
    local cells=key and d.sets[key]
    if not cells then return end
    local out,have={},0
    local worn={}
    for slot,link in pairs(N.player.gear) do local id=itemID(link) if id then worn[id]=slot end end
    for _,c in ipairs(cells) do
        local got=worn[c[2]]~=nil
        out[#out+1]={slot=setSlots[c[1]+1],id=c[2],enchant=c[3],have=got}
        if got then have=have+1 end
    end
    return out,have,key
end

-- Wish list --------------------------------------------------------------
function G.wished(id) return N.char.wish[id]==true end
function G.wish(id) N.char.wish[id]=not N.char.wish[id] or nil end
function G.wishes()
    local out={}
    for id in pairs(N.char.wish) do out[#out+1]=id end
    table.sort(out)
    return out
end
-- Does the character hold this item? Bags and bank as far as the client answers.
function G.owned(id)
    for _,link in pairs(N.player.gear) do if itemID(link)==id then return true end end
    local n=call(C_Item and C_Item.GetItemCount,id,true)
    return type(n)=="number" and not N.secret(n) and n>0
end
function G.statName(letter) return L("stat_"..({S="str",A="agi",T="sta",I="int",P="spi",h="heal",d="spell",a="arcane",f="fire",r="frost",y="holy",n="nature",w="shadow",
    e="pierce",k="ap",g="rap",l="fap",H="hit",C="crit",E="haste",z="arpen",x="exp",D="def",b="block",B="blockvalue",o="dodge",p="parry",m="armor",M="armor2",u="health",v="mana",
    j="mp5",i="hp5",q="phys",W="dps",mh="mh",oh="oh",rg="rg"})[letter]) end
