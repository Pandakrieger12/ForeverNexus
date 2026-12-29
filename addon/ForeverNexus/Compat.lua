local _, N = ...
local call = N.call
-- Optional add-ons. "ready" checks the documented public function, not just whether the folder exists.
-- Fields: folder, use (nil when there is no public interface to call), off (the player has to switch it on, because the
-- interface was never checked with the Forever version), quiet (only listed when installed)
N.addons = {
    {key="tomtom", folder="TomTom", use="waypoint", ready=function() return TomTom and type(TomTom.AddWaypoint)=="function" end},
    {key="polestar", folder="Polestar", use="waypoint", ready=function()
        local api=Polestar and Polestar.Nav and Polestar.Nav.API
        return api and type(api.Navigate)=="function"
    end},
    {key="auctionator", folder="Auctionator", use="price", ready=function()
        local api=Auctionator and Auctionator.API and Auctionator.API.v1
        return api and type(api.GetAuctionPriceByItemID)=="function"
    end},
    -- Public since Questie 12. Everything below Questie.API counts as stable.
    {key="questie", folder="Questie", use="focus", ready=function()
        local api=Questie and Questie.API
        return api and api.isReady==true and type(api.SetFocusQuest)=="function"
    end},
    {key="tsm", folder="TradeSkillMaster", use="price", off=true, ready=function() return TSM_API and type(TSM_API.GetCustomPriceValue)=="function" end},
    {key="atlasloot", folder="AtlasLootClassic"},
    {key="bagnon", folder="Bagnon"},
    {key="atlas", folder="ForeverAtlas", quiet=true},
    {key="buggrabber", folder="!BugGrabber", quiet=true},
    {key="dbm", folder="DBM-Core", quiet=true},
    {key="details", folder="Details", quiet=true},
}
local byKey = {}
for _,a in ipairs(N.addons) do byKey[a.key]=a end

local function api(fn,folder)
    local v=call(C_AddOns and C_AddOns[fn] or _G[fn],folder)
    return v and true or false
end
-- "missing", "disabled" (installed, not loaded), "loaded" (no usable interface), "ready"
function N.addonState(key)
    local a=byKey[key]
    if not a then return "missing" end
    if a.ready and call(a.ready) then return "ready" end
    if api("IsAddOnLoaded",a.folder) then return "loaded" end
    if api("DoesAddOnExist",a.folder) then return "disabled" end
    return "missing"
end
function N.integrationOn(key)
    local v=N.cfg.integrations[key]
    if v==nil then return not (byKey[key] and byKey[key].off) end
    return v
end
function N.integration(key)
    return N.integrationOn(key) and N.addonState(key)=="ready"
end
function N.setIntegration(key,on)
    N.cfg.integrations[key]=on and true or false
    if byKey[key] and byKey[key].use=="price" then N.economy.changed() end
end
-- Highlights a quest of the log in Questie. Answers true when Questie took it. Runs on a click only.
function N.focusQuest(id)
    if not N.integration("questie") then return false end
    local ok,done=pcall(Questie.API.SetFocusQuest,id)
    return ok and done==true
end

-- Auctionator: price of one unit in copper. Age comes from its own scan data when available.
-- With the economy page this line is part of the market section.
N.provider("auctionator",function(id)
    if N.enabled("economy") or not N.integration("auctionator") then return end
    local v1=Auctionator.API.v1
    local price=v1.GetAuctionPriceByItemID("ForeverNexus",id)
    if type(price)~="number" then return end
    local age=type(v1.GetAuctionAgeByItemID)=="function" and v1.GetAuctionAgeByItemID("ForeverNexus",id)
    return "Auctionator  ·  "..N.money(price)..(type(age)=="number" and "  ·  "..string.format(N.L("ageDays"),age) or "")
end)
