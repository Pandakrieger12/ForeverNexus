local _, N = ...
local call = N.call
N.player = {gear={}, skills={}, stats={}, professions={}}
N.slots = {
    [1]={1},[2]={2},[3]={3},[4]={4},[5]={5},[6]={6},[7]={7},[8]={8},[9]={9},[10]={10},
    [11]={11,12},[12]={13,14},[13]={16,17},[14]={17},[15]={18},[16]={15},[17]={16,17},
    [19]={19},[20]={5},[21]={16},[22]={17},[23]={17},[25]={18},[26]={18},[28]={18}
}

function N.character()
    if N.combat() then return end
    local p = {gear={},skills={},caps={},stats={},professions={}}
    p.name, p.realm = call(UnitName,"player"), call(GetRealmName)
    p.faction, p.level = call(UnitFactionGroup,"player"), call(UnitLevel,"player")
    p.side = p.faction=="Alliance" and 1 or p.faction=="Horde" and 2 or nil
    p.class, p.token, p.classID = call(UnitClass,"player")
    p.race, p.raceToken, p.raceID = call(UnitRace,"player")
    for slot=1,19 do
        p.gear[slot] = call(GetInventoryItemLink,"player",slot) or call(GetInventoryItemID,"player",slot)
    end
    for i=1,5 do
        local _, value = call(UnitStat,"player",i)
        if not N.secret(value) and type(value)=="number" then p.stats[i]=value end
    end
    local _,armor = call(UnitArmor,"player")
    if not N.secret(armor) and type(armor)=="number" then p.armor=armor end
    if C_SkillInfo then
        for i=1,call(C_SkillInfo.GetNumSkillLines) or 0 do
            local line=call(C_SkillInfo.GetSkillLineInfo,i)
            if line and not line.isHeader and line.skillID then p.skills[line.skillID]=line.rank end
        end
    end
    local prof = {call(GetProfessions)}
    for i=1,6 do
        if prof[i] then
            local title,_,rank,cap,_,_,line = call(GetProfessionInfo,prof[i])
            if title then
                table.insert(p.professions,title.." "..(rank or "?"))
                if line then p.skills[line],p.caps[line] = rank,cap end
            end
        end
    end
    N.player = p
    N.debug("Character refreshed")
end

function N.allowed(mask, id)
    if not id or not mask or mask==0 then return nil end
    if mask == -1 then return true end
    if id > 32 then return nil end
    return math.floor(mask / 2^(id-1)) % 2 == 1
end

function N.wear(i,r,confirmed)
    local p = N.player
    if not N.slots[r[8]] or not p.level or (r[4] and r[4]>p.level)
        or N.allowed(r[10],p.classID)==false or N.allowed(r[11],p.raceID)==false then return false end
    if p.skills[r[12]] and p.skills[r[12]] < (r[13] or 0) then return false end
    if not confirmed then return true end
    if not (C_Item and C_PlayerInfo and call(C_Item.IsItemDataCachedByID,i)) then return false end
    return call(C_Item.IsEquippableItem,i) and call(C_PlayerInfo.CanUseItem,i) == true
end
