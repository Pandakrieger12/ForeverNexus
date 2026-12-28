local _, N = ...
local U,L=N.ui,N.L
local pageSize=9
local B={filters={},ranges={},rows={},offset=0,results={},text=""}
U.browser=B
local keys={"type","quality","slot","armor","weapon","class","source","craft","wearable","sort"}
local options={
    source={"v","d","q","c"},craft={"yes","none"},wearable={"possible","check"},
    sort={"name","id","level","ilvl","quality","sell"}
}

local function choices(key)
    local result={}
    if key~="sort" then result[1]=false end
    if options[key] then
        for _,id in ipairs(options[key]) do result[#result+1]=id end
    elseif key=="class" then
        for i=1,32 do
            if N.call(C_CreatureInfo and C_CreatureInfo.GetClassInfo,i) then result[#result+1]=i end
        end
        if #result==1 and N.player.classID then result[2]=N.player.classID end
    else
        local seen={}
        local column=({type=6,quality=3,slot=8,armor=7,weapon=7})[key]
        for _,r in pairs(N.db.items) do
            if (key~="weapon" or r[6]==2) and (key~="armor" or r[6]==4) and r[column] then
                seen[r[column]]=true
            end
        end
        for i=0,40 do if seen[i] then result[#result+1]=i end end
        options[key]={}
        for i=2,#result do options[key][i-1]=result[i] end
    end
    return result
end

function B.labels()
    B.placeholder:SetText(L("search"))
    B.placeholder:SetShown(B.text=="")
    B.clear.label:SetText(L("clear"))
    for k,b in pairs(B.filters) do
        local value=N.filters[k]
        local str=value and N.label(k,value) or (k=="sort" and L("name") or L(k))
        b.label:SetText(str.."  >")
        b.fill:SetColorTexture(unpack(value and U.active or U.soft))
    end
    for k,edit in pairs(B.ranges) do edit:SetText(tostring(N.filters[k] or "")) end
    B.required:SetText(L("player"))
    B.ilvl:SetText(L("ilvl"))
    local order=N.filters.sort
    local desc=order and order~="name" and order~="id" or false
    if N.filters.reverse then desc=not desc end
    B.reverse.label:SetText(desc and "v" or "^")
    B.reverse.hint=L(desc and "desc" or "asc")
    B.reset.label:SetText(L("reset"))
    B.link.label:SetText(L("link"))
    B.tip:SetText(L("tooltip"))
end

function B.select(id,refresh)
    B.selected=id
    B.detail:SetShown(id~=nil)
    if not id then N.currentLink=nil return end
    local row=N.db.items[id]
    local body,icon,quality=N.details(id)
    B.title:SetText(N.title(row))
    B.title:SetTextColor(U.color(quality))
    B.itemIcon.item=id
    B.image:SetTexture(icon and icon>0 and icon or 134400)
    B.fav.label:SetText(L(N.char.favorites[id] and "remove" or "add"))
    B.fav.fill:SetColorTexture(unpack(N.char.favorites[id] and U.active or U.soft))
    B.body:SetText(body)
    local h=B.body:GetStringHeight()+20
    B.content:SetHeight(math.max(480,h))
    B.scroll:UpdateScrollChildRect()
    if not refresh then B.scroll:SetVerticalScroll(0) end
    for _,button in ipairs(B.rows) do
        button.fill:SetColorTexture(unpack(button.item==id and U.active or U.panel))
    end
    if not refresh and not N.currentLink and C_Item and not (InCombatLockdown and InCombatLockdown()) then
        N.call(C_Item.RequestLoadItemDataByID,id)
    end
end

function B.render()
    local count=#B.results
    B.offset=math.min(math.max(0,B.offset),math.max(0,count-pageSize))
    for index,b in ipairs(B.rows) do
        local id=B.results[B.offset+index]
        b.item=id
        b:SetShown(id~=nil)
        if id then
            local r=N.db.items[id]
            b.image:SetTexture(r[9] and r[9]>0 and r[9] or 134400)
            b.label:SetText(N.title(r))
            b.label:SetTextColor(U.color(r[3]))
            b.sub:SetText("#"..id.."   ·   "..N.label("type",r[6]).."   ·   "..L("ilvl").." "..(r[5] or "?"))
            b.level:SetText((N.char.favorites[id] and "|cffffce6b* |r" or "")..(r[4] or "–"))
            b.fill:SetColorTexture(unpack(id==B.selected and U.active or U.panel))
        end
    end
    B.count:SetText(count==0 and L("empty") or
        string.format("%d–%d / %d %s",B.offset+1,math.min(count,B.offset+pageSize),count,L("found")))
end

function B.cancel()
    if B.frame then B.frame:SetScript("OnUpdate",nil) end
end
function B.search(delay)
    B.cancel()
    if not N.db or not N.cfg.items or not B.frame:IsVisible() then return end
    local filters=N.copy(N.filters)
    filters.favorites=U.page=="favorites"
    local step=N.query(B.text,filters)
    B.count:SetText(L("loading"))
    local elapsed=0
    B.frame:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed<(delay or 0) then return end
        local ok,rows=pcall(step)
        if not ok then B.cancel() N.debug(rows,true) return end
        if rows then
            B.cancel()
            B.results,B.offset=rows,0
            B.render()
            N.safe(B.select,rows[1])
        end
    end)
end

local function filter(parent,k,x,y,w)
    local b=U.button(parent,x,y,w,28,function(anchor)
        if not N.db then return end
        U.menu(anchor,choices(k),function(id)
            if id==false then return L("all") end
            return N.label(k,id)
        end,function(v)
            N.filters[k]=v or nil
            B.labels()
            B.search()
        end)
    end)
    U.hint(b,function()
        if k=="wearable" then return L("rules") end
        return L(k).." · "..N.label(k,N.filters[k])
    end)
    B.filters[k]=b
end

function B.create(root)
    local f=U.box("Frame",root,193,78,910,605,U.ink)
    B.frame=f
    B.entry=U.edit(root,209,21,465,37,false,function(text)
        B.text=text
        B.placeholder:SetShown(text=="")
        if U.page~="items" and U.page~="favorites" then U.show("items") end
        B.search(.12)
    end)
    B.placeholder=U.text(B.entry,9,0,440,37,"GameFontHighlight",U.muted)
    B.clear=U.button(root,680,21,80,37,function()
        B.text=""
        B.entry:SetText("")
        B.placeholder:Show()
        B.search()
    end)
    for i=1,9 do filter(f,keys[i],6+((i-1)%3)*165,6+math.floor((i-1)/3)*33,160) end
    B.required=U.text(f,8,105,124,27,"GameFontHighlightSmall",U.muted)
    B.ilvl=U.text(f,251,105,140,27,"GameFontHighlightSmall",U.muted)
    for n,k in ipairs({"min","max","low","high"}) do
        local edit=U.edit(f,({136,186,400,450})[n],105,45,27,true,function(value)
            N.filters[k]=tonumber(value)
            B.search(.12)
        end)
        U.hint(edit,function() return (n%2==1 and "Min · " or "Max · ")..L(n<3 and "level" or "ilvl") end)
        B.ranges[k]=edit
    end
    filter(f,"sort",6,139,145)
    B.reverse=U.button(f,155,139,34,28,function()
        N.filters.reverse=not N.filters.reverse
        B.labels()
        B.search()
    end)
    U.hint(B.reverse,function(b) return b.hint end)
    B.reset=U.button(f,195,139,111,28,function()
        N.filters={}
        B.labels()
        B.search()
    end)
    B.count=U.text(f,310,139,186,28,"GameFontHighlightSmall",U.mint,"RIGHT")
    local list=U.box("Frame",f,6,176,489,386)
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel",function(_,d) B.offset=B.offset-d*3 B.render() end)
    for i=1,pageSize do
        local b=U.button(list,0,(i-1)*43,489,41,function(row) B.select(row.item) end)
        b.label:ClearAllPoints()
        b.label:SetPoint("TOPLEFT",b,"TOPLEFT",49,-3)
        b.label:SetSize(384,19)
        b.label:SetJustifyH("LEFT")
        b.image=U.image(b,4,3,35)
        b.sub=U.text(b,49,22,384,16,"GameFontHighlightSmall",U.muted)
        b.level=U.text(b,435,0,43,41,"GameFontNormal",U.gold,"RIGHT")
        U.itemTip(b)
        B.rows[i]=b
        b:Hide()
    end
    for i,delta in ipairs({-999999,-pageSize,pageSize,999999}) do
        local b=U.button(f,6+(i-1)*124,570,117,30,function() B.offset=B.offset+delta B.render() end)
        b.label:SetText(({"|<","<",">",">|"})[i])
    end
    B.detail=U.box("Frame",f,505,6,399,594,U.panel)
    local detail=B.detail
    B.itemIcon=U.box("Button",detail,14,14,52,52,U.line)
    B.image=U.image(B.itemIcon,2,2,48)
    U.itemTip(B.itemIcon)
    B.title=U.text(detail,79,6,306,48,"GameFontNormalLarge",U.gold)
    B.title:SetWordWrap(true)
    B.tip=U.text(detail,80,52,300,18,"GameFontHighlightSmall",U.muted)
    B.fav=U.button(detail,14,76,180,30,function()
        N.toggleFavorite(B.selected)
        if U.page=="favorites" then B.search() else B.render() B.select(B.selected,true) end
    end)
    B.link=U.button(detail,200,76,184,30,N.link)
    U.rect(detail,14,115,370,1,U.line)
    B.scroll=U.box("ScrollFrame",detail,14,125,370,452)
    B.content=CreateFrame("Frame",nil,B.scroll)
    B.content:SetSize(348,480)
    B.body=U.text(B.content,0,0,345,0,"GameFontHighlight",U.white)
    B.body:SetJustifyV("TOP")
    B.body:SetWordWrap(true)
    B.body:SetSpacing(4)
    B.scroll:SetScrollChild(B.content)
    B.scroll:EnableMouseWheel(true)
    local function scroll(_,d)
        B.scroll:SetVerticalScroll(math.max(0,math.min(B.scroll:GetVerticalScrollRange(),B.scroll:GetVerticalScroll()-d*58)))
    end
    B.scroll:SetScript("OnMouseWheel",scroll)
    for i,d in ipairs({1,-1}) do
        local b=U.button(detail,364,i==1 and 125 or 551,25,26,function() scroll(nil,d*3) end)
        b.label:SetText(i==1 and "+" or "–")
    end
    B.detail:Hide()
end
