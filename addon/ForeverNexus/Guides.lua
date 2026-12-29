local _, N = ...
N.area = "guides"
local L, call = N.L, N.call
local X, G, A = N.talents, N.gear, N.advisor
-- Detail pages for talents, abilities, builds and guides. Guide bodies mix texts with named blocks;
-- a block looks at the character and lists what fits right now.
local describe, block = N.describe, {}
N.blocks = block
local pick = X.pick
local function className(class) return N.label("class",class) end
local function number(v) return (string.format("%.2f",v):gsub("0+$",""):gsub("%.$","")) end

-- The client's own description. Nothing is shown when it has none.
local function clientText(add,spell)
    if N.combat() then return end
    local text=call(C_Spell and C_Spell.GetSpellDescription,spell)
    if type(text)=="string" and text~="" then add.head(L("cache")) add.text(text)
    elseif C_Spell then call(C_Spell.RequestLoadSpellData,spell) end
end
local function stepLinks(add,build,style)
    local own=build and X.points(build) or {}
    local shown=0
    for _,s in ipairs(style.steps or {}) do
        local kind,id=s[1]:match("^(%l)(%d+)$")
        id=tonumber(id)
        if N.row(kind,id) and (kind~="t" or (own[id] or 0)>0) then
            shown=shown+1
            local r=N.row(kind,id)
            local later=kind=="a" and build.class==X.class() and r[5]>(N.player.level or 1)
            add.link(kind,id,later and L("from").." "..r[5] or nil,pick(s[2],s[3]),{text=shown..".  "..N.title(r),role=later and "muted" or "ink"})
        end
    end
    return shown
