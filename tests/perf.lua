-- Measures the add-on in a plain Lua 5.1 interpreter: time and memory of loading, pages and background work.
--   lua5.1 tests/perf.lua [markdown]
-- The numbers show proportions and regressions. The game client has its own interpreter and other hardware.
local markdown = arg and arg[1]=="markdown"
local print = print
arg = {"dump"}
local X = dofile("tests/client.lua")
local W, N = X.W, X.N
local clock = os.clock
local rows, longest = {}, 0
local function kb() collectgarbage() collectgarbage() return collectgarbage("count") end
local function measure(name,fn)
    local before = kb()
    collectgarbage("stop")
    local start = clock()
    fn()
    local ms = (clock()-start)*1000
    collectgarbage("restart")
    rows[#rows+1] = {name,ms,(kb()-before)/1024}
end
ForeverNexusDB = {schema=2,setup=W.version,lastVersion=W.version,settings={language="deDE",news="off"}}
ForeverNexusCharacter = {schema=2,known=true}
measure("Kern-Add-on laden und anmelden",function() X.start(N) end)
local base = kb()
local function search(text) local at = clock() local step = N.query(text,N.ui.pages.search,{}) local done repeat done = step() longest = math.max(longest,(clock()-at)*1000) at = clock() until done end
local function many(n,fn) return function() for _=1,n do fn() end end end
N.cfg.measure = true
X.be(1,34)
local U, drain = N.ui, X.drain
measure("Datenpaket Gegenstände und Rezepte laden",function() N.pack("i") end)
measure("Datenpaket Welt laden",function() N.pack("n") end)
measure("Datenpaket Quests laden",function() N.pack("q") end)
measure("Datenpaket Klassen und Guides laden",function() N.pack("t") end)
measure("Ein Gegenstand (kalt)",function() N.row("i",19019) end)
measure("Suche in allen Daten, erste (kalt)",function() search("schwert") end)
measure("Suche in allen Daten, zweite",function() search("axt") end)
measure("Fenster öffnen",function() U.toggle() end)
measure("Ausrüstungsplan (im Hintergrund, Summe)",function() N.gear.request() drain() end)
measure("Empfehlungen (im Hintergrund, Summe)",function() N.advisor.request(function() end) drain() end)
measure("Karte sammeln, erste (kalt)",function() for _,l in ipairs(N.map.layers) do N.cfg.layers[l.key]=true end N.map.collect(1434) end)
measure("Karte sammeln, erneut",function() N.map.collect(1434) end)
for _,page in ipairs({"items","quests","npcs","guides","talents","gear"}) do
    measure("Seite "..N.L(page),function() U.show(page) drain() end)
end
-- What happens all the time while playing, with the window closed and open
local function event(name) return function() W.event(name) W.flush() end end
U.root:Hide()
measure("100 × Taschen geändert, Fenster zu",many(100,event("BAG_UPDATE_DELAYED")))
measure("100 × Quest angenommen, Fenster zu",many(100,event("QUEST_ACCEPTED")))
measure("1000 × Gegenstands-Tooltip",function() for i=1,1000 do GameTooltip:SetOwner(UIParent) N.extendTooltip(GameTooltip,{id=N.pack("i").order.i.id[i*9]}) end end)
U.toggle() U.show("quests") drain()
measure("100 × Quest angenommen, Questseite offen",many(100,function() event("QUEST_ACCEPTED")() drain() end))
measure("100 × Fenster auf und zu",many(100,function() U.root:Hide() U.toggle() drain() end))
local top = {}
for area,u in pairs(N.usage) do top[#top+1] = {area,u} end
table.sort(top,function(a,b) return a[2].ms>b[2].ms end)
if markdown then
    print("| Vorgang | Zeit | Speicher danach |") print("| --- | ---: | ---: |")
    for _,r in ipairs(rows) do print((string.format("| %s | %.1f ms | %+.1f MB |",r[1],r[2],r[3]):gsub("(%d)%.(%d)","%1,%2"))) end
    print((string.format("\nKern-Add-on ohne Datenpakete: %.1f MB. Nach allen Schritten: %.1f MB.",base/1024,kb()/1024):gsub("(%d)%.(%d)","%1,%2")))
else for _,r in ipairs(rows) do print(string.format("%-48s %8.1f ms %+8.1f MB",r[1],r[2],r[3])) end end
print(((string.format("Längster Abschnitt der Suche in einem Bild: %.1f ms",longest)):gsub("(%d)%.(%d)",markdown and "%1,%2" or "%1.%2")))
print(markdown and "\n| Funktion | Aufrufe | Summe | Längster Abschnitt am Stück |\n| --- | ---: | ---: | ---: |" or "")
for _,v in ipairs(top) do
    local line = string.format(markdown and "| %s | %d | %.1f ms | %.1f ms |" or "%-20s %6d %8.1f ms  top %6.1f ms",N.L("mod_"..v[1])=="mod_"..v[1] and v[1] or N.L("mod_"..v[1]),v[2].n,v[2].ms,v[2].top)
    print(markdown and (line:gsub("(%d)%.(%d)","%1,%2")) or line)
end
