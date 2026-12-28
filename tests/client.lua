-- Minimal strict WoW surface. Drive actual TOC/XML order and the actual generated database.
local root = "build/AddOns/"
local N,frames,requests,errors={},{},0,{}
local methods={}
for method in ("SetFrameLevel SetFrameStrata SetClampedToScreen SetMovable SetFontObject SetSpacing "..
  "SetPoint ClearAllPoints SetTextColor SetJustifyV SetJustifyH SetWordWrap SetTextInsets SetMaxLetters "..
  "SetColorTexture SetTexture SetNumeric SetAutoFocus RegisterForDrag EnableMouse EnableMouseWheel "..
  "SetHighlightTexture SetEnabled StartMoving StopMovingOrSizing SetOwner SetHyperlink AddLine UpdateScrollChildRect"):gmatch("%S+") do
    methods[method]=function() end
end
function CreateFrame(kind,name,parent)
    assert(name==nil or type(name)=="string","invalid frame name")
    local f=setmetatable({kind=kind,parent=parent,scripts={},events={},shown=true},{__index=methods})
    frames[#frames+1]=f
    if name then _G[name]=f end
    return f
end
function methods:CreateTexture() return CreateFrame("Texture",nil,self) end
function methods:CreateFontString() return CreateFrame("FontString",nil,self) end
function methods:SetScript(event,fn) self.scripts[event]=fn end
function methods:RegisterEvent(event) self.events[event]=true end
function methods:fire(key,...) if self.scripts[key] then self.scripts[key](self,...) end end
function methods:SetSize(w,h) self.width,self.height=w,h end
function methods:SetHeight(h) self.height=h end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:GetCenter() return 640,360 end
function methods:SetText(s) self.text=s end
function methods:GetText() return self.text end
function methods:GetStringHeight() return #self.text end
function methods:SetScale(n) self.scale=n end
function methods:GetScale() return self.scale or 1 end
function methods:GetFrameLevel() return 2 end
function methods:ClearFocus() end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false self:fire("OnHide") end
function methods:SetShown(v) if v then self:Show() else self:Hide() end end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:SetScrollChild(child) self.child=child end
function methods:SetVerticalScroll(n) self.scroll=n end
function methods:GetVerticalScroll() return self.scroll or 0 end
function methods:GetVerticalScrollRange() return self.child.height end
local function event(key,...)
    for _,f in ipairs(frames) do if f.events[key] then f:fire("OnEvent",key,...) end end
end
local function load(folder,ns)
    local dir=root..folder.."/"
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
    event("ADDON_LOADED",folder)
end
local function drain()
    local n=0
    while N.ui.browser.frame.scripts.OnUpdate do
        n=n+1 assert(n<1000)
        N.ui.browser.frame:fire("OnUpdate",.016)
    end
    return n
end
UIParent,Minimap,GameTooltip=CreateFrame("Frame"),CreateFrame("Frame"),CreateFrame("GameTooltip")
UIParent:SetSize(1280,720)
Minimap:SetSize(150,150)
SlashCmdList,UISpecialFrames={},{}
function GetLocale() return "deDE" end
function UnitClass() return "Krieger","WARRIOR",1 end
function UnitRace() return "Mensch","Human",1 end
function UnitFactionGroup() return "Alliance" end
function UnitLevel() return 60 end
function UnitName() return "Test" end
function GetRealmName() return "Realm" end
function UnitStat(_,i) return i,i*2 end
function GetProfessions() return 4,nil,nil,6 end
function GetProfessionInfo(n) return "Skill",nil,123,nil,nil,nil,n end
function GetInventoryItemLink(_,i) if i==16 then return "item:25" end end
function GetBuildInfo() return "1.60.1","71619","",16001 end
function debugprofilestop() return os.clock()*1000 end
local combat=false
function InCombatLockdown() return combat end
local cached={[25]=true,[19019]=true}
local function info(id)
    id=tonumber(tostring(id):match("%d+"))
    if not cached[id] then return end
    local r=N.db.items[id]
    return r[1],"item:"..id,r[3],r[5],r[4],"Weapon","Sword",1,"INVTYPE_WEAPON",r[9],r[17]
end
C_Item={GetItemInfo=info,IsItemDataCachedByID=function(i) return cached[i] end,
    IsEquippableItem=function() return true end,
    RequestLoadItemDataByID=function() requests=requests+1 end,
    GetItemStats=function(link) return {Strength=link=="item:25" and 3 or 8} end}
C_PlayerInfo={CanUseItem=function() return true end}
C_TooltipInfo={GetItemByID=function() return {lines={{type=0,leftText="Damage",rightText="Speed"}}} end}
local link
ChatFrameUtil={InsertLink=function(l) link=l return true end}
ForeverNexusDB={locale="deDE",filters={},scale=5}
load("ForeverNexus",N)
assert(SLASH_FOREVERNEXUS1=="/fn" and SLASH_FOREVERNEXUS2=="/forevernexus")
assert(N.cfg.language=="deDE" and N.cfg.scale==1.5)
local orig=N.debug
N.debug=function(s,force) if force then errors[#errors+1]=s end orig(s,force) end
event("PLAYER_LOGIN")
assert(N.player.classID==1 and N.player.raceID==1 and N.player.gear[16]=="item:25")
assert(N.player.stats[3]==6 and N.player.skills[6]==123 and N.player.realm=="Realm")
assert(not ForeverNexusData and not N.ui.root)
local slash=SlashCmdList.FOREVERNEXUS
local B=N.ui.browser
slash("")
assert(N.ui.error:IsVisible() and not N.db)
slash("")
C_AddOns={LoadAddOn=function(folder) load(folder,{}) return true end}
slash("")
assert(N.db and not N.ui.error:IsVisible() and N.ui.root.scale<=1.01)
local n=drain()
local total=#N.db.order.id
assert(n>1 and #B.results==total and total>19000)
assert(requests<=1)
for k,order in pairs(N.db.order) do
    local seen={}
    assert(#order==total)
    for _,i in ipairs(order) do
        assert(N.db.items[i] and not seen[i],k)
        seen[i]=true
    end
end
local function query(q,f)
    local step=N.query(q,f or {})
    local result
    repeat result=step() until result
    return result
end
assert(query("donnerzorn")[1]==19019 and query("ThunderFury")[1]==19019)
assert(table.concat(query("RUHESTEIN"),","):find("6948") and query(" 6948 ")[1]==6948)
assert(#query("999999999")==0 and #query("%%[")==0)
assert(query("2302",{craft="yes",source="c",armor=2,slot=8,min=3,max=3,low=8,high=8,class=1})[1]==2302)
assert(#query("2302",{craft="none"})==0 and #query("2302",{max=2})==0)
assert(query("19019",{weapon=7,type=2,quality=5,wearable="check"})[1]==19019)
assert(#query("19019",{quality=4})==0 and #query("19019",{high=79})==0)
assert(#query("6948",{wearable="possible"})==0 and #query("2302",{wearable="check"})==0)
assert(#query("182",{source="d"})==1 and #query("",{source="q"})>0 and #query("",{source="v"})>0)
assert(N.allowed(128,8) and not N.allowed(128,1) and not N.allowed(nil,1))
assert(query("",{sort="id",reverse=true})[1]==N.db.order.id[total])
slash("Donner") slash("19019") drain()
assert(B.selected==19019 and B.body.text:find("Strength %+5") and B.body.text:find("%+78"))
assert(B.body.text:find("Damage") and B.body.text:find("Speed"))
B.itemIcon:fire("OnEnter") B.itemIcon:fire("OnLeave")
B.link:fire("OnClick")
assert(link=="item:19019")
B.fav:fire("OnClick")
assert(ForeverNexusCharacter.favorites[19019])
slash("favorites") drain()
assert(#B.results==1)
B.filters.quality:fire("OnClick")
assert(N.ui.popup:IsVisible())
N.ui.popup.rows[2]:fire("OnClick") drain()
assert(N.filters.quality==0 and #B.results==0)
B.reset:fire("OnClick") drain()
assert(B.selected==19019)
slash("2302") drain()
assert(B.body.text:find("2318") or B.body.text:find("Leder"))
assert(B.body.text:find("Clientdetails"))
cached[2302]=true
event("ITEM_DATA_LOAD_RESULT",2302,true)
assert(N.currentLink=="item:2302")
slash("182") drain()
assert(B.body.text:find("3/4"))
slash("settings")
local function click(label)
    for _,f in ipairs(frames) do
        if f.kind=="Button" and f.parent==N.ui.settings and f:IsVisible() and f.label and f.label.text and f.label.text:find(label,1,true) then
            f:fire("OnClick") return
        end
    end
    error(label)
end
click("Sprache") assert(not N.german())
click("Minimap") assert(not N.ui.mini:IsShown())
click("Item module") assert(not N.cfg.items)
click("Item module") click("Reset")
assert(N.cfg.items and N.cfg.minimap and N.char.favorites[19019])
N.filters.quality=4
click("Standard speichern")
N.configure()
assert(N.filters.quality==4 and N.char.favorites[19019])
combat=true
event("PLAYER_EQUIPMENT_CHANGED",16,true)
combat=false event("PLAYER_REGEN_ENABLED")
N.provider("broken",function() error("unavailable") end)
N.cfg.language="enUS"
assert(N.details(2302):find("Leather"))
N.providers.broken=nil
local before=os.clock()
for _,i in ipairs(N.db.order.id) do assert(type(N.details(i))=="string",i) end
print("Detail renders",total,"seconds",os.clock()-before)
collectgarbage()
local heap=collectgarbage("count")
local a=os.clock()
for i=1,20 do query("blade",{sort="ilvl"}) end
local avg=(os.clock()-a)*50
collectgarbage()
print("Simulated Lua 5.1 heap KiB",math.floor(heap),"20 search delta KiB",math.floor(collectgarbage("count")-heap),"mean search ms",avg,"initial frames",n)
assert(collectgarbage("count")-heap<512)
ForeverNexusDB={schema=42,scale=3}
N.configure()
assert(N.readOnly and ForeverNexusDB.schema==42 and ForeverNexusDB.scale==3)
assert(#errors==0,table.concat(errors,"\n"))
print("Client simulation OK")
