-- Strict stand-in for the parts of the WoW client that the add-on touches.
-- Unknown widget methods fail. Anchors resolve to real rectangles, so layouts can be checked and drawn.
local W={frames={},events={},printed={},calls={},combat=false,locale="deDE",names={},time=0}
local none=function() end
local base={}
local function class(...) local c={} for _,p in ipairs({...}) do for k,v in pairs(p) do c[k]=v end end return c end
local region=class(base)
function region:SetPoint(point,a,b,c,d)
    local rel,rp,x,y
    if type(a)=="table" then
        if type(b)=="string" then rel,rp,x,y=a,b,c or 0,d or 0 else rel,rp,x,y=a,point,b or 0,c or 0 end
    elseif type(a)=="number" then rel,rp,x,y=self.parent,point,a,b or 0
    else rel,rp,x,y=self.parent,a or point,b or 0,c or 0 end
    assert(rel~=self,"anchored to itself")
    self.points[point]={rel,rp,x,y}
end
function region:SetAllPoints(rel) self.points={TOPLEFT={rel or self.parent,"TOPLEFT",0,0},BOTTOMRIGHT={rel or self.parent,"BOTTOMRIGHT",0,0}} end
function region:ClearAllPoints() self.points={} end
function region:SetSize(w,h) assert(type(w)=="number" and type(h)=="number") self.w,self.h=w,h end
function region:SetWidth(w) assert(type(w)=="number") self.w=w end
function region:SetHeight(h) assert(type(h)=="number") self.h=h end
function region:Show() local was=self.shown self.shown=true if not was then self:fire("OnShow") end end
function region:Hide() local was=self.shown self.shown=false if was then self:fire("OnHide") end end
function region:SetShown(v) assert(type(v)=="boolean","SetShown needs a boolean") if v then self:Show() else self:Hide() end end
function region:IsShown() return self.shown end
function region:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function region:SetAlpha(v) assert(type(v)=="number") self.alpha=v end
function region:IsMouseOver() return W.over==self end
function region:GetParent() return self.parent end
function region:fire(key,...) if self.scripts and self.scripts[key] then self.scripts[key](self,...) end end
local fx={LEFT=0,TOPLEFT=0,BOTTOMLEFT=0,CENTER=.5,TOP=.5,BOTTOM=.5,RIGHT=1,TOPRIGHT=1,BOTTOMRIGHT=1}
local fy={TOP=0,TOPLEFT=0,TOPRIGHT=0,CENTER=.5,LEFT=.5,RIGHT=.5,BOTTOM=1,BOTTOMLEFT=1,BOTTOMRIGHT=1}
-- left, top, width, height in the parent's scale
function region:rect(depth)
    depth=(depth or 0)+1
    assert(depth<60,"anchor loop")
    if self==UIParent then return 0,0,self.w,self.h end
    local xs,ys={},{}
    for point,p in pairs(self.points) do
        local l,t,w,h=p[1]:rect(depth)
        if p[1].kind=="ScrollFrame" and false then t=t end
        xs[fx[point]]=l+w*fx[p[2]]+p[3]
        ys[fy[point]]=t+h*fy[p[2]]-p[4]
    end
    local function solve(v,size)
        if v[0] and v[1] then return v[0],v[1]-v[0] end
        if v[0] then return v[0],size end
        if v[1] then return v[1]-size,size end
        if v[.5] then return v[.5]-size/2,size end
    end
    local w,h=self:size()
    local l,rw=solve(xs,w)
    local t,rh=solve(ys,h)
    if not l or not t then
        if self.scrollOwner then
            local a,b=self.scrollOwner:rect(depth)
            return a,b-(self.scrollOwner.scroll or 0),w,h
        end
        error("region without position: "..tostring(self.kind).." "..tostring(self.text))
    end
    return l,t,rw,rh
