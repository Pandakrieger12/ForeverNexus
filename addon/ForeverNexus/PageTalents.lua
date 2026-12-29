local _, N = ...
local U, T, L = N.ui, N.theme, N.L
local X, G, A = N.talents, N.gear, N.advisor
-- Talent planner: three trees on the left, build, next steps and actions on the right.
local P = {icon="star",module="classes",cells={}}
U.views.talents = P
U.planner = P
local SIZE, STEPX, STEPY, WIDE = 38, 48, 70, 200
local TREE, TIER, COL, MAX, PRE = 4, 6, 7, 8, 9

-- What is on display ------------------------------------------------------
-- P.token: build, nil follows the build in use. P.edit: {class, points, name, number} while planning.
local function build()
    local b=X.get(P.token)
    if not b then P.token=nil b=X.build() end
    if P.class and b and b.class~=P.class then b=X.list(P.class)[1] end
    return b
end
local function shownClass() return P.edit and P.edit.class or P.class or X.class() end
local function mine(class) return class==X.class() and X.read() or nil end
function P.open(token)
    local b=X.get(token)
    P.token,P.edit,P.notice=b and token,nil,nil
    P.class=b and b.class or nil
    if U.root and U.page=="talents" and P.frame and P.frame:IsVisible() then P.show() else U.toggle("talents") end
end

-- Trees ------------------------------------------------------------------
local function tip(b)
    local id=b.talent
    local r=id and N.row("t",id)
    if not r then return end
    GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
    if not N.call(GameTooltip.SetSpellByID,GameTooltip,id) and GameTooltip:NumLines()==0 then GameTooltip:SetText(N.title(r),1,.85,.58,1,true) end
    local state=mine(r[3])
    if P.edit then GameTooltip:AddLine(string.format(L("tipPlan"),P.edit.points[id] or 0,r[MAX]),.85,.88,.86,true)
    else
        local v=build()
        local goal=v and X.points(v)[id] or 0
        GameTooltip:AddLine(state and string.format(L("tipBoth"),state.points[id] or 0,goal,r[MAX]) or string.format(L("tipPlan"),goal,r[MAX]),.85,.88,.86,true)
    end
    if r[TIER]>0 then GameTooltip:AddLine(string.format(L("tipTier"),5*r[TIER],X.treeName(r[TREE])),.6,.68,.7,true) end
    if r[PRE] then GameTooltip:AddLine(string.format(L("tipPre"),N.name("t",r[PRE]),N.row("t",r[PRE])[MAX]),.6,.68,.7,true) end
    if P.edit then GameTooltip:AddLine(L("tipEdit"),.6,.9,.8,true) end
    GameTooltip:Show()
end
local function click(b,key)
    if not b.talent then return end
    if not P.edit then
        U.show("classes",true)
        U.open("t",b.talent)
        return
    end
    local after,ok=X.change(P.edit.points,b.talent,key=="RightButton" and -1 or 1,P.edit.class)
    if ok then P.edit.points=after P.draw(true) tip(b) end
