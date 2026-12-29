local _, N = ...
N.area = "classes"
local call = N.call
-- Talent trees, builds and the current distribution. Reads only, never spends a point.
local X = {limit=51, first=10}
N.talents = X
local TREE, INDEX, TIER, COL, MAX, PRE, DEFINITION = 4, 5, 6, 7, 8, 9, 10
local NAME, NAMEDE, CLASS, BTREE, ROLE, USE, SOURCE, STYLE, DIGITS = 1, 2, 3, 4, 5, 6, 7, 8, 9

local function db() return N.pack("t") end
local function local2(a,b) return N.german() and b or a end
X.pick = local2

-- Trees ------------------------------------------------------------------
-- {id, name, cells={talent ids by index}} for each of the three trees
local trees, byDefinition, byName = {}, {}, {}
function X.trees(class)
    if trees[class] then return trees[class] end
    local d=db()
    if not d or not d.classes[class] then return end
    local out={}
    for n=1,3 do
        local info=d.trees[class*10+n]
        out[n]={id=class*10+n,en=info[3],de=info[4],cells={}}
    end
    N.whole("t")
    for id,r in pairs(d.rows.t) do
        if r[CLASS]==class then
            out[r[TREE]%10].cells[r[INDEX]]=id
            byDefinition[r[DEFINITION]]=id
            byName[class..r[1]]=id
            byName[class..(r[2] or r[1])]=id
        end
    end
    trees[class]=out
    return out
end
function X.treeName(id)
    local d=db()
    local t=d and d.trees[id]
    return t and local2(t[3],t[4]) or "#"..tostring(id)
end
function X.class() return N.player.classID end
local function row(id) return N.row("t",id) end

-- Distributions are tables {[talent id]=rank}.
function X.sums(class,points)
    local out,total={0,0,0},0
    for id,v in pairs(points) do
        local r=row(id)
        if r and r[CLASS]==class then out[r[TREE]%10]=out[r[TREE]%10]+v total=total+v end
    end
    return out,total
end
local function above(points,r)
    local n=0
    for id,v in pairs(points) do
        local o=row(id)
        if o and o[TREE]==r[TREE] and o[TIER]<r[TIER] then n=n+v end
    end
    return n
end
-- Tier and prerequisite rules of the game
function X.open(points,id)
    local r=row(id)
    if not r then return false end
    if r[PRE] and (points[r[PRE]] or 0)<row(r[PRE])[MAX] then return false,"pre" end
    if above(points,r)<5*r[TIER] then return false,"tier" end
    return true
end
function X.can(points,id,limit)
    local r=row(id)
    if not r or (points[id] or 0)>=r[MAX] then return false end
    local _,total=X.sums(r[CLASS],points)
    if total>=(limit or X.limit) then return false end
    return X.open(points,id)
end
function X.valid(class,points)
    local _,total=X.sums(class,points)
    if total>X.limit then return false end
    for id,v in pairs(points) do
        local r=row(id)
        if not r or r[CLASS]~=class or v<0 or v>r[MAX] or v>0 and not X.open(points,id) then return false,id end
    end
    return true
end
function X.change(points,id,delta,class)
    local after=N.copy(points)
    after[id]=(after[id] or 0)+delta
    if after[id]==0 then after[id]=nil end
    if delta>0 and not X.can(points,id) or not X.valid(class,after) then return points,false end
    return after,true
end

-- Digits per tree in reading order, trees separated by "-". The WoWSims project uses the same form.
function X.decode(class,text)
    local list=X.trees(class)
    if not list or type(text)~="string" or not text:find("^[%d%-]+$") then return end
    local points,tree={},0
    for part in (text.."-"):gmatch("(%d*)%-") do
        tree=tree+1
        if tree>3 or #part>#list[tree].cells then return end
        for i=1,#part do
            local v=tonumber(part:sub(i,i))
            if v>0 then points[list[tree].cells[i]]=v end
        end
    end
    if not X.valid(class,points) then return end
    return points
