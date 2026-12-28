local _, N = ...
local U,L=N.ui,N.L
local B=U.browser
local w,h=1120,700
local nav, settings, future={},{},{}
local function position()
    local c=N.cfg
    local W,H=UIParent:GetWidth(),UIParent:GetHeight()
    local scale=math.min(c.scale,(W-16)/w,(H-16)/h)
    local f=U.root
    f:SetScale(math.max(.1,scale))
    f:ClearAllPoints()
    f:SetPoint("CENTER",UIParent,"CENTER",c.x*W/scale,c.y*H/scale)
end
local function remember()
    U.root:StopMovingOrSizing()
    local x,y=U.root:GetCenter()
    local scale=U.root:GetScale()
    N.cfg.x=x*scale/UIParent:GetWidth()-.5
    N.cfg.y=y*scale/UIParent:GetHeight()-.5
    position()
end

local function miniPosition()
    if not U.mini then return end
    U.mini:SetShown(N.cfg.minimap)
    local angle=math.rad(N.cfg.angle)
    U.mini:ClearAllPoints()
    U.mini:SetPoint("CENTER",Minimap,"CENTER",math.cos(angle)*Minimap:GetWidth()/2,math.sin(angle)*Minimap:GetHeight()/2)
end
function U.minimap()
    if not Minimap then return end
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
            miniPosition()
        end)
    end)
    b:SetScript("OnDragStop",function(self) self:SetScript("OnUpdate",nil) end)
    U.hint(b,function() return "Forever Nexus\n/fn · "..L("drag") end)
    miniPosition()
end

local function config(parent)
    local f=U.box("Frame",parent,193,78,910,605,U.panel)
    U.settings=f
    U.caption=U.text(f,28,21,840,35,"GameFontNormalLarge",U.gold)
    local function action(k)
        local c=N.cfg
        if k=="language" then
            c.language=({auto="deDE",deDE="enUS",enUS="auto"})[c.language] or "auto"
        elseif k=="center" then c.x,c.y=0,0
        elseif k=="save" then
            c.filters=N.copy(N.filters)
            print("Forever Nexus · "..L("saved"))
        elseif k=="reset" then
            for key,v in pairs(N.defaults()) do c[key]=v end
            N.filters={}
        elseif k=="minus" or k=="plus" then
            c.scale=math.min(1.5,math.max(.65,c.scale+(k=="plus" and .05 or -.05)))
        else c[k]=not c[k] end
        N.enable("items",c.items)
        miniPosition()
        position()
        U.show("settings")
    end
    for i,k in ipairs({"language","minimap","extended","debug","items","center","save","reset"}) do
        settings[k]=U.button(f,28,67+(i-1)*49,407,39,function() action(k) end,"LEFT")
    end
    U.scale=U.text(f,28,465,270,33,"GameFontNormal",U.gold)
    for i,k in ipairs({"minus","plus"}) do
        local b=U.button(f,305+(i-1)*67,465,60,33,function() action(k) end)
        b.label:SetText(i==1 and "–" or "+")
    end
    U.rect(f,460,60,1,462,U.line)
    U.info=U.text(f,490,70,394,425,"GameFontHighlight",U.white)
    U.info:SetJustifyV("TOP")
    U.info:SetWordWrap(true)
    U.info:SetSpacing(7)
    U.credit=U.text(f,28,532,840,60,"GameFontHighlightSmall",U.muted)
    U.credit:SetWordWrap(true)
    U.credit:SetText("Forever Nexus  v"..N.version.."    ·    GPLv3\nForeverDB by Fatedfr    ·    WowAddons & community    ·    CC BY 4.0    ·    wowaddons.gg/data")
