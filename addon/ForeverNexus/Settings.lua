local _, N = ...
local U, T, L = N.ui, N.theme, N.L
-- Entry lists for Flow.lua. The setup assistant shows the same sections.
local S = {tab="general"}
U.settings = S
S.tabs = {"general","design","modules","map","economy","addons","profile","support"}

local function toggle(key,after,note)
    return {t="toggle",label=L(key),note=note,value=N.cfg[key],set=function(v) N.cfg[key]=v if after then after() end end}
end
local function choice(key,values,prefix,after)
    local options={}
    for i,v in ipairs(values) do options[i]={v,L(prefix..v)} end
    return {t="choice",label=L(key),options=options,value=N.cfg[key],set=function(v) N.cfg[key]=v if after then after() end end}
end
local function steps(key,values,unit,after)
    local options={}
    for i,v in ipairs(values) do options[i]={v,unit(v)} end
    return {t="choice",label=L(key),options=options,value=N.cfg[key],set=function(v) N.cfg[key]=v after() end}
end
local function percent(v) return math.floor(v*100+.5).." %" end
local function relabel() N.forget() U.relabel() end

function S.language()
    local options={}
    for i,v in ipairs(N.languages) do options[i]={v[1],v[1]=="auto" and L("auto") or v[2]} end
    return {{t="choice",label=L("language"),options=options,value=N.cfg.language,note=L("languageNote"),
        set=function(v) N.cfg.language=v relabel() end}}
end
function S.design()
    local list={
        {t="text",text=L("preview"),role="muted"},{t="themes"},
        {t="swatches",label=L("accent"),options=T.accentOrder,value=N.cfg.accent,
            color=function(k) return T.accents[k] or T.current().accent end,name=function(k) return L("accent_"..k) end,
            set=function(k) T.set("accent",k) end},
        steps("font",{10,11,12,13,14,16},tostring,T.apply),
        steps("scale",{.65,.75,.85,1,1.15,1.3,1.5},percent,U.place),
        steps("alpha",{.5,.7,.85,1},percent,T.apply),
        {t="choice",label=L("layout"),options={{false,L("layout_full")},{true,L("layout_compact")}},value=N.cfg.compact,
            set=function(v) N.cfg.compact=v end},
        toggle("qualityText",nil,L("qualityNote")),
        {t="text",text=L("contrastNote"),role="muted",font="small"},
    }
    return list
end
-- since: only list functions that are newer than this version
function S.modules(since)
    local list={{t="text",text=L("modulesNote"),role="muted"}}
    for _,m in ipairs(N.moduleOrder) do
        local fresh=N.versionNumber(m.since)>N.versionNumber(since or "0.1.0")
        if not since or fresh and not m.planned then
            list[#list+1]={t="toggle",label=L("mod_"..m.key)..(m.planned and "  ("..L("later")..")" or since and "  ("..L("new")..")" or ""),
                note=L("mod_"..m.key.."_tip"),value=N.enabled(m.key),enabled=not m.planned,
                set=function(v) N.setModule(m.key,v) U.relabel() end}
        end
    end
    return list
