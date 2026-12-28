local _, N = ...
local U = {}
N.ui = U
U.gold={.95,.76,.43}
U.mint={.34,.88,.8}
U.muted={.59,.66,.68}
U.ink={.026,.061,.077}
U.panel={.046,.097,.116}
U.line={.30,.26,.18}
U.active={.055,.255,.255}
U.soft={.078,.155,.172}
U.white={.9,.92,.89}

function U.rect(parent,x,y,w,h,color,layer)
    local t=parent:CreateTexture(nil,layer or "BACKGROUND")
    t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    t:SetSize(w,h)
    t:SetColorTexture(unpack(color))
    return t
end
function U.box(kind,parent,x,y,w,h,color)
    local f=CreateFrame(kind,nil,parent)
    f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    f:SetSize(w,h)
    if color then f.fill=U.rect(f,0,0,w,h,color) end
    return f
end
function U.text(parent,x,y,w,h,font,color,align)
    local t=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    t:SetSize(w,h)
    t:SetJustifyH(align or "LEFT")
    t:SetJustifyV("MIDDLE")
    t:SetWordWrap(false)
    t:SetTextColor(unpack(color or U.white))
    return t
end
function U.image(parent,x,y,size,texture)
    local icon=parent:CreateTexture(nil,"ARTWORK")
    icon:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    icon:SetSize(size,size)
    icon:SetTexture(texture)
    return icon
end
function U.hint(button,fn)
    button:SetScript("OnEnter",function(self)
        local text=fn(self)
        if not text then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(text,1,.85,.58,true)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
function U.itemTip(button)
    button:SetScript("OnEnter",function(self)
        if self.item then N.safe(N.tooltip,self,self.item) end
    end)
    button:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
function U.button(parent,x,y,w,h,fn,align)
    local b=U.box("Button",parent,x,y,w,h,U.soft)
    b.label=U.text(b,6,0,w-12,h,"GameFontHighlight",U.white,align or "CENTER")
    local glow=U.rect(b,0,0,w,h,{.38,.8,.71,.16},"HIGHLIGHT")
    b:SetScript("OnClick",function(self,button)
        if U.popup then U.popup:Hide() end
        if fn then N.safe(fn,self,button) end
    end)
    return b
end
function U.edit(parent,x,y,w,h,numeric,changed)
    local e=U.box("EditBox",parent,x,y,w,h,U.ink)
    e:SetAutoFocus(false)
    e:SetFontObject(GameFontHighlight)
    e:SetTextInsets(7,7,0,0)
    if numeric then e:SetNumeric(true) end
    e:SetMaxLetters(numeric and 3 or 100)
    e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    e:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    e:SetScript("OnEditFocusGained",function() if U.popup then U.popup:Hide() end end)
    e:SetScript("OnTextChanged",function(self,user)
        if user then N.safe(changed,self:GetText()) end
    end)
    return e
end
function U.color(quality)
    local v=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if v then return v.r,v.g,v.b end
    return unpack(U.white)
end

-- Fixed row count, including on narrow screens. Longer menus can be paged or scrolled.
function U.menu(anchor,values,format,choose)
    if not U.popup then
        local p=CreateFrame("Frame",nil,U.root)
        p:SetFrameStrata("FULLSCREEN_DIALOG")
        p:EnableMouse(true)
        p:EnableMouseWheel(true)
        U.rect(p,0,0,246,308,U.line)
        p:SetSize(246,308)
        p.rows={}
        for i=1,10 do
            p.rows[i]=U.button(p,3,3+(i-1)*27,240,26,function(b) p.choose(b.value) end,"LEFT")
        end
        local function page(delta)
            p.start=math.max(1,math.min(math.max(1,#p.values-9),p.start+delta))
            for i,b in ipairs(p.rows) do
                local value=p.values[p.start+i-1]
                b.value=value
                b:SetShown(value~=nil)
                if value~=nil then b.label:SetText(p.format(value)) end
            end
        end
        p.prev=U.button(p,3,275,118,29,function() page(-10) p:Show() end)
        p.next=U.button(p,125,275,118,29,function() page(10) p:Show() end)
        p.prev.label:SetText("<")
        p.next.label:SetText(">")
        p:SetScript("OnMouseWheel",function(_,d) page(-d*3) end)
        p.page=page
        U.popup=p
    end
    local p=U.popup
    p.values,p.format,p.choose,p.start=values,format,choose,1
    p:ClearAllPoints()
    p:SetPoint("TOPLEFT",anchor,"BOTTOMLEFT",0,-2)
    p.page(0)
    p:Show()
end
