local _, N = ...
local U, T = {}, N.theme
N.ui = U

function U.rect(parent,x,y,w,h,role,layer,options)
    local t=parent:CreateTexture(nil,layer or "BACKGROUND")
    t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    t:SetSize(w,h)
    return T.skin(t,"fill",role,nil,options)
end
function U.box(kind,parent,x,y,w,h,role,options)
    local f=CreateFrame(kind,nil,parent)
    f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    f:SetSize(w,h)
    if role then
        f.fill=f:CreateTexture(nil,"BACKGROUND")
        f.fill:SetAllPoints(f)
        T.skin(f.fill,"fill",role,nil,options)
    end
    return f
end
function U.text(parent,x,y,w,h,font,role,surface,align)
    local t=parent:CreateFontString(nil,"OVERLAY")
    t:SetFontObject(T.font(font or "body"))
    t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    t:SetSize(w,h)
    t:SetJustifyH(align or "LEFT")
    t:SetJustifyV("MIDDLE")
    t:SetWordWrap(false)
    return T.skin(t,"text",role or "ink",surface)
end
function U.image(parent,x,y,size,texture)
    local icon=parent:CreateTexture(nil,"ARTWORK")
    icon:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    icon:SetSize(size,size)
    icon:SetTexture(texture)
    return icon
end
function U.glyph(parent,x,y,size,name,role,surface)
    return T.skin(U.image(parent,x,y,size,N.media..name),"icon",role or "ink",surface)