end
function S.map()
    local options={{"auto",L("waypoint_auto")},{"native",L("waypoint_native")}}
    for _,key in ipairs({"tomtom","polestar"}) do
        local o={key,key=="tomtom" and "TomTom" or "Polestar",L("state_"..N.addonState(key))}
        o.enabled=N.integration(key)
        options[#options+1]=o
    end
    local list={{t="choice",label=L("waypointBy"),options=options,value=N.cfg.waypoint,set=function(v) N.cfg.waypoint=v end},
        {t="head",text=L("layers")}}
    for _,key in ipairs({"focus","dungeon","vendor","trainer","flight","quest","boss","herb","ore"}) do
        list[#list+1]={t="toggle",label=L("layer_"..key),value=N.cfg.layers[key],set=function(v) N.cfg.layers[key]=v N.map.refresh() end}
    end
    return list
end
-- Prices, saved stocks and crafting lists. Also a step of the setup.
function S.economy()
    local list={{t="text",text=L("economyText"),role="muted"}}
    if N.enabled("economy") then
        list[#list+1]=choice("price",{"auto","auctionator","tsm","seen"},"price_",N.economy.changed)
        list[#list+1]={t="text",text=L("state_"..N.addonState("auctionator")).."  ·  Auctionator",role="muted",font="small",after=8}
        list[#list+1]=toggle("watch",nil,L("watchNote"))
    end
    if N.enabled("crafting") then list[#list+1]=toggle("subcraft",N.craft.changed,L("subcraftNote")) end
    list[#list+1]=toggle("stockTip",nil,L("stockTipNote"))
    if N.enabled("characters") then list[#list+1]={t="text",text=L("stockNote"),role="muted",font="small"} end
    return list
end
function S.addons()
    local list={{t="text",text=L("addonsIntro"),role="muted"}}
    for _,a in ipairs(N.addons) do
        local state=N.addonState(a.key)
        if a.quiet and state=="missing" then
        elseif a.use then
            list[#list+1]={t="toggle",label=a.folder.."  ·  "..L("state_"..state),note=L("addon_"..a.key),enabled=state~="missing",
                value=state~="missing" and N.integrationOn(a.key),set=function(v) N.setIntegration(a.key,v) end}
        else
            list[#list+1]={t="head",text=a.folder.."  ·  "..L("state_"..state)}
            list[#list+1]={t="text",text=L("addon_"..a.key),role="muted",font="small"}
        end
    end
    return list
end
function S.general()
    local list=S.language()
    list[#list+1]=choice("start",{"dashboard","search"},"start_")
    list[#list+1]=toggle("minimap",U.placeMini)
    list[#list+1]=toggle("extended")
    list[#list+1]=choice("news",{"major","all","off"},"news_")
    list[#list+1]={t="buttons",list={
        {label=L("center"),run=function() N.cfg.x,N.cfg.y=0,0 U.place() end},
        {label=L("save"),run=function() N.saveFilters() print("Forever Nexus · "..L("saved")) end}}}
    list[#list+1]={t="buttons",list={{label=L("resetAll"),run=S.defaults}},after=2}
    list[#list+1]={t="text",text=L("resetNote"),role="muted",font="small"}
    return list
end
function S.defaults()
    for key,v in pairs(N.defaults()) do N.cfg[key]=v end
    N.resetFilters()
    N.applyModules()
    U.relabel()
    T.apply()
    U.place()
    U.placeMini()
    N.economy.changed()
    N.gear.reset()
    N.map.refresh()
end
-- Characters whose own settings can be copied.
function S.sources()
    local out={}
    for key,c in pairs(N.account.characters) do
        if c.settings and key~=N.characterKey() then out[#out+1]=key end
    end
    table.sort(out)
    return out
end
-- Play direction. The planner, the setup assistant and the profile page show the same choices.
function S.direction()
    local play,X=N.char.play,N.talents
    local function changed() N.advisor.reset() N.gear.reset() U.refresh() end
    local function pick(key,values,prefix,title)
        local options={}
        for i,v in ipairs(values) do options[i]={v,L(prefix..v)} end
        return {t="choice",label=L(title),options=options,value=play[key] or values[#values],set=function(v) play[key]=v changed() end}
    end
    local options={{0,L("auto")}}
    for _,tree in ipairs(X.class() and X.trees(X.class()) or {}) do options[#options+1]={tree.id,X.treeName(tree.id)} end
    return {
        {t="choice",label=L("spec"),options=options,value=play.spec or 0,note=L("detected")..": "..U.detected(),
            set=function(v) play.spec=v>0 and v or nil changed() end},
        pick("role",{"tank","healer","dps","none"},"playRole_","playRole"),pick("content",{"pve","pvp","both"},"content_","content"),
    }
end
function S.play()
    local p=N.player
    local list={{t="field",label=L("playDetected"),value=table.concat({p.class or "?",p.race or "?",p.side and N.label("side",p.side) or "?",L("level").." "..(p.level or "?")},"  ·  ")}}
    for _,e in ipairs(S.direction()) do list[#list+1]=e end
    list[#list+1]={t="text",text=L("goalsTitle"),role="muted"}
    list[#list+1]={t="buttons",list=U.goalButtons()}
    list[#list+1]={t="text",text=L("playNote"),role="muted",font="small"}
    return list
end
-- Assistant step of the setup. since: version of the last setup, nil on a first start
function S.assistant(since)
    local list={{t="text",text=L("assistantText")},{t="text",text=L("noAutoTalent"),role="muted",font="small",after=8},
        choice("start",{"dashboard","search"},"start_")}
    local options={}
    for i,v in ipairs(N.gear.contentOrder) do options[i]={v,L("content_"..v),L("content_"..v.."_tip")} end
    list[#list+1]={t="choice",label=L("gearContent"),options=options,value=N.gear.choice(),set=function(v) N.char.gearContent=v end}
    list[#list+1]=U.purposeChoice(nil,U.refresh)
    -- A first setup asks for the direction in its own step.
    if since and N.versionNumber(since)>=N.versionNumber("0.2.0") then
        list[#list+1]={t="head",text=L("step_play")}
        for _,e in ipairs(S.play()) do list[#list+1]=e end
    end
    return list
end
local function switch(source)
    N.useProfile(source)
    U.relabel()
    T.apply()
    U.place()
    U.placeMini()
end
S.switch=switch
function S.profile()
    local list={{t="choice",label=L("useFor"),options={{false,L("profile_account")},{true,L("profile_own")}},value=N.own,
        set=function(v) switch(v and N.account.settings or nil) end}}
    local sources=S.sources()
    if #sources>0 then
        local buttons={}
        for i,key in ipairs(sources) do buttons[i]={label=key,run=function() switch(N.account.characters[key].settings) end} end
        list[#list+1]={t="text",text=L("copyFrom"),role="muted"}
        list[#list+1]={t="buttons",list=buttons}
    else list[#list+1]={t="text",text=L("noCopy"),role="muted",font="small"} end
    list[#list+1]={t="head",text=L("step_play")}
    for _,e in ipairs(S.play()) do list[#list+1]=e end
    return list
end
-- Resetting one function takes a second click.
local function resets()
    local list={}
    for _,m in ipairs(N.moduleOrder) do
        if not m.planned then
            local key=m.key
            list[#list+1]={label=S.sure==key and L("resetSure") or L("mod_"..key),active=S.sure==key,tip=L("resetOne"),run=function()
                if S.sure~=key then S.sure=key return end
                S.sure=nil
                N.support.reset(key)
                S.told=string.format(L("resetDone"),L("mod_"..key))
            end}
        end
    end
    return list
end
local function size(kb) return string.format("%.1f MB",kb/1024) end
function S.usage(list)
    list[#list+1]={t="head",text=L("usageTitle")}
    list[#list+1]=toggle("measure",function() N.usage={} end,L("measureNote"))
    if S.memory then
        list[#list+1]={t="field",label=L("usageMemory"),value=size(S.memory.total)}
        for _,v in ipairs(S.memory) do list[#list+1]={t="field",label="   "..v[1],value=size(v[2])} end
    end
    local recent,peak=N.support.profiler()
    if recent then list[#list+1]={t="field",label=L("usageFrame"),value=string.format("%.3f ms",recent)..(peak and "  ·  "..string.format(L("usagePeak"),peak) or "")} end
    if N.cfg.measure then
        local work=N.support.work()
        for _,w in ipairs(work) do
            list[#list+1]={t="field",label=w[1]=="core" and "Forever Nexus" or L("mod_"..w[1]),value=string.format(L("usageLine"),w[2],w[3],w[4])}
        end
        if #work==0 then list[#list+1]={t="text",text=L("usageNone"),role="muted",font="small"} end
    end
    list[#list+1]={t="buttons",list={{label=L("usageRead"),run=function()
        local found,total=N.support.memory()
        S.memory=found and total>0 and found or nil
        if S.memory then S.memory.total=total else S.told=L(N.combat() and "combat" or "usageUnknown") end
    end}}}
end
function S.support()
    local P=N.support
    local version,build,_,interface=N.call(GetBuildInfo)
    local list={{t="buttons",list={{label=L("openSetup"),run=function() U.setup.open() end},{label=L("openNews"),run=function() U.setup.news() end}},refresh=false},
        {t="text",text=L("commandText"),role="muted",font="small"}}
    if N.readOnly then list[#list+1]={t="text",text=L("readOnly"),role="accent"} end
    if S.told then list[#list+1]={t="text",text=S.told,role="accent"} S.told=nil end
    list[#list+1]={t="head",text=L("versions")}
    list[#list+1]={t="field",label="Forever Nexus",value=N.version}
    list[#list+1]={t="field",label=L("client"),value=string.format("%s (%s, %s)",tostring(version or "?"),tostring(build or "?"),tostring(interface or "?"))}
    local db=N.database or N.pack("i") and N.database
    list[#list+1]={t="field",label=L("homeData"),value=db and (db.version or "?") or L("missing")}
    if db then list[#list+1]={t="text",text="ForeverDB (Fatedfr) "..db.date.."  ·  WowAddons Community "..db.pack,role="muted",font="small"} end
    for _,p in ipairs(P.packs()) do
        local odd=p.version and p.version~=N.version
        list[#list+1]={t="field",label=L("pack_"..p.folder:match("_(%a+)$")),value=L("pack_"..p.state)..(odd and "  ·  "..p.version or "")}
        if odd then list[#list+1]={t="text",text=L("problem_packVersion"),role="accent",font="small"} end
    end
    -- Report
    list[#list+1]={t="head",text=L("reportTitle")}
    list[#list+1]={t="text",text=L("reportText"),role="muted",font="small"}
    list[#list+1]={t="buttons",list={{label=L(S.report and "reportAgain" or "reportMake"),run=function() S.report=P.report() end},
        S.report and {label=L("reportHide"),run=function() S.report=nil end} or nil}}
    if S.report then
        list[#list+1]={t="input",label=L("copyHelp"),copy=true,area=true,value=S.report}
    end
    list[#list+1]={t="input",label=L("issueLink"),copy=true,value=N.issues}
    -- Errors
    local errors=P.notes()
    list[#list+1]={t="head",text=L("errorTitle").."  ("..#errors..")"}
    if #errors==0 then list[#list+1]={t="text",text=L("errorNone"),role="muted"}
    else
        for i=1,math.min(5,#errors) do
            local e=errors[i]
            list[#list+1]={t="text",text=e.n.." ×  "..(date and e.at>0 and date("%d.%m. %H:%M",e.at) or "?").."  ·  "..e.version.."\n"..e.text,role="muted",font="small"}
        end
        list[#list+1]={t="buttons",list={{label=L("errorForget"),run=P.forget}}}
    end
    S.usage(list)
    -- Resets
    list[#list+1]={t="head",text=L("resetTitle")}
    list[#list+1]={t="text",text=L("resetText"),role="muted",font="small"}
    list[#list+1]={t="buttons",list=resets()}
    list[#list+1]={t="buttons",list={{label=L("resetAll"),active=true,run=S.defaults}},refresh=false}
    list[#list+1]={t="head",text=L("credits")}
    list[#list+1]={t="text",text="GPLv3  ·  WoWSims Forever (MIT, github.com/wowsims/forever, wowsims.com/forever)  ·  WowAddons & community (CC BY 4.0, wowaddons.gg/data)  ·  Drop Tables (CC BY-SA 4.0)  ·  Questie (GPLv3)  ·  AllTheThings (MIT)  ·  NOTICE.md",role="muted",font="small"}
    list[#list+1]=toggle("debug")
    for i=math.max(1,#N.log-4),#N.log do list[#list+1]={t="text",text=N.log[i],role="muted",font="small"} end
    return list
end

function S.show(tab)
    if tab then
        if tab~=S.tab then S.sure,S.told=nil,nil end
        S.tab=tab
    end
    for _,b in ipairs(S.buttons) do
        U.fit(b,L("tab_"..b.key))
        U.state(b,b.key==S.tab)
    end
    S.flow:show(function() return S[S.tab]() end,tab==nil)
end
function S.create(root)
    S.frame=U.box("Frame",root,193,78,910,605,"panel",{fade=true})
    S.buttons={}
    for i,key in ipairs(S.tabs) do
        local b=U.button(S.frame,16+(i-1)*110,14,106,32,function() S.show(key) end)
        b.key=key
        S.buttons[i]=b
    end
    S.flow=U.flow(S.frame,20,62,874,530,"panel")
end
U.views.settings={icon="gear",show=function(keep) S.show(not keep and S.tab or nil) end,create=function(root)
    S.create(root)
    U.views.settings.frame=S.frame
end}
