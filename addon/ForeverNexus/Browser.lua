local _, N = ...
local U, T, L = N.ui, N.theme, N.L
-- One list, one filter bar and one detail pane serve every category.
local B = {rows={},filters={},ranges={},results={},offset=0,text=""}
U.browser = B
local W, H, LIST = 910, 605, 489
local every = N.kindList
local function sells(_,r,l) return l.sells~=nil or r[10]~=nil and r[10]:find("v",1,true)~=nil end
U.pageOrder = {"dashboard","talents","gear","crafting","economy","characters","guides","search","items","npcs","vendors","quests","dungeons","recipes","classes","map","favorites"}
U.pages = {
    search={kinds=every,filters={"mixed"},spans={},sorts={"name","id"},icon="search"},
    items={kinds={"i"},filters={"type","quality","slot","armor","weapon","class","source","craft","wearable"},spans={"level","ilvl"},
        sorts={"name","id","level","ilvl","quality","sell"},icon="item",module="items"},
    npcs={kinds={"n"},filters={"zone","role","rank","ctype","side","evidence"},spans={"level"},sorts={"name","id","max","rank"},icon="npc",module="npcs"},
    vendors={kinds={"n"},base=sells,filters={"zone","side","stock"},spans={"level"},sorts={"name","id"},icon="vendor",module="npcs"},
    quests={kinds={"q"},filters={"qzone","qside","qclass","status","kindof","category","qevidence"},spans={"level"},
        sorts={"name","id","level","min"},icon="quest",module="quests"},
    dungeons={kinds={"d"},filters={"size","dslot","dquality"},spans={"level"},sort="min",sorts={"min","name"},icon="dungeon",module="dungeons"},
    recipes={kinds={"r"},filters={"skill","known","taught"},spans={"rank"},sorts={"name","id","learn","skill"},icon="recipe",module="recipes"},
    classes={kinds={"b","t","a"},filters={"gclass","tree","form","learn"},spans={"level"},sorts={"name","id"},icon="star",module="classes",
        reset=function() return {gclass=N.player.classID} end},
    guides={kinds={"g"},filters={"group","gclass"},spans={},sorts={"id","name"},sort="id",icon="quest",module="guides"},
    map={kinds={"z"},filters={"continent"},spans={"level"},sorts={"name","low"},icon="map",module="map"},
    favorites={kinds=every,filters={"mixed"},spans={},sorts={"name"},icon="star"},
}
-- Pages with their own layout register here: {frame=, show=function(keep), refresh=, icon=, module=}
U.views = {}
function U.available(page)
    local p=U.pages[page] or U.views[page]
    return p and (not p.module or N.enabled(p.module)) and true or false
end
local function chosen()
    if not N.filters[U.page] then
        local p=U.pages[U.page]
        N.filters[U.page]=p and p.reset and p.reset() or {}
    end
    return N.filters[U.page]
end

local function sortName(order) return L(U.page=="dungeons" and order=="min" and "level" or order) end
local function restart()
    B.labels()
    B.search()
end
function B.labels()
    local p,f=U.pages[U.page],chosen()
    B.placeholder:SetText((U.page=="search" or not U.pages[U.page]) and L("searchAll") or L("searchIn")..L(U.page))
    B.placeholder:SetShown(B.text=="")
    for i,b in ipairs(B.filters) do
        local key=p.filters[i]
        b.key=key
        b:SetShown(key~=nil)
        if key then
            b.label:SetText(f[key]~=nil and N.label(key,f[key]) or L(N.filterName[key]))
            U.state(b,f[key]~=nil)
        end
    end
    for i,r in ipairs(B.ranges) do
        local key=p.spans[i]
        r.key=key
        for _,part in ipairs({r.label,r.low,r.high}) do part:SetShown(key~=nil) end
        if key then
            local title=key=="rank" and "skill" or U.page=="items" and key=="level" and "min" or key
            r.label:SetText(L(title))
            r.low:SetText(tostring(f[key.."Min"] or ""))
            r.high:SetText(tostring(f[key.."Max"] or ""))
        end
    end
    local order=f.sort or p.sort or "name"
    B.sort.label:SetText(sortName(order))
    -- Item values are indexed from high to low, everything else ascending.
    local down=U.page=="items" and order~="name" and order~="id"
    if f.reverse then down=not down end
    B.down=down
    B.reverse.label:SetText(down and "v" or "^")
    U.fit(B.reset,L("reset"))
