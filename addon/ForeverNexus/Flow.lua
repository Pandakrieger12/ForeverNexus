local _, N = ...
local U, T, L = N.ui, N.theme, N.L
-- Renders a plain list of entries into a scroll area and recycles every widget.
-- Detail pages, settings, the setup assistant and the update overview all describe themselves this way.
-- Entry types: title head text field link buttons toggle choice swatches themes image gap bar input
local Flow = {}
Flow.__index = Flow

function U.flow(parent,x,y,w,h,surface)
    local f=setmetatable({pools={},used={},surface=surface or "panel",open={}},Flow)
    f.scroll=U.scroll(parent,x,y,w,h)
    f.parent=f.scroll.child
    f.width=w-10
    return f
end
function Flow:place(w,h) self.width=w-10 self.scroll:Place(w,h) end

local make = {}
function Flow:take(kind)
    local pool=self.pools[kind] or {}
    self.pools[kind]=pool
    local n=(self.used[kind] or 0)+1
    self.used[kind]=n
    if not pool[n] then pool[n]=make[kind](self) end
    pool[n]:Show()
    return pool[n]
end
local function at(region,flow,x,y)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT",flow.parent,"TOPLEFT",x,-y)
end

function make.text(self)
    local t=U.text(self.parent,0,0,10,10,"body","ink",self.surface)
    t:SetJustifyV("TOP")
    t:SetWordWrap(true)
    t:SetSpacing(3)
    return t
end
function make.rule(self) return U.rect(self.parent,0,0,10,1,"line","ARTWORK",{alpha=.6}) end
function make.link(self)
    local b=U.box("Button",self.parent,0,0,10,22)
    local glow=b:CreateTexture(nil,"HIGHLIGHT")
    glow:SetAllPoints(b)
    T.skin(glow,"fill","accent",nil,{alpha=.16})
    b.glyph=U.glyph(b,1,3,15,"item","accent",self.surface)
    b.image=U.image(b,0,2,18,134400)
    b.shade=b:CreateTexture(nil,"BACKGROUND")
    b.shade:SetAllPoints(b)
    T.skin(b.shade,"fill","active",nil,{alpha=.55})
    b.label=U.text(b,22,0,10,22,"body","ink",self.surface)
    b.right=U.text(b,0,0,10,22,"small","muted",self.surface,"RIGHT")
    b.pin=CreateFrame("Button",nil,b)
    b.pin:SetSize(20,22)
    b.pin:SetPoint("RIGHT",b,"RIGHT",0,0)
    b.pin.glyph=U.glyph(b.pin,2,3,16,"pin","accent",self.surface)
    b:SetScript("OnClick",function(row) if row.go then N.safe(row.go) else N.safe(U.open,row.kind,row.id) end end)
    -- A small button on the right: waypoint, or the entry's own act {icon, tip, run}.
    b.pin:SetScript("OnClick",function() if b.act then N.safe(b.act.run) self:refresh() else N.safe(N.map.go,b.kind,b.id) end end)
    U.hint(b.pin,function() if b.act then return b.act.tip end return L("waypoint"),N.where(b.kind,b.id) end)
    U.recordTip(b)
    return b
end
function make.button(self)
    local b
    b=U.button(self.parent,0,0,10,28,function() if b.run then b.run() end end)
    U.hint(b,function() return b.tip end)
    return b
end
function make.toggle(self)
    local b=U.box("Button",self.parent,0,0,10,30)
    b.box=U.rect(b,0,5,18,18,"soft","ARTWORK")
    b.mark=T.skin(U.image(b,1,6,16,N.media.."check"),"icon","accent")
    b.mark:SetDrawLayer("OVERLAY")
    b.label=U.text(b,28,0,10,28,"body","ink",self.surface)
    b.note=U.text(b,28,26,10,10,"small","muted",self.surface)
    b.note:SetJustifyV("TOP")
    b.note:SetWordWrap(true)
    b:SetScript("OnClick",function() if b.run then N.safe(b.run) end end)
    return b
end
function make.swatch(self)
    local b=CreateFrame("Button",nil,self.parent)
    b:SetSize(34,28)
    b.edge=U.rect(b,0,0,34,28,"line","BACKGROUND")
    b.color=b:CreateTexture(nil,"ARTWORK")
    b.color:SetPoint("TOPLEFT",3,-3)
    b.color:SetPoint("BOTTOMRIGHT",-3,3)
    b:SetScript("OnClick",function() if b.run then N.safe(b.run) end end)
    U.hint(b,function() return b.tip end)
    return b
