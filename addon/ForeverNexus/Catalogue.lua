local _, N = ...
local L = N.L
local function fold(value)
    return (value:lower():gsub("Ä","ä"):gsub("Ü","ü"):gsub("Ö","ö"):gsub("ẞ","ß"):gsub("ß","ss"))
end
local keys = {}
local function contains(r, i, q)
    if not keys[i] then keys[i]=fold(r[1].."\n"..(r[2] or "")) end
    return keys[i]:find(q,1,true)
end

function N.database()
    if N.db then return true end
    if not ForeverNexusData and not (InCombatLockdown and InCombatLockdown()) then
        local ok, err = N.call(C_AddOns and C_AddOns.LoadAddOn or LoadAddOn,"ForeverNexus_Data")
        if not ok then N.debug(err or "Data load failed") end
    end
    local db = ForeverNexusData
    if db and db.ready and db.schema==1 and db.items and db.order and db.order.id then
        N.db = db
        return true
    end
    return false
end

function N.matches(i,r,f,q)
    if f.favorites and not N.char.favorites[i] then return false end
    if f.type and f.type ~= r[6] or f.quality and f.quality ~= r[3] or f.slot and f.slot ~= r[8] then return false end
    if f.armor and (r[6]~=4 or f.armor~=r[7]) or f.weapon and (r[6]~=2 or f.weapon~=r[7]) then return false end
    if f.min and (not r[4] or r[4]<f.min) or f.max and (not r[4] or r[4]>f.max) then return false end
    if f.low and (not r[5] or r[5]<f.low) or f.high and (not r[5] or r[5]>f.high) then return false end
    if f.class and not N.allowed(r[10],f.class) then return false end
    if f.source and not r[22]:find(f.source,1,true) then return false end
    if f.craft and (r[22]:find("c",1,true) ~= nil) ~= (f.craft=="yes") then return false end
    if q~="" and not contains(r,i,q) then return false end
    return not f.wearable or N.wear(i,r,f.wearable=="check")
end

-- Searches use precomputed sort orders. A new search simply replaces the old job.
function N.query(text,f)
    local q = fold(text:match("^%s*(.-)%s*$"))
    local order = f.sort or "name"
    if order=="name" then order=N.german() and "de" or "en" end
    local ids = N.db.order[order] or N.db.order.id
    if q:match("^%d+$") then ids,q={tonumber(q)},"" end
    local results, cursor = {}, 1
    return function()
        local start = debugprofilestop and debugprofilestop()
        for _=1,900 do
            if cursor>#ids then return results end
            local i = ids[f.reverse and (#ids-cursor+1) or cursor]
            cursor = cursor+1
            local row=N.db.items[i]
            if row and N.matches(i,row,f,q) then results[#results+1]=i end
            if start and cursor%64==0 and debugprofilestop()-start>1.8 then break end
        end
    end
end

function N.toggleFavorite(id)
    local fav = N.char.favorites
    fav[id] = not fav[id] or nil
end

local function fallback(v,id)
    if not v or v=="" then return "#"..tostring(id or "?") end
    return v
end
function N.label(key,id)
    if id==nil then return L("all") end
    local api = C_Item or {}
    if key=="quality" then return fallback(_G["ITEM_QUALITY"..id.."_DESC"],id) end
    if key=="type" then return fallback(N.call(api.GetItemClassInfo,id),id) end
    if key=="slot" then return fallback(N.call(api.GetItemInventorySlotInfo,id),id) end
    if key=="armor" or key=="weapon" then
        return fallback(N.call(api.GetItemSubClassInfo,key=="armor" and 4 or 2,id),id)
    end
    if key=="class" or key=="race" then
        local info = C_CreatureInfo and N.call(key=="class" and C_CreatureInfo.GetClassInfo or C_CreatureInfo.GetRaceInfo,id)
        return fallback(info and (info.className or info.raceName),id)
    end
    return L(id)
end
