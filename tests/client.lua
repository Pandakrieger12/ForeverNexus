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
    for _,key in ipairs({"gear","advisor","gold","preview","profit","route","farm"}) do if N.busy(key) then return true end end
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
-- Texts of the window: none may cover another one, and fixed controls show their whole label.
local function readable(root,where)
    local list={}
    for _,f in ipairs(W.frames) do
        if f.kind=="FontString" and f.text and f.text~="" and f.alpha>0 and f:IsVisible() then
            local p,inside,clip=f,false,nil
            while p do inside=inside or p==root clip=clip or p.scrollOwner p=p.parent end
            if inside then
                local l,t,w,h=f:rect()
                local wide=f:GetStringWidth()
                if f.wrap==false then
                    if f.parent.inset then assert(wide<=w*1.05,where..": label is cut: "..f.text) end
                    local real,line=math.min(w,wide),f.font.pt*1.1
                    l=l+(f.jh=="RIGHT" and w-real or f.jh=="CENTER" and (w-real)/2 or 0) t=t+(h-line)/2 w,h=real,line
                elseif not (f.h and f.h>0) then h=f:GetStringHeight() end
                local a,b,c,d if clip then a,b,c,d=clip:rect() end
                if not clip or t+h>=b and t<=b+d then
                    for _,o in ipairs(list) do
                        local x,y=math.min(l+w,o[1]+o[3])-math.max(l,o[1]),math.min(t+h,o[2]+o[4])-math.max(t,o[2])
                        assert(x<=2 or y<=3,where..": texts overlap: "..f.text.." / "..o[5])
                    end
                    list[#list+1]={l,t,w,h,f.text}
                end
            end
        end
    end
end
-- The professions of the character. A recipe of another profession does not count as known.
local function trades(...)
    local list={...}
    function GetProfessions() return list[1],list[2],nil,list[3] end
    function GetProfessionInfo(id) return ({[164]="Schmiedekunst",[185]="Kochkunst",[186]="Bergbau",[197]="Schneiderei"})[id],nil,123,nil,nil,nil,id end
end
local cases={}
local function slash(t) SlashCmdList.FOREVERNEXUS(t) end

function cases.fresh()
    start(N)
    local L,U,D=N.L,N.ui,N.ui.setup
    assert(not N.readOnly and N.account.schema==2 and not U.root and not next(W.loaded),"nothing is loaded at login")
    assert(D.frame:IsVisible() and D.mode=="setup" and #D.list==9)
    layout(D.frame,D.flow)
    -- Walk through every step in both languages
    button(L("custom")):Click()
    for i=2,9 do
        assert(D.index==i)
        for _,code in ipairs({"enUS","deDE"}) do
            N.cfg.language=code U.relabel()
            layout(D.frame,D.flow)
            for _,theme in ipairs(N.theme.order) do N.theme.set("theme",theme) D.flow:refresh() end
        end
        if i<9 then button(L("next")):Click() end
    end
    button(L("back")):Click()
    assert(D.list[D.index].key=="addons")
    button(L("next")):Click()
    -- Correct an earlier step from the summary
    for _,b in ipairs(D.flow.pools.button) do if b:IsVisible() and b.label.text==L("edit") then b:Click() break end end
    assert(D.list[D.index].key=="language")
    D.index=9 D.render()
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
    slash("settings") U.settings.show("support")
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
    assert(table.concat(keys," ")=="design play assistant economy modules addons finish",table.concat(keys," "))
    D.quick() D.finish()
    assert(ForeverNexusDB.schema==2 and ForeverNexusDB.lastVersion==N.version)
    W.event("PLAYER_ENTERING_WORLD") W.flush()
    assert(not D.frame:IsVisible(),"news appears once per version")
    clean()
end
-- Saved data as v0.5.0-alpha wrote it: the news appear, nothing gets lost
function cases.previous()
    dofile("tests/saved/v0.5.0-alpha.lua") local db,char=ForeverNexusDB,ForeverNexusCharacter
    dofile("tests/saved/v0.5.0-alpha.lua") start(N)
    local D,U=N.ui.setup,N.ui
    assert(D.mode=="news" and D.frame:IsVisible() and shown(N.version) and N.account.lastVersion==N.version)
    D.dismiss()
    local function same(old,new,path)
        for k,v in pairs(old) do
            if type(v)=="table" then assert(type(new[k])=="table",path..k) same(v,new[k],path..k..".")
            else assert(new[k]==v,path..k..": "..tostring(v).." -> "..tostring(new[k])) end
        end
    end
    db.lastVersion,db.setup=nil,nil
    same(db,ForeverNexusDB,"db.") same(char,ForeverNexusCharacter,"char.")
    assert(N.theme.current()==N.theme.list.contrast and N.cfg.font==14 and not N.enabled("quests"))
    assert(N.economy.price(2589).v==1234 and N.economy.price(2589).by=="own")
    slash("") for _,page in ipairs(U.pageOrder) do U.show(page) drain() end
    assert(N.account.builds[1].name=="Mein Bau")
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
    ForeverNexusDB={schema=2,settings={theme="forever",language="deDE"},setup=W.version,lastVersion=W.version,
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
    ForeverNexusDB={schema=2,setup=W.version,lastVersion=W.version,settings={start="search"}} ForeverNexusCharacter={schema=2,known=true}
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
    ForeverNexusDB={schema=2,setup=W.version,lastVersion=W.version,settings={start="search"}} ForeverNexusCharacter={schema=2,known=true}
    W.installed={ForeverNexus_Data=true}
    start(N)
    slash("") N.ui.show("items") drain()
    for _,id in ipairs({19019,2589,25,6948}) do N.ui.open("i",id) end
    clean()
end

local function ready()
    ForeverNexusDB={schema=2,setup=W.version,lastVersion=W.version,settings={language="deDE"}} ForeverNexusCharacter={schema=2,known=true}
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
        local db,total=N.whole(kind),0
        for _ in pairs(db.rows[kind]) do total=total+1 end
        for order in pairs({id=1,en=1,de=1}) do local list=db.order[kind][order]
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
        for id in pairs(N.whole(kind).rows[kind]) do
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
        for id,rel in pairs(N.whole(a).rel[a]) do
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
    for id,rel in pairs(N.whole("q").rel.q) do if rel.any and N.count(rel.any)==1 and N.row("q",id)[5]~=2 and not N.row("q",id)[7] and not N.row("q",id)[6] and not N.row("q",id)[14] and not rel.all then q=id break end end
    local _,_,before=N.links(N.rel("q",q).any)()
    local ok,why=N.questBlock(q) assert(ok==false and why=="before")
    W.quests.done[before]=true assert(N.questBlock(q)==true and N.questState(q)=="open")
    W.quests.active[q]=true assert(N.questState(q)=="active") W.quests.ready[q]=true assert(N.questState(q)=="ready")
    assert(page("q",q):find(L("status_ready"),1,true))
    W.unit.level=1 N.character()
    for id,r in pairs(N.whole("q").rows.q) do if (r[4] or 0)>10 and r[5]~=2 and not r[6] and not r[7] then local a,b=N.questBlock(id) assert(a==false and b=="level") break end end
    W.unit.level=60 N.character()
    -- Chains never loop
    for id in pairs(N.whole("q").rows.q) do local seen={} for _,v in ipairs(N.chain(id)) do assert(not seen[v],id) seen[v]=true end end
    -- Recipes from the profession window
    local r=N.pack("r").order.r.id[1]
    assert(N.recipeKnown(r)==nil)
    W.recipes[r]=true W.event("TRADE_SKILL_LIST_UPDATE") W.flush() assert(N.char.recipes[r] and N.recipeKnown(r)==true)
    W.recipes[r]=false W.event("TRADE_SKILL_LIST_UPDATE") W.flush() assert(N.recipeKnown(r)==false)
    -- Certainty is never invented
    local rate,kind=N.rate(N.cells("5:50")) assert(rate==10 and kind=="estimated")
    rate,kind=N.rate(N.cells("5:500")) assert(rate==1 and kind=="measured")
    rate,kind=N.rate(N.cells("")) assert(rate==nil and kind=="unknown")
    for id,rel in pairs(N.whole("i").rel.i) do
        for _,k,_,rest in N.links(rel.d) do local c=N.cells(rest) assert(c[1] and c[2] and c[1]>0 and c[1]<=c[2],id) end
        for _,f in ipairs(rel.d and N.farm(id) or {}) do assert(f.tries>=20 and #f.spots>0) end
    end
    -- Auctionator is only asked when it is there and allowed
    local asked=0
    Auctionator={API={v1={GetAuctionPriceByItemID=function(who,id) asked=asked+1 return 12345 end}}}
    N.economy.changed()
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
    -- Prepared maps give the same pins again. Quests are tested every time.
    local a,b=N.map.collect(1429),N.map.collect(1429) assert(#a>0 and #a==#b) for i=1,#a do assert(a[i].id==b[i].id and a[i].x==b[i].x) end
    local given for _,p in ipairs(a) do if p.icon=="quest" then given=p.id break end end
    assert(given) for _,_,q in N.links(N.rel("n",given).starts) do W.quests.done[q]=true end
    for _,p in ipairs(N.map.collect(1429)) do assert(p.icon~="quest" or p.id~=given,"a finished quest keeps its marker") end W.quests.done={}
    assert(#N.map.collect(nil)==0)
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
    local c=G.context(X.get("b102"),"raid")
    local score,parts=G.score({S=20,H=20},c,1)
    assert(math.abs(score-(20*2.2+20*5.03))<.01 and #parts==2)
    score,parts=G.score({H=20},c,1,{H=75}) assert(math.abs(score-5*5.03)<.01 and parts[1][4]==15,"rating above the cap counts nothing")
    assert(G.score(nil,c,1)==nil)
    -- Below the raid level percentages count less, fixed amounts stay. Purpose and level decide about stamina and caps.
    local low=G.context(X.get("b102"),"level",20)
    assert(low.strength>.2 and low.strength<.4 and low.weights.S==c.weights.S and math.abs(low.weights.H-c.weights.H*low.strength)<.001)
    assert(low.limits.H==50 and c.limits.H==80 and not c.weights.T and low.weights.T==.25*low.weights.S)
    local last=0
    for level=1,60 do local v=G.strength(level,"level") assert(v>=last and v<=1) last=v end
    assert(G.context(X.get("b103")).purpose=="pvp" and G.context(X.get("b103")).weights.T==.6*low.weights.S)
    assert(G.context(X.get("b802"),"level",20).weights.P>G.context(X.get("b802"),"raid").weights.P,"spirit helps a levelling caster")
    be(1,20) assert(G.purpose()=="level") N.char.gearFor="raid" assert(G.purpose()=="level","no raids at level 20")
    N.char.gearFor="dungeon" local p,auto=G.purpose() assert(p=="dungeon" and not auto) N.char.gearFor=nil
    N.char.play.goals={dungeons=true} assert(G.purpose()=="dungeon") N.char.play.goals=nil
    be(1,60) assert(G.purpose()=="dungeon") N.char.play.goals={raids=true} assert(G.purpose()=="raid") N.char.play.goals=nil
    -- Averages of temporary effects are kept apart from the fixed values and count as an estimate
    local effects=0
    for id,rel in pairs(N.whole("i").rel.i) do
        local gain=rel.st and rel.st:match("%*(.+)$")
        if gain then
            effects=effects+1
            local values,marks=G.values(id)
            assert(values["*"] and marks.effect and marks.special)
            local plain=N.copy(values) plain["*"]=nil
            local a,list=G.score(values,c,1) local b=G.score(plain,c,1)
            assert(gain:find("-",1,true) or a>=b,id)
            for _,v in ipairs(list) do assert(v[1]~="*") end
        end
    end
    assert(effects>20)
    score,parts=G.score({S=10,["*"]={S=30}},c,1) assert(math.abs(score-88)<.01 and parts[1][5] and not parts[2][5])
    score=G.score({H=10,["*"]={H=30}},c,1,{H=60}) assert(math.abs(score-20*5.03)<.01,"cap holds for both together")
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
    local why,sum=G.reason(G.current,"head",e.upgrades[1]),0
    for _,w in ipairs(why) do sum=sum+w[3] end
    assert(#why>0 and math.abs(sum-e.gain)<.5,"the reasons add up to the gain")
    U.gear.select("head") assert(shown(U.explainChanges(why))) layout(U.root,U.gear.right)
    button(L("purpose_pvp")):Click() drain() assert(N.char.gearFor=="pvp" and G.current.context.purpose=="pvp") button(L("auto")):Click() drain() assert(N.char.gearFor==nil)
    local v=G.verdict(head[1].id) assert(math.abs(v.gain-e.gain)<.01 and v.slot=="head" and v.usable)
    GameTooltip:SetOwner(UIParent) W.tooltip(GameTooltip,{id=head[1].id}) assert(GameTooltip.lines[2]:find("gegen"))
    -- Origins respect faction, finished quests, level and honour prices
    be(1,60) assert(G.origin(272593)=="closed") W.unit.faction="Horde" N.character() assert(G.origin(272593)=="pvp") W.unit.faction="Alliance" N.character() assert(G.origin(20216)=="raid" and G.origin(19019)=="raid")
    for id,rel in pairs(N.whole("i").rel.i) do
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
    -- Loot values: lucky finds do not count, skinning only for skinners, runs only in reach
    local function loot() local list for _=1,400 do list=A.gold(function() end) if list then break end W.tick(.2) end return list end
    be(1,30) local plain=loot() assert(#plain>3) for i,v in ipairs(plain) do assert(v.value>0 and v.skin==0 and v.tries>=100 and L(A.trust(v.tries))~=A.trust(v.tries) and A.lootNote(v) and (i==1 or plain[i-1].value>=v.value)) end
    be(1,31) N.player.skills[393]=150 local skins=0 for _,v in ipairs(loot()) do skins=skins+v.skin end assert(skins>0)
    for level=1,60 do for _,v in ipairs(A.runs(level)) do local r=N.row("d",v.id) assert(r[3]~=1 and r[4]<=level and v.hour>0 and v.runs>=10) end end assert(#A.runs(30)>0)
    be(1,13) A.reset() U.show("dashboard") drain()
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
    local first for id,r in pairs(N.whole("a").rows.a) do if r[3]==1 and r[5]<=4 and N.rel("a",id).npcs then first=id end end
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
-- Phase 4: stock, prices, crafting, characters --------------------------------
local GOLD=10000
local function bags(list,bag)
    bag=bag or 0
    W.slots[bag]={}
    for i,v in ipairs(list) do W.slots[bag][i]={itemID=v[1],stackCount=v[2] or 1,isBound=v[3],quality=v[4] or 1} end
    W.size[bag]=16
end
local function settle() W.event("BAG_UPDATE_DELAYED") W.flush() end
local function twin(name,e)
    e=N.copy(e) e.name,e.realm,e.side,e.class,e.className,e.seen=name,e.realm or "Realm",e.side or 1,"MAGE","Magier",e.seen or W.now-90000
    N.account.characters[name.."-"..e.realm]=e
    N.stock.sets=nil
    return name.."-"..e.realm
end
local function pages(name,keys)
    local U,view=N.ui,N.ui.views[name]
    U.show(name)
    for _,key in ipairs(keys) do
        view.select(key) drain()
        for _,code in ipairs({"enUS","deDE"}) do
            N.cfg.language=code U.relabel() drain()
            layout(U.root,view.left) layout(U.root,view.right)
            for _,f in ipairs(W.frames) do if f.kind=="FontString" and f.text and f:IsVisible() then assert(not W.plain(f.text):find("%d+%.%d%d%d%d") and not f.text:find("nil") and not f.text:find("%%[ds]"),key..": "..f.text) end end
        end
    end
end
function cases.stock()
    bags({{2589,20},{2589,5},{25,1,true}})
    local L,U,B=ready()
    local K=N.stock
    local me=N.account.characters[N.characterKey()]
    assert(K.count(2589).bags==25 and me.stock.bags.items[2589]==25 and me.money==123456 and me.free==13 and me.skills[164]==123 and me.xp==.25)
    assert(not me.stock.bank,"an unread bank stays unknown")
    -- The bank is only read while it is open. Closing it never clears what is known.
    W.slots[6],W.size[6]={{itemID=2592,stackCount=40}},98
    W.slots[15],W.size[15]={{itemID=4306,stackCount=7}},98
    settle() assert(K.count(2592).own==0)
    W.bank.open,W.bank.money=true,5*GOLD W.event("BANKFRAME_OPENED") W.flush()
    assert(K.count(2592).bank==40 and K.vault(4306)==7 and N.account.vault.money==5*GOLD)
    W.bank.open=false W.event("BANKFRAME_CLOSED") W.size[6],W.size[15]=0,0 settle()
    assert(K.count(2592).bank==40 and K.vault(4306)==7)
    -- Even a closing bank that still answers with empty tabs changes nothing
    W.event("BANKFRAME_OPENED") W.flush() assert(K.count(2592).bank==40 and K.vault(4306)==7) W.event("BANKFRAME_CLOSED")
    -- Bags that are still loading are not taken for empty ones
    W.slots[0][3]={stackCount=1} settle() assert(K.count(2589).bags==25) bags({{2589,20}}) settle() assert(K.count(2589).bags==20)
    -- Mail: cash on delivery does not count, the first expiry is kept
    W.mail={{from="A",money=300,days=20.5,items={{2589,3}}},{from="B",cod=500,days=1,items={{2589,99}}},{from="C",days=2},total=60}
    W.event("MAIL_SHOW") W.event("MAIL_INBOX_UPDATE") W.flush() W.event("MAIL_CLOSED")
    local mail=me.stock.mail
    assert(mail.items[2589]==3 and mail.money==300 and mail.count==1 and mail.more==57 and math.abs(mail.expires-(W.now+20.5*86400))<2)
    -- Other characters: same realm and faction count, others are only shown
    local a=twin("Anna",{level=30,money=2*GOLD,skills={[197]=150},recipes="2963",stock={bags={t=W.now-90000,items={[2589]=11}}}})
    local b=twin("Bert",{realm="Fern",level=60,money=9*GOLD,stock={bank={t=W.now,items={[2589]=50}}}})
    local c=K.count(2589)
    assert(c.own==23 and c.away==11 and #c.others==2 and c.total==34)
    assert(K.gold()==123456+2*GOLD and #K.friends()==1 and K.knows(K.friends()[1],2963) and #K.list()==3 and K.list()[1].own)
    assert(K.line(2589):find("Anna 11") and not K.line(2589):find("Bert"))
    slash("") drain() GameTooltip:SetOwner(UIParent) W.tooltip(GameTooltip,{id=2589}) local seen=table.concat(GameTooltip.lines,"\n") assert(seen:find("Anna 11"))
    N.cfg.stockTip=false GameTooltip:SetOwner(UIParent) W.tooltip(GameTooltip,{id=2589}) assert(not table.concat(GameTooltip.lines,"\n"):find("Anna")) N.cfg.stockTip=true
    -- Gold history
    me.gold[math.floor(W.now/86400)-8]=100000 local _,change=K.gold(7) assert(change==23456)
    -- Page: every character, the account bank and the search
    slash("charaktere") drain() assert(U.page=="characters" and shown("Anna") and shown("Bert"))
    pages("characters",{N.characterKey(),a,b,"vault"})
    local entry for _,e in ipairs(U.characters.left.pools.input) do if e:IsVisible() then entry=e end end
    entry:Type("leinen") W.flush() assert(shown(L("findTitle")) and shown(N.name("i",2589)) and entry:HasFocus())
    settle() assert(entry:HasFocus() and entry:GetText()=="leinen","updates do not interrupt typing")
    entry:Type("gibtesnicht") W.flush() assert(shown(L("findNone"))) entry:Type("") W.flush()
    -- Item page lists every place
    U.open("i",2589) assert(shown(L("stockTitle")) and shown("Anna:"))
    -- Deleting asks once more and keeps settings
    N.account.characters[a].settings={theme="contrast"}
    U.show("characters") U.characters.select(a) button(L("forgetCharacter")):Click() assert(N.account.characters[a].stock) button(L("deleteSure")):Click()
    assert(not N.account.characters[a].stock and N.account.characters[a].settings and not shown("Anna"))
    K.forget(N.characterKey()) assert(me.stock,"the own character cannot be deleted")
    -- Combat: nothing is read, everything follows afterwards
    W.combat=true bags({{2589,1}}) settle() assert(K.count(2589).bags==20) W.combat=false W.event("PLAYER_REGEN_ENABLED") W.flush() assert(K.count(2589).bags==1)
    -- Switched off: nothing is recorded or shown
    for _,m in ipairs({"characters","crafting","economy"}) do N.setModule(m,false) end
    local before=me.stock.bags.t W.now=W.now+100 settle() assert(me.stock.bags.t==before and #K.list()==0 and not U.available("characters"))
    U.open("i",2589) assert(not shown(L("stockTitle")) and not shown(L("marketTitle")))
    clean()
    -- The next login starts with the known bank
    N.setModule("characters",true) assert(K.count(2592).bank==40)
end
function cases.economy()
    bags({{2589,20},{25,1,true},{2592,5}}) trades(197,164,185)
    local L,U,B=ready()
    local E=N.economy
    for text,v in pairs({["1g 20s"]=12000,["2G 5K"]=20005,["35 s"]=3500,["1g2s3c"]=10203}) do assert(E.parse(text)==v,text) end
    for _,text in ipairs({"","abc","12","g","1g x","-5s","0c"}) do assert(E.parse(text)==nil,text) end
    assert(E.parse(N.money(123456))==123456 and E.price(2589)==nil and next(N.account.books[E.market()].seen)==nil)
    -- Results of own searches are noted, the lowest price of one evening counts
    local function browse(list) W.auction={} for i,v in ipairs(list) do W.auction[i]={itemKey={itemID=v[1]},minPrice=v[2],totalQuantity=v[3] or 1} end W.event("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") W.tick() W.flush() W.tick() W.flush() end
    W.map=1453 W.event("AUCTION_HOUSE_SHOW")
    browse({{2589,150},{2589,140},{2592,900},{4306,0},{19019,5,0}})
    assert(E.price(2589).v==140 and E.price(2589).by=="seen" and E.price(2589).age<.05 and E.price(2592).v==900 and not E.price(4306) and not E.price(19019))
    browse({{2589,170}}) assert(E.price(2589).v==140) W.now=W.now+2*86400 E.changed() assert(math.floor(E.price(2589).age+.05)==2) browse({{2589,170}}) assert(E.price(2589).v==170)
    W.commodity=1234 W.event("COMMODITY_SEARCH_RESULTS_UPDATED",2592) W.flush() assert(E.price(2592).v==1234)
    -- Neutral houses and the switch
    W.map=1446 W.event("AUCTION_HOUSE_SHOW") browse({{2589,1}}) assert(E.price(2589).v==170) W.map=1453 W.event("AUCTION_HOUSE_SHOW")
    N.cfg.watch=false browse({{2589,1}}) assert(E.price(2589).v==170) N.cfg.watch=true
    -- Auctionator, the choice of source and the own price
    Auctionator={API={v1={GetAuctionPriceByItemID=function(_,id) return id==2589 and 200 or nil end,GetAuctionAgeByItemID=function() return 5 end}}} E.changed()
    assert(E.price(2589).by=="seen","the fresher source wins") N.cfg.price="auctionator" E.changed() assert(E.price(2589).v==200 and E.price(2589).age==5 and not E.price(2592)) N.cfg.price="auto" E.changed()
    E.setOwn(2589,77) assert(E.price(2589).by=="own" and E.price(2589).v==77) E.setOwn(2589) assert(E.price(2589).by=="seen")
    -- The field on the item page takes the finished text only
    U.open("i",2589) assert(shown(L("marketTitle")))
    local field for _,e in ipairs(B.flow.pools.input) do if e:IsVisible() then field=e end end
    field:Type("1s 5") field:Type("1s 50k") assert(not E.book().own[2589]) field:fire("OnEnterPressed") W.flush() assert(E.book().own[2589]==150 and field:GetText()==N.money(150))
    field:Type("quatsch") field:ClearFocus() W.flush() assert(E.book().own[2589]==150 and field:GetText()==N.money(150))
    field:Type("") U.open("i",25) W.flush() assert(E.book().own[2589]==nil,"leaving the page keeps the input")
    -- Vendors: unlimited confirmed offers first
    for id,rel in pairs(N.whole("i").rel.i) do local v=rel.v and E.vendor(id) if v then assert(v.v>0 and N.row("n",v.npc)) if not v.limited then for _,_,_,rest in N.links(rel.v) do local c=N.cells(rest) if c[6]~="r" and c[1] and not c[3] and not c[5] then assert(not v.reference or N.player.side) end end end end end
    -- Without every price there is no cost and no profit
    local recipe for id,r in pairs(N.whole("r").rows.r) do if r[3]==197 and r[8] and #E.mats(id)==1 and E.mats(id)[1][1]==2589 then recipe=id break end end
    local item,need,made=N.row("r",recipe)[8],E.mats(recipe)[1][2],N.row("r",recipe)[9] or 1
    Auctionator=nil E.book().seen={} E.changed() local v=E.recipe(recipe) assert(not v.profit and v.missing[1]==2589)
    E.setOwn(2589,100) E.setOwn(item,5000) v=E.recipe(recipe)
    assert(v.cost==100*need and math.abs(v.market-5000*made*.95)<.01 and math.abs(v.profit-(5000*made*.95-100*need))<.01)
    assert(E.cost(item).way=="market","an unknown recipe is no way to get an item")
    N.char.recipes[recipe]=true E.changed() assert(E.cost(item).way=="craft" and math.abs(E.cost(item).v-100*need/made)<.01)
    -- No circle of recipes traps the calculation
    for id in pairs(N.whole("r").rows.r) do N.char.recipes[id]=true end E.changed()
    local n=0 for id in pairs(N.whole("i").rows.i) do local c=E.cost(id) if c then assert(c.v>0 and c.v<1e9) n=n+1 end end assert(n>500)
    -- Pages
    slash("wirtschaft") pages("economy",{"profit","sell","farm","prices"})
    U.economy.select("profit") drain() assert(shown(L("profitGain")) or shown(L("profitLoss")))
    local list=E.profitList assert(list.known>300 and #list.list>0 and list.unpriced>0) for _,v in ipairs(list.list) do assert(N.player.skills[N.row("r",v.id)[3]],"a recipe of another profession") end for i=2,#list.list do assert(list.list[i-1].profit>=list.list[i].profit) end
    -- Selling: bound items go to vendors, planned materials are kept back
    local s=E.sales() for _,e in ipairs(s) do if e.bound then assert(e.market==0) end if e.id==2589 then assert(math.abs(e.market-20*100*.95)<.01) end end
    N.craft.need(2589,5) for _,e in ipairs(E.sales()) do assert((e.id==2589)==(e.keep==true)) end
    U.economy.select("farm") drain() assert(#E.farmList>5) for i=2,#E.farmList do assert(E.farmList[i-1].value>=E.farmList[i].value) end
    -- Markets are separate, old notes disappear at login
    local first=E.market() W.unit.faction="Horde" N.character() assert(E.market()~=first and not E.book().own[2589]) W.unit.faction="Alliance" N.character()
    E.note({[25]=10}) W.now=W.now+50*86400 E.note({[2592]=10}) E.start() assert(not E.book().seen[25] and E.book().seen[2592])
    N.setModule("economy",false) assert(not U.available("economy")) W.event("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") W.tick() W.flush()
    clean()
end
function cases.crafting()
    bags({{2589,20},{2840,3}}) trades(164,186,185)
    local L,U,B=ready()
    local C,E,K=N.craft,N.economy,N.stock
    slash("berufe") drain() assert(U.page=="crafting" and shown(L("queueEmpty")) and shown("Schmiedekunst"))
    -- One recipe whose material another known recipe makes: bronze bars need copper and tin bars
    local bronze for id,r in pairs(N.whole("r").rows.r) do if r[8]==2841 then bronze=id end end
    local deep for id,r in pairs(N.whole("r").rows.r) do local m=E.mats(id) if r[3]==164 and #m==1 and m[1][1]==2841 then deep=id break end end
    assert(bronze and deep)
    local need,per=E.mats(deep)[1][2],N.row("r",bronze)[9] or 1
    C.add(deep,2) local plan=C.plan()
    local function line(id) for _,e in ipairs(C.plan().lines) do if e.id==id then return e end end end
    assert(line(2841).missing==2*need and #plan.steps==1)
    N.char.recipes[bronze]=true C.changed() assert(line(2841).missing==0 and line(2841).made==2*need and #C.plan().steps==2 and C.plan().steps[1].r==bronze)
    local times=math.ceil(2*need/per) assert(C.plan().steps[1].n==times and line(2840).need==times and line(2840).own==math.min(3,times))
    N.cfg.subcraft=false C.changed() assert(line(2841).missing==2*need) N.cfg.subcraft=true C.changed()
    -- Stock is only used once, twinks and the account bank count
    twin("Anna",{level=30,skills={[164]=200},stock={bags={t=1,items={[2841]=2}}}}) C.changed() assert(line(2841).away==2)
    N.account.vault={t=1,items={[2841]=1}} C.changed() assert(line(2841).away==3) N.account.vault=nil N.account.characters["Anna-Realm"]=nil C.changed()
    assert(C.possible(deep)==0)
    -- Buttons of the list
    U.crafting.select("queue") button("+5"):Click() assert(C.entry(deep).n==7) button("-1"):Click() assert(C.entry(deep).n==6)
    -- Shopping list by source, hand-over to Auctionator
    local thread for id in pairs(N.whole("i").rel.i) do local v=E.vendor(id) if v and not v.limited and not v.reference and v.v<200 then thread=id break end end
    C.need(thread,4) C.need(765,10) E.setOwn(2841,900)
    local groups,all=C.shopping() assert(#all>=2)
    local function inside(g,id) for _,e in ipairs(groups[g]) do if e.id==id then return e end end end
    assert(inside("vendor",thread) and inside("gather",765),"silverleaf without a price is gathered")
    E.setOwn(765,50) groups=C.shopping() assert(inside("market",765).cost==500)
    local sent Auctionator={API={v1={GetAuctionPriceByItemID=function() end,ConvertToSearchString=function(_,t) return t.searchString.."/"..t.quantity end,CreateShoppingList=function(who,name,list) sent={who,name,list} end}}}
    U.crafting.select("buy") button(L("sendAuctionator")):Click() assert(sent[2]=="Forever Nexus" and #sent[3]==#all)
    Auctionator=nil U.crafting.refresh()
    -- Routes: complete, in order, only with reachable recipes
    local pagesList={"queue","buy","pairs",164}
    for _,skill in ipairs(C.skills) do
        for _,from in ipairs({1,140,290}) do
            N.player.skills[skill]=from
            local route=C.route(skill,300,function() end) drain() route=route or C.route(skill,300,function() end)
            local at=from
            for _,s in ipairs(route.list) do
                local r=s.r and N.row("r",s.r)
                assert(s.from==at and s.to>s.from and (s.gap or s.crafts>=s.to-s.from and r[3]==skill and N.learnAt(r)<=s.from and s.from<r[7] and not C.slow[s.r] and (s.how~="book" or s.book) and (not s.cost or s.priced)),skill.." "..at)
                at=s.to
            end
            assert(at==300,skill..": every rank is a step or a named gap")
        end
    end
    N.player.skills={[164]=100,[182]=120,[186]=90,[333]=60}
    for _,k in ipairs({182,186,333}) do pagesList[#pagesList+1]=k end
    pages("crafting",pagesList)
    -- Gathering: every zone has reachable nodes, a tour visits each point once
    for _,skill in ipairs({182,186}) do
        local fields=C.fields(skill) assert(#fields>5)
        for _,z in ipairs(fields) do
            for o in pairs(z.nodes) do assert((N.row("o",o)[4] or 1)<=N.player.skills[skill]) end
            local tour,seen=C.tour(z.zone,z.nodes),{}
            assert(#tour>0 and #tour<=60)
            for _,p in ipairs(tour) do assert(not seen[p]) seen[p]=true end
        end
        C.travel(fields[1].zone,fields[1].nodes) assert(W.point.uiMapID==fields[1].zone)
        local first=W.point.x..W.point.y
        if #C.trip.points>1 then C.go(1) assert(W.point.x..W.point.y~=first) C.go(-1) assert(W.point.x..W.point.y==first) end
        U.crafting.select(skill) button(L("showMap")):Click() assert(WorldMapFrame:IsVisible() and WorldMapFrame.id==fields[1].zone and #WorldMapFrame.pins>0)
        button(L("tripEnd")):Click() assert(not C.trip)
    end
    for _,class in ipairs({1,8,11}) do be(class,60) local list=C.pairs() assert(#list>=5) for _,c in ipairs(list) do assert(c.share<=1 and (not c.partner or N.advisor.primary[c.partner])) end end
    be(1,60)
    -- Take over a route, clear both lists
    N.player.skills={[164]=100} U.crafting.select(164) drain() button(L("routeAll")):Click() assert(#C.queue()>1 and U.crafting.key=="queue")
    button(L("listsClear")):Click() assert(#C.queue()==0 and next(E.book().need)==nil)
    -- Record pages
    U.open("r",deep) assert(shown(L("costTitle"))) button("+5"):Click() assert(C.entry(deep).n==5) button(L("queueRemove")):Click() assert(not C.entry(deep))
    U.open("i",2841) button("+20"):Click() assert(E.book().need[2841]==20) button(string.format(L("buyRemove"),20)):Click() assert(not E.book().need[2841])
    N.setModule("crafting",false) U.open("r",deep) assert(not shown(L("queueTitle"))) clean()
end
-- What the assistant says about it
function cases.advice()
    bags({{2589,30},{2589,1},{25,1,true}}) trades(197,164,185)
    local L,U,B=ready()
    local A,C,E=N.advisor,N.craft,N.economy
    be(1,60)
    local recipe for id,r in pairs(N.whole("r").rows.r) do if r[8] and #E.mats(id)==1 and E.mats(id)[1][1]==2589 then recipe=id break end end
    N.char.recipes[recipe]=true C.add(recipe,1) C.need(765,5)
    local book,taught
    for id,rel in pairs(N.whole("i").rel.i) do local r=N.row("i",id) if rel.t and r[6]==9 and r[14]~=1 then for _,_,q in N.links(rel.t) do book,taught=id,q end if book then break end end end
    W.slots[0][4]={itemID=book,stackCount=1}
    W.size[0]=6
    twin("Anna",{level=30,skills={[N.row("r",taught)[3]]=300},recipes="1",stock={bags={t=1,items={[765]=5}},mail={t=W.now,items={[25]=1},count=2,expires=W.now+86400}}})
    settle() slash("") drain()
    local function find(key) for _,e in ipairs(A.list) do if e.key==key then return e end end end
    A.reset() U.show("dashboard") drain()
    local keys={} for _,e in ipairs(A.list) do keys[#keys+1]=e.key assert(not e.title:find("nil") and not (e.reason or ""):find("nil") and not e.title:find("_")) end
    for _,key in ipairs({"craft"..recipe,"fetch765","mailAnna-Realm","book"..book,"bags"}) do assert(find(key),key.." missing in "..table.concat(keys," ")) end
    find("mailAnna-Realm").go() assert(U.page=="characters" and U.characters.key=="Anna-Realm")
    find("craft"..recipe).go() assert(U.page=="crafting" and U.crafting.key=="queue")
    find("bags").go() assert(U.page=="economy" and U.economy.key=="sell") drain()
    clean()
end
-- Saved data of v0.3.0
function cases.phasethree()
    ForeverNexusDB={schema=2,setup="0.3.0-alpha",lastVersion="0.3.0-alpha",settings={language="deDE",theme="forever",modules={quests=false}},builds={},characters={["Other-Realm"]={name="Other",class="MAGE",level=20}}}
    ForeverNexusCharacter={schema=2,known=true,favorites={i19019=true},play={spec=11}}
    start(N)
    local D=N.ui.setup
    assert(D.mode=="news" and shown(N.L("mod_economy_tip")) and not shown(N.L("mod_guides_tip")) and N.cfg.theme=="forever" and not N.enabled("quests") and N.enabled("economy") and N.char.favorites.i19019 and N.char.play.spec==11)
    button(N.L("newsSetup")):Click()
    local keys={} for _,s in ipairs(D.list) do keys[#keys+1]=s.key end
    assert(table.concat(keys," ")=="economy modules finish",table.concat(keys," "))
    layout(D.frame,D.flow) D.quick() D.finish()
    assert(#N.stock.list()==1,"characters without a record are not shown") slash("characters") drain() clean()
end
-- Damaged economy data must not stop the login
-- Error notes, report, resets and resource display
function cases.support()
    W.unit.name,W.unit.surname,W.unit.realm="Tarlan","Eschenfels",""
    local L,U=ready()
    local P=N.support
    assert(#P.notes()==0)
    slash("settings") U.settings.show("support") layout(U.root,U.settings.flow) assert(shown(L("errorNone")) and shown(N.version) and shown(N.issues)==nil)
    -- Notes are cleaned, counted and limited
    for _=1,3 do P.record("Interface/AddOns/ForeverNexus/Gear.lua:12: Tarlan Eschenfels C:\\Users\\Max\\WoW\\x.lua mail a.b@example.org |cffff0000red|r") end
    local e=P.notes()[1]
    assert(#P.notes()==1 and e.n==3 and e.version==N.version)
    assert(e.text:find("ForeverNexus/Gear.lua:12",1,true) and e.text:find("<name>",1,true) and e.text:find("x.lua",1,true) and e.text:find("red",1,true),e.text)
    for _,bad in ipairs({"Tarlan","Eschenfels","Max","Users","example","|c"}) do assert(not e.text:find(bad,1,true),bad.." in "..e.text) end
    for i=1,30 do P.record("error "..i) end assert(#P.notes()==20 and P.notes()[1].text=="error 30")
    P.forget() assert(#P.notes()==0)
    -- Protected calls and warnings of this add-on only
    local old=N.debug N.debug=function(m,f) if f then P.record(m) end end
    W.event("ADDON_ACTION_BLOCKED","OtherAddon","Foo()") W.event("ADDON_ACTION_BLOCKED","ForeverNexus","Bar()") W.event("LUA_WARNING","x in ForeverNexus/Map.lua")
    N.debug=old assert(#P.notes()==2 and P.notes()[2].text:find("Bar()",1,true))
    -- The report holds what helps and nothing personal
    N.economy.setOwn(2589,4711)
    local report=P.report()
    for _,need in ipairs({"Forever Nexus "..N.version,"16001","Database 20","ForeverNexus_Data","class WARRIOR","Functions on: items","Errors: 2","Settings changed: language=deDE"}) do assert(report:find(need,1,true),need.."\n"..report) end
    for _,bad in ipairs({"Tarlan","Eschenfels","4711"}) do assert(not report:find(bad,1,true),bad) end
    U.settings.show("support") button(L("reportMake")):Click() layout(U.root,U.settings.flow)
    local area=U.settings.flow.pools.area[1] assert(area:IsVisible() and area:GetText():find("Errors: 2",1,true))
    button(L("reportHide")):Click() assert(not area:IsVisible())
    button(L("errorForget")):Click() assert(#P.notes()==0 and shown(L("errorNone")))
    -- Measuring is off until somebody asks
    N.gear.request() drain() assert(next(N.usage)==nil)
    N.cfg.measure=true N.gear.reset() N.gear.request() drain() assert(N.usage.ratings and N.usage.ratings.n>0) U.settings.show("support") assert(shown(L("mod_ratings")))
    N.cfg.measure=false
    UpdateAddOnMemoryUsage=function() end GetAddOnMemoryUsage=function(f) return f=="ForeverNexus" and 2048 or 1024 end
    button(L("usageRead")):Click() assert(shown("6.0 MB")) UpdateAddOnMemoryUsage,GetAddOnMemoryUsage,U.settings.memory=nil
    -- A function goes back to its defaults after the second click, data stays
    N.cfg.layers.herb,N.cfg.waypoint=true,"native" N.setModule("map",false) N.toggleFavorite("i",25)
    local function part() for _,b in ipairs(U.settings.flow.pools.buttons and {} or {}) do end return button(L("mod_map"),U.settings.frame) end
    U.settings.show("support") part():Click() assert(not N.enabled("map")) button(L("resetSure")):Click()
    assert(N.enabled("map") and not N.cfg.layers.herb and N.cfg.waypoint=="auto" and N.favorite("i",25) and shown(string.format(L("resetDone"),L("mod_map"))))
    N.char.gearFor="pvp" N.char.wish[19019]=true P.reset("ratings") assert(N.char.gearFor==nil and N.char.wish[19019])
    N.cfg.filters={["items.quality"]=4,["quests.zone"]=1429} P.reset("items") assert(not N.cfg.filters["items.quality"] and N.cfg.filters["quests.zone"]==1429)
    for _,m in ipairs(N.moduleOrder) do P.reset(m.key) end
    N.cfg.theme="nature" U.settings.show("support") button(L("resetAll")):Click() assert(N.cfg.theme=="modern")
    -- Packages of another release are named
    W.versions={ForeverNexus_World="0.4.0-alpha"} U.settings.show("support") assert(shown(L("problem_packVersion"))) W.versions=nil
    clean()
end
-- Forever names no realm. First name, surname and ruleset make a character.
function cases.identity()
    W.unit.name,W.unit.surname,W.unit.realm="Tarlan","Eschenfels",""
    ForeverNexusDB={schema=2,setup=W.version,lastVersion=W.version,settings={language="deDE"},
        characters={["Tarlan-"]={name="Tarlan",class="WARRIOR",level=40,stock={bank={t=1,items={[19019]=1}}}},["Other-"]={name="Other",class="MAGE",level=10}},
        books={["-A"]={own={[2589]=5},seen={[2589]=5e6},queue={{r=2963,n=2}},need={[25]=3}}}}
    ForeverNexusCharacter={schema=2,known=true}
    Enum=Enum or {} local old=Enum.GameRule
    Enum.GameRule={HardcoreRuleset=1,RPRuleset=2,PvPRuleset=3}
    C_GameRules={IsGameRuleActive=function(r) return r==3 end}
    start(N)
    assert(N.world()=="PvP" and N.characterKey()=="Tarlan Eschenfels-PvP")
    local e=N.account.characters[N.characterKey()] assert(e and e.stock.bank.items[19019]==1 and not N.account.characters["Tarlan-"] and N.account.characters["Other-"])
    local book=N.account.books["PvP-A"] assert(book and book.queue[1].r==2963 and book.need[25]==3 and not next(book.seen) and not next(book.own),"prices of an unknown market are not taken over")
    C_GameRules={IsGameRuleActive=function(r) return r~=1 end} assert(N.world()=="RP-PvP")
    C_GameRules={IsGameRuleActive=function(r) return r==1 end} assert(N.world()=="Hardcore")
    C_GameRules=nil assert(N.world()=="") W.unit.realm="CAMWOWUS2Realm10RP" assert(N.world()=="RP") W.unit.realm="CAMWOWUS2Realm10" assert(N.world()=="Normal")
    W.unit.realm="Razorfen" assert(N.world()=="Razorfen") W.unit.surname="Razorfen" assert(N.characterKey()=="Tarlan-Razorfen","an answer with the realm is no surname")
    Enum.GameRule=old
    clean()
end
-- Other add-ons with and without their interfaces
function cases.compat()
    local L,U=ready()
    local function open(id) U.open("q",id) end
    local quest=next(N.whole("q").rows.q) W.quests.active[quest]=true
    open(quest) assert(not shown(L("questieFocus")))
    local focus
    Questie={API={isReady=false,SetFocusQuest=function(id) focus=id return true end}} assert(N.addonState("questie")~="ready")
    Questie.API.isReady=true assert(N.addonState("questie")=="ready") open(quest) button(L("questieFocus")):Click() assert(focus==quest)
    Questie.API.SetFocusQuest=function() error("broken") end assert(N.focusQuest(quest)==false)
    N.setIntegration("questie",false) open(quest) assert(not shown(L("questieFocus")))
    Questie={} assert(N.addonState("questie")~="ready") Questie=nil
    -- The unverified price interface waits for the player
    local E,asked=N.economy,0
    TSM_API={GetCustomPriceValue=function(source,item) asked=asked+1 return item=="i:2589" and source=="DBMarket" and 333 or nil end}
    E.changed() assert(E.price(2589)==nil and asked==0 and N.addonState("tsm")=="ready" and not N.integration("tsm"))
    N.setIntegration("tsm",true) assert(E.price(2589).v==333 and E.price(2589).by=="tsm" and E.priceNote(E.price(2589))) assert(E.price(25)==nil)
    TSM_API.GetCustomPriceValue=function() error("broken") end E.changed() assert(E.price(2589)==nil) TSM_API=nil E.changed() assert(E.price(2589)==nil)
    -- Every known add-on has texts, quiet ones only appear when installed
    slash("settings") U.settings.show("addons") layout(U.root,U.settings.flow)
    for _,a in ipairs(N.addons) do assert(L("addon_"..a.key)~="addon_"..a.key,a.key) if a.quiet then assert(not shown(a.folder)) end end
    W.installed["Details"]=true W.loaded["Details"]=true U.settings.show("addons") assert(shown("Details")) W.installed["Details"]=nil W.loaded["Details"]=nil
    clean()
end
-- Packages open in parts, without a difference in the content
function cases.unpack()
    ready()
    local d=N.pack("n")
    local left=d.left.n assert(left>10 and next(d.rows.n)==nil)
    assert(N.row("n",197)[1]=="Marshal McBride" and d.left.n==left-1 and N.row("n",197) and d.left.n==left-1)
    assert(N.row("n",1)==nil or true) assert(N.row("n",999999999)==nil and N.row("n","x")==nil)
    assert(not N.warm("n",0) or d.left.n==0) N.whole("n")
    local n=0 for id,r in pairs(d.rows.n) do n=n+1 assert(r[1] and d.rel.n[id]~=5) end
    assert(n==N.coverage.npcs.count and d.left.n==0 and getmetatable(d.rows.n)==nil)
    -- A damaged part is reported once and never breaks a page
    local before=N.debug local told={} N.debug=function(m,f) if f then told[#told+1]=m end end
    local q=N.pack("q") local chunk for _,c in ipairs(q.chunks.q) do if c[3] then chunk=c end end chunk[3]="this is no Lua"
    assert(N.row("q",chunk[1])==nil and N.row("q",chunk[1])==nil and #told==1) N.whole("q") N.debug=before
    -- A package of another release is refused
    W.loaded["ForeverNexus_Guides"]=nil ForeverNexusGuides=nil
    clean()
end
function cases.damaged()
    ForeverNexusDB={schema=2,setup=W.version,lastVersion=W.version,settings={language="deDE",price="x",watch=3},vault={items={[25]="a",x=2}},
        books={["Realm-A"]={own={[25]=-3,a=4,[2589]=12},seen="x",queue={{r="a"},{r=2963,n=2},5},need={[25]=0/0,[2589]=3}},[5]=1},
        characters={["A-Realm"]={name="A",seen="x",stock=5,gold=3,recipes=7,skills="a"},["B-Realm"]={name="B",seen=5,realm="Realm",side=1,money="x",stock={bags={items=4},bank={t=1,items={[25]=2,b=3}}},skills={[164]="x",[197]=40}}}}
    ForeverNexusCharacter={schema=2,known=true}
    start(N)
    assert(N.cfg.price=="auto" and N.cfg.watch==true and N.economy.book().own[2589]==12 and not N.economy.book().own[25] and N.economy.book().need[2589]==3)
    slash("characters") drain() for _,c in ipairs(N.stock.list()) do N.ui.characters.select(c.key) end
    slash("economy") drain() slash("professions") drain() N.ui.open("i",25) clean()
end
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
    assert(table.concat(keys," ")=="assistant economy modules finish",table.concat(keys," "))
    layout(D.frame,D.flow) assert(shown(L("spec")))
    button(L("start_search")):Click() button("Furor"):Click() assert(N.char.play.spec==12 and N.cfg.start=="search")
    button(L("next")):Click() layout(D.frame,D.flow) button(L("next")):Click() button(L("next")):Click() assert(shown("Furor")) button(L("finishOpen")):Click()
    assert(U.page=="search" and N.account.setup==N.version)
    clean()
end

-- Phase 6: every fixed bug has its check here --------------------------------
-- Quests, sources, saved entries and background work
function cases.fixes()
    ForeverNexusDB={schema=2,setup=W.version,lastVersion=W.version,settings={language="deDE"},errors={{text="alt"},{text="kaputt",n="x",at="y",version=5},7}}
    ForeverNexusCharacter={schema=2,known=true,favorites={[true]=true,i25=true,x=true,["i1 2"]=true},recipes={[2963]=true,a=true,[5]="x"},wish={[25]=true,x=true},hidden={a="x",b=5}}
    start(N)
    local L,U,B=N.L,N.ui,N.ui.browser
    assert(next(N.char.favorites)=="i25" and not next(N.char.favorites,"i25") and next(N.char.recipes)==2963 and not next(N.char.recipes,2963))
    assert(next(N.char.wish)==25 and not next(N.char.wish,25) and next(N.char.hidden)=="b" and not next(N.char.hidden,"b"))
    slash("help") assert(U.page=="settings" and U.settings.tab=="support") clean() U.show("favorites") drain() assert(#B.results==1)
    -- A prerequisite in the log is not a finished one
    local quest,before
    for id,rel in pairs(N.whole("q").rel.q) do local r=N.row("q",id) if rel.all and not rel.any and r[5]~=2 and not r[6] and not r[7] and not r[14] then quest=id break end end
    for _,_,q in N.links(N.rel("q",quest).all) do if before then W.quests.done[q]=true else before=q end end
    W.quests.active[before]=true local ok,why=N.questBlock(quest) assert(ok==false and why=="before","an accepted prerequisite does not count")
    W.quests.ready[before]=true assert(N.questBlock(quest)==false) W.quests.active,W.quests.ready={},{} W.quests.done[before]=true assert(N.questBlock(quest)==true) W.quests.done={}
    -- The named source suits the character. Others are marked.
    local seen={own=0,other=0,reference=0}
    for id,rel in pairs(N.whole("i").rel.i) do
        if rel.v and not rel.d and not rel.skin then
            local good,clear
            for _,_,npc,rest in N.links(rel.v) do local row=N.row("n",npc) if row and not (row[9] and not row[9]:find("A",1,true)) then good=true if N.cells(rest)[6]~="r" then clear=true end end end
            local line=N.sourceLine(id)
            local horde,unsure=line:find(N.label("side",2),1,true)~=nil,line:find(L("reference"),1,true)~=nil
            assert(horde==not good,id..": "..line) if good then assert(unsure==not clear,id..": "..line) end
            seen.own=seen.own+(good and 1 or 0) seen.other=seen.other+(horde and 1 or 0) seen.reference=seen.reference+(unsure and 1 or 0)
        end
    end
    assert(seen.own>100 and seen.other>10 and seen.reference>10)
    -- Recipes of a given up profession
    assert(N.recipeKnown(2963)~=true,"tailoring is not among the professions") N.player.skills[197]=40 assert(N.recipeKnown(2963)==true)
    N.player.skills={} assert(N.recipeKnown(2963)==true,"no skill list, no judgement")
    -- Without skills nobody is told to learn a profession
    local function advice() N.advisor.reset() N.advisor.request(function() end) drain() local out={} for _,e in ipairs(N.advisor.list) do out[e.key]=e end return out end
    assert(not advice().nojob) N.player.skills={[43]=5} assert(advice().nojob) N.character()
    -- Two pages wait for the same work
    U.show("dashboard") drain() N.gear.reset() N.advisor.reset() N.gear.current=nil
    U.show("dashboard") assert(N.busy("gear")) U.show("gear") assert(shown(L("working"))) drain() assert(not shown(L("working")) and N.gear.current,"the second page never got its answer")
    N.gear.reset() N.advisor.reset() N.gear.current,N.advisor.found,N.advisor.list=nil,nil,nil
    U.show("gear") U.show("dashboard") drain() assert(N.advisor.list and not shown(L("working")))
    -- A replaced job must not lose the page, and a broken one says so once
    clean()
    local plan=N.gear.plan N.gear.plan=function() error("broken plan") end N.gear.reset() N.gear.current=nil U.show("gear") drain()
    assert(shown(L("failed")) and #errors==1,#errors) U.refresh() drain() assert(#errors==1,"no endless repetition") errors={} N.gear.plan=plan N.gear.reset() U.refresh() drain() assert(not shown(L("failed")))
    -- A ring in the second slot promises no gain
    local ring for id,rel in pairs(N.whole("i").rel.i) do local r=N.row("i",id) if r[8]==11 and rel.st and (r[4] or 0)<=60 and N.gear.usable(id,r) and (N.gear.verdict(id) or {}).score then ring=id break end end
    W.gear[12]="item:"..ring N.character() N.gear.reset() N.gear.request(function() end) drain() assert(N.gear.verdict(ring).wearing)
    slash("") U.open("i",ring) GameTooltip:SetOwner(UIParent) W.tooltip(GameTooltip,{id=ring}) for _,line in ipairs(GameTooltip.lines) do assert(not line:find(N.gear.current.context.build.name,1,true),line) end
    -- Two result pages of equal size
    W.map=1453 W.event("AUCTION_HOUSE_SHOW") W.auction={{itemKey={itemID=2589},minPrice=10,totalQuantity=1}} W.event("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") W.event("AUCTION_HOUSE_BROWSE_RESULTS_ADDED",{{itemKey={itemID=2592},minPrice=20,totalQuantity=1}})
    for _=1,4 do W.tick() end W.flush() assert(N.economy.price(2589) and N.economy.price(2592),"a page of results got lost")
    -- No answer for the reagent bag
    local size=C_Container.GetContainerNumSlots C_Container.GetContainerNumSlots=function(bag) if bag==5 then return nil end return size(bag) end
    W.slots[0]={{itemID=2589,stackCount=3}} N.stock.own.bags={} N.stock.bags() assert(N.stock.own.bags[2589]==3) C_Container.GetContainerNumSlots=size
    -- Helpers must be in reach
    N.account.characters["Fern-Andere"]={name="Fern",class="MAGE",level=60,realm="Andere",side=1,seen=W.now,stock={bags={t=W.now,items={[2592]=50}}}}
    N.account.characters["Nah-Realm"]={name="Nah",class="MAGE",level=60,realm="Realm",side=1,seen=W.now-5,stock={bags={t=W.now,items={[2592]=50}}}}
    N.craft.need(2592,10) for _=1,3 do for _,e in pairs(advice()) do assert(not e.reason:find("Fern",1,true),e.reason) end end
    U.show("characters") U.characters.text="abc" for _,e in ipairs(N.advisor.list) do if e.key:find("^mail") then e.go() assert(U.characters.text=="") end end
    clean()
end
-- Typing, menus and searches while everything around them changes
function cases.typing()
    ForeverNexusDB={schema=2,setup=W.version,lastVersion=W.version,settings={language="deDE"}} ForeverNexusCharacter={schema=2,known=true}
    start(N)
    local L,U,B=N.L,N.ui,N.ui.browser
    slash("") U.show("items") drain() U.open("i",2589)
    local function field() for _,e in ipairs(B.flow.pools.input) do if e:IsVisible() then return e end end end
    local own=N.economy.book().own
    local e=field() e:Type("1s 5") e:SetCursorPosition(2)
    for _=1,3 do W.money=W.money+1 U.refresh() W.flush() drain() end
    assert(field():HasFocus() and field():GetText()=="1s 5" and field():GetCursorPosition()==2 and not own[2589],"a redraw interrupts typing")
    e=field() e:Type("1s 50k") e:fire("OnEnterPressed") W.flush() assert(own[2589]==150 and not field():HasFocus())
    field():Type("7g") U.open("i",25) W.flush() assert(own[2589]==70000 and not own[25],"the text went to another item")
    U.open("i",2589) field():Type("quatsch") field():ClearFocus() W.flush() assert(shown("quatsch") and own[2589]==70000) layout(U.root,B.flow)
    field():Type("") field():ClearFocus() W.flush() assert(not shown("quatsch") and own[2589]==nil)
    U.show("characters") local P=U.characters local find=P.left.pools.input[1] find:Type("lein") P.draw(true) assert(find:HasFocus() and find:GetText()=="lein") find:ClearFocus()
    -- Menus open and close with the same button, and with a click elsewhere
    U.show("items") drain() local b=B.filters[1]
    b:Click() assert(U.popup:IsShown()) b:Click() assert(not U.popup:IsShown(),"the second click closes the menu") b:Click() assert(U.popup:IsShown()) B.filters[2]:Click() assert(U.popup:IsShown() and U.popup.anchor==B.filters[2])
    W.over=U.popup W.event("GLOBAL_MOUSE_DOWN") assert(U.popup:IsShown()) W.over=B.filters[2] W.event("GLOBAL_MOUSE_DOWN") assert(U.popup:IsShown()) B.filters[2]:Click() assert(not U.popup:IsShown())
    b:Click() W.over=nil W.event("GLOBAL_MOUSE_DOWN") assert(not U.popup:IsShown()) U.menu(b,{},tostring,function() end) assert(not U.popup:IsShown())
    -- Nonsense in every field
    U.show("search") drain()
    for _,text in ipairs({"%","[","(","%b","^$","\\","|cff000000","ÄÖÜß","  ","\n","#","#0","#99999999999999999999","-1","1e9",("x"):rep(100),"\226\130","'\"","<script>",".*","nil"}) do
        B.entry:Type(text) drain() if B.results[1] then B.select(N.decode(B.results[1])) end
        find:Type(text) W.flush() assert(N.economy.parse(text)==nil,text)
    end
    B.type("") for _,v in ipairs({"","0","999","60"}) do U.show("items") B.ranges[1].low:Type(v) B.ranges[1].high:Type("1") drain() end B.reset:Click() drain()
    slash("%s %d [") slash("   ") slash("/fn") drain() clean()
end
-- Data packages missing one at a time, and all of them during combat
function cases.packages()
    ForeverNexusDB={schema=2,setup=W.version,lastVersion=W.version,settings={language="deDE",start="search"}} ForeverNexusCharacter={schema=2,known=true,favorites={i25=true,n197=true}}
    W.installed.ForeverNexus_World=nil
    start(N)
    local L,U,B=N.L,N.ui,N.ui.browser
    slash("wolf") drain() assert(#B.results>5 and B.count:GetText():find(L("partly"),1,true),"the other packages still answer") B.type("")
    U.show("favorites") drain() assert(#B.results==1,#B.results) U.show("npcs") drain() assert(#B.results==0) assert(shown(L("missing")))
    for _,page in ipairs(U.pageOrder) do U.show(page) drain() end
    W.installed.ForeverNexus_World=true U.root:Hide() slash("wolf") drain() assert(not B.count:GetText():find(L("partly"),1,true)) for _,c in ipairs(B.results) do N.decode(c) end
    clean()
end
function cases.fighting()
    ForeverNexusDB={schema=2,setup=W.version,lastVersion=W.version,settings={language="deDE",start="search"}} ForeverNexusCharacter={schema=2,known=true}
    start(N)
    local L,U,B=N.L,N.ui,N.ui.browser
    W.combat=true W.event("PLAYER_REGEN_DISABLED")
    slash("wolf") drain() assert(shown(L("combat")) and not next(W.loaded),"nothing loads during combat")
    for _,page in ipairs(U.pageOrder) do U.show(page) drain() end U.show("settings") for _,tab in ipairs(U.settings.tabs) do U.settings.show(tab) end
    for k in pairs(N.cfg.layers) do N.cfg.layers[k]=true end assert(#N.map.collect(1429)==0)
    U.show("search") B.type("wolf") B.search() drain()
    W.combat=false W.event("PLAYER_REGEN_ENABLED") W.flush() drain() assert(#B.results>5,"the search runs again after combat") assert(#N.map.collect(1429)>0,"the map stays empty after combat")
    W.combat=true for _,page in ipairs(U.pageOrder) do U.show(page) drain() end U.show("items") drain() for i=1,40 do if B.results[i] then B.select(N.decode(B.results[i])) end end W.combat=false
    clean()
end
-- Recommendations for all classes: nothing out of reach, nothing useless, nothing claimed that is not known
function cases.quality()
    local L=ready()
    local G,X=N.gear,N.talents
    -- Quests into raids are no easy source, their followers neither
    assert(G.questPlace(7491)=="raid" and G.questPlace(8062)=="raid" and not G.questPlace(783)) assert(G.origin(18404)=="raid") be(3,20) assert(G.origin(279910)=="later","level 1, but strength of level 60")
    local plans=0
    for _,class in ipairs(N.choices("gclass")) do
        for _,level in ipairs({10,14,25,38,47,60}) do
            local side=class~=2 and (class==7 or (class+level)%2==0) and "Horde" or "Alliance"
            W.unit.faction=side be(class,level) N.char.play={}
            for _,content in ipairs({"solo","dungeon","all"}) do
                local plan=G.plan({content=content}) plans=plans+1
                assert(plan.context.build.class==class and plan.context.build.use==(level<60 and "level" or "pve"),class.." "..level)
                for key,e in pairs(plan.slots) do
                    for _,b in ipairs(e.best) do
                        local r,text=N.row("i",b.id),G.sourceText(b)
                        local name=class.."/"..level.." "..key.." "..N.name("i",b.id).." "..b.origin.." "..tostring(text)
                        assert(G.content[content][b.origin] and G.usable(b.id,r,level) and (r[4] or 0)<=level and b.score>0,name)
                        assert(type(text)=="string" and text~="" and not text:find("nil",1,true),name)
                        local quest=b.quest and N.row("q",b.quest) if quest then assert(not quest[5] or quest[5]==N.player.side,name) end
                        if b.origin=="vendor" then assert(not text:find(N.label("side",3-N.player.side),1,true),name) end
                        if level<60 then assert((r[5] or 0)<=level+16,name) end
                        if class==3 and key=="ranged" then assert(r[7]==2 or r[7]==3 or r[7]==18,name) end
                        if content~="all" then assert(b.origin~="raid" and b.origin~="pvp" and not (b.origin=="listed" and (r[5] or 0)>=66),name) end
                    end
                end
            end
        end
    end
    assert(plans==162) W.unit.faction="Alliance"
    -- Any legal distribution, also half finished and mixed ones, gives an honest answer
    local seed=7 local function random(n) seed=(seed*1103515245+12345)%2147483648 return math.floor(seed/65536)%n+1 end
    local seen={}
    for _,class in ipairs(N.choices("gclass")) do
        local trees=X.trees(class)
        for round=1,24 do
            local want=({1,4,9,15,25,38,51})[(round-1)%7+1]
            local points,spent={},0 be(class,math.min(60,9+want))
            for _=1,2000 do
                if spent>=want then break end
                local tree=round%3==0 and random(3) or round%3==1 and 1+round%2 or random(10)<8 and 1 or 3
                local cell=trees[tree].cells[random(#trees[tree].cells)] if X.can(points,cell) then points[cell]=(points[cell] or 0)+1 spent=spent+1 end
            end
            assert(X.valid(class,points)) W.talents=points X.forget()
            local d,sums=X.detect(),X.sums(class,points) local top=math.max(sums[1],sums[2],sums[3])
            seen[d.certainty]=(seen[d.certainty] or 0)+1
            assert(d.spent==spent and sums[d.tree-class*10]==top)
            if d.certainty=="sure" then assert(top>=.6*spent and spent>=10) end
            if spent<5 then assert(d.certainty=="unclear") end
            local b,auto=X.build() assert(auto and b.class==class) local steps,extra=X.path(b,X.read())
            local have=N.copy(points) for _,id in ipairs(extra) do if type(id)=="number" then have[id]=nil end end
            for _,line in ipairs(X.why(b)) do assert(type(line[1])=="string" and not line[1]:find("nil",1,true)) end
        end
        -- A chosen role and direction win over everything worked out
        for _,role in ipairs({"tank","healer","dps"}) do
            local offers for _,b in ipairs(X.list(class)) do offers=offers or b.role==role and b.use=="pve" end
            be(class,60) N.char.play={role=role,content="pve"} if offers then assert(X.build().role==role,class.." "..role) end
            for _,b in ipairs(X.list(class)) do if b.role==role and b.use=="pve" then W.talents=X.points(b) N.char.play={} X.forget() local d=X.detect() assert(d.tree==b.tree and (d.role==role or d.roleOpen),b.name) assert(X.build().role==role or d.roleOpen,b.name) end end
        end
        local fights for _,b in ipairs(X.list(class)) do fights=fights or b.use=="pvp" end
        be(class,60) N.char.play={content="pvp"} if fights then assert(X.build().use=="pvp",class) end assert(G.purpose(nil,X.build())=="pvp")
        N.char.play={content="pve"} assert(X.build().use=="pve" and G.purpose(nil,X.build())~="pvp") N.char.play={}
    end
    assert(seen.sure and seen.likely and seen.unclear)
    clean()
end

-- Worn items without known values are not worth nothing: no percentage, no gain, no advice for the slot
function cases.unsure()
    local L,U=ready()
    local G,A=N.gear,N.advisor
    local function blank(key,good) for id in pairs(N.whole("i").rows.i) do local r=N.row("i",id) if G.byType[r[8]] and G.byType[r[8]][1]==key and not G.values(id) and ((r[3] or 1)>1)==good and N.title(r) then return id end end end
    local head,plain,ring=blank("head",true),blank("head",false),blank("finger",true)
    assert(head and plain and ring)
    local function wear(gear) be(1,40,nil,gear) G.reset() A.reset() slash("gear") drain() return G.current end
    local plan=wear({[1]="item:"..plain}) local e=plan.slots.head
    assert(not e.unsure and not e.vague and #e.upgrades>0,"a white item counts as nothing")
    local best=e.upgrades[1].id assert(G.verdict(best).gain>0)
    local possible=plan.possible
    plan=wear({[1]="item:"..head}) e=plan.slots.head
    assert(e.unsure and e.vague and plan.possible<possible and G.verdict(best).unsure and not G.verdict(best).gain)
    U.gear.select("head") drain() assert(shown(L("gearVague")) and shown(L("unknown")))
    U.open("i",best) assert(shown(L("wornVague"))) N.extendTooltip(GameTooltip,{id=best})
    slash("") U.show("dashboard") drain() for _,v in ipairs(A.list) do assert(v.key~="gearhead","no advice against an unknown item") end
    -- The client's item is not even in the database
    plan=wear({[1]="item:99999999"}) assert(plan.slots.head.vague)
    -- One known and one unknown ring: only the known one is compared
    local known for _,b in ipairs(G.best(plan.context,"finger",{worn={},count=10})) do known=b end
    plan=wear({[11]="item:"..ring,[12]="item:"..known.id}) e=plan.slots.finger
    assert(e.unsure and not e.vague and e.replace==12) for _,b in ipairs(e.upgrades) do assert(math.abs(b.gain-(b.score-e.worn[2].score))<.01) end
    clean()
end

-- Walks through the whole add-on once
local function walk(code)
    local U,B=N.ui,N.ui.browser
    if code then N.cfg.language=code end
    for _,event in ipairs({"PLAYER_LEVEL_UP","PLAYER_EQUIPMENT_CHANGED","SKILL_LINES_CHANGED","QUEST_ACCEPTED","TRADE_SKILL_LIST_UPDATE","TRAIT_CONFIG_UPDATED","PLAYER_TALENT_UPDATE","SPELLS_CHANGED","BAG_UPDATE_DELAYED","PLAYER_MONEY",
        "BANKFRAME_OPENED","PLAYERBANKSLOTS_CHANGED","BANKFRAME_CLOSED","MAIL_SHOW","MAIL_INBOX_UPDATE","MAIL_CLOSED","AUCTION_HOUSE_SHOW","AUCTION_HOUSE_BROWSE_RESULTS_UPDATED","AUCTION_HOUSE_CLOSED","UI_SCALE_CHANGED"}) do W.event(event) end
    W.event("COMMODITY_SEARCH_RESULTS_UPDATED",2592) W.event("ITEM_DATA_LOAD_RESULT",25,true) W.event("PLAYER_ENTERING_WORLD") W.flush()
    N.stock.start=nil N.gear.reset() N.advisor.reset() N.talents.forget() N.economy.changed()
    if not U.root or not U.root:IsShown() then slash("") end
    for _,page in ipairs(U.pageOrder) do U.show(page) drain() end
    for _,key in ipairs({"profit","sell","farm","prices"}) do U.show("economy") U.economy.select(key) drain() end
    U.show("settings") for _,tab in ipairs(U.settings.tabs) do U.settings.show(tab) end
    for _,v in ipairs({{"i",19019},{"i",2589},{"n",197},{"q",783},{"z",1429},{"g",9},{"d",N.whole("d").order.d.id[1]},{"r",N.whole("r").order.r.id[1]},{"o",N.whole("o").order.o.id[1]},{"t",N.whole("t").order.t.id[1]},{"a",N.whole("a").order.a.id[1]},{"b",N.whole("b").order.b.id[1]}}) do
        U.open(v[1],v[2]) drain() N.map.go(v[1],v[2]) N.map.show(v[1],v[2])
    end
    N.link() N.support.report() N.extendTooltip(GameTooltip,{id=25}) W.flush() drain()
end
-- Each function of the client: missing, silent, failing, or with an unexpected answer
local namespaces={"C_AuctionHouse","C_Bank","C_ClassTalents","C_Container","C_CreatureInfo","C_CurrencyInfo","C_GameRules","C_Item","C_Map","C_PlayerInfo","C_QuestLog","C_SkillInfo","C_SpecializationInfo","C_Spell","C_SpellBook","C_SuperTrack","C_Texture","C_TooltipInfo","C_TradeSkillUI","C_Traits","UiMapPoint","ChatFrameUtil"}
local globals={"UnitName","GetRealmName","GetNormalizedRealmName","UnitClass","UnitRace","UnitFactionGroup","UnitLevel","UnitStat","UnitArmor","GetProfessions","GetProfessionInfo","GetInventoryItemLink","GetInventoryItemID","GetBuildInfo","GetInboxNumItems","GetInboxHeaderInfo","GetInboxItem",
    "GetMoney","GetServerTime","UnitXP","UnitXPMax","GetXPExhaustion","GetAverageItemLevel","GetItemStats","IsShiftKeyDown","GetAddOnMemoryUsage","UpdateAddOnMemoryUsage"}
local function replace(make)
    local undo={}
    for _,name in ipairs(namespaces) do
        local t=_G[name]
        local list={} for key,fn in pairs(t or {}) do list[key]=fn end
        if t then for key,fn in pairs(list) do if type(fn)=="function" then undo[#undo+1]=function() t[key]=fn end t[key]=make(name.."."..key,fn) end end end
    end
    for _,name in ipairs(globals) do local fn=_G[name] if fn then undo[#undo+1]=function() _G[name]=fn end _G[name]=make(name,fn) end end
    return function() for _,fn in ipairs(undo) do fn() end end
end
local function hostile(make,after)
    ForeverNexusDB={schema=2,setup=W.version,lastVersion=W.version,settings={language="deDE",measure=true}} ForeverNexusCharacter={schema=2,known=true}
    local undo=replace(make)
    start(N) walk() walk("enUS") clean()
    -- The client recovers while the add-on is running, and fails again
    undo() walk("deDE") clean() assert(N.gear.current and N.advisor.list)
    replace(make) walk() clean()
    if after then after() end
end
function cases.silent() hostile(function() return function() end end) end
function cases.failing() hostile(function(name) return function() error(name.." is broken") end end) end
function cases.absent() hostile(function() end) end
function cases.wrong()
    local answers,n={"text",-1,true,{},0,"",1e12,false},0
    hostile(function() return function() n=n+1 return answers[n%#answers+1],answers[(n+3)%#answers+1],answers[(n+5)%#answers+1] end end)
end
-- Protected values: they look like numbers or texts, but every use fails
function cases.secret()
    local real,mark=type,{}
    local function trap() error("a secret value was used",2) end
    local function hide(kind) local v=newproxy(true) local m=getmetatable(v) for _,k in ipairs({"__add","__sub","__mul","__div","__mod","__unm","__lt","__le","__concat","__index","__call","__len","__tostring"}) do m[k]=trap end mark[v]=kind return v end
    function type(v) return mark[v] or real(v) end
    function issecretvalue(v) return mark[v]~=nil end
    local function cover(v,deep)
        local kind=real(v)
        if kind=="number" or kind=="string" then return hide(kind) end
        if kind=="table" and deep then local out={} for k,x in pairs(v) do out[k]=cover(x,true) end return out end
        return v
    end
    hostile(function(_,fn) return function(...)
        local out={fn(...)} for i=1,#out do out[i]=cover(out[i],true) end return unpack(out)
    end end)
    -- Only later answers are hidden
    replace(function(_,fn) return function(...) local out={fn(...)} for i=2,#out do out[i]=cover(out[i]) end return unpack(out) end end) walk() clean()
end
-- Hours of use: neither widgets nor memory grow
function cases.idle()
    ForeverNexusDB={schema=2,setup=W.version,lastVersion=W.version,settings={language="deDE"}} ForeverNexusCharacter={schema=2,known=true}
    start(N) walk() walk()
    local pins=WorldMapFrame.AcquirePin WorldMapFrame.AcquirePin=function() return {} end
    local function round() walk() N.ui.root:Hide() for _=1,20 do W.event("BAG_UPDATE_DELAYED") W.event("PLAYER_MONEY") W.event("QUEST_ACCEPTED") W.flush() end slash("") collectgarbage() collectgarbage() return #W.frames,collectgarbage("count") end
    round() local a,m=round() for _=1,4 do round() end local b,k=round()
    assert(a==b,"widgets grow: "..a.." -> "..b) assert(k-m<250,string.format("memory grows by %.0f KB",k-m))
    WorldMapFrame.AcquirePin=pins
    -- Nothing runs while the window is closed
    N.ui.root:Hide() for _,f in ipairs(W.frames) do assert(not (f.scripts and f.scripts.OnUpdate and f:IsVisible()) or f.kind=="Frame" and not f.parent) end
    W.tick() for _,f in ipairs(W.frames) do assert(not (f.scripts and f.scripts.OnUpdate and f:IsVisible()),"something keeps working") end
    clean()
end
-- Small and large screens, small and large type, both languages
function cases.screens()
    ForeverNexusDB={schema=2,setup=W.version,lastVersion=W.version,settings={language="deDE"}} ForeverNexusCharacter={schema=2,known=true}
    start(N) slash("")
    local U,B=N.ui,N.ui.browser
    for _,size in ipairs({{1024,768},{1366,768},{1280,1024},{1707,960},{1920,1080},{2560,1440},{3440,1440},{800,600}}) do
        UIParent.w,UIParent.h=size[1],size[2] W.event("DISPLAY_SIZE_CHANGED")
        for _,scale in ipairs({.65,1,1.5}) do
            N.cfg.scale=scale U.place()
            local s=U.root:GetScale() assert(U.root.w*s<=size[1] and U.root.h*s<=size[2] and s<=scale,"the window leaves the screen")
        end
    end
    for _,font in ipairs({10,16}) do
        N.theme.set("font",font)
        for _,code in ipairs({"enUS","deDE"}) do
            N.cfg.language=code U.relabel()
            for _,page in ipairs(U.pageOrder) do
                U.show(page) drain() local view=U.views[page]
                if view then if view.left then layout(U.root,view.left) end layout(U.root,view.right) else layout(U.root,B.flow) end
                readable(U.root,page.." "..code..font)
            end
            U.show("settings") for _,tab in ipairs(U.settings.tabs) do U.settings.show(tab) layout(U.root,U.settings.flow) readable(U.root,tab.." "..code..font) end
            for _,v in ipairs({{"i",19019},{"i",2589},{"n",197},{"q",783},{"z",1429}}) do U.open(v[1],v[2]) layout(U.root,B.flow) readable(U.root,v[1]..v[2].." "..code..font) end
            U.setup.open() for i=1,#U.setup.list do U.setup.index=i U.setup.render() layout(U.setup.frame,U.setup.flow) end U.setup.dismiss() U.setup.news() layout(U.setup.frame,U.setup.flow) U.setup.dismiss()
        end
    end
    clean()
end

if case=="dump" then return {W=W,N=N,start=start,drain=drain,ready=ready,slash=slash,be=be} end
assert(cases[case],case)()
clean()
io.write("ok ",case,string.format("  %.1f MB",collectgarbage("count")/1024),"\n")
