-- Draws the simulated interface as HTML: lua tests/preview.lua <scene> <theme> <language> > file.html
arg={"dump",unpack(arg)}
local function print(s) io.write(s,"\n") end
local X=dofile("tests/client.lua")
local W,N=X.W,X.N
local scene,theme,language=arg[2],arg[3] or "modern",arg[4] or "deDE"
local L,U,B
if scene:find("^setup") then
    X.start(N) L,U=N.L,N.ui
    N.cfg.language=language N.theme.set("theme",theme)
    local D=U.setup
    D.index=tonumber(scene:match("%d+")) or 1 D.render()
else
    L,U,B=X.ready()
    N.cfg.language=language N.theme.set("theme",theme)
    if scene=="news" then U.setup.news("0.1.0-alpha")
    elseif scene=="character" then U.setup.character()
    else
        -- A half built warrior gives the assistant, the planner and the gear page something to say.
        X.be(1,34,{},{[1]="item:4322",[3]="item:7718",[5]="item:2870",[16]="item:7717",[7]="item:7715",[11]="item:1449"})
        local build=N.talents.get("b101")
        local points={}
        for i,step in ipairs(N.talents.path(build,nil)) do if i<=23 then points[step.id]=step.rank end end
        W.talents=points N.talents.forget()
        N.char.play.goals={dungeons=true}
        W.quests.ready[783]=true
        X.slash("") X.drain()
        local page,kind,id=scene:match("^(%w+):?(%l?)(%d*)$")
        if page=="settings" then U.show(page) U.settings.show(({"general","design","modules","map","addons","profile","system"})[tonumber(id) or 1])
        else
            if page=="compact" then N.cfg.compact,page=true,"items" end
            U.show(page) X.drain()
            if page=="gear" and id~="" then U.gear.select(U.gear.key=="head" and ({"head","main","set","wish"})[tonumber(id)])
            elseif page=="talents" and id~="" then U.planner.open("b"..id) if kind=="e" then U.planner.newButton:Click() end
            elseif id~="" then U.open(kind,tonumber(id)) end
            X.drain()
        end
    end
end
local layers={BACKGROUND=0,BORDER=1,ARTWORK=2,OVERLAY=3,HIGHLIGHT=4}
local function depth(f) local n=0 while f do n=n+1 f=f.parent end return n end
local function rgba(c,a) return string.format("rgba(%d,%d,%d,%.2f)",c[1]*255,c[2]*255,c[3]*255,(c[4] or 1)*(a or 1)) end
local function esc(s) return (s:gsub("&","&amp;"):gsub("<","&lt;"):gsub("||","\1"):gsub("|cff(%x%x%x%x%x%x)(.-)|r",'<span style="color:#%1">%2</span>'):gsub("\1","|"):gsub("\n","<br>")) end
print('<!doctype html><html><head><meta charset="utf-8"><style>.i img{width:100%;height:100%}</style></head><body style="margin:0;background:#3a4a3a;width:1280px;height:768px;position:relative;overflow:hidden;font-family:Arial,sans-serif">')
local list={}
for i,f in ipairs(W.frames) do
    if (f.kind=="Texture" or f.kind=="FontString") and f:IsVisible() and f.layer~="HIGHLIGHT" and f.parent~=UIParent and f.parent~=Minimap and next(f.points) then
        list[#list+1]={f,depth(f.parent)*10+layers[f.layer],i}
    end
end
table.sort(list,function(a,b) if a[2]~=b[2] then return a[2]<b[2] end return a[3]<b[3] end)
for _,v in ipairs(list) do
    local f=v[1]
    local ok,l,t,w,h=pcall(f.rect,f)
    if ok and w>0 and h>0 then
        local clip=""
        local alpha=1
        local p=f
        while p do
            alpha=alpha*(p.alpha or 1)
            if p.scrollOwner then
                local a,b,c,d=p.scrollOwner:rect()
                clip=string.format("clip-path:inset(%dpx %dpx %dpx %dpx);",math.max(0,b-t),math.max(0,l+w-a-c),math.max(0,t+h-b-d),math.max(0,a-l))
                if t>b+d or t+h<b then alpha=0 end
            end
            p=p.parent
        end
        local css=string.format("position:absolute;left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx;opacity:%.2f;%s",l,t,w,h,alpha,clip)
        if f.kind=="Texture" then
            if f.color then print('<div style="'..css..'background:'..rgba(f.color)..'"></div>')
            elseif type(f.texture)=="number" then print('<div style="'..css..'background:linear-gradient(135deg,#775,#334)"></div>')
            elseif f.texture then
                local name=f.texture:match("([^\\]+)$")
                if name=="Icon" then print('<img src="'..(os.getenv("PNG") or ".")..'/Icon.png" style="'..css..'">')
                else local c=f.vertex or {1,1,1} print('<div style="'..css..'background:'..rgba(c)..';-webkit-mask:url('..(os.getenv("PNG") or ".")..'/'..name..'.png) center/100% 100%"></div>') end
            end
        elseif f.text and f.text~="" then
            local ink=f.ink or {1,1,1}
            local pt=f.font.pt
            print('<div style="'..css..'display:flex;align-items:'..(f.jv=="TOP" and "flex-start" or "center")..';justify-content:'..(({RIGHT="flex-end",CENTER="center"})[f.jh] or "flex-start")
                ..';color:'..rgba(ink)..';font-size:'..pt..'px;line-height:'..(pt*1.2+(f.spacing or 0))..'px;'..(f.wrap==false and "white-space:nowrap;overflow:hidden;" or "")
                ..(f.font.file:find("MORPH") and "font-family:serif;" or "")..'"><span>'..esc(f.text)..'</span></div>')
        end
    end
end
print("</body></html>")