end
function X.encode(class,points)
    local out={}
    for n,tree in ipairs(X.trees(class)) do
        local s={}
        for i,id in ipairs(tree.cells) do s[i]=points[id] or 0 end
        out[n]=table.concat(s):gsub("0+$","")
    end
    return (table.concat(out,"-"):gsub("%-+$",""))
end

-- What the client reports ------------------------------------------------
local current
function X.forget() current=nil end
local function ranks(node)
    for _,key in ipairs({"ranksPurchased","currentRank","activeRank"}) do
        local v=node[key]
        if not N.secret(v) and type(v)=="number" then return v end
    end
    return 0
end
local function match(config,node,class)
    local active,entries=N.is("table",node.activeEntry),N.is("table",node.entryIDs)
    local entry=active and N.is("number",active.entryID) or entries and N.is("number",entries[1])
    local e=entry and call(C_Traits.GetEntryInfo,config,entry)
    local definition=type(e)=="table" and N.is("number",e.definitionID)
    if not definition then return end
    if byDefinition[definition] then return byDefinition[definition] end
    local info=call(C_Traits.GetDefinitionInfo,definition)
    local spell=type(info)=="table" and (N.is("number",info.spellID) or N.is("number",info.overriddenSpellID))
    if not spell then return end
    if row(spell) and row(spell)[CLASS]==class then return spell end
    local title=call(C_Spell and C_Spell.GetSpellName,spell)
    return type(title)=="string" and byName[class..title] or nil
end
-- {points=, spent=, unspent=, unknown=} or nil when the client gives no answer
function X.read()
    if current~=nil then return current or nil end
    local class=X.class()
    if not class or not X.trees(class) then return end
    current=false
    if not C_Traits then return end
    local config=call(C_ClassTalents and C_ClassTalents.GetActiveConfigID)
    if not config and C_SpecializationInfo then
        config=call(C_SpecializationInfo.GetCombatConfigIDForSpecGroup,call(C_SpecializationInfo.GetActiveSpecGroup or GetActiveSpecGroup) or 1)
    end
    local info=config and call(C_Traits.GetConfigInfo,config)
    if type(info)~="table" or not N.is("table",info.treeIDs) then return end
    local state={points={},spent=0,unknown=0,seen=0}
    for _,tree in ipairs(info.treeIDs) do
        for _,id in ipairs(N.is("table",(call(C_Traits.GetTreeNodes,tree))) or {}) do
            local node=call(C_Traits.GetNodeInfo,config,id)
            if type(node)=="table" then
                state.seen=state.seen+1
                local v=ranks(node)
                if v>0 then
                    local talent=match(config,node,class)
                    if talent then state.points[talent]=v state.spent=state.spent+v else state.unknown=state.unknown+v end
                end
            end
        end
    end
    if state.seen==0 then return end
    local has,a,b=call(C_ClassTalents and C_ClassTalents.HasUnspentTalentPoints)
    a,b=N.is("number",a) or 0,N.is("number",b) or 0
    if has==true then state.unspent=math.max(1,a+b)
    elseif has==false then state.unspent=0
    else state.unspent=math.max(0,math.min(X.limit,(N.player.level or 0)-X.first+1)-state.spent-state.unknown) end
    current=state
    return state
end

-- Builds -----------------------------------------------------------------
-- Ready made builds carry the token "b<id>", own builds "u<number>".
local function own(n)
    local b=N.account.builds[n]
    if not b then return end
    return {token="u"..n,own=n,name=b.name,class=b.class,tree=b.tree,role=b.role,use=b.use or "pve",source="self",style=b.style,digits=b.talents}
end
function X.get(token)
    local kind,n=tostring(token or ""):match("^([bu])(%d+)$")
    n=tonumber(n)
    if kind=="u" then return own(n) end
    local r=kind and N.row("b",n)
    if r then return {token=token,id=n,name=local2(r[NAME],r[NAMEDE]),class=r[CLASS],tree=r[BTREE],role=r[ROLE],use=r[USE],source=r[SOURCE],style=r[STYLE],digits=r[DIGITS]} end