end
function region:size() return self.w or 0,self.h or 0 end
function region:GetWidth() if next(self.points) or self==UIParent then local _,_,w=self:rect() return w end return self.w or 0 end
function region:GetHeight() if next(self.points) or self==UIParent then local _,_,_,h=self:rect() return h end return self.h or 0 end
function region:GetCenter() local l,t,w,h=self:rect() return l+w/2,(UIParent.h or 0)-t-h/2 end
function region:GetTop() local _,t=self:rect() return UIParent.h-t end

local texture=class(region)
function texture:SetTexture(v) assert(v==nil or type(v)=="string" or type(v)=="number") self.texture,self.color,self.atlas=v,nil,nil end
function texture:SetAtlas(v) self.atlas=v end
function texture:SetColorTexture(r,g,b,a) assert(type(r)=="number" and type(b)=="number") self.color={r,g,b,a or 1} end
function texture:SetVertexColor(r,g,b,a) self.vertex={r,g,b,a or 1} end
function texture:SetDrawLayer(v) self.layer=v end
local font={}
function font:SetFont(file,size,flags) assert(type(file)=="string" and type(size)=="number") self.file,self.pt,self.flags=file,size,flags return true end
function font:GetFont() return self.file,self.pt,self.flags end
local text=class(region)
function text:SetFontObject(v) assert(type(v)=="table" and v.SetFont) self.font=v end
function text:SetText(v)
    assert(v==nil or type(v)=="string" or type(v)=="number","text expected, got "..type(v))
    assert(self.font,"text without font")
    self.text=v and tostring(v)