end
local function labels()
    local p,c=N.player,N.cfg
    for k,b in pairs(nav) do
        b.label:SetText(L(k))
        b.fill:SetColorTexture(unpack(U.page==k and U.active or U.panel))
        b:SetEnabled(k=="settings" or c.items)
    end
    U.planned:SetText(L("later"))
    for i,b in ipairs(future) do b:SetText("–  "..N.future[i][N.german() and 2 or 1]) end
    U.profile:SetText((p.name or "?").."   ·   "..(p.class or "?").."   "..(p.level or "?"))
    B.labels()
    U.caption:SetText(L("settings"))
    U.scale:SetText(L("scale").."   "..math.floor(c.scale*100+.5).."%")
    for k,b in pairs(settings) do
        local suffix=""
        if k=="language" then suffix=" · "..(c.language=="auto" and L("auto") or c.language)
        elseif type(c[k])=="boolean" then suffix=" · "..L(c[k] and "on" or "off") end
        b.label:SetText("  "..L(k=="items" and "active" or k)..suffix)
    end
    local stats={}
    if p.armor then stats[1]=L("armor").." "..p.armor end
    for i=1,5 do
        if p.stats[i] then stats[#stats+1]=(_G["SPELL_STAT"..i.."_NAME"] or "#"..i).." "..p.stats[i] end
    end
    local version,build,_,interface=N.call(GetBuildInfo)
    U.info:SetText(table.concat({
        L("profile"),(p.name or "?").." · "..(p.realm or "?"),
        (p.faction or "?").." · "..(p.race or "?").." · "..(p.class or "?").." "..(p.level or "?"),
        "\n"..L("attr"),#stats>0 and table.concat(stats," · ") or L("unknown"),
        "\n"..L("professions"),#p.professions>0 and table.concat(p.professions," · ") or L("unknown"),
        "\nClient  "..(version or "?").."  ·  "..(build or "?").."  ·  "..(interface or "?"),
        N.db and L("data").." · "..N.db.date.." · "..#N.db.order.id or "",
        N.readOnly and "Read only / Schreibschutz" or ""
    },"\n"))
end

function U.show(page)
    if U.popup then U.popup:Hide() end
    U.page=N.cfg.items and page or "settings"
    if not nav[U.page] then U.page="items" end
    local browsing=U.page~="settings"
    U.settings:SetShown(not browsing)
    B.entry:SetShown(N.cfg.items)
    B.clear:SetShown(N.cfg.items)
    local ready=browsing and N.database()
    B.frame:SetShown(ready==true)
    U.error:SetShown(browsing and not ready)
    U.error:SetText(L("missing"))
    labels()
    B.cancel()
    if ready then B.search() end
end

local function create()
    local f=CreateFrame("Frame","ForeverNexusWindow",UIParent)
    U.root=f
    f:Hide()
    f:SetSize(w,h)
    f:SetFrameStrata("DIALOG")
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
    U.rect(f,0,0,w,h,U.line)
    U.rect(f,2,2,w-4,h-4,U.ink,"BORDER")
    U.rect(f,13,70,w-26,1,U.line,"ARTWORK")
    U.image(f,14,12,52,N.icon)
    U.text(f,75,14,125,24,"GameFontNormalLarge",U.gold):SetText("FOREVER")
    U.text(f,75,36,125,22,"GameFontNormal",U.mint):SetText("N E X U S")
    U.profile=U.text(f,773,20,278,37,"GameFontHighlight",U.mint,"RIGHT")
    U.button(f,1066,20,36,36,function() f:Hide() end).label:SetText("X")
    for i,k in ipairs({"items","favorites","settings"}) do
        local y=i==3 and 641 or 84+(i-1)*44
        nav[k]=U.button(f,15,y,166,38,function() U.show(k) end,"LEFT")
    end
    U.planned=U.text(f,20,192,160,29,"GameFontNormal",U.gold)
    for i=1,#N.future do future[i]=U.text(f,20,224+(i-1)*32,165,27,"GameFontHighlight",U.muted) end
    U.error=U.text(f,235,140,800,80,"GameFontNormal",U.gold)
    B.create(f)
    config(f)
end

function U.toggle(page)
    if not U.root then create() end
    if not page and U.root:IsShown() then U.root:Hide() return end
    position()
    U.root:Show()
    U.show(page or U.page or "items")
end
function U.refresh()
    if not U.root or not U.root:IsShown() then return end
    labels()
    if B.frame:IsVisible() then
        if N.filters.wearable then B.search()
        elseif B.selected then B.select(B.selected,true) end
    end
end
N.on("UI_SCALE_CHANGED",function() if U.root then position() end end)
N.on("DISPLAY_SIZE_CHANGED",function() if U.root then position() end end)