end
local function weightText(style)
    local list={}
    for k,v in pairs(style.weights) do list[#list+1]={k,v} end
    table.sort(list,function(a,b) if a[2]~=b[2] then return a[2]>b[2] end return a[1]<b[1] end)
    local out={}
    for i,v in ipairs(list) do out[i]=G.statName(v[1]).." "..number(v[2]) end
    return table.concat(out,"  ·  ")
end

function describe.t(add,id,r)
    add.text("#"..id.."   ·   "..className(r[3]).."  ·  "..X.treeName(r[4]),"muted")
    add.field("ranks",r[8])
    if r[6]>0 then add.field("tierNeed",string.format(L("tipTier"),5*r[6],X.treeName(r[4]))) end
    if r[9] then add.link("t",r[9],L("needsFirst")) end
    local state=r[3]==X.class() and X.read()
    if state then add.field("status",(state.points[id] or 0).." / "..r[8]) end
    clientText(add,id)
    local rows={}
    for _,b in ipairs(X.list(r[3])) do
        local v=b.id and X.points(b)[id]
        if v then rows[#rows+1]=function() add.link("b",b.id,v.." / "..r[8]) end end
    end
    add.section("builds",L("inBuilds"),rows)
end
function describe.a(add,id,r,rel)
    local tree=N.lineTree[r[4]]
    add.text("#"..id.."   ·   "..className(r[3])..(tree and "  ·  "..X.treeName(tree) or ""),"muted")
    local rows={}
    for n,v in ipairs(X.ranks(id)) do
        rows[#rows+1]=function()
            add.out[#add.out+1]={t="field",label=L("rank").." "..n,value=L("level").." "..v.level..(v.cost>0 and "  ·  "..N.money(v.cost) or "")
                ..(v.known and "  ·  "..L("known") or v.known==false and r[3]==X.class() and v.level<=(N.player.level or 1) and rel.npcs and "  ·  "..L("known_learnable") or "")}
        end
    end
    add.section("ranks",L("ranks"),rows)
    clientText(add,id)
    if rel.npcs then add.links("trainers",L("learnTrainer"),rel.npcs,function(_,i) return N.where("n",i) end)
    else add.head(L("sources")) add.text(L("notTrainer"),"muted") end
end
function describe.b(add,id,r,_,ctx)
    local b=X.get("b"..id)
    local style,d=X.style(b)
    local points=X.points(b)
    local sums=X.sums(b.class,points)
    add.text(className(b.class).."  ·  "..table.concat(sums," / ").."  ·  "..L("playRole_"..b.role).."  ·  "..L("use_"..b.use),"muted")
    add.text(L("basis_"..b.source)..":  "..L("basis_"..b.source.."_note"),b.source=="own" and "accent" or "muted","small")
    if b.class==X.class() then
        local using=N.char.build=="b"..id
        add.buttons({{label=L(using and "buildActive" or "buildUse"),active=using,tip=L("buildUseTip"),run=function() X.choose(not using and "b"..id or nil) A.reset() end}})
    end
    if #style.steps>0 then
        add.head(L("rotation"))
        add.text(L("rotationNote").."  "..L("basis_"..style.steps_evidence)..".","muted","small")
        stepLinks(add,b,style)
    end
    add.head(L("priorities"))
    add.text(L("weightNote").."  "..L("basis_"..style.evidence)..":  "..L("basis_"..style.evidence.."_weights"),"muted","small")
    add.text(weightText(style))
    local info=d.build[id]
    if info and info.gear then
        local cells,have=G.reference(b)
        add.head(L("setTitle"))
        if b.class==X.class() then add.field("equipped",have.." / "..#cells) end
        local rows={}
        for _,c in ipairs(cells) do rows[#rows+1]=function() add.link("i",c.id,nil,N.sourceLine(c.id) or L("noSource")) end end
        add.section("set",L("setPieces"),rows,L("setNote"))
    end
    local steps=X.path(b,nil)
    local rows={}
    for _,e in ipairs(N.ui.stepRows(steps)) do rows[#rows+1]=function() add.out[#add.out+1]=e end end
    add.section("levels",L("levelPlan"),rows)
end

-- Blocks -----------------------------------------------------------------
-- fn(add, row, context). Lists that depend on quests come from the assistant's last run.
local function working(add) add.text(L(N.combat() and "combat" or "working"),"muted","small") end
function block.zones(add)
    local facts=A.known()
    if not facts then working(add) return end
    local rows={}
    for _,z in ipairs(facts.zones) do
        rows[#rows+1]=function()
            local r=N.row("z",z.id)
            add.link("z",z.id,(r[5] or "?").."–"..(r[6] or r[5] or "?"),string.format(L("fitZonesNote"),z.open))
        end
    end
    if #rows==0 then add.text(L("nothingFits"),"muted") end
    add.section("zones",L("fitZones"),rows)
end
function block.dungeons(add)
    local facts=A.known()
    local seen,rows={},{}
    if not facts then working(add) end
    for _,d in ipairs(facts and facts.dungeons or {}) do
        if not d.raid then
            seen[d.id]=true
            rows[#rows+1]=function() add.link("d",d.id,d.low.."–"..d.high,string.format(L("fitDungeonsNote"),#d.upgrades,d.quests)) end
        end
    end
    add.section("fit",L("fitDungeons"),rows)
    rows={}
    local d=N.pack("d")
    for _,id in ipairs(d and d.order.d.min or {}) do
        if d.rows.d[id][3]~=1 and not seen[id] then rows[#rows+1]=function() add.link("d",id,nil,N.summary("d",id)) end end
    end
    add.section("other",L("otherDungeons"),rows)
end
function block.raids(add)
    local d=N.pack("d")
    for _,id in ipairs(d and d.order.d.id or {}) do
        if d.rows.d[id][3]==1 then add.link("d",id,nil,N.summary("d",id)) end
    end
end
function block.reference(add)
    local b=X.build()
    local cells,have=G.reference(b)
    add.head(L("setTitle"))
    if not cells then add.text(string.format(L("setNone"),b and b.name or "?"),"muted") return end
    add.out[#add.out+1]={t="bar",label=b.name,value=have/#cells,text=have.." / "..#cells}
    if N.enabled("ratings") then add.out[#add.out+1]={t="buttons",refresh=false,list={{label=L("gear"),run=function() N.ui.gear.key="set" N.ui.show("gear") end}}} end
end
-- Amounts for one percent or point, as used by WoWSims for Forever
local ratings={{"H",10,"%"},{"C",14,"%"},{"E",10,"%"},{"x",10,"1"},{"o",12,"%"},{"p",15,"%"},{"b",5,"%"},{"D",1,"1"}}
local function guideBuild(row)
    if row[4]==X.class() then local b=X.build() if b and b.class==row[4] then return b end end
    return X.list(row[4])[1]
end
function block.stats(add,row)
    if not row[4] then
        for _,v in ipairs(ratings) do add.out[#add.out+1]={t="field",label=G.statName(v[1]),value=v[2].."  =  1"..(v[3]=="%" and " %" or " "..L("point"))} end
        return
    end
    local b=guideBuild(row)
    local style=X.style(b)
    add.head(L("priorities").."  ·  "..b.name)
    add.text(weightText(style))
    add.text(L("weightNote").."  "..L("basis_"..style.evidence)..".","muted","small")
end
local guideRole={[5]="tank",[6]="healer",[7]="dps"}
local function buildRows(add,list)
    local rows={}
    for _,b in ipairs(list) do rows[#rows+1]=function() add.link(b.id and "b",b.id,L("use_"..b.use),className(b.class).."  ·  "..X.treeName(b.tree).."  ·  "..L("basis_"..b.source),{text=b.name,icon="star",go=b.own and function() N.ui.planner.open(b.token) end or nil}) end end
    return rows
end
function block.rolebuilds(add,_,_,id)
    local d,role=N.pack("b"),guideRole[id]
    local own,rest={},{}
    for _,i in ipairs(d.order.b.id) do
        local b=X.get("b"..i)
        if b.role==role then local t=b.class==X.class() and own or rest t[#t+1]=b end
    end
    add.section("ownbuilds",L("buildsYour"),buildRows(add,own))
    add.section("restbuilds",L("buildsOther"),buildRows(add,rest))
end
function block.gold(add)
    local list=A.gold(function() N.ui.refresh() end)
    add.head(L("goldList"))
    if not list then working(add) return end
    if #list==0 then add.text(L("nothingFits"),"muted") end
    for _,v in ipairs(list) do add.link("n",v.id,N.money(math.floor(v.value+.5)),A.lootNote(v).."  ·  "..(N.where("n",v.id) or "")) end
    local runs=A.runs()
    if #runs>0 then
        add.head(L("runGold"))
        add.text(L("runGoldNote"),"muted","small")
        for i=1,math.min(5,#runs) do add.link("d",runs[i].id,string.format(L("perHour"),N.money(math.floor(runs[i].hour+.5))),A.runNote(runs[i])) end
    end
end
local gatherers={{182,28},{186,29},{393,30},{356,31}}
function block.gather(add)
    add.head(L("gathering"))
    for _,v in ipairs(gatherers) do
        local rank=N.player.skills[v[1]]
        add.link("g",v[2],rank and tostring(rank) or L("notKnown"))
    end
end
function block.professions(add)
    local d=N.pack("g")
    local rows,rest={},{}
    for _,id in ipairs(d.order.g.id) do
        local r=d.rows.g[id]
        if r[5] then
            local rank=N.player.skills[r[5]]
            local t=rank and rows or rest
            t[#t+1]=function() add.link("g",id,rank and tostring(rank) or nil) end
        end
    end
    add.section("own",L("professions"),rows)
    add.section("other",L("otherProfessions"),rest)
end
function block.rank(add,row)
    local rank=N.player.skills[row[5]]
    add.head(L("skill"))
    if rank then add.out[#add.out+1]={t="bar",label=N.term("skill",row[5]),value=rank/300,text=rank.." / 300"}
    else add.text(L("notLearnedJob"),"muted") end
end
function block.planner(add,skill)
    if not N.enabled("crafting") or not N.player.skills[skill] then return end
    add.out[#add.out+1]={t="buttons",refresh=false,list={{label=L("jobPlanner"),run=function() N.ui.crafting.key=skill N.ui.show("crafting") end}}}
end
function block.profession(add,row)
    block.rank(add,row)
    block.planner(add,row[5])
    local skill=row[5]
    local r=A.recipes(skill)
    local rows={}
    for _,v in ipairs(r.useful) do
        rows[#rows+1]=function()
            add.link("r",v.id,L("chance"..v.chance),v.known and L("known") or N.rel("r",v.id).trainers and L("taught_trainer") or N.rel("r",v.id).books and L("taught_book") or L("taught_none"))
        end
    end
    add.section("useful",L("skillUp"),rows,L("skillUpNote"))
    rows={}
    for _,id in ipairs(r.learn) do rows[#rows+1]=function() add.link("r",id,tostring(N.row("r",id)[4])) end end
    add.section("learn",L("known_learnable"),rows)
    if N.enabled("recipes") then
        add.out[#add.out+1]={t="buttons",refresh=false,list={{label=string.format(L("allRecipes"),r.all),run=function() N.ui.browse("recipes",{skill=skill}) end}}}
    end
end
function block.gathering(add,row)
    block.rank(add,row)
    block.planner(add,row[5])
    local kind=row[5]==182 and "herb" or "ore"
    local rank=N.player.skills[row[5]]
    local d=N.whole("o")
    local list={}
    for id,r in pairs(d and d.rows.o or {}) do if r[3]==kind and r[4] and d.rel.o[id] and d.rel.o[id].pos then list[#list+1]={id,r[4]} end end
    table.sort(list,function(a,b) if a[2]~=b[2] then return a[2]<b[2] end return a[1]<b[1] end)
    local now,later={},{}
    for _,v in ipairs(list) do
        local t=rank and v[2]>rank and later or now
        t[#t+1]=function()
            -- The zone with most known positions
            local best,n
            local count={}
            for _,s in ipairs(N.spots(N.rel("o",v[1]).pos)) do count[s[1]]=(count[s[1]] or 0)+1 end
            for z,c in pairs(count) do if not n or c>n or c==n and z<best then best,n=z,c end end
            add.link("o",v[1],tostring(v[2]),best and string.format(L("mostIn"),N.name("z",best),n) or nil)
        end
    end
    -- The best nodes for the own skill come first.
    if rank then local turned={} for i=#now,1,-1 do turned[#turned+1]=now[i] end now=turned end
    add.section("now",L(rank and "gatherNow" or "gathering"),now)
    add.section("later",L("gatherLater"),later)
end
function block.build(add,row)
    local b=guideBuild(row)
    add.head(L("suggestedBuild"))
    buildRows(add,{b})[1]()
    if row[4]==X.class() then
        local step=X.next()
        if step then add.link("t",step.id,step.rank.." / "..N.row("t",step.id)[8],string.format(L("nextTalentNote"),step.level),{text=L("nextTalent")..":  "..N.name("t",step.id)}) end
    end
end
function block.steps(add,row)
    local b=guideBuild(row)
    local style=X.style(b)
    if not style or #style.steps==0 then return end
    add.head(L("rotation").."  ·  "..b.name)
    stepLinks(add,b,style)
end
function block.builds(add,row) add.section("builds",L("allBuilds"),buildRows(add,X.list(row[4]))) end
function block.abilities(add,row)
    local class=row[4] or X.class()
    local d=N.pack("a")
    if not d or not class then return end
    local own,level=class==X.class(),N.player.level or 1
    if own then
        local list,cost=X.trainable()
        if list and #list>0 then
            local rows={}
            for _,v in ipairs(list) do rows[#rows+1]=function() add.link("a",v.id,N.money(v.cost),L("rank").." "..v.rank) end end
            add.section("train",L("known_learnable").."  ·  "..N.money(cost),rows)
        end
        local rows={}
        for _,id in ipairs(d.order.a.level) do
            local r=d.rows.a[id]
            if r[3]==class and r[5]>level and r[5]<=level+6 then rows[#rows+1]=function() add.link("a",id,L("level").." "..r[5]) end end
        end
        add.section("soon",L("soonAbilities"),rows)
    end
    if N.enabled("classes") then
        add.out[#add.out+1]={t="buttons",refresh=false,list={{label=L("allAbilities"),run=function() N.ui.browse("classes",{gclass=class,form="a"}) end}}}
    end
end

function describe.g(add,id,r,_,ctx)
    local d=N.pack("g")
    add.text(L("group_"..r[3])..(r[4] and "  ·  "..className(r[4]) or r[5] and "  ·  "..N.term("skill",r[5]) or ""),"muted")
    for _,part in ipairs(d.guide[id]) do
        if type(part)=="table" then add.text(pick(part[1],part[2]))
        elseif block[part] then block[part](add,r,ctx,id) end
    end
end

-- One line for lists and tooltips
local summary=N.summary
function N.summary(kind,id)
    local r=N.row(kind,id)
    if not r then return end
    if kind=="t" then return className(r[3]).."  ·  "..X.treeName(r[4])
    elseif kind=="a" then return className(r[3]).."  ·  "..L("form_a")
    elseif kind=="b" then return className(r[3]).."  ·  "..L("playRole_"..r[5]).."  ·  "..L("use_"..r[6]).."  ·  "..L("basis_"..r[7])
    elseif kind=="g" then return L("group_"..r[3]) end
    return summary(kind,id)
end
