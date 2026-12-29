local _, N = ...
N.area = "core"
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
local function reset() N.advisor.reset() N.gear.reset() end
N.module("assistant",{since="0.3.0",start=reset})
N.module("classes",{since="0.3.0",start=reset,stop=reset})
N.module("ratings",{since="0.3.0",start=reset,stop=reset})
N.module("guides",{since="0.3.0",start=reset,stop=reset})
local function stock() N.stock.restore() reset() end
N.module("crafting",{since="0.4.0",start=stock,stop=reset})
N.module("economy",{since="0.4.0",start=function() stock() N.economy.start() end,stop=reset})
N.module("characters",{since="0.4.0",start=stock,stop=reset})

local function refresh()
    if not N.cfg then return end
    N.character()
    N.talents.forget()
    U.refresh()
end
N.on("PLAYER_LOGIN",function()
    if not N.cfg then N.configure() end
    N.adopt()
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

local pages={settings="settings",favorites="favorites",assistant="dashboard",assistent="dashboard",talents="talents",talente="talents",gear="gear",["ausrüstung"]="gear",guides="guides",professions="crafting",berufe="crafting",economy="economy",wirtschaft="economy",characters="characters",charaktere="characters"}
SLASH_FOREVERNEXUS1="/fn"
SLASH_FOREVERNEXUS2="/forevernexus"
SlashCmdList.FOREVERNEXUS=function(text)
    text=(text or ""):match("^%s*(.-)%s*$")
    local command=text:lower()
    if command=="setup" or command=="changelog" then
        if N.combat() then print("Forever Nexus · "..N.L("combat")) return end
        U.setup.dismiss()
        N.safe(command=="setup" and U.setup.open or U.setup.news)
    elseif command=="help" or command=="hilfe" or command=="?" then
        U.settings.tab="support"
        N.safe(U.toggle,"settings")
    elseif pages[command] then N.safe(U.toggle,pages[command])
    elseif text~="" then
        N.safe(U.toggle,"search")
        B.type(text)
        N.safe(B.search)
    else N.safe(U.toggle) end
end
