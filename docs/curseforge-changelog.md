**Early alpha test build. In-game verification is pending. Published on the Beta channel for testing in the CurseForge app. This build is not stable.**

Target: WoW Forever 1.60.1 (Interface 16001).

# Changelog

## 0.6.0-alpha · 2026-12-29

### New features

- The details page now shows the game's own spell tooltip when you point at a spell.
- The search keeps working when a data package is missing and says that its results are incomplete.

### Improvements

- Gear advice names realistic sources: quest rewards from raids and dungeons no longer count as easy quests, and strong reputation items are only offered for raids.
- Source lines prefer places your faction can use and confirmed information. Everything else is marked.
- Searches start without a noticeable hitch: the longest pause fell to about half.
- Long names continue on a second line and buttons stay readable at every font size.
- Menus close with a second click or a click elsewhere.

### Fixes

- A quest that is only accepted no longer counts as a finished requirement.
- Calculations that fail now say so instead of showing "calculating" forever.
- Your own price is always saved for the item you typed it for, and typing is no longer interrupted.
- A ring or trinket you already wear is no longer offered as an upgrade for the other slot.
- If the values of a worn item are unknown, the gear page says so instead of rating it 0 % and promising a gain.
- Hunters are only offered bows, crossbows and guns as ranged weapons.
- Recipes of an unlearned profession no longer count as known.
- Bags are recorded even if the reagent bag gives no answer.
- Several auction pages of the same size no longer replace each other.
- Values the game protects and damaged saved entries no longer cause errors.

### Important changes

- Your settings, builds, prices and characters are kept.
- Update all five Forever Nexus folders together. Packages of another version are refused.

### Known limitations

- Not yet accepted on a running game client.
- Below about level 15 few items can be rated, because simple white items have no known values.
- Values below level 60 are an own estimate. Simulations only exist for raids at level 60.
- About a third of all items still has no known source.

### Planned next

- Corrections and improvements from the check in the game and from your feedback.

## 0.5.0-alpha · 2026-12-29

### New features

- Gear ratings follow your level and purpose: levelling, dungeons, raids or PvP. Every upgrade now says what gets better and what gets worse.
- Talent planner: reasons for the suggested build, points that lie outside of it, and the next best builds.
- New detail data: boss abilities with interrupt notes, dungeon access, recorded run times, gold per kill, skinning, disenchanting and item effects.
- Settings · Help: versions, recorded errors, a diagnosis report to copy, resources per function and a reset for each function.
- The database has a version of its own and shows how complete each category is.

### Improvements

- Data packages load several times faster and use much less memory until you really need a record.
- Gold tips count coins and skinning, leave out lucky finds, say how well each value is covered and compare dungeon runs.
- A quest from your log can be highlighted in Questie. TradeSkillMaster can supply prices if you switch it on.
- Temporary item effects count in the rating with an estimated average.

### Fixes

- Characters are told apart by first name, surname and ruleset, because Forever no longer names a realm. Your saved character moves over once.
- Discounts for reputation and rank no longer count as normal vendor prices.

### Important changes

- Prices noted so far are dropped once if the game named no realm, because they could belong to another ruleset.
- The diagnosis report holds no character names, realms or folders. Nothing is ever sent.
- Update all five Forever Nexus folders together. Packages of another version are refused.

### Known limitations

- Values below level 60 are an own estimate. Simulations only exist for raids at level 60.
- Many boss abilities come from the Classic server reference and are marked as such. About a third of all items still has no known source.
- Not yet accepted on a running game client.

### Planned next

- Complete check in the game, corrections and improvements from your feedback.

## 0.4.0-alpha · 2026-12-29

### New features

- Profession assistant: the cheapest known way to a higher skill, with materials, number of crafts and cost.
- Order list and shopping list. They count your stock, split intermediate products and sort what is missing by vendor, auction house, gathering and loot.
- Gathering routes for herbs and ores with waypoints, and a comparison of profession pairs for your class.
- Economy page: crafting profit, what to sell from your bags, gold farming, and where every price comes from and how old it is.
- Prices from Auctionator, from your own auction house searches or entered by hand. The shopping list can be sent to Auctionator.
- Character overview: gold, professions, bags, bank, account bank and mail of all your characters, with one search across all of them.

