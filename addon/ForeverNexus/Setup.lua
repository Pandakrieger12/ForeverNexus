local _, N = ...
local U, T, L = N.ui, N.theme, N.L
local S = U.settings
-- One dialog for the setup assistant, the new character question and the update overview.
local D = {steps={},index=1}
U.setup = D
local w, h = 780, 640

local function create()
    local f=CreateFrame("Frame","ForeverNexusSetup",UIParent)
    D.frame=f
    f:Hide()
    f:SetSize(w,h)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    f:SetScript("OnHide",function()
        if not D.paused and D.mode then D.cancel() end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames,"ForeverNexusSetup") end
    U.rect(f,0,0,w,h,"bg","BACKGROUND",{fade=true})
    U.rect(f,1,1,w-2,74,"side","BORDER",{fade=true})
    U.rect(f,1,75,w-2,1,"line","ARTWORK")
    T.border(f)
    U.image(f,20,12,50,N.icon)
    D.title=U.text(f,84,12,560,30,"title","title","side")
    D.sub=U.text(f,84,43,560,20,"small","muted","side")
    local x=U.button(f,w-54,19,37,37,function() f:Hide() end,nil,"close")
    U.hint(x,function() return L("close") end)
    U.rect(f,16,88,w-32,h-160,"panel","BORDER",{fade=true})
    D.dots={}
    D.flow=U.flow(f,32,102,w-62,h-188,"panel")
    D.left=U.button(f,18,h-56,150,38,function() if D.leftRun then D.leftRun() end end)
    D.skip=U.button(f,178,h-56,130,38,function() f:Hide() end)
    D.extra=U.button(f,318,h-56,226,38,function() if D.extraRun then D.extraRun() end end)
    D.right=U.button(f,w-228,h-56,210,38,function() if D.rightRun then D.rightRun() end end)
    D.right.active=true
end
function D.place()
    if not D.frame then return end
    local W,H=UIParent:GetWidth(),UIParent:GetHeight()
    D.frame:SetScale(math.max(.1,math.min(N.cfg.scale,(W-24)/w,(H-24)/h)))
end
local function foot(button,key,text,run)
    button:SetShown(text~=nil)
    D[key]=run
    if text then button.label:SetText(text) end
end
local function display(title,sub,source,keep)
    if not D.frame then create() end
    D.place()
    if not D.frame:IsShown() then
        D.frame:ClearAllPoints()
        D.frame:SetPoint("CENTER",UIParent,"CENTER",0,0)
    end
    D.frame:Show()
    D.frame:Raise()
    D.title:SetText(title)
    D.sub:SetText(sub or "")
    U.state(D.right,true)
    D.flow:show(source,keep)
end
-- Leaves the dialog without triggering cancel.
local function leave()
    D.mode,D.current=nil,nil
    if D.frame then D.frame:Hide() end
end

-- Reopening from settings or chat replaces whatever the dialog shows.
function D.dismiss() leave() end

