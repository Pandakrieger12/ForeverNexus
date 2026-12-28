local _, N = ...
local L, call = N.L, N.call
local bind = {
    [0]={"None","Keine"}, {"On pickup","Beim Aufheben"}, {"On equip","Beim Anlegen"},
    {"On use","Bei Benutzung"}, {"Quest","Quest"}
}
local function money(v)
    return string.format("%dg %02ds %02dc",math.floor(v/10000),math.floor(v/100)%100,v%100)
end
local function allowed(key,mask)
    if not mask or mask==0 then return "?" end
    if mask==-1 then return L("all") end
    local names = {}
    for i=1,32 do
        if N.allowed(mask,i) then names[#names+1] = N.label(key,i) end
    end
    return #names>0 and table.concat(names,", ") or "?"
end
local function itemName(i)
    local row = N.db.items[i]
    return row and N.title(row) or ("#"..i)
end
local function source(ref)
    local k,id = ref[1],ref[2]
    local label = L(k).." · "
    if k=="d" then
        local pct = 100*ref[4]/ref[5]
        return label..(ref[3]=="npc" and "NPC" or L("object")).." #"..id.." "..(ref[7] or "")..
          string.format(" · %.2f%% (%d/%d)",pct,ref[4],ref[5])..
          (ref[6]>0 and " · "..L("skill").." #"..ref[6] or "")
    elseif k=="q" then
        return label.."#"..id.." "..(ref[5] or "").." ×"..ref[3]..(ref[4]==1 and " · "..L("choice") or "")
    elseif k=="v" then
        return label.."NPC #"..id.." "..(ref[4] or "")..(ref[3]==1 and " · "..L("limited") or "")
    elseif k=="c" then
        local mats = {}
        for _,pair in ipairs(ref[4]) do mats[#mats+1] = pair[2].." × "..itemName(pair[1]) end
        return label..(call(C_Spell and C_Spell.GetSpellName,id) or ("#"..id)).." · "..L("skill").." #"..ref[3]..
            (#mats>0 and "\n"..table.concat(mats,", ") or "")
    end
end
local function stats(link)
    if not link or not C_Item or (InCombatLockdown and InCombatLockdown()) then return end
    local raw = call(C_Item.GetItemStats,link)
    if type(raw)~="table" then return end
    local clean={}
    for k,v in pairs(raw) do
        if not N.secret(k) and not N.secret(v) and type(k)=="string" and type(v)=="number" then
            clean[k]=v
        end
    end
    return clean
end

-- Armour, weapon damage and effect text have no reliable common numeric schema.
-- Preserve the client's localized descriptions without parsing or guessing stats.
local function clientLines(id)
    if not C_TooltipInfo or (InCombatLockdown and InCombatLockdown()) then return end
    local data=call(C_TooltipInfo.GetItemByID,id)
    if not data or N.secret(data.lines) or type(data.lines)~="table" then return end
    local lines={}
    for _,line in ipairs(data.lines) do
        if not N.secret(line) and not N.secret(line.type) and
            (line.type==0 or line.type==43 or line.type==44 or line.type==45 or line.type==46) then
            local a,b=line.leftText,line.rightText
            if not N.secret(a) and type(a)=="string" and a~="" then
                if not N.secret(b) and type(b)=="string" and b~="" then a=a.."  ·  "..b end
                lines[#lines+1]=a
            end
        end
    end
    if #lines>0 then return table.concat(lines,"\n") end
end
local function statList(t,other)
    local keys,lines = {},{}
    for k in pairs(t or {}) do keys[k]=true end
    for k in pairs(other or {}) do keys[k]=true end
    for k in pairs(keys) do
        local v, old = t[k] or 0, (other and other[k]) or 0
        if type(v)=="number" and type(old)=="number" and not N.secret(v) and not N.secret(old) then
            local n = other and (v-old) or v
            if n~=0 then lines[#lines+1]=(_G[k] or k).." "..string.format("%+g",n) end
        end
    end
    table.sort(lines)
    return table.concat(lines," · ")
end

function N.details(id)
    local r, api = N.db.items[id], C_Item or {}
    local name,link,quality,ilvl,level,kind,sub,_,_,icon,sell,_,_,binding,_,set = call(api.GetItemInfo,id)
    local lines = {}
    local function add(s) if s and s~="" then lines[#lines+1]=s end end
    local function head(s) add("\n|cffffcc74"..s.."|r") end
    local function field(k,v) if v~=nil then add(L(k).."  ·  "..v) end end
    local current = stats(link)
    N.currentLink = link
    add("#"..id.."   ·   "..N.label("quality",quality or r[3]).."   ·   "..L("ilvl").." "..(ilvl or r[5] or "?"))
    add((kind or N.label("type",r[6])).."  ·  "..(sub or call(api.GetItemSubClassInfo,r[6],r[7]) or ("#"..r[7])))
    if r[8] and r[8]>0 then field("slot",N.label("slot",r[8])) end
    if name and name~=N.title(r) then field("cache",name) end
    if not link then add(L("waiting")) end
    local b = binding or r[14]
    if b then field("bind",bind[b] and bind[b][N.german() and 2 or 1] or ("#"..b)) end
    if (r[15] or 0)>0 then field("speed",string.format("%.2f s",r[15]/1000)) end
    if (set or r[16] or 0)>0 then field("Set","#"..(set or r[16])) end
    if current then add(statList(current)) end
    if link and N.cfg.extended then
        local text=call(clientLines,id)
        if text then head(L("cache")) add(text) end
    end
    head(L("limits"))
    field("level",level or r[4] or "?")
    field("class",allowed("class",r[10]))
    field("race",allowed("race",r[11]))
    if (r[12] or 0)>0 then field("skill","#"..r[12].." · "..L("rank").." "..(r[13] or "?")) end
    if (r[20] or 0)>0 then field("reputation","#"..r[20].." · "..L("rank").." "..(r[21] or "?")) end
    if N.slots[r[8]] then
        head(L("compare"))
        local any
        for _,slot in ipairs(N.slots[r[8]]) do
            local worn = N.player.gear[slot]
            if worn then
                any = true
                local title,oldLink,_,oldLevel = call(api.GetItemInfo,worn)
                field("equipped",title or tostring(worn))
                if oldLevel and (ilvl or r[5]) then field("ilvl",string.format("%+d",(ilvl or r[5])-oldLevel)) end
                local old = stats(oldLink)
                if old and current then add(statList(current,old)) end
            end
        end
        if not any then add(L("noGear")) end
    end
    head(L("from"))
    if sell or r[17] then field("sell",money(sell or r[17])) end
    if r[18] then field("buy",money(r[18]).." / "..r[19]) end
    local refs = N.db.refs[id]
    if not refs then add(L("noData")) end
    if r[22]:find("d") then add(L("obs")) end
    for _,ref in ipairs(refs or {}) do add(source(ref)) end
    N.notes(id,add)
    head(L("data"))
    add("ForeverDB · Fatedfr · "..N.db.date)
    if r[22]:find("[dvq]") then add("WowAddons · "..L("observed").." · "..N.db.pack)
    else add(L("unverified")) end
    if r[23]~="" then field("conflict",r[23]) end
    return table.concat(lines,"\n"),icon or r[9],quality or r[3]
end

function N.link()
    local insert = ChatFrameUtil and ChatFrameUtil.InsertLink or ChatEdit_InsertLink
    if not N.currentLink or not call(insert,N.currentLink) then print("Forever Nexus · "..L("chat")) end
end

function N.tooltip(owner,id)
    local tip = GameTooltip
    tip:SetOwner(owner,"ANCHOR_RIGHT")
    local link = select(2,call(C_Item and C_Item.GetItemInfo,id))
    if link then tip:SetHyperlink(link) else tip:SetText(N.title(N.db.items[id])) end
    if N.cfg.extended then
        tip:AddLine("Forever Nexus  ·  #"..id.."  ·  "..N.db.date,.34,.86,.78)
        local ref = N.db.refs[id] and N.db.refs[id][1]
        if ref then tip:AddLine(source(ref),1,.81,.45,true) end
    end
    tip:Show()
    if link and N.slots[N.db.items[id][8]] and not (InCombatLockdown and InCombatLockdown()) then
        call(GameTooltip_ShowCompareItem,tip)
    end
end
