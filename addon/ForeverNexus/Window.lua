local _, N = ...
local U, T, L = N.ui, N.theme, N.L
local B, S = U.browser, U.settings
local w, h = 1120, 700
local nav, planned, step = {}, {}, 33

function U.place()
    if not U.root then return end
    local c=N.cfg
    local W,H=UIParent:GetWidth(),UIParent:GetHeight()
    local scale=math.max(.1,math.min(c.scale,(W-24)/w,(H-24)/h))
    U.root:SetScale(scale)
    U.root:ClearAllPoints()
    U.root:SetPoint("CENTER",UIParent,"CENTER",c.x*W/scale,c.y*H/scale)
end
local function remember()
    U.root:StopMovingOrSizing()
    local x,y=U.root:GetCenter()
    local scale=U.root:GetScale()
    N.cfg.x=x*scale/UIParent:GetWidth()-.5
    N.cfg.y=y*scale/UIParent:GetHeight()-.5
    U.place()
end

function U.placeMini()
    if not U.mini then return end
    U.mini:SetShown(N.cfg.minimap)
    local angle=math.rad(N.cfg.angle)
    U.mini:ClearAllPoints()
    U.mini:SetPoint("CENTER",Minimap,"CENTER",math.cos(angle)*Minimap:GetWidth()/2,math.sin(angle)*Minimap:GetHeight()/2)
end
function U.minimap()
    if not Minimap or U.mini then return end
    local b=CreateFrame("Button",nil,Minimap)
    U.mini=b
    b:SetSize(34,34)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(Minimap:GetFrameLevel()+8)
    U.image(b,1,1,32,N.icon)
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnClick",function() N.safe(U.toggle) end)
    b:SetScript("OnDragStart",function(self)
        self:SetScript("OnUpdate",function()
            local x,y=GetCursorPosition()
            local cx,cy=Minimap:GetCenter()
            local scale=Minimap:GetEffectiveScale()
            N.cfg.angle=math.deg(math.atan2(y/scale-cy,x/scale-cx))
            U.placeMini()
        end)
    end)
    b:SetScript("OnDragStop",function(self) self:SetScript("OnUpdate",nil) end)
    U.hint(b,function() return "Forever Nexus","/fn  ·  "..L("drag") end)
    U.placeMini()
end