-- Steps ------------------------------------------------------------------
-- Later versions add steps with their own "since". People who already finished an older
-- setup only see steps and functions that are newer than that.
function D.step(key,since,build) D.steps[#D.steps+1]={key=key,since=since,build=build} end
D.step("welcome","0.1.0",function()
    return {{t="image",size=88},{t="title",text="Forever Nexus "..N.version},{t="text",text=L("welcomeText")},
        {t="text",text=L("devState"),role="accent"},{t="gap"},
        {t="buttons",refresh=false,list={{label=L("quick"),active=true,width=300,run=D.quick}},after=2},{t="text",text=L("quickNote"),role="muted",after=12},
        {t="buttons",refresh=false,list={{label=L("custom"),width=300,run=function() D.go(1) end}},after=2},{t="text",text=L("customNote"),role="muted"},
        {t="gap"},{t="text",text=L("changeLater"),role="muted",font="small"}}
end)
D.step("language","0.1.0",function() return S.language() end)
D.step("design","0.2.0",function() return S.design() end)
D.step("play","0.2.0",function() return S.play() end)
D.step("assistant","0.3.0",function() return S.assistant(D.since) end)
D.step("economy","0.4.0",function() return S.economy() end)
D.step("modules","0.2.0",function() return S.modules(D.since) end)
D.step("addons","0.2.0",function() return S.addons() end)
D.step("finish","0.0.0",function()
    local c,play=N.cfg,N.char.play
    local list={{t="text",text=L("summaryText")}}
    local function add(key,value)
        list[#list+1]={t="field",label=L("step_"..key),value=value}
        for i,step in ipairs(D.list) do
            if step.key==key then list[#list+1]={t="buttons",refresh=false,list={{label=L("edit"),run=function() D.index=i D.render() end}}} end
        end
    end
    local language=c.language
    for _,v in ipairs(N.languages) do if v[1]==language then language=v[1]=="auto" and L("auto") or v[2] end end
    add("language",language)
    add("design",L("theme_"..c.theme).."  ·  "..L("accent")..": "..L("accent_"..c.accent).."  ·  "..L("font").." "..c.font.."  ·  "..math.floor(c.scale*100+.5).." %")
    add("play",L("content_"..(play.content or "both")).."  ·  "..L("playRole_"..(play.role or "none")).."  ·  "..L("spec").." "..(play.spec and N.talents.treeName(play.spec) or L("auto")))
    add("assistant",L("start").." "..L("start_"..c.start).."  ·  "..L("gearContent").." "..L("content_"..N.gear.choice()))
    add("economy",L("price")..": "..L("price_"..c.price).."  ·  "..L("watch")..": "..L(c.watch and "yes" or "off"))
    local on,off={},{}
    for _,m in ipairs(N.moduleOrder) do
        if not m.planned then local t=N.enabled(m.key) and on or off t[#t+1]=L("mod_"..m.key) end
    end
    add("modules",table.concat(on,", ")..(#off>0 and "  ·  "..L("off")..": "..table.concat(off,", ") or ""))
    local used={}
    for _,a in ipairs(N.addons) do if a.use and N.integration(a.key) then used[#used+1]=a.folder end end
    add("addons",#used>0 and table.concat(used,", ") or L("noAddons"))
    list[#list+1]={t="text",text=L("changeLater"),role="muted",font="small"}
    return list
end)

function D.render(keep)
    local step=D.list[D.index]
    local n=#D.list
    D.current=D.render
    local last=D.index==n
    foot(D.left,"leftRun",D.index>1 and L("back") or nil,function() D.go(-1) end)
    foot(D.skip,"skipRun",not last and L("cancel") or nil)
    foot(D.extra,"extraRun",last and L("finish") or nil,function() D.finish() end)
    foot(D.right,"rightRun",step.key~="welcome" and L(last and "finishOpen" or "next") or nil,function() if last then D.finish(true) else D.go(1) end end)
    display(L("step_"..step.key),string.format(L("stepOf"),D.index,n),step.build,keep)
end
function D.go(delta)
    D.index=math.max(1,math.min(#D.list,D.index+delta))
    D.render()
end
-- since: version of the last finished setup, nil for everything
function D.open(since,keys)
    if not D.frame then create() end
    D.mode,D.since,D.list,D.index="setup",since,{},1
    for _,step in ipairs(D.steps) do
        local fresh=not since or N.versionNumber(step.since)>N.versionNumber(since)
        if since and step.key=="modules" then
            for _,m in ipairs(N.moduleOrder) do
                if not m.planned and N.versionNumber(m.since)>N.versionNumber(since) then fresh=true end
            end
        end
        if keys then fresh=keys[step.key]==true end
        if fresh or step.key=="finish" then D.list[#D.list+1]=step end
    end
    D.render()
end
function D.quick()
    D.index=#D.list
    D.render()
end
local function done()
    N.account.setup,N.account.lastVersion=N.version,N.version
    N.char.known=true
    N.remember()
end
function D.finish(open)
    done()
    leave()
    if open then
        U.toggle(N.cfg.start)
        D.intro()
    end
end
function D.cancel()
    local mode=D.mode
    D.mode,D.current=nil,nil
    if mode=="setup" or mode=="character" then
        done()
        if mode=="setup" then print("Forever Nexus · "..L("cancelNote")) end
    end
    if mode=="news" then
        N.account.setup=N.version
        N.soon("popup",.5,D.start)
    end
end
function D.intro()
    D.mode="intro"
    D.current=D.intro
    foot(D.left,"leftRun") foot(D.skip,"skipRun") foot(D.extra,"extraRun")
    foot(D.right,"rightRun",L("close"),leave)
    display(L("intro"),"/fn  ·  /fn setup  ·  /fn settings",function()
        local list={}
        for i=1,4 do
            local head,text=L("intro"..i):match("^(.-)|(.*)$")
            list[#list+1]={t="head",text=head}
            list[#list+1]={t="text",text=text}
        end
        return list
    end)
end

-- New character ----------------------------------------------------------
function D.character()
    if not D.frame then create() end
    D.mode,D.current="character",D.character
    local function private(source,steps)
        S.switch(source)
        D.open(nil,steps)
    end
    foot(D.left,"leftRun") foot(D.skip,"skipRun",L("cancel")) foot(D.extra,"extraRun") foot(D.right,"rightRun")
    display(L("newCharacter"),L("changeLater"),function()
        local list={{t="text",text=string.format(L("newCharacterText"),N.player.name or "?"),after=12}}
        local function offer(label,tip,run)
            list[#list+1]={t="buttons",refresh=false,list={{label=label,width=360,run=run}},after=2}
            list[#list+1]={t="text",text=tip,role="muted",after=10}
        end
        offer(L("char_account"),L("char_account_tip"),function() S.switch(nil) D.open(nil,{play=true}) end)
        offer(L("char_custom"),L("char_custom_tip"),function() private(N.account.settings,{design=true,play=true,modules=true,addons=true}) end)
        offer(L("char_recommended"),L("char_recommended_tip"),function()
            local s=N.defaults()
            s.language=N.account.settings.language
            private(s,{play=true})
        end)
        list[#list+1]={t="head",text=L("char_copy")}
        local buttons={}
        for i,key in ipairs(S.sources()) do
            buttons[i]={label=key,run=function() private(N.account.characters[key].settings,{play=true}) end}
        end
        if #buttons>0 then list[#list+1]={t="buttons",refresh=false,list=buttons}
        else list[#list+1]={t="text",text=L("noCopy"),role="muted"} end
        return list
    end)
end

-- What's new -------------------------------------------------------------
local sections={"features","improvements","fixes","important","limitations","upcoming"}
function D.news(from)
    if not D.frame then create() end
    D.mode,D.current="news",function() D.news(from) end
    local pending=from and N.versionNumber(N.account.setup)<N.versionNumber(N.version)
    foot(D.left,"leftRun") foot(D.skip,"skipRun")
    foot(D.extra,"extraRun",pending and L("newsSetup") or nil,function() D.open(N.account.setup) end)
    foot(D.right,"rightRun",L("close"),function() D.frame:Hide() end)
    local german=N.german() and 2 or 1
    display(L("newsTitle"),"Forever Nexus "..N.version,function()
        local list={}
        local function release(r)
            list[#list+1]={t="title",text=r.version.."   ·   "..r.date}
            for _,key in ipairs(sections) do
                if r[key] then
                    list[#list+1]={t="head",text=L(key)}
                    for _,line in ipairs(r[key]) do list[#list+1]={t="text",text="–  "..line[german]} end
                end
            end
        end
        release(N.changelog[1])
        if from then
            list[#list+1]={t="head",text=L("newModules")}
            for _,e in ipairs(S.modules(from)) do list[#list+1]=e end
        end
        for i=2,#N.changelog do
            if i==2 then list[#list+1]={t="gap",size=16} list[#list+1]={t="text",text=L("older"),role="muted"} end
            release(N.changelog[i])
        end
        return list
    end)
end

function D.relabel()
    if D.frame and D.frame:IsShown() and D.current then D.current(true) end
end
T.listeners[#T.listeners+1]=function()
    if D.frame and D.frame:IsShown() then U.state(D.right,true) end
end

-- Decides once per login what has to be shown.
function D.start()
    if N.readOnly or D.mode or not N.cfg then return end
    if N.combat() then D.waiting=true return end
    D.waiting=nil
    local a=N.account
    if not a.setup then D.open() return end
    if a.lastVersion~=N.version then
        local from=a.lastVersion or a.setup
        a.lastVersion=N.version
        local release=N.changelog and N.changelog[1]
        if release and N.versionNumber(N.version)>=N.versionNumber(from) and N.cfg.news~="off" then
            if release.kind=="major" or N.cfg.news=="all" then D.news(from) return end
            if N.enabled("notify") then print("Forever Nexus · "..string.format(L("newsNotice"),N.version)) end
        end
        if N.versionNumber(a.setup)<N.versionNumber(N.version) then a.setup=N.version end
    end
    if not N.char.known then D.character() end
end
-- The dialog steps aside during combat and returns afterwards.
N.on("PLAYER_REGEN_DISABLED",function()
    if D.frame and D.frame:IsShown() then
        D.paused=true
        D.frame:Hide()
    end
end)
N.on("PLAYER_REGEN_ENABLED",function()
    if D.paused then D.paused=nil D.frame:Show() end
    if D.waiting then N.soon("popup",1,D.start) end
end)