end
-- Miniature of a theme: window, navigation, list and paper drawn with that theme's own colours.
function make.preview(self)
    local b=CreateFrame("Button",nil,self.parent)
    b:SetSize(134,112)
    b.edge=U.rect(b,0,0,134,112,"line","BACKGROUND")
    b.parts={}
    local function part(kind,role,surface,region) b.parts[#b.parts+1]={region,kind,role,surface} return region end
    local function fill(x,y,w,h,role,layer)
        local t=b:CreateTexture(nil,layer or "BORDER")
        t:SetPoint("TOPLEFT",b,"TOPLEFT",x,-y)
        t:SetSize(w,h)
        return part("fill",role,nil,t)
    end
    fill(2,2,130,86,"bg") fill(4,14,32,72,"side","ARTWORK") fill(6,18,28,8,"active","OVERLAY")
    fill(6,30,28,6,"soft","OVERLAY") fill(6,40,28,6,"soft","OVERLAY")
    fill(39,14,33,72,"soft","ARTWORK") fill(75,14,55,72,"panel","ARTWORK") fill(4,5,20,5,"accent","ARTWORK")
    for i,role in ipairs({"title","ink","muted"}) do
        local t=U.text(b,78,18+(i-1)*17,52,15,i==1 and "strong" or "small",role,"panel")
        t:SetText(({"Nexus","Text","1.60"})[i])
        part("text",role,"panel",t)
    end
    b.name=U.text(b,4,89,126,22,"body","ink","soft","CENTER")
    b.back=U.rect(b,2,89,130,21,"soft","BORDER")
    b:SetScript("OnClick",function() if b.run then N.safe(b.run) end end)
    return b
end
function make.image(self) return U.image(self.parent,0,0,64,N.icon) end

local draw = {}
function draw.gap(_,e,y) return y+(e.size or 10) end
local function paragraph(self,text,y,font,role,indent)
    local t=self:take("text")
    t:SetFontObject(T.font(font))
    T.skin(t,"text",role,self.surface)
    at(t,self,indent or 0,y)
    t:SetWidth(self.width-(indent or 0))
    t:SetHeight(0)
    t:SetText(text)
    return y+t:GetStringHeight()
end
function draw.title(self,e,y) return paragraph(self,e.text,y,"title","title")+6 end
function draw.text(self,e,y) return paragraph(self,e.text,y,e.font or "body",e.role or "ink",e.indent)+(e.after or 4) end
function draw.head(self,e,y)
    if y>0 then y=y+10 end
    y=paragraph(self,e.text,y,"strong","title")+3
    local r=self:take("rule")
    at(r,self,0,y)
    r:SetSize(self.width,1)
    return y+6
end
function draw.field(self,e,y)
    return paragraph(self,T.hex("muted",self.surface)..e.label.."|r   "..tostring(e.value),y,"body","ink")+3
end
function draw.link(self,e,y)
    local b=self:take("link")
    local high=math.floor(N.cfg.font*1.5+4)
    at(b,self,e.indent or 0,y)
    local width=self.width-(e.indent or 0)
    b:SetSize(width,high)
    b.kind,b.id,b.go,b.spell=e.kind,e.id,e.go,e.spell
    local row=e.kind and N.row(e.kind,e.id)
    local picture=e.image or N.picture(e.kind,row)
    b.shade:SetShown(e.active==true)
    b.image:SetShown(picture and true or false)
    b.glyph:SetShown(not picture)
    if picture then b.image:SetTexture(picture) else b.glyph:SetTexture(N.media..(type(e.icon)=="string" and e.icon or N.kindIcon[e.kind] or "item")) end
    b.label:SetText(e.text or row and N.title(row) or "#"..tostring(e.id))
    if e.kind=="i" and row then b.label:SetTextColor(T.quality(row[3],self.surface))
    else T.role(b.label,e.role or "ink") end
    local pin=e.pin~=false and e.kind and (e.kind=="n" or e.kind=="o" or e.kind=="q" or e.kind=="d") and N.enabled("map") and N.place(e.kind,e.id)~=nil
    b.act=e.act
    pin=e.act~=nil or pin
    b.pin.glyph:SetTexture(N.media..(e.act and e.act.icon or "pin"))
    b.pin:SetShown(pin and true or false)
    b.right:SetText(e.right or "")
    local side=e.right and math.min(width*.55,b.right:GetStringWidth()+6) or 0
    local edge=pin and 22 or 2
    b.right:SetWidth(math.max(1,side))
    b.right:ClearAllPoints()
    b.right:SetPoint("TOPRIGHT",b,"TOPRIGHT",-edge,0)
    local room=math.max(40,width-24-side-edge-6)
    -- Long names continue on a second line instead of being cut.
    local long=b.label:GetUnboundedStringWidth()>room
    if long then high=math.floor(N.cfg.font*2.6+5) end
    b.label:SetWordWrap(long)
    b.label:SetSize(room,high)
    b.right:SetHeight(high)
    b.pin:SetHeight(high)
    b:SetHeight(high)
    y=y+high
    if e.note then y=paragraph(self,e.note,y,"small","muted",(e.indent or 0)+22)+3 end
    return y
end
function draw.buttons(self,e,y)
    local x,high=0,28
    for _,v in ipairs(e.list) do
        local b=self:take("button")
        b.label:SetText(v.label)
        local w=math.min(self.width,v.width or b.label:GetUnboundedStringWidth()+22)
        if x>0 and x+w>self.width then x,y=0,y+high+5 end
        at(b,self,x,y)
        b:SetSize(w,high)
        b.tip=v.tip
        U.state(b,v.active,v.enabled~=false)
        b.run=function() v.run() if e.refresh~=false then self:refresh() end end
        x=x+w+5
    end
    return y+high+(e.after or 6)
end
function draw.choice(self,e,y)
    if e.label then y=paragraph(self,e.label,y,"body","muted")+3 end
    local list={}
    for _,v in ipairs(e.options) do
        list[#list+1]={label=v[2],active=v[1]==e.value,tip=v[3],enabled=v.enabled,run=function() e.set(v[1]) end}
    end
    y=draw.buttons(self,{list=list,after=e.note and 2 or 8},y)
    if e.note then y=paragraph(self,e.note,y,"small","muted")+8 end
    return y
end
function draw.toggle(self,e,y)
    local b=self:take("toggle")
    local width=self.width
    at(b,self,0,y)
    b.label:SetWidth(width-30)
    b.label:SetText(e.label)
    T.role(b.label,e.enabled==false and "muted" or "ink")
    b.mark:SetShown(e.value and true or false)
    b:SetEnabled(e.enabled~=false)
    b:SetAlpha(e.enabled==false and .6 or 1)
    b.note:SetShown(e.note~=nil)
    local high=28
    if e.note then
        b.note:SetWidth(width-30)
        b.note:SetHeight(0)
        b.note:SetText(e.note)
        high=28+b.note:GetStringHeight()
    end
    b:SetSize(width,high)
    b.run=function() e.set(not e.value) self:refresh() end
    return y+high+4
end
function draw.swatches(self,e,y)
    if e.label then y=paragraph(self,e.label,y,"body","muted")+3 end
    for i,key in ipairs(e.options) do
        local b=self:take("swatch")
        at(b,self,(i-1)*39,y)
        local c=e.color(key)
        b.color:SetColorTexture(c[1],c[2],c[3],1)
        T.role(b.edge,key==e.value and "ink" or "bg")
        b.tip=e.name(key)
        b.run=function() e.set(key) self:refresh() end
    end
    return y+36
end
function draw.themes(self,e,y)
    local x=0
    for _,key in ipairs(T.order) do
        if x>0 and x+134>self.width then x,y=0,y+120 end
        local b=self:take("preview")
        at(b,self,x,y)
        for _,p in ipairs(b.parts) do T.skin(p[1],p[2],p[3],p[4],{preview=key}) end
        b.name:SetText(L("theme_"..key))
        T.role(b.back,key==N.cfg.theme and "active" or "soft")
        T.role(b.edge,key==N.cfg.theme and "accent" or "line")
        b.run=function() T.set("theme",key) self:refresh() end
        x=x+142
    end
    return y+120
end
function draw.image(self,e,y)
    local t=self:take("image")
    at(t,self,0,y)
    t:SetSize(e.size or 64,e.size or 64)
    return y+(e.size or 64)+10
end

-- Progress: label, value from 0 to 1, text on the right
function make.bar(self)
    local b=CreateFrame("Frame",nil,self.parent)
    b.label=U.text(b,0,0,10,18,"small","muted",self.surface)
    b.right=U.text(b,0,0,10,18,"small","ink",self.surface,"RIGHT")
    b.rail=U.rect(b,0,20,10,6,"soft","ARTWORK")
    b.fill=U.rect(b,0,20,10,6,"accent","OVERLAY")
    return b
end
function draw.bar(self,e,y)
    local b=self:take("bar")
    at(b,self,0,y)
    b:SetSize(self.width,30)
    b.label:SetWidth(self.width*.6)
    b.label:SetText(e.label)
    b.right:ClearAllPoints()
    b.right:SetPoint("TOPRIGHT",b,"TOPRIGHT",0,0)
    b.right:SetWidth(self.width*.4)
    b.right:SetText(e.text or "")
    b.rail:SetWidth(self.width)
    local share=math.max(0,math.min(1,e.value or 0))
    b.fill:SetShown(share>0)
    b.fill:SetWidth(math.max(1,self.width*share))
    return y+34
end
-- One line of text. set receives every change, commit the finished text, copy selects everything on click.
function make.input(self)
    local e
    e=U.edit(self.parent,0,0,10,28,false,function(text)
        e.dirty=true
        if e.typed then e.typed(text) end
    end)
    e:SetScript("OnEditFocusLost",function() if not e.redraw then self:commit(e) end end)
    -- A finished text is only there to be copied.
    e:SetScript("OnEditFocusGained",function() if U.popup then U.popup:Hide() end if e.copy then e:HighlightText() end end)
    return e
end
-- Several lines to copy. The field is as high as its text, the pane around it scrolls.
function make.area(self)
    local e=make.input(self)
    e:SetMultiLine(true)
    e:SetFontObject(T.font("small"))
    e:SetTextInsets(8,8,6,6)
    e:SetMaxLetters(0)
    e:SetScript("OnEnterPressed",nil)
    return e
end
function draw.area(self,e,y)
    local b=self:take("area")
    at(b,self,0,y)
    local lines=0
    for line in ((e.value or "").."\n"):gmatch("(.-)\n") do lines=lines+math.max(1,math.ceil(#line*N.cfg.font*.55/(self.width-16))) end
    b:SetSize(self.width,lines*(N.cfg.font+3)+16)
    if b:GetText()~=(e.value or "") then b:SetText(e.value or "") end
    b.copy=true
    return y+lines*(N.cfg.font+3)+22
end
function draw.input(self,e,y)
    if e.label then y=paragraph(self,e.label,y,"small","muted")+2 end
    if e.area then return draw.area(self,e,y) end
    local b=self:take("input")
    b.name=(e.label or "").."\n"..tostring(e.key or "")
    at(b,self,0,y)
    b:SetSize(self.width,28)
    if b:GetText()~=(e.value or "") then b:SetText(e.value or "") end
    b:SetMaxLetters(e.copy and 0 or 200)
    b.typed,b.copy,b.commit=e.set,e.copy,e.commit
    return y+34
end

-- Hands a finished text over. Later, because taking it may redraw the list that is still being built.
function Flow:commit(e)
    local commit,text=e.commit,e:GetText()
    if e.dirty and commit then N.soon("commit",0,function() N.safe(commit,text) self:refresh() end) end
    e.dirty=nil
end
function Flow:refresh() if self.source then self:show(self.source,true) end end
-- source: function returning entries. keep: stay at the current scroll position.
function Flow:show(source,keep)
    self.source=source
    -- Events redraw the list at any time. Whoever is typing keeps text, cursor and focus.
    local typing,text,cursor,name
    for i=1,self.used.input or 0 do
        local b=self.pools.input[i]
        if b:HasFocus() then typing,text,cursor,name=b,b:GetText(),b:GetCursorPosition(),b.name end
    end
    if typing then
        typing.redraw=true
        typing.kept={commit=typing.commit,dirty=typing.dirty,GetText=function() return text end}
    end
    for kind,pool in pairs(self.pools) do
        for i=1,self.used[kind] or 0 do pool[i]:Hide() end
        self.used[kind]=0
    end
    local ok,entries=pcall(source)
    if not ok then N.debug(entries,true) entries={{t="text",text=L("failed")}} end
    local y=0
    for _,e in ipairs(entries) do y=draw[e.t](self,e,y) end
    if typing then
        if typing:IsShown() and typing.name==name then
            if typing.commit and typing.dirty then typing:SetText(text) end
            typing:SetFocus()
            if not typing.copy then typing:SetCursorPosition(cursor) end
        else
            -- The list shows something else now, the text still belongs to the old entry.
            typing.dirty=nil
            typing:ClearFocus()
            self:commit(typing.kept)
        end
        typing.redraw,typing.kept=nil,nil
    end
    self.scroll:Content(y+8)
    if not keep then self.scroll:To(0) end
    self.entries=entries
end
