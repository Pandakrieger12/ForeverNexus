local _, N = ...
N.area = "map"
local L, call = N.L, N.call
local M = {}
N.map = M

-- Waypoints --------------------------------------------------------------
local providers = {
    polestar=function(ui,x,y,title) return Polestar.Nav.API.Navigate("ForeverNexus",ui,x,y,title) end,
    tomtom=function(ui,x,y,title) return TomTom:AddWaypoint(ui,x,y,{title=title,from="Forever Nexus"})~=nil end,
    native=function(ui,x,y)
        if not (C_Map and C_Map.SetUserWaypoint and call(C_Map.CanSetUserWaypointOnMap,ui)) then return false end
        local point = UiMapPoint and UiMapPoint.CreateFromCoordinates(ui,x,y) or {uiMapID=ui,position=CreateVector2D(x,y)}
        C_Map.SetUserWaypoint(point)
        if C_SuperTrack then call(C_SuperTrack.SetSuperTrackedUserWaypoint,true) end
        return true
    end,
}
function M.provider()
    local want=N.cfg.waypoint
    if want~="auto" and want~="native" and N.integration(want) then return want end
    if want=="auto" then
        for _,key in ipairs({"polestar","tomtom"}) do if N.integration(key) then return key end end
    end
    return "native"
end
function M.waypoint(ui,x,y,title)
    local where=N.name("z",ui).."  "..string.format("%.1f, %.1f",x*100,y*100)
    for _,key in ipairs({M.provider(),"native"}) do
        local ok,done=pcall(providers[key],ui,x,y,title or "Forever Nexus")
        if ok and done then
            if N.enabled("notify") then print("Forever Nexus · "..L("waypointSet").." · "..(title or "").." · "..where) end
            return key
        end
    end
    -- The position stays useful as text on maps that take no waypoint.
    print("Forever Nexus · "..L("waypointNone").." · "..(title or "").." · "..where)
end
function M.go(kind,id)
    local s=N.place(kind,id)
    if not s then return end
    return M.waypoint(s[1],s[2],s[3],N.name(kind,id))
end

-- World map --------------------------------------------------------------
-- Layer -> which records of the zone list it draws
M.layers = {
    {key="dungeon",kind="d",icon="dungeon",color={.72,.55,1}},
    {key="vendor",kind="n",icon="vendor",color={1,.82,.3},test=function(_,rel,row) return rel.sells or row[10] and row[10]:find("v") end},
    {key="trainer",kind="n",icon="recipe",color={.4,.8,1},test=function(_,rel,row) return rel.teaches or row[10] and row[10]:find("t") end},
    {key="flight",kind="n",icon="right",color={.55,1,.55},test=function(_,_,row) return row[10] and row[10]:find("f") end},
    {key="quest",kind="n",icon="quest",color={1,.9,.1},live="starts",test=function(_,rel)
        for _,_,q in N.links(rel.starts) do
            if N.questState(q)=="open" and N.questBlock(q)==true then return true end
        end
    end},
    {key="boss",kind="n",icon="boss",color={1,.4,.35},test=function(_,_,row) local r=row[7] return r==2 or r==3 or r==4 end},
    {key="herb",kind="o",icon="node",color={.45,.95,.4},test=function(_,_,row) return row[3]=="herb" end},
    {key="ore",kind="o",icon="node",color={.95,.65,.35},test=function(_,_,row) return row[3]=="ore" end},
}
local kindIcon={i="item",n="npc",o="node",q="quest",d="dungeon",r="recipe",z="map",t="star",a="star",b="star",g="quest"}
N.kindIcon=kindIcon
local MAX=350

local function usable(layer)
    local module=layer.key=="quest" and "quests" or layer.kind=="d" and "dungeons" or "npcs"
    return N.cfg.layers[layer.key] and N.enabled(module)