### Improvements

- Item and recipe pages compare buying, crafting and gathering. Tooltips show stock and price and can be switched off.
- The personal assistant reminds you of craftable orders, expiring mail, full bags and recipes for other characters.

### Important changes

- Nothing is bought, sold, crafted or searched automatically. Every step needs your click.
- Settings, favourites and builds are kept. Bank and mail are recorded when you open them, other characters after their next login.

### Known limitations

- Profits are estimates after the 5 % auction cut. The deposit is not included. Without a price no profit is shown.
- The chances for skill points are estimated, because the game does not publish them.
- Some professions have gaps at certain skill levels, because no trainer or vendor recipe is known. The route says so.
- Not yet accepted on a running game client.

### Planned next

- Phase 5: data updates, optimisation and the stable release

## 0.3.0-alpha · 2026-12-28

### New features

- Personal assistant with an ordered list of what helps your character next, a reason for every entry, goals and progress.
- Talent planner with the Forever trees of all classes. It reads your points, suggests your spec and names the next talent for every level.
- 58 builds for levelling, dungeons and raids, and PvP. Create, save, import and export your own.
- Gear planner with a rating per slot, comparison with what you wear, alternatives, enchants, reference sets and a wish list.
- Guides for classes, roles, levelling, dungeons, professions and gold. Their lists follow your level, quests and skills.
- Class page with 467 talents and 400 abilities including level, price and trainers.

### Improvements

- 3,945 more items, among them many dungeon and raid pieces, and 70 more recipes. 14,352 items now have a known source.
- Your play direction now uses the real talent trees instead of the client's placeholder names.

### Important changes

- Forever Nexus never spends talent points for you. It only shows a recommendation.
- Settings and favourites are kept. The assistant becomes the start page, you can switch it off.

### Known limitations

- Gear ratings use values for level 60 raids. Below that they are a rough guide. Special effects of items are not counted.
- Levelling and PvP builds are our own suggestions and not yet tested in the game. Every build shows its origin.
- Boss tactics are missing, because no checked source exists.
- Not yet accepted on a running game client.

### Planned next

- Phase 4: economy, professions and character management

## 0.2.0-alpha · 2026-12-28

### New features

- Databases for NPCs, vendors, quests, dungeons, raids, recipes and zones, linked with each other and with items.
- Global search over all categories with history, back and forward, and favourites for every kind of record.
- Markers and waypoints on the game's own world map. TomTom and Polestar are used if you have them.
- Five themes with accent colour, font size, scale and opacity, changed live without reloading.
- Setup assistant, separate setup for new characters and this overview after updates.
- Quest chains with your progress and the reason why a quest is not available yet.
- Farm suggestions from sources with enough samples and a known position.

### Improvements

- Loot chances show their sample size and whether they are measured, estimated or unknown.
- More item sources, German names and vendor details such as limited stock and special currencies.
- Functions can be switched off individually. Data packs load only when they are needed.

### Fixes

- Test and placeholder items were removed from the database.
- Most conflicting sell prices are resolved with the Forever client's values.

### Important changes

- The add-on now consists of four folders. Install all of them.
- Settings and favourites from 0.1 are kept and converted.

### Known limitations

- Pre-release: the full acceptance test in the game is still pending.
- Drop chances, respawn times and objectives are missing where nobody has recorded them yet.
- Dungeon mechanics are limited to observed abilities. Real entry requirements are not recorded yet.

## 0.1.0-alpha · 2026-12-28

### New features

- First Forever item catalogue with German and English search, combinable filters and indexed sorting.
- Character-aware detail view with equipment comparison, native tooltip and chat links.
- Account settings, per-character favourites, minimap launcher and optional debug log.
- Reproducible offline data import, segmented Lua build and installable ZIP.