end

-- Positions depend on how many filters the page offers.
function B.layout()
    local p=U.pages[U.page]
    local y=6
    for i=1,#p.filters do
        B.filters[i]:ClearAllPoints()
        B.filters[i]:SetPoint("TOPLEFT",B.frame,"TOPLEFT",6+((i-1)%3)*164,-(6+math.floor((i-1)/3)*33))
    end
    y=y+math.ceil(#p.filters/3)*33
    for i,r in ipairs(B.ranges) do
        local x=6+(i-1)*246
        for n,part in ipairs({r.label,r.low,r.high}) do
            part:ClearAllPoints()
            part:SetPoint("TOPLEFT",B.frame,"TOPLEFT",x+({0,136,188})[n],-y)
        end
    end
    if #p.spans>0 then y=y+33 end
    for i,part in ipairs({B.sort,B.reverse,B.reset,B.count}) do
        part:ClearAllPoints()
        part:SetPoint("TOPLEFT",B.frame,"TOPLEFT",({6,193,232,340})[i],-y)
    end
    y=y+36
    local compact=N.cfg.compact
    local high=compact and 26 or 43
    local space=H-y-42
    B.size=math.floor(space/high)
    B.list:ClearAllPoints()
    B.list:SetPoint("TOPLEFT",B.frame,"TOPLEFT",6,-y)
    B.list:SetSize(LIST,space)
    for i=1,B.size do
        local b=B.row(i)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT",B.list,"TOPLEFT",0,-(i-1)*high)
        b:SetSize(LIST,high-2)
        local icon=compact and 20 or 35
        for _,t in ipairs({b.image,b.glyph}) do
            local size=t==b.glyph and icon*.75 or icon
            t:ClearAllPoints()
            t:SetPoint("CENTER",b,"LEFT",4+icon/2,0)
            t:SetSize(size,size)
        end
        b.label:ClearAllPoints()
        b.label:SetPoint("TOPLEFT",b,"TOPLEFT",icon+14,compact and 0 or -3)
        b.label:SetSize(LIST-icon-24-(compact and 160 or 75),compact and 24 or 19)
        b.sub:SetShown(not compact)
        b.side:SetWidth(compact and 155 or 70)
        b.side:SetHeight(high-2)
    end
    for i=B.size+1,#B.rows do B.rows[i].id=nil B.rows[i]:Hide() end
end

function B.row(i)
    if B.rows[i] then return B.rows[i] end
    local b=U.button(B.list,0,0,LIST,41,function(row) B.select(row.kind,row.id) end,"LEFT")
    b.image=U.image(b,4,3,35)
    b.glyph=U.glyph(b,4,3,26,"item","accent","soft")
    b.sub=U.text(b,49,22,LIST-135,16,"small","muted","soft")
    b.side=U.text(b,0,0,70,41,"small","title","soft","RIGHT")
    b.side:ClearAllPoints()
    b.side:SetPoint("TOPRIGHT",b,"TOPRIGHT",-10,0)
    U.recordTip(b)
    B.rows[i]=b
    return b
end

local function side(kind,id,r)
    local value
    if kind=="i" then value=r[4] and r[4]>0 and r[4]
    elseif kind=="n" then value=r[6]
    elseif kind=="q" then value=r[3]
    elseif kind=="r" then value=r[4]
    elseif kind=="a" then value=r[5]
    elseif kind=="t" then value=9+5*r[6]+1 end
    local mark=N.favorite(kind,id) and "* " or ""
    if kind=="i" and N.cfg.qualityText and r[3] then return mark..N.label("quality",r[3]) end
    return mark..(value or "")
end
function B.render()
    local count=#B.results
    B.offset=math.min(math.max(0,B.offset),math.max(0,count-B.size))
    for i=1,B.size do
        local b=B.rows[i]
        local code=B.results[B.offset+i]
        local kind,id
        if code then kind,id=N.decode(code) end
        local r=kind and N.row(kind,id)
        b.kind,b.id=kind,r and id
        b:SetShown(r~=nil)
        if r then
            local picture=N.picture(kind,r)
            b.image:SetShown(picture and true or false)
            b.glyph:SetShown(not picture)
            if picture then b.image:SetTexture(picture)
            else
                local done=kind=="q" and N.questState(id)=="done"
                b.glyph:SetTexture(N.media..(done and "check" or r[7]==3 and kind=="n" and "boss" or N.kindIcon[kind]))
            end
            b.label:SetText(N.title(r))
            if kind=="i" then b.label:SetTextColor(T.quality(r[3] or 1,"soft")) else T.role(b.label,"ink") end
            b.sub:SetText(N.summary(kind,id) or "")
            b.side:SetText(side(kind,id,r))
            U.state(b,kind==B.kind and id==B.id)
        end
    end
    local recent=B.recent and count>0
    B.count:SetText(count==0 and B.recent and "" or count==0 and L( U.page=="favorites" and B.text=="" and "noFavorites" or "empty")
        or recent and L("recent") or string.format("%d–%d / %d",B.offset+1,math.min(count,B.offset+B.size),count))
    if B.lost and not B.recent then B.count:SetText(L("partly").."  ·  "..count) end
    B.wide:SetShown(count==0 and B.text~="" and U.page~="search")
    U.fit(B.wide,L("everywhere"))
    for _,b in ipairs(B.pager) do b:SetShown(count>B.size) end
end

-- Detail pane ------------------------------------------------------------
local function home()
    local list={{t="image",size=72},{t="title",text="Forever Nexus"},{t="text",text=L("homeIntro")}}
    local buttons={}
    for _,page in ipairs(U.pageOrder) do
        if page~="search" and U.available(page) then buttons[#buttons+1]={label=L(page),run=function() U.show(page) end} end
    end
    list[#list+1]={t="head",text=L("homeAreas")}
    list[#list+1]={t="buttons",list=buttons,refresh=false}
    list[#list+1]={t="head",text=L("homeData")}
    if N.database then list[#list+1]={t="field",label=L("dataVersion"),value=N.database.version} end
    for _,v in ipairs({{"items","items","sourced","loot","offers"},{"npcs","npcs","position","casts"},{"quests","quests","start","before","target"},{"recipes","recipes","origin"},{"instances","dungeons","bossref","access"}}) do
        local c=N.coverage and N.coverage[v[1]]
        if c then
            list[#list+1]={t="field",label=L(v[2]),value=string.format(L("coverage"),c.count,c.german)}
            local parts={}
            for i=3,#v do
                local k=c.known[v[i]]
                if k and k[2]>0 then parts[#parts+1]=L("known_"..v[i]).." "..math.floor(100*k[1]/k[2]+.5).." %" end
            end
            list[#list+1]={t="text",text=table.concat(parts,"  ·  "),role="muted",font="small"}
        end
    end
    list[#list+1]={t="gap",size=6}
    list[#list+1]={t="text",text=L("knownNote"),role="muted",font="small"}
    list[#list+1]={t="gap",size=6}
    list[#list+1]={t="text",text=L("homeRule"),role="muted",font="small"}
    return list
end
B.actions={b={"openPlanner",function(id) U.planner.open("b"..id) end}}
function B.show(keep)
    local kind,id=B.kind,B.id
    local r=kind and N.localize(kind,id,N.row(kind,id))
    for _,part in ipairs({B.tile,B.title,B.fav,B.act,B.mapButton}) do part:SetShown(r~=nil) end
    B.flow.scroll:ClearAllPoints()
    B.flow.scroll:SetPoint("TOPLEFT",B.detail,"TOPLEFT",14,r and -112 or -16)
    B.flow:place(379,r and 474 or 570)
    N.currentLink=nil
    if not r then B.flow:show(home,keep) return end
    local picture=N.picture(kind,r)
    B.tile.kind,B.tile.id=kind,id
    B.image:SetShown(picture and true or false)
    B.glyph:SetShown(not picture)
    if picture then B.image:SetTexture(picture) else B.glyph:SetTexture(N.media..(N.kindIcon[kind])) end
    B.title:SetText(N.title(r))
    if kind=="i" then B.title:SetTextColor(T.quality(r[3] or 1,"panel")) else T.role(B.title,"title") end
    local saved=N.favorite(kind,id)
    U.fit(B.fav,L(saved and "remove" or "add"))
    U.state(B.fav,saved)
    local placed=N.enabled("map") and N.place(kind,id)~=nil
    -- Records without a position offer something else instead of a waypoint.
    local other=B.actions[kind]
    U.fit(B.act,L(kind=="i" and "link" or other and other[1] or "waypoint"))
    U.state(B.act,false,kind=="i" or other~=nil or placed)
    U.fit(B.mapButton,L("showMap"))
    U.state(B.mapButton,false,placed or kind=="z" and N.enabled("map"))
    if keep==nil or not B.context then B.context={open={},filters=chosen()} end
    B.context.filters=chosen()
    B.flow:show(function() return (N.details(kind,id,B.context)) end,keep)
end
-- quiet: automatic choice after a search, does not create a history entry
function B.select(kind,id,quiet)
    local same=B.kind==kind and B.id==id
    B.kind,B.id=kind,id
    if not quiet then U.track() end
    B.show(same and true or nil)
    for i=1,B.size or 0 do local b=B.rows[i] U.state(b,b.id~=nil and b.kind==kind and b.id==id) end
    if kind=="i" and not N.currentLink and C_Item and not N.combat() then N.call(C_Item.RequestLoadItemDataByID,id) end
end

function B.cancel()
    if B.frame then B.frame:SetScript("OnUpdate",nil) end
end
-- delay: typing pause. keep: leave the open record alone (back, forward and links).
function B.search(delay,keep)
    B.cancel()
    if not B.frame or not B.frame:IsVisible() or not U.pages[U.page] then return end
    local page,filters=U.pages[U.page],N.copy(chosen())
    B.recent=U.page=="search" and B.text:match("^%s*$")~=nil and filters.mixed==nil
    if B.recent then
        B.results,B.offset=U.recent(),0
        B.render()
        if not keep then B.select(nil,nil,true) end
        return
    end
    local step, elapsed = nil, 0
    B.count:SetText(L("loading"))
    B.frame:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed<(delay or 0) then return end
        -- The first call may load a data pack, so it waits until the message is visible.
        if not step then
            local open,lost=0,false
            for _,kind in ipairs(page.kinds) do
                if N.enabled(N.kindModule[kind]) then
                    if N.pack(kind) then open=open+1 else lost=true end
                end
            end
            -- One missing package must not stop the others. After combat the search runs again.
            B.lost,B.blocked=lost,lost and N.combat()
            if lost and open==0 then
                B.cancel()
                B.results={}
                B.render()
                for _,part in ipairs({B.tile,B.title,B.fav,B.act,B.mapButton}) do part:Hide() end
                B.flow:show(function() return {{t="text",text=L(N.combat() and "combat" or "missing")}} end)
                return
            end
            step=N.query(B.text,page,filters,U.page=="favorites")
        end
        local ok,rows=pcall(step)
        if not ok then B.cancel() N.debug(rows,true) B.count:SetText(L("searchFailed")) return end
        if not rows then return end
        B.cancel()
        B.results,B.offset=rows,0
        if keep and B.kind then
            local code=N.code(B.kind,B.id)
            for i,v in ipairs(rows) do if v==code then B.offset=math.max(0,i-3) break end end
        end
        B.render()
        if not keep or not B.kind then
            local kind,id
            if rows[1] then kind,id=N.decode(rows[1]) end
            B.select(kind,id,true)
        end
    end)
end

function B.type(text)
    B.text=text
    B.entry:SetText(text)
    B.placeholder:SetShown(text=="")
end
function B.create(root)
    local f=U.box("Frame",root,193,78,W,H)
    B.frame=f
    B.entry=U.edit(root,283,21,446,37,false,function(text)
        B.text=text
        B.placeholder:SetShown(text=="")
        if not U.pages[U.page] then U.show("search") end
        B.search(.15)
    end)
    B.placeholder=U.text(B.entry,9,0,420,37,"body","muted","soft")
    B.clear=U.button(root,733,21,37,37,function()
        B.type("")
        B.search()
    end,nil,"close")
    U.hint(B.clear,function() return L("clear") end)
    for i=1,9 do
        local b=U.button(f,0,0,160,28,function(b)
            local values=N.choices(b.key)
            table.insert(values,1,false)
            U.menu(b,values,function(v) return v==false and L("all") or N.label(b.key,v) end,function(v)
                chosen()[b.key]=v or nil
                restart()
            end,chosen()[b.key] or false)
        end)
        U.hint(b,function()
            local key=N.filterName[b.key]
            return L(key),key=="wearable" and L("rules") or nil
        end)
        B.filters[i]=b
    end
    for i=1,2 do
        local r={label=U.text(f,0,0,132,28,"small","muted","bg")}
        for name,suffix in pairs({low="Min",high="Max"}) do
            local e=U.edit(f,0,0,48,28,true,function(value)
                chosen()[r.key..suffix]=tonumber(value)
                B.search(.15)
            end)
            U.hint(e,function() return suffix.." · "..r.label:GetText() end)
            r[name]=e
        end
        B.ranges[i]=r
    end
    B.sort=U.button(f,0,0,183,28,function(b)
        local p=U.pages[U.page]
        U.menu(b,p.sorts,sortName,function(v) chosen().sort=v restart() end,chosen().sort or p.sort or "name")
    end)
    U.hint(B.sort,function() return L("sort") end)
    B.reverse=U.button(f,0,0,34,28,function() chosen().reverse=not chosen().reverse or nil restart() end)
    U.hint(B.reverse,function() return L(B.down and "desc" or "asc") end)
    B.reset=U.button(f,0,0,103,28,function() N.filters[U.page]={} restart() end)
    B.count=U.text(f,0,0,154,28,"small","accent","bg","RIGHT")
    B.list=U.box("Frame",f,6,176,LIST,386)
    B.list:EnableMouseWheel(true)
    B.list:SetScript("OnMouseWheel",function(_,d) B.offset=B.offset-d*3 B.render() end)
    B.wide=U.button(B.list,120,20,250,34,function() U.show("search") end)
    B.pager={}
    for i,label in ipairs({"|<","<",">",">|"}) do
        B.pager[i]=U.button(f,6+(i-1)*124,570,117,30,function()
            local jump={-1e6,-B.size,B.size,1e6}
            B.offset=B.offset+jump[i]
            B.render()
        end)
        B.pager[i].label:SetText((label:gsub("|","||")))
    end
    local d=U.box("Frame",f,505,6,405,594,"panel",{fade=true})
    B.detail=d
    local paper=d:CreateTexture(nil,"BORDER")
    paper:SetAllPoints(d)
    T.paper(paper)
    B.tile=U.box("Button",d,14,12,50,50,"soft")
    B.image=U.image(B.tile,2,2,46)
    B.glyph=U.glyph(B.tile,9,9,32,"item","accent","soft")
    U.recordTip(B.tile)
    B.title=U.text(d,76,10,318,54,"title","title","panel")
    B.title:SetWordWrap(true)
    B.fav=U.button(d,14,72,118,29,function()
        N.toggleFavorite(B.kind,B.id)
        if U.page=="favorites" then B.search(nil,true) else B.render() end
        B.show(true)
    end)
    B.act=U.button(d,137,72,140,29,function()
        if B.kind=="i" then N.link() elseif B.actions[B.kind] then B.actions[B.kind][2](B.id) else N.map.go(B.kind,B.id) end
    end)
    B.mapButton=U.button(d,282,72,109,29,function() N.map.show(B.kind,B.id) end)
    B.flow=U.flow(d,14,112,379,474,"panel")
end
