local _, N = ...
N.area = "quests"
local call = N.call

-- Quest state comes straight from the client. nil means the client gave no answer.
function N.questState(id)
    local api = C_QuestLog
    if not api then return end
    if call(api.IsOnQuest,id) then
        return call(api.IsComplete,id) and "ready" or "active"
    end
    local done = call(api.IsQuestFlaggedCompleted,id)
    if done then return "done" end
    if done==nil then return end
    return "open"
end

-- Can the current character take this quest? Returns true, or false plus the reason, or nil when unknown.
function N.questBlock(id)
    local row, rel = N.row("q",id), N.rel("q",id)
    if not row then return end
    local p = N.player
    if row[5] and p.side and row[5]~=p.side then return false,"faction" end
    if row[6] and N.allowed(row[6],p.raceID)==false then return false,"race" end
    if row[7] and N.allowed(row[7],p.classID)==false then return false,"class" end
    if row[4] and p.level and p.level<row[4] then return false,"level" end
    if row[14] and p.skills[row[14]] and p.skills[row[14]]<(row[15] or 0) then return false,"skill" end
    if rel.all then
        for _,_,q in N.links(rel.all) do
            -- A quest that is only in the log does not count yet.
            local s=N.questState(q)
            if s and s~="done" then return false,"before" end
        end
    end
    if rel.any then
        local met, unknown
        for _,_,q in N.links(rel.any) do
            local s=N.questState(q)
            met = met or s=="done"
            unknown = unknown or s==nil
        end
        if not met and not unknown then return false,"before" end
    end
    return true
end

-- Learned recipes: the profession window answers completely, the spell book only for single spells.
function N.recipeKnown(id)
    -- A given up profession takes its recipes along. The notes stay, in case the client only lacks the skill list.
    local row, skills = N.row("r",id), N.player.skills
    local gone = row and next(skills)~=nil and skills[row[3]]==nil
    if N.char.recipes[id] and not gone then return true end
    local info = C_TradeSkillUI and call(C_TradeSkillUI.GetRecipeInfo,id)
    local learned = type(info)=="table" and N.is("boolean",info.learned)
    if type(learned)=="boolean" and type(info)=="table" then
        if learned then N.char.recipes[id]=true end
        return learned
    end
    if C_SpellBook and call(C_SpellBook.IsSpellKnown,id) then return true end
end

local function scan()
    local api = C_TradeSkillUI
    if not api or N.combat() then return end
    if call(api.IsTradeSkillLinked) or call(api.IsTradeSkillGuild) or call(api.IsNPCCrafting) then return end
    local ids = call(api.GetAllRecipeIDs)
    if type(ids)~="table" then return end
    for _,id in ipairs(ids) do
        local info = call(api.GetRecipeInfo,id)
        if type(info)=="table" and N.is("boolean",info.learned)~=nil then
            N.char.recipes[id] = info.learned or nil
        end
    end
end
N.on("TRADE_SKILL_LIST_UPDATE",function() N.soon("recipes",.5,scan) end)
for _,event in ipairs({"QUEST_ACCEPTED","QUEST_REMOVED","QUEST_TURNED_IN"}) do
    N.on(event,function() N.soon("quests",.4,function()
        N.ui.refresh()
        N.map.refresh()
    end) end)
end
