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
local function busy()
    if N.ui.browser.frame and N.ui.browser.frame.scripts.OnUpdate and N.ui.browser.frame:IsVisible() then return true end
    for _,key in ipairs({"gear","advisor","gold","preview"}) do if N.busy(key) then return true end end
end
local function drain()
    local n=0
    while busy() do n=n+1 assert(n<6000,"background work never ends") W.tick(.2) end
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
    assert(D.frame:IsVisible() and D.mode=="setup" and #D.list==8)
    layout(D.frame,D.flow)
    -- Walk through every step in both languages
    button(L("custom")):Click()
    for i=2,8 do
        assert(D.index==i)
        for _,code in ipairs({"enUS","deDE"}) do
            N.cfg.language=code U.relabel()
            layout(D.frame,D.flow)
            for _,theme in ipairs(N.theme.order) do N.theme.set("theme",theme) D.flow:refresh() end
        end
        if i<8 then button(L("next")):Click() end
    end
    button(L("back")):Click()
    assert(D.list[D.index].key=="addons")
    button(L("next")):Click()
    -- Correct an earlier step from the summary
    for _,b in ipairs(D.flow.pools.button) do if b:IsVisible() and b.label.text==L("edit") then b:Click() break end end
    assert(D.list[D.index].key=="language")
    D.index=8 D.render()
    N.theme.set("theme","modern")
    button(L("finishOpen")):Click()
    assert(N.account.setup==N.version and N.char.known and U.root:IsVisible() and D.mode=="intro")
    button(L("close"),D.frame):Click()
    assert(not D.frame:IsVisible())
    clean()
    assert(U.page=="dashboard","the assistant is the start page")
    drain()
    -- All pages in both languages
    for _,page in ipairs(U.pageOrder) do
        U.show(page) drain()
        local view=U.views[page]
        assert((view and view.frame or U.browser.frame):IsVisible(),page)
        local function check() if view then layout(U.root,view.left or view.right) layout(U.root,view.right) else layout(U.root,U.browser.flow) end end
        check()
        if not view and page~="search" and page~="favorites" then assert(#U.browser.results>0,page) assert(U.browser.id,page) end
        for _,code in ipairs({"enUS","deDE"}) do N.cfg.language=code U.relabel() drain() check() end
        N.cfg.compact=true N.theme.apply() check()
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
    assert(table.concat(keys," ")=="design play assistant modules addons finish",table.concat(keys," "))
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
    ForeverNexusDB={schema=2,settings={theme="forever",language="deDE"},setup="0.3.0-alpha",lastVersion="0.3.0-alpha",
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
    ForeverNexusDB={schema=2,setup="0.3.0-alpha",lastVersion="0.3.0-alpha",settings={start="search"}} ForeverNexusCharacter={schema=2,known=true}
    W.installed={}
    start(N)
    slash("Donnerzorn") drain()
    assert(shown(N.L("missing")))
    assert(not N.ui.browser.fav:IsShown() and not N.ui.browser.act:IsShown(),"no empty buttons")
    for _,page in ipairs(N.ui.pageOrder) do N.ui.show(page) drain() end
    clean()
    W.installed={ForeverNexus_Data=true,ForeverNexus_World=true,ForeverNexus_Quests=true,ForeverNexus_Guides=true}
    slash("") slash("Donnerzorn") drain()
    assert(#N.ui.browser.results>0,"a repaired installation works without reloading")
end
-- Data packs may be missing one by one
function cases.partial()
    ForeverNexusDB={schema=2,setup="0.3.0-alpha",lastVersion="0.3.0-alpha",settings={start="search"}} ForeverNexusCharacter={schema=2,known=true}
    W.installed={ForeverNexus_Data=true}
    start(N)
    slash("") N.ui.show("items") drain()
    for _,id in ipairs({19019,2589,25,6948}) do N.ui.open("i",id) end
    clean()
end

local function ready()
    ForeverNexusDB={schema=2,setup="0.3.0-alpha",lastVersion="0.3.0-alpha",settings={language="deDE"}} ForeverNexusCharacter={schema=2,known=true}
    start(N)
    return N.L,N.ui,N.ui.browser
end
local all={"i","n","q","d","r","z","o","t","a","b","g"}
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
    assert(count>38000,count)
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
    for _,page in ipairs(U.pageOrder) do
        U.show(page) drain()
        local view=U.views[page]
        layout(U.root,view and view.left or view and view.right or B.flow) if view then layout(U.root,view.right) end
    end
    N.theme.set("alpha",.5) assert(paint.color[4]==.5)
    N.theme.set("accent","red") assert(N.theme.color("accent")[1]==1)
    -- A further language needs one call
    N.locale("frFR","Français",{items="Objets"})
    N.cfg.language="frFR" U.relabel()
    assert(N.L("items")=="Objets" and N.L("quests")=="Quests" and not N.german())
    clean()
end

-- Phase 3: talents, gear, assistant, guides ------------------------------------
local function be(class,level,talents,gear)
    local names={"Krieger","Paladin","Jäger","Schurke","Priester",[7]="Schamane",[8]="Magier",[9]="Hexenmeister",[11]="Druide"}
    W.unit.class={names[class],"CLASS"..class,class}
    W.unit.level,W.talents,W.gear=level or 60,talents or {},gear or {}
    N.character() N.talents.forget()
end
function cases.talents()
    local L,U=ready()
    slash("talents") drain()
    local X=N.talents
    local n=0
    for _,id in ipairs(N.pack("b").order.b.id) do
        n=n+1
        local b=X.get("b"..id)
        be(b.class,60)
        local goal=X.points(b)
        assert(X.valid(b.class,goal) and X.encode(b.class,goal)==b.digits:gsub("0+%-","-"):gsub("0+$",""):gsub("%-+$",""),b.name)
        -- The order of every build is legal at every level and ends with the build
        local steps,extra=X.path(b,X.read())
        assert(#steps==51 and #extra==0 and steps[1].level==10 and steps[51].level==60,b.name.." "..#steps)
        local have={}
        for i,s in ipairs(steps) do
            assert(X.can(have,s.id) and s.level==9+i,b.name.." step "..i)
            have[s.id]=(have[s.id] or 0)+1
            assert(have[s.id]==s.rank and X.valid(b.class,have))
        end
        for t,v in pairs(goal) do assert(have[t]==v,b.name) end
        -- A finished build is recognised with its tree
        W.talents=goal X.forget()
        local d=X.detect()
        assert(d.tree==b.tree and d.spent==51 and d.certainty~="unclear" and d.build.class==b.class,b.name)
        assert(#X.path(b,X.read())==0 and X.next()==nil or X.build().token~=b.token)
        -- Half way: the remaining steps fill it up
        W.talents={} for i=1,20 do W.talents[steps[i].id]=steps[i].rank end X.forget()
        assert(X.read().unspent==31)
        local rest=X.path(b,X.read())
        assert(#rest==31 and rest[1].level==30,b.name)
        -- Export and import give the same points
        local back=X.import(X.export(b))
        assert(back.class==b.class and X.encode(b.class,back.points)==X.encode(b.class,goal) and back.name)
        assert(X.import(b.digits).class==b.class,"plain digits belong to the own class")
    end
    assert(n==58)
    -- Certainty
    be(1,60) assert(X.detect().certainty=="none" and L("certain_none"))
    be(1,12,{[X.trees(1)[1].cells[1]]=2,[X.trees(1)[2].cells[1]]=1}) assert(X.detect().certainty=="unclear")
    W.talents=nil X.forget() assert(X.read()==nil and X.detect()==nil and X.build(),"without an answer there is still a suggestion")
    N.char.play.spec=13 assert(X.build().tree==13) N.char.play.role="dps" local _,role,fixed=X.direction() assert(role=="dps" and fixed) N.char.play={}
    N.char.play.spec=21 assert(X.direction()==nil,"a tree of another class does not count") N.char.play={}
    -- Broken input
    for _,v in ipairs({{"","importFormat"},{"hello","importFormat"},{"FN1:6:5:x","importClass"},{"FN1:1:55555555555555555555","importRules"},{"FN1:1:00000000000000005","importRules"},{"9","importRules"},{"FN1:1:0-0:|cff","importRules"}}) do
        be(1,60)
        local got,err=X.import(v[1]) assert(got==nil and err==v[2],v[1].." "..tostring(err))
    end
    assert(X.import("FN1:1:3:a|cffff0000b|r").name=="a cffff0000b r","no colour codes from pasted names")
    -- Planner: create, spend, refuse, remove, save, use, edit, delete
    local P=U.planner
    be(1,60) P.class=nil U.show("talents")
    P.newButton:Click()
    local function talent(tree,index) for _,b in ipairs(P.cells) do if b:IsVisible() and b.talent==X.trees(1)[tree].cells[index] then return b end end end
    local first=talent(1,1)
    first:Click() assert(P.edit.points[first.talent]==1)
    local deep for _,b in ipairs(P.cells) do if b:IsVisible() and N.row("t",b.talent)[6]==4 then deep=b break end end
    deep:Click() assert(not P.edit.points[deep.talent],"tier rule")
    first:Click("RightButton") assert(next(P.edit.points)==nil)
    first:Click() first:fire("OnEnter") first:fire("OnLeave")
    for _,e in ipairs(P.right.pools.input) do if e:IsVisible() and not e.copy then e:Type("Mein Test") end end
    button(L("savePlan")):Click()
    assert(N.account.builds[1].name=="Mein Test" and P.token=="u1" and shown("Mein Test"))
    button(L("buildUse")):Click() assert(N.char.build=="u1" and X.build().token=="u1")
    button(L("editPlan")):Click() talent(1,1):Click() button(L("savePlan")):Click()
    assert(N.account.builds[1].talents=="2" and not N.account.builds[2])
    button(L("deletePlan")):Click() assert(N.account.builds[1]) button(L("deleteSure")):Click()
    assert(not N.account.builds[1] and N.char.build==nil)
    -- Next talent is marked for the own class only
    U.planner.open("b101") drain()
    local marks=0 for _,b in ipairs(P.cells) do if b:IsVisible() and b.mark:IsShown() then marks=marks+1 end end assert(marks==1)
    U.planner.open("b801") marks=0 for _,b in ipairs(P.cells) do if b:IsVisible() and b.mark:IsShown() then marks=marks+1 end end assert(marks==0)
    for _,class in ipairs(N.choices("gclass")) do P.class,P.token=class,nil P.draw() layout(U.root,P.right) end
    P.class=nil
    W.combat=true U.show("talents") W.combat=false
    slash("talente") slash("talents") assert(U.page=="talents")
    clean()
end
function cases.gear()
    local L,U=ready()
    slash("gear") drain()
    local G,X=N.gear,N.talents
    assert(G.current and shown(L("slot_head")))
    -- Known numbers: 20 strength and 2 % hit with an arms build
    local c=G.context(X.get("b102"))
    local score,parts=G.score({S=20,H=20},c,1)
    assert(math.abs(score-(20*2.2+20*5.03))<.01 and #parts==2)
    score,parts=G.score({H=20},c,1,{H=75}) assert(math.abs(score-5*5.03)<.01 and parts[1][4]==15,"rating above the cap counts nothing")
    assert(G.score(nil,c,1)==nil)
    -- Every class gets a plan with usable items only
    for _,class in ipairs(N.choices("gclass")) do
        for _,level in ipairs({12,60}) do
            be(class,level) G.request() drain()
            local plan=G.current
            assert(plan and plan.context.build.class==class and plan.possible>0,class)
            local filled=0
            for key,e in pairs(plan.slots) do
                for i,b in ipairs(e.best) do
                    local r=N.row("i",b.id)
                    assert(N.wear(b.id,r) and G.usable(b.id,r) and (r[4] or 0)<=level and G.content.dungeon[b.origin],key)
                    assert(i==1 or e.best[i-1].score>=b.score)
                    filled=filled+(i==1 and 1 or 0)
                end
                for _,b in ipairs(e.upgrades) do assert(b.gain>0) end
            end
            assert(filled>=(level==60 and 12 or 3),class.." "..level.." "..filled)
        end
    end
    -- The best head piece leaves nothing to improve, a worse one does
    be(1,60) G.request() drain()
    local head=G.current.slots.head.best
    W.gear={[1]="item:"..head[1].id} N.character() G.request() drain()
    assert(#G.current.slots.head.upgrades==0 and G.current.slots.head.gain==0)
    W.gear={[1]="item:"..head[3].id} N.character() G.request() drain()
    local e=G.current.slots.head
    assert(e.upgrades[1].id==head[1].id and math.abs(e.gain-(head[1].score-head[3].score))<.01)
    local v=G.verdict(head[1].id) assert(math.abs(v.gain-e.gain)<.01 and v.slot=="head" and v.usable)
    GameTooltip:SetOwner(UIParent) W.tooltip(GameTooltip,{id=head[1].id}) assert(GameTooltip.lines[2]:find("gegen"))
    -- Origins respect faction, finished quests, level and honour prices
    be(1,60) assert(G.origin(272593)=="closed") W.unit.faction="Horde" N.character() assert(G.origin(272593)=="pvp") W.unit.faction="Alliance" N.character() assert(G.origin(20216)=="raid" and G.origin(19019)=="raid")
    for id,rel in pairs(N.pack("i").rel.i) do
        local q=rel.q and rel.st and not (rel.v or rel.c or rel.d or rel.b or rel.w or rel.l or rel.how) and G.origin(id)=="quest" and N.count(rel.q)==1 and N.links(rel.q)
        if q then
            local _,_,quest=N.links(rel.q)()
            W.quests.done[quest]=true assert(G.origin(id)=="closed") W.quests.done[quest]=nil
            assert(G.origin(id,1)=="later" or (N.row("q",quest)[3] or 1)<=5) break
        end
    end
    for _,s in ipairs(G.slots) do for _,b in ipairs(G.best(G.context(),s.key,{level=20})) do local r=N.row("i",b.id) assert((r[4] or 0)<=20 and ((r[4] or 0)>0 or b.quest or r[5]<=25),b.id) end end
    -- Raids only on request
    U.gear.select("head") button(L("content_all")):Click() drain()
    assert(G.choice()=="all" and G.current.possible>0) N.char.gearContent=nil
    -- Enchants, reference set, wish list, best items for a level
    be(1,40,{},{[1]="item:"..head[1].id..":1506:0"}) G.request() drain()
    assert(#G.enchants(G.current.context,"chest")>0 and G.enchant("item:1:1506:0")==1506 and G.enchantName(1506))
    U.gear.select("head") button("50"):Click() drain() assert(shown("50")) U.gear.level=nil
    be(1,60) local cells,have=G.reference(X.get("b102")) assert(#cells>=15 and have==0)
    W.gear={[1]="item:"..cells[1].id} N.character() cells,have=G.reference(X.get("b102")) assert(have==1 and cells[1].have)
    N.char.build="b102" U.gear.select("set") drain() layout(U.root,U.gear.right)
    G.wish(19019) U.gear.select("wish") assert(shown("Donnerzorn")) W.bags[19019]=1 assert(G.owned(19019))
    for _,s in ipairs(G.slots) do U.gear.select(s.key) drain() layout(U.root,U.gear.left) layout(U.root,U.gear.right) end
    -- Random stats of a worn item come from the client
    C_Item.GetItemStats=function() return {ITEM_MOD_STRENGTH_SHORT=7,ITEM_MOD_DAMAGE_PER_SECOND_SHORT=12.5,SOMETHING=3} end
    local values,mark=G.values(2589,"item:2589::::::12") assert(values.S==7 and values.W==12.5 and mark.live)
    N.setModule("ratings",false) assert(not U.available("gear") and G.request()==nil) U.open("i",19019) assert(not shown(L("ratingTitle")))
    clean()
end
function cases.assistant()
    local L,U,B=ready()
    local A=N.advisor
    be(1,12)
    slash("") assert(U.page=="dashboard" and shown(L("working"))) drain()
    local function find(key) for i,e in ipairs(A.list) do if e.key==key then return e,i end end end
    assert(find("talent") and find("talent").reason:find("3"),"three free points at level 12")
    assert(#A.list>3 and A.facts.zones[1])
    for _,e in ipairs(A.list) do assert(e.title~="" and e.reason~="" and not e.title:find("nil") and not e.reason:find("nil") and (e.go or e.kind),e.key) end
    layout(U.root,U.views.dashboard.left) layout(U.root,U.views.dashboard.right)
    -- A finished quest comes to the top
    local quest=next(A.facts.quests.open)
    W.quests.ready[quest]=true W.event("QUEST_ACCEPTED") W.flush() drain()
    local _,at=find("ready") assert(at and at<=2 and shown(N.name("q",quest)))
    -- Hide until the next level
    A.hide("talent") assert(not find("talent") and A.hiddenCount==1)
    be(1,13) A.reset() U.refresh() drain() assert(find("talent"),"back after a level")
    A.hide("talent") U.refresh() button(string.format(L("adviceShow"),1)):Click() assert(find("talent"))
    -- Every entry leads somewhere
    for i=1,#A.list do
        U.show("dashboard") drain()
        local e=A.list[i]
        if e then
            for _,b in ipairs(U.views.dashboard.left.pools.link) do if b:IsVisible() and b.label.text:find(e.title,1,true) then b:Click() break end end
            drain() assert(U.page~="dashboard" or B.id or e.kind,e.key)
        end
    end
    -- Goals raise entries, professions are recognised
    U.show("dashboard") drain()
    button(L("goal_gold")):Click() drain() assert(find("gold") and N.char.play.goals.gold)
    -- Trainer spells: a known one answers for the client
    W.spells[N.pack("a").order.a.id[1]]=true
    local first for id,r in pairs(N.pack("a").rows.a) do if r[3]==1 and r[5]<=4 and N.rel("a",id).npcs then first=id end end
    W.spells[N.talents.ranks(first)[1].spell]=true
    local list,cost=N.talents.trainable() assert(#list>2 and cost>0)
    A.reset() U.refresh() drain() assert(find("trainer"))
    U.browse("classes",{gclass=1,learn="learnable"}) drain() assert(#B.results>2)
    -- Level 60 with a build that has a reference set
    be(1,60) N.char.build="b102" A.reset() U.show("dashboard") drain() assert(find("raid"))
    N.char.favorites={} N.gear.wish(19019) A.reset() U.refresh() drain() assert(find("wish19019"))
    -- Modules off: nothing of them remains
    for _,key in ipairs({"quests","ratings","classes","dungeons","recipes","guides"}) do N.setModule(key,false) end
    U.show("dashboard") drain() assert(#A.list==0 and shown(L("adviceEmpty")))
    N.setModule("assistant",false) assert(not U.available("dashboard")) U.root:Hide() slash("") assert(U.page=="search")
    W.combat=true A.reset() A.request(function() error("no work in combat") end) W.combat=false
    clean()
end
function cases.guides()
    local L,U,B=ready()
    be(1,22) W.quests.done[783]=true
    slash("guides") drain()
    local g=N.pack("g")
    for _,class in ipairs({1,8,11}) do
        for _,level in ipairs({8,22,60}) do
            be(class,level) N.advisor.reset()
            for _,id in ipairs(g.order.g.id) do
                U.open("g",id) drain() layout(U.root,B.flow)
                for _,e in ipairs(B.flow.entries) do assert(not (e.text or ""):find("nil") and (not e.kind or N.row(e.kind,e.id)),id) end
            end
        end
    end
    -- Gold list: average vendor value, highest first, creatures in reach
    local list=N.advisor.gold(function() end) assert(#list>5)
    for i,v in ipairs(list) do assert(v.tries>=100 and v.value>0 and N.row("n",v.id)[5]<=60 and (i==1 or list[i-1].value>=v.value)) end
    -- Abilities a build does not own are left out of its rotation
    be(1,60) U.open("b",101) drain()
    local points=N.talents.points(N.talents.get("b101"))
    for _,e in ipairs(B.flow.entries) do if e.kind=="t" and (e.text or ""):find("^%d+%.  ") then assert(points[e.id]) end end
    assert(B.act.label.text==L("openPlanner")) B.act:Click() assert(U.page=="talents" and U.planner.token=="b101")
    clean()
end
-- Saved by v0.2.0-alpha
function cases.phasetwo()
    ForeverNexusDB={schema=2,setup="0.2.0-alpha",lastVersion="0.2.0-alpha",settings={theme="forever",font=14,language="deDE",modules={quests=false},filters={["items.quality"]=4}},characters={}}
    ForeverNexusCharacter={schema=2,known=true,favorites={i19019=true},recipes={[2660]=true},play={spec="Furor",role="tank",content="pve",goals={gold=true}}}
    start(N)
    local L,U,D=N.L,N.ui,N.ui.setup
    assert(N.cfg.theme=="forever" and N.cfg.font==14 and not N.enabled("quests") and N.filters.items.quality==4 and N.cfg.start=="dashboard")
    assert(N.char.favorites.i19019 and N.char.recipes[2660] and N.char.play.spec==nil and N.char.play.role=="tank" and N.char.play.goals.gold)
    for _,key in ipairs({"assistant","classes","ratings","guides"}) do assert(N.enabled(key)) end
    assert(D.mode=="news") layout(D.frame,D.flow) assert(shown(L("mod_assistant")) and not shown(L("mod_quests")))
    button(L("newsSetup")):Click()
    local keys={} for _,s in ipairs(D.list) do keys[#keys+1]=s.key end
    assert(table.concat(keys," ")=="assistant modules finish",table.concat(keys," "))
    layout(D.frame,D.flow) assert(shown(L("spec")))
    button(L("start_search")):Click() button("Furor"):Click() assert(N.char.play.spec==12 and N.cfg.start=="search")
    button(L("next")):Click() button(L("next")):Click() assert(shown("Furor")) button(L("finishOpen")):Click()
    assert(U.page=="search" and N.account.setup==N.version)
    clean()
end

if case=="dump" then return {W=W,N=N,start=start,drain=drain,ready=ready,slash=slash,be=be} end
assert(cases[case],case)()
clean()
io.write("ok ",case,string.format("  %.1f MB",collectgarbage("count")/1024),"\n")