end
-- Pins of a layer on one map. The records never change in a session, so the last maps stay ready. Layers with
-- live set (quests) keep every candidate and are tested again each time.
local ready,order={},{}
local function pins(layer,ui)
    local page=ready[ui]
    if not page then
        page={}
        ready[ui]=page
        order[#order+1]=ui
        if #order>6 then ready[table.remove(order,1)]=nil end
    end
    if page[layer.key] then return page[layer.key] end
    local list,limit={},layer.kind=="o" and 40 or 2
    for _,kind,id in N.links(N.rel("z",ui)[layer.kind]) do
        local row,rel=N.row(kind,id),N.rel(kind,id)
        if row and (layer.live and rel[layer.live] or not layer.live and (not layer.test or layer.test(id,rel,row))) then
            local n=0
            for _,s in ipairs(N.spots(rel.pos)) do
                if s[1]==ui then
                    list[#list+1]={x=s[2],y=s[3],kind=kind,id=id,icon=layer.icon,color=layer.color,seen=s[4]}
                    n=n+1
                    if n>=limit then break end
                end
            end
        end
    end
    -- A package that could not be loaded in combat must not leave an empty layer behind.
    if N.loaded("z") and N.loaded(layer.kind) then page[layer.key]=list end
    return list
end
-- Plain list of {x, y, kind, id, icon, color, seen}. Kept apart from the frames so tests can check it.
function M.collect(ui)
    local out={}
    if not ui or not N.enabled("map") then return out end
    local function add(kind,id,icon,color,limit)
        local n=0
        for _,s in ipairs(N.spots(N.rel(kind,id).pos)) do
            if s[1]==ui and #out<MAX then
                out[#out+1]={x=s[2],y=s[3],kind=kind,id=id,icon=icon,color=color,seen=s[4]}
                n=n+1
                if limit and n>=limit then break end
            end
        end
    end
    local focus=M.focus
    if focus and N.cfg.layers.focus then
        if focus.kind=="q" then
            local rel=N.rel("q",focus.id)
            for role,color in pairs({start={1,.9,.1},["end"]={.35,.9,1}}) do
                for _,k,i in N.links(rel[role]) do if k~="i" then add(k,i,"quest",color,3) end end
            end
            for _,name in ipairs({"kill","use"}) do
                for _,k,i in N.links(rel[name]) do add(k,i,kindIcon[k],{1,.45,.35},12) end
            end
            for _,s in ipairs(N.spots(rel.pos)) do
                if s[1]==ui then out[#out+1]={x=s[2],y=s[3],kind="q",id=focus.id,icon="pin",color={1,.45,.35},seen=s[4]} end
            end
        elseif focus.list then
            for _,e in ipairs(focus.list) do add(e.kind,e.id,"pin",{.2,1,.85}) end
        else add(focus.kind,focus.id,"pin",{.2,1,.85}) end
    end
    for _,layer in ipairs(M.layers) do
        if usable(layer) then
            local last,fits
            for _,p in ipairs(pins(layer,ui)) do
                if #out>=MAX then break end
                if layer.live and p.id~=last then last,fits=p.id,layer.test(p.id,N.rel(p.kind,p.id)) end
                if not layer.live or fits then out[#out+1]=p end
            end
        end
    end
    return out
end
local function anyLayer()
    if M.focus and N.cfg.layers.focus then return true end
    for _,layer in ipairs(M.layers) do if usable(layer) then return true end end
end

-- The pin template in UI.xml refers to this name, so the table exists before the map does.
ForeverNexusPinMixin = {}
local provider
function M.refresh()
    if provider and WorldMapFrame and WorldMapFrame:IsShown() then N.safe(provider.RefreshAllData,provider) end
end
-- Blizzard's map canvas accepts data providers from add-ons. Everything is created on first use.
function M.attach()
    if provider or not (WorldMapFrame and WorldMapFrame.AddDataProvider and MapCanvasDataProviderMixin and MapCanvasPinMixin) then return end
    local pin = ForeverNexusPinMixin
    for k,v in pairs(MapCanvasPinMixin) do pin[k]=v end
    function pin:OnLoad()
        if self.UseFrameLevelType then self:UseFrameLevelType("PIN_FRAME_LEVEL_AREA_POI") end
        if self.SetScalingLimits then self:SetScalingLimits(1,1,1.25) end
    end
    -- The inherited version calls a protected function, which is blocked in combat.
    function pin:CheckMouseButtonPassthrough() end
    function pin:OnAcquired(data)
        self.data=data
        self.Texture:SetTexture(N.media..data.icon)
        self.Texture:SetVertexColor(unpack(data.color))
        self.Shadow:SetTexture(N.media..data.icon)
        self.Shadow:SetVertexColor(0,0,0,.85)
        self:SetPosition(data.x,data.y)
    end
    function pin:OnMouseEnter()
        local d=self.data
        local row=N.row(d.kind,d.id)
        if not row then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(N.title(row),1,.85,.58)
        local sub=N.summary(d.kind,d.id)
        if sub then GameTooltip:AddLine(sub,.85,.88,.86,true) end
        GameTooltip:AddLine(string.format("%.1f, %.1f",d.x*100,d.y*100).."  ·  "..L(d.seen and "posSeen" or "posListed"),.6,.68,.7)
        GameTooltip:AddLine(L("pinHelp"),.34,.86,.78)
        GameTooltip:Show()
    end
    function pin:OnMouseLeave() GameTooltip:Hide() end
    function pin:OnMouseClickAction(button)
        local d=self.data
        if button~="LeftButton" then return end
        if IsShiftKeyDown and IsShiftKeyDown() then N.safe(M.waypoint,WorldMapFrame:GetMapID(),d.x,d.y,N.name(d.kind,d.id))
        else N.safe(N.ui.open,d.kind,d.id) end
    end
    provider = CreateFromMixins(MapCanvasDataProviderMixin)
    function provider:RemoveAllData()
        local map=self:GetMap()
        if map then map:RemoveAllPinsByTemplate("ForeverNexusPinTemplate") end
    end
    function provider:RefreshAllData()
        self:RemoveAllData()
        local map=self:GetMap()
        if not map or not N.enabled("map") or not anyLayer() then return end
        local ok,list=pcall(M.collect,map:GetMapID())
        if not ok then N.debug(list,true) return end
        for _,d in ipairs(list) do map:AcquirePin("ForeverNexusPinTemplate",d) end
    end
    WorldMapFrame:AddDataProvider(provider)
    M.attached=true
end
function M.show(kind,id,list)
    if not N.enabled("map") then return end
    if N.combat() then print("Forever Nexus · "..L("combat")) return end
    N.safe(M.attach)
    M.focus = {kind=kind,id=id,list=list}
    local s
    if list then s=N.place(list[1].kind,list[1].id) else s=N.place(kind,id) end
    if kind=="z" then s={id} if not list then M.focus=nil end end
    if not s then return end
    if C_Map and C_Map.OpenWorldMap then call(C_Map.OpenWorldMap,s[1])
    elseif OpenWorldMap then call(OpenWorldMap,s[1]) end
    M.refresh()
    return s[1]
end
function M.start()
    if WorldMapFrame then
        if not M.hooked and WorldMapFrame.HookScript then
            M.hooked=true
            WorldMapFrame:HookScript("OnShow",function() if N.enabled("map") and not N.combat() then N.safe(M.attach) end end)
        end
    end
end
