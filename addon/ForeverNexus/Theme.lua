local _, N = ...
local T = {}
N.theme = T
-- A theme only holds colours, textures and font roles. Widgets ask for roles, never for a theme by name.
-- Colour roles: bg window, side navigation, panel content, soft buttons, active selection, line borders,
-- ink on side/bg/soft, paperInk on panel, title, accent, muted.
T.order = {"classic","forever","modern","minimal","contrast"}
T.list = {
    classic={bg={.09,.07,.05},side={.13,.10,.065},panel={.80,.70,.52},soft={.27,.19,.115},active={.46,.12,.07},line={.52,.40,.22},
        ink={.96,.90,.76},paperInk={.17,.10,.05},title={1,.82,0},paperTitle={.33,.11,.03},accent={.95,.62,.18},muted={.72,.63,.48},paperMuted={.35,.26,.16},
        paper=true,frame="classic",head="title",parchment=true},
    forever={bg={.055,.05,.065},side={.085,.075,.095},panel={.115,.10,.12},soft={.18,.155,.17},active={.40,.24,.09},line={.48,.38,.24},
        ink={.94,.91,.85},title={1,.84,.42},accent={.96,.68,.27},muted={.66,.61,.58},frame="forever",head="title"},
    modern={bg={.026,.061,.077},side={.036,.079,.096},panel={.046,.097,.116},soft={.078,.155,.172},active={.055,.29,.285},line={.16,.27,.29},
        ink={.90,.93,.91},title={.95,.78,.47},accent={.34,.88,.80},muted={.59,.67,.69},frame="flat"},
    minimal={bg={.045,.045,.05},side={.045,.045,.05},panel={.07,.07,.078},soft={.11,.11,.12},active={.20,.21,.24},line={.15,.15,.165},
        ink={.86,.86,.88},title={.96,.96,.98},accent={.55,.70,1},muted={.54,.54,.58},frame="flat"},
    contrast={bg={0,0,0},side={0,0,0},panel={0,0,0},soft={.11,.11,.11},active={0,.24,.55},line={1,1,1},
        ink={1,1,1},title={1,1,0},accent={0,1,1},muted={.86,.86,.86},frame="flat",bold=true},
}
T.accents = {theme=false,teal={.34,.88,.80},gold={1,.78,.30},blue={.42,.68,1},green={.48,.90,.45},red={1,.45,.40},violet={.76,.58,1}}
T.accentOrder = {"theme","teal","gold","blue","green","red","violet"}
for key in pairs(T.list) do N.valid.theme[key]=true end
for key in pairs(T.accents) do N.valid.accent[key]=true end

local paperRole={ink="paperInk",title="paperTitle",muted="paperMuted"}
-- role on a surface ("panel" may be light paper). preview: read another theme without switching.
function T.color(role,surface,preview)
    local t=T.list[preview or N.cfg.theme] or T.list.modern
    if role=="accent" then
        local c=T.accents[N.cfg.accent] or t.accent
        if surface=="panel" and t.paper then return {c[1]*.36,c[2]*.36,c[3]*.36} end
        return c
    end
    if surface=="panel" and t.paper and paperRole[role] then return t[paperRole[role]] end
    return t[role] or t.ink
end
function T.current() return T.list[N.cfg.theme] or T.list.modern end
function T.hex(role,surface)
    local c=T.color(role,surface)
    return string.format("|cff%02x%02x%02x",c[1]*255,c[2]*255,c[3]*255)
end
-- Quality colours are made for dark backgrounds. Paper needs darker versions.
function T.quality(quality,surface)
    local v=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if not v then return unpack(T.color("ink",surface)) end
    local r,g,b=v.r,v.g,v.b
    if surface=="panel" and T.current().paper then
        if quality<=1 then return unpack(T.color(quality==0 and "muted" or "ink",surface)) end
        return r*.5,g*.42,b*.55
    end
    return r,g,b
end

-- Font objects: changing them updates every text that uses them.
local fonts, sizes = {}, {small=-1.5,body=0,strong=1,title=5,huge=11}
function T.font(role)
    if not fonts[role] then
        fonts[role]=CreateFont("ForeverNexusFont"..role)
        T.applyFonts()
    end
    return fonts[role]
end
local function face(object,default)
    local file=object and N.call(object.GetFont,object)
    return type(file)=="string" and file or default