end
function text:GetText() return self.text end
function text:SetTextColor(r,g,b) assert(type(b)=="number") self.ink={r,g,b} end
function text:SetJustifyH(v) self.jh=v end
function text:SetJustifyV(v) self.jv=v end
function text:SetWordWrap(v) self.wrap=v end
function text:SetSpacing(v) self.spacing=v end
local function plain(s) return ((s or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("||","|")) end
W.plain=plain
local function glyphs(s) local _,n=s:gsub("[^\128-\191]","") return n end
local function measure(self,s) return glyphs(plain(s))*(self.font and self.font.pt or 12)*.52 end
function text:GetStringWidth() return measure(self,self.text) end
function text:GetUnboundedStringWidth() return measure(self,self.text) end
function text:lines()
    local width=self.w and self.w>0 and self.w or 1e6
    local n=0
    for line in (plain(self.text).."\n"):gmatch("(.-)\n") do
        local at=0
        n=n+1
        for word in line:gmatch("%S+") do
            local w=glyphs(word)*self.font.pt*.52
            if at>0 and at+w>width then n,at=n+1,0 end
            at=at+w+self.font.pt*.3
        end
    end
    return n
end
function text:GetStringHeight() return (self.wrap==false and 1 or self:lines())*(self.font.pt*1.2+(self.spacing or 0)) end
function text:size() return self.w or 0,(self.h and self.h>0) and self.h or self.text and self:GetStringHeight() or 0 end

local frame=class(region)
for method in ("SetClampedToScreen SetMovable SetToplevel RegisterForDrag EnableMouse EnableMouseWheel SetHighlightTexture "..
    "StartMoving StopMovingOrSizing Raise RegisterForClicks HighlightText SetAutoFocus SetMaxLetters SetTextInsets SetBackdrop UpdateScrollChildRect"):gmatch("%S+") do frame[method]=none end
function frame:SetFrameStrata(v) self.strata=v end
function frame:SetFrameLevel(v) self.level=v end
function frame:GetFrameLevel() return self.level or (self.parent and self.parent:GetFrameLevel()+1 or 1) end
function frame:CreateTexture(name,layer,template,sub) return W.make("Texture",self,layer) end
function frame:CreateFontString(name,layer) return W.make("FontString",self,layer) end
function frame:SetScript(k,fn) assert(fn==nil or type(fn)=="function") self.scripts[k]=fn end
function frame:GetScript(k) return self.scripts[k] end
function frame:HookScript(k,fn) local old=self.scripts[k] self.scripts[k]=function(...) if old then old(...) end fn(...) end end
function frame:RegisterEvent(k) self.events[k]=true end
function frame:UnregisterEvent(k) self.events[k]=nil end
function frame:SetScale(v) self.scale=v end
function frame:GetScale() return self.scale or 1 end
function frame:GetEffectiveScale() return self.scale or 1 end
local button=class(frame)
function button:SetEnabled(v) assert(type(v)=="boolean") self.disabled=not v end
function button:Click(key) assert(not self.disabled,"button disabled") assert(self:IsVisible(),"button hidden") self:fire("OnClick",key or "LeftButton") end
local edit=class(frame,{SetFontObject=text.SetFontObject,SetTextColor=text.SetTextColor,SetNumeric=none})
function edit:SetMultiLine(v) assert(type(v)=="boolean") self.lines=v end
function edit:HasFocus() return W.focus==self end
function edit:SetFocus()
    if W.focus==self then return end
    if W.focus then W.focus:ClearFocus() end
    W.focus=self self:fire("OnEditFocusGained")
end
function edit:ClearFocus() if W.focus==self then W.focus=nil self:fire("OnEditFocusLost") end end
function edit:Hide() region.Hide(self) self:ClearFocus() end
function edit:SetText(v) self.text=v self:fire("OnTextChanged",false) end
function edit:GetText() return self.text or "" end
function edit:GetCursorPosition() return self.cursor or #(self.text or "") end
function edit:SetCursorPosition(v) assert(type(v)=="number") self.cursor=v end
function edit:Type(v) self:SetFocus() self.text=v self:fire("OnTextChanged",true) end
local scroll=class(frame)
function scroll:SetScrollChild(v) self.child=v v.scrollOwner=self end
function scroll:SetVerticalScroll(v) assert(type(v)=="number") self.scroll=v end
function scroll:GetVerticalScroll() return self.scroll or 0 end
local tip=class(frame)
function tip:SetOwner(o) self.lines={} self.owner=o end
function tip:SetText(v) assert(type(v)=="string") self.lines={v} end
function tip:AddLine(v) assert(type(v)=="string","tooltip line") self.lines=self.lines or {} self.lines[#self.lines+1]=v end
function tip:SetSpellByID(id) self.lines={"spell "..id} return true end
function tip:SetItemByID(id) self.lines={"item "..id} return true end
function tip:NumLines() return #(self.lines or {}) end
function tip:IsForbidden() return false end
local kinds={Texture=texture,FontString=text,Frame=frame,Button=button,EditBox=edit,ScrollFrame=scroll,GameTooltip=tip}
for k,c in pairs(kinds) do
    kinds[k]={__index=function(_,key)
        if c[key]~=nil then return c[key] end
        if type(key)=="string" and key:match("^[SGECRU]%l+%u") then error("unknown method "..k..":"..key,2) end
    end}
end
local serial=0
function W.make(kind,parent,layer)
    assert(kinds[kind],"unknown frame type "..kind)
    serial=serial+1
    local f=setmetatable({kind=kind,parent=parent,layer=layer or "ARTWORK",points={},shown=true,alpha=1,serial=serial},kinds[kind])
    if kind~="Texture" and kind~="FontString" then f.scripts,f.events={},{} end
    W.frames[#W.frames+1]=f
    return f
end
function CreateFrame(kind,name,parent,template)
    assert(name==nil or type(name)=="string","invalid frame name")
    local f=W.make(kind,parent)
    if name then _G[name]=f end
    return f
end
function CreateFont(name) return setmetatable({name=name},{__index=font}) end
GameFontNormal=CreateFont() GameFontNormal:SetFont("Fonts\\FRIZQT__.TTF",12,"")
QuestTitleFont=CreateFont() QuestTitleFont:SetFont("Fonts\\MORPHEUS.TTF",18,"")
UIParent=W.make("Frame") UIParent.w,UIParent.h=1280,768
Minimap=W.make("Frame",UIParent) Minimap:SetSize(150,150) Minimap:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",-10,-10)
GameTooltip=W.make("GameTooltip",UIParent)
SlashCmdList,UISpecialFrames={},{}
ITEM_QUALITY_COLORS={[0]={r=.62,g=.62,b=.62},{r=1,g=1,b=1},{r=.12,g=1,b=0},{r=0,g=.44,b=.87},{r=.64,g=.21,b=.93},{r=1,g=.5,b=0},{r=.9,g=.8,b=.5}}
for i,v in pairs({[0]="Schlecht","Gewöhnlich","Ungewöhnlich","Selten","Episch","Legendär","Artefakt"}) do _G["ITEM_QUALITY"..i.."_DESC"]=v end
function print(...) local t={} for i=1,select("#",...) do t[i]=tostring((select(i,...))) end W.printed[#W.printed+1]=table.concat(t," ") end
function GetLocale() return W.locale end
function InCombatLockdown() return W.combat end
function IsShiftKeyDown() return W.shift end
function GetCursorPosition() return 600,300 end
function debugprofilestop() return os.clock()*1000 end
W.timers={}
C_Timer={After=function(t,fn) W.timers[#W.timers+1]=fn end}
function W.flush()
    for _=1,20 do
        local list=W.timers
        if #list==0 then return end
        W.timers={}
        for _,fn in ipairs(list) do fn() end
    end
end
function W.event(key,...)
    for i=1,#W.frames do local f=W.frames[i] if f.events and f.events[key] then f:fire("OnEvent",key,...) end end
end
function W.tick(dt)
    for i=1,#W.frames do local f=W.frames[i] if f.scripts and f.scripts.OnUpdate and f:IsVisible() then f:fire("OnUpdate",dt or .2) end end
end
W.root=(os.getenv("ADDONS") or "build/AddOns").."/"
W.version=io.open(W.root.."ForeverNexus/ForeverNexus.toc"):read("*a"):match("## Version: (%S+)")
function W.load(folder,ns)
    local dir=W.root..folder.."/"
    local function run(file) assert(loadfile(dir..file))(folder,ns) end
    for line in io.lines(dir..folder..".toc") do
        if line:match("%.lua$") then run(line)
        elseif line:match("%.xml$") then
            for tag in io.lines(dir..line) do
                local file=tag:match('Script file="(.-)"')
                if file then run(file) end
            end
        end
    end
    W.event("ADDON_LOADED",folder)
end
W.installed={ForeverNexus_Data=true,ForeverNexus_World=true,ForeverNexus_Quests=true,ForeverNexus_Guides=true}
W.loaded={}
C_AddOns={LoadAddOn=function(f)
        if not W.installed[f] then return false,"MISSING" end
        if not W.loaded[f] then W.loaded[f]=true W.load(f,{}) end
        return true
    end,
    GetAddOnMetadata=function(f,key) return key=="Version" and (W.versions and W.versions[f] or W.installed[f] and W.version) or nil end,
    IsAddOnLoaded=function(f) return W.loaded[f]==true end,DoesAddOnExist=function(f) return W.installed[f]==true end}
-- Character
W.unit={name="Test",realm="Realm",class={"Krieger","WARRIOR",1},race={"Mensch","Human",1},faction="Alliance",level=60}
function UnitName() return W.unit.name,W.unit.surname end
function GetRealmName() return W.unit.realm end
function UnitClass() return unpack(W.unit.class) end
function UnitRace() return unpack(W.unit.race) end
function UnitFactionGroup() return W.unit.faction end
function UnitLevel() return W.unit.level end
function UnitStat(_,i) return i,i*2 end
function UnitArmor() return 100,1200 end
function GetProfessions() return 4,nil,nil,6 end
function GetProfessionInfo(n) return n==4 and "Schmiedekunst" or "Kochkunst",nil,123,nil,nil,nil,n==4 and 164 or 185 end
W.gear={[16]="item:25"}
function GetInventoryItemLink(_,i) return W.gear[i] end
function GetBuildInfo() return "1.60.1","71619","",16001 end
C_CreatureInfo={GetClassInfo=function(i) local n=({"Krieger","Paladin","Jäger","Schurke","Priester",[7]="Schamane",[8]="Magier",[9]="Hexenmeister",[11]="Druide"})[i] return n and {className=n} end,
    GetRaceInfo=function(i) local n=({"Mensch","Orc","Zwerg","Nachtelf","Untoter","Tauren","Gnom","Troll"})[i] return n and {raceName=n} end}
W.cached={[25]=true,[19019]=true}
W.requests=0
local slots={"Kopf","Hals","Schulter","Hemd","Brust","Taille","Beine","Füße","Handgelenk","Hände","Finger","Schmuck","Einhändig","Schildhand","Distanz","Rücken","Zweihändig"}
C_Item={
    GetItemInfo=function(id)
        id=tonumber(tostring(id):match("%d+"))
        local r=W.cached[id] and ForeverNexusData and ForeverNexusData.rows and ForeverNexusData.rows.i[id]
        if r then return r[2] or r[1],"item:"..id,r[3],r[5],r[4],"Waffe","Schwert",1,"INVTYPE_WEAPON",r[9],r[17] end
    end,
    GetItemClassInfo=function(i) return ({[0]="Verbrauchbar","Behälter","Waffe","Edelstein","Rüstung",[7]="Handwerkswaren",[9]="Rezept",[12]="Quest"})[i] end,
    GetItemSubClassInfo=function(c,i) return "Art "..c.."/"..i end,
    GetItemInventorySlotInfo=function(i) return slots[i] end,
    IsItemDataCachedByID=function(i) return W.cached[i] end,IsEquippableItem=function() return true end,
    RequestLoadItemDataByID=function() W.requests=W.requests+1 end,
    GetItemStats=function(link) return {Strength=link=="item:25" and 3 or 8} end}
C_Item.GetItemCount=function(i) return W.bags[i] or 0 end
W.bags={}
-- Bags, bank, mail and money. W.slots[bag][slot]={itemID=,stackCount=,isBound=,quality=}, W.size[bag]=slots
W.slots,W.size={[0]={}},{[0]=16}
C_Container={GetContainerNumSlots=function(bag) return W.size[bag] or 0 end,
    GetContainerItemInfo=function(bag,slot) local v=W.slots[bag] and W.slots[bag][slot] return v and v.itemID and v or nil end,
    HasContainerItem=function(bag,slot) return W.slots[bag]~=nil and W.slots[bag][slot]~=nil end}
W.bank={open=false,tabs={[0]={6},[2]={15}},money=0}
C_Bank={CanViewBank=function(kind) return W.bank.open and W.bank.tabs[kind]~=nil end,FetchPurchasedBankTabIDs=function(kind) return W.bank.tabs[kind] end,
    FetchDepositedMoney=function() return W.bank.money end}
W.mail={}
function GetInboxNumItems() return #W.mail,W.mail.total or #W.mail end
function GetInboxHeaderInfo(i) local m=W.mail[i] return nil,nil,m.from,"",m.money or 0,m.cod or 0,m.days,m.items and #m.items or 0 end
function GetInboxItem(i,a) local v=W.mail[i].items and W.mail[i].items[a] if v then return "",v[1],nil,v[2] end end
W.money,W.now=123456,1798540000
function GetMoney() return W.money end
function GetServerTime() return W.now end
function UnitXP() return 250 end
function UnitXPMax() return 1000 end
function GetXPExhaustion() return 500 end
function GetAverageItemLevel() return 42.25 end
W.auction={}
C_AuctionHouse={GetBrowseResults=function() return W.auction end,GetCommoditySearchResultInfo=function(id) return W.commodity and {itemID=id,unitPrice=W.commodity} end}
C_PlayerInfo={CanUseItem=function() return true end}
C_TooltipInfo={GetItemByID=function(id) if W.cached[id] then return {lines={{type=0,leftText="42 - 78 Schaden",rightText="Tempo 1,90"}}} end end}
ChatFrameUtil={InsertLink=function(l) W.link=l return true end}
W.quests={active={},ready={},done={}}
C_QuestLog={IsOnQuest=function(i) return W.quests.active[i] or W.quests.ready[i] or false end,IsComplete=function(i) return W.quests.ready[i] or false end,
    IsQuestFlaggedCompleted=function(i) return W.quests.done[i] or false end}
W.recipes={}
C_TradeSkillUI={GetRecipeInfo=function(i) if W.recipes[i]~=nil then return {learned=W.recipes[i]} end end,
    GetAllRecipeIDs=function() local t={} for i in pairs(W.recipes) do t[#t+1]=i end return t end,
    IsTradeSkillLinked=function() return false end,IsTradeSkillGuild=function() return false end,IsNPCCrafting=function() return false end}
-- Talents as the client reports them: one node per talent. W.talents=nil means no answer.
W.talents={} W.free=nil
C_ClassTalents={GetActiveConfigID=function() return W.talents and 77 or nil end,
    HasUnspentTalentPoints=function() if W.free==nil then return nil end return W.free>0,W.free,0 end}
C_Traits={GetConfigInfo=function(c) return c==77 and {treeIDs={5}} or nil end,
    GetTreeNodes=function() local t={} for _,id in ipairs(ForeverNexusGuides.order.t.id) do local r=ForeverNexusGuides.rows.t[id] if r[3]==W.unit.class[3] then t[#t+1]=id end end return t end,
    GetNodeInfo=function(_,id) return {ranksPurchased=W.talents[id] or 0,entryIDs={id}} end,
    GetEntryInfo=function(_,id) return {definitionID=ForeverNexusGuides.rows.t[id][10]} end,GetDefinitionInfo=function() return {} end}
W.spells={}
C_SpellBook={IsSpellKnown=function(id) return W.spells[id]==true end}
C_Spell={GetSpellDescription=function(id) return "Beschreibung "..id end,RequestLoadSpellData=function() end}
Enum={TooltipDataType={Item=0}}
TooltipDataProcessor={AddTooltipPostCall=function(kind,fn) assert(kind==0) W.tooltip=fn end}
-- World map with the mixins the client exports to add-ons
W.map=1429
C_Map={GetBestMapForUnit=function() return W.map end,OpenWorldMap=function(id) WorldMapFrame.id=id WorldMapFrame:Show() end,
    CanSetUserWaypointOnMap=function(id) return id~=1 end,SetUserWaypoint=function(p) W.point=p end}
UiMapPoint={CreateFromCoordinates=function(id,x,y) return {uiMapID=id,x=x,y=y} end}
C_SuperTrack={SetSuperTrackedUserWaypoint=function(v) W.tracked=v end}
function Mixin(t,...) for _,m in ipairs({...}) do for k,v in pairs(m) do t[k]=v end end return t end
function CreateFromMixins(...) return Mixin({},...) end
MapCanvasPinMixin={UseFrameLevelType=none,SetScalingLimits=none,SetPosition=function(self,x,y) assert(x>0 and x<1 and y>0 and y<1) self.x,self.y=x,y end,
    CheckMouseButtonPassthrough=function() error("protected call") end}
MapCanvasDataProviderMixin={GetMap=function(self) return self.owner end}
WorldMapFrame=W.make("Frame",UIParent) WorldMapFrame.shown=false WorldMapFrame.pins={}
function WorldMapFrame:GetMapID() return self.id end
function WorldMapFrame:AddDataProvider(p) p.owner=self self.provider=p p:RefreshAllData() end
function WorldMapFrame:RemoveAllPinsByTemplate(t) assert(t=="ForeverNexusPinTemplate") self.pins={} end
function WorldMapFrame:AcquirePin(t,data)
    assert(t=="ForeverNexusPinTemplate")
    local pin=W.make("Frame",self)
    Mixin(pin,ForeverNexusPinMixin)
    pin.Texture,pin.Shadow=pin:CreateTexture(),pin:CreateTexture()
    pin:OnLoad() pin:OnAcquired(data) pin:CheckMouseButtonPassthrough()
    self.pins[#self.pins+1]=pin
    return pin
end
-- Wipes everything a relog would wipe. Saved variables stay.
return W
