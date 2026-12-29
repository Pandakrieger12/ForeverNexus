local _, N = ...
N.area = "crafting"
local L, call = N.L, N.call
local K, E, A = N.stock, N.economy, N.advisor
-- Order list, shopping list, the way to a higher skill, profession pairs and gathering routes.
local C = {}
N.craft = C
C.skills = {164,165,171,197,202,333,185,129,186}
C.gathering = {[182]="herb",[186]="ore"}

-- Who can craft it -------------------------------------------------------
-- "me", or the entry of a reachable character, or nil
function C.maker(recipe)
    if N.recipeKnown(recipe) then return "me" end
    for _,c in ipairs(K.friends()) do if K.knows(c,recipe) then return c end end
end
function C.makers(recipe)
    local out = {}
    if N.recipeKnown(recipe) then out[1]=N.player.name or "?" end
    for _,c in ipairs(K.friends()) do if K.knows(c,recipe) then out[#out+1]=c.data.name or c.key end end
    return out
end

-- Lists ------------------------------------------------------------------
local function clamp(n) return math.max(0,math.min(999,math.floor(n or 0))) end
function C.queue() return E.book().queue end
function C.entry(recipe) for i,e in ipairs(C.queue()) do if e.r==recipe then return e,i end end end
function C.set(recipe,n)
    local e,i = C.entry(recipe)
    n = clamp(n)
    if n==0 then if i then table.remove(C.queue(),i) end
    elseif e then e.n=n
    elseif #C.queue()<60 then table.insert(C.queue(),{r=recipe,n=n}) end
    C.changed()
end
function C.add(recipe,n)
    local e = C.entry(recipe)
    C.set(recipe,(e and e.n or 0)+n)
end
function C.need(id,n)
    local need = E.book().need
    n = clamp(n)
    need[id] = n>0 and n or nil
    C.changed()
end
function C.clear() E.book().queue,E.book().need={},{} C.changed() end
function C.changed() C.stamp=(C.stamp or 0)+1 A.reset() end

-- How often a recipe works with the own bags and bank
function C.possible(recipe)
    local most
    for _,m in ipairs(E.mats(recipe)) do
        local have = (K.own.bags[m[1]] or 0)+(K.own.bank[m[1]] or 0)
        most = math.min(most or 999,math.floor(have/m[2]))
    end
    return most or 0
end

-- Materials of both lists: uses the own stock first, then reachable characters and the account bank.
-- lines: {id, need, own, away, made, missing}, steps: crafts in working order, cost of everything missing
function C.plan()
    local key = (C.stamp or 0)..":"..(K.stamp or 0)..":"..E.stamp..":"..tostring(N.cfg.subcraft)..E.market()
    if C.planKey==key then return C.planned end
    local lines, order, steps, bySteps, left = {}, {}, {}, {}, {}
    local function stock(id)
        if not left[id] then
            local c = K.count(id)
            left[id] = {own=c.own,away=c.away+c.vault}
        end
        return left[id]
    end
    local busy = {}
    local craft
    local function want(id,n,depth)
        local e = lines[id]
        if not e then e={id=id,need=0,own=0,away=0,made=0,missing=0} lines[id]=e order[#order+1]=e end
        e.need = e.need+n
        local s = stock(id)
        for _,place in ipairs({"own","away"}) do
            local use = math.min(s[place],n)
            s[place], e[place], n = s[place]-use, e[place]+use, n-use
        end
        if n<=0 then return end
        if N.cfg.subcraft and depth<4 and not busy[id] then
            local best = E.cost(id)
            local recipe = best and best.way=="craft" and best.recipe
            if not best then
                for _,_,r in N.links(N.rel("i",id).c) do if C.maker(r) then recipe=r break end end
            end
            if recipe then
                busy[id] = true
                local per = N.row("r",recipe)[9] or 1
                local times = math.ceil(n/per)
                e.made = e.made+n
                craft(recipe,times,depth+1)
                s.own = s.own+times*per-n
                busy[id] = nil
                return
            end
        end
        e.missing = e.missing+n
    end
    function craft(recipe,n,depth)
        for _,m in ipairs(E.mats(recipe)) do want(m[1],m[2]*n,depth) end
        local s = bySteps[recipe]
        if s then s.n=s.n+n else s={r=recipe,n=n,sub=depth>0} bySteps[recipe]=s steps[#steps+1]=s end
        s.sub = s.sub and depth>0
    end
    for _,e in ipairs(C.queue()) do if N.row("r",e.r) then craft(e.r,e.n,0) end end
    local needs = {}
    for id in pairs(E.book().need) do needs[#needs+1]=id end
    table.sort(needs)
    for _,id in ipairs(needs) do want(id,E.book().need[id],0) end
    local out = {lines=order,steps=steps,cost=0,missing=0,unpriced=0}
    for _,e in ipairs(order) do
        if e.missing>0 then
            out.missing = out.missing+1
            e.best = E.cost(e.id)
            if e.best then e.cost=e.best.v*e.missing out.cost=out.cost+e.cost else out.unpriced=out.unpriced+1 end
        end
    end
    table.sort(order,function(a,b)
        if (a.missing>0)~=(b.missing>0) then return a.missing>0 end
        if (a.cost or 0)~=(b.cost or 0) then return (a.cost or 0)>(b.cost or 0) end
        return a.id<b.id
    end)
    C.planKey, C.planned = key, out
    return out
end
-- Items the lists need. The sales page keeps them back.
function C.wanted()
    local out = {}
    local book = E.book()
    if #book.queue==0 and next(book.need)==nil then return out end
    for _,e in ipairs(C.plan().lines) do out[e.id]=true end
    return out
end
-- Missing items by the best way to get them: vendor, market, gather, farm, other
function C.shopping()
    local groups = {vendor={},market={},craft={},gather={},farm={},other={}}
    local list = {}
    for _,e in ipairs(C.plan().lines) do
        if e.missing>0 then
            local way = e.best and e.best.way
            -- A vendor with two pieces in stock does not cover a larger need.
            if way=="vendor" and e.best.limited and e.missing>e.best.limited then
                way = C.source(e.id) and "gather" or #N.farm(e.id)>0 and "farm" or way
            end
            if not way then
                local node = C.source(e.id)
                way = node and "gather" or #N.farm(e.id)>0 and "farm" or "other"
            end
            table.insert(groups[way],e)
            list[#list+1]={id=e.id,n=e.missing}
        end
    end
    return groups, list
end

-- Skill route ------------------------------------------------------------
-- The game does not state the chances. These three are the usual estimate for orange, yellow and green.
C.chance = {1,.75,.25}
local function level(r,rank)
    if rank<(N.learnAt(r) or 0) or rank>=(r[7] or 0) then return end
    return rank<(r[5] or 0) and 1 or rank<(r[6] or 0) and 2 or 3
end
-- Limited to one craft every few days in Classic. Unverified for Forever, so routes do without them.
C.slow = {[11479]=true,[11480]=true,[17187]=true,[17559]=true,[17560]=true,[17561]=true,[17562]=true,[17563]=true,[17564]=true,
    [17565]=true,[17566]=true,[18560]=true,[19567]=true,[25146]=true,[1317279]=true}
-- known, trainer, a vendor that sells the recipe for gold, or start: no teacher recorded and so easy that it
-- should come with the profession. nil when it has to be found.
local function access(recipe)
    if N.recipeKnown(recipe) then return "known" end
    local rel = N.rel("r",recipe)
    if rel.trainers then return "trainer" end
    for _,_,book in N.links(rel.books) do
        local v = E.vendor(book)
        if v then return "book",book end
    end
    local r = N.row("r",recipe)
    if not rel.books and (r[4] or 0)<=1 and (r[5] or 99)<=60 then return "start" end
end
-- Weight only orders recipes when prices are missing: base price of the vendor, otherwise four times the sell price.
local function weight(id)
    local c = E.cost(id)
    if c then return c.v,true end
    local r = N.row("i",id)
    return r and (r[18] and r[18]/(r[19] or 1) or (r[17] or 25)*4) or 100,false
end
-- Segments {r, from, to, crafts, how, book, cost or nil} or {gap, from, to}. Runs inside a job.
local function route(skill,from,to)
    local pool, n = {}, 0
    for id,r in pairs(N.whole("r").rows.r) do
        n = n+1
        if r[3]==skill and (r[7] or 0)>from and (N.learnAt(r) or 0)<to and not C.slow[id] then
            local how,book = access(id)
            if how then
                local sum, priced = 0, true
                for _,m in ipairs(E.mats(id)) do
                    local v,ok = weight(m[1])
                    sum, priced = sum+v*m[2], priced and ok
                end
                pool[#pool+1] = {id=id,row=r,sum=sum,priced=priced,how=how,book=book,factor=how=="known" and 1 or how=="book" and 1.3 or 1.05}
            end
        end
        if n%60==0 then N.pause() end
    end
    table.sort(pool,function(a,b) return a.id<b.id end)
    local out, last = {list={},cost=0,crafts=0,priced=true}, nil
    for rank=from,to-1 do
        local best, keep
        for _,p in ipairs(pool) do
            local step = level(p.row,rank)
            if step then
                local value = (p.sum+1)*p.factor/C.chance[step]*(p.priced and 1 or 1.2)
                if not best or value<best then best,last=value,{pool=p,step=step} end
                if keep==nil and out.now and out.now.pool==p then keep={value=value,step=step} end
            end
        end
        local seg = out.list[#out.list]
        if not best then
            -- The data has no way here. The route says so and goes on where it can.
            if not seg or not seg.gap then seg={gap=true,from=rank} out.list[#out.list+1]=seg end
            seg.to, out.now, out.gap = rank+1, nil, out.gap or rank
        else
            local now = last
            -- Small savings are not worth another recipe.
            if keep and keep.value<=best*1.2 then now={pool=out.now.pool,step=keep.step} end
            if not out.now or out.now.pool~=now.pool then
                seg = {r=now.pool.id,from=rank,to=rank,crafts=0,how=now.pool.how,book=now.pool.book,sum=now.pool.sum,priced=now.pool.priced}
                out.list[#out.list+1] = seg
            end
            out.now = now
            seg.to = rank+1
            seg.crafts = seg.crafts+1/C.chance[now.step]
        end
        if rank%5==0 then N.pause() end
    end
    out.now = nil
    for _,seg in ipairs(out.list) do
        if not seg.gap then
            seg.crafts = math.ceil(seg.crafts-1e-6)
            if seg.priced then seg.cost=seg.sum*seg.crafts out.cost=out.cost+seg.cost else out.priced=false end
            out.crafts = out.crafts+seg.crafts
        end
    end
    return out
end
local routes = {}
function C.route(skill,to,done)
    local from = math.max(1,N.player.skills[skill] or 1)
    local key = table.concat({skill,from,to,E.stamp,E.market()},":")
    local hit = routes[skill]
    if hit and hit.key==key then return hit.route end
    if from>=to then return {list={},cost=0,crafts=0,priced=true} end
    if N.combat() or N.busy("route") or not (N.pack("r") and N.pack("i") and N.pack("n")) then return end
    N.job("route",function() return route(skill,from,to) end,function(list) routes[skill]={key=key,route=list} done() end)
end

-- Gathering --------------------------------------------------------------
local nodeIndex
-- Herb or vein that yields the item: {o, kind, skill, rate}, best sample first
function C.source(id)
    if not nodeIndex then
        nodeIndex = {}
        local d = N.whole("o")
        for o,r in pairs(d and d.rows.o or {}) do
            if r[3]=="herb" or r[3]=="ore" then
                for _,kind,item,rest in N.links(d.rel.o[o] and d.rel.o[o].loot) do
                    local c = N.cells(rest)
                    if kind=="i" and c[3] and c[1] and c[2] and d.rel.o[o].pos then
                        local list = nodeIndex[item] or {}
                        nodeIndex[item] = list
                        list[#list+1] = {o=o,kind=r[3],skill=r[4],rate=c[1]/c[2],tries=c[2]}
                    end
                end
            end
        end
        for _,list in pairs(nodeIndex) do
            table.sort(list,function(a,b) if a.rate*math.min(20,a.tries)~=b.rate*math.min(20,b.tries) then return a.rate*math.min(20,a.tries)>b.rate*math.min(20,b.tries) end return a.o<b.o end)
        end
    end
    return nodeIndex[id] and nodeIndex[id][1],nodeIndex[id]
end
-- Zones with known positions the skill already allows: {zone, spots, seen, nodes={o=n}, value}
function C.fields(skill)
    local kind, rank = C.gathering[skill], N.player.skills[skill] or 0
    local d = N.whole("o")
    local zones, out = {}, {}
    for o,r in pairs(kind and d and d.rows.o or {}) do
        local rel = d.rel.o[o]
        if r[3]==kind and (r[4] or 1)<=math.max(1,rank) and rel and rel.pos then
            local value = 0
            for _,k,item,rest in N.links(rel.loot) do
                local c = N.cells(rest)
                if k=="i" and c[3]==skill and c[2]>=5 then
                    local p = E.price(item)
                    if p then value=value+p.v*c[1]/c[2] end
                end
            end
            for _,s in ipairs(N.spots(rel.pos)) do
                local z = zones[s[1]]
                if not z and N.row("z",s[1]) then z={zone=s[1],spots=0,seen=0,nodes={},value=0,rank=0} zones[s[1]]=z out[#out+1]=z end
                if z then
                    z.spots, z.seen, z.value = z.spots+1, z.seen+(s[4] and 1 or 0), z.value+value
                    z.nodes[o] = (z.nodes[o] or 0)+1
                    z.rank = z.rank+(r[4] or 1)
                end
            end
        end
    end
    -- With prices the richest zone leads, otherwise the one with the highest nodes you can already gather.
    table.sort(out,function(a,b)
        if a.value~=b.value then return a.value>b.value end
        if a.rank~=b.rank then return a.rank>b.rank end
        return a.zone<b.zone
    end)
    return out
end
-- Visits every known position once: nearest neighbour first, then crossings are untangled.
function C.tour(zone,nodes)
    local points = {}
    for o in pairs(nodes) do
        for _,s in ipairs(N.spots(N.rel("o",o).pos)) do
            if s[1]==zone then points[#points+1]={x=s[2],y=s[3],o=o} end
        end
    end
    table.sort(points,function(a,b) if a.x~=b.x then return a.x<b.x end if a.y~=b.y then return a.y<b.y end return a.o<b.o end)
    -- Two sources often name the same place.
    local kept = {}
    for _,p in ipairs(points) do
        local near
        for _,q in ipairs(kept) do if (p.x-q.x)^2+(p.y-q.y)^2<.0004 then near=true break end end
        if not near and #kept<60 then kept[#kept+1]=p end
    end
    local function far(a,b) return math.sqrt(((a.x-b.x)*1.5)^2+(a.y-b.y)^2) end
    local start = 1
    if call(C_Map and C_Map.GetBestMapForUnit,"player")==zone and C_Map.GetPlayerMapPosition then
        local at = call(C_Map.GetPlayerMapPosition,zone,"player")
        local x,y
        if type(at)=="table" and at.GetXY then x,y=call(at.GetXY,at) end
        if type(x)=="number" and type(y)=="number" then
            for i,p in ipairs(kept) do if far({x=x,y=y},p)<far({x=x,y=y},kept[start]) then start=i end end
        end
    end
    local out = {}
    if #kept>0 then out[1]=table.remove(kept,start) end
    while #kept>0 do
        local best = 1
        for i=2,#kept do if far(out[#out],kept[i])<far(out[#out],kept[best]) then best=i end end
        out[#out+1] = table.remove(kept,best)
    end
    local better, rounds = true, 0
    while better and rounds<12 do
        better, rounds = false, rounds+1
        for i=1,#out-2 do
            for j=i+2,#out do
                local a,b,c,d = out[i],out[i+1],out[j],out[j%#out+1]
                if d~=a and far(a,c)+far(b,d)<far(a,b)+far(c,d)-1e-6 then
                    local x,y = i+1,j
                    while x<y do out[x],out[y]=out[y],out[x] x,y=x+1,y-1 end
                    better = true
                end
            end
        end
    end
    return out
end
-- The player asks for every waypoint. Nothing moves or advances on its own.
function C.go(step)
    local t = C.trip
    if not t or #t.points==0 then return end
    t.at = (t.at-1+step)%#t.points+1
    local p = t.points[t.at]
    N.map.waypoint(t.zone,p.x,p.y,t.at.." / "..#t.points.."  "..N.name("o",p.o))
end
function C.travel(zone,nodes)
    C.trip = {zone=zone,nodes=nodes,points=C.tour(zone,nodes),at=1}
    C.go(0)
end

-- Profession pairs -------------------------------------------------------
-- Counted from the recipes: which gathering skill feeds a craft, and how much of it the own class can wear.
function C.pairs()
    if C.pairList and C.pairClass==N.player.classID then return C.pairList end
    local from = {}
    local function gatherers(id)
        if not from[id] then
            local set = {}
            for _,_,_,rest in N.links(N.rel("i",id).d) do
                local c = N.cells(rest)
                if c[3] then set[c[3]]=true end
            end
            -- Bars count for the ore they are smelted from.
            for _,_,recipe in N.links(N.rel("i",id).c) do
                if N.row("r",recipe)[3]==186 then set[186]=true end
            end
            from[id] = set
        end
        return from[id]
    end
    local crafts = {}
    local d = N.whole("r")
    if not d then return {} end
    for id,r in pairs(d.rows.r) do
        if A.crafting[r[3]] and A.primary[r[3]] then
            local c = crafts[r[3]] or {skill=r[3],all=0,wear=0,feed={}}
            crafts[r[3]] = c
            c.all = c.all+1
            local item = r[8] and N.row("i",r[8])
            if item and (item[3] or 0)>=2 and N.gear.byType[item[8]] and N.allowed(item[10],N.player.classID)~=false and N.gear.usable(r[8],setmetatable({[12]=0},{__index=item}),60) then c.wear=c.wear+1 end
            local seen = {}
            for _,m in ipairs(E.mats(id)) do for s in pairs(gatherers(m[1])) do seen[s]=true end end
            for s in pairs(seen) do c.feed[s]=(c.feed[s] or 0)+1 end
        end
    end
    local out = {}
    for _,c in pairs(crafts) do
        local best
        for s,n in pairs(c.feed) do if A.primary[s] and (not best or n>c.feed[best] or n==c.feed[best] and s<best) then best=s end end
        c.share = best and c.feed[best]/c.all or 0
        c.partner = c.share>=.25 and best or nil
        out[#out+1] = c
    end
    table.sort(out,function(a,b) if a.wear~=b.wear then return a.wear>b.wear end return a.skill<b.skill end)
    C.pairList, C.pairClass = out, N.player.classID
    return out
end

-- Recommendations --------------------------------------------------------
local function text(key,...) return string.format(L(key),...) end
local function page(name,key) return function() local v=N.ui.views[name] v.key=key or v.key if v.text then v.text="" end N.ui.show(name) end end
A.source("queue","crafting","professions",function(add)
    for _,e in ipairs(C.queue()) do
        local n = math.min(e.n,C.possible(e.r))
        if n>0 and N.recipeKnown(e.r) then
            add{key="craft"..e.r,priority=60,kind="r",id=e.r,icon="recipe",title=text("adv_craft",N.name("r",e.r),n),reason=L("adv_craft_why"),go=page("crafting","queue")}
            break
        end
    end
    local groups,list = C.shopping()
    if #list>0 then
        add{key="shopping",priority=33,icon="vendor",title=text("adv_buy",#list),reason=text("adv_buy_why",#groups.vendor,#groups.market),go=page("crafting","buy")}
    end
end)
A.source("twinks","characters",nil,function(add)
    for _,e in ipairs(N.enabled("crafting") and C.plan().lines or {}) do
        if e.away>0 then
            local c = K.count(e.id)
            local who = c.vault>0 and L("place_vault")
            for _,o in ipairs(c.others) do who = who or o.reach and o.name end
            if who then add{key="fetch"..e.id,priority=46,kind="i",id=e.id,title=text("adv_fetch",e.away,N.name("i",e.id)),reason=text("adv_fetch_why",who),go=page("crafting","queue")} end
            break
        end
    end
    for _,c in ipairs(K.list()) do
        local m = c.data.stock and c.data.stock.mail
        local days = m and m.expires and (m.expires-N.now())/86400
        if days and days<=5 and days>0 and (m.count or 0)>0 then
            add{key="mail"..c.key,priority=days<=2 and 86 or 58,icon="vendor",title=text("adv_mail",c.data.name or c.key),reason=text("adv_mail_why",m.count,math.max(1,math.floor(days+.5))),go=page("characters",c.key)}
        end
    end
    -- A recipe in the bags that another character can learn
    for id in pairs(K.own.bags) do
        local r = N.row("i",id)
        local taught = r and r[6]==9 and N.rel("i",id).t
        for _,_,recipe in N.links(taught) do
            local row = N.row("r",recipe)
            for _,c in ipairs(K.friends()) do
                local rank = c.data.skills and c.data.skills[row[3]]
                if rank and rank>=(r[13] or row[4] or 0) and c.data.recipes and not K.knows(c,recipe) and r[14]~=1 then
                    add{key="book"..id,priority=44,kind="i",id=id,title=text("adv_book",N.name("i",id),c.data.name or c.key),reason=text("adv_book_why",N.term("skill",row[3]),rank)}
                    break
                end
            end
        end
    end
end)
A.source("bags","economy",nil,function(add)
    if not K.free or K.free>4 then return end
    local sales = E.sales()
    add{priority=K.free<=1 and 64 or 40,icon="vendor",title=text("adv_bags",K.free),reason=sales and sales.junk>0 and text("adv_bags_why",N.money(math.floor(sales.junk))) or L("adv_bags_note"),go=page("economy","sell")}
end)
A.source("profit","economy","gold",function(add)
    local best = E.profitList and E.profitList.list[1]
    if best and best.profit>0 and best.via=="market" and best.age<=7 then
        add{key="profit"..best.id,priority=35,kind="r",id=best.id,icon="recipe",title=text("adv_profit",N.name("r",best.id)),reason=text("adv_profit_why",N.money(math.floor(best.profit))),go=page("economy","profit")}
    end
end)
