local _, N = ...
N.area = "tooltips"
local L, call = N.L, N.call
function N.tooltip(owner,id)
    GameTooltip:SetOwner(owner,"ANCHOR_RIGHT")
    if not (N.call(GameTooltip.SetItemByID,GameTooltip,id)) then
        local row=N.row("i",id)
        if GameTooltip:NumLines()==0 and row then
            GameTooltip:SetText(N.title(row))
            GameTooltip:AddLine(N.summary("i",id),.85,.88,.86,true)
        end
    end
    GameTooltip:Show()
end
-- Only adds a line when item data is already in memory. A tooltip never loads a data pack.
local function extend(tip,data)
    if not N.cfg or not N.enabled("tooltips") or N.combat() or not N.loaded("i") then return end
    if not tip or type(data)~="table" or call(tip.IsForbidden,tip) then return end
    local id=data.id
    if N.secret(id) or type(id)~="number" or not N.peek("i",id) then return end
    local line=N.sourceLine(id)
    if line then tip:AddLine("|cff57dbccNexus|r  "..line,.8,.84,.84,true) end
    if N.cfg.stockTip then
        local held=N.enabled("characters") and N.stock.line(id)
        if held then tip:AddLine("|cff57dbccNexus|r  "..held,.8,.84,.84,true) end
        -- Market prices are looked up once and then kept in memory.
        local price=N.enabled("economy") and N.economy.price(id)
        if price then tip:AddLine("|cff57dbccNexus|r  "..N.money(math.floor(price.v)).."  ·  "..N.economy.priceNote(price),.8,.84,.84,true) end
    end
    -- The rating needs a finished gear plan. It is never worked out for a tooltip.
    if N.enabled("ratings") and N.gear.current then
        local v=N.gear.verdict(id)
        if v and v.gain and v.usable and not v.wearing then tip:AddLine("|cff57dbccNexus|r  "..string.format(L("ratingGain"),v.gain).."  ·  "..v.context.build.name,.8,.84,.84,true) end
    end
end
N.extendTooltip=extend
if TooltipDataProcessor and Enum and Enum.TooltipDataType then
    call(TooltipDataProcessor.AddTooltipPostCall,Enum.TooltipDataType.Item,function(tip,data) N.safe(extend,tip,data) end)
end
