local _, N = ...
local U, B = N.ui, N.ui.browser
-- Functions people can switch. The list fills settings, setup assistant and update overview.
N.module("items",{since="0.1.0"})
N.module("npcs",{since="0.2.0",start=function() N.map.refresh() end,stop=function() N.map.refresh() end})
N.module("quests",{since="0.2.0"})
N.module("dungeons",{since="0.2.0"})
N.module("recipes",{since="0.2.0"})
N.module("map",{since="0.2.0",start=function() N.map.start() N.map.refresh() end,stop=function() N.map.refresh() end})
N.module("tooltips",{since="0.2.0"})
N.module("compare",{since="0.1.0"})
N.module("notify",{since="0.2.0"})
N.module("classes",{planned=true})
N.module("ratings",{planned=true})
N.module("guides",{planned=true})
N.module("economy",{planned=true})
N.module("characters",{planned=true})

local function refresh()
    if not N.cfg then return end
    N.character()
    U.refresh()
end
N.on("PLAYER_LOGIN",function()
    if not N.cfg then N.configure() end
    N.profile()
    N.character()
    if not N.readOnly then N.remember() end
    N.applyModules()
    U.minimap()
end)
N.on("PLAYER_ENTERING_WORLD",function()
    refresh()
    N.soon("popup",2,U.setup.start)
end)
for _,event in ipairs({"PLAYER_EQUIPMENT_CHANGED","PLAYER_LEVEL_UP","SKILL_LINES_CHANGED","PLAYER_REGEN_ENABLED"}) do
    N.on(event,function() N.soon("character",.3,refresh) end)
end
N.on("ITEM_DATA_LOAD_RESULT",function(id,ok)
    if ok and B.kind=="i" and id==B.id and B.frame and B.frame:IsVisible() then B.show(true) end
end)

SLASH_FOREVERNEXUS1="/fn"
SLASH_FOREVERNEXUS2="/forevernexus"
SlashCmdList.FOREVERNEXUS=function(text)
    text=(text or ""):match("^%s*(.-)%s*$")
    local command=text:lower()
    if command=="setup" or command=="changelog" then
        if N.combat() then print("Forever Nexus · "..N.L("combat")) return end
        U.setup.dismiss()
        N.safe(command=="setup" and U.setup.open or U.setup.news)
    elseif command=="settings" or command=="favorites" then N.safe(U.toggle,command)
    elseif text~="" then
        N.safe(U.toggle,"search")
        B.type(text)
        N.safe(B.search)
    else N.safe(U.toggle) end
end
