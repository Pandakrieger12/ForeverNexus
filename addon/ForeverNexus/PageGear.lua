local _, N = ...
local U, L = N.ui, N.L
local X, G, A = N.talents, N.gear, N.advisor
-- Gear planner: all slots on the left, the chosen slot, reference set or wish list on the right.
local P = {icon="gear",module="ratings",key="head"}
U.views.gear = P
U.gear = P
P.levels = {20,30,40,50,60}

local function number(v) return string.format(math.abs(v)>=100 and "%.0f" or "%.1f",v) end
local function percent(a,b) return b>0 and string.format("%d %%",math.min(100,100*a/b)+.5) or "–" end
-- "Strength 20, Critical strike 14" with a note on capped ratings
local function explain(parts)
    local out={}
    for _,v in ipairs(parts or {}) do
        out[#out+1]=G.statName(v[1]).." "..(v[5] and "~" or "")..(v[1]=="W" and number(v[2]) or v[2])..(v[5] and " ("..L("estimated")..")" or "")..(v[4]>.05 and " ("..string.format(L("capLost"),number(v[4]))..")" or "")
        if #out==6 then break end
    end
    return table.concat(out,"  ·  ")
end
U.explainStats = explain
local function marks(m)
    if not m then return end
    local out={}
    if m.effect then out[1]=L("markEffect") elseif m.special then out[1]=L("markSpecial") end
    if m.random then out[#out+1]=L("markRandom") end
    return #out>0 and table.concat(out,"  ·  ") or nil
end
local function join(...)
    local out={}
    for i=1,select("#",...) do local v=select(i,...) if v and v~="" then out[#out+1]=v end end
    return table.concat(out,"  ·  ")
end
-- "+14 Strength  ·  -6 Spirit": what an upgrade changes, biggest differences first
local function changes(list)
    local out={}
    for _,v in ipairs(list) do
        local whole=v[2]==math.floor(v[2])
        out[#out+1]=string.format(whole and "%+d" or "%+.1f",v[2]).." "..G.statName(v[1])
        if #out==5 then break end
    end
    return table.concat(out,"  ·  ")
end
U.explainChanges = changes
local function wishAct(id)
    local on=G.wished(id)
    return {icon=on and "check" or "star",tip=L(on and "wishRemove" or "wishAdd"),run=function() G.wish(id) A.reset() P.left:refresh() end}
end
function P.select(key)
    P.key=key
    if P.frame and P.frame:IsVisible() then P.draw() end
end

-- Left --------------------------------------------------------------------
local function slots()
    local plan=G.current
    local build,automatic=X.build()
    local list={{t="title",text=L("gear")}}
    if build then list[2]={t="link",icon="star",text=build.name,right=L(automatic and "suggested" or "chosen"),go=function() U.show("talents") end} end
    local function entry(key,text,right,icon,image,note)
        list[#list+1]={t="link",text=text,right=right,icon=icon,image=image,note=note,active=P.key==key,go=function() P.select(key) end}
    end
    if plan then list[#list+1]={t="bar",label=L("barGear"),value=plan.possible>0 and plan.total/plan.possible or 0,text=percent(plan.total,plan.possible)}
    else list[#list+1]={t="text",text=L(N.combat() and "combat" or "working"),role="muted"} end
    local cells,have=G.reference(build)
    entry("set",L("setTitle"),cells and have.." / "..#cells or "–","check")
    entry("wish",L("wishTitle"),tostring(#G.wishes()),"star")
    list[#list+1]={t="gap",size=6}
    for _,s in ipairs(G.slots) do
        local e=plan and plan.slots[s.key]
        local names,image={},nil
        for _,slot in ipairs(s.slots) do
            local id=G.itemID(N.player.gear[slot])
            local r=id and N.row("i",id)
            if r then names[#names+1]=N.title(r) image=image or N.picture("i",r) end
        end
        local right=e and (e.joined and "" or e.unsure and L("unknown") or percent(e.score,e.top)) or ""
        entry(s.key,L("slot_"..s.key),right,"item",image,#names>0 and table.concat(names,", ") or L("slotEmpty"))
    end
    return list
end

-- Right -------------------------------------------------------------------
local function upgrade(list,e,right,why)
    local source=G.sourceText(e)
    list[#list+1]={t="link",kind="i",id=e.id,right=right,note=join(source,marks(e.marks)),act=wishAct(e.id)}
    if why and #why>0 then list[#list+1]={t="text",text=changes(why),role="muted",font="small",indent=22} end
end
local function enchants(list,context,key)
    local found=G.enchants(context,key,5)
    if #found==0 then return end
    list[#list+1]={t="head",text=L("enchants")}
    local worn=N.player.gear[G.slot[key].slots[1]]
    local current=G.enchant(worn)
    if worn then
        local name=current and current>0 and (G.enchantName(current) or L("enchantOther"))
        list[#list+1]={t="field",label=L("enchantNow"),value=name or L("enchantNone")}
    end
    for _,e in ipairs(found) do
        local kind,id="i",e.item
        if not id or not N.row("i",id) then kind,id=e.recipe and N.row("r",e.recipe) and "r" or nil,e.recipe end
        list[#list+1]={t="link",kind=kind,id=kind and id or nil,icon="star",text=N.german() and e.de or e.en,right="+"..number(e.score),note=explain(e.parts),active=current==e.effect,go=not kind and function() end or nil}
    end
end
-- Purpose of the ratings. Raids need the raid level.
function U.purposes(level)
    local out={}
    for _,v in ipairs(G.purposes) do
        if v~="raid" or (level or N.player.level or 1)>=60 then
            out[#out+1]={v,v=="auto" and L("auto") or L("purpose_"..v),L("purpose_"..v.."_tip")}
        end
    end
    return out
end
function U.purposeChoice(level,done)
    local now,automatic=G.purpose(level,X.build())
    return {t="choice",label=L("gearFor"),options=U.purposes(level),value=automatic and "auto" or now,note=automatic and L("auto")..": "..L("purpose_"..now) or nil,
        set=function(v) N.char.gearFor=v~="auto" and v or nil A.reset() if done then done() end end}
end
local function basis(list,context)
    local s=context.style
    list[#list+1]={t="head",text=L("ratingTitle")}
    list[#list+1]={t="text",text=string.format(L("ratingRule"),N.german() and s.de or s.en),role="muted",font="small"}
    list[#list+1]={t="text",text=L("basis_"..s.evidence)..":  "..L("basis_"..s.evidence.."_weights"),role="muted",font="small"}
    list[#list+1]={t="text",text=L("purpose_"..context.purpose)..":  "..L("purpose_"..context.purpose.."_tip"),role="muted",font="small"}
    if context.purpose~="raid" then list[#list+1]={t="text",text=string.format(L("ratingLow"),context.level,context.strength*100+.5),role="accent",font="small"} end
    local caps={}
    for _,letter in ipairs({"H","x"}) do
        if context.limits[letter] and context.weights[letter] then caps[#caps+1]=G.statName(letter).." "..context.limits[letter] end
    end
    if #caps>0 then list[#list+1]={t="text",text=string.format(L("ratingCaps"),table.concat(caps,", ")),role="muted",font="small"} end
end
local function levelChoice()
    local options={{0,L("levelNow")}}
    for _,v in ipairs(P.levels) do if v>(N.player.level or 1) then options[#options+1]={v,tostring(v)} end end
    return options
end
local function slot()
    local key=P.key
    local list={{t="title",text=L("slot_"..key)}}
    local plan=G.current
    local content={}
    for i,v in ipairs(G.contentOrder) do content[i]={v,L("content_"..v),L("content_"..v.."_tip")} end
    list[#list+1]={t="choice",label=L("gearContent"),options=content,value=G.choice(),set=function(v) N.char.gearContent=v P.refresh() end}
    list[#list+1]=U.purposeChoice(P.level,P.refresh)
    local options=levelChoice()
    if #options>1 then
        list[#list+1]={t="choice",label=L("gearLevel"),options=options,value=P.level or 0,set=function(v) P.level=v>0 and v or nil end}
    end
    if not plan then
        list[#list+1]={t="text",text=L(N.combat() and "combat" or G.broken and "failed" or "working"),role="muted"}
        return list
    end
    if P.level and P.level>(N.player.level or 1) then
        list[#list+1]={t="head",text=string.format(L("bestAt"),P.level)}
        local found=G.preview(key,P.level,G.choice(),function() if P.frame:IsVisible() then P.right:refresh() end end)
        if not found then list[#list+1]={t="text",text=L(N.combat() and "combat" or "working"),role="muted"}
        elseif #found==0 then list[#list+1]={t="text",text=L("gearNothing"),role="muted"}
        else for _,e in ipairs(found) do upgrade(list,e,number(e.score)) end end
        basis(list,G.context(nil,nil,P.level) or plan.context)
        return list
    end
    local e=plan.slots[key]
    list[#list+1]={t="head",text=L("equipped")}
    local any
    for _,place in ipairs(G.slot[key].slots) do
        local w=plan.worn[place]
        if w then
            any=true
            list[#list+1]={t="link",kind="i",id=w.id,right=w.score and number(w.score) or L("unknown"),note=join(explain(w.parts),marks(w.marks),not w.values and L("noValues") or nil)}
        elseif N.player.gear[place] then
            any=true
            list[#list+1]={t="text",text=tostring(N.player.gear[place]).."  ·  "..L("noValues"),role="muted"}
        end
    end
    if not any then list[#list+1]={t="text",text=L("noGear"),role="muted"} end
    if e.blocked then list[#list+1]={t="text",text=L("offBlocked"),role="muted"} end
    if key=="main" or key=="off" then
        local h=plan.hands
        if h.big>0 and h.pair>0 then list[#list+1]={t="text",text=string.format(L("handsNote"),number(h.big),number(h.pair)),role="muted",font="small"} end
    end
    list[#list+1]={t="head",text=L("upgrades")}
    if #e.upgrades==0 then list[#list+1]={t="text",text=L(#e.best>0 and "gearBest" or "gearNothing"),role="muted"} end
    if e.vague and #e.upgrades>0 then list[#list+1]={t="text",text=L("gearVague"),role="accent",font="small"} end
    for i,b in ipairs(e.upgrades) do
        if i>8 then break end
        upgrade(list,b,e.vague and number(b.score) or "+"..number(b.gain),i<=4 and not e.vague and G.reason(plan,key,b) or nil)
        if b.pair then list[#list+1]={t="text",text=L("withOff"),role="muted",font="small",indent=22} end
    end
    list[#list+1]={t="buttons",refresh=false,list={{label=L("gearAll"),run=function()
        U.browse("items",{slot=G.slot[key].types[1],wearable="possible",sort="ilvl"})
    end}}}
    enchants(list,plan.context,key)
    basis(list,plan.context)
    return list
end
local function setView()
    local build=X.build()
    local list={{t="title",text=L("setTitle")},{t="text",text=L("setNote"),role="muted",font="small"}}
    local info=N.talents.style(build)
    if not info or not G.reference(build) then
        list[#list+1]={t="text",text=string.format(L("setNone"),build and build.name or "?")}
        return list
    end
    local both=G.reference(build,true)~=nil
    if both then list[#list+1]={t="choice",options={{false,L("setBefore")},{true,L("setLater")}},value=P.later or false,set=function(v) P.later=v end} end
    local cells,have=G.reference(build,both and P.later)
    list[#list+1]={t="bar",label=build.name,value=have/#cells,text=have.." / "..#cells}
    for _,c in ipairs(cells) do
        local key
        for _,s in ipairs(G.slots) do for _,v in ipairs(s.slots) do if v==c.slot then key=s.key end end end
        local source=not c.have and (N.sourceLine(c.id) or L("noSource")) or nil
        list[#list+1]={t="link",kind="i",id=c.id,active=c.have,right=L("slot_"..key)..(c.have and "  ·  "..L("equipped") or G.owned(c.id) and "  ·  "..L("owned") or ""),
            note=join(source,c.enchant and G.enchantName(c.enchant)),act=wishAct(c.id)}
    end
    return list
end
local function wishView()
    local list={{t="title",text=L("wishTitle")},{t="text",text=L("wishNote"),role="muted",font="small"}}
    for _,id in ipairs(G.wishes()) do
        if N.row("i",id) then
            list[#list+1]={t="link",kind="i",id=id,right=G.owned(id) and L("owned") or nil,note=N.sourceLine(id) or L("noSource"),act={icon="close",tip=L("wishRemove"),run=function() G.wish(id) A.reset() end}}
        end
    end
    return list
end

function P.draw(keep)
    P.left:show(slots,keep)
    P.right:show(P.key=="set" and setView or P.key=="wish" and wishView or slot,keep)
end
function P.create(root)
    local f=U.box("Frame",root,193,78,910,605)
    P.frame=f
    U.rect(f,6,6,340,594,"panel","BACKGROUND",{fade=true})
    U.rect(f,356,6,548,594,"panel","BACKGROUND",{fade=true})
    P.left=U.flow(f,20,20,314,566,"panel")
    P.right=U.flow(f,372,20,518,566,"panel")
end
function P.refresh()
    G.request(function() if P.frame:IsVisible() then P.draw(true) end end)
    P.draw(true)
end
function P.show(keep)
    G.request(function() if P.frame:IsVisible() then P.draw(true) end end)
    P.draw(keep)
end
function P.theme() P.draw(true) end
