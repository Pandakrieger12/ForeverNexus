local _, N = ...
local U,B=N.ui,N.ui.browser
N.module("items",{stop=B.cancel})
local function refresh()
    if not N.cfg then return end
    N.character()
    U.refresh()
end

N.on("PLAYER_LOGIN",function()
    if not N.cfg then N.configure() end
    N.enable("items",N.cfg.items)
    N.character()
    U.minimap()
end)
for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_EQUIPMENT_CHANGED","PLAYER_LEVEL_UP","SKILL_LINES_CHANGED","PLAYER_REGEN_ENABLED"}) do
    N.on(event,refresh)
end
N.on("ITEM_DATA_LOAD_RESULT",function(id,ok)
    if ok and id==B.selected and B.frame and B.frame:IsVisible() then B.select(id,true) end
end)
SLASH_FOREVERNEXUS1="/fn"
SLASH_FOREVERNEXUS2="/forevernexus"
SlashCmdList.FOREVERNEXUS=function(text)
    text=(text or ""):match("^%s*(.-)%s*$")
    if text=="settings" then N.safe(U.toggle,"settings")
    elseif text=="favorites" then N.safe(U.toggle,"favorites")
    elseif text~="" then
        N.safe(U.toggle,"items")
        B.entry:SetText(text)
        B.text=text
        B.labels()
        B.search()
    else N.safe(U.toggle) end
end