end
local function cell(i)
    if P.cells[i] then return P.cells[i] end
    local b=CreateFrame("Button",nil,P.board)
    b:SetSize(SIZE,SIZE)
    b.edge=U.rect(b,-2,-2,SIZE+4,SIZE+4,"line","BACKGROUND")
    b.image=U.image(b,0,0,SIZE,134400)
    b.back=U.rect(b,-2,SIZE+3,SIZE+4,17,"soft","ARTWORK")
    b.count=U.text(b,-6,SIZE+3,SIZE+12,17,"small","ink","soft","CENTER")
    b.mark=U.glyph(b,SIZE-9,-7,16,"star","accent","panel")
    b.mark:SetDrawLayer("OVERLAY")
    local glow=b:CreateTexture(nil,"HIGHLIGHT")
    glow:SetAllPoints(b)
    T.skin(glow,"fill","accent",nil,{alpha=.25})
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:SetScript("OnClick",function(self,key) N.safe(click,self,key) end)
    b:SetScript("OnEnter",function(self) N.safe(tip,self) end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    -- Line from the required talent
    b.line=U.rect(P.board,0,0,3,3,"line","BACKGROUND")
    b.bend=U.rect(P.board,0,0,3,3,"line","BACKGROUND")
    P.cells[i]=b
    return b
end
local function place(t,x,y,w,h)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT",P.board,"TOPLEFT",x,-y)
    t:SetSize(w,h)
    t:Show()
end
local function trees(class,target,state)
    local list=X.trees(class)
    local step=not P.edit and state and P.steps and P.steps[1]
    local n=0
    for i,tree in ipairs(list) do
        local left=(i-1)*WIDE
        local sums=X.sums(class,target)
        P.heads[i]:SetText((N.german() and tree.de or tree.en).."   "..T.hex("accent","panel")..sums[i].."|r")
        for _,id in ipairs(tree.cells) do
            local r=N.row("t",id)
            n=n+1
            local b=cell(n)
            local x,y=left+8+r[COL]*STEPX,30+r[TIER]*STEPY
            place(b,x,y,SIZE,SIZE)
            b.talent=id
            b.image:SetTexture(r[11])
            local goal,have=target[id] or 0,state and not P.edit and (state.points[id] or 0) or nil
            b.count:SetText((have or goal).." / "..(have and goal or r[MAX]))
            local done=have and have>=goal and goal>0 or not have and goal>0
            local open=P.edit and X.can(target,id)
            T.role(b.edge,step and step.id==id and "accent" or have and have>goal and "ink" or done and "accent" or (goal>0 or open) and "line" or "soft")
            T.role(b.count,goal>0 and "ink" or "muted")
            b:SetAlpha((goal>0 or (have or 0)>0 or open) and 1 or .45)
            b.mark:SetShown(step and step.id==id or false)
            local p=r[PRE] and N.row("t",r[PRE])
            b.line:Hide() b.bend:Hide()
            if p then
                local px,py=left+8+p[COL]*STEPX,30+p[TIER]*STEPY
                if p[TIER]==r[TIER] then place(b.line,math.min(px,x)+SIZE,y+SIZE/2-1,STEPX-SIZE,3)
                else
                    local from=py+SIZE+20
                    if p[COL]~=r[COL] then
                        from=py+SIZE/2-1
                        place(b.bend,px<x and px+SIZE or x+SIZE/2,from,math.abs(px-x)-SIZE/2+2,3)
                    end
                    place(b.line,x+SIZE/2-1,from,3,math.max(3,y-from-2))
                end
            end
        end
    end
    for i=n+1,#P.cells do P.cells[i]:Hide() P.cells[i].line:Hide() P.cells[i].bend:Hide() P.cells[i].talent=nil end
end

-- Right side --------------------------------------------------------------
-- "10-14  Name 5/5": consecutive points in the same talent share one line.
function U.stepRows(steps,first,limit)
    local out={}
    for _,s in ipairs(steps) do
        local last=out[#out]
        if last and last.id==s.id and last.high==s.level-1 then last.high,last.rank=s.level,s.rank
        else out[#out+1]={id=s.id,low=s.level,high=s.level,rank=s.rank} end
    end
    local rows={}
    for i=first or 1,math.min(#out,limit or #out) do
        local v=out[i]
        rows[#rows+1]={t="link",kind="t",id=v.id,text=(v.low==v.high and v.low or v.low.."–"..v.high).."   "..N.name("t",v.id),right=v.rank.." / "..N.row("t",v.id)[MAX]}
    end
    return rows,#out
end
local function append(list,more) for _,e in ipairs(more) do list[#list+1]=e end end
local function editing()
    local e=P.edit
    local _,total=X.sums(e.class,e.points)
    local list={{t="head",text=L("planTitle")},
        {t="input",label=L("planName"),value=e.name,set=function(v) e.name=v end},
        {t="bar",label=L("planPoints"),value=total/X.limit,text=total.." / "..X.limit},
        {t="field",label=L("planLevel"),value=total>0 and total+X.first-1 or "–"},
        {t="text",text=L("tipEdit"),role="muted",font="small"}}
    list[#list+1]={t="buttons",refresh=false,list={
        {label=L("savePlan"),active=true,enabled=total>0 and not N.readOnly,run=function()
            local token=X.save(e.class,e.points,e.name,e.use,e.number)
            if token then P.token,P.edit,P.notice=token,nil,L("planSaved") P.draw() end
        end},
        {label=L("cancelPlan"),run=function() P.edit=nil P.draw() end},
        {label=L("clearPlan"),run=function() e.points={} P.draw(true) end}}}
    if total>0 then
        list[#list+1]={t="input",label=L("exportText"),copy=true,value=X.export({class=e.class,digits=X.encode(e.class,e.points),name=e.name})}
    end
    return list
end
local function edit(b,copy)
    P.edit={class=b.class,points=N.copy(X.points(b)),name=copy and b.name.." 2" or b.name,number=not copy and b.own or nil,use=b.use}
    P.notice=nil
    P.draw()
end
local function side()
    local class=shownClass()
    if P.edit then return editing() end
    local list={}
    local own=class==X.class()
    local b=build()
    if P.notice then list[1]={t="text",text=P.notice,role="accent"} end
    if own then
        list[#list+1]={t="field",label=L("detected"),value=U.detected()}
        if P.state then
            local r=P.steps and P.steps[1]
            if P.state.unspent and P.state.unspent>0 then list[#list+1]={t="text",text=string.format(L("freePoints"),P.state.unspent),role="accent"} end
            if r then
                list[#list+1]={t="head",text=L("nextTalent")}
                list[#list+1]={t="link",kind="t",id=r.id,right=r.rank.." / "..N.row("t",r.id)[MAX],note=string.format(L("nextTalentNote"),r.level)}
            elseif b and P.steps then list[#list+1]={t="text",text=L("planComplete"),role="muted"} end
        else list[#list+1]={t="text",text=L("noTalentData"),role="muted",font="small"} end
    end
    if b then
        list[#list+1]={t="head",text=b.name}
        list[#list+1]={t="text",text=L("playRole_"..b.role).."  ·  "..L("use_"..b.use).."  ·  "..L("basis_"..b.source),role="muted"}
        list[#list+1]={t="text",text=L("basis_"..b.source.."_note"),role="muted",font="small"}
        if own then for _,v in ipairs(X.why(b)) do list[#list+1]={t="text",text="–  "..v[1],role=v[2],font="small"} end end
        local using=own and X.get(N.char.build)
        local buttons={}
        if own then
            local active=using and using.token==b.token
            buttons[1]={label=L(active and "buildActive" or "buildUse"),active=active or false,tip=L("buildUseTip"),run=function() X.choose(not active and b.token or nil) A.reset() P.draw(true) end}
        end
        buttons[#buttons+1]={label=L(b.own and "editPlan" or "copyPlan"),run=function() edit(b,not b.own) end}
        if b.id then buttons[#buttons+1]={label=L("details"),run=function() U.show("classes",true) U.open("b",b.id) end} end
        if b.own then
            buttons[#buttons+1]={label=L(P.sure==b.token and "deleteSure" or "deletePlan"),run=function()
                if P.sure~=b.token then P.sure=b.token P.right:refresh() return end
                P.sure=nil X.delete(b.own) P.token=nil P.notice=L("planDeleted") P.draw()
            end}
        end
        list[#list+1]={t="buttons",list=buttons,refresh=false}
        if own and P.extra and #P.extra>0 then
            local names={}
            for i,v in ipairs(P.extra) do names[i]=N.name("t",v.id).." ("..v.n..")" end
            list[#list+1]={t="text",text=string.format(L("extraPoints"),table.concat(names,", ")),role="muted",font="small"}
        end
        local rows=U.stepRows(P.steps or {})
        if #rows>0 then
            list[#list+1]={t="head",text=L("levelPlan")}
            append(list,rows)
        end
        list[#list+1]={t="input",label=L("exportText"),copy=true,value=X.export(b)}
    end
    if own then
        -- The next best builds, so the automatic choice can be judged
        local others={}
        for _,v in ipairs(X.ranked()) do
            if b and v.token~=b.token and #others<3 then
                others[#others+1]={t="link",icon="star",text=v.name,right=L("use_"..v.use),note=v.fit.same and string.format(L("sharesPoints"),v.fit.same*100+.5) or nil,
                    go=function() P.token,P.notice=v.token,nil P.draw() end}
            end
        end
        if #others>0 then list[#list+1]={t="head",text=L("otherBuilds")} append(list,others) end
        list[#list+1]={t="head",text=L("directionTitle")}
        append(list,U.settings.direction())
    end
    list[#list+1]={t="head",text=L("importTitle")}
    list[#list+1]={t="input",label=L("importNote"),value=P.pasted,set=function(v) P.pasted=v end}
    list[#list+1]={t="buttons",refresh=false,list={{label=L("importRun"),run=function()
        local got,err=X.import(P.pasted)
        if got then
            P.class,P.pasted,P.notice=got.class,nil,nil
            P.edit={class=got.class,points=got.points,name=got.name}
        else P.notice=L(err) end
        P.draw()
    end}}}
    list[#list+1]={t="text",text=L("noAutoTalent"),role="muted",font="small"}
    return list
end

function P.draw(keep)
    local class=shownClass()
    local list=class and X.trees(class)
    P.board:SetShown(list~=nil)
    P.none:SetShown(list==nil)
    if not list then
        P.none:SetText(L(N.combat() and "combat" or "missing"))
        P.right:show(function() return {} end)
        return
    end
    local b=build()
    local target=P.edit and P.edit.points or b and X.points(b) or {}
    P.state=mine(class)
    P.steps,P.extra=nil,nil
    if b and not P.edit then P.steps,P.extra=X.path(b,P.state) end
    trees(class,target,P.state)
    P.classButton.label:SetText(N.label("class",class))
    P.buildButton.label:SetText(P.edit and L("planTitle") or b and b.name or "–")
    P.newButton.label:SetText(L("newPlan"))
    P.legend:SetText(L(P.edit and "legendEdit" or P.state and "legendBoth" or "legendGoal"))
    P.right:show(side,keep)
end
function P.create(root)
    local f=U.box("Frame",root,193,78,910,605)
    P.frame=f
    U.rect(f,6,6,616,594,"panel","BACKGROUND",{fade=true})
    U.rect(f,632,6,272,594,"panel","BACKGROUND",{fade=true})
    P.classButton=U.button(f,14,14,150,28,function(b)
        U.menu(b,N.choices("gclass"),function(v) return N.label("class",v) end,function(v)
            P.class,P.token,P.edit,P.notice=v,nil,nil,nil
            P.draw()
        end,shownClass())
    end)
    P.buildButton=U.button(f,170,14,290,28,function(b)
        local list=X.list(shownClass())
        local tokens={}
        for i,v in ipairs(list) do tokens[i]=v.token end
        local current=build()
        U.menu(b,tokens,function(token) return X.get(token).name..(token==N.char.build and "  *" or "") end,function(token)
            P.token,P.edit,P.notice=token,nil,nil
            P.draw()
        end,current and current.token)
    end)
    P.newButton=U.button(f,466,14,148,28,function()
        P.edit,P.notice={class=shownClass(),points={},name=L("planTitle")},nil
        P.draw()
    end)
    P.board=U.box("Frame",f,14,50,602,526)
    P.heads={}
    for i=1,3 do P.heads[i]=U.text(P.board,(i-1)*WIDE+4,0,WIDE-10,22,"strong","title","panel") end
    P.none=U.text(f,30,200,560,60,"body","muted","panel","CENTER")
    P.none:SetWordWrap(true)
    P.legend=U.text(f,18,577,596,20,"small","muted","panel")
    P.right=U.flow(f,644,18,250,570,"panel")
end
function P.show(keep) P.draw(keep) end
function P.refresh() P.draw(true) end
function P.theme() P.draw(true) end