end
function U.hint(button,fn)
    button:SetScript("OnEnter",function(self)
        local text,sub=fn(self)
        if not text then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(text,1,.85,.58,1,true)
        if sub then GameTooltip:AddLine(sub,.85,.88,.86,true) end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
-- Items use the game's tooltip, everything else shows a short summary.
function U.recordTip(button)
    button:SetScript("OnEnter",function(self)
        if self.spell then N.safe(N.spellTip,self.spell,self) return end
        if not self.id then return end
        if self.kind=="i" then N.safe(N.tooltip,self,self.id) return end
        local row=N.row(self.kind,self.id)
        if not row then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(N.title(row),1,.85,.58,1,true)
        local sub=N.summary(self.kind,self.id)
        if sub then GameTooltip:AddLine(sub,.85,.88,.86,true) end
        local place=self.kind~="z" and N.where(self.kind,self.id)
        if place then GameTooltip:AddLine(place,.6,.68,.7) end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
function U.button(parent,x,y,w,h,fn,align,glyph)
    local b=U.box("Button",parent,x,y,w,h,"soft")
    b.label=U.text(b,8,0,w-16,h,"body","ink","soft",align or "CENTER")
    b.label:ClearAllPoints()
    b.label:SetPoint("TOPLEFT",b,"TOPLEFT",8,0)
    b.label:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-8,0)
    local glow=b:CreateTexture(nil,"HIGHLIGHT")
    glow:SetAllPoints(b)
    T.skin(glow,"fill","accent",nil,{alpha=.16})
    if glyph then b.glyph=U.glyph(b,(w-18)/2,(h-18)/2,18,glyph,"ink","soft") end
    b:SetScript("OnClick",function(self,button)
        -- A second click on the same button only closes its menu.
        U.closed=U.popup and U.popup:IsShown() and U.popup.anchor or nil
        if U.popup then U.popup:Hide() end
        if fn then N.safe(fn,self,button) end
    end)
    return b
end
-- Fixed buttons: a label that does not fit at large font sizes uses the small font and the padding.
local fitted={}
local function fit(b)
    local label,font=b.label,T.font("body")
    label:SetFontObject(font)
    local tight=(label:GetUnboundedStringWidth() or 0)>b:GetWidth()-b.inset-8
    if tight then label:SetFontObject(T.font("small")) end
    label:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",tight and -3 or -8,0)
end
function U.fit(b,text,inset)
    if not fitted[b] then fitted[b]=true b.inset=inset or 8 end
    b.label:SetText(text)
    fit(b)
end
T.listeners[#T.listeners+1]=function() for b in pairs(fitted) do fit(b) end end
function U.state(button,active,enabled)
    T.role(button.fill,active and "active" or "soft")
    if enabled~=nil then
        button:SetEnabled(enabled)
        button:SetAlpha(enabled and 1 or .4)
    end
end
function U.edit(parent,x,y,w,h,numeric,changed)
    local e=U.box("EditBox",parent,x,y,w,h,"soft")
    e:SetAutoFocus(false)
    e:SetFontObject(T.font("body"))
    T.skin(e,"text","ink","soft")
    e:SetTextInsets(8,8,0,0)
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

-- One shared menu with twelve reusable rows. Longer lists scroll.
local ROWS=12
function U.menu(anchor,values,format,choose,current)
    local p=U.popup
    if U.closed==anchor or #values==0 then U.closed=nil return end
    if not p then
        p=CreateFrame("Frame",nil,UIParent)
        U.popup=p
        p:SetFrameStrata("FULLSCREEN_DIALOG")
        p:SetClampedToScreen(true)
        p:EnableMouse(true)
        p:EnableMouseWheel(true)
        p.fill=p:CreateTexture(nil,"BACKGROUND")
        p.fill:SetAllPoints(p)
        T.skin(p.fill,"fill","line")
        p.rows={}
        for i=1,ROWS do p.rows[i]=U.button(p,2,2+(i-1)*25,246,24,function(b) p.choose(b.value) end,"LEFT") end
        p.more=U.text(p,8,2+ROWS*25,232,20,"small","ink","soft","CENTER")
        p.page=function(delta)
            p.start=math.max(1,math.min(math.max(1,#p.values-ROWS+1),p.start+delta))
            for i,b in ipairs(p.rows) do
                local value=p.values[p.start+i-1]
                b.value=value
                b:SetShown(value~=nil)
                if value~=nil then
                    b.label:SetText(p.format(value))
                    U.state(b,value==p.current)
                end
            end
            local long=#p.values>ROWS
            p.more:SetShown(long)
            if long then p.more:SetText(p.start.."–"..math.min(#p.values,p.start+ROWS-1).." / "..#p.values) end
            p:SetSize(250,3+math.min(ROWS,#p.values)*25+(long and 20 or 0))
        end
        p:SetScript("OnMouseWheel",function(_,d) p.page(-d*3) end)
        -- A click anywhere else closes the menu. Its own button decides for itself.
        p:SetScript("OnEvent",function()
            if not p:IsMouseOver() and not (p.anchor and p.anchor:IsMouseOver()) then p:Hide() end
        end)
        p:SetScript("OnShow",function() pcall(p.RegisterEvent,p,"GLOBAL_MOUSE_DOWN") end)
        p:SetScript("OnHide",function() pcall(p.UnregisterEvent,p,"GLOBAL_MOUSE_DOWN") end)
        p:Hide()
    end
    p:SetScale(U.root and U.root:GetScale() or 1)
    p.values,p.format,p.choose,p.start,p.current,p.anchor=values,format,choose,1,current,anchor
    p:ClearAllPoints()
    p:SetPoint("TOPLEFT",anchor,"BOTTOMLEFT",0,-2)
    p.page(0)
    p:Show()
    p:Raise()
end

-- Vertical scroll area with a slim draggable bar.
function U.scroll(parent,x,y,w,h)
    local s=U.box("ScrollFrame",parent,x,y,w-10,h)
    local child=CreateFrame("Frame",nil,s)
    child:SetSize(w-10,h)
    s:SetScrollChild(child)
    s:EnableMouseWheel(true)
    local track=U.box("Button",parent,x+w-6,y,6,h)
    local rail=track:CreateTexture(nil,"BACKGROUND")
    rail:SetAllPoints(track)
    T.skin(rail,"fill","line",nil,{alpha=.35})
    local thumb=track:CreateTexture(nil,"ARTWORK")
    thumb:SetSize(6,40)
    T.skin(thumb,"fill","accent",nil,{alpha=.8})
    local view=h
    local function update()
        local range=math.max(0,(s.total or view)-view)
        s.range=range
        local at=math.min(range,math.max(0,s:GetVerticalScroll()))
        s:SetVerticalScroll(at)
        track:SetShown(range>0)
        if range>0 then
            local size=math.max(24,view*view/s.total)
            thumb:SetHeight(size)
            thumb:ClearAllPoints()
            thumb:SetPoint("TOP",track,"TOP",0,-(view-size)*at/range)
        end
    end
    function s:Place(width,height)
        view=height
        self:SetSize(width-10,height)
        child:SetWidth(width-10)
        track:ClearAllPoints()
        track:SetPoint("TOPLEFT",self,"TOPRIGHT",4,0)
        track:SetSize(6,height)
        update()
    end
    function s:Content(total) self.total=total child:SetHeight(math.max(view,total)) update() end
    function s:To(value) self:SetVerticalScroll(value) update() end
    s:SetScript("OnMouseWheel",function(self,d) self:To(self:GetVerticalScroll()-d*60) end)
    track:SetScript("OnMouseDown",function(self)
        self:SetScript("OnUpdate",function()
            local _,cy=GetCursorPosition()
            local top=self:GetTop()
            if not top or IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then self:SetScript("OnUpdate",nil) return end
            s:To((top-cy/self:GetEffectiveScale())/view*(s.range+view)-view/2)
        end)
    end)
    track:SetScript("OnMouseUp",function(self) self:SetScript("OnUpdate",nil) end)
    track:SetScript("OnHide",function(self) self:SetScript("OnUpdate",nil) end)
    s.child=child
    update()
    return s
end