end
function T.applyFonts()
    if not N.cfg then return end
    local body=face(GameFontNormal,"Fonts\\FRIZQT__.TTF")
    local head=T.current().head=="title" and face(QuestTitleFont or QuestFont_Large,body) or body
    for role,object in pairs(fonts) do
        object:SetFont((role=="title" or role=="huge") and head or body,N.cfg.font+sizes[role],T.current().bold and "OUTLINE" or "")
    end
end

-- Registered regions are recoloured together. Widgets never keep their own colours.
local skins = {}
local function paint(region,s)
    local c=T.color(s.role,s.surface,s.preview)
    local a=s.alpha or 1
    if s.fade then a=a*N.cfg.alpha end
    if s.kind=="text" then region:SetTextColor(c[1],c[2],c[3],1)
    elseif s.kind=="icon" then region:SetVertexColor(c[1],c[2],c[3],a)
    else region:SetColorTexture(c[1],c[2],c[3],a) end
end
function T.skin(region,kind,role,surface,options)
    local s=skins[region]
    if not s then s={} skins[region]=s end
    s.kind,s.role,s.surface=kind,role,surface
    for k,v in pairs(options or {}) do s[k]=v end
    paint(region,s)
    return region
end
function T.role(region,role)
    local s=skins[region]
    if s then s.role=role paint(region,s) end
end
T.listeners={}
function T.apply()
    T.applyFonts()
    for region,s in pairs(skins) do paint(region,s) end
    for _,fn in ipairs(T.listeners) do N.safe(fn) end
end
function T.set(key,value)
    N.cfg[key]=value
    T.apply()
end

-- Window border. Uses the client's own dialog art where the theme asks for it and it exists.
local function atlas(name)
    return C_Texture and N.call(C_Texture.GetAtlasInfo,name)~=nil
end
function T.border(frame)
    if frame.nexusBorder then return end
    local flat={}
    for i=1,4 do flat[i]=T.skin(frame:CreateTexture(nil,"BORDER"),"fill","line") end
    flat[1]:SetPoint("TOPLEFT") flat[1]:SetPoint("TOPRIGHT") flat[1]:SetHeight(1)
    flat[2]:SetPoint("BOTTOMLEFT") flat[2]:SetPoint("BOTTOMRIGHT") flat[2]:SetHeight(1)
    flat[3]:SetPoint("TOPLEFT") flat[3]:SetPoint("BOTTOMLEFT") flat[3]:SetWidth(1)
    flat[4]:SetPoint("TOPRIGHT") flat[4]:SetPoint("BOTTOMRIGHT") flat[4]:SetWidth(1)
    frame.nexusBorder=flat
    local function apply()
        local style=T.current().frame
        local native=false
        if style=="classic" and BackdropTemplateMixin then
            if not frame.nexusClassic then
                local b=CreateFrame("Frame",nil,frame,"BackdropTemplate")
                b:SetPoint("TOPLEFT",-9,9)
                b:SetPoint("BOTTOMRIGHT",9,-9)
                b:SetFrameLevel(frame:GetFrameLevel())
                b:EnableMouse(false)
                b:SetBackdrop({edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",edgeSize=26,insets={left=9,right=9,top=9,bottom=9}})
                frame.nexusClassic=b
            end
            native=true
        elseif style=="forever" and NineSliceUtil and N.call(NineSliceUtil.GetLayout,"Dialog") and atlas("UI-Frame-DiamondMetal-CornerTopLeft") then
            if not frame.nexusForever then
                local b=CreateFrame("Frame",nil,frame)
                b:SetPoint("TOPLEFT",-6,6)
                b:SetPoint("BOTTOMRIGHT",6,-6)
                b:EnableMouse(false)
                if N.safe(NineSliceUtil.ApplyLayoutByName,b,"Dialog") then frame.nexusForever=b end
            end
            native=frame.nexusForever~=nil
        end
        if frame.nexusClassic then frame.nexusClassic:SetShown(style=="classic") end
        if frame.nexusForever then frame.nexusForever:SetShown(style=="forever" and native) end
        for _,t in ipairs(flat) do t:SetShown(not native) end
    end
    T.listeners[#T.listeners+1]=apply
    apply()
end
-- Parchment behind the detail pane. Falls back to a plain paper colour.
function T.paper(texture)
    local function apply()
        local on=T.current().parchment and atlas("QuestBG-Parchment")
        texture:SetShown(on and true or false)
        if on then
            texture:SetAtlas("QuestBG-Parchment")
            texture:SetAlpha(N.cfg.alpha)
        end
    end
    T.listeners[#T.listeners+1]=apply
    apply()
end
