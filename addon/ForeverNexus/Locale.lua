local _, N = ...
local terms = {
    items={"Items","Gegenstände"}, favorites={"Favourites","Favoriten"}, settings={"Settings","Einstellungen"},
    later={"Unavailable","Nicht verfügbar"}, planned={"Planned","Geplant"},
    search={"Name (EN / DE) or item ID","Name (DE / EN) oder Item-ID"}, all={"All","Alle"},
    quality={"Quality","Qualität"}, level={"Required level","Benötigte Stufe"}, ilvl={"Item level","Gegenstandsstufe"},
    type={"Type","Typ"}, slot={"Slot","Platz"}, armor={"Armour","Rüstung"}, weapon={"Weapon","Waffe"},
    class={"Class","Klasse"}, race={"Race","Volk"}, source={"Source","Quelle"}, sort={"Sort","Sortierung"},
    craft={"Craftable","Herstellbar"}, wearable={"Wearable","Tragbar"}, d={"Loot","Beute"},
    v={"Vendor","Händler"}, q={"Quest","Quest"}, c={"Crafting","Herstellung"},
    unknown={"Unknown","Unbekannt"}, yes={"Yes","Ja"}, none={"No record","Kein Eintrag"},
    check={"Client confirmed (cached)","Client bestätigt (Cache)"}, possible={"Possible","Möglich"},
    rules={"Possible checks slot, level, class, race and known skills. Confirmed uses only cached client data.",
           "Möglich prüft Platz, Stufe, Klasse, Volk und bekannte Fertigkeiten. Bestätigt nutzt nur den Clientcache."},
    reset={"Reset","Zurücksetzen"}, save={"Save current filters as defaults","Aktuelle Filter als Standard speichern"},
    saved={"Saved","Gespeichert"}, clear={"Clear","Leeren"}, language={"Language","Sprache"},
    scale={"Window scale","Fenstergröße"}, center={"Centre window","Fenster zentrieren"},
    minimap={"Minimap button","Minimap-Symbol"}, extended={"Extended tooltips","Erweiterte Tooltips"},
    debug={"Debug log","Debug-Protokoll"}, active={"Item module","Item-Modul"}, auto={"Automatic","Automatisch"},
    off={"Off","Aus"}, on={"On","An"}, empty={"No matches","Keine Treffer"}, found={"results","Treffer"},
    loading={"Searching…","Suche läuft…"}, missing={"Enable ForeverNexus_Data and reopen the window outside combat.",
             "ForeverNexus_Data aktivieren und das Fenster außerhalb des Kampfs neu öffnen."},
    add={"Add favourite","Vormerken"}, remove={"Remove favourite","Entfernen"}, link={"Chat link","Chatlink"},
    chat={"Open a chat input first. The item must be cached.","Chat-Eingabe öffnen. Das Item muss im Cache sein."},
    noData={"No observation","Keine Beobachtung"}, from={"Sources","Bezugsquellen"},
    skill={"Skill","Fertigkeit"}, speed={"Speed","Tempo"}, sell={"Sell","Verkauf"}, buy={"Base price","Grundpreis"},
    equipped={"Equipped","Angelegt"}, compare={"Equipment comparison","Ausrüstungsvergleich"},
    bind={"Binding","Bindung"}, reputation={"Reputation","Ruf"}, attr={"Attributes","Attribute"},
    obs={"Estimated per opening","Geschätzt pro Öffnung"}, object={"Object","Objekt"},
    conflict={"Conflicting fields","Abweichende Felder"}, data={"Data snapshot","Datenstand"},
    unverified={"Availability unverified","Verfügbarkeit ungeprüft"}, observed={"Observed","Beobachtet"},
    waiting={"Client details unavailable","Clientdetails fehlen"}, tooltip={"Hover for game tooltip","Spieltooltip per Mauszeiger"},
    profile={"Character","Charakter"}, professions={"Professions","Berufe"}, drag={"Drag to move","Zum Verschieben ziehen"},
    cache={"Cached client data","Clientcache"}, limits={"Requirement masks","Voraussetzungen"},
    desc={"Descending","Absteigend"}, asc={"Ascending","Aufsteigend"}, notReady={"Open the item module first","Zuerst das Item-Modul öffnen"},
    player={"Player level","Spielerstufe"}, choice={"Choice","Auswahl"}, limited={"Limited","Begrenzt"},
    filters={"Default filters","Standardfilter"}, id={"ID","ID"}, name={"Name","Name"},
    noGear={"No equipment data","Keine Ausrüstungsdaten"}, rank={"Rank","Rang"},
}
function N.german()
    return N.cfg.language == "deDE" or (N.cfg.language=="auto" and GetLocale()=="deDE")
end
function N.L(k)
    local v = terms[k]
    return v and v[N.german() and 2 or 1] or k
end
function N.title(row)
    if N.german() then return row[2] or (row[1].." [EN]") end
    return row[1]
end
N.future = {
    {"Dashboard","Dashboard"},{"Quests","Quests"},{"NPCs","NPCs"},{"Map","Karte"},
    {"Dungeons & raids","Dungeons & Raids"},{"Classes & talents","Klassen & Talente"},
    {"Guides","Guides"},{"Equipment","Ausrüstung"},{"Professions","Berufe"},
    {"Economy","Wirtschaft"},{"Characters","Charaktere"}
}