end
function X.points(build)
    if not build.points then build.points=X.decode(build.class,build.digits) or {} end
    return build.points
end
function X.list(class)
    local d,out=db(),{}
    for _,id in ipairs(d and d.order.b.id or {}) do
        if d.rows.b[id][CLASS]==class then out[#out+1]=X.get("b"..id) end
    end
    local mine={}
    for n,b in pairs(N.account.builds) do if b.class==class then mine[#mine+1]=n end end
    table.sort(mine)
    for _,n in ipairs(mine) do out[#out+1]=own(n) end
    return out
end
function X.style(build)
    local d=db()
    return d and build and d.styles[build.style],d
end

-- Shared points of two distributions as a share of the first one
local function overlap(points,other)
    local same,total=0,0
    for id,v in pairs(points) do total=total+v same=same+math.min(v,other[id] or 0) end
    return total>0 and same/total or 0
end
X.overlap=overlap
-- Probable spec: {tree, role, certainty = sure|likely|unclear, spent, sums, build}
function X.detect()
    local state=X.read()
    if not state then return end
    local class=X.class()
    local sums,total=X.sums(class,state.points)
    if total==0 then return {certainty="none",spent=0,sums=sums} end
    local best,second=1,nil
    for n=2,3 do if sums[n]>sums[best] then best=n end end
    for n=1,3 do if n~=best and (not second or sums[n]>sums[second]) then second=n end end
    local out={tree=class*10+best,spent=total,sums=sums}
    if total<5 or sums[best]==sums[second] then out.certainty="unclear"
    elseif sums[best]>=.6*total and total>=10 then out.certainty="sure"
    else out.certainty="likely" end
    -- The closest ready made build of that tree tells the role.
    local close,roles={},{}
    for _,b in ipairs(X.list(class)) do
        if not b.own and b.tree==out.tree then
            local score=overlap(state.points,X.points(b))
            if not close.score or score>close.score then close={score=score,build=b} end
            if not roles[b.role] or score>roles[b.role] then roles[b.role]=score end
        end
    end
    if close.build then
        out.build,out.role=close.build,close.build.role
        for role,score in pairs(roles) do
            if role~=out.role and close.score-score<.05 then out.roleOpen=true end
        end
    end
    return out
end

-- Tree and role in use: the player's own choice wins over the detection.
function X.direction()
    local play,d=N.char.play,X.detect()
    local class=X.class()
    local tree=type(play.spec)=="number" and class and math.floor(play.spec/10)==class and play.spec or nil
    local role=play.role and play.role~="none" and play.role or nil
    return tree or d and d.tree,role or not tree and d and d.role or nil,tree~=nil or role~=nil,d
end
-- Ready made builds, best fitting first: by tree, role, purpose and similarity to the spent points.
-- fit: what speaks for each, {tree=, role=, use=, same=share of the spent points}
function X.ranked()
    local class,out=X.class(),{}
    if not class or not X.trees(class) then return out end
    local tree,role=X.direction()
    local state=X.read()
    local use=N.char.play.content=="pvp" and "pvp" or (N.player.level or 1)<60 and "level" or "pve"
    for n,b in ipairs(X.list(class)) do
        if not b.own then
            b.fit={tree=b.tree==tree,role=b.role==role,use=b.use==use,same=state and state.spent>0 and overlap(state.points,X.points(b)) or nil}
            b.score=(b.fit.tree and 4 or 0)+(b.fit.role and 5 or 0)+(b.fit.use and 2 or 0)+(b.use=="pve" and .5 or 0)+3*(b.fit.same or 0)
            b.place=n
            out[#out+1]=b
        end
    end
    table.sort(out,function(a,b) if a.score~=b.score then return a.score>b.score end return a.place<b.place end)
    return out
end
-- Best fitting build for a character. Own choice first.
function X.build()
    local class=X.class()
    if not class or not X.trees(class) then return end
    local chosen=X.get(N.char.build)
    if chosen and chosen.class==class and next(X.points(chosen)) then return chosen,false end
    return X.ranked()[1],true
end
-- Reasons for and against a build of the own class as readable lines: {text, role}
function X.why(build)
    local out,state={},X.read()
    local function add(role,key,...) out[#out+1]={string.format(N.L(key),...),role} end
    local tree,role,chosen=X.direction()
    if tree then
        if build.tree==tree then add("muted",chosen and "whyTreeChosen" or "whyTree",X.treeName(tree)) else add("accent","whyTreeOther",X.treeName(build.tree)) end
    end
    if role then add(build.role==role and "muted" or "accent",build.role==role and "whyRole" or "whyRoleOther",N.L("playRole_"..build.role)) end
    add("muted","whyUse_"..build.use)
    if state and state.spent>0 then
        local same=overlap(state.points,X.points(build))
        local wrong=math.floor(state.spent*(1-same)+.5)
        add("muted","whySame",state.spent-wrong,state.spent)
        if wrong>0 then add("accent","whyRespec",wrong) end
    end
    return out
end
function X.choose(token)
    N.char.build=token
    N.ui.refresh()
end

-- Order of a build: finish the main tree first, keep a started talent going, take single point
-- abilities as soon as they open and go down the tree as fast as the rules allow.
function X.order(class,target)
    local sums=X.sums(class,target)
    local sequence={1,2,3}
    table.sort(sequence,function(a,b) if sums[a]~=sums[b] then return sums[a]>sums[b] end return a<b end)
    local list,have,last={},{},nil
    local all=X.trees(class)
    for _,n in ipairs(sequence) do
        while true do
            local pick,rank
            for _,id in ipairs(all[n].cells) do
                if (have[id] or 0)<(target[id] or 0) and X.open(have,id) then
                    local r=row(id)
                    local value=(r[MAX]==1 and 1000 or 0)+(id==last and 500 or 0)+r[TIER]*10-r[COL]
                    if not pick or value>rank then pick,rank=id,value end
                end
            end
            if not pick then break end
            have[pick]=(have[pick] or 0)+1
            list[#list+1]=pick
            last=pick
        end
    end
    return list
end
-- Remaining steps from the current points: {{id, rank, level}}, plus points that are not part of the build.
local memo={}
function X.path(build,state)
    if memo.state==state and memo.digits==build.digits and memo.class==build.class then return memo.steps,memo.extra end
    local target=X.points(build)
    local points=N.copy(state and state.points or {})
    local _,total=X.sums(build.class,points)
    local extra={}
    for id,v in pairs(points) do if v>(target[id] or 0) then extra[#extra+1]={id=id,n=v-(target[id] or 0)} end end
    table.sort(extra,function(a,b) return a.id<b.id end)
    local steps,open={},X.order(build.class,target)
    while total<X.limit do
        local need,found={},nil
        for i,id in ipairs(open) do
            need[id]=(need[id] or 0)+1
            if (points[id] or 0)<need[id] and X.can(points,id) then found=i break end
        end
        if not found then break end
        local id=open[found]
        points[id]=(points[id] or 0)+1
        total=total+1
        steps[#steps+1]={id=id,rank=points[id],level=X.first-1+total}
    end
    memo={state=state,digits=build.digits,class=build.class,steps=steps,extra=extra}
    return steps,extra
end
-- The next recommended talent with the reason as locale keys
function X.next()
    local build,automatic=X.build()
    local state=X.read()
    if not build or not state then return end
    local steps=X.path(build,state)
    return steps[1],build,state,automatic
end

-- Own builds, import and export ------------------------------------------
local function clean(name)
    name=tostring(name or ""):gsub("[|%c:]"," "):gsub("%s+"," "):match("^%s*(.-)%s*$")
    return #name>0 and name:sub(1,40) or nil
end
function X.export(build) return "FN1:"..build.class..":"..build.digits..":"..(clean(build.name) or "") end
-- Accepts exported Forever Nexus texts and plain digits as used by WoWSims.
function X.import(text)
    text=tostring(text or ""):match("^%s*(.-)%s*$")
    local class,digits,name=text:match("^FN1:(%d+):([%d%-]+):?(.*)$")
    class=tonumber(class) or X.class()
    digits=digits or text:match("^[%d%-]+$")
    if not digits then return nil,"importFormat" end
    if not X.trees(class or 0) then return nil,"importClass" end
    local points=X.decode(class,digits)
    if not points or not next(points) then return nil,"importRules" end
    return {class=class,points=points,name=clean(name)}
end
function X.save(class,points,name,use,number)
    local d=db()
    if N.readOnly or not d or not X.valid(class,points) then return end
    local sums=X.sums(class,points)
    local best=1
    for n=2,3 do if sums[n]>sums[best] then best=n end end
    local tree=class*10+best
    -- The closest ready made build supplies role, weights and priorities.
    local close,score
    for _,b in ipairs(X.list(class)) do
        if not b.own then
            local s=overlap(X.points(b),points)+(b.tree==tree and .2 or 0)
            if not score or s>score then close,score=b,s end
        end
    end
    if not number then
        number=1
        while N.account.builds[number] do number=number+1 end
    end
    N.account.builds[number]={name=clean(name) or X.treeName(tree),class=class,tree=tree,talents=X.encode(class,points),
        role=close and close.role or "dps",style=close and close.style,use=use or close and close.use or "pve"}
    return "u"..number
end
function X.delete(number)
    N.account.builds[number]=nil
    if N.char.build=="u"..number then N.char.build=nil end
end

-- Class abilities --------------------------------------------------------
local function known(spell)
    local v=call(C_SpellBook and C_SpellBook.IsSpellKnown,spell)
    if v==nil then v=call(IsPlayerSpell,spell) end
    if v==nil then v=call(IsSpellKnown,spell) end
    if v==nil then return nil end
    return v and true or false
end
-- {spell, level, cost, known} for every rank. A known higher rank counts for the lower ones.
function X.ranks(id)
    local out={}
    for spell,level,cost in (N.rel("a",id).ranks or ""):gmatch("s(%d+):(%d+):(%d+)") do
        out[#out+1]={spell=tonumber(spell),level=tonumber(level),cost=tonumber(cost),known=known(tonumber(spell))}
    end
    local higher
    for i=#out,1,-1 do
        if out[i].known then higher=true elseif higher then out[i].known=true end
    end
    return out
end
-- Ranks the class trainer offers now. nil when the client does not answer.
function X.trainable()
    local d,class,level=db(),X.class(),N.player.level
    if not d or not class or not level then return end
    local out,cost,answered={},0,false
    for _,id in ipairs(d.order.a.level) do
        local r=d.rows.a[id]
        if r[CLASS]==class and N.rel("a",id).npcs and r[5]<=level then
            local pick
            for n,rank in ipairs(X.ranks(id)) do
                if rank.known then answered=true end
                if rank.known==false and rank.level<=level then pick={id=id,rank=n,cost=(pick and pick.cost or 0)+rank.cost,level=rank.level} end
            end
            if pick then out[#out+1]=pick cost=cost+pick.cost end
        end
    end
    if not answered then return end
    return out,cost
end

for _,event in ipairs({"TRAIT_CONFIG_UPDATED","PLAYER_TALENT_UPDATE","CHARACTER_POINTS_CHANGED","TRAIT_TREE_CURRENCY_INFO_UPDATED","SPELLS_CHANGED","PLAYER_LEVEL_UP"}) do
    N.on(event,function() X.forget() N.soon("talents",.4,function() N.ui.refresh() end) end)
end