-- History ----------------------------------------------------------------
local trail, at = {}, 0
U.trail = trail
local function arrows()
    U.state(U.backButton,false,at>1)
    U.state(U.nextButton,false,at<#trail)
end
function U.track()
    local last=trail[at]
    if last and last.page==U.page and last.kind==B.kind and last.id==B.id then return end
    -- A page without a chosen record is replaced instead of stacked.
    if not (last and not last.id and last.page==U.page) then at=at+1 end
    trail[at]={page=U.page,kind=B.kind,id=B.id}
    for i=#trail,at+1,-1 do trail[i]=nil end
    while #trail>50 do table.remove(trail,1) at=at-1 end
    arrows()
end
function U.go(delta)
    local e=trail[at+delta]
    if not e then return end
    at=at+delta
    if e.page~=U.page then
        B.kind,B.id=e.kind,e.id
        U.show(e.page,true)
    end
    if U.pages[e.page] and e.id then B.select(e.kind,e.id,true) end
    arrows()
end
function U.recent()
    local out,seen={},{}
    for i=#trail,1,-1 do
        local e=trail[i]
        if e.id then
            local code=N.code(e.kind,e.id)
            if not seen[code] then seen[code]=true out[#out+1]=code end
        end
    end
    return out
end

-- Pages ------------------------------------------------------------------
local function labels()
    for i,b in ipairs(nav) do
        U.fit(b,L(b.page),36)
        U.state(b,U.page==b.page)
    end
    local y=84
    for _,b in ipairs(nav) do
        if b.page~="settings" then
            local on=U.available(b.page)
            b:SetShown(on)
            if on then
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT",U.root,"TOPLEFT",15,-y)
                y=y+step
            end
        end
    end
    y=y+6
    U.planned:SetShown(#planned>0)
    U.planned:ClearAllPoints()
    U.planned:SetPoint("TOPLEFT",U.root,"TOPLEFT",20,-y)
    U.planned:SetText(L("planned"))
    for i,t in ipairs(planned) do
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT",U.root,"TOPLEFT",20,-(y+2+i*19))
        t:SetText(L("mod_"..t.key))
    end
    local p=N.player
    U.profile:SetText((p.name or "?").."   ·   "..(p.class or "?").."   "..(p.level or "?"))
    if not U.pages[U.page] then B.placeholder:SetText(L("searchAll")) B.placeholder:SetShown(B.text=="") end
end
-- keep: the open record stays as it is (history)
function U.show(page,keep)
    if U.popup then U.popup:Hide() end
    if not U.available(page) then page="search" end
    U.page=page
    local browsing=U.pages[page]~=nil
    for key,v in pairs(U.views) do
        if key==page and not v.frame then v.create(U.root) end
        if v.frame then v.frame:SetShown(key==page) end
    end
    B.frame:SetShown(browsing)
    B.cancel()
    labels()
    if browsing then
        if not keep then B.kind,B.id=nil,nil end
        B.layout()
        B.labels()
        if not keep then U.track() end
        B.search(nil,keep)
    else
        if not keep then B.kind,B.id=nil,nil U.track() end
        U.views[page].show(keep)
    end
end
function U.browse(page,filters)
    N.filters[page]=filters or {}
    B.type("")
    U.show(page)
end

local function create()
    local f=CreateFrame("Frame","ForeverNexusWindow",UIParent)
    U.root=f
    f:Hide()
    f:SetSize(w,h)
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",remember)
    f:SetScript("OnHide",function()
        B.cancel()
        B.entry:ClearFocus()
        if U.popup then U.popup:Hide() end
        GameTooltip:Hide()
    end)
    if UISpecialFrames then table.insert(UISpecialFrames,"ForeverNexusWindow") end
    U.rect(f,0,0,w,h,"bg","BACKGROUND",{fade=true})
    U.rect(f,1,71,186,h-72,"side","BORDER",{fade=true})
    U.rect(f,1,70,w-2,1,"line","ARTWORK")
    T.border(f)
    U.image(f,14,12,48,N.icon)
    U.text(f,72,13,112,24,"strong","title","bg"):SetText("FOREVER")
    U.text(f,72,35,112,22,"body","accent","bg"):SetText("N E X U S")
    U.backButton=U.button(f,199,21,37,37,function() U.go(-1) end,nil,"left")
    U.nextButton=U.button(f,240,21,37,37,function() U.go(1) end,nil,"right")
    U.hint(U.backButton,function() return L("back") end)
    U.hint(U.nextButton,function() return L("forward") end)
    U.profile=U.text(f,782,20,274,38,"body","accent","bg","RIGHT")
    local x=U.button(f,1066,21,37,37,function() f:Hide() end,nil,"close")
    U.hint(x,function() return L("close") end)
    local function add(page,y,icon)
        local b=U.button(f,15,y,158,step-3,function() U.show(page) end,"LEFT")
        b.page=page
        b.label:SetPoint("TOPLEFT",b,"TOPLEFT",36,0)
        U.glyph(b,10,(step-21)/2,18,icon,"accent","soft")
        nav[#nav+1]=b
    end
    for _,page in ipairs(U.pageOrder) do add(page,84,(U.pages[page] or U.views[page]).icon) end
    add("settings",655,"gear")
    U.planned=U.text(f,20,0,155,22,"small","title","side")
    for _,m in ipairs(N.moduleOrder) do
        if m.planned then
            local t=U.text(f,20,0,160,22,"small","muted","side")
            t.key=m.key
            planned[#planned+1]=t
        end
    end
    B.create(f)
    arrows()
end

function U.toggle(page)
    if not U.root then create() end
    if not page and U.root:IsShown() then U.root:Hide() return end
    N.retry()
    U.place()
    U.root:Show()
    U.root:Raise()
    U.show(page or U.page or N.cfg.start,not page and B.id~=nil)
    if not page and B.id then B.show(true) end
end
-- Opens one record from anywhere: links, map markers, slash command.
function U.open(kind,id)
    if not N.row(kind,id) then print("Forever Nexus · "..L(N.combat() and "combat" or "missing")) return end
    if not U.root then create() end
    if not U.root:IsShown() or not U.pages[U.page] then
        B.kind,B.id=kind,id
        B.context=nil
        U.place()
        U.root:Show()
        U.show(U.pages[U.page] and U.page or "search",true)
    end
    U.root:Raise()
    B.select(kind,id)
end
-- Character, quest or item data changed.
function U.refresh()
    if not U.root or not U.root:IsShown() then return end
    labels()
    local view=U.views[U.page]
    if view and view.refresh then view.refresh() end
    if B.frame:IsVisible() then
        local f=N.filters[U.page] or {}
        if B.blocked and not N.combat() then N.retry() B.search()
        elseif f.wearable or f.status or f.known or f.learn then B.search(nil,true) elseif B.size then B.render() end
        if B.kind then B.show(true) end
    end
end
-- Language, functions or profile changed.
function U.relabel()
    if U.root and U.root:IsShown() then
        labels()
        U.show(U.page,true)
    end
    if U.setup and U.setup.relabel then U.setup.relabel() end
end
T.listeners[#T.listeners+1]=function()
    if U.root and U.root:IsShown() and U.page then
        labels()
        if B.frame:IsVisible() then B.layout() B.labels() B.render() B.show(true) end
        local view=U.views[U.page]
        if view and view.theme then view.theme() end
    end
end
for _,event in ipairs({"UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED"}) do
    N.on(event,function() U.place() if U.setup then U.setup.place() end end)
end
