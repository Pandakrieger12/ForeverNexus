-- Runs the built add-on against tests/wow.lua. One process per start situation: lua tests/client.lua <case>
local W=dofile("tests/wow.lua")
local case=arg and arg[1] or "fresh"
local errors={}
local N={}
local function start(namespace)
    W.load("ForeverNexus",namespace)
    local old=namespace.debug
    namespace.debug=function(s,force) if force then errors[#errors+1]=tostring(s) end old(s,force) end
    W.event("PLAYER_LOGIN")
    W.event("PLAYER_ENTERING_WORLD")
    W.flush()
    return namespace
end
local function clean() assert(#errors==0,table.concat(errors,"\n")) end
local function drain()
    local n=0
    while N.ui.browser.frame.scripts.OnUpdate do n=n+1 assert(n<4000,"search never ends") W.tick(.2) end
    return n
end
local function button(label,root)
    for _,f in ipairs(W.frames) do
        if f.kind=="Button" and f.label and f.label.text==label and f:IsVisible() and not f.disabled then
            local p=f
            while p and p~=root do p=p.parent end
            if p or not root then return f end
        end
    end
    error("no visible button: "..label)
end
local function shown(text)
    for _,f in ipairs(W.frames) do
        if f.kind=="FontString" and f.text and f:IsVisible() and W.plain(f.text):find(text,1,true) then return f end
    end
end
-- Every visible entry must stay inside its scroll area, and texts must not run out of their buttons.
local function layout(root,flow)
    local l,_,w=flow.scroll:rect()
    for _,pool in pairs(flow.pools) do
        for _,r in ipairs(pool) do
            if r:IsShown() then
                local a,_,b=r:rect()
                assert(a>=l-.5 and a+b<=l+w+.5,"entry leaves the pane: "..tostring(r.text or r.label and r.label.text))
            end
        end
    end
    for _,f in ipairs(W.frames) do
        if f.kind=="Button" and f.label and f.label.text and f:IsVisible() and f.label.jh=="CENTER" then
            local _,_,b=f:rect()
            assert(f.label:GetStringWidth()<=b,"label too long: "..f.label.text)
        end
    end
end
local cases={}
local function slash(t) SlashCmdList.FOREVERNEXUS(t) end

function cases.fresh()
    start(N)
    local L,U,D=N.L,N.ui,N.ui.setup
    assert(not N.readOnly and N.account.schema==2 and not U.root and not next(W.loaded),"nothing is loaded at login")
    assert(D.frame:IsVisible() and D.mode=="setup" and #D.list==7)
    layout(D.frame,D.flow)
    -- Walk through every step in both languages
    button(L("custom")):Click()
    for i=2,7 do
        assert(D.index==i)
        for _,code in ipairs({"enUS","deDE"}) do
            N.cfg.language=code U.relabel()
            layout(D.frame,D.flow)
            for _,theme in ipairs(N.theme.order) do N.theme.set("theme",theme) D.flow:refresh() end
        end
        if i<7 then button(L("next")):Click() end
    end
    button(L("back")):Click()
    assert(D.list[D.index].key=="addons")
    button(L("next")):Click()
    -- Correct an earlier step from the summary
    for _,b in ipairs(D.flow.pools.button) do if b:IsVisible() and b.label.text==L("edit") then b:Click() break end end
    assert(D.list[D.index].key=="language")
    D.index=7 D.render()
    N.theme.set("theme","modern")
    button(L("finishOpen")):Click()
    assert(N.account.setup==N.version and N.char.known and U.root:IsVisible() and D.mode=="intro")
    button(L("close"),D.frame):Click()
    assert(not D.frame:IsVisible())
    clean()
    -- Home page needs no data
    assert(not next(W.loaded) and shown("Forever Nexus"))
    -- All pages
    for _,page in ipairs(U.pageOrder) do
        U.show(page) drain()
        assert(U.browser.frame:IsVisible())
        layout(U.root,U.browser.flow)
        if page~="search" and page~="favorites" then assert(#U.browser.results>0,page) assert(U.browser.id,page) end
        for _,code in ipairs({"enUS","deDE"}) do N.cfg.language=code U.relabel() drain() layout(U.root,U.browser.flow) end
        N.cfg.compact=true N.theme.apply() layout(U.root,U.browser.flow)
        N.cfg.compact=false N.theme.apply()
    end
    U.show("settings")
    for _,tab in ipairs(U.settings.tabs) do U.settings.show(tab) layout(U.root,U.settings.flow) end
    clean()
    -- No second popup
    W.event("PLAYER_ENTERING_WORLD") W.flush()
    assert(not D.frame:IsVisible())
end

function cases.quick()
    start(N)
    local L,U,D=N.L,N.ui,N.ui.setup
    button(L("quick")):Click()
    assert(D.list[D.index].key=="finish")
    button(L("finish")):Click()
    assert(not D.frame:IsVisible() and not U.root and N.account.setup==N.version)
    slash("setup") assert(D.mode=="setup" and D.index==1)
    W.combat=true W.event("PLAYER_REGEN_DISABLED")
    assert(not D.frame:IsVisible() and D.mode=="setup","hidden during combat, not cancelled")
    W.combat=false W.event("PLAYER_REGEN_ENABLED")
    assert(D.frame:IsVisible())
    D.frame:Hide() assert(D.mode==nil)
    slash("changelog") assert(D.mode=="news" and shown("0.1.0-alpha"))
    slash("setup") assert(D.mode=="setup")
    D.frame:Hide() W.flush() assert(not D.frame:IsVisible())
    -- Settings buttons open the same dialogs
    slash("settings") U.settings.show("system")
    button(L("openNews")):Click() assert(D.mode=="news")
    clean()
end

function cases.cancel()
    start(N)
    N.ui.setup.frame:Hide()
    assert(N.account.setup==N.version and N.char.known)
    W.event("PLAYER_ENTERING_WORLD") W.flush()
    assert(not N.ui.setup.frame:IsVisible(),"a cancelled setup does not return")
    clean()
end

function cases.combat()
    W.combat=true
    start(N)
    assert(not N.ui.setup.frame)
    W.combat=false W.event("PLAYER_REGEN_ENABLED") W.flush()
    assert(N.ui.setup.frame:IsVisible())
    clean()
end

-- Data written by v0.1.0-alpha
local function v1()
    ForeverNexusDB={schema=1,language="deDE",scale=5,minimap=false,items=true,debug=false,extended=true,angle=90,x=.1,y=0,
        filters={quality=4,min=10,high=60,sort="level",reverse=true,bad={}}}
    ForeverNexusCharacter={schema=1,favorites={[19019]=true,[6948]=true}}
end
function cases.upgrade()
    v1()
    start(N)
    local L,U,D=N.L,N.ui,N.ui.setup
    local c=N.cfg
    assert(c.language=="deDE" and c.scale==1.5 and c.minimap==false and c.angle==90 and c.x==.1 and c.theme=="modern")
    assert(N.filters.items.quality==4 and N.filters.items.levelMin==10 and N.filters.items.ilvlMax==60 and N.filters.items.reverse==true)
    assert(N.char.favorites.i19019 and N.char.favorites.i6948 and N.char.known)
    assert(D.mode=="news" and D.frame:IsVisible(),"an upgrade shows the news, not the assistant")
    layout(D.frame,D.flow)
    assert(shown(L("mod_quests")) and not shown(L("mod_items")),"only new functions are offered")
    button(L("newsSetup")):Click()
    local keys={} for _,s in ipairs(D.list) do keys[#keys+1]=s.key end
    assert(table.concat(keys," ")=="design play modules addons finish",table.concat(keys," "))
    D.quick() D.finish()
    assert(ForeverNexusDB.schema==2 and ForeverNexusDB.lastVersion==N.version)
    W.event("PLAYER_ENTERING_WORLD") W.flush()
    assert(not D.frame:IsVisible(),"news appears once per version")
    clean()
end
function cases.newsclose()
    v1()
    ForeverNexusCharacter=nil
    start(N)
    local D=N.ui.setup
    assert(D.mode=="news")
    button(N.L("close"),D.frame):Click() W.flush()
    assert(D.mode=="character","then the unknown character is asked")
    clean()
end
function cases.minor()
    ForeverNexusDB={schema=2,settings={news="major"},setup="0.2.0",lastVersion="0.1.9"}
    ForeverNexusCharacter={schema=2,known=true}
    W.load("ForeverNexus",N)
    N.changelog[1].kind="bugfix"
    W.event("PLAYER_LOGIN") W.event("PLAYER_ENTERING_WORLD") W.flush()
    assert(not N.ui.setup.frame and W.printed[1]:find("/fn changelog",1,true),"small updates only leave a chat note")
end
function cases.character()
    ForeverNexusDB={schema=2,settings={theme="forever",language="deDE"},setup="0.2.0-alpha",lastVersion="0.2.0-alpha",
        characters={["Other-Realm"]={name="Other",class="MAGE",level=20,settings={theme="contrast",font=16,modules={quests=false}}}}}
    start(N)
    local L,U,D=N.L,N.ui,N.ui.setup
    assert(D.mode=="character" and N.cfg.theme=="forever")
    layout(D.frame,D.flow)
    button("Other-Realm"):Click()
    assert(N.own and N.cfg.theme=="contrast" and N.cfg.font==16 and not N.enabled("quests"))
    assert(#D.list==2 and D.list[1].key=="play","only the character step is asked")
    N.theme.set("theme","minimal")
    assert(N.account.characters["Other-Realm"].settings.theme=="contrast" and N.account.settings.theme=="forever")
    button(L("content_pvp")):Click() button(L("playRole_tank")):Click()
    assert(N.char.play.content=="pvp" and N.char.play.role=="tank")
    D.quick() D.finish()
    -- All four choices
    for _,v in ipairs({{"char_account",false,2},{"char_custom",true,5},{"char_recommended",true,2}}) do
        D.character() button(L(v[1])):Click()
        assert(N.own==v[2] and #D.list==v[3],v[1])
        D.dismiss()
    end
    assert(N.cfg.theme=="modern")
    -- Switching back keeps the account untouched
    U.settings.switch(nil)
    assert(N.cfg==N.account.settings and N.cfg.theme=="forever")
    clean()
end
function cases.future()
    ForeverNexusDB={schema=9,settings={theme="x"}}
    start(N)
    assert(N.readOnly and ForeverNexusDB.schema==9 and not N.ui.setup.frame)
    N.cfg.minimap=false
    assert(ForeverNexusDB.settings.minimap==nil)
    clean()
end
function cases.broken()
    ForeverNexusDB={schema=2,settings={theme={},font="big",alpha=-3,accent="nope",filters={["items.level"]={},["x"]=1,["quests.qzone"]=1429},layers={vendor="yes"},modules=4},
        characters={a=3},setup=7,lastVersion=false}
    ForeverNexusCharacter={schema=2,favorites="x",recipes=2,play=1}
    start(N)
    assert(N.cfg.theme=="modern" and N.cfg.font==12 and N.cfg.alpha==.5 and N.cfg.accent=="theme" and N.cfg.layers.vendor==false)
    assert(N.filters.quests.qzone==1429 and next(N.cfg.filters,next(N.cfg.filters))==nil)
    assert(N.ui.setup.mode=="setup")
    clean()
end
function cases.missing()
    ForeverNexusDB={schema=2,setup="0.2.0-alpha",lastVersion="0.2.0-alpha"} ForeverNexusCharacter={schema=2,known=true}
    W.installed={}
    start(N)
    slash("Donnerzorn") drain()
    assert(shown(N.L("missing")))
    for _,page in ipairs(N.ui.pageOrder) do N.ui.show(page) drain() end
    clean()
    W.installed={ForeverNexus_Data=true,ForeverNexus_World=true,ForeverNexus_Quests=true}
    slash("") slash("Donnerzorn") drain()
    assert(#N.ui.browser.results>0,"a repaired installation works without reloading")
end
-- Data packs may be missing one by one
function cases.partial()
    ForeverNexusDB={schema=2,setup="0.2.0-alpha",lastVersion="0.2.0-alpha"} ForeverNexusCharacter={schema=2,known=true}
    W.installed={ForeverNexus_Data=true}
    start(N)
    slash("") N.ui.show("items") drain()
    for _,id in ipairs({19019,2589,25,6948}) do N.ui.open("i",id) end
    clean()
end

local function ready()
    ForeverNexusDB={schema=2,setup="0.2.0-alpha",lastVersion="0.2.0-alpha",settings={language="deDE"}} ForeverNexusCharacter={schema=2,known=true}
    start(N)
    return N.L,N.ui,N.ui.browser
end
local all={"i","n","q","d","r","z","o"}
local function query(q,page,f,fav)
    local step=N.query(q,type(page)=="table" and page or N.ui.pages[page],f or {},fav)
    local r
    repeat r=step() until r
    return r
end
local function has(list,kind,id) local c=N.code(kind,id) for i,v in ipairs(list) do if v==c then return i end end end

function cases.search()
    local L,U,B=ready()
    slash("") slash("Donner") local n=drain()
    assert(n>1 and #B.results>5)
    assert(has(query("donnerzorn","search"),"i",19019)==1 and has(query("ThunderFury","items"),"i",19019)==1)
    assert(has(query("RUHESTEIN","search"),"i",6948) and has(query("#6948","items"),"i",6948)==1)
    assert(#query("999999999","search")==0 and #query("%%[","search")==0)
    local mixed=query("onyxia","search")
    local kinds={} for _,c in ipairs(mixed) do kinds[N.decode(c)]=true end
    assert(kinds.i and kinds.n and kinds.d,"one search spans the categories")
    -- Items keep the v0.1 filters
    assert(has(query("2302","items",{craft="yes",source="c",armor=2,slot=8,levelMin=3,levelMax=3,ilvlMin=8,ilvlMax=8,class=1}),"i",2302))
    assert(#query("2302","items",{craft="none"})==0 and #query("2302","items",{levelMax=2})==0)
    assert(#query("19019","items",{weapon=7,type=2,quality=5,wearable="check"})==1 and #query("19019","items",{quality=4})==0)
    assert(#query("6948","items",{wearable="possible"})==0 and #query("2302","items",{wearable="check"})==0)
    -- Every offered filter value works on every page. Order is a permutation.
    for name,page in pairs(U.pages) do
        for _,key in ipairs(page.filters) do
            local values,hits=N.choices(key),0
            assert(#values>0,key)
            for _,v in ipairs(values) do
                assert(not N.label(key,v):find("_"),name.." "..key.." "..tostring(v).." has no label: "..N.label(key,v))
                hits=hits+#query("",page,{[key]=v})
                if #values>20 and hits>50 then break end
            end
            assert(hits>0,name.."."..key)
        end
        for _,sort in ipairs(page.sorts) do
            local a,b=query("",page,{sort=sort}),query("",page,{sort=sort,reverse=true})
            assert(#a==#b and (#a<2 or #page.kinds>1 or a[1]==b[#b]),name.." "..sort)
        end
    end
    for _,kind in ipairs(all) do
        local db,total=N.pack(kind),0
        for _ in pairs(db.rows[kind]) do total=total+1 end
        for order,list in pairs(db.order[kind]) do
            local seen={}
            assert(#list==total,kind..order)
            for _,i in ipairs(list) do assert(db.rows[kind][i] and not seen[i]) seen[i]=true end
        end
    end
    -- Disabled functions leave navigation and search
    N.setModule("quests",false)
    assert(not U.available("quests"))
    for _,c in ipairs(query("wolf","search")) do assert(N.decode(c)~="q") end
    U.show("quests") assert(U.page=="search")
    N.setModule("quests",true)
    -- Favourites of any kind
    N.toggleFavorite("n",197) N.toggleFavorite("i",19019)
    assert(#query("","favorites",{},true)==2 and #query("donner","favorites",{},true)==1)
    B.type("") U.show("favorites") drain() assert(#B.results==2)
    B.fav:Click() drain() assert(#B.results==1)
    -- Typing
    U.show("items") drain()
    B.entry:Type("donnerzorn") drain() assert(B.kind=="i" and N.name("i",B.id):find("Donnerzorn"))
    B.entry:Type("qqqqqq") drain() assert(#B.results==0 and B.id==nil)
    B.wide:Click() drain() assert(U.page=="search")
    U.browse("quests",{qzone=1429}) drain() assert(#B.results>10)
    B.filters[1]:Click() assert(U.popup:IsVisible()) U.popup.rows[1]:Click() drain()
    assert(N.filters.quests.qzone==nil)
    B.ranges[1].low:Type("59") drain()
    for _,c in ipairs(B.results) do local _,id=N.decode(c) assert(N.row("q",id)[3]>=59) end
    N.saveFilters() assert(N.cfg.filters["quests.levelMin"]==59)
    B.reset:Click() drain()
    clean()
end

function cases.history()
    local L,U,B=ready()
    slash("") U.show("items") drain()
    U.open("i",19019) U.open("n",197) U.open("q",783)
    assert(B.kind=="q" and U.page=="items")
    U.backButton:Click() assert(B.kind=="n" and B.id==197)
    U.backButton:Click() assert(B.kind=="i" and B.id==19019)
    U.nextButton:Click() assert(B.kind=="n")
    U.open("i",25) assert(U.nextButton.disabled,"a new choice cuts the forward path")
    U.show("quests") drain() B.select("q",783)
    U.backButton:Click() drain()
    assert(U.page=="items" and B.kind=="i" and B.id==25)
    U.show("settings") U.backButton:Click() drain() assert(U.pages[U.page])
    for i=1,120 do U.open("i",N.pack("i").order.i.id[i]) end
    assert(#U.trail==50)
    -- Links work while the window is closed
    U.root:Hide() U.open("n",197) drain() assert(U.root:IsVisible() and B.kind=="n" and B.id==197)
    U.root:Hide() slash("") drain() assert(B.id==197,"reopening keeps the last record")
    clean()
end

-- Render every record once. Detail code must survive every combination in the data.
function cases.details()
    local L,U,B=ready()
    slash("") U.show("search") drain()
    local count,longest=0,0
    for _,kind in ipairs(all) do
        local rows=N.pack(kind).rows[kind]
        for id in pairs(rows) do
            local entries,title=N.details(kind,id,{open={},filters={}})
            assert(title~="" and #entries>1)
            for _,e in ipairs(entries) do
                if e.kind then assert(N.row(e.kind,e.id),kind..id.." links to missing "..e.kind..tostring(e.id)) end
                local s=e.text or e.label
                assert(e.t~="text" or type(s)=="string")
                for _,v in ipairs({s,e.right or "",e.note or ""}) do assert(not tostring(v):find("nil",1,true) or tostring(v):lower():find("%anil") or tostring(v):find("nil%a"),kind..id..": "..tostring(v)) end
            end
            longest=math.max(longest,#entries) count=count+1
        end
    end
    assert(count>37000,count)
    -- Real widgets for a sample, everything unfolded, all themes
    for _,kind in ipairs(all) do
        local n=0
        for id in pairs(N.pack(kind).rows[kind]) do
            n=n+1
            if n%(kind=="z" and 7 or kind=="d" and 3 or 900)==0 then
                N.cfg.theme=N.theme.order[n%5+1]
                U.open(kind,id) layout(U.root,B.flow)
                for round=1,3 do
                    for _,b in ipairs(B.flow.pools.button or {}) do
                        if b:IsShown() and b.label.text and (b.label.text:find(L("showLoot"),1,true) or b.label.text:find("weitere anzeigen",1,true)) then b:fire("OnClick") break end
                    end
                end
                layout(U.root,B.flow)
            end
        end
    end
    clean()
end

function cases.content()
    local L,U,B=ready()
    slash("")
    local function page(kind,id)
        U.open(kind,id)
        local out={}
        for _,e in ipairs(B.flow.entries) do out[#out+1]=(e.label or "")..(e.text or "")..(e.kind and "<"..e.kind..e.id..">" or "")..(e.right or "")..(e.note or "")..(e.value and tostring(e.value) or "") end
        return table.concat(out,"\n")
    end
    local t=page("i",19019)
    assert(t:find("Schaden") and t:find(L("equipped"),1,true) and W.requests==0 and N.currentLink=="item:19019")
    B.act:Click() assert(W.link=="item:19019")
    page("i",2589) assert(W.requests==1,"uncached items are requested once")
    -- Both directions of loot, vendor, quest and recipe links
    local function mirror(a,name,kindB,back,filter)
        local n=0
        for id,rel in pairs(N.pack(a).rel[a]) do
            for _,k,i in N.links(rel[name]) do
                if k==kindB then
                    n=n+1
                    assert((N.rel(k,i)[back] or ""):find(a..id.."%f[^%d]"),a..id.."."..name.." -> "..k..i.."."..back)
                end
            end
        end
        assert(n>0,name)
        return n
    end
    mirror("i","d","n","loot") mirror("i","d","o","loot") mirror("n","loot","i","d") mirror("i","v","n","sells") mirror("n","sells","i","v")
    mirror("i","q","q","reward") mirror("q","reward","i","q") mirror("r","mats","i","u") mirror("i","u","r","mats") mirror("i","t","r","books")
    mirror("n","starts","q","start") mirror("q","start","n","starts") mirror("n","ends","q","end") mirror("q","kill","n","for")
    mirror("q","in","d","quests")
    -- Quest state and reasons
    local q
    for id,rel in pairs(N.pack("q").rel.q) do if rel.any and N.count(rel.any)==1 and N.row("q",id)[5]~=2 and not N.row("q",id)[7] and not N.row("q",id)[6] and not N.row("q",id)[14] and not rel.all then q=id break end end
    local _,_,before=N.links(N.rel("q",q).any)()
    local ok,why=N.questBlock(q) assert(ok==false and why=="before")
    W.quests.done[before]=true assert(N.questBlock(q)==true and N.questState(q)=="open")
    W.quests.active[q]=true assert(N.questState(q)=="active") W.quests.ready[q]=true assert(N.questState(q)=="ready")
    assert(page("q",q):find(L("status_ready"),1,true))
    W.unit.level=1 N.character()
    for id,r in pairs(N.pack("q").rows.q) do if (r[4] or 0)>10 and r[5]~=2 and not r[6] and not r[7] then local a,b=N.questBlock(id) assert(a==false and b=="level") break end end
    W.unit.level=60 N.character()
    -- Chains never loop
    for id in pairs(N.pack("q").rows.q) do local seen={} for _,v in ipairs(N.chain(id)) do assert(not seen[v],id) seen[v]=true end end
    -- Recipes from the profession window
    local r=N.pack("r").order.r.id[1]
    assert(N.recipeKnown(r)==nil)
    W.recipes[r]=true W.event("TRADE_SKILL_LIST_UPDATE") W.flush() assert(N.char.recipes[r] and N.recipeKnown(r)==true)
    W.recipes[r]=false W.event("TRADE_SKILL_LIST_UPDATE") W.flush() assert(N.recipeKnown(r)==false)
    -- Certainty is never invented
    local rate,kind=N.rate(N.cells("5:50")) assert(rate==10 and kind=="estimated")
    rate,kind=N.rate(N.cells("5:500")) assert(rate==1 and kind=="measured")
    rate,kind=N.rate(N.cells("")) assert(rate==nil and kind=="unknown")
    for id,rel in pairs(N.pack("i").rel.i) do
        for _,k,_,rest in N.links(rel.d) do local c=N.cells(rest) assert(c[1] and c[2] and c[1]>0 and c[1]<=c[2],id) end
        for _,f in ipairs(rel.d and N.farm(id) or {}) do assert(f.tries>=20 and #f.spots>0) end
    end
    -- Auctionator is only asked when it is there and allowed
    local asked=0
    Auctionator={API={v1={GetAuctionPriceByItemID=function(who,id) asked=asked+1 return 12345 end}}}
    assert(page("i",2589):find("1G 23S 45K",1,true) and asked>0)
    N.setIntegration("auctionator",false) asked=0 page("i",25) assert(asked==0)
    N.setIntegration("auctionator",true) Auctionator.API.v1.GetAuctionPriceByItemID=function() error("broken") end page("i",25)
    -- Tooltip lines
    GameTooltip:SetOwner(UIParent) W.tooltip(GameTooltip,{id=2589}) assert(GameTooltip:NumLines()==1)
    N.setModule("tooltips",false) W.tooltip(GameTooltip,{id=2589}) assert(GameTooltip:NumLines()==1)
    W.event("ITEM_DATA_LOAD_RESULT",25,true)
    clean()
end

function cases.map()
    local L,U,B=ready()
    slash("") U.show("map") drain()
    assert(#B.results>40)
    local layers=N.cfg.layers
    for k in pairs(layers) do layers[k]=true end
    for _,z in ipairs(N.pack("z").order.z.id) do
        local list=N.map.collect(z)
        assert(#list<=350)
        for _,p in ipairs(list) do assert(p.x>0 and p.x<1 and p.y>0 and p.y<1 and N.row(p.kind,p.id) and p.icon) end
    end
    U.open("n",197) B.mapButton:Click()
    assert(WorldMapFrame:IsVisible() and WorldMapFrame.id==1429 and #WorldMapFrame.pins>5 and N.map.attached)
    local focus
    for _,p in ipairs(WorldMapFrame.pins) do p:OnMouseEnter() p:OnMouseLeave() if p.data.id==197 and p.data.kind=="n" then focus=p end end
    assert(focus)
    W.shift=true focus:OnMouseClickAction("LeftButton") W.shift=false
    assert(W.point.uiMapID==1429 and W.tracked)
    U.root:Hide() focus:OnMouseClickAction("LeftButton") assert(U.root:IsVisible() and B.id==197)
    for k in pairs(layers) do layers[k]=false end N.map.refresh() assert(#WorldMapFrame.pins==0)
    -- Waypoint providers
    W.point=nil
    local tom,pole
    TomTom={AddWaypoint=function(self,m,x,y,o) tom={m,x,y,o.title} return {} end}
    N.map.go("n",197) assert(tom and tom[1]==1429 and tom[2]<1 and not W.point)
    Polestar={Nav={API={Navigate=function(owner,m,x,y,title) pole={owner,m,x,y,title} return true end}}}
    N.map.go("n",197) assert(pole and pole[1]=="ForeverNexus")
    N.cfg.waypoint="tomtom" tom=nil N.map.go("n",197) assert(tom)
    N.setIntegration("tomtom",false) tom=nil N.map.go("n",197) assert(not tom and W.point,"a disabled add-on falls back to the game")
    N.setIntegration("tomtom",true) TomTom.AddWaypoint=function() error("broken") end W.point=nil N.map.go("n",197) assert(W.point)
    N.setModule("map",false) assert(#N.map.collect(1429)==0 and not U.available("map"))
    U.open("n",197) assert(B.mapButton.disabled)
    N.setModule("map",true) U.open("n",197)
    W.combat=true WorldMapFrame.shown=false B.mapButton:Click() assert(not WorldMapFrame.shown) W.combat=false
    clean()
end

function cases.themes()
    local L,U,B=ready()
    slash("") slash("onyxia") drain()
    local paint=B.detail.fill
    local seen={}
    for _,theme in ipairs(N.theme.order) do
        N.theme.set("theme",theme)
        local c=paint.color
        seen[table.concat(c," ")]=true
        -- Readable contrast for every text role on its surface
        local function lum(v) local t={} for i=1,3 do t[i]=v[i]<=.03928 and v[i]/12.92 or ((v[i]+.055)/1.055)^2.4 end return .2126*t[1]+.7152*t[2]+.0722*t[3] end
        local function ratio(a,b) a,b=lum(a),lum(b) if a<b then a,b=b,a end return (a+.05)/(b+.05) end
        for _,v in ipairs({{"ink","bg"},{"ink","panel"},{"ink","soft"},{"ink","active"},{"title","bg"},{"title","panel"},{"muted","bg"},{"muted","panel"},{"accent","panel"},{"accent","bg"}}) do
            local r=ratio(N.theme.color(v[1],v[2]=="active" and "soft" or v[2]),N.theme.color(v[2]))
            assert(r>=4.5,theme.." "..v[1].." on "..v[2]..": "..r)
        end
    end
    local n=0 for _ in pairs(seen) do n=n+1 end assert(n==5)
    N.theme.set("theme","modern")
    local before=N.theme.font("body").pt
    N.theme.set("font",16) assert(N.theme.font("body").pt>before) layout(U.root,B.flow)
    for _,tab in ipairs(U.settings.tabs) do U.show("settings") U.settings.show(tab) layout(U.root,U.settings.flow) end
    for _,page in ipairs(U.pageOrder) do U.show(page) drain() layout(U.root,B.flow) end
    N.theme.set("alpha",.5) assert(paint.color[4]==.5)
    N.theme.set("accent","red") assert(N.theme.color("accent")[1]==1)
    -- A further language needs one call
    N.locale("frFR","Français",{items="Objets"})
    N.cfg.language="frFR" U.relabel()
    assert(N.L("items")=="Objets" and N.L("quests")=="Quests" and not N.german())
    clean()
end

if case=="dump" then return {W=W,N=N,start=start,drain=drain,ready=ready,slash=slash} end
assert(cases[case],case)()
clean()
io.write("ok ",case,string.format("  %.1f MB",collectgarbage("count")/1024),"\n")
