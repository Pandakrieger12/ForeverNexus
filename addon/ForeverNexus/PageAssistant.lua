local _, N = ...
local U, L = N.ui, N.L
local X, G, A = N.talents, N.gear, N.advisor
-- Start page: what helps the character next, and how far it is.
local P = {icon="check",module="assistant"}
U.views.dashboard = P
local goals = {"level","dungeons","raids","professions","pvp","gold"}

-- Goals and play direction are shared with settings and setup assistant.
function U.goalButtons()
    local play=N.char.play
    play.goals=type(play.goals)=="table" and play.goals or {}
    local out={}
    for i,g in ipairs(goals) do
        out[i]={label=L("goal_"..g),active=play.goals[g]==true,run=function()
            play.goals[g]=not play.goals[g] or nil
            A.reset()
            if U.page=="dashboard" and P.frame and P.frame:IsVisible() then P.refresh() end
        end}
    end
    return out
end
-- "Fury, probably" for the current talents
function U.detected()
    local d=X.detect()
    if not d then return L("certain_unread") end
    if d.certainty=="none" then return L("certain_none") end
    if d.certainty=="unclear" then return L("certain_unclear") end
    return X.treeName(d.tree)..(d.role and ", "..L("playRole_"..d.role) or "").."  ("..L("certain_"..d.certainty)..")"
end

local function advice()
    local list={{t="title",text=L("adviceTitle")}}
    if N.combat() then list[2]={t="text",text=L("combat"),role="muted"} return list end
    local entries=A.list
    if not entries then list[2]={t="text",text=L(A.broken and "failed" or "working"),role="muted"} return list end
    list[2]={t="text",text=L(#entries>0 and "adviceNote" or "adviceEmpty"),role="muted",font="small",after=8}
    for n,e in ipairs(entries) do
        if n>14 then break end
        list[#list+1]={t="link",kind=e.kind,id=e.id,text=n..".  "..e.title,note=e.reason,right=e.goal and L("yourGoal") or nil,go=e.go,
            image=type(e.icon)=="number" and e.icon or nil,icon=type(e.icon)=="string" and e.icon or nil,
            act={icon="close",tip=L("adviceHide"),run=function() A.hide(e.key) end}}
        list[#list+1]={t="gap",size=4}
    end
    if (A.hiddenCount or 0)>0 then
        list[#list+1]={t="buttons",list={{label=string.format(L("adviceShow"),A.hiddenCount),run=A.unhide}}}
    end
    if A.pending then list[#list+1]={t="text",text=L("working"),role="muted",font="small"} end
    return list
end

local function share(a,b) return b>0 and a/b or 0 end
local function progress()
    local p,facts=N.player,A.facts
    local level=p.level or 1
    local list={{t="title",text=(p.name or "?")},{t="text",text=(p.class or "?").."  ·  "..L("level").." "..level,role="muted",after=8}}
    local function bar(label,value,text) list[#list+1]={t="bar",label=label,value=value,text=text} end
    if N.enabled("classes") then
        list[#list+1]={t="field",label=L("detected"),value=U.detected()}
        local build,automatic=X.build()
        local state=X.read()
        if build then
            list[#list+1]={t="link",kind=build.id and "b",id=build.id,text=build.name,icon="star",right=L(automatic and "suggested" or "chosen"),go=function() U.show("talents") end}
            if state then
                local done=0
                for id,v in pairs(X.points(build)) do done=done+math.min(v,state.points[id] or 0) end
                bar(L("barBuild"),done/X.limit,done.." / "..X.limit)
            end
        end
    end
    if level<60 then bar(L("barLevel"),level/60,level.." / 60") end
    if N.enabled("ratings") then
        local plan=G.current
        if plan then bar(L("barGear"),share(plan.total,plan.possible),string.format("%d %%",100*share(plan.total,plan.possible)+.5)) end
        if N.enabled("classes") then
            local cells,have=G.reference(X.build())
            if cells then bar(L("barSet"),share(have,#cells),have.." / "..#cells) end
        end
        local wishes,have=G.wishes(),0
        for _,id in ipairs(wishes) do if G.owned(id) then have=have+1 end end
        if #wishes>0 then bar(L("barWish"),share(have,#wishes),have.." / "..#wishes) end
    end
    if facts and N.enabled("quests") then
        local q=facts.quests
        list[#list+1]={t="field",label=L("quests"),value=string.format(L("questCount"),q.done,q.active+#q.ready)}
    end
    list[#list+1]={t="head",text=L("goalsTitle")}
    list[#list+1]={t="buttons",list=U.goalButtons(),refresh=false}
    if facts then
        if N.enabled("quests") and facts.zones[1] then
            list[#list+1]={t="head",text=L("fitZones")}
            for i=1,math.min(4,#facts.zones) do
                local z=facts.zones[i]
                local r=N.row("z",z.id)
                list[#list+1]={t="link",kind="z",id=z.id,right=(r[5] or "?").."–"..(r[6] or r[5] or "?"),note=string.format(L("fitZonesNote"),z.open)}
            end
        end
        if N.enabled("dungeons") then
            local n=0
            for _,d in ipairs(facts.dungeons) do
                if not d.raid or level>=60 then
                    n=n+1
                    if n>4 then break end
                    if n==1 then list[#list+1]={t="head",text=L("fitDungeons")} end
                    list[#list+1]={t="link",kind="d",id=d.id,right=d.low.."–"..d.high,note=string.format(L("fitDungeonsNote"),#d.upgrades,d.quests)}
                end
            end
        end
        if N.enabled("quests") then
            local open={}
            for id in pairs(facts.quests.open) do open[#open+1]=id end
            table.sort(open,function(a,b)
                local x,y=math.abs((N.row("q",a)[3] or 0)-level),math.abs((N.row("q",b)[3] or 0)-level)
                if x~=y then return x<y end
                return a<b
            end)
            if open[1] then list[#list+1]={t="head",text=L("fitQuests")} end
            for i=1,math.min(5,#open) do
                list[#list+1]={t="link",kind="q",id=open[i],right=tostring(N.row("q",open[i])[3] or "?"),note=N.where("q",open[i])}
            end
        end
    end
    return list
end

function P.create(root)
    local f=U.box("Frame",root,193,78,910,605)
    P.frame=f
    U.rect(f,6,6,548,594,"panel","BACKGROUND",{fade=true})
    U.rect(f,564,6,340,594,"panel","BACKGROUND",{fade=true})
    P.left=U.flow(f,22,20,518,566,"panel")
    P.right=U.flow(f,580,20,310,566,"panel")
end
local function draw(keep)
    P.left:show(advice,keep)
    P.right:show(progress,keep)
end
function P.refresh()
    draw(true)
    A.request(function() if P.frame:IsVisible() then draw(true) end end)
end
function P.show(keep)
    draw(keep)
    A.request(function() if P.frame:IsVisible() then draw(true) end end)
end
P.theme=function() draw(true) end
