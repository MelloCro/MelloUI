# MelloUI guide

Everything the [README](../README.md) leaves out: each feature in detail, the voice pack install, every slash command and module, and how the addon is built and released.

# Features in detail

## 🎨 Your whole UI, reskinned

One switch and every window, every bar, the minimap, the nameplates, the chat, the tooltips, even the settings window itself gets the Old-School RPG Look. Gems, rails, the works.

- Don't like it? Flip it off. The game looks like the game again and everything else still works.
- Turn it on and your action bars, side bars, unit frames and party frames snap into the layout it was drawn for, fitted to your screen. No fiddling.
- Dark Mode darkens the reskin too, with a brightness slider, for the night owls.

## 🎨 Eight palettes and a soft shade

Ember, the warm brown and bronze MelloUI started with, now has company: **Obsidian** (black glass and pewter), **Royal Azure** (deep navy and gold) and **Fel Ember** (charred black, fel green and void purple), each with a brighter **Vibrant** version, as Ember has one too. Every palette comes with its own painted kit, so the rails, gems and plates change colour with it, and every MelloUI window, text and highlight follows.

- Pick one on Look > General (Home's Your setup names yours, with Change… to it). Kit Colours then offers that palette's kit or the Original (under Ember and Ember Vibrant: Warm iron, Bronze or the Original).
- A soft dark shade follows the outline of every painted piece, so the interface stands out from the world: windows, bars, unit frames, chat, bags, the minimap, the trackers, buffs, event widgets and nameplates. It is on at 70 %. UI Shade, Shade Strength and a switch per area are on Look > General (the painted unit frames' on Oldschool > Frame Art); each area's own page links to its switch.
- Items you can't use and spells you can't learn stay on dark red in every palette.

## 🖱️ Drag. Everything.

Press **Edit Layout** at the top of the settings window (or type `/mello edit`). Every part of the interface gets a plate you can drag: MelloUI's trackers and notices, the minimap, chat, the damage meter, any window you have open, and (0.20.2) everything the game's Edit Mode places: the unit frames, the cast bar, the party and raid frames, every action bar, the stance, pet, possess and totem bars and the rest. The widget column (with the Direction Arrow and Voice Over in it) and the whisper windows get one too, even while they are hidden.

- Scroll the mouse wheel on a plate to make it bigger or smaller; it stops at 100 % on the way.
- It snaps to the nearest element's edges and centre, and a gold line shows where. Hold Shift for a straight line, Alt to drop it freely.
- Right-click a plate for its size, exact position, what it snaps to, Reset, and a link to its settings. Some elements show their own settings there too (the race bar's Width and Height): the same settings as in the configurator, so a change in either place is the other's. Ctrl+right-click resets it. Click one and use the arrow keys to nudge it a pixel at a time.
- Nothing is kept until you leave: then you choose Save or Discard. A fight pauses Edit Layout; it comes back afterwards with your changes still waiting. A /reload while editing drops unsaved changes.
- While Edit Layout is open the plates take the mouse, so chat links and window buttons wait until you are done.
- The game's frames (Edit Mode's): their places are saved into your active Edit Mode layout as well, so Edit Mode shows them after a /reload (a game preset such as Modern is copied first, after one question). Their size and other settings stay in Edit Mode; their box's Reset puts one back at Edit Mode's place. Moved in Edit Mode afterwards, a frame is Edit Mode's again. A frame Edit Layout cannot move itself shows "Move via Edit Mode"; that opens the game's Edit Mode, and Edit Layout comes back when you close it. Edit Mode has a "MelloUI Edit Layout" button too.
- Right-click the Group Frames' party or raid plate for their spacing (Party Spacing; Raid Spacing and the gap between the raid's columns).
- Works with the reskin off as well.
- A moved bag keeps the bags the game stacks on it (above it, then in columns to its left) on the screen with it, wherever you put it.
- Edit Layout replaces Unlock the Windows, Auto Snapping and Reset positions (0.15.0): its bar has the Snap switch and Reset all.
- **MelloUI's own windows without Edit Layout** (2.1.36 the map, 2.1.37 the bags, the Fight History and the Restock list): drag a window's title bar to move it, and the dotted grip in a corner to size it (the bags: their columns; the Restock list: its height). The grip stays under your pointer and the window never grows off the screen. Right-click the grip for the standard size.

## 🔊 Every click has a new sound

I re-recorded the whole interface. Clicks, pages, pouches, buckles, coins, whispers, the dungeon pop, the level-up jingle. Iron, leather, parchment and stone instead of the stock beeps.

- Off by default, because taste is taste. Turn on the families you like, leave the rest.
- There's a Preview tab with a Play button for every single sound. Listen first, decide after.

## 🎙️ Quest givers talk to you

Every quest offer, progress line, turn-in and greeting is read out loud (and with the voice pack, the objectives too, by the Forever Narrator), and so are the pages of books, letters, plaques and signs. With the voice pack every NPC keeps one voice for all of its lines; without it, the game's text-to-speech picks a voice that fits the NPC's race and gender. And it always reads the right quest. Yes, that was a thing.

- A small widget shows who's talking: their face, the line, and a gold ring that fills as it plays, with the time left (a book: the whole book). Point at it for Pause, Skip, the lines waiting and the padlock; subtitles if you like.
- Every quest, every greeting and the books voiced, with the free voice pack below.
- No voice pack? The game's own text-to-speech kicks in (it needs a voice installed in the Windows speech settings). Works out of the box.
- Forgot what a quest was about? Open your quest log, hit Read, done.

**Get the voice pack (free, 2.5 GB, totally optional but so worth it):**

It comes in two parts, and you need both. Remade for 0.18.3: every voice at a better pace, and the Forever Narrator reads the objectives. It needs MelloUI 0.18.3 or newer.

1. Download [MelloUI_VoicePack_Part1.zip](https://github.com/MelloCro/MelloUI/releases/download/v0.18.3/MelloUI_VoicePack_Part1.zip) and [MelloUI_VoicePack_Part2.zip](https://github.com/MelloCro/MelloUI/releases/download/v0.18.3/MelloUI_VoicePack_Part2.zip).
2. Had an earlier voice pack? Delete its `MelloUI_VoicePack` folder first: the new recordings replace all of it, and old files left behind only take up space.
3. Unzip both into `World of Warcraft\_forever_\Interface\AddOns`. They fill the same `MelloUI_VoicePack` folder next to MelloUI. The `.toc` file must be directly inside `MelloUI_VoicePack`, not in another folder.
4. Had the old pack, `MelloUI_VoiceOverData`? Delete that folder. `MelloUI_VoicePack` replaces it, and MelloUI never uses the old one while the new one is installed.
5. Start the game, tick **MelloUI Voice Pack** in the addon list at the character screen. That's it. `/vo packs` in game shows the pack is loaded.

*(Still on the old pack? It keeps playing until you install the new one, and MelloUI tells you once in chat where to get it.)*

## 🗺️ The map that actually helps

- **Fog Of War:** switch it on (Map page) and the places you haven't explored stay hidden, as on the game's own world map, until you walk there; off, they show faintly (2.1.42).
- **Coordinates:** switch on **Map Coordinates** (Map page) for your coordinates in the line under the map, and the mouse's while it is over the map, on the zone the line names (2.1.41). **Minimap Coordinates** (Minimap page, the Coordinates part) puts yours right under the map picture, and the mouse's in gold while it is over the minimap: with the Services row in the minimap's frame, at the right end of the line with the "Services" title, just left of Route's distance when that shows. Nothing under the minimap moves. Both follow the game's own choice of tenths or whole numbers.
- **Opens where you are:** the first time you open the map after logging in, it shows your current zone, a city's own map in a city (2.1.40); after that, each open centres on you at the zoom you left it.
- **Your size, your place:** drag the dotted grip in the map's bottom-right corner to make the map bigger or smaller (its quest log keeps its size, so it stays readable on any screen; right-click the grip for the standard size and place), and drag its title bar to move the window. No Edit Layout needed.
- **One window, nothing covered:** your quest log, the map's layers and Dungeon Info open in a panel beside the whole map. The round buttons between them pick one (L opens your quests); click the lit one to fold the panel away and the window narrows to the map.
- **Quest List:** every quest in the zone next to your map. Who gives it, where they stand, what's left to do, how much of the zone you've finished. Filters for dungeons, raids, class quests, events. Its quests are Questie's: it needs Questie installed (2.1.52).
- **Pins for everything:** quest givers, hand-ins, dungeon doors, boats, zeppelins, flight masters. Click a door to see its quests, click a boat to get routed to the dock. The **Icons** slider in the map's title row makes every icon on it bigger or smaller (50 to 200 %), other addons' icons such as Questie's too.
- **RareScanner:** with RareScanner installed, its rares, treasures and events show on the map in MelloUI's look (2.1.43): MelloUI's icon on a plate, its rim gold with a glow for one you just saw, red for one you haven't found yet, muted for one you found before, and faded once it's killed or opened. Hover one for its name and state, click it to put your pin there. RareScanner decides what shows (its own filters and options); its icons on the minimap wear the same look.
- **GatherMate2:** with GatherMate2 installed, its gathering nodes show on the map and the minimap in MelloUI's icons (2.1.61): each ore in its own colour (copper, tin, iron, mithril, thorium and the rest) and each herb drawn as itself (2.1.72), one icon each for fishing pools and treasures. GatherMate2 decides what shows (its filters, size and opacity); its tracking circle on the minimap stays its own. A node with no MelloUI icon keeps GatherMate2's picture. Switch it off on the Addons page (Use with MelloUI).
- **HandyNotes:** with a HandyNotes plugin that marks dungeon and raid entrances (HandyNotes: WoW Forever), its entrances are the map's (2.1.116): MelloUI's dungeon and raid marks at its places, at every zoom, with MelloUI's tooltip (levels, bosses, your quests there, the plugin's own words such as "Back entrance") and a click that opens Dungeon Info; a right-click opens the plugin's own menu. Where the plugin marks a door, MelloUI's own mark of it steps aside, so each door has one mark; the doors only MelloUI marks (Naxxramas, Dire Maul's other wings, a dungeon's second door) stay, and all of MelloUI's come back when the plugin's entrances are hidden or off. The map's **Dungeons and raids** switch shows or hides them all.
- **Quest areas that touch:** areas whose places lie within about 120 yards of each other show one gold outline instead of a stack of rings (2.1.43). Each objective keeps its marks and its white dots where it is done; hover one of its marks and its own area shows lit inside the outline, which steps back with the other marks. The same on the game's own map and on the minimap (a minimap mark lifts when you hover it, as on the map).
- **Smart Route:** a trail of red dots along real roads to wherever you're going, plus an arrow. Cut a corner or take a shortcut? It just keeps going instead of nagging you to turn around. It learns the roads you walk.
- **Service Finder:** need a mailbox, a repair guy, an inn, a trainer? Little icons under the minimap. Click one, the arrow takes you to the nearest.
- **Nearest quest first:** MelloUI's Quest Tracker sorts your quests by distance, shows how far each one is and who takes a finished quest back.
- **Quest tooltips:** an item your quest needs shows your progress; an NPC says "Turn in here" when your quest is ready for them.
- **Flights:** the flight map shows where your route flies and how long it takes, and the arrow counts down to your landing.
- **Dungeon Info:** every dungeon and raid beside the map, its bosses in order and what each one drops, and the rare drops of its other creatures (**Trash drops**, with who drops each). Star the items you want: when one drops, its loot roll shines gold and lights Need. **Pick Up Quests** routes you to all of a dungeon's quests in the fastest order, then to its door. Open it with the door button beside the map, a click on a dungeon's door, or `/dungeoninfo`.
  - Forever's own dungeons' loot is not in the game's files: every list of it is collected from players. Dungeon Info lists their bosses' loot from [DungeonMaster](https://www.curseforge.com/wow/addons/dungeonmaster) by MalkDev (GPL-3.0), which also has the drops Forever changed in the classic dungeons. It shows the drop rates players collect for [Everloot](https://everloot.app) (CC BY-SA 4.0) as they come in, and counts what falls in front of you: a boss's kills and drops, the corpses you loot and their rare drops, giving each a chance. With **DungeonJournal** installed, its loot lists show too. `/dungeoninfo export` gives you a text of what you have seen: post it in MelloUI's Discord and it goes into the next update for everyone.
  - **Dungeon maps:** inside a dungeon or raid the map (M) opens on its own map, with Dungeon Info's page beside it (its bosses and their loot). The classic dungeons and raids show Blizzard's own drawn maps, floor by floor (the game holds the drawings but never shows them); Forever's own dungeons show the fan-made maps of Santiago Reyes ("Atlas de Azeroth: Forever", used with his kind permission; the footer names him, his watermark stays on the parchment). The drawings mark their own bosses and ways in, so the map adds no pins of its own. From outside, a click on a dungeon's door on the map, or on its row in Dungeon Info, shows its map the same way. **World map** at the top left, or a right-click at the whole dungeon, goes back to the world. Your arrow shows where the game gives your place inside. A dungeon of several floors comes in **floors**, named as the game names them: pick one in the row above the map; the map opens on the floor you stand in and follows you into the next. Switch it off on the Map page (**Dungeon Maps**).
  - **Battlegrounds:** inside a battleground the map opens on the battleground's own map, as the game's map does: you and your group, its flags (on the ground or with whoever carries them) and its vehicles, and its bases, towers, graveyards and camps in the game's own icons, which change with who holds them (Alliance, Horde, contested or nobody). Hover one for its name and state. (2.1.89) Hover a group member's dot on it to see who it is: their name at the pointer in their class colour, every name when several dots lie together.

## 👥 Small things you'll use every day

- **Party Markers:** your group's class icons float over their heads, green ring for the healer. No more "who heals?" (Open world only, the game hides friendly nameplates in dungeons.)
- **Names:** everyone in Forever has a surname now. Too much? Show first names only. Or last names. Frames, nameplates and your own head, one setting.
- **Bars & fonts:** pick your health bar style, pick a font for text, chat, titles and damage numbers, and how big each one is.
- **Chat:** short channel tags, class colours, input box on top if you want it, one background opacity for every chat window.
- **Auto-vendor:** sells your greys and repairs your gear the moment you talk to a merchant.
- **Dungeon Call** (2.1.116, on): list yourself for a dungeon in the Group Finder and the other MelloUI players who fit it get a small call at the top of their screen. They pick a role and join; you invite them from one list. Its button on the Services bar switches it off and on.
- **Quality Gems:** every item in your bags, the bank and the guild bank wears a small gem in its quality's colour (grey junk, white common, then green, blue, purple, orange), so junk and loot worth keeping jump out at a glance. Windows > Bags (the Bank and the Guild bank too).
- **Grey Out Junk** (0.16.0, on): junk (grey quality) items show grey in the same three windows; the
  game's own grey for an item you picked up does not take it off.
- **Special bags** (0.16.0): the slots of a profession or ammo bag (mining, herbs, enchanting, a quiver, a soul
  bag ...) wear their bag type's colour on the slot border, so you see at a glance which slots take what.
- **And:** cooldown numbers on buttons, clean dark tooltips, CC and quest icons on nameplates, FPS and latency, hidden micro menu and bag bar, class medallions on portraits.

## 🧺 Errands, handled

A small round button beside your portrait taps you on the shoulder, then tucks itself away: drink or food running low, new mail, gear wearing out, a trainer with something new. Several at once? One button with a count; point at it and the others slide out. Click one and the arrow takes you to the nearest place for it; close to the NPC, a click targets them. Right-click says "not now".

- **Restock** keeps a list per character and reminds you before you run dry. Its window is a catalogue by kind (drink, food, ammo, potions, elixirs, scrolls, poisons, reagents) with a search box: tick each item to keep and set how many; items show their tooltips. Hunters keep pet food by diet (meat, fish, bread, cheese, fruit, fungus).
- **Mail Recipients** (2.1.84): a button beside the mailbox's To field opens a list beside Send Mail. On top your own groups (Pinned is the first; the group button on a name puts it in a group or makes a new one, and any name goes in), then **Recent** (the last five names you wrote to), your other characters with their class, level and two professions, and your Battle.net friends' characters. Click a name and the letter has its address. What you type in To narrows the list, your guild and friends list included, and typing a profession finds its characters. The **Professions** view shows who has which profession, best skill first. A character you deleted moves to **Hidden** at the list's foot by itself, the bin on a name takes any name off, and Hidden brings one back. A **?** marks a class MelloUI does not know yet: it is learned when that character logs in, or click the ? to pick it. Its settings: Quality of Life > Automation > Mail.
- In an inn or a city every reminder stays up until it is done (restocked, a mailbox opened, gear repaired, your new spells or a profession's next rank learned) or you leave.
- At a shop that sells what you are low on, a small shopping list opens beside it. Nothing is bought until you click **Buy**.
- Bags almost full, talent points to spend and Well Fed running out get the same little button.
- So do your buffs: a poison or an oil that ran out on your weapon (while you carry one to put back), one of your own buffs missing on you, and your buffs missing on your group, with their names. They stay up until it is back on, in fights too, and a click puts it back on (out of combat).
- It all lives on **Quality of Life > Reminders**, one switch per reminder. The Services bar's **Errands** group shows the same reminders.
- The button follows your player frame. With **Detach From Portrait** on, it has a place of its own: move it in **Edit Layout**. Near a screen edge, its line and extra buttons open on the side with room.

And what needs you *right now* shows up as small widgets in one column, each with a gold ring for its time: loot rolls (Need, Greed, Pass right there), the way back to your corpse, a timed quest's clock, summons and resurrect offers (Accept or Decline), ready checks, whispers (Reply opens the conversation), a hungry pet (Feed Pet), outbid / sold / won at the auction house, your crafting batch ("Crafting 12 of 20") and a profession cooldown that's ready again. Voice Over lives there too, always at the bottom: nothing moves what's being read, and a fight never stops it. Loot rolls, summons and ready checks sit right above it; at most four show at once (**Most Widgets Shown**), the rest wait in a slim "+2 more" row you can click open, and whispers or the auction house step aside in a fight and come back after. Move and size the column in Edit Layout; each one has its switch on the Reminders page's **Widgets** tab.

## 🧭 Set up in a minute

The first time you log in with MelloUI, a few seconds in, the installer walks you through your setup, one step at a time. Every step shows a picture of what you pick, and the recommended answer is picked to begin with:

1. **Skin:** how everything looks, the game's frames and MelloUI's own windows and features alike. **Default** is the game's own look, **Modern** (recommended) MelloUI's slate and gold, **Oldschool** the painted look (with MelloUI Oldschool installed; without it, its card gives you the CurseForge link to copy).
2. **Layout:** Mello's layout fitted to your screen, or your own Edit Mode layout as it is.
3. **Party and raid:** Group Frames or the game's party portraits, with Show Yourself In Your Party, Flip Horizontally (portraits) and Party Markers.
4. **Quests and travel:** the Quest Tracker, the Quest List, Route, the Map, Voice Over, Services and Dungeon Info, each a switch.
5. **Combat:** Nameplates, Combat Text, the Damage Meter, the heal and cooldown effects and the Personal Display.
6. **Chat:** Chat View or the plain chat.
7. **Minimap and widgets:** the map column, Reminders and Widgets.
8. **Bags:** bags by kind or separate bags, with Gains, Restock and Discard.
9. **Sound:** MelloUI's sounds or the game's.

Each feature you keep comes with Mello's own settings for it; change them any time in `/mello`. Nothing changes until you install. Dark Mode is yours: the installer never changes it and no profile carries it.

Then:

- **Your screen:** Mello's layout was made on a 21:9 screen; the installer fits it to yours (pieces at an edge or in a corner keep their distance to it, on a 32:9 screen too, the middle group tightens, then everything is checked for overlaps). Leave the Edit Mode layout out if you like: your own Edit Mode layouts always stay, and your UI scale is never changed.
- **Review:** what will change, before anything does.
- **Install:** your current setup is saved as the profile **Before install** first. Then you have 15 seconds: **Keep** the new setup, or **Revert** to go back at once; if you don't answer, it goes back by itself. A fight or Edit Mode pauses the countdown, and a `/reload` in the middle brings it back with 15 seconds. Before install stays on the Profiles page, so you can load it later too.
- **Done:** take the tour, open MelloUI, or reload once if the fonts over characters' heads changed.

Close it without installing and nothing changes. Run it again any time: **Install…** at the bottom of `/mello`, **Install again** on its Home page, or `/mello install`. Updating from an earlier version? No installer, just one line in chat. If you put Mello's layout in with 0.13.x, press **Fit to this screen** once on Home > Your setup (or type `/mello layout apply`): the Services row under the minimap is shorter since 0.14.0, and the fit closes the gap under it. The game keeps the Edit Mode layout per character: on another character, `/mello layout apply` makes Mello's layout the active one there too.

## ⚙️ The settings window

`/mello`, or the **MelloUI** button in the game menu (Escape), opens it. A page's name after it opens that page: `/mello chat`, `/mello unit frames`, `/mello fonts` (a module's name works too).

- **The window:** one painted window in each skin (Modern, Default, Oldschool): the side list on the left, the page's title and its tabs across the top, the page in the middle, and along the bottom **Reset this page**, **Language**, **Preview** (below), **Install…** (the installer) and **Close**. Only the middle changes as you go. While it is open its painting moves a little: flames along Modern's lines and its compass roses (they swing and settle as you change page), a lamp's glint on Default's metal, candlelight and embers on Oldschool's stone; **Reduce Motion** (Animations > General) keeps it still. Under Oldschool the pages lie on its parchment, in dark ink (the controls keep their own look, a cog's panel stays dark).
- **Preview:** see how your interface behaves in a fight before you are in one. The button opens a list: **Solo Fight** and **Party Fight** play everything, then one part at a time: **Fader**, **Reminders**, **Widget Column**, **Party Frames**, **Damage Meter**, **Combat Text**, **Gains** and **Personal Display**. A click plays a short scene (about 26 seconds) with made-up names and numbers: resting, the pull, a fight, the kill and after it. The settings window steps aside while it plays and comes back after; a strip at the top of the screen names what plays, the moment ("Resting", "In a fight", "After the fight") and has **Stop**. What you set shows as you set it: what you fade In Combat comes back in the fight and fades after it, the reminders hide in the fight, the widgets that wait for a fight's end fold away. Party Fight and Party Frames draw stand-ins where your party frames sit (the game shows its own only in a real group), their health falling and healed back; the meter's numbers and race bar show the made-up group, and the fight summary after the kill says it is made up (it is never in your Fight History). Combat Damage Style shows at your target's nameplate while you have a target. A part whose module is off is dimmed in the list. Out of combat only: a real fight, or opening Edit Layout, stops it at once (the settings window then stays shut). `/mello preview solo`, `party` or a part's word (`fader`, `reminders`, `widgets`, `partyframes`, `meter`, `combattext`, `gains`, `personal`), and `/mello preview stop`.
- **Side list:** at the top a row of icon buttons: **Home**, **Edit Layout** (move and resize the interface on the screen itself, as in Drag. Everything. above; it works with UI Modifications off too), **Profiles**, **Addons** and **Supporters** (the people who help keep MelloUI going, their names on three tier banners since 2.1.37, with MelloUI's Patreon and Discord addresses in a copy box; the list grows with each update). Point at one for its name. Under them the search box, then the pages in four groups, all in view without scrolling (with MelloUI Oldschool installed its page is one row more, and the list scrolls by that row): **The look** (Look, Windows, Fader, Animations, and Oldschool: the painted reskin's own settings), **Frames and bars** (Unit & Group Frames, Nameplates, Bars, Minimap, Damage Meter, Buffs & Debuffs, Chat), **Quests and travel** (Quest Tracker, Quest List, Route, Map with Dungeon Info, and Quality of Life: four tabs, Automation (Vendor, Restock, Quests, Role Picker, Mail), On screen (Notices, Combat Text, Gains, Error Messages, Dungeon Call), Reminders and widgets (Reminders, Widgets, FPS / Latency) and Tooltip, each one scroll with every helper under its own switch and a **Jump to** line on top) and **Sound** (Voice Over, Custom Sounds). Click a group's name to fold it away. A dot at a page's right edge tells its state: full when everything the page switches is on, half when only some of it is, a ring when it is off, none where there is nothing to switch. A page whose switch is off has a dimmed icon, and a name too long for the list shows in full when you point at it. At the bottom: MelloUI's version, its share of each frame and the memory it holds.
- **Pages:** every page is laid out the same way. At the top its name and what it holds. A tab that is a feature opens with a bar: its switch, its name, the other tabs it also switches and one line saying what it is (point at the switch for the whole text). That bar is the one place a feature is turned on. Off, the tab says what you get instead and puts its settings away; what still works without it stays. (Look's is **UI Modifications**: the painted reskin and every feature that tunes the interface go with it; the palette, the UI Shade and Reduce Motion keep working without it.) At the bottom, **Reset this page** (every setting on the page back to its default, on every tab; on a page with a picker, for the one picked and the settings every pick shares; the switches of whole modules and what is your character's own stay; it asks first, saying how many settings change). Under it the tabs, and on every tab the same sections in the same order: General, Look, Text, Layout, Behaviour, Sound, Advanced (a section with nothing in it is left out). Pages and tabs slide and fade in, and the wheel glides the page and the list; Reduce Motion (Animations > General) makes all of it instant.
- **Every setting in one place:** each setting lives on one page only. What the whole interface shares (the palette, the Kit Colours, the borders, the Font Style and its sizes, the UI Shade and its areas, the parchment sheets, Dark Mode's brightness, the bar texture and the health bar colours) lives on **Look**: **Fonts** holds every font of the interface (the Font Style, its sizes and faces, then a card for each part with its own: Unit Frames, Party & Raid, Buffs & Debuffs, Personal Display, Quest Tracker, Combat Text, FPS / Latency), **Textures** every bar's texture (Every Bar, then each kind of bar, Same as Every Bar until you pick one), the tooltip's and the chat's backgrounds and borders, **Colours** the health bar colours and the execute range. A page it touches shows a **link row**: the setting's value and a button naming the page it lives on (**Look >**, **Minimap >**, **Windows >**) that takes you to it.
- **Designers:** Unit & Group Frames is a designer. Its frames stand in a row at the top: Player, Target, Focus, Pet, Buffs, Party, Raid, Personal, and **All frames** for what every frame shares (the debuff glow). Pick one: its tab shows everything it has in one scroll, the frame's own options first, then each part's under its own head ("Name": gold, with the block's one rule), its sections small labels under it ("Text", "Layout"). Beside the preview the **Parts** are a list (Name, Health bar, Portrait…): click a part there, or on the preview, and the page jumps to its options and outlines them. A part you can hide has a **Show** switch at its line in that list, the one place for it. A part with nothing to set is not listed. An option that is one setting for several frames is marked **Shared**, and its tooltip names the others. The **Party** and **Raid** frames show your frame large at the top (it stays there while the page scrolls): click a part on it to jump to that part's options, or a part in the Parts list. The **Player**, **Target**, **Focus** and **Pet** frames show a copy of the game's own frame at the top, drawn with your settings (the bars, the names, the values, the portrait) at the game's own size, so it is as sharp as your frames; click its portrait, health bar, name or values to open that part. Each text part (a name, the values, the health text, the buff and indicator numbers, the Personal Display's text) has its own **Font** in its Text section: **Shared** keeps the face Look > Fonts gives it.
- **Pickers:** Action Bars (Action Bars, Micro Menu, Bag Bar) and Windows (every game window the reskin dresses, from the AddOn list to the Trainers) have a picker at the top: the page's settings are for the one picked. **Copy from…** gives it another one's settings; it asks first ("Copy the Micro Menu bar's settings to Action Bars?"). **All**, beside a setting, gives its value to every one that has it; it shows while their values differ. A setting that is one for several says **shared**, and its tooltip names them.
- **Pictures:** the looks you choose by sight (the borders, the backdrops and backgrounds, the minimap's shape and square border) show the chosen one's picture. Click it and every choice opens as a picture under the row; a click on one puts it on at once. Not in a fight.
- **Two to a line:** the options stand in two columns, each one's note under its name; a module's own switch, a list of long choices, the headings and the frame designers' own parts take the whole width. When options show or hide, the ones after them close up, still two to a line.
- **Options that need a switch:** an option that only works while a switch is on (its module's, UI Modifications', a choice it needs) shows once that switch is on; a tab with nothing to show says what wakes it ("Switch on "UI Modifications" first (Look).", "Not for AddOn list"). A switch's own settings (Shade Strength under UI Shade, Execute Below under Execute Range) sit behind the **cog** beside it, shown while the switch is on: click it for a small panel with them. A search for an option that is hidden takes you to the switch that shows it.
- **Animations** (2.1.20): every animation MelloUI plays has one page, in The look. **Reduce Motion** stands on top of its General tab (it stops them all, with **Windows Fade In** under it); then a tab for each place they play: **Frames** (Heal Effects, Cooldown Effects, the Personal Display's moments), **Nameplates** (Impact Effects), **Bars & Windows** (Cooldown Ready Flash, Level Up, the bag window's four, Progress Motion, Trays Slide Out) and **Travel** (Route Draws In, the Wisp, Arrival Light). A **Play** button beside each one plays it once where it plays (your frame, your target's nameplate, the bag window, the route), the window stepping aside while it does; one that is switched off says so. The glows that tell you something (the threat halo, the resting glow, Debuff Glow, Low Health, Loss Of Control, Loot Sparkles) stay on their own pages.
- **Search:** the box at the top of the side list finds any setting, page, tab or pick. Type two letters or more: the list shows what matches, best first (a name that matches, then its place, then what it does), each with its place over its name as a breadcrumb (Page > Tab > Section: "Look > Fonts > Text") and the New tag if it is new; "Bank" finds "Windows > Bank". Point at a result for its whole place and what it does. Click one, or pick it with Up and Down and press Enter: its page opens on its tab and pick, at that setting, which lights up for a moment. Escape, the little X or an empty box brings the side list back. If a fight starts while you type, the keys go back to your character and your search stays.
- **Home:** the Tutorial, What's new (Earlier versions for the rest; a line with an arrow is about a setting: click it to open that setting, and **Back to Home** beside the tabs brings you back), Your setup (the profile in use, with a list to load another; the palette and your Kit Colours, each with Change… to its row on Look; your screen, with **Fit to this screen** when Mello's layout was fitted to another one; Install again) and Help with every command.
- **New tags:** everything this update added (a switch, a slider, a dropdown, a button) has a small gold **New** tag right after its name. The tags also lead the way: on its page's entry in the side list (on a group's name while it is folded), on the tab that holds it, on the **Edit Layout** entry, and at the top of What's new. The next update's new options get the tags; this update's go away by themselves.
- **Addons** (2.1.44, after Profiles in the side list): the addons MelloUI works with. **Installed** has a card for each one you run: its version, whether MelloUI's work with it is **Working**, **Partly** (an update of that addon changed something MelloUI reads: that part switches itself off, the card says which) or **Off**; **Use with MelloUI** (off, MelloUI leaves that addon alone from your next /reload: its look, its data, its settings; two quest trackers still never show at once); what MelloUI does with it; buttons to its settings in MelloUI; and what MelloUI switched off in it once, with **Switch back on**. **Compatibility** lists every addon MelloUI works with, installed or not, each with its link to copy (click it, then Ctrl+C), and the link to ask for another on MelloUI's Discord (`/mello compatibility` opens it). **Who does what** says, for the jobs two addons could both do (the quest tracker, rare alerts, Polestar's automation...), which one does each now. SharedMedia (2.1.45) has its card too, under Look and sound: its fonts, textures and sounds in MelloUI's lists. Every leveling guide Route follows has its card under Quests and guides (2.1.51: Follow The Arrow, Azeroth Pilot Reloaded, Guidelime and FlowUp joined RestedXP, Zygor, Polestar and TomTom); each one Route follows has **Show its own arrow too**, which keeps that guide's own arrow on screen beside MelloUI's World Marker (its window stays hidden). Guidelime is followed through its own "Use TomTom arrow" option, so TomTom's card switches it. FlowUp keeps its steps to itself: Route follows the map pin it lays for each step, and its arrow stays in its own window (its own Arrow option). Offhand (2.1.51, under Frames), which spreads the UI over two screens: the World Marker's arrow round your character, its wisp and the Level Up card's wisp center on the main screen Offhand keeps for the game (`MelloUI.Integrations.PlayArea`), not between the screens.
- **Long lists:** a dropdown with many choices (the fonts, the Windows picker) shows 18 at a time, never more than half the screen, with a scroll bar; the mouse wheel scrolls it, and it opens at your current choice.
- Drag the window by its top edge: it stays where you put it. Escape closes it. At a large Font Style a page's tabs take a second row.

## 💾 Your settings are safe

The game saves your settings like any addon's, so they're still there after a restart. Each character keeps its own profile (2.1.46): your changes go into it as you play, and every character comes back as you left it.

Earlier versions could keep a copy in your account macros (**Macro Backup**, from the time the game did not bring settings back after a restart). It is gone: the `MelloUI1`, `MelloUI2`... macros it kept are removed by themselves at your next login, so their slots are free again.

## 🐛 Good to know

- Not every Forever-only NPC is recorded yet; those lines use text-to-speech for now.
- Instance doors new to Forever show up on the map after your first visit (or `/qlmap entrance`).
- Where no road is known yet, the route goes over the walkable ground (0.17.0: measured from the game's own terrain, so it goes round ridges and cliffs). Only where the ground is not known (in an instance) is it a straight guess, and the arrow then says "straight · no known way". Walk it once and it learns.
- Dark Mode only recolours textures (the game's combat rules forbid the rest), so a frame drawn without textures keeps its colours.
- After an update, restart the game once. `/reload` isn't enough for new files.
- The tour uses the game's help tips, so they must be on (Options > Gameplay > Help).

## Install

Download the [latest release](https://github.com/MelloCro/MelloUI/releases/latest) zip (not GitHub's "Source code" zip) and copy every folder in it, `MelloUI` and each `MelloUI_` folder beside it, to:

```
<World of Warcraft>\_forever_\Interface\AddOns\MelloUI
<World of Warcraft>\_forever_\Interface\AddOns\MelloUI_...   (each MelloUI_ folder)
```

`MelloUI_Companion` holds the Route module's road network and quest objective places and only loads when a route needs them; keep it next to MelloUI and enabled. Some features are addons of their own, each a checkbox in the game's AddOns list (untick one to not load it at all): `MelloUI_Chat`, `MelloUI_CombatText`, `MelloUI_QuestList`, `MelloUI_Route` and `MelloUI_VoiceOver`. From a clone of this repository, every `MelloUI_*` folder sits inside the `MelloUI` folder: copy them out into `AddOns` beside it. After installing or updating, restart the game fully once (a `/reload` does not find new folders or files).

Start the game. The settings window has its own **MelloUI** button in the game menu (Escape), or type `/mello`; it is not an entry under Options > AddOns. Forever runs the retail (Midnight era, 12.1.x) API and the Dragonflight style HUD with Camelot specific overrides; this addon targets exactly that client (beta 1.60.1, interface `16001`).

---

# Under the hood

Everything below is the detailed reference: profiles, every slash command, what each module does exactly, and how to build and release the addon.

## Profiles

**Each character its own (2.1.46).** The settings are the account's, one set live at a time; which profile they are is each character's (`MelloUIDB.charProfiles`, by the character's GUID). At login a character whose profile is not the one live gets it put in place before any module starts; a new character gets its own copy of the one last used, named after it ("Name", else "Name - Realm", else "Name 2"). The settings are saved into the character's profile at every logout and /reload and before the player loads or saves another, so a profile is never a stale copy. Loading another character's profile gives this one its own copy ("main profile (Alt)"): nothing one character changes reaches another; loading the character's own profile again goes back to how it was last saved. A profile also records the active Edit Mode layout (UI Modifications' `emKind` / `emName` / `emText`: its kind, its name, the game's share string when it gives one; `MelloUI:RecordEditMode` at every save, the logout's included; unreadable: none, never an older one kept). A profile the player loads, or a new character's first login with its copy, makes that layout active by name (`MelloUI:EditModeToProfile`, the installer's alt-answer path; put in from its string only when no layout of that name is left). A returning character's login or /reload never touches Edit Mode: the game keeps each character's own active layout (2.1.47; 2.1.46 enforced the recorded layout at every login and switched players back to Modern). MelloUI's own elements' places are in the store and measured into every save (`SnapshotPlaces`: any mover registered, a new one included). A profile without a layout (saved before 2.1.46) offers MelloUI's layout as before. The Profiles page and Home name the profile **this character** uses.

The MelloUI settings have a **Profiles** page. "Save current as" stores every setting of every
module under a name, with where everything on the screen stands as you save it: the action bars, the bag bar, the
micro menu, the experience bars and every part and game element you moved (one still at Edit Mode's own default
place stays Edit Mode's; a window keeps the place you gave it); Load replaces all settings with a profile and puts
everything where it says (it asks first, as the profile
list under Your setup on the Home page does; `/mello profile load <name>` loads at once);
"Set default" marks the one
that is applied when the addon starts with no settings at all, such as on a fresh install; out of the box
that is the built-in **Everything Off** profile (every module off, made from the module list
at each login, so it cannot be deleted or overwritten), and the installer opens a few seconds
later (*Set up in a minute* above). The installer adds two more: the shipped **MelloUI**
profile is the setup it builds your picks on, and **Before install** is the setup you had before you last
installed. Profiles are
kept in the saved variables with the rest of the settings, so they stay from one session to the
next. On a development copy, `Tools\bake_routes.py --watch` (the same watcher that bakes the
learned roads) also bakes your own into `Media\Profiles.lua` after each `/reload`. The
watcher never writes the shipped **MelloUI** profile (the setup the installer builds on,
baked from a saved setup by `Tools\installer\bake_full.py --write`) or Everything Off, and
`Tools\release.py` refuses a release while that file holds a stale MelloUI or any other profile,
which would ship to every player (`python Tools\installer\bake_full.py --check` says which). Only
values that differ from the defaults are stored, so a profile is a few hundred bytes.
What is yours stays out of every profile, saved, shared or shipped: your characters' known
flight points, the game settings MelloUI borrowed, steps done once, and Dark Mode (its switch
under UI Modifications and every Dark Mode setting), which is a personal preference; loading a
profile leaves all of it as it is. Loading one also never runs what switching the reskin on by
hand does: Custom Sounds stays as the profile has it and no Edit Mode layout is put in.
The page is four cards: **This character** (the profile it uses, and Save current as), **Profiles** (the list), **Share** and **Import**. To share a profile, click **Share** on its row and copy the string, or **Copy the string** on the Share card for this character's own as it is now; to use someone else's, click **Paste a string…** on the Import card: it says what the string holds and the screen it was made for, then type a name, click **Import as** and load it from the list (a profile from another screen offers Fit to this screen when loaded). `/mello profile` does the same from chat.

## Slash commands

| Command | Effect |
| --- | --- |
| `/mello` | open (or close) the MelloUI configuration window; also the MelloUI button in the game menu |
| `/mello <module>` | open the window on that module's page |
| `/mello list` | list modules and their on/off state |
| `/mello enable <module>` | enable a module |
| `/mello disable <module>` | disable a module |
| `/mello dump [module]` | print the stored settings |
| `/mello status` | whether the client loaded the saved variables, and where the settings in use came from |
| `/mello profile ...` | `save <name>`, `load <name>`, `delete <name>`, `default <name>` or `default none`, `export <name>` (a share string to copy), `import <name>` (paste someone's string in as that profile), `list` (see *Profiles*) |
| `/mello cpu` | CPU time per handler and hook of every module since login (needs `/console scriptProfile 1` and a `/reload`); `/mello cpu reset` zeroes the counters |
| `/mello preload` | How many artwork files Preload Artwork holds, and how many the game has loaded |
| `/mello preview solo` / `party` | a short scene of how the interface behaves in a fight, alone or in a group (the settings window's **Preview**) |
| `/mello preview <part>` | one part alone: `fader`, `reminders`, `widgets`, `partyframes`, `meter`, `combattext`, `gains`; `/mello preview stop` ends it |
| `/mello swing log` | 20 seconds of your swings and shots as the game reports them, to copy from `/mellolog` (Swing Timers) |
| `/mello help` | the command list in chat |
| `/mello tutorial` | the guided tour of the settings window (also the Tutorial button on its Home page) |
| `/mello install` | the installer: a setup for the whole interface, fitted to your screen, with 15 seconds to keep it or go back (also **Install…** at the bottom of the settings window and **Install again** on its Home page) |
| `/mello edit` | Edit Layout: move and resize the interface (also **Edit Layout** at the top of the settings window's side list); `/mello edit dump` logs every element it knows, and why one has no plate, to the copy window |
| `/mello layout` | the Edit Mode layout the reskin is drawn for: `apply` fits it to your screen and puts it into Edit Mode as an account layout ("MelloUI", or "MelloUI <width>x<height>" on another screen size) and makes it active (done once by itself when you switch the reskin on by hand; the installer puts it in for you), `export` prints the active layout's share string for baking into `Media\EditModeLayout.lua` |
| `/mellolog [clear]` | the copy window with what the dump commands logged (`clear` empties it) |
| `/mellobug [clear]` | when the game says MelloUI was blocked from an action: a report of the last blocks (the function, combat, MelloUI's frame times) in the copy window, to send with a bug report (`clear` forgets them) |
| `/mello combattext test` | Combat Text: a few sample lines in the chosen style |
| `/vo ...` | Voice Over: `stop`, `pause`, `skip`, `test`, `voices`, `npc`, `packs`, `lines`, `reset` |
| `/qlmap` | Quest List map pins: diagnostics, and `dock`, `zeppelin`, `arrive`, `entrance`, `remove`, `list` to record pins by hand (see Quest List) |
| `/route` | Route: how much has been learned, the current route, your map and how Route places you on it, and how many flight times it has learned; `/route quest` (what the client reports for the tracked quest), `/route pin` (where the game has the World Marker's place, and how far above or below), `/route gamepoint` (a followed quest's World Marker on the game's own point, the default, or on MelloUI's own pin), `/route clear`, `/route reset confirm`, `/route dots` (the route painters, for the copy window), `/route guide` (following the levelling guides off and on: RestedXP Guides, Follow The Arrow, Azeroth Pilot Reloaded, TomTom's arrow; Guidelime through its "Use TomTom arrow" option) |
| `/services [kind]` | Services: open the nearest-service menu, or route straight to the nearest `repair`, `mailbox`, `innkeeper`, `flight`, `auction`, `bank`, `class trainer`, `profession trainer`, `barber`, `transmog`, `anvil`, `forge`, `cooking fire` or `moonwell` |
| `/restock` | Restock: your Restock List window (what this character keeps in its bags) |
| `/sfx` | Custom Sounds: the state; `/sfx play <name>` auditions a sound, `/sfx list` names them, `/sfx log` prints every sound kit the game plays and what replaced it, `/sfx kit <id>` what a kit maps to; `/sfxdump` the last sound events in the copy window |
| `/kitwhat` | every kit texture under the mouse cursor, back to front: the piece, its size, its crop, its tint, the frame it is on (for a background that is not the one expected) |
| `/xxdump` | every reskinned window and HUD area has a dump command that logs its frames to the copy window: `/cpdump` (character), `/sbdump`, `/profdump`, `/legdump`, `/qldump` (quest log), `/gfdump`, `/gdump` (guild), `/coldump`, `/socdump`, `/ufdump`, `/cbdump`, `/rfdump`, `/abdump`, `/bagdump`, `/mmdump`, `/trdump`, `/chdump`, `/dmdump`, `/ttdump`, `/npdump`, `/pmdump` (party markers), `/icondump` (class icons), `/sfxdump` (custom sounds), `/kitdemo` |

## Modules

### Palettes and the UI Shade (UI Modifications)

**Palette** (UI Modifications, set on Look > General above Kit Colours; Home's Your setup
names it): Ember (the default), Obsidian, Obsidian Vibrant,
Royal Azure, Royal Azure Vibrant, Fel Ember and Fel Ember Vibrant. A palette is ten colours
(the window, the inner panel, raised panels, borders, trim, text, muted text, the selected tab,
its gold trim, the hover), and everything MelloUI draws takes its colours from the one in use:
its windows, texts, highlights, the notice, Route's lines, the shades. Each palette but Ember
has its own painted kit (`Media\Kit<Name>`); **Kit Colours** then offers that kit or the
Original, and under Ember Warm iron, Bronze and the Original as before. A switch changes
everything at once, with no `/reload`, and works with UI Modifications off too. The installer's
Oldschool skin puts in Ember, Default and Modern Gilded Slate; Fit to this screen keeps yours. A few
colours carry a meaning and stay the same in every palette: the chat channels, Voice Over's
states, Route's straight-guess blue and beam red, the map's quest-giver blue, and the dark red
of what you can't use or learn (merchants, trade, trainers).

**UI Shade** (on) and **Shade Strength** (70 %, 30-90 %) on Look > General, with a switch per
area there (each area's own page links to it): Windows, Action Bars, Cast Bars, Unit Frames,
Chat (the whisper popups too), Bags, Minimap (and the Services bar), Tracker (the objective
tracker and the Quest Tracker), Buffs, Event Widgets and Nameplates. Every outline piece of the painted kit gets a soft dark shade of its own shape,
laid under it so it never darkens the window's own stone: the outer rails, title plates, rings
and crests of the windows, the bars' backdrops and end caps (and the rims of bars with no
backdrop), the brackets and plates of the cast bars, the rings, bar brackets and
orbs of the unit and party frames, the chat rail, tabs, minimized card and input box, the
minimap's ring or square frame and zone plate, the objective tracker's rail and title plate and the Quest Tracker's panel, each aura's
rim, the battleground and event widgets' bars (and a soft band behind their score and timer
lines), and the nameplates on Whole plate. A window gets its shade on its first show; nothing
is made at login for what you have not opened. The shade takes the palette's darkest tone and
needs the reskin (each area follows its own part of it).

**Parchment Style** (Oldschool > Parchment, above the parchment switches): how the parchment looks
wherever it shows, on the sheets you switched on (tooltips, chat, whispers, the trackers, the
meter, the character window, the dialogs) and on the quest log, quest and spell book pages.
**Burnt paper** (the default since 0.20.1): warm paper with burnt edges, the big pages with
curled corners. **Classic vellum**: the vellum with painted brush-stroke edges from before 0.20.1.
It switches at once, no `/reload`; each sheet builds the look it shows on its first need.

### Quality Gems (Backpack Kit)

**Quality Gems** (on; Windows, on the Bags, Bank or Guild bank pick): every item in the bag windows,
the bank and the guild bank shows a small gem in the top-left corner of its slot, in the game's
own colour for its quality: grey for junk, white for common, green, blue, purple, orange, and the
artifact and heirloom colours. It is the gem the parchment tooltips put before item names, about
a third of the slot's size, 2 px in from the icon's corner; the stack count keeps its corner.
While the game shows its own mark in the top-left corner (the junk coin at a merchant, the
upgrade arrow, the "!" on an item that starts a quest, the quality badge on a crafting reagent,
which crafted gear wears while the Professions window is open) the gem moves to the top-right
corner, and a slot the search box dims has its gem dimmed too. An empty slot shows none, and
neither do the bank's bag slots (they hold bags). The gems belong to the painted slots: a window
whose reskin is off (its Painted Skin on the Windows page, or the reskin itself) shows none. The
one switch covers all three windows and shows on each one's pick, live while that window's
Painted Skin is on, so it can be changed on the Bank while the Bags' skin is off. Nothing is made
at login: a slot's gem is made the first time it holds an item, and the game's own updates of the
slot recolour it.

### Dark Mode

Darkens the Blizzard artwork by desaturating and tinting the frame textures. No layout is
changed, so Edit Mode keeps working and nothing secure is touched.

Components (each with its own toggle): unit frames, cast bars, action bars, action bar end
caps (gryphons), nameplates, personal resource display, experience/reputation/honor bars,
cooldown manager, micro menu and bag bar, minimap, chat frame, buffs and
debuffs. Extra options: brightness, desaturate, aura icon border, keep dispel
colours on debuff borders.

Parchment is never dimmed (2.1.21): its text is dark ink, so every parchment keeps its light --
the chat's, the Quest Tracker's, the tooltips', the windows' sheets and pages, and a background
set to parchment.

Dark Mode is a personal preference: its switch and every setting here stay out of profiles,
shared strings and the shipped MelloUI profile, and no installer setup changes it (Fresh
start's dark mode row sets it as you choose). A new character starts with it off.

### Bars

One designer page for your bars: pick **Action Bars**, **Menu & Bags**, **Cast Bar**, **Swing Timers**, **XP & Rep**
or **Cooldowns** (the game's Cooldown Manager), then a part of it (a button, the cooldown timer, the end caps, the
page arrows; the micro menu or the bag bar; a swing bar; the XP bar) for its own settings; the bar's own settings
are under the parts'. Keybind Mode is in the page's header. The painted action bar skin's settings are on Oldschool,
and the cooldown timers' style (text size, tenths, colours, minimum duration) on Look > Icons, as it is the action
bars' and the nameplates' alike. The damage meter is on **Damage Meter**, the FPS / latency readout on **Quality of Life > FPS / Latency**.

On Action Bars, the stage lists your bars as strips (Bars 1 to 8, the stance and pet bars) beside the picked one, drawn
large as the game lays it with your settings: a click on a strip makes it the bar the Layout rows set (Which Bar), a
click on a part of the bar opens its settings. Cooldown, Out of range and Pressed show the cooldown timer, the range
colours and the press light; Action Bar 1's end caps and page arrows show faint while Hide Bar Art and Hide Page
Arrows hide them.

### Action Bars (backdrops)

The reskin can put a painted backdrop round each bar: a frame with a gem on each outer
corner and stone behind the buttons. Each element has its own switch (Bars > Action Bars for
Action Bars 1 to 8 and the stance, pet, possess and totem bars; Menu & Bags for the micro menu and the bag bar; XP &
Rep for the two experience / reputation bars). A new install starts with none; the installer's
MelloUI setup turns on Action Bar 1's, the micro menu's and the bag bar's, and a player from
before 0.18.5 keeps the backdrops they had.

- **Placed together, one backdrop.** Elements whose backdrops would touch (about a third of a
  button apart, as Edit Mode snaps them) share one outline, whatever the shape: stacked bars, a
  column beside a row, the micro menu and the bag bar on the end of a bar. Its outer corners get
  gems, its inner corners the turned joint, and the stone runs through it as one surface.
- **One on is enough.** A shared backdrop shows when one of its elements has its switch on; the
  others join it as they are.
- **Its look is its leader's:** Action Bar 1, then the other bars in order, then the micro menu,
  then the bag bar. The painted gems and backgrounds are on Oldschool > Frame Art, per bar (Action Bars, Micro
  Menu, Bag Bar); the experience bars wear the action bars' look.
- **The experience and reputation bars fit.** In a shared backdrop with bars above or below
  them they take those bars' width, by their scale, within 0.85 to 1.25 times their own; past
  that they keep their size and the outline goes round them as they are. Their bracket gives
  way to the backdrop's rails. Set their width in Edit Mode's Size to bring them in range.
- Laid out again after any change (a bar moved, shown or hidden, a setting), never in a fight:
  what waits for a fight's end is done when it is over.
- `/abdump backdrops` lists the elements, their switches and rects, what each backdrop draws
  and the experience bars' fit.

### Bar Textures

Swaps the fill texture of health and power bars (player, target, focus, pet, party, boss,
target-of-target), raid-style party and raid frames, nameplate health and cast bars, the personal resource display, the
experience / reputation / honor bars, cast bars and the cooldown manager bars. Ships with
Flat, Smooth, Gloss and Minimalist textures, lists the two Blizzard bar textures and any
LibSharedMedia status bar textures (also from a SharedMedia pack that loads after MelloUI: the list catches up as it
registers them), and reads custom files from `Media\Textures` listed in
`Media\CustomTextures.lua`. Every bar's texture is on **Look > Textures** (Every Bar, then each kind of bar); the frames' pages link there. Colours that Blizzard baked into its atlases (power types,
experience, reputation, cast states) are re-applied so bars keep their meaning.

- **Nameplate Designer** (2.1.24; the Nameplates page, Enemies): the preview shows every part at once (your target's combo points, threat line and swing badge too). Drag any part to a place round the plate -- the name, the cast bar, the enemy's buffs, your debuffs, the level badge, the raid marker, the CC and quest icons, the combo points, the threat line, the swing badge -- or click a + for a spot; the wheel sizes the icons and the cast bar, the arrow keys nudge, right-click hides one or puts it back in its own place. Each place is kept on the plate's health bar, so the live plates follow it. **Own Plate Size** (the Health bar part, Layout) gives the plates your **Plate Width** and **Plate Height** instead of the game's. Two parts on one spot are outlined red.

### Chat

- **Parchment** (Chat > Chat Frame > Look): the chat on the kit's parchment, every line in dark ink (names with their
  class gems, links and tags in the inks), with either Chat View: the Minimal panel and its whisper window, or (2.1.21)
  the Game Windows view -- a sheet on each chat window (the combat log keeps its own ground), the game's background
  and the Dark look's plates aside under it, at Background Opacity while that is set -- in all three skins (Oldschool's
  painted chat lays its own sheet over the windows instead). It needs Chat Tweaks on (the painted chat's: the reskin).
- Chat View (0.23.0; Chat > Chat Frame > Look: Game Windows or Minimal): Minimal is MelloUI's own chat over the
  game's windows, which stay alive out of sight under it. One panel: a rail of round tabs on its left (one per chat
  window by its name, a count of the lines you have not seen, the wheel scrolls it; Whispers last; 2.1.37: the small
  handle on its edge, or Channel List As Icons, folds it to its icons for more room, each name then in its tooltip), each line under
  its sender's name in their class colour, the channel's short tag and the time (a run from one person under one
  name), and a row of twelve round buttons under the lines -- S P R I G Y W E open the line you type in on that
  chat the game's own way (a /use typed after still casts), then Channels, Friends, the Fight History and the chat
  settings. A right click on a tab is the game's own tab menu for that window (Rename, Create New Window on General,
  Close, Lock, Font Size, Settings: which chat and channels it shows), through a secure stand-in so the game's code
  runs it untainted; windows made, renamed or closed come and go on the rail, each with its own font size (in a fight
  the rail does not scroll). The channels you make (/join) get a tab of their own, fed by the game's channel event
  (right-click: speak in it, leave it -- asked first); drag any tab up or down to reorder the rail (kept per character,
  Chat's viewOrder; a new tab comes in just above Whispers); a thin scroll bar (W.ThinScrollBar, the dropdown lists'
  own) when the tabs do not fit; the names in the chat's font, so Chat Size scales them and the tabs' spacing. The
  lines have a scroll bar at the view's right edge while a tab holds more than fits (2.1.89: drag it to go back
  through the chat); the
  lines and the whisper window's bubbles glide with Smooth Scrolling (by pixels from the foot, a line taken on as the
  newest goes by its height; Reduce Motion or the option off: line by line). Links click as in the game's chat, an item or a spell shows its tooltip under the pointer, the lines
  rise above the line you type in while it shows. Secret lines (chat messaging lockdown) show as they are: nothing
  of them is measured. The chat's Background works on it: Parchment (the sheet, every colour in the chat's inks),
  None (the panel clear), Set The Background Opacity (the panel's). The Fader's chat fade fades it.
- The whisper window (Chat View: Minimal): a whisper puts a count on the Whispers tab (its rim lights once) and
  shows the Whispers widget; a click on either grows one window up out of the chat's top edge (Reduce Motion: at
  once) with every conversation: the people on the left (class picture, unread count, a dot while a friend, guild
  member or Battle.net friend is online, how long ago, the last line), the talk in bubbles (theirs left, yours
  right, the name and time over the first of a run), the person's header (name, level, class and zone where the
  game knows them; Copy, Add Friend, Invite To Group, Ignore and Report, the Whisper Popup Window's five -- 2.1.40:
  Copy puts the whole conversation, each line with its time, links and long messages whole, in a window to copy
  with Ctrl+C) and the answer
  box (Enter sends, Enter on an empty box or Escape lets go). The Whispers tab or the cross fold it down, Escape
  closes it. While Minimal is on it takes the Whisper Popup Window's place, and whispers stay in the main chat. (2.1.42) It
  stands over every other window while it is out (the map, the bags; tooltips and the game's menus still over
  it). Right-click a person for Remove Conversation or Remove All Conversations: they leave the list and the
  saved history; nothing happens to them in the game, and a new whisper from them starts a new conversation.
- **Copy Chat Button** (2.1.24, on; Chat > Chat Frame > Behaviour): while your mouse is on the chat, a small round button fades in at its top right corner (with either Chat View: on the Minimal panel's lines, or on each of the game's chat windows); a click opens the tab's lines in MelloUI's copy window, selected, so Ctrl+C copies them -- each line plain (a link its name, colours and icons left out) with its time in front, the game's own time stamps when Chat Timestamps is on. Lines the game keeps secret from addons are left out.
- Move the input box above the chat window.
- Input Box Only While Typing (0.20.4, on; Chat > Chat Frame > Behaviour): the input box shows only
  while you type -- Enter (or /) brings it up, sending the line or Escape puts it away -- the game's
  Chat Style held at Classic while it is on, your own given back when it is off.
- Hide the chat window background and border art, the input box art, and optionally the
  tab background.
- Chat Buttons (0.17.0, on; Hide Chat Buttons before, which hid them): the game's own chat
  buttons in their column left of the chat -- the chat menu (Say, Party, Raid, Guild, Yell,
  whisper and reply, macros, emotes and voice emotes, and the language you speak), Channels and
  Friends with its online count. Friends stands at the top of the column (the game keeps it over
  the chat), Channels and the voice buttons under it, the chat menu at the bottom; a friend's
  toast still shows by it. With the chat reskin they wear the whisper window's round
  buttons (the kit's rim, a dark disc, our glyph); every click and menu stays the game's, so the
  language you pick is the game's own choice. While you speak more than one language, the one you
  speak shows at the right end of the line you type in, and what you type stays clear of it.
  (2.1.91) In the Minimal view, which has no button column, that name is the button: click it for
  the game's chat menu, with Language, emotes and macros in it.
- Short channel tags (Short Channel Tags, on): G for Guild, P for Party, R for Raid, RW for Raid
  Warning, W for whispers, and G, T, LD, WD, LFG for the numbered channels, each in the game's own
  chat colour of that chat (2.1.40: the colours you set in the game's chat settings follow). Brackets can be
  removed as well (Hide Brackets). The Minimal Chat View's headers follow them: the tag alone, or the
  channel's name with Short Channel Tags off. (2.1.75) On a client in another language, and for a channel of your
  own, a channel is shortened to its first character (综 for 综合, A for Allgemein), adding the first character of a
  part in brackets (交服 for 交易（服务）); Forever's own channels have tags in English too (N, TL, SV, OOC, HC).
- One Line Per Message (2.1.75; Chat > Messages > Text, off by default, only with the Minimal Chat View): each message
  on one line, the time, the channel's tag, the name and the words, in the order the game's own chat uses, instead of
  the name over the message; a long message wraps back to the left edge.
- Tab Switches Channel (2.1.75; Chat > Messages > Behaviour, off by default, both chat views): while you type, Tab
  moves the line to the next chat you can speak in (Say, Party, Raid, Instance, Guild, then the channels a chat window
  shows) and Shift-Tab to the one before, your words and the cursor kept. The game's own Tab comes first: name
  suggestions, a whisper's next target and a slash command's completion are as before.
- Chat Timestamps (2.1.40; Chat > Messages > Text): the time before each chat line, None for no time,
  or one of the game's six formats. It is the game's own Chat Timestamps setting, so both chat views
  follow it; until you pick one here, the Minimal Chat View keeps its 15:27 times while the game's is
  None.
- Class coloured player names in every chat type through Blizzard's own override CVar.
- Border Opacity (100 % by default): how solid the painted border round the chat windows and their
  button column is, its soft shade with it (the Painted and Parchment backgrounds).
- Set The Background Opacity (off by default): one Background Opacity (100 % by default) for
  every chat window, docked and floating, whisper tabs and windows opened later included, set
  through the game's own `FCF_SetWindowAlpha` so the chat stone follows. Profiles carry it,
  which the game's own per-character value cannot. While it is on, the game's opacity slider on
  a chat tab changes it for every window; off, MelloUI never writes the opacity and the windows
  keep what they have.
- Whisper Popup Window: each conversation gets a small window of its own. Its header has five
  buttons: Copy (2.1.40: the conversation in a window to copy), Add Friend, Invite To Group, Ignore (it
  asks first) and Report (0.16.0). Report opens
  the game's own report window for their last whisper; it is the chat's own "report this line"
  link, clicked through the chat frame's own handler, so the game lets the report be sent. A
  button dims when there is nothing to do (a friend already, in your group, ignored, no whisper
  from them yet) and its tooltip says why. A Battle.net conversation has Invite (while they play
  this game) and Report.

### Names

Characters on this client have a first name and a surname. UI Modifications has one "Show Names
As" dropdown (Look > General): first name, last name, or both, for everything at once: the player,
target, focus, pet, party and raid frames, the nameplates, and the name over your own head. The
frames' text is re-set after the game sets it (post-hooks on `UnitFrame_Update` and
`CompactUnitFrame_UpdateName`, in the Unit Frames and Nameplates modules); the name over your own
head is the client's own `UnitSurnameOwn` setting (surname on or off, so "Last name" shows both
there; the setting is put back when the module is off). A character with no surname shows the name
it has, and a name the client keeps secret (nameplates inside instances) is shown as the game shows
it. Other players' names drawn over their heads without a nameplate are the engine's: the client
has no setting for their form, so they always show first and last name; turn nameplates on to see
them in the chosen form.

### Nameplates

Moves the crowd-control icon on enemy nameplates from the right side to above the name
(above the debuff row when there is one) and scales it up, 45 px by default. Also enlarges
the loss-of-control icon on enemy player nameplates the same way. Blizzard's own "Crowd
Control" nameplate aura option must be on. Also adds a yellow quest marker left of the health
bar on enemies that still count for an unfinished quest objective (Forever's default
nameplates have no quest icon), read from the unit tooltip data. (2.1.39) With Questie installed, its own
quest icons over the plates are switched off once, so only this marker shows (the one setting of Questie's
MelloUI writes, and only once: switch them on again in Questie's options to keep them).

**Class Coloured Player Names** (2.1.88, off by default) draws players' names on their nameplates in their class
colour: one switch for enemy players (Nameplates > Enemies, the Name part) and one for friendly players (Nameplates >
Friendly players, the Name part). NPCs keep the game's colours. The colours are the ones from Look > Colours when you
picked your own there, else the game's. It works together with Show Names As: a shortened name wears the class colour
too. (The game's own Options can colour friendly players' names by class; it has nothing for enemy players.)

In the configurator, Nameplates > Enemies shows a sample of an enemy's plate drawn with these settings (the
name, level and icons made up): click a part of it (the name, the health bar, the CC icon, the quest icon, your
debuffs) to open its settings. Normal | Your target switches the sample to your target's plate, with its
border, the combo points and the threat line. Nothing on it moves: each place is the game's or a slider.

**Threat Line** (on, 0.16.0; Nameplates > Enemies > Threat line): in a group fight, a thin bar along the bottom of
an enemy's health bar -- in the groove of the Nameplate Kit's lower rail, the bracket its outline;
without the kit along the bar's bottom edge with a thin dark edge -- fills toward the point
where the mob would turn on you: gold while safe, amber from 80 % of the pull, red once it is on
you. For a tank (the TANK role, else Defensive Stance or a bear form) it is gold while the mob is on
you and red when it is not. No number, nothing else. Where the game keeps the numbers secret (in
the open world it often does for a nameplate) the bar takes the secret value itself: the game draws
it, MelloUI never reads it, and its colour follows the threat state while that is open (gold when
that is secret too). Solo, out of a fight and on friendly plates it stays away. One reader with the
Threat widget: Core/Threat.lua.

**Combo Points** (on, 0.18.5; Nameplates > Enemies > Combo points): for a rogue, and a druid in Cat Form, five
combo points in a row centred on the top edge of your target's health bar, in the game's own art
(the rogue's bronze sockets and red points, the druid's grey sockets): five empty sockets as soon
as you target an enemy you can attack, so the plate never jumps, a point lit for each one you
build, and the game's glow round all five when they are full. The name moves up a little to make
room, and the debuff row, the raid mark and the large crowd-control icon above it move up with it;
the threat line, the quest marker and the cast bar keep their places. **Combo Point Size** (90 %)
sets each socket as a share of the health bar's height. Where the game keeps the count secret the
points take it themselves: the game draws them, MelloUI never reads it. The same art with the reskin
on and off. Only the target's plate: one row, moved when you change target.

With the reskin's Nameplate Kit on, the level circle sits on the right end's diamond and covers it (0.16.0: the game's
level frame stays where the game lays it; only its circle, number and target ring move onto the diamond), and the
name is centred on the bracket, gem to gem. The name above each health bar sits on a soft dark band, as long
as the name, that fades out at its ends (Name Shade: Name, the default; Off: no shade). The band behind the
name keeps one strength of its own, like the on-screen notice's (0.19.4). Name Shade sits on Nameplates >
Enemies > Name. With the painted Nameplate Kit, Whole Plate Shade (Oldschool > Frame Art) adds a soft
shadow that follows the plate's own shape: round the level circle, round each end gem and along the
bar, in every Nameplate Border look; it needs the UI Shade on (Look > General), and its Shade Strength
sets how dark that shadow is.

**Elite and Rare Marks** (on; Oldschool > Frame Art, with the Nameplate Kit): a metal line over the
name with a crest on its middle (since 0.19.4; before it a small crest before the name and the
plate's end cap and level circle in the metal). Silver says rare, wings say elite: an elite's line
is gold, its crest crowned and winged; a rare's silver with a star; a rare elite's silver line with
gold end gems and a gold crest on silver wings; a boss's red-bronze, scrollwork curling out of a
skull crest, a bead along each half and a wing on each end of the line. The plate itself keeps its
own look. The game's own elite or rare icon steps aside while the mark shows. The pieces are kit
art (Tools/kit_marks.py, group marks/top*), sized from the bracket's height and hung on the name's
top corners (on the bar's top when the name sits inside the bar).

### Tweaks

- Hide the micro menu and/or the bag bar. They come back while Edit Mode is open so they can
  still be moved.
- With the bag bar hidden, the bag slots dock under the open bag window (combined or separate
  bags) so bags can still be equipped and removed. Off switch: "Bag Slots On Bag Window".
- "Collapse Arrow" (on by default; Bars > Menu & Bags > Bag bar > Behaviour): an arrow between the
  backpack and the bags folds the bag slots (and the key ring) away so only the backpack shows;
  click it again to bring them back. While an item is on the cursor they come out by
  themselves, so a bag can be dropped into a slot. It is the game's own arrow and setting
  (expandBagBar, remembered by the game), which this client keeps hidden; the bar keeps its
  size, so the bottom row does not move.
- The player coordinates the client writes under the minimap stay hidden: "Minimap
  Coordinates" (2.1.41, off by default, on the Minimap page) shows MelloUI's own line
  there instead, yours and the mouse's while it is over the minimap. It took the place of
  Hide Minimap Coordinates; with that one off, the new one starts on.
- "Chat Notices" (on by default) covers the lines MelloUI writes to chat on its own: a
  learned dungeon entrance, hints. Replies to slash
  commands always show.
- "On-screen Notices" (on by default): MelloUI's one on-screen notice, the short line in the
  upper third of the screen that Route, the Services bar and the Quest List use (a route set
  or finished, a service remembered, a dungeon's quests listed). Soft text in the palette's
  colours (gold for a new destination or an arrival) over a dark shade with soft edges, in
  your Font Style; held four seconds, then faded (at once with Reduce Motion). It works with
  Route off. Edit Layout shows a sample line there to drag; its Reset puts it back at the top
  centre. Under it: "Send To Chat Instead" (off; the lines go to the chat, even
  while Chat Notices is off) and "Notice Sounds" (on).
- "Zone Text Shade" (on by default): the game's zone text -- the zone's name when you enter
  a new area, the subzone under it and the PvP line ("Contested Territory", "Sanctuary") --
  in the notice's look: each line on the same soft dark shade, without the outline (Outlined
  Text brings it back for both), in the game's own colours and sizes, fading as the game fades
  it. Off: the game's own look.
- "Centre Text Shade" (on by default), after Zone Text Shade: the game's messages in the middle
  of the screen -- the red errors ("Not enough energy"), the yellow info lines such as quest
  progress, raid warnings and boss emotes -- in the notice's look: each line on the same soft
  dark shade, fading as the game fades the line, without the outline (Outlined Text brings it
  back), in the game's own colours. Private boss emotes keep the game's look. Off: the game's
  own look.
- "Outlined Text" (off), after Centre Text Shade: draws the notice's lines, the zone text and
  the game's centre messages with an outline. It is not under On-screen Notices, so it also
  sets the zone text's outline with the notices off.
- Game Damage Numbers Size (Quality of Life > Combat Text; it was World Text Scale) slider (0.5x to 3.0x, default 1.0x) for the floating damage and healing
  numbers. Writes the `WorldTextScale` CVar.

### Vendor

- Auto repair when a repair-capable merchant opens, optionally from guild funds with a
  fallback to your own gold.
- Auto sell grey items. Uses Blizzard's bulk junk sale when the client offers it, otherwise
  sells item by item in small batches.
- Optional chat report of repair cost and gold gained.

### Tooltip

Flat dark tooltip backdrop with adjustable opacity, dark border (optionally class / reaction coloured),
class coloured player names, the tooltip health bar hidden by default (or shown with the Bar
Textures fill and class / reaction colour), optional hiding of unit tooltips in combat, anchoring
at or right of the cursor, and a tooltip scale. Blizzard's tooltip health bar fields are never written, since
its update path compares secret health values and must stay untainted.

**SharedMedia** (2.1.32): the backgrounds and borders other addons share through LibSharedMedia-3.0 join the
**Background** list (tooltips, the chat, the party and raid frames) and the tooltips' **Border** list (Dark, Game,
None and theirs; Look > Textures, Borders). A SharedMedia background is the Dark look on that picture, tiled in its own
colours at the background's opacity; a SharedMedia border replaces the tooltip's own. A pick whose pack was taken out
falls back to Dark. MelloUI only reads SharedMedia: its own fonts and textures are not shared there.

**Fade Delay** (0.1 to 1 second, 0.4 by default): when your cursor leaves a creature or an object, its tooltip
stays fully visible this long, then fades out in a quarter of a second. Pointing at something else meanwhile
shows the new tooltip at once. `/ttdump fade` tells what the last fades did.

With Tooltip Parchment on, a gem before an item's name shows its quality, and one before a player's name shows their class. The name is in dark ink, or in a dark shade of its reaction colour where the game shows one (unit frames, Class Coloured Names off). NPC names keep a dark shade of their reaction colour and have no gem.

### Cooldown Timers

Large countdown text on cooldown swipes: outlined numbers that change colour and size
with the time left (red under 5 s, yellow under a minute, dim white for minutes, grey for
hours). Covers action, pet, stance and flyout buttons and the buff / debuff / crowd control
icons on nameplates. Options: minimum duration (skips the global cooldown), text size relative
to the icon, tenths below 5 s, colour and size by time (larger in the last 5 s, smaller for minutes and
hours). Blizzard's built-in numbers are hidden where the
module draws its own; when the client hands over secret start or duration values (possible on
enemy nameplate auras) the built-in numbers are left in place.

Its two switches are where their timers are: Cooldown Timers on Bars > Action Bars > Cooldown timer, and
Nameplate Auras on Nameplates > Enemies > The game's auras (no master switch since 0.25.0; what you had
stays). The style is shared, on Look > Icons.

### FPS / Latency

Small readout in the bottom right corner: frames per second and home latency (optionally
world latency too), coloured on a green / yellow / red gradient. Hovering it shows home and
world latency, bandwidth and the addon's memory use. Options: which values, font size, offsets
from the corner, update interval.

### Unit Frames

**Out of range** (2.1.22): a party or raid member fades to Out Of Range Opacity only when the game has measured them as out of range, as the game's own raid frames do; a member it has not measured stays bright.

**Click-casting** (2.1.21): Clique, and other click-cast addons that read its frame list, work on MelloUI's player, target, focus, target of target and pet frames, its party and raid frames and the Personal Display, as on the game's own. The Personal Display takes clicks only while such an addon is loaded (else the pointer goes through it to the world); its click area is laid out of a fight, so a zoom during one can leave it a little off the bars until the fight ends.

Layout tweaks for the player, target and focus frames: names centred above the health bar and a
transparent name band (the reaction coloured strip behind target / focus names) -- both always, while
Unit Frame Tweaks are on -- no red combat flash on player / target / focus / pet / party frames and no
resting / combat status glow on the player frame. The frame art keeps its full opacity. Together with
Dark Mode, Bar Textures set to the
"Class (players) / reaction (NPCs)" health colour and Bar Text this gives the flat RougeUI look.

Fading the player frame out of combat (0.14.0's Fade Out Of Combat) is the **Fader**'s since
0.17.0 (below): its Player Frame row, Faded Opacity and Pet Frame Too; your settings carry over.

**Bar Background** (Oldschool > Frame Art, 0.19.0): what lies behind the health and power
bars in the painted look, under the fill, the incoming heals and the bars' borders: the
Painted Trough (as before), a flat Dark, the Bar Texture's finish in the dark (Bar Texture,
Dark), or None. **Bar Background Opacity** lets the world show through the empty part of a bar.
One choice for every unit frame: player, target, focus, pet, target of target and party.

**Party members' level** (0.21.3): with the painted unit frames, each party member shows its level in a
circle at the lower left of its portrait, the player's circle at the party portrait's size, in your Level Orb
look (Oldschool > Borders). The game's party frame has no level of its own; with the kit off there is none.

**Level Up** (Animations > Bars & Windows, 0.21.3, on): when you gain a level, the number
in your player frame's level circle turns over to the new one (the old level rising out, the new one
coming up) with a ring of light spreading from the circle, a light runs along the experience bar,
and the on-screen notice says your new level and, with the Quest List, how many quests it opened in
your zone ("Level 6 · 3 new quests nearby"); those quests' givers pop onto the world map the first
time it shows them. The turn plays with the painted unit frames (the Unit Frames Kit). Under Reduce
Motion only the notice. The game's own minimap marks are its own and do not move. `/mello player level`
plays it on the level you have.

### Healer Frames

What a healer reads off the frames (0.19.0; on by default, both looks):

- **Incoming Heals** (Unit & Group Frames: the Health bar of Player, Target and Focus): the heals on their way to a unit, on its health bar
  after the health: your heals in teal, other healers' in a darker teal, then its shield, striped.
  They stop at the bar's end. A shield bigger than the missing health (an overshield) shows whole
  from the bar's far end, striped over the health. On MelloUI's player, target, focus, target of
  target and pet frames and its party and raid frames; the Personal Display's health bar shows
  your shield the same way (its shield column stays beside it).
- **Debuff Glow** (Unit & Group Frames > All frames): while a friend has a debuff that can be
  removed, a soft glow in its colour (Magic blue, Curse purple, Disease brown, Poison green)
  round their frame: round the portrait and the bars on the unit and party frames; on the raid
  frames the border takes the colour too. **Debuff Glow Shows** picks which debuffs light a
  frame: every one that can be removed (the default), the ones someone in your group can remove,
  or only the ones you can. The game's own coloured wash on the raid frames is its Raid Frame
  option and stays as you set it.
- Both work in a fight: the numbers and colours come from the game as they are, and MelloUI
  never reads them.
- `/ufdump heals` lists each frame's unit, its glow and its heal bars.
- **See it without a fight:** the configurator's Preview > Party Fight (or `/mello preview party`) while your
  party wears the normal party frames (In A Party: Party Frames): the stand-in party takes heals as it is hurt and
  healed, each member glowing in one of the four colours, and your own frame's glow goes through all four.

### Group Frames

MelloUI's own party and raid frames (0.20.0; an addon of its own, MelloUI Group Frames; its settings on Unit &
Group Frames' Party and Raid frames). The game's party and raid frames give way to them; switch **Group Frames** off and the game's come back. **In A
Party** (the Party frame): these frames, or the normal party frames with portraits (the game's, in the painted look),
with indicators of their own, their parts (buffs, name, role icon, leader icon, ready check) moved on the Party frame's large frame in its **Portraits** style, and sharp round role badges; with those, you show as a normal party frame while solo too, where the game's party
frames stand, so your heals and indicators can be seen on it. Either way the party moves in Edit Layout ("Party Frames"), never in Edit Mode.

- **The Party and Raid frames:** In A Party; Show Yourself In Your Party; Show Yourself While Solo (your own frame where your
  party's will stand); Frame Width and Height (the game's raid frame: 72 x 36); Spacing; Party Grows (down, up, right, left);
  Party Order (by role: tanks, healers, damage; group order; by name); Raid Grouping (by group, role or class, or
  one list); Raid Fills (down then across, or across then down); Frames Per Column / Row; the Gap between them;
  Out Of Range Opacity (40% by default, 100%: no fade): a member out of your range -- about 40 yards, the game's
  own check; in another phase; or, when the game cannot range them, out of the interact distance (28 yards) while
  you are not in a fight -- fades whole and at once, in raid-style frames and the portrait party alike (a pet
  with its owner); you never do, nor anyone while you are not in a group. Move the party and the raid in Edit Layout ("Party Frames", "Raid
  Frames"). Layout changes made in a fight wait for its end.
- **Their Health bar, Power bar and Background:** the Health Bar Colour, one for every frame (Look > Colours, a
  link on the Health bar: class colour, Class & Reaction -- the class colour here --, My Colour, By health with your
  Full / Half / Low colours, or green), the health bar's opacity, Background Colour (yours or the class colour) and its opacity, Missing Health (off,
  yours, the class colour, by health) and its opacity, Fill Direction, Smooth Bars, the Power Bar (healers,
  everyone, off; yours while solo), its height and colour (the power's own, the class colour, yours). Incoming
  heals, shields and the debuff glow are Healer Frames' (the unit frames' Health bar, and All frames).
- **Their Name, Health text and Status text:** Name Colour (white, class colour, yours), Name Length, Health Text (percent, current, missing,
  none), Dead / Offline Text.
- **Colours:** a colour of yours is a swatch; click it for the colour wheel.
- **The large frame** (the Party and Raid frames' top): your frame as it looks, its parts and indicators on it. Drag one
  to move it (it takes the nearest spot, and stays there until another is clearly nearer), click a **+** to put it on a
  spot, scroll over it to size it, the arrow keys move it by 1 px (Shift: 10); right-click it for what it shows,
  **Show** / **Hide** and its default place. Point at a list's choice (a colour, a texture) and the large frame tries it
  before you pick it. The Party frame switches between **Group Frames** and **Portraits** there; your Group Frames
  party and your raid frames each keep their own places, and their own indicators.
- **Your Indicators** (the Party and Raid frames' Indicators; spell groups since 1.2.4): your aura indicators as
  **spell groups**, cards in a tray -- **Yours** (your class's heals over time, shields and other buffs), **Everyone's**
  (defensives from others, their own defensives, haste and power, speed and freedom, group buffs, lockouts such as
  Forbearance and Weakened Soul: every class's spells), and **Debuffs** by their kind (dispellable, a boss's, crowd
  control; the game never lets a friend's debuff be picked by its spell). The spells are read from the game's own
  spell data, every rank of each. Drag a card onto the large frame to put the group there (a placed one moves);
  click it to open its block: its spells as rows, each with its switch (drag a row onto another group's card to move
  it there, onto another row for your own order, onto the frame for a single spell of its own), a spell added by its
  name or ID, and the group's look -- **Icon** (its time as a sweep), **Draining Icon**, **Square**, **Bar** along an
  edge or **Health Colour** -- its place, size, **Grow** (the first icon stands on the spot, the rest go that way),
  **Most shown**, **Per line**, room, whose, **Order** (time left, as they came, or your order with a colour per
  spell), when, and its time and stacks. **Reset group** puts its spells back as they started. A pick in the tray
  picks it on the large frame (and the other way round). The name, the health text, the role icon, the raid mark,
  the ready check and the centre icon move, size or hide on the large frame. Each spec keeps its own list (**Copy
  from** takes another's, a party's or a raid's); each class starts with a set of its own, shown until you change
  it. The game draws the groups with its own aura widget, so they keep working in a fight while the auras are
  secret.
- **See it:** "Show the fake raid on screen" under the Raid frame's Your Indicators, or Preview > Raid Frames: a made-up raid where your
  raid frames stand, laid out as they are. On the Party frame, "Show the fake party on screen" (or Preview > Group
  Frames Party) puts a made-up party where your Group Frames party stands, with the party's own indicators; with the
  Portraits style it shows the Preview's stand-in party.

### Heal Effects

Your heals on your group as light (0.20.0; part of the MelloUI Frame Effects addon; on by default; its
settings on **Animations > Frames**, its switch **Heal Effects**). A cast heal gathers on your cast bar while you cast, flies to their party or raid frame when
the cast ends, lands with a flash and fades; an instant one lands on their frame at once. It draws on the screen
only: the game still plays your spell on your character. Your own Group Frames or the game's party and raid frames,
whichever show.

- **Each kind lands its own way** (what a spell is comes from the game's own spell data): a **heal** with a flash,
  a lens streak and a burst; a **heal over time** (Renew, Rejuvenation) sinks into the frame; a **shield** (Power
  Word: Shield) wraps it in a double barrier with a sheen passing across; **protection** (Blessing of Protection,
  Divine Intervention) puts a crest over it; a **heal to full** (Lay on Hands) raises a column of light with a
  bigger burst; a **resurrection** lights the fallen one's frame. **Group heals** (Prayer of Healing, Holy Nova)
  send a light to each of your party (your group in a raid); **Chain Heal** flies to its target, then hops to the
  others the game says it healed. Buffs show nothing.
- **Look:** **By Class** (the default: Holy for priests and paladins, Nature for druids, Water for shamans, Holy
  for anyone else), **Holy** (gold: sparks spiral into your spell's icon, a gold comet, rays, rune marks round the
  frame), **Nature** (green and gold ribbons round your cast bar, ribbons and leaves in flight, leaves bursting and
  rising), **Water** (water circling your cast bar, a winding stream throwing off droplets, a splash and ripples; a
  shield is a water bubble, a heal to full a geyser) or **Quiet** (your cast bar's fill glows, a thin thread of
  light, the frame's border flares).
- **Flying Light** (on by default): the light that flies from your cast bar to the frame. Off: a cast heal lands
  on the frame the moment the cast ends, as an instant one does; the glow on your cast bar and every effect on the
  frames stay.
- **Heal Over Time Ticks** (on by default): while a heal over time of yours runs, each tick plays a small pulse on
  the frame (a ring and three motes, a leaf, a drop and a ripple, or the border's breath), timed from the game's
  spell data: Renew ticks five times in 15 seconds. A recast starts them again.
- **In a raid** a heal always lands **Quiet** (the border flares), so the frames round it stay readable.
- **Preview:** a made-up heal on you, from where your cast bar stands to your own frame. **Every Kind:** each
  kind's landing on your own frame, one after another, its name on the screen.
- A harmful spell, or a heal on someone outside your group, shows nothing. Reduce Motion turns it off.

### Cooldown Effects

Your group's frames show their big moments (0.20.0; the MelloUI Frame Effects addon, Heal Effects' too; on by
default; its settings on **Animations > Frames**, its switch **Cooldown Effects**). What counts comes from the game's own spell data, for every class:

- **A roar** (Challenging Shout, Challenging Roar): fiery square ripples burst from the frame's middle and spread
  across it, for 2 seconds. **A taunt** (Taunt, Growl, Mocking Blow): one such ripple.
- **Damage taken down** (Shield Wall, Barkskin, Dispersion): a steel crest snaps over the frame, then a steel border
  breathes for as long as it lasts. **More health** (Last Stand): the frame beats red like a heart.
- **An immunity** (Divine Shield, Divine Protection, Ice Block): a gold barrier on the frame's edge, breathing.
  **A dodge or parry** (Evasion, Deterrence): afterimages flicker either side of the frame.
- **Whose**: yours (your frame when you use one), your group's (a group mate's frame when they use theirs), or both.
- **Every Effect**: each kind on your own frame, one after another, its name on the screen.
- **/mellofx** plays the previews on your own frame: `/mellofx` every heal kind, `/mellofx heal` a heal from your
  cast bar, `/mellofx fx` every Frame Effect, `/mellofx stop` clears them.
- The effects stay on their frame (a little past its edge at most). Reduce Motion turns them off.
- On a frame with a portrait (your player frame, the game's normal party frames) an effect plays on both parts
  at once: round on the portrait's ring, square on the name and bars. Heal Effects' landings do the same, and
  its light flies to the portrait.

### Personal Display

Legion's resource display under your character, back and grown (0.21.0; the MelloUI Personal Display addon; off by
default; its settings on **Unit & Group Frames**' **Personal** frame):

- **Its preview** (2.1.73): the Personal frame shows the display on top, everything at once, in the look it wears:
  the bars, the cast bar, the shield column, the swing badge, the big cooldowns and the text. Click a part to open
  its settings. Drag the cast bar, the text, the swing badge or the big cooldowns to a new place (or click a **+**
  for a spot; the arrow keys nudge a picked part): your display follows. The wheel sizes the swing badge and the big
  cooldowns (Big Cooldown Size). Right-click a part for **Default place**. The shield column keeps its place in Edit
  Layout, beside your character.

- **Health, power and your cast bar** under your character's feet, in the unit frames' gem-capped frames, with your
  health and power in percent beside them. The cast bar shows only while you cast or channel: the spell and its
  seconds. **Width** and **Height** size the bars. Their frame is **Oldschool > Borders > Personal Display Border**: the gem-capped Ornate by default, the cast bar's, a thin rim, the Single rail, the Stone
  rail, the Backdrop or none; the bars and the shield column take it together.
- **The shield column** stands on your character's right: one bar for every shield on you, added up as the game
  counts them: spells (Power Word: Shield, Ice Barrier, Mana Shield, the wards), talents and items, the ones against
  one kind of damage too. Each shield is its own part of the column, in its school's colour (Power Word: Shield gold,
  Ice Barrier frost, Mana Shield arcane, a Fire Protection Potion fire; the game's own spell data says which), stacked
  in the order they went up, its icon in a small stack beside the column; where the game will not tell a shield's own
  amount, the column shows the total in blue. When a shield goes up it fills with a blue light (a second one on top
  refills it to the new total), drains as it takes the hits (the part a hit took flashes pale), turns amber when it runs low and breaks
  into shards when the last shield is gone, then fades away; one ending while another holds only takes its part
  away. Its light shows only at those moments, never as a repeating pulse, and stays on the bar: it rises from the
  bar's foot, its glows are the bar's size, its sparks and shards run along it. Its number is the shields' amount left. (On this client a shield's amount is hidden from addons in a fight, so the amber warning shows only in
  the preview; going up, the hits and the break show always.)
- **It stays by your character:** this client does not tell an addon where your character stands, so place the
  display once in **Edit Layout** (the bars and the shield column each have their own plate), at the zoom you play
  at. **Follow Camera Zoom** keeps it there as you zoom: closer under your feet when you zoom out, further down when
  you zoom in, never over your character. Turning the camera up or down is not followed. The display hops with you
  when you jump (not with Reduce Motion).
- **Swing Badge:** your swing timer with no bar of its own: your weapon in a gold ring on your target's nameplate
  (with no plate, at the display's left end), the ring filling up as your next swing nears (2.1.20; under Oldschool's
  painted rim a shade sweeps off the weapon instead); the blow strikes with sun rays, a crit bigger, a dodge or parry
  bounced back with its word. An off hand has a smaller badge; Auto Shot aims with red chevrons, a wand gathers its
  motes. **Over The Personal Display** puts it on the display instead: one row on the bars with the Big Cooldowns,
  the badge in the middle, the off hand's at its lower left, the cooldowns beside it (2.1.20). MelloUI's Swing Timers
  step aside while it is on, and the game's own swing timers stay off.
- **Big Cooldowns** (on): the buffs you give yourself on a cooldown -- Shield Wall, Shield Block, Last Stand,
  Evasion, Ice Block, Divine Shield, Recklessness, Death Wish, Arcane Power, a trinket's -- as square icons in the
  display's gold rim above the health bar, centred (with Over The Personal Display beside the swing badge: the first
  on its right, the next on its left), their seconds on them drawn and coloured as your debuffs' on the nameplates (the
  same face, size and outline, red under 5 seconds; shown even with Percent And Spell Text off; the rim ember in the
  last seconds), the most important first: an
  immunity, then damage taken down, more health, block, evasion, the rest. Which spells count comes from the game's
  own spell data, for every class; one you cancel early (its buff gone) ends there. Nothing is drawn on your
  character. **Big Cooldown Size** (Layout, 12 to 40, 16 by default) sizes the icons; their seconds keep the
  display's text size.
- **Tracked Spells** (2.1.24, Big Cooldowns' tab): your class's short spells that can land on you, from the game's own spell data -- the heals over time, the shields, the defensives others give you and the debuffs they leave (Weakened Soul after Power Word: Shield, Forbearance after Divine Shield); Big Cooldowns' own spells are not in it. Tick the ones you want (none at first): while one lasts on you, its icon shows in a row under the bars (under the cast bar's place, so a cast never covers it), the oldest on the left, in Big Cooldowns' look at a little under their size, with its seconds. Your own cast on yourself shows at once with its time from the data; out of a fight one someone else puts on you shows too, with its own time (in a fight the game hides those from addons).
- **Track By Name** (2.1.26, under Tracked Spells): any buff or debuff on you by its name, for the spells the list can't know (a talent's proc the server adds, like Fingers of Frost). Type its name or spell ID and press **+ Add** (a spell ID is kept as its name); each name has its row with **Remove**. While an aura of that name lasts on you, it shows in the Tracked Spells row with its own time; an aura with no time of its own (a form, a stance) does not. Out of a fight the game always tells it; in a fight only for the spells it doesn't hide from addons, so a hidden one shows only out of a fight (or ends at its time when it goes in one).
- **Hide The Game's Cast Bar** (on): your casts show on the display only. **Heal Light From Your Character** (on,
  with Heal Effects): a heal's light gathers at your character's middle and flies from there to your party or raid
  frames.
- The game's own Personal Resource Display is off while this is on, and comes back as you had it. The bars wear the
  Personal Display's own **Bar Texture** (Look > Textures), as the Group Frames wear theirs.
- **Fade out of combat:** the **Fader** page's **Personal Display** row (Frames). On
  In Combat the display fades out of combat and comes back in a fight, and while you cast out of combat.
- **Preview** (the Personal frame's **Play**, `/mello personal test`, or Preview > Personal Display): a made-up fight on the
  display, a shield going up, hit until it breaks, casts and swings. `/mello personal secrets` tells what the game
  hands over plainly.

### Fader

The Fader page (The look, 0.17.0; off by default, its switch in the page header) fades parts of
the interface away while you do not need them. Each element has one **Show** choice:

- **Always**: never faded (the default).
- **In Combat**: faded out of combat, back at once in a fight (no fade racing the fight); also back
  with a target (**Show With A Target**, on) and while you point at it (**Also Show On
  Mouseover**, on).
- **On Mouseover**: faded all the time, a fight too, and shown only while you point at it. A
  short grace when the pointer leaves, so moving from one button to the next does not flicker.
  Keys still work on a faded bar, and an On Mouseover bar at 0 % still shows when you point at it.

Every element also comes back while Edit Layout, Edit Mode or the configurator is open. Since
0.25.0 each frame's and bar's **Fade** is the last Behaviour row of its own place: Unit & Group Frames' Player,
Target (Pet: **Fades With The Player**), Buffs, Party, Raid and Personal; Bars' Action Bars (each bar), Menu &
Bags (the micro menu and the bag bar) and XP & Rep; the Reminders page; the Minimap's Minimap. The Fader page keeps
how the fading works and the rows of the chat, the trackers, the widgets and the route. The elements: **Frames** (Player Frame and **Pet Frame Too**, Target Frame, Party Frames, Raid Frames,
Buffs & Debuffs, the Reminders by your portrait, the **Personal Display**: Always or In Combat, and In
Combat it also comes back while you cast), **Bars** (Main Action Bar, Action Bar 2 to 8 each on its own,
Stance & Pet Bar, Micro Menu, Bag Bar, Experience & Reputation Bars)
and **Chat & Map** (the chat with its tabs, buttons, the Friends button and the line you type in, the
Minimap with its band and the Services row, the Quest Tracker, the game's Objective Tracker, the
Widget Column (with Route's Direction Arrow in it), and Route's World Marker). **Fade Everything** puts every element on In Combat,
**Fade Nothing** on Always. **Faded Opacity** (0-50 %), **Fade After** (how long it waits after a
fight, a target or the pointer leaving; 1.5 s) and **Fade Speed** (0.6 s; coming back is always
quick; Reduce Motion: at once) shape it.

Its own reasons keep a few things up: the player frame while your health or mana is below full
or you are dead (this client keeps your health, and usually your mana, hidden from addons, so
MelloUI goes by the game's own updates: the frame stays while your health or mana is still
changing, and after a spell's mana cost it waits out the five-second pause), the pet frame while
your pet is hurt (these two In Combat only: On Mouseover, they stay faded until you point at them), the chat while
you type. The reminder button beside the portrait (its own row,
Reminders) and your cast bar stay in full view while the player frame is faded. Left out on purpose, as they only come up
when they matter: Gains, the cast bar, the damage meter's
race bar and summary, Combat Text and the notices. (The reminders, the widget column and Route's
arrow and marker fade their own way too: the Fader fades a frame they sit on, so neither gets in the
other's way.) The page also holds the chat's **Tabs Only On Mouseover** (it adds to the Chat fade: the two multiply; not under the
painted chat), with a link row where it was, and a link
to **Windows Fade In** (the game's windows fade in when they open), which lives on Animations > General.

The Fader only sets the alpha of each part (never shows, hides or moves one), on top of the
alpha the game gives it (Edit Mode's Opacity of the unit and aura frames is kept). `/mello fade`
opens the page.

### Fonts

The "Titles & headers" role is Enchanted Land by default and drives the kit's title plates as well
as the game's title font objects; "Keep the game's" puts Morpheus back on both.

Replaces the font of every global font object and the chat windows. Choose between the
four fonts shipped with the game, fonts other addons register with LibSharedMedia-3.0 (a SharedMedia pack loading
after MelloUI included), or
your own `.ttf` files placed in `Media\Fonts` and listed in `Media\CustomFonts.lua`
(new font files need a full client restart). One face per role: interface text, chat and
numbers, titles and headers, damage numbers. The interface text, chat and numbers, and titles and
headers roles each have a size slider: your own size on top of the face's own correction, so a
Font Style puts them back to 100% (the chat windows scale on top of the game's own chat font size;
the Quest Tracker, Combat Text and the chat keep their own sizes). An outline option forces thin or thick outlines
(Friz Quadrata plus a thin outline is the RougeUI look). The floating combat text and the
names above characters follow the face after a `/reload`; their size is the engine's.

### Party Markers

A class medallion above every party or raid member's head, ringed in the member's assigned role
colour (green healer, blue tank, red damage) when the group has roles set. It rides on the game's
friendly nameplates, the only thing an addon can hang over a player (the controller's interact icon
uses the same mechanism), so turn friendly nameplates on in the game's options. **In the open world
only:** inside dungeons and raids this game draws friendly nameplates on its own side and hands none
of them to addons, so nothing can mark them there (`/pmdump` shows the plates the addon is given).
Options: party and raid members or every friendly player, size, height above the name, the role
ring. A spec cannot be read for other players on this client without inspecting them, so the marker
is the class.
The options live on Nameplates > Friendly players, where a made-up party member's marker shows them
as they are set.

**Battle.net whispers kept** (2.1.49; MelloUI_Chat/ChatWhispers.lua): a Battle.net friend's conversation is keyed by their BattleTag (`WV.BattleTag`: plain, the same at every login), never by the account id the game gives anew each login nor by the protected name it shows; kept over a logout with the character conversations, it comes back with the friend's id for the session from the friend list (`WV.FriendID`), looked up again before an answer goes out.

**The combat log under Minimal** (2.1.46; MelloUI_Chat/ChatView.lua's Log): Blizzard_CombatLog has the engine send its fight lines only while its window shows (its OnHide: `C_CombatLog.SetFilteredEventsEnabled(false)`), and the view keeps the game's windows out of sight, so the Combat Log tab got crafts and skill-ups only. While the view is on the switch is put back on after the game turns it off (a post-hook; the game's window never shown or moved), and the game's own state comes back when it goes off. A refilter (a filter picked, the filters window closed) empties the tab's copy with the game's window, passes the replay by and reads the window again when it is over. The game's quick filters (My actions, What happened to me?, any the player made) stand as tabs over the Combat Log tab's lines, the one in use lit, each pressed through a secure stand-in on the game's own button.

### Custom Sounds

Off by default. The interface's sounds replaced by a recorded library (iron, leather, parchment,
stone; `Media/Sounds/SFX`, the first variant of each sound, brought in by `Tools/import_sfx.py`).
The game plays a sound kit, a kit is a sound file; the module mutes the game's files
(`MuteSoundFile`) and plays the replacement itself: from a hook on `PlaySound` for the sounds the
game's Lua plays (buttons, checkboxes, tabs, scroll arrows, windows opening and closing, the spell
book's pages, the bags, the whisper and invite alerts, the ready check), and from the matching event
for the ones the engine plays on its own side (an item picked up, moved, put down or looted, gear
equipped or taken off, buying and selling, a quest turned in, an item crafted). One toggle per
family: Clicks, Windows, Inventory (a rare or better item has its own sound; this family silences
the game's item sounds, which Equipment and Vendor rely on), Equipment, Vendor, Social, Group
Finder, Crafting, Quests, Errors (the red messages, at most one every half second), Targets
(selected, lost), Level Up, Loot Coins, Spell Icons (dragged, placed), Map Ping, Scroll Wheel (a
cog notch per wheel step on any list or the chat; an addition, the game has none) and Hover Ticks
(an addition too; off). The Preview tab has a Play button per sound, with where the game uses it.
`/sfx log` prints every kit the game plays and what was done with it; a new sound file needs a full
client restart.

**Your Sounds** (2.1.45): a tab listing every sound of the library under a plain name (Light Click, Item Picked Up,
Whisper, Level Up ...), MelloUI's own (its checkbox, tab and page clicks, the on-screen notice's four chimes) and
MelloUI's alerts (Rare Alert, Route Arrival, Waypoint Set and Cleared), in seven groups, each with a list and a Play
button. A list offers MelloUI's sound (the skin's set, as before), the game's own (where the game has one), None, any
of MelloUI's sounds, and every sound a SharedMedia pack registers (Core/SharedMedia.lua's "sound" kind). A pick plays
in every skin, the Default skin's too; a family's switch on the Sounds tab still gives its sounds back to the game,
(2.1.54) The Windows and bags group holds what a window and the bags do, apart from the sound they start on: Window
Opened, Window Closed, Window Tab, Bags Opened and Bags Closed. Each plays its sound's row (Page Turn, Cancel and
Close, Light Click, Item Picked Up, Item Put Down) until it is given a pick of its own. Among the clicks and the
windows one sound plays a moment: an opening before a closing before a click.
and a pick whose pack was taken out plays MelloUI's sound. Players' own files: the `MelloUI_MySounds` folder
(`Tools/mysounds/MelloUI_MySounds`: LibStub, CallbackHandler and LibSharedMedia-3.0, and `MySounds.lua`'s
`Sound(name, file)` lines), zipped and attached to every GitHub release by the Release workflow, never on
CurseForge; the player guide is `docs/custom-sounds.md`, linked at the tab's top.

### Voice Over

Reads NPC dialog aloud with the client's built in text-to-speech: gossip greetings, quest
offers, quest progress and turn-in text. A quest's objectives are only ever the voice pack's
recording ("Quest Objectives", on by default): text-to-speech never reads them. Speech is not
tied to the window, so the NPC keeps talking while you walk away; a new dialog interrupts the old
one and `/vo stop` cuts it off. Voices are the ones installed in Windows (Settings, Time & Language,
Speech); the Windows 11 natural voices become available to the game through the open source
NaturalVoiceSAPIAdapter.

Each NPC is looked up by ID in `MelloUI_VoiceOver\NPCVoiceData.lua` to find its race and gender, and every
race group can be given its own voice. NPCs missing from the data use the male / female voice;
`/vo npc` shows what the module knows about the targeted NPC and `MelloUI_VoiceOver\NPCVoiceOverrides.lua`
adds or corrects entries by hand. The Voices tab's text-to-speech settings (the Male NPCs and
Female NPCs voices, Speed, Volume and the voice per race) only change text-to-speech: a recorded
line keeps its own voice, pace and volume (the Sound Channel's), so they are dimmed while "Read
Unvoiced Lines" is off, and a click on one goes to that switch. (0.15.0 dropped the race pitch and
speed profiles: a recording cannot be sped up, so they only ever shaped text-to-speech.)

`MelloUI_VoiceOver\NPCVoiceData.lua` is generated by `Tools\extract_npc_voices.py` (Python 3, standard
library only) from the cmangos vanilla database, wago.tools DB2 exports and the wowdev
listfile, plus the Forever client's own `creaturecache.wdb` for NPCs you have met that are not
in the vanilla data. Re-run it now and then to fold in newly met NPCs.

Lines are queued and read one after another (a greeting finishes before the quest offer that
follows it; greetings never wait behind quest lines), advancing on the client's playback
finished event. The **widget** (0.16.0; one row of the widget column, see Widgets below; it
replaced the 600 x 200 overlay) shows the speaking NPC's 3D face in the round rim, playing its
talk animation (the book for a page or an object, and with 3D Portrait off), the NPC's name, the
line with its kind's bullet, and a gold ring round the face that fills as the line plays: a voice
pack line by its clip's exact length, a text-to-speech line by the estimate (its time with a
"~"), a book as the whole book ("Page 2 of 5 · 1:52 left"). The count is the lines waiting.
Paused, the ring stops and dims and the face goes dark under a pause glyph (a resume starts the
line again). Point at it for its buttons: Pause / Resume (a click on the face too), Skip (Stop
when nothing waits; it ends a book too), Lines (the tray: every line's length and "3 lines: 0:39
left in all"; a click skips the one being read or takes a waiting one out) and the padlock (Lock
The Widgets). Right-click stops. Subtitles show the text under the line in pages that fit (split
at sentences), turning as the voice goes on. The kind bullets and the book come from the
VoiceOver addon (`Media\Textures\VoiceOver`, Unlicense).

**The voice pack.** `MelloUI_VoicePack` (0.15.0, remade for 0.18.3; a separate, load-on-demand addon,
downloaded in two parts from the v0.18.3 release) gives every NPC one voice for all of its lines. Its one index,
`index.lua`, maps a key to a clip (`sounds\<voice>\<hash12>.ogg`) and the clip's length: quest
lines by `<questID>-<kind>` (accept, objectives, progress, complete; `m-` / `f-` in front for a
line whose words depend on the player's sex; `-<npcID>` behind where a second giver or turn-in NPC
has a voice of its own, `-0` for an object or an item, read by a narrator), every text an NPC's
window shows by `g-<npcID>-<hash8>` (greetings, gossip pages, quest-giver and trainer greetings:
a hash of the words with the player's name, class and race left out; a changed text still plays
when at least 40% of its words match), and the pages of books, letters, plaques and signs by
`r-<hash8>`, read by the narrator. Quest IDs are read once the quest panel has settled (the client
can still report the previous quest when the event fires), else looked up by title. The speaker is
the dialog's NPC, never the target, and a clip in another voice than the NPC's is not played (but
for the objectives: since 0.18.3's pack the Forever Narrator reads them, whoever gives the quest). The
module loads the pack on demand and plays its line whenever it has one; everything else is read
with text-to-speech, unless "Read Unvoiced Lines" is off: then only recorded lines are heard and the
rest stays silent (the quest log's Read button included). The channel the recordings play on can
be chosen (Master by default). "Prefer Recordings" (off by default) plays an NPC's only recorded
greeting even when Forever changed the greeting text, instead of reading the new text. `/vo packs`
shows the pack's build and counts and the last lookups.

**The old packs.** `MelloUI_VoicePack` replaces `MelloUI_VoiceOverData` (the pack offered up to
0.14.0) and the VoiceOver data packs before it (`AI_VoiceOverData_Vanilla`). The old pack is no
longer offered. While `MelloUI_VoicePack` is installed, only it is read: the old packs are never
loaded, not even for a line it lacks. With only an old pack installed, it still plays as it did
(quest lines by quest ID, a renumbered vanilla quest through its title and giver, greetings by NPC
and text), and MelloUI says once per account in chat where to get the new pack. The VoiceOver
player addon itself is not needed and should be disabled so lines are not read twice.

**Building the voice pack (maintainers).** The tools are `Tools\voice_v2_*.py` and the
`Tools\voice_v2` folder (`Tools\voice_v2_pack.py`'s header describes the addon it builds); they
write to `MelloUI-BuildData\output\voice_v2`:

1. `Tools\voice_v2_lines.py` (`Tools\voice_v2\export_lines.py`) exports every voiceable line as a
   manifest, `lines.json` (`--readables` for the book pages: `lines_readables.json`): the texts from
   the classic-db dump, the cached Wowhead pages of Forever's quests and items, the Forever client's
   caches and the lines the in-game collector kept; every line gets one speaker, and every NPC its
   one voice from `Tools\voice_v2\npc_voices.csv`.
2. `Tools\voice_v2_voices.py` keeps `voices.json`, the voices (made from the game's own NPC
   recordings) and their seeds.
3. `Tools\voice_v2\generate.py <manifest>` makes the clips on the speech service, batch by batch,
   into the clip library (`clips\`); a re-run only makes what is missing.
4. `python Tools\voice_v2_pack.py lines.json lines_readables.json` checks every key, clip and voice
   and builds the addon into `output\voice_v2\MelloUI_VoicePack` (`--check` checks only;
   `--install` copies the build into the game's AddOns folder, only when asked). It never writes
   to any folder but one named `MelloUI_VoicePack`.

The module still records every greeting and quest line it sees when asked ("Record Dialog Lines",
off by default) into the `MelloUIVoiceLines` saved variable, which the game saves at logout and on
`/reload` and keeps from one session to the next; the export reads it for the Forever texts no
other source has. `/vo lines` shows what has been collected so far.

**The old pack's tools** (kept for reference; `MelloUI_VoiceOverData` is no longer built or
offered): `Tools\merge_voice_packs.py` merged `AI_VoiceOverData_Vanilla` and
`AI_VoiceOverData_Forever` into that pack and zipped it; `Tools\build_voice_pack.py` built new
Forever lines straight into the installed pack.
`Tools\export_voice_lines.py` merges each saved file into
`Tools\cache\voice_lines.json` and writes `Tools\output\forever_voice_lines.txt` / `.csv`: every
line with no usable recording, grouped by NPC with a race and gender hint, placeholders replaced
by spoken words, and the file name each MP3 should get. Generate the lines (the vanilla pack's
voices were the author's own ElevenLabs clones; cloning a few of the pack's MP3s per race and gender gives matching voices), then
`Tools\build_voice_pack.py assign <download.mp3> <file name>` files each MP3 under
`Tools\pack_sources` and `Tools\build_voice_pack.py build` writes them into the
`MelloUI_VoiceOverData` addon in the game's AddOns folder, adding to its lookup tables and
sound lengths while keeping the vanilla lines it already holds.

The vanilla lines the pack never had are listed by `Tools\export_vanilla_lines.py` from the
cmangos quest texts, restricted to the quests in Forever's quest list (5,228 lines for 3,813
quests at the time of writing: 776 offers, 3,688 progress lines, 764 turn-ins, about 830,000
characters), with the giver or turn-in NPC and its race and gender, as a manifest for
`Tools\generate_voice_lines.py --no-export --manifest Tools\output\vanilla_missing_lines.json`
(`--dry-run` first for the cost; `--skip-progress` or `--max-level` to trim it).

Voice helpers: `Tools\clone_voices.py` creates any missing `<race>-<gender>` voice in the account by
cloning a couple of minutes of the vanilla pack's own lines for that race; `Tools\design_voice.py`
designs a voice from a description (previews saved locally, then `keep`); the ElevenLabs voice
library can supply accented voices (the troll voices are library voices with a Jamaican accent).
Troll lines are respelled in light patois ("de", "dem", "mon", "-in'") before generation
(`--no-patois` turns it off). `Tools\import_wowhead_quests.py` imports the offer, progress and
completion text of Forever's own quests (IDs from 60000, absent from the vanilla database) from
Wowhead's Forever database, so they can be voiced before you meet them; Wowhead does not state
NPC race or gender, so lines of unknown NPCs are held back by the generator until the NPC is met
in game or listed in `MelloUI_VoiceOver\NPCVoiceOverrides.lua` (`--allow-unknown` forces them).

**Quest log read-aloud.** The quest log's details view gets a Read button (option "Read Button
In The Quest Log", also `/vo read` for the selected quest). It reads the quest's description in
the giver's voice (the voice pack's offer line when it has one, else text-to-speech unless "Read
Unvoiced Lines" is off), then the voice pack's objectives line when it has one and "Quest
Objectives" is on. The objectives and their counts are never read with text-to-speech.
The giver comes from the Quest List data (every vanilla and Forever quest carries its giver's
NPC id), so the race and gender voice is right even for quests accepted long ago. The
description read this way is collected like any other line, so old quests without a recording
get generated too; the objectives are not.

**Books and letters.** "Read Books And Letters Aloud" (on by default) reads books, letters, notes,
plaques and signs (the game's item text window) in a narrator's voice, and it reads the whole
book: the page you open, then every page after it in order, each one as the page before ends, with
no page turning. Closing the book, or walking away so the game closes it, does not stop it.
Turning a page by hand reads on from that page, opening another book reads that one instead, and
Stop (the widget's button with nothing waiting, `/vo stop`) ends it; `/vo skip`, the widget's Skip
or a click on the line in its tray skips to the next page. The widget's line says which page is
read ("Page 2 of 7") under the book's name, and its ring covers the whole book. A page opened while a quest line is read waits for it, as before; a quest line opened
while a page is read comes after that page, then the book goes on. The pages come from the voice
pack: its index keeps each book's pages in reading order (`P.readPages`), and when two books share
a name, the page's words, its number and whether the window shows a next page tell which one is
open. Without the voice pack, or for a book it does not have, only the page shown is read, with
text-to-speech when Read Unvoiced Lines is on. Switched off, no page is read at all.

Commands: `/vo stop`, `/vo pause`, `/vo skip`, `/vo read`, `/vo test`, `/vo voices`, `/vo npc`,
`/vo packs`, `/vo lines`, `/vo reset`.

### Quest List

**MelloUI's quests are Questie's (2.1.52).** MelloUI ships no quest data of its own any more: the Quest List, the
quests on the map and the minimap, the objective marks and Route to a quest take their quests, givers, turn-ins and
objective places from Questie's quest database (QuestieDB, which Questie brings). Four states:

- **No Questie and no QuestieDB:** no quests are shown anywhere. The map's layers page keeps its two quest rows dimmed and off, with
  the line "Quests on the map come from Questie." and a Get Questie button; the Quest List says "The Quest List needs
  Questie" with the same button; a dungeon's quests in Dungeon Info say so in one line. Get Questie opens the Addons
  page on Questie's card, which holds its link to copy. Nothing pops up and nothing is said in the chat.
- **Questie, its MelloUI's look switch off** (the Addons page, Questie's card): Questie shows its own icons and its
  own tracker, on MelloUI's map too (its quest givers under the map's Quest givers switch, its objectives under Your
  quests' objectives). MelloUI draws no quest marks of its own. The Quest List and Route to a quest keep working from
  Questie's quest data.
- **Questie, MelloUI's look on** (the default): Questie's quests in MelloUI's look, as described below.

- **QuestieDB without Questie** (OneMoreQuest brings it, for one): the Quest List, the objective marks, Dungeon Info
  and Route work as with Questie. MelloUI's map marks the quest givers itself: every giver of a quest you can take
  now, without the grey and the seasonal ones, under the Quest givers switch. It needs the Quest List on. Click one
  for a waypoint, Alt-click to hide its quests. Turn-ins stand at the game's own points. QuestieDB does not say which
  of its quests the game no longer offers (Questie keeps that list), so a giver can show that has nothing for you.

**OneMoreQuest** in Questie's place: MelloUI's Quest Tracker steps aside while OneMoreQuest's is on, and MelloUI's
quest marks on the minimap, on the game's own world map and on nameplates step aside while OneMoreQuest's switches
for them are on (the last three only with its Use with MelloUI on, on the Addons page). It keeps its own look. Its
quest window and its map marks belong to the game's world map; MelloUI's map keeps MelloUI's marks.

A quest QuestieDB does not know is not listed. Gone with MelloUI's own data: the Quest List's Attunements view, and Route's "First: loot ..." line for an
item a quest needs before its objective.

Its rules decide what you can take now, as Questie's own do: a quest that needs an earlier
quest, a breadcrumb handed in, a spell or a profession first waits in the list (its tooltip says what for).
With Questie running in MelloUI's look, its quest givers and turn-ins are the ones
shown (2.1.52): MelloUI's own step aside on every map (the map's own ! and ? of your quests too), and Questie's are drawn in MelloUI's marks, so Questie's own
choices decide which quests show (its Quest Level Options: only quests that grant experience, all low ones, a set
number of levels below you, or between two levels). On MelloUI's map the Quest givers switch shows or hides them,
whatever Other addons' pins is set to; on the game's map Quest Givers On Zone Maps does. MelloUI's objective marks and
quest areas stay, fed by Questie's data, and Questie's objective icons stay out of sight wherever MelloUI draws them
(MelloUI's map: while its objectives' layer is on; the game's map: while Objective Marks is on; the minimap: while
Objective Marks On The Minimap is on). A quest in your log that Questie has no places for (a new zone it does not
cover yet) gets the game's own quest area instead, traced and drawn as MelloUI's own areas are (the gold edge and
glow, in your colours), on the map and the minimap, and Route can lead you to it (2.1.74). Until it is ready,
MelloUI's mark stands at the game's point for it, and once a quest Questie doesn't know is done, the turn-in mark. Questie's
places win wherever it has them, so a quest never shows both. Without Questie at all (2.1.77), every quest in your
log gets the game's own areas and points this way on MelloUI's map and the minimap, as the game's own map shows
them; with Questie installed but its Use with MelloUI off, Questie's own icons show instead, as before. On the minimap, the quest givers are the game's own marks (Questie's stay out of
sight there, so nothing shows twice); the game only lets addons show or hide its grey ones as a whole.
Hovering one of Questie's icons that still show lists only what is not drawn by MelloUI already: Questie's tooltip
gathers the quests of every icon of its own nearby (a dungeon's quests all sit on its entrance), and leaves out the
ones MelloUI keeps out of sight. No setting of Questie's is changed. Its tracker: see Quest Tracker.
MelloUI knows each of Questie's icons by its kind as Questie keeps it (2.1.43), so the pictures you pick in
Questie's options change nothing here. On MelloUI's map Questie's flight masters stay out of sight while the
map's Flight masters layer is on (MelloUI's own show there); its inns and mailboxes always show.

The map's quest tooltips (MelloUI's givers and objective marks, on its map, the game's map and the minimap) show a
mob's name in red and an NPC's in green, as the game tells foe from friend, levels in their difficulty colour, and an
objective's count red until it is done, then green.

A page in the world map's quest log, styled like the quest log, listing the quests picked up
in a zone. A button on the quest log's top row, where the game shows its quest count, switches the
column between your quest log ("Quest List") and the list ("Quest Log" takes you back); the
column remembers which one it showed, and opening a quest's details shows the log until you go
Back. The list has a "done / total" count, then every quest under collapsible gold headers, one per
quest chain (named after its first quest; a chain is the line of quests Questie's data says follow each
other) plus "Single quests". Titles are coloured by
difficulty like the quest log and carry the quest markers: yellow "!" for a quest you can pick
up, grey "!" when your level is too low, yellow "?" for a quest in your log with its objectives
done, grey "?" for one still in progress, and a tick for completed quests, which stay in the
list greyed. Each row shows the quest giver and its map coordinates; clicking a quest places
a map pin on the giver and marks that row with the pin icon, clicking it again removes the pin. Everything is sorted by level, lowest first, and quests of the
other faction are left out unless enabled. Views: All (grouped by zone), Current Continent,
Current Zone (the zone the map shows, grouped by chain and dungeon), Class Quests, Dungeons and
Raids (a header per instance), and Events (Winter Veil, the Lunar Festival, Darkmoon Faire, the Scourge
Invasion and so on, as Questie's data sorts them). A search box like the quest log's
searches every zone by quest title, giver or zone. The dropdown under it picks the view; the gear
beside the search box holds what quests start from (a quest giver, a mob drop, an item picked up,
unknown), Hide quests 5+ levels above me and Hide completed quests. Options: hide completed; other faction's and other classes' quests (off by
default); a level cap above your level. `Media\QuestListData.lua` (generated by
`Tools\build_quest_list.py`) holds no quests since 2.1.52, only what is not Questie's: the zones' and
dungeons' names, the entrances, boats and flight points, the service NPCs, the restock items and the
trainers' levels.

In the painted look (0.24.0) the list and the quest log beside it wear the chat's look: each header a small heading on a thin line (the list's with its done / total and its bar), each list row's marker in the kit's round rim, and on the parchment a quest's difficulty one gem before its title in the difficulty's colour, where five pips stood (the titles keep their whole width). The quest log's own ? buttons stay the game's.

The data keeps the vanilla givers' *world* coordinates and lets the client place them on its
own maps at login (`C_Map.GetMapPosFromWorldPos`, the continent map's hit test and the zone's
rectangle on it), so Forever's redrawn maps such as Stormwind with its harbour are right and
givers near a zone border land in the correct zone. Chain quests know their predecessor, which
gives "Step 2 of 5" and "Next: ..." in the tooltips and numbered, chain-ordered rows in chain
groups.

**Only what the giver would offer (0.19.3).** The data also carries what the game asks before it
offers a quest (`needs`: the server's own checks from the vanilla database; a quest of Forever's
own: the quest before it in Wowhead's series), so a yellow "!" means the giver has it for you now:

- *Not yet* (`QL.Unmet`): an earlier quest to finish (or to have in your log), a profession's skill,
  a standing with a faction. The quest stays in the list with a grey marker and its tooltip says
  why ("After The Defias Brotherhood", "Needs Fishing 100", "Needs Honored with Argent Dawn");
  it is no pin on the map and no "could pick up now" in the zone badges.
- *Never for this character* (`QL.Closed`): another race's quest, a quest above its last level,
  the other choice of an either-or quest once you took one, a lead-in whose quest you already
  have. Left out like another class's quests.
- *Holidays and world events*: their givers only stand while the event runs, so their quests are
  pinned while they are in your log or while the list shows Events.
- *The giver's own answer* (`QL.Offers`): Forever's own quests come with no requirements in any
  data (Helene Peltskinner's "Rough Wolf Pelts" wants Skinning; Wowhead does not say so). When a
  quest giver's gossip or greeting lists what it offers, a quest of the list's for that NPC it
  leaves out is remembered as not offered ("Not offered when you last talked to ..."), per
  character in `MelloUIQuestOffers`. A level up or a newly learned profession forgets them all,
  turning in a quest forgets those of its turn-in NPC, and talking to the giver again learns
  afresh. A window that cannot be read in full teaches nothing.

**On the map.** The module adds its own pins through the map's data provider system, so they
zoom and pan with the map:

- *Quest givers* on the game's zone maps are Questie's (2.1.52): its "!" and "?" in MelloUI's marks, shown
  or hidden by Quest Givers On Zone Maps; which ones show (low-level quests, givers you are done
  with) is set in Questie's options. The Quest List has no giver pins of its own any more, and
  its options Include Givers You Are Done With and Hide Grey Quests went with them.
- *Zone badges* on the continent maps: a "done / total" badge on every zone; hover for the
  level range and how many quests you could pick up now, click to open the zone.
- *Dungeon and raid entrances* on zone maps, with the game's Dungeon and Raid icons. Positions
  come from the vanilla database's entrance triggers (every door, Dire Maul's wings included).
  Hover for the level range and your quest progress in that instance, click to show its quests
  in the panel, Shift-click to route to the door. Entrances of Forever's new instances come
  from the client's own entrance list and points of interest when this build has them, are
  learned the first time you walk in (the last outdoor position before the loading screen)
  or, when there was none, the first time you walk out (you appear at the door), or are
  recorded by hand with `/qlmap entrance <name>` while standing there. `/qlmap` lists what
  the client reports for the map shown.
- *Boats and zeppelins*: docks and towers with the destination, in the taxi-node icons of
  your faction; click to route to the dock, Shift-click to open the destination's map. The
  portal between Darnassus and Rut'theran Village and the Deeprun Tram's two stations (in
  Stormwind's Dwarven District and Ironforge's Tinker Town) show the same way, in the portal's
  and a mine cart's icon. The
  vanilla routes come from the
  transport ships' paths; Forever's new routes (Stormwind Harbour, Southshore, Steamwheedle
  Port to Powderfuse Port) are recorded on the spot with `/qlmap dock Boat to Auberdine`
  (`| alliance` or `| horde` for a faction-only route) and linked to their destination with
  `/qlmap arrive <label>` after the crossing. `/qlmap list` and `/qlmap remove <label>`
  manage the recorded pins. Recorded pins are kept with the Route module's learned paths
  (baked by `Tools\bake_routes.py`), not in the settings, so they never crowd the macro
  backup.
- *Flight masters*: the client's own flight point pins; clicking one also routes to the flight
  master. All of these go through the Route module when it is on (road route, arrow, notice)
  and place a plain map waypoint when it is off.

**Turn-ins.** Every quest also knows who takes it back (the vanilla database's involved
relations, Wowhead's End NPC for Forever quests), placed by the client like the giver. The
tooltip names the turn-in NPC and zone; a quest whose objectives are done shows "Turn in: ..."
in its row, its map pin and waypoint move to the turn-in NPC, and the Route module leads
there.

**Entering an instance** prints how many of its quests you have done, how many are in your
log, and the ones you have not picked up with giver and zone, plus where to hand in the ones
that are ready.

**Tooltips** (Quest List, Tooltips; both on by default). An item one of your quests asks for
shows the quest and your progress ("Quest: Red Linen Goods (4/6)", muted once that objective is
done; left out where the game shows its own quest line). An NPC who takes one of your quests
back says "Turn in here: <quest>" once it is ready, and a quieter "Quest ends here: <quest>"
while it is in progress, ready ones first, at most five and then "and N more of your quests".
Only the quests in your log are looked at, and only when a tooltip shows after the log changed,
so nothing runs while nothing is hovered. For other modules: `MelloUI:QuestTurnIn(questID)`
gives the turn-in NPC's name, id, continent, world position and zone, also with the Quest List
off (the Quest Tracker's turn-in line uses it).

**Zephras Isle and neutral characters.** The isle's map has no continent above it, so the Quest
List takes the isle as its own continent: its givers and turn-ins land on its map and the
Current Continent view lists its quests. A character that has not chosen a faction yet sees the
quests open to both factions.

### Route

The ground (0.17.0): besides the roads traced from the map art and the paths you walked, Route knows
the walkable ground of both continents and Zephras Isle, measured offline from the game's own
terrain (slopes over about 50 degrees are walls, deep water is swum at a slower pace). Routes go
round a ridge instead of over it: from Northshire to Stone Cairn Lake the way leads out of the valley
and round. A road always wins a like way over open ground. The straight line to the goal, the legs
from you and to the goal onto the roads, and the jumps between two paths are taken only where the
ground is walkable. Where no ground is known (an instance) the old rule stays: a route far longer
than the straight line gives way to a straight guess, and the arrow then reads "444 yd straight ·
no known way" instead of a time. Buildings, bridges and caves are not ground: the traced roads
cover towns and bridges, and a road always counts.

Following: the arrow projects you onto the route and aims a stretch ahead along it (farther ahead
the farther you are from the path), advances eagerly when you cut a corner, and keeps the planned
route while you follow it; a new route is only planned after you have been more than 45 yards
off the path for two seconds (or every 30 seconds as a refresh), and a fresh plan prices joining
the road behind you higher than the road ahead, so a shortcut is never answered with "go back".

**Route Draws In** (Animations > Travel, 0.21.3, on): a new route grows from you to the destination in
about a second instead of appearing whole, on the world map and the minimap at once: the beads pop in
one after another, the line and the dashes are drawn with a small light at their head, and the
destination's flag pops in as the trail reaches it (on the minimap with its edge arrow). A re-plan of
the same route (you strayed off it) swaps at once, and so does the route a /reload brings back. Not
under Reduce Motion. `/mello route draw` draws your route in again to see it.

Draws the way to your destination on the world map and the minimap, with a direction arrow
and a tracking notice. A destination is a pin: the Quest List's quest giver or turn-in pins,
the Services bar's pins, or a waypoint you place on Blizzard's map. Without a pin the route
follows the quest you super-track (click it in the objective tracker): to its objective area,
and to its turn-in once it is complete, using the markers the client places for quests in
your log ("Fall Back To The First Tracked Quest" follows the top of the tracker instead when
nothing is super-tracked). (Until 2.1.52 an objective that needs an item in your bags first was routed to where
the item comes from, with a "First: loot ..." line in the Quest Tracker. That stood on MelloUI's
own quest data and went with it: Questie's data names such an item, not the objective it is for.)
`/route pin` reports where the game has the World Marker's place:
what it tracks, its distance against the flat one on the map (a point far above or below the
ground shows as the difference), your height. The client has no road or terrain data
for addons, so the roads come from two places: the ones traced from the zone maps' art
(`MelloUI_Companion\RoadData.lua`, loaded when a route is needed; see *Traced roads* below) and the ones the module learns from you: every
half second outdoors it drops a breadcrumb and links it to the previous one, flights you take become links, opening a flight
master's map records the links from there to every reachable point, and the boats, zeppelins
and the vanilla flight network from the Quest List data connect the rest (only flight points
your character has discovered are used), with the portal between Darnassus and Rut'theran
Village (a few seconds) and the Deeprun Tram (about three minutes, the wait included). A route is the cheapest way through that graph, in
seconds, with straight legs to reach it; where nothing has been learned yet it is a straight
line. Routes may cross continents: walk to the dock, boat, walk.

The route is drawn as a chain of red dots (0.16.0; small gems before): solid along paths you
have walked or that were traced from the map, paler and farther apart where the route is a
straight guess, smaller and farther apart for a flight or a boat leg. On the minimap the
nearby part is drawn the same way, clipped to the minimap's shape. The Direction Arrow (a row
of the widget column since the update after 0.18.0: it moves and sizes with the column) turns in
the round rim along the next leg relative to where you face, with the destination's name and the
remaining distance and about how long the rest of the way takes ("1.2 km · about 2 min") on its
band, and a gold ring that fills as the way is done (while you fly: the flight's time, with the
time left). Point at it for **Show on the map** and **Stop the route**; a click opens the map. Every new destination shows
a line in MelloUI's on-screen notice (see Tweaks: On-screen Notices) with the client's
super-track chime ("Tracking quest giver Marshal McBride for Kobold Camp Cleanup, 240 yd away") --
left out while the World Marker's own sound plays for that destination, so a new destination makes one sound --
and arriving shows "Arrived" with a softer sound; On-screen Notices and Notice Sounds switch
Route's lines and their chime, as every notice's. Within 25 yards of a pin the
route ends and the pin is cleared; near a quest objective the drawing pauses but the
destination stays. Options: the two drawings, the dot size, the distance text, the travel time, the arrow, the
World Marker and its beam, arrival distance, the flight help, and learning on or off (the text shade is Look's one
Text Shade, the arrow's size Edit Layout's).

Travel Time (on by default) puts the time beside the distance under the arrow and on the World
Marker's gem ("under a minute" near the end), in the tracking notice ("Tracking Stormwind:
1.2 km, about 2 min") and in the arrival ("Arrived: Stormwind (2:48)"). The route is priced in
seconds (flights and boats at their own times, the ground at your speed), and your speed is
measured as you move and smoothed, so the time follows you onto a mount. It is hidden while you
are off the path or on a flight. The arrival leaves the time out past an hour, after a
`/reload`, and when Route was switched off on the way. Off, every text is as it was.

Text Shade (on by default) gives the arrow and the World Marker the nameplates' soft shade, so
they read on bright ground: a soft dark band behind the distance line and the name line, each
as wide as its text, a soft shadow of the gem's own shape behind the marker's gem, and a round
soft shade behind the direction arrow and the marker's edge arrow. The distance under the
minimap has no shade. Off, the name line is 180 wide again, a longer name cut.

World Marker (on by default; 0.15.0 states; 0.21.3 look A, "cleaner and smaller"): a small flag
mark (the trail's flag in a gold ring, 18 wide) hung on the game's own navigation point over
the destination. Far away it is a *beacon*: the mark with a slim, still Light Beam rising from it
(20 x 230, a small glow on the ground at its foot; red with Red Beads, gold with the other Trail
Looks) and the distance and travel time under it, faint while it stands in the middle of the
screen, where your character is. Within 100 yards it turns into the *near look* (0.18.4; it was a
pin on the place): the beam fades out on the way in, the mark glides up about 67 above the place,
the distance and the name over it and one gold chevron under it pointing down to the place, so it
never covers the NPC, object or item's source you are looking for (never faint); walking away it
glides back down into the beacon. A soft sound plays as it turns and when a new destination comes
up (Marker Sounds, on: the user's own Quest_TrackChange, Media\Sounds\SFX; for a new destination
it is the only sound, the notice leaves its chime out), never while the place is off screen nor
for the destination a /reload brings back. Under Reduce Motion it changes at once.

The Wisp (Animations > Travel, with the World Marker on; 0.21.3, Firefly by default): when you
pick a new destination (a quest you followed before and let go counts as new), a small light takes
off from your character at once, the same flight every time: it rises straight up, hangs a beat
with a brighter pulse (longer while Route still plans the way), then darts to the place at a steady
speed (a quarter to two thirds of a second) and lights it as it lands: the beam rises, the mark pops
in, the distance and name fade in, and the marker's sound plays then. It aims at the place where it
is on the screen at every
frame, so turning the camera while it flies bends its path; with the place off the screen it
settles into the arrow beside your character (the arrow pops in, lit a moment) and the mark's way
in plays the first time you turn to see the place. Firefly: a bright point with a short streak;
Embers: a smaller glow shedding sparks that fall away; Off: the marker comes up at once, as
before. Never under Reduce Motion, nor for the destination a /reload brings back.

Arrival Light (Animations > Travel; 0.21.3, on): the wisp's pair. As you arrive (within
Arrived Within), the place is put out: the chevron drops, the distance and name fade, the mark
sinks onto the place and fades as it grows, and a ring of light spreads on the ground with a few
gold sparks rising, all in about a second. The Direction Arrow's row finishes with it: its ring
closes, a light runs round it once, and the row fades away. The "Arrived" notice is as before.
With the place off the screen only the row finishes. Off, or under Reduce Motion, both go at once.
A followed quest plays the marker's part too (the arrow goes on, the quest is not done): as you step
into its objective area, or come within Arrived Within of its one spot (its giver, its turn-in: the
mark sinks to the NPC's feet and the ring spreads on the ground there, not at the game's point by its head). The
marker then stays down while you are inside, or until you walk twice as far off or the quest moves on.
`/mello route arrive` plays it on your marker to see it (the destination stays; with the marker off
the screen it says to turn toward it first), `/mello route wisp` the wisp's flight.

It never jumps: another destination (a quest picked in the tracker, another pin) brings it up
afresh there with its way in (the wisp, or the beam's rise and the mark's pop); when Route's own
pin moves for the same destination (a nearer creature, or the game's sunken point given up for
Route's spot) it glides there on screen in 0.4 seconds; and while Route's pin for a quest is due
but not up yet it waits rather than showing on the game's point. The mark and the beam get
smaller the farther the place is (0.18.4: full size within 150 yards; the beam down to about a
third far away, the mark never under 12 of its 18; the distance and the name keep their size, the
pin always full size). Off screen, an arrow beside your character points the
way to turn, on a ring that follows the camera's zoom (wider when you zoom in), moving every frame
of your screen. Inside a quest's objective area (a camp to clear, a field to search: the client's quest
area, where it can say) the marker hides, the game's own marker too, and comes back once you
leave; one spot never hides it, nor Route's own pin, nor a quest MelloUI has no objective places
for (the game's own point could be one NPC). The game puts its point for a quest at height 0, sea
level (0.18.4: 166 yards under Thunder Bluff's mesa, 40 to 60 under Mulgore's plain), so a marker
hung on it sank into the ground; once Route sees that (the game's distance to its point well over
the flat one on the map), a followed quest's place gets Route's own map pin, which the game sets
on the ground: the marker stands on it, at the place the route goes to, the quest stays the one
followed, and a quest's area still hides it. Remove that pin and the quest is the game's to track
again. Every border has a buffer so it never
flickers from one look to the other: the pin at 100 yards in and 115 out, the screen's edge a
little inside on the way back, the middle of the screen, and the area's border (back only 10
yards out of it, or after 3 seconds).

The first route of a session waits a few seconds while the road data loads: meanwhile the
on-screen notice says "Loading navigation..." (a Route line: the notice's own switches apply,
no sound) and the direction arrow breathes, turning slowly round while it
has nothing to point at yet (with Reduce Motion on it is not shown until it has); both go the
moment the route is ready. A load the game puts off until a fight is over says nothing until
it really starts.

**Flights** (Route, Flights; both on by default). *Flight Map Help:* when a flight master's map
opens, the route is planned again from the flight points you know, and the map's title band
says where it flies and about how long it takes ("Route: fly to Sentinel Hill · about 1:16"),
in the palette's gold on the soft text shade; a small gem pulses on that flight point's button,
never on the picture. Pointing at a flight point adds its flight time to the tooltip ("Flight
time: about 1:16"), and "Your route flies here" on the wanted one. *Landing Countdown:* once you
take off, the on-screen notice says "Flying to Sentinel Hill, about 1:16", and the Direction Arrow
(when it is on) points at the landing, also with no route set, counting down ("Landing at
Sentinel Hill in about 0:52", then "soon"); on landing it says "Landed at Sentinel Hill (1:22)"
and the arrow goes back to the route. Flight times come from your own timed flights first
(learned per pair of flight points, kept with the learned paths), then the flight path data,
then a straight line at flying speed.

**Where Route can't place you.** Some maps have no continent above them (Zephras Isle, the
Skyborne start): Route takes such a map as its own continent, so you are placed, routed and
served there like anywhere else. Where the game gives no position at all, Route says "Route
can't place you on this map (<name>), so there is no route from here." once per map and
session (not in instances or on flights, and only with On-screen Notices on), and `/route`
names your map and why.

Learned paths live in Route's saved variable (`MelloUIRouteSaved`, the `MelloUI_Route` addon's own
file since 0.19.9; `MelloUIRoutes` in MelloUI's before), which the game saves at logout and on
`/reload` and brings back at login, so what you learn stays from one session to the next. The
traced roads are not part of it, only what you walked. To bake what you walked into the addon
itself (so it ships to every player), run the baker while you play:

```
python Tools\bake_routes.py --watch
```

After each `/reload` it writes `Media\RouteData.lua` and your own saved profiles into
`Media\Profiles.lua`, in the project and in the game's copy; the shipped MelloUI profile and the
file's head stay exactly as they are, and the built-in Everything Off is never written (see
*Profiles* above). To change the
shipped Full experience, save the setup in game, `/reload`, and bake it from that saved file:
`python Tools\installer\bake_full.py --snapshot <WTF>\Account\<account>\SavedVariables\MelloUI.lua --write`,
then `python Tools\installer\test_bake.py`.

**Traced roads.** `Tools\trace_roads.py` reads the roads off the zone maps themselves, so routes
follow roads from the first login: it downloads the build's map art and tables from wago.tools
(the base tiles and the explored overlays, with each zone's world bounds), stitches every zone
of both continents, looks for the painted roads (a light line with a dark outline on both
sides, joined along its direction, thinned, cleared of mountain meshes and short strokes) and
writes them as a graph into `MelloUI_Companion\RoadData.lua` in continent yards. The Route module folds
that graph in at login, scaled to the continent sizes the client reports, and never writes it
back into the saved variable. Hand-painted art fools the tracing here and there: ridges, lake
shores, labels and icons come out as roads and some real roads are missed. The tracing is a
best effort and `Tools\roads_review.html` is the correction: serve the Tools folder
(`python -m http.server 8765` in `Tools`), open the page, click traced segments to drop them,
draw missing roads, save `review.json` into `Tools\roads` and run the bake stage again. The
automatic segments (`Tools\roads\segments.json`) and the review are committed, so a bake is
reproducible. Stages: `fetch`, `assemble`, `trace`, `bake`, or `all`; `--zone <uiMapID>` limits a
stage to one zone while tuning. `/route` reports how many traced road points are loaded.

It turns the written file into `Media\RouteData.lua` (project and game copies) after every
`/reload`, and the module merges that file, the saved variable and the current session. The
game saves what was learned at logout and on every `/reload`; the baker picks it up after a
`/reload`. `/route` shows
the counts, `/route quest` what the client reports for the tracked quest, `/route clear`
drops the route and the pin, `/route reset confirm` wipes the learned paths. Other modules
route through `MelloUI.Route`: `SetDestinationTo`, `DistanceTo`, `Cheapest` and `Notify`
(Route's own lines, through the on-screen notice); `Where` and `WantWhere` with the bus topic `where`
(where the player is, every 2 seconds while someone wants it and only after 10 yards of
movement: the Quest Tracker's distances and the reminders' reach), `WorldYards`,
`ObjectivePlaces`, `ItemFirst` (what to do first for an objective whose needed item is not in
the bags), `PinnedQuest` (the quest Route's own pin follows for now), `FollowedRemaining` (the
way left along the route followed), `YardsText`,
`PlaceNear` (a named town, camp, flight point or sub-zone near a point), `ContinentOf` and
`PlayerSide` / `SideOpen` (a neutral character's rows are the ones open to both factions). A line of any module's own goes to the on-screen
notice with `MelloUI:Announce(text, kind)` (Core/Notice.lua), which works with Route off; a line
held for as long as its caller waits on something (Route's "Loading navigation...") with
`MelloUI:AnnounceWait(text)` and let go with `MelloUI:AnnounceDone(text)` (no sound, no 4 s hold;
a new line takes its place as ever). The
soft band behind its text is the shared `MelloUI.Shade:Band` (Core/Shade.lua).

### Services

A bar of service icons under the minimap (it moves with the minimap in Edit Mode), in groups
or in two rows (Button Layout, below): repair,
mailbox, innkeeper, flight master, auction house, bank, class trainer, profession trainer,
pet trainer (hunters), demon trainer (warlocks), portal trainer (mages), barber and
transmogrifier, drawn with the client's own minimap tracking icons. Hover an icon
for the nearest one's name and distance; click it and the Route module takes the few closest
candidates, routes to the one that is cheapest to reach by road, boat or flight (a bank across
the river is not "nearest" when the bridge is a long way round), but one in your own zone wins a
near tie (at most a quarter farther, or 300 yards, whichever is more: from Deathknell the Brill
innkeeper, at Silverpine's border the Sepulcher's, which is clearly nearer), drops the map pin on it and
shows the tracking notice with the service's icon. Right-click stops the route. Icons for
services with none known on your continent are greyed. Vanilla service NPCs and mailboxes
come from the vanilla database with their faction, flight masters from the flight point data
(discovered ones only), class and profession trainers are filtered to your class and
professions, and anything else (Forever's barbers and transmogrifiers, NPCs the database does
not know) is remembered the first time you open its window and kept with the Route module's
learned paths. The profession trainer icon asks which profession first: a menu of every
profession with a known trainer on the continent (your own ones first, marked), plus
"Nearest of any". Options: the bar and its distance from the minimap, and the older round
minimap button with a list menu (off by default). `/services <kind>` routes from chat.
Crafting stations in hostile camps and the other faction's towns are left out; All Buttons has no
icons for them (`/services anvil` and the like work in either layout).

Button Layout picks how the bar stands. Groups (the default): one row of six group buttons
as wide as the map (Travel: flight master, innkeeper; Trade: auction house, bank, mailbox;
Services: Repair, and Crafting, which opens a list of the stations your professions need -- anvil,
forge, cooking fire, moonwell -- and is left out while you know none that needs one; Trainers: class and profession trainer, and a hunter's pet trainer, a warlock's demon
trainer or a mage's portal trainer; Looks: barber, transmogrifier; Errands:
Restock, Mail, Repair Gear and Trainer, each with its reminder's line, gold while it is up, or
the nearest place's distance, a click going where that reminder sends you). Hover a group
for each of its services with the distance to the nearest one; click it for a small list
beside the minimap column, toward the middle of the screen, with the same distances, and
click a service there to route to it (the profession trainer asks which profession first).
Services with Repair alone has no list: a click routes at once. Escape, a click elsewhere or the same group
again closes the list, another group switches it; right-click a group to stop the route. A
group is grey only while none of its services is known on your continent. Merged into the
square minimap's frame, the row sits under the divider rail with its gem caps and the
"Services" name (centred; at the rail's left end while Route's distance line stands at its
right end) and the clock moves beside the zone name. All Buttons: the two rows of an icon per
service, as before. The minimap button keeps to the map's edge at any size, round, square or
cropped to the Minimap Kit's Width and Height. On a map where you can't be placed, a click says "Can't place you on this map, so no
route to the nearest ..." instead of claiming none is known on your continent; a character that
has not chosen a faction sees the services open to both. The service data also holds the
vendors and what they sell (food and drink, arrows and bullets, class reagents), which Restock
uses, and Zephras Isle's innkeeper, trainers, repairer and vendors. For modules:
`Services:ColumnRow()` answers whether the row of groups stands under the map and its height
(MinimapPanel's column asks it); `Services:GoTo(kind, opts)` routes to the nearest of a kind
(true, or false and why: "unknown", "off", "noplace", "none"), `Services:Nearest(kind, opts)`
gives its yards, name and sub-name, and `Services:Learn` remembers a place met in game (the
Reminders and Restock go through these).

### Reminders

One small round button beside your portrait for errands, each with its own switch on the page
(the module is on for players who update to 0.14.0; a fresh install starts with it off, as with
every module):

- **Restock** (Restock's rows sit under it, see below): something on your restock list is low.
- **New Mail:** mail is waiting. It goes once you open a mailbox and comes back only for mail
  that arrives after.
- **Repair Gear:** your most worn piece is down to **Remind At** (30 %); broken gear goes first.
- **Trainer:** **Class Spells** (you reached a level with new spells; it stays until you have
  learned them, and each visit to your class trainer tells MelloUI when the next ones come, kept
  per character; before the first visit it goes by the levels trainers teach at) and **Profession Ranks** (a profession can learn
  Journeyman, Expert or Artisan).

A new reminder comes up with a short line beside the button and goes after **Show For** (8 s,
4-20; held while the pointer is on it). **Stay Up In Rest Areas** (on, one switch for all four):
in an inn, a city or a town every reminder stays up until it is done (restocked, a mailbox opened, gear
repaired, your new spells or the profession's rank learned) or you leave. A town (0.16.0) is a
named subzone with an innkeeper or a flight master within 200 yards (the Services' own places, looked
at each time the subzone changes), so Sentinel Hill or Lakeshire count as a whole; switched on
there, the ones waiting come back at once; off, they come and go there too. Several at once
show as one button with a count, the most urgent on it
(broken gear, Restock, Repair Gear, New Mail, Trainer); the tooltip lists them all, and pointing at the
button softly slides the others out of it, each a button of its own (at once with Reduce
Motion). Left-click: the way to the nearest place for it, through the Services. Within about
40 yards of that NPC the glow brightens, the tooltip says "Click: target <name>" and a click
targets them (never a mailbox; set up out of combat only). Right-click: **Not now** (in an inn
or a city while Stay Up In Rest Areas is on, and always for Restock, it lasts until you next enter
a rest area, across a `/reload` too; otherwise only until it comes up again by itself: a new zone,
an inn, your next login).
**Glow:** a gentle gold pulse
for a few seconds, then steady (Pulse, then steady), always steady, or off. **Place:** left of,
above or right of the portrait; with the player frame hidden the button keeps a place of its
own, which you can drag in Edit Layout (a sample shows there). Nothing is checked before
the first moments after login or during a fight, and nothing runs while nothing changes.

For modules: `MelloUI.Reminders` (Core/Reminders.lua) is the one widget. `Rem:Register(spec)`
with a key, `check(key, why) -> active[, reach]`, an icon, `text`, `urgency`, the events that
matter (`when`), `onClick`, `persistent`, a Services `kind` for the reach and the target;
`Rem:Refresh(key[, raise])`, `Rem:Dismiss(key, untilWhat)`, `Rem:State(key)`, `Rem:Act(key)`;
the bus topic `reminder` (key, active, up). A spec with `column = true` is a row of the widget
column instead (0.16.0): `title` (and its colour), `model` / `portrait` / `icon` for the face,
`progress` (start, duration, pausedAt: the gold ring, a Cooldown swipe run by the engine) or
`fraction`, `time`, `count`, `sub`, `actions` (the hover buttons; `secure` for a macro run with
the player's own click), `tray` and `rightClick`, `combat = false` to fold while in combat,
`priority` ("now", "ongoing", "wait": the order and what folds first), `bottom` (Voice Over's slot)
and `compact` (only the face and ring in combat); `Rem:Tray(key[, open])`. Core/Reminders.lua's "The column" header has the whole contract.

### Widgets

The widget column (0.16.0): small live widgets in one column beside the screen's middle, each a
row with a face in the round kit rim, two lines on a soft band, a gold ring for its time and buttons
that slide out on hover. Right-click puts one away until something new happens.

Its order, bottom first: Voice Over (the bottom place: no other widget moves what is being read,
and a fight never stops it; **Compact In Combat**, on by default, shrinks it to the face and ring
while you fight), then the ones that need an answer now (loot rolls, summons, resurrect offers,
ready checks), then the ongoing ones, then the ones that can wait (whispers, the auction house,
profession cooldowns); within each, the older lower, so a new widget only moves the ones of a lower
priority. **Most Widgets Shown** (Reminders > Widgets, 4; 2 to 6) caps the rows: the rest fold into
a slim "+2 more" row on top with their small faces, and a click there lists them (a click acts, a
right-click puts one away). A "now" widget always shows. In a fight whispers, the auction house,
profession cooldowns, Feed Pet and crafting fold too and come back where they were after it, with
no sound.
Move and size the column in Edit Layout ("Widgets"), or, while the widgets are unlocked, drag any
widget; **Lock The Widgets** (Reminders > Widgets, and Voice Over's padlock) keeps it where it is.
`/mello widgets column` lists what the column holds now (each widget, what shows, where) in the copy
window, for a report. Voice Over is one of its rows; the rest are
the **Widgets** module's (Modules/Widgets.lua), each with its switch on the Reminders page's
Widgets tab:

- **Loot Rolls:** the item in its quality colour, the ring the roll's time, Need / Greed / Pass
  (Need only when it can be needed); the count is the rolls waiting. While it is on, the game's
  own roll windows still open and close but draw nothing and take no clicks (hiding them from an
  addon would lay out the bottom of the screen as the addon's code: blocked in a fight); with the
  Gamepad UI they stay.
- **Threat** (0.16.0): only in a group fight and only when it matters. A damage dealer or healer
  close to pulling their target sees the mob's face, "86% of <the tank>'s threat" and "Ease off"
  (amber); once it is on them "It is attacking you" and "Aggro" (red); it stays until the threat
  falls under 70 % (no flicker at the edge). A tank sees "2 mobs not on you", the first one and who
  it is on, and your threat on it. The ring is your threat against the pull; point at it (or its
  list button) for the group's threat on your target, highest first, the tank marked. Where the game
  hides the numbers (a boss): "Close to pulling", no ring. A "now" widget: it never folds.
- **Corpse Run:** as a ghost, how far your body is and which way, the ring the corpse recovery
  delay; a click shows the way (Route).
- **Timed Quests:** the quest's name and first objective, the ring its whole time limit.
- **Summons / Resurrect Offers:** who and where, the time left, Accept / Decline. While on, the
  game's own popup still opens, times out and answers as the game has it, but is see-through and
  click-through (not hidden: hiding a game popup from an addon froze Escape in 0.15.0); it still
  takes a popup's place, so another popup shows below it. With the Gamepad UI it stays visible. At
  your body the Corpse Run widget has Resurrect, and the game's Resurrect popup is see-through too.
- **Ready Checks:** the leader's check and its time, Ready / Not Ready on it (a click on the face:
  Ready). While it is on, the game's ready check box no longer opens (it stops listening for
  READY_CHECK); with the Gamepad UI it stays. Your own check shows nothing.
- **Whispers:** the sender in their class colour, the last line (when it can be read), the unread
  count; Reply opens their whisper window (Chat's Whisper Popup Window on). While it is on, a
  whisper to a conversation whose window is not open shows only the widget; a window that is open
  takes the line and no widget comes up.
- **Hunter Pet:** a pet that is not happy, its face, the ring its happiness, Feed Pet (then click
  a food; out of combat).
- **Auction House:** outbid, sold, won and expired in one list (the tray), heard from the auction
  house's own notices (this client sends no system message for them); a click shows the way to the
  nearest mailbox, and opening one clears it. A sale while you were offline comes only as mail.
- **Crafting:** a batch, "Crafting 12 of 20", the ring each item's cast, Stop.
- **Profession Cooldowns:** a transmute, mooncloth or the salt shaker ready again (learned while
  the profession is open, kept per character).
- **Quest Items** (0.17.0): in a quest's objective area (the game's quest area on the map, or
  within 100 yards of the objective Route leads you to) while you carry that quest's item to use
  (the item the Quest Tracker's item button uses; 0.18.4: for a quest the game names no item for,
  one you made yourself, the item whose use the game's own data says completes one of its
  objectives -- Traditions of the Bluff's Prepared Incense; MelloUI_Companion's objective data,
  `Tools\build_quest_objectives.py`): the item, the open objective's line ("2/4 Oil
  drums filled"), the ring its progress, the count you carry and "Click to use". A click on its
  face uses the item: out of combat a secure button lies over the face while you point at it (a
  right click is still Not now). It folds away in a fight (the game allows that click only out of
  combat) and comes back after it. Checked when the quest log or the bags change, at a new
  subzone, when you stop, and as you travel (Route's place, asked for only while you carry a
  quest's item).
- **Healer Drinking** (0.17.0): when you tank a group (the TANK role, or a tanking form), between
  pulls: a healer of your group drinking, "Aldwyn is drinking / Wait for them before the next
  pull" (two: both names; more: how many, the names in the tooltip). A healer is the HEALER role,
  or, when nobody in the group has a role, a priest, druid, paladin or shaman. The game keeps
  party mana hidden from addons (measured), so it shows the Drink buff, not their mana; it goes
  when they stop drinking or a fight starts (auras are read only out of combat).
- **Rare Alert** (0.18.5, on): a rare or rare elite nearby comes up at the top of the column the
  moment it is seen: on the minimap (the game's own rare mark), as a nameplate, as your target or
  under the mouse. Its 3D face in the rim with a crest on top (a silver star for a rare, a gold one
  for a rare elite; the game's own rank icon with the reskin off), its name in silver (a rare
  elite's in gold) and "Rare · 240 yd to the north-east" while the minimap shows where it is
  ("nearby" when it was only seen as a unit). As it comes up the widget glows bright and pulses
  for about 12 seconds, with your sound (**Rare Alert Sound**, on). Click its face to target it
  (out of combat); **Lead Me There** shows the way to where the minimap has it; Dismiss (or a
  right click) puts it away until another rare comes up. The same rare seen again within 5
  minutes comes back quietly. It goes when it dies, a minute after its mark leaves the minimap,
  or a minute after it was last seen. To try it without a rare: `/mello widgets rare` (your target
  as a rare, else a sample one, its place a little north-east of you) or `/mello widgets rare
  elite`.
  (2.1.43) With RareScanner installed, a rare it finds comes up here too, at its place on
  RareScanner's map, and RareScanner's own alert button is switched off once (switch it on again in
  RareScanner's options to keep it; MelloUI never writes it again).

And three more reminders by the portrait: **Bags Almost Full** (at **Free Slots**, 2; a click shows
the way to the nearest vendor), **Talent Points** and **Well Fed Ending** (its last two minutes).
Bags Almost Full stays the whole time the bags are at or under Free Slots, in a fight too, until
you make room (a reminder's `fight`: in a fight only such ones stay drawn and are checked; the
secure target button is taken off before the lockdown as before).

The buff reminders (0.17.0), by the portrait too. Each stays up the whole time it is wanted,
anywhere and in fights too (the reminders' `persistent` and `fight`). A fight's auras are the
game's secrets (each read asks `C_Secrets.ShouldAurasBeSecret` first): a read that cannot see
them keeps the last state it knew, so a buff lost in a fight shows after it; the weapon's enchant
is no secret and is read in a fight too. A click puts it back on (the widget's secure part,
`secure`, laid out of combat over the button the pointer is on, the round one or one of the
others out on hover; in a fight the tooltip says the click cannot):
- **Weapon Poisons & Oils:** a poison, an oil, a sharpening stone or weightstone (or one of
  Forever's imbue scrolls, a warlock's stone) that ran out on a weapon, or has two minutes left,
  while you carry one that puts the same enchant back: "Main hand: Instant Poison ran out". The
  enchant is the one last seen on that hand; another weapon there forgets it. The items come
  from the client's own tables (`Tools/weapon_enchants.py`). A click: `/use item:<id>` then
  `/use 16` (or 17), the game's way of putting it on that weapon.
- **Your Buffs:** your own buffs missing on you, only the ones you know: Arcane Intellect and a
  mage's armor, Fortitude, Inner Fire and Divine Spirit, Mark of the Wild, a warlock's armor. A
  group version on you counts (Arcane Brilliance, Prayer of Fortitude, Gift of the Wild); the armor
  is named as the one you wore last. After a death the tooltip says so. A click casts it on you.
- **Your Buffs On The Group:** the others in your group missing a buff you can cast ("2 without
  your Power Word: Fortitude"; Arcane Intellect and Divine Spirit only on those who use mana), their
  names in the tooltip; the dead, offline and far away left out; not read in a fight. A click
  casts it on the first one missing it, then the next.
- **Which Buffs** (2.1.28, under them): your class's buffs, each with its icon, a switch for its
  reminder on you and, for a buff that goes on others, one for the group (all on at first). Switch
  Inner Fire off and Your Buffs never asks for it; switch Fortitude's group switch off and the group
  reminder leaves it out while Your Buffs still asks for it on you. A class with none of these buffs
  shows one line saying so.
- **Each character's own** (2.1.114): what you pick or type for the reminders (Which Buffs, Buffs
  By Name, Which Tracking, Track By Name, Which Enchants) is that character's, which profiles never
  carry or wipe; a new character starts with none. The reminders' switches stay settings as any other.
- **Enchant Marks** (2.1.114, on): on the character window, a small mark on the corner of each gear slot an
  enchant goes on: a cog while the slot is not checked in Which Enchants, then a tick while its enchant is on
  the item and a cross while it is missing or not the one you set. A click on a mark opens that slot's list
  (Which Enchants' own, with the tooltips), a right-click the Reminders tab, and
  pointing at a mark says the state in words ("Chest: Greater Stats missing", "Now: Stats"). The picks are the
  same ones as Which Enchants'; the Gear Enchants reminder stays its own switch.
Each comes up when something goes missing and at the usual moments, and a right click (Not now)
lasts until everything is back on and something goes missing again.

### Restock

Keeps drink, food, ammunition and reagents in your bags (its rows are on Quality of Life > Restock).
Each character has its own list, which profiles never carry or wipe; a new one starts with
suggestions for its class: drink for the classes that use mana, food for everyone, 1000 arrows
for a hunter (bullets with a gun), all from level 5, and class reagents at the levels they are used. Older,
lower-level stock counts toward a line. **Remind Below** (50 %): a line that drops below that
share of its amount brings up the reminder, and a click routes you to the nearest vendor that
sells it (shops you have opened are remembered; the innkeeper for drink and food when none is
known). In an inn or a city the reminder stays until you restock or leave (the Reminders page's
**Stay Up In Rest Areas**, every reminder's). **Shopping List At The Shop** (on): at a merchant who sells what you are low
on, a small list beside the shop window shows each item, "+20 (have 3)", the price, the total
and the gold left, with **Buy**, **Not now** and **Edit list**. **Shopping List Below** (50 %) is the list's own
share: it opens when an item the merchant sells is below that share of its amount, so it can open
sooner than the reminder comes up (at 100 %, whenever anything is missing). An item you are
reminded of always opens it. It picks the best item you can
use from the merchant's own list, in whole purchases, limited by the stock, your bag space
(quiver and ammo pouch first) and your gold. Nothing is bought without the Buy click; the
purchases go one at a time and stop when the shop closes or the game refuses one, and Vendor's
Report In Chat says what was bought. **Restock List** (Edit, or `/restock`): a window with a
slider per line and Remove, Add a line, Suggested (click twice) to go back to the class
suggestions, and it takes items dropped from your bags or from a shop. Counting runs just after
your bags change, never in combat.

### MelloUI Bag Window

Your bags in one window of MelloUI's own (0.19.0, on), each kind of item under its own gold
heading. The kinds follow the game's item types (0.20.4): **Recent** (what you picked up lately; it
glows until you hover it and stays in Recent until you close the bags), **Hearthstone**,
**Consumable**, **Quest**, **Weapon**, **Armour**, **Reagent**, **Trade Goods**, **Recipe**,
**Projectile**, **Bag**, **Quiver**, **Key**, **Miscellaneous**, **Other**, **Junk** and **Empty**.
They show in your order, with a line between sections and the **Equipment** and **Crafting**
groups (a heading over their kinds: click it to fold the group to its heading and its count).
Small kinds sit side by side in a row; a big one wraps in the room its row has left, or gets a row
of its own when that would make it more than a line taller. All your empty
slots fold into one slot with the number of free slots on it: drop an item on it and it goes into a
free slot. A special bag (a mining bag, an herb bag ...) gets an empty slot of its own in its bag
type's colour. Click a heading to fold that kind into one slot (its count beside it); click again to
open it. Junk's heading shows what it all sells for, and at a vendor a **Sell Junk** button sells it.
The search box dims what does not match, the cog button cleans up your bags, the gear button beside
it opens these settings (Windows > Bags), and the Discard button and your bag slots (Bag Slots on
Bag Window) come along. The bags still open and close as the game
opens them: the bag key, the backpack button, a vendor, the bank, the mailbox, a trade, the auction
house; the bank's own bags keep their windows. The window wears the painted look with the reskin
and the game's without it (in the painted look its page shows the bags' **Window Background**, as the bank
does; on Parchment the gold count is in dark ink), and moves in Edit Layout. **MelloUI Bag Window** (called Bags by Kind before 2.1.49) is on the Windows page (Bags,
General); off, you get the game's bag window back. While it is on, the game's Combined Bags setting
is held on (it comes back as you had it when you switch it off). While another bag addon runs -- Baganator, Bagnon,
ArkInventory or BetterBags (2.1.49; GitHub issue #8) -- this window and its bank by kind step aside by themselves, so B
opens one bag window (Core/Overlaps.lua's "bags" job; each addon's card on the Addons page, its Use with MelloUI off
brings MelloUI's back).

**Loot Sparkles** (0.20.1, off; Nameplates > Objects): the game's sparkle on lootable quest items kept, and golden
glints over the ore vein, herb or quest object you walk up to (the game's soft targeting picks it). While
[Lueur](https://www.curseforge.com/wow/addons/lueur) is on (2.1.72), its glow does that: the glints step aside and
leave soft targeting's settings to it (Core/Overlaps.lua's "gatherGlow" job; its Use with MelloUI off on the
Addons page brings the glints back). The quest item sparkle stays MelloUI's.

**Loot Flight** (0.21.3, on; Animations > Bars & Windows): an item you loot flies from where you picked it up
(where the pointer was: on the corpse, or on the loot window's row) into its slot in the window, laid out
first in its kind, or with the bags closed onto the bag button, and lands with a light across the slot.
The rarer it is, the more it does: grey and white fly plain; green leaves a streak and a glow; blue
bursts into rays where it was picked up and lands in a ring; purple throws sparks there and on its way
and lands in a shockwave; a legendary rises in a pillar of light and hangs a moment in turning rays,
flies with a comet's tail, lands in a big ring, flashes the window's border once and says its name on
the screen. Turning in a quest, its reward item flies the same way from the Complete Quest button, and
its money flies as coins into the window's money (onto the bag button with the bags closed), the sum
counting up as each coin lands. Only loot and quest rewards (auto loot too), never what you buy, craft
or take from the mail; several items at once fly one after another. Not under Reduce Motion. It runs on
the same effects engine as Heal Flight. To see it without the loot: `/mello bags loot epic` (or poor,
common, uncommon, rare, legendary; `all` plays each in turn) flies a made-up item from the pointer into
the first slot shown, `/mello bags coins` a quest's money.

Under it, **Kinds** (0.20.4) lists them in their order, the top first: drag a row up or down
(a group moves with its kinds). **Add line** puts a line on top to drag where you want it, **Add
group** a group (double-click it to rename it; the kinds under it, to the next line, are its kinds),
the cross on a line or group takes it away, **Reset order** brings back the starting order. Untick
a kind and it hands its items on (Recent's to their own kind, a grey item, a quest item or the
Hearthstone to its type, a type to Other); Other and Empty are always on. The Recent, Gear, Quest,
Consumables, Junk and Trade Goods Kind switches of before 0.20.4 became these ticks. Pick up an item
and every kind shows a **+** slot after its items (the empty kinds too, a folded group opens): drop
the item there and it always goes under that kind; drop it on its own kind's **+** to put it back.
**Items You Placed > Forget** puts every placed item back under its own kind.

**Your own kinds** (0.21.1): **Add kind** puts a new kind on top of the list with its settings open
under its row. It takes the items you drop on its **+** slot, and the ones its rule matches: an
**Item Type** and **Subtype**, a word the name contains (**Name Contains**) and a **Quality** (one, or
Uncommon, Rare or Epic or better); every part you set must hold, and with none set it takes only what
you drop on it. **Add Rule** (2.1.26) gives it another rule, with the same four parts: an item matching
any one of its rules goes in the kind (one Profession Tool kind for Weapon > Miscellaneous and Weapon >
Fishing Poles); with several, each rule has its heading and **Remove Rule**. Own kinds take their items
before the game's kinds (after Recent and the items you placed), the higher on the list first. Every kind, the game's and your own, can be renamed: double-click
its name, or type it in its settings (the cog on its row). There each kind also has **Split By Type**:
its items under a heading for each item type, in its place (Consumable into Potion, Elixir, Food &
Drink ... in the game's own words; Trade Goods into Cloth, Leather, Metal & Stone, Herbs ..., as
Split Trade Goods did before 0.21.1 -- yours carried over), how many items you dropped on it with
**Forget Them**, and on your own kinds **Remove Kind** (asked first; its items go back to their own
kinds). **Recent Lasts**: until the bags close, until you hover the item, or for 5 minutes. On the
Layout section: **Columns** (8 to 16 slots across), **Item Size**
(30 to 46, the game's own is 37), **Fold Empty Slots** (off: every empty slot shows) and **Sort
Items By**: quality, name, newest first (the order you picked them up in) or item level.

**Special Bags** (2.1.26, on; Windows, the Bags pick, Look): an item in a special bag (a mining bag, an
herb bag, an ammo pouch, a quiver, a soul bag ...) wears that bag type's colour, a rim round its slot and
a mark in its bottom-left corner (in Oldschool the painted rim itself takes the colour), and so does that
bag's free slot under Empty. The window's foot lists your special bags, each in its colour with how
many of its slots are filled ("Mining Sack 4/4"). The bank's special bags show their colour too.

**Reagent Bag With The Bags** (2.1.40, off; Windows, the Bags pick, Layout): the Reagent Bag in your bags' one
view instead of on its own side tab. Its items join their kinds with the rest, its slots in lime (the rim and the
corner mark, as Special Bags marks a special bag), its free slots fold into an Empty slot of their own with their
count (beside the normal bags' and each special bag's), and the window's foot lists it with how full it is
("Reagent Bag 8/20"). The Backpack and Reagent Bag side tabs go while it is on.

**Bank by Kind** (0.21.1, on; Windows, the Bank pick, General): your bank in the same kinds, inside the game's
bank window, where its grid stood: the Kinds list's order, lines and groups, your own kinds and their rules,
renamed and split kinds, every page of the bank at once, its empty slots folded into one slot, a **+** slot in
every kind while you hold an item (no Recent: the game marks new items in your bags only). The window grows to
fit. Deposit and take out as always: right-click an item in your bags to put it in the bank, one in the bank to
take it out, or drag it. The bank window itself stays the game's (in the Bank Kit's look), with its money and
the tab to buy; off, it shows the game's own grid again.

### Discard

A button left of Sort on the bag window (the search box makes room) frees a bag slot: it throws
away the grey or white junk worth least (the vendor's price times the stack). At a vendor it sells
that item instead, so nothing is lost. Its tooltip names the item first. What it never touches:
white weapons and armour (a profession's tool, gear you wear or might), food, drink, potions,
elixirs, scrolls, bandages, conjured items, bags, gems, reagents, ammunition, crafting materials,
recipes, quest items and anything that starts a quest, keys, lockboxes, anything locked or worth
nothing to a vendor (the Hearthstone), white odds that are not junk (mounts, pets, holiday items)
and the items on your Restock list. **Never Throw Away Items Worth** (1 gold): a stack worth that
or more is kept. A grey item goes on the click; a white one asks first, with its name and value.
**Discard Button On Loot** puts the same button under the loot window's list; there it frees a
slot only when something you are looting is worth more than what it would throw away (a quest
item always is). Both rows are on the Windows page, the bag and loot windows' Behaviour. With AHledger
installed, selling at a vendor holds back what the auction pays clearly more for; (2.1.89) hold **Shift** and the
button sells the stack worth least of everything, held back or not. The tooltip names that stack and follows the key.

### Dungeon Call

(2.1.116, the MelloUI_DungeonCall addon; on by default.) List yourself in the Group Finder for a dungeon (alone, or as your group's leader) and MelloUI calls the other MelloUI players who fit it, through MelloUI's own hidden channel: their level is in the listing's range, they are not in a group, they are on your side, not in a dungeon or a fight, and their class can take a role the group still needs. Nothing goes to anyone else.

- **The call:** a small notice near the top of the screen, "Dungeon call: Shadowfang Keep" and the roles still open, in your look's own drawing (Modern, Oldschool or the Default skin). It arrives with its picture first: the picture opens in a flash and the rest unrolls from it (**Dungeon Call Motion** on the Animations page; with it off or Reduce Motion on it fades in), with its sound (**Call Sound**). It goes by itself after 20 seconds; the mouse over it holds it. Right-click puts it away.
- **The card:** a click on the notice opens it: the dungeon and its levels, who calls (their class and level), and the group's three roles, each with how many are still open. Pick a role your class can take and press **Join**; the caller gets your name, role, class and level. **Not now** puts that caller's calls away for ten minutes. The card can be dragged.
- **The caller's list:** opens at the first answer (after a fight, if you are in one). The dungeon, its levels and how many answered; the group's five places top right (you, your group, then the roles still open); everyone who answered in the order they did, their role, name in class colour, level and class, and an **Invite** button each ("Invited" once you asked). **Call Again** sends the call once more after two minutes (its wait counted down on the button); **End Call** stops it. The call also ends when the group is full or the listing goes.
- **The switch:** a button on the Services bar under the minimap (Groups layout), the open gate while Dungeon Call is on, the shut gate while it is off (the Default skin: the group finder's eye, greyed with a "no" over it). The same switch heads Quality of Life > On screen > Dungeon Call. Off means both ways: no calls reach you, and your own listing calls no one.
- **Limits:** a call goes out at most every two minutes and lasts 15 minutes; at most six messages a minute are taken from one player.
- **/mello call** test (a made-up call: the notice, then the card), list (your list), end (end your call), why (why the last call did or did not show).

### Gains

Short lines beside your character (right of the screen's centre, a little below) show what you just gained, each on the on-screen notice's soft dark shade, without an outline unless the notice's **Outlined Text** is on. It is on by default (the installer's Bags step has its switch):

- **Skill Ups:** "+1 Defense 57 / 80" when a skill goes up: weapon skills, Defense, professions, secondary skills and languages (the lines the Skills tab lists, a folded heading's too). A newly learned skill is no "+1", and a new rank from a trainer (or a riding rank) only changes the numbers a line shows. **Show Skill Values** (on): the value and the cap after the name.
- **Looted & Received Items:** "+3 Linen Cloth" for each item that comes into your bags: loot, quest rewards, crafted items, mail and trades. The small gem before the name is the item's quality colour, the same gem as in the bags and the tooltips. Moving items between your bags, the bank and your gear never counts. When one loot brings more than five items, the best of them are shown.
- **Bought Items:** the same line with a quiet "bought" after it, for what you buy from a merchant, buybacks too. A sale makes no line for the item (its money is a Money line).
- **Junk Items** (on): grey items too.
- **Money** (on): "+" and the game's own coins when your money goes up: loot, quest rewards, sales, mail and trades. Several gains in a row add up on one line; spending makes no line.
- **Currencies** (on): "+15" with the currency's own icon and name for honor, tokens and other currencies.
- **Item Names In Quality Colour** (off): item names in their quality colour beside the gem; blue and purple read less well over bright ground.

The count is in gold and the name in the palette's text colour; the value and "bought" are smaller and a little fainter. A very long name ends in "...". The newest line is on top and at most five show; gaining the same skill or item again while its line shows adds to it ("+2 Defense") and brings it back to the top. Each line fades after **Show For** (5 s, 2-15), so the oldest go first; with Reduce Motion the lines do not slide, they only fade. Edit Layout shows three sample lines to drag the feed; its Reset puts it back, and profiles carry the place. Nothing is read in the first moments after login; a skill point or item the game keeps hidden during a fight shows as soon as the fight is over.

### Combat Text

The text that floats over your character in a fight (the damage you take, your heals, Dodge and Parry, procs, the resources you gain) can be drawn by MelloUI, each line on the on-screen notice's soft dark shade instead of a thick outline (**Outlined Text** outlines it too). **Personal Combat Text Style** (Quality of Life, Combat Text tab) picks who draws it:

- **Game (Blizzard)** (the default): the game's own text, exactly as before; MelloUI does nothing at all.
- **Pop**, **Slam** and **Stamp:** the new looks, the same three as Combat Damage Style's. Pop: a line lands with a hard pop where it stands. Slam: it is thrown away from your character on an arc. Stamp: a tidy column, each new line shoving the older ones a row. A crit you take or a crit heal has its own effect in each (a flash with rays, a gold slash with sparks, a bar of light), and the numbers are crisp: the numbers' font with Number Outline, no shade behind them. Each kind of line has an area of its own: **Damage Taken** (left of your character), **Healing** (right of it), **Procs** (above it; Dodge, Parry and the fight's start and end show here too) and **Resources** (below it). **Edit Position** on the same tab opens Edit Layout with only these four areas: drag one to move it, use the wheel to make its text bigger or smaller, Reset all puts the four back. The areas are not in the normal Edit Layout.
- **Lanes:** round your character. Damage taken falls on your left, healing rises on your right, procs, auras, Dodge and Parry and the start and end of a fight sit above your head, and the resources you gain show small under your feet.
- **Feed:** one column over your portrait, the newest on top, each line with a small mark for its kind (a point for a hit, a plus for a heal, a star for a proc, a ring for a miss, a drop for a resource) and the healer's name.
- **Classic:** one stream over your head, like the game's, in MelloUI's font and shade.

**Preview** plays a few made-up lines in the chosen style (also `/mello combattext test`). Damage taken is red, healing green, resources blue, procs in the palette's gold; crits are a third bigger. **Shade Size** (how big the soft shade behind every line is, the text over you and Combat Damage Style alike: 100% as the notices', less hugs the numbers closer, 0% none), **Personal Combat Text Size** (the size of these styles' text), **Notices In Title Font** (procs and auras in the title font, as the window titles), **Lane Spread** (how far left and right the Lanes run) and **Most Lines** (per lane, in the stream or in the feed) shape it (each dimmed on Game, where the game draws and sizes the text itself); each kind has its switch (Damage Taken, Healing, Procs & Auras, Dodge, Parry & Block, Resources Gained, Entering & Leaving Combat, Reputation & Honor). Lanes, Feed and Classic move and size in Edit Layout, which shows sample lines to drag; Pop, Slam and Stamp have Edit Position (above). While a MelloUI style is on, the game's own text is kept quiet (its switch in the game's options stays on, as the text needs it); back on Game it is as it was. In a fight the game hides the amounts from addons: MelloUI shows them as the game gives them, with no totals of its own.

**Combat Damage Style** draws the numbers of the damage you deal in MelloUI's look as well, at each enemy's nameplate: **Pop** (a hit lands above the plate with a hard pop, a crit drops in with a flash, a ring and rays), **Slam** (thrown out of the plate on an arc, a crit with a gold slash and sparks) or **Stamp** (a tidy column beside the plate, each hit shoving the older ones up a row). **Number Outline** gives the numbers a thick or thin dark outline, or none (then the soft shade stands behind them). A spell's hit is in its school's colour; a weapon's hit is white and its crit gold. A crit is bigger, a glancing blow smaller, and a dodge or parry shows as a small word. The numbers are as big as the game's (**Combat Damage Size** sizes them; **Game Damage Numbers Size** sizes the game's own numbers, and Personal Combat Text Size the text around you). A hit is gone in under a second, a crit stays a little longer, and the killing blow finishes after the enemy's nameplate is gone. With Reduce Motion a number just appears and fades. Only your own and your pet's hits show: a hit is drawn on an enemy you or your pet are fighting (on its threat list), never another player's first hit on a fresh mob. The game only tells an addon that an enemy was hit, not by whom. In a group, or where the game keeps threat hidden, **Combat Damage In Groups** (on by default, a test) tells your own hits from everyone else's by the game's combat log: a hit is yours when one of your log lines came in the same moment, or when it follows one of your weapon swings. It needs the Combat Log's filter on My actions, and your pet's hits are not shown in a group. With it off, or while the combat log's lines are not coming, the game's own numbers show in a group. The same lines tell a damage over time tick from a hit: ticks are small and rise in a lane of their own at the plate's end. **Healing Numbers** (on by default) draws your heals as well, in a way of their own so they read as healing and never as a hit: a number in the healing colour with a + before it at the nameplate of the friend you heal, swelling in softly and floating up with a soft light behind it (in Stamp it stands in the column), a crit heal bigger with a ring of that light opening round it, a heal over time's ticks small. They stand in for the game's own healing numbers (Healing Over Friends, which is switched off meanwhile and comes back as it was), so they show only if you had those on. A heal is yours when one of your combat log lines came in the same moment, alone and in a group, so MelloUI keeps the Combat Log's lines coming while this is on (its filter on My actions). MelloUI draws at a nameplate, so where it has none to draw at the game's own healing numbers show instead: with friendly nameplates off, and inside dungeons and raids, where the game keeps friendly nameplates to itself. A friend whose nameplate is not on your screen gets no number, and a heal on yourself stays in the text around you. `/mello combattext log` says in its first line whether your heals are drawn by MelloUI, or why not. One case it cannot tell apart: alone, a passer-by hitting the same mob you fight. The game's own damage numbers are switched off meanwhile and come back as they were on **Game** (the default). MelloUI draws at the enemies' nameplates, so with enemy nameplates off (the V key) the game's own numbers show until you turn them on again. Preview shows it at your target's nameplate. `/mello combattext order` prints, for 15 seconds, the order in which a hit and the threat update arrive (a check for the hits held a moment for it). `/mello combattext log` prints, for 20 seconds, each hit, each line of the game's combat log, your swings and your casts with their times (a check for showing your damage in groups).

On **Game**, the numbers over the enemies are drawn by the game: their font is **Game Numbers Font** on the same tab and their size **Game Damage Numbers Size**. Combat Damage Style's numbers take the Game Numbers Font too (at once, no /reload), so every number over the enemies is one font. One size per thing on the screen: Personal Combat Text Size (MelloUI's styles) and Game Damage Numbers Size (the game's numbers or Combat Damage Style, whichever draws them); the search finds them by their old names too. The tab also has the game's own switches for them: **Damage Over Enemies**, **DoT Ticks Over Enemies**, **Pet Damage Over Enemies** and **Healing Over Friends**. They show the game's setting as it is and change it only when you do; one this client does not have is dimmed ("Not in this client"), and the damage ones are dimmed while Combat Damage Style draws the numbers.

### Damage Meter

MelloUI's damage meter **in place of the game's** (Damage Meter). Its switch,
**Use MelloUI's Damage Meter (replaces the game's)**, is on by default: while it is on the game's
own meter windows never show (MelloUI switches off the game's "Enable Damage Meter" setting out
of combat and puts your own value back when you switch MelloUI's meter off). The numbers are the
game's own: a pet's damage counts for its owner, and in a fight the game hides the amounts from
addons, so MelloUI shows them as the game gives them.

- **Your Values** and **Party Values**: three numbers by every frame. The sword is this fight's
  damage per second (gold), the hourglass this run's (in a fight: as of the last fight), the cross
  your healing per second (green); a zero is a dim dash. Yours sit on top of your frame, over
  its name; move them in Edit Layout (Your Values; Reset puts them back on the frame).
  They show, hide and fade with your frame. The party's sit on top of each party frame. To make
  room there, Party Values
  switches on the game's own Show Party Pets (the frames stand a little further apart, party pets
  show under them); your own setting comes back when it is off. In a fight a party member's
  number is live while no one else in the group has their class, else it fills in when the fight
  ends.
- **On Raid-Style Frames** (0.17.1): on every raid-style party frame and every raid frame, one
  small number on the right, on the health %'s line: a damage dealer's DPS (gold, the sword), a
  healer's HPS (green, the cross; the group role decides, and without one the larger side of their
  last fight). No shade behind it, an outline instead, so forty boxes stay clean. In a fight it is
  live for you and for anyone whose class no one else in the group has (the game hides who the
  others are), and empty, never a dash, for the rest until the fight ends; after it, each player's
  number from the last fight, until the next one starts. Pointing at such a frame adds three lines
  to its tooltip: this fight, this run and healing. Never on pets' or arena frames.
- **Race Bar**: in a fight, one bar for the group, captioned "Current DPS" (or HPS). The top
  player is its right end with their value above it ("41 dps"), everyone else a class medallion
  under the bar at their share of the top, labelled 2nd, 3rd ...; you are the gold-ringed pin and
  the bar is filled up to you. Crowded pins keep the pin and drop the label (yours always shows);
  the pointer on it lists everyone. It fades in when a fight starts and out after it. With the
  painted look it wears the kit's bar frame (your Bar Border choice) and your Bar Texture. **Race
  Bar Shows** (Auto: healing for a healer, else damage), **Race Bar Pins** (2 to 10), **Race Bar
  Width** and **Race Bar Height**. Move it in Edit Layout; right-click it there for Width and Height too. In a
  fight the game keeps the numbers hidden from addons: they show as whole numbers then, with one
  decimal after the fight.
- **Fight Summary**: for a few seconds after a fight (longer while you point at it), a row in the widget column: won or lost and its
  length, your damage, DPS and rank, the gold ring your share of the group. The pointer shows the
  top five; a click opens that fight in the Fight History.
- **Fight History**: every fight of this session, newest first, grouped by run ("The Deadmines,
  run 1"); "This run" on top. A fight's Damage and Healing tabs list everyone with their class
  medallion, share line, per second and total; Your spells lists your top eight (a pet's under
  its own name). **Fights Kept** (10 to 200, 100) keeps that many; Clear asks first. The history
  stays over a /reload and starts empty at the next login. It opens from its button in the chat's
  button column (a small bar chart under the channels' "#") and from the summary.

A **run** starts when you enter a dungeon or raid (not on a corpse run back in), when your group
changes, or at your first fight in another place; out in the world it lasts from login. Run DPS is
the run's damage divided by its fight time. `/mello meter test` records a made-up fight to see the
summary and the History.

### Swing Timers

Your swing timer as a **swing badge** in place of the game's swing timers (Bars > Swing Timers; the bars of 0.17.1 gave
way to the badge in 1.2.0). Off by default. While it is on, the game's own swing timers are switched off (its "Show
Swing Timer" setting, out of combat) and stay off; your own choice comes back when you switch MelloUI's off. The
Personal Display's **Swing Badge** wears the same badge; while it shows it, this one steps aside.

- **The badge**: your weapon in a ring on your target's nameplate (with no plate for your target, above your cast bar:
  move it in Edit Layout, "Swing Timer"). The ring fills as your next swing nears; the blow strikes as it lands (a
  critical one gold, a dodge or parry bounced back with the game's word). Auto Shot aims in red; a wand gathers its
  motes. Out of range it dims.
- **Shots**, **Melee Swings**, **Off Hand**: which swings it shows (the off hand on a smaller badge beside it).
- **Swing Ring Width** (2.1.42): Thin (as before), Medium or Thick. **Swing Ring Colour** (2.1.42): a colour wheel,
  the palette's gold until you pick one. The part still to fill is a dark track. Both badges wear them; with Swing
  Timers off they follow the Personal Display's switch. Its size: Nameplates > Enemies, Swing Badge Size.
- While the badge stands in, Edit Layout shows no plates for the game's own swing timers (2.1.42).

The timing is the game's own, not counted by MelloUI each frame. `/mello swing log` prints 20 seconds of your swings and
shots as the game reports them, to copy from `/mellolog`.

### Minimap Panel

The **Minimap** page is a designer: pick **Minimap** or **Services**, then a part (Coordinates and Border; the
Services button and the Tray) for its own settings, the element's under them. The page's switch is MelloUI's minimap.
Square Border is the Border part's (Oldschool > Borders links it), the map's Fade its last Behaviour row. **Route trail** and
**Objective marks** are drawn on the map by Route and the World Map: their parts say where their settings are. The
modern map is square; the painted Minimap skin (Oldschool > Painted Skins > Minimap) brings the round map with its
painted ring and the zone plate, and its **Minimap Shape** (Oldschool > Frame Art) picks Round or Square.

The minimap cluster in the kit (part of the reskin in UI Modifications): the iron ring
around the map with the zone name on a title plate standing on it, the tracking button in a
round rim, plus / minus zoom buttons. Edit Mode places the cluster; Edit Layout can move it too,
and while it has a place there, that place wins (its Reset gives it back to Edit Mode). `/mmdump` prints the rects.

**Width** and **Height** (98 to 400, 198 x 198 by default: the game's map at 100 %) size the
map. The painted skin's round map is as tall as it is wide, and its painted ring grows and shrinks with it;
the square map can be up to twice as wide as tall or the other way round. The square map's
border, the zoom and tracking buttons and the zone name keep their size, and so do the Services
buttons under the map (spread across a wider map; smaller only on a map narrower than the
game's, where they would not fit). The game's map stays square underneath (its arrow and
terrain need a square), and a mask shows the Width x Height of it
(`Media\Textures\Masks\Minimap`, made by `Tools\make_minimap_masks.py`; the short side in
256ths of the long one, within a unit of the Height asked for), so a click on the hidden part
goes through to the world; the player's coordinates stay under the map's shown bottom. While
the Minimap Kit is on, Edit Mode's minimap Size stays at 100 %. A Size you had set yourself
before 0.15.0 became your Width and Height once, so the map kept its size on the screen; the
150 % (or 90 - 140 %) that MelloUI's own layout had set did not, so that map is back at its
normal size. The group finder's eye stays where Edit Mode puts it, on the map's edge at 198:
drag it in Edit Mode for another size. Edit Mode's box still fits round the map and still moves
it.

The square map in the Window frame carries the zone name's plate on its top rail, its caps on
the frame's top corners, the clock beside the calendar on it: merged with Services or not, and
with Services off (0.17.0; before, without the merge, the plate stood above the frame where the
game puts it). The game still lays the cluster round the plate's own place (Edit Mode puts it
back there before it lays the cluster), so Edit Mode's box and the day / night dial stay where
they were; the plate goes back onto the rail right after. A picture frame or no border: the
game's place.

Square Border's **Chat panel** (0.24.0, the chat's look) puts the square map on the palette's dark panel instead of a frame: the zone name at the top left in the title face on a thin line, the tracking button before it, the clock and the calendar at the right, a thin line round the map, and with Merge With Services "Services" as a small heading over the buttons, all inside the panel. No parchment there, whatever the Quest Tracker's sheet does.

What stands under the map follows it: the Services row of groups, and MelloUI's Quest Tracker
with "Match The Minimap's Width" (Quest Tracker), which also hangs right under the map and moves
with it. For modules: `MinimapPanel:MapFrame()` is the map's shown part (hang things from it,
not from `Minimap`, whose square can be bigger), `MinimapPanel:ColumnWidth()` gives the map's
width on the screen and the width the frames line up to (the square border's frame where it is
wider), `MinimapPanel:ColumnAnchor()` the frame and offset the tracker hangs from. MelloUI's own
Edit Mode layout (`/mello layout apply`, the installer) puts the minimap at 100 % and the game's
tracker (which MelloUI's hangs on) right under the column with its right edge on the frame's;
where the tracker or your buffs have less room than they want (a 5:4 screen such as 1280 x
1024), the fit lays the layout for the Minimap Kit's map a step smaller, 90 % (178 x 178 from
the default: the approved layout's own size), the installer sets that Width and Height, and
its report says so (`/mello layout apply` only asks you to set it).
Where your buff rows by the column would reach into the centre third, the layout is fitted for
fewer icons a row or smaller icons, and the installer's report says which to set in Buffs &
Debuffs (the fit changes them itself only for a caller that writes its `places.auras`:
`inputs.auras.fitRows`).

### Tracker Panel

The objective tracker in the kit: the title plate on the "All Objectives" header, header plates
on the sections with centred titles, the kit's collapse glyphs, a stone backdrop with a border
that follows Edit Mode's opacity and retracts when collapsed, quest items in rims, progress
bars in the bracket. Hooks only schedule work; nothing is laid out while Edit Mode is open or
in combat. `/trdump` prints the tracker, its header, every module and every shown block.

### Quest Tracker

(2.1.39) Each quest shows the XP it gives at your level beside its name (Quest XP, on the Quest Tracker
page; the game's own figure). With Questie installed, its distances, objective places and turn-ins come from
Questie's database. While Questie's own tracker is on (Enable Tracker, on the Tracker tab of Questie's options),
MelloUI's steps aside and Questie's wears MelloUI's look: the panel with the gold rim at this tracker's Background
Opacity, its title and zones in the title face and gold with a hairline under each, its lines in the interface
face at Questie's own sizes, the Configurator's + and - glyphs and the item trays. Each quest line carries this
tracker's own quest mark, whatever Questie's version (from 12.6 in the slot Questie keeps for its focus button;
before, at the line's left edge, or past its quest item; none on a line with two items): the gold ! under way, the
green ? when done, Route's flag while followed; a click follows the quest with Route, as here, a right-click opens
Questie's own quest menu (its focus there too). A leveling guide's steps (RestedXP, Follow The Arrow, APR) stay MelloUI's: while Questie's
tracker shows and a guide runs, this tracker lists the guide's steps alone, docked under Questie's and growing down
(on top of it only when the screen has no room below); tracked recipes join them only with a Questie that lists none
itself (Questie 12.6 on shows its own Recipes section, in MelloUI's look, so they never show twice). Docked, it has
no title row, takes Questie's width, and moves and hides with it. While MelloUI's map is on, a
click on a quest in Questie's tracker (and its menu's quest log choice) opens the quest's page in MelloUI's map's
quest log, as a click in this tracker does, and Questie's Show on Map choices open MelloUI's map on that zone;
with MelloUI's map off, or in the Gamepad UI, Questie opens the game's own as before. Everything it does stays
Questie's (its order, clicks, menus, sizes and place). Never both: switching Questie's tracker off brings this one
back at once; with this tracker switched off, Questie's keeps its own look. Its quests stay open in dungeons, as this
tracker's do: Questie folds its tracker to its heading there by default (Minimize In Instances, on the Tracker tab of
Questie's options), so MelloUI switches that off once, the first time Questie's tracker stands in this one's place.
Switch it on again in Questie to keep the fold; MelloUI never touches it again.

A quest tracker of MelloUI's own in the game's tracker's place (off by default), because the
game's tracker on this client does not scroll. The mouse wheel scrolls the list, and so does its scroll bar
(2.1.89: drag the thumb or click the bar; it only showed where you were before). In the painted
look it wears the chat's look (0.24.0): the palette's dark panel, or the parchment sheet with
Parchment on, "Objectives" at the top on a hairline, Quests and Professions as small headings
with how many they hold, each quest's mark in the kit's round rim ("..." in progress, "?" ready
to turn in), counts at the right of their lines, and the quest you follow washed with a gold
edge, as the whisper window's open person. On parchment a gem before the title shows the
quest's difficulty in its colour (point at the quest for its name, Trivial to Very hard). With
the reskin off it keeps the game's look and the game's map buttons. The clicks are the game's
tracker's (0.24.0): click a quest's mark to follow it, its way shown, and click it again to stop
following; click the quest to open it on the map; Shift-click it to link it into the chat line
you are typing, or, when you are not typing, to stop watching it; right-click it for the game's
menu (follow, quest log, map, stop tracking, share with your group, link in chat, and abandon,
asked first). Quest items are used with a click out of combat.
Tracked recipes show under Professions with their reagents, and Quests and Professions each
fold away on their own minus. Progress Motion (on; 0.21.3) moves a line as it changes: a count
going up rolls over to its new number (only the number moves) as a soft gold light runs along
the line; a finished objective gets a tick drawn in its dash's place (finished objectives keep
the tick); a finished quest's last count rolls and ticks first, then a light runs over its
title, its mark comes up as the hand-in ? and its turn-in line comes in, all within
about a second and a half. Off, or under Reduce Motion, the lines change at once (off: with
their dashes). `/mello tracker progress` plays it on your first watched quest's line with a count. It takes its
place and height from the game's tracker in Edit Mode, is moved in Edit Layout (a drag gives it a
place of its own; its Reset puts it back where the game or the minimap column lays it), and a grip in its bottom-left corner sizes it; Height, Width, Scale, Text Size and
Scroll Step are in its settings.

"Match The Minimap's Width" (on by default, needs the Minimap Kit) makes the tracker as wide on
the screen as the minimap above it: the round map, or the square map's frame, so the two line
up. Unless you moved the tracker yourself, it also hangs right under the map, 8 units below
everything the map's column paints, and moves with the map when you drag it. Change the
minimap's Width in the Minimap Kit and the tracker follows; the grip then sizes only its
height. Off, it takes its own Width.

"Nearest Quest First" (on by default, needs Route) puts the nearest quest on top, the one you
follow above it, and quests with no known place after them in watch order; a quest only moves
past another when its distance really changed, so the list does not twitch as you walk. The
arrow by the tracker's title switches it too (beside the fold at the title's right in the
painted look, at its left in the game's). "Distances" (on) shows how far each
quest is at the end of its title line ("240 yd", "1.2 km"): its open objectives, or the one who
takes it back once it is done; the quest you follow shows the way left along its route, as the
arrow does. "Turn-in Line" (on) makes a finished quest say who takes it and where ("Turn in:
Gryan Stoutmantle, Sentinel Hill"). (The "First: loot ..." line under an objective went in 2.1.52 with MelloUI's own quest data.) Inside an instance, with no position, or with Route off,
the tracker keeps the watch order without distances. It asks Route for positions only while it
is shown and its Quests section is open.

The tracker stands in front of the minimap column (MEDIUM strata over the column's LOW), so a
click on the minimap, which raises the whole cluster, never brings the map or the Services row
over it; the Services group lists still open above it. While it stands where the game or the
installer's fit put it, it hangs right under the column (Match The Minimap's Width, above), or,
with that off or the Minimap Kit off, keeps clear of it: it moves down under everything the
column paints (the square frame's bottom gems, and with the Minimap Kit off the game's own
frame round the map) when the minimap's size, the Services bar's Button Layout or merge, or the
UI scale changes. The installer records the place its fit wrote, so that place still counts as
the game's own (Revert takes the record back); a tracker you moved yourself, in Edit Mode or
in Edit Layout, stays where you put it. The keep-clear only ever moves it down.

### Buffs & Debuffs

MelloUI's own aura rows, drawn by the game's aura container so they keep working in combat: your
buffs and debuffs beside the minimap or where the game's buff bar is (right-click cancels a buff;
the game's bar comes back in Edit Mode), the target's debuffs and buffs under the target frame, and
your debuffs on enemy nameplates. Each part has its own switch and icon size -- Your Buffs And
Debuffs (the Buffs & Debuffs page in the side list), the target's (Unit & Group Frames > Target >
Buffs & Debuffs) and Enemy Nameplates (Nameplates) -- and there is no switch over them: all three
off, nothing of it is made. A setup from before 0.25.0 whose Buffs & Debuffs switch was off starts
with the three off.

The Buffs & Debuffs page (2.1.30) goes in order: switch Your Buffs And Debuffs on, pick their
Anchor, then move them. Minimap (on by default, needs the Minimap Kit) lines your buffs up level
with the map's top, growing away from it, with your debuffs on the line under them; with the
minimap on the left half of the screen they sit on its right and grow rightwards. They follow the
minimap when it moves or changes size (a change during a fight waits for its end). Unit Frame
hangs them under your player frame. Free stands them where the game's buff bar is, moved in Edit
Layout: there their plate shows from the start (Move Them opens Edit Layout on it), while by the
minimap or on the frame it stays hidden until you ask for it. Your debuffs always stand in a
block of their own beside the buffs (its own plate, Your debuffs), and the page has a card for
each: Icon Size, Spacing, Per Row, Grow and New Rows for the buffs, the same for the debuffs.
Under the player frame one row holds both, with its own Direction and Icon Size On The Frame.

With the reskin and the UI Shade on, each of your and the target's aura buttons casts a soft
shade inside the gap between icons: the thin rim's own shape, or a soft square round the icon in
the black-edge look (Shade: Buffs on Look > General). Nameplate auras get none.

### Error Messages

Hides the red error messages you choose from the middle of the screen (off by default), a kind
at a time: not enough resources, not ready yet, out of range, facing and target, busy or
moving. MelloUI takes the error event from the game's error frame while a kind is hidden and
hands every other message to the frame's own handler, so those show as always. The messages
it lets through get Centre Text Shade's soft shade (Tweaks) like any other.

## Releasing

A version tag builds and publishes the addon. `python Tools\release.py` bumps the patch
version in `MelloUI.toc` (`minor`, `major` or an explicit `0.14.0` for other bumps), commits
everything pending, tags and pushes; `--dry-run` shows what it would do. By hand it is: bump
`## Version` in `MelloUI.toc`, commit, then

```
git tag v0.14.0 && git push origin main --tags
```

The release notes are the version's section in `CHANGELOG.md`, which must be the newest one;
`release.py` shows the bullets it is about to publish and refuses without them. The workflow
writes that section to `CHANGELOG-release.md` and the packager publishes it as the notes on
CurseForge and GitHub.

Every option a release adds names that release: `new = "0.14.0"` on its schema entry, `RowOpts(sec, TABLE.new)` or `opts.new` for a hand-built row, or a `W.NewTag` / `W.ButtonTag` call that names a bare control (`docs/WINDOW-RULES.md`, section 6). A new page with nothing on it tagged puts `new` on its RegisterModule. The settings window tags an option New only while that version runs. `release.py` runs `python Tools/lint/check_new_tags.py --version <version>` before it commits or tags: it compares every option with the previous release tag (a key whose kind changed counts as new) and refuses the release when a new option lacks that version's tag, an older option is tagged with it, a new page has nothing tagged, or a file builds controls the check does not know. It stops without checking when a file or a module's OnInit fails in its world, then takes the older versions' tags out of the files (`--fix`; with `--dry-run` it only lists them); its removals go into the release commit.

The GitHub Action (`.github/workflows/release.yml`, BigWigs packager) zips the addon minus what
`.pkgmeta` ignores, uploads it to CurseForge (project id from `## X-Curse-Project-ID` in the
TOC, token from the `CF_API_KEY` repository secret) and attaches the same zip to the GitHub
release for the tag. A tag that already has a release is skipped, so a moved tag cannot upload
a duplicate; a repository ruleset also forbids moving or deleting `v*` tags. The voice pack is
not part of that: when the lines changed, build it (`python Tools\voice_v2_pack.py lines.json
lines_readables.json`), zip the `MelloUI_VoicePack` folder in two parts, each under GitHub's 2 GB
limit for a release file and both holding their files under `MelloUI_VoicePack\`
(`MelloUI_VoicePack_Part1.zip`, `MelloUI_VoicePack_Part2.zip`: unzipped into the same place they
make one folder), upload both to the release by hand, then update the direct links and the size
in the README, this guide and the CurseForge description.

Every push runs `luacheck Core Modules Media MelloUI_Companion` (`.github/workflows/lint.yml`,
options in `.luacheckrc`): syntax, unused locals and globals that are neither WoW API nor listed
there. A new Blizzard global goes into the `read_globals` list of `.luacheckrc`. The same
workflow runs the duplication ratchet, `python Tools/lint/check_panels.py`, which fails when a
counted copy of a shared system comes back, or a colour number in one of MelloUI's own windows
(they take their colours from the palette only); its header lists the checks.

Generated media: `Tools\make_ui_sounds.py` synthesizes the configuration window's click sounds
into `Media\Sounds`, `Tools\make_minimap_frame.py` builds the minimap stand and the objective
tracker panel from `docs\minimap-frame.webp` and prints the ring, slot and panel constants the
Services, Minimap Panel and Tracker Panel modules need. `Tools\make_soft_shade.py` builds
`Media\Textures\SoftShade.tga`, the soft band behind text (`MelloUI.Shade`, Core/Shade.lua: the
notice, the zone text, nameplate names, Route's Text Shade), and `Tools\make_kit_shadows.py`
builds `Media\Textures\KitShadows.tga`, a blurred copy of a kit piece's own shape laid under it
(`Kit:Shadow`: the UI Shade's partners for every outline piece, as pieces, nine-slices of the
rails and the synthetic square, round and capsule shapes; the nameplates' Whole plate shade,
the World Marker's gem `deco/gem_large`). `Tools\make_soft_glow.py` builds
`Media\Textures\SoftGlowRound.tga`, the round soft glow laid round a round button
(`MelloUI.Shade:Glow`: the Reminder widget). `Tools\make_active_look.py` builds
`Media\Textures\ActiveLook.tga`, the active look laid round whatever is on, checked or
selected (`Kit:SetActive`: a gold ring with a halo and an inner glow, its two dark edge lines
in a cell of their own; square and round cells, cut into nine for tabs and rows, whose cut
stops at the ring's inner line: no glow over their text). All four are
white with a soft alpha, tinted in game with a palette colour (innerPanel for the shades and
the ring's lines, selectedTrim for the glows, added as light). `Tools\kit_palette.py` recolours the painted kit for each palette of `Tools\palettes.json`
(the same colours as Core.lua's `MelloUI.Palettes`) into its own `Media\Kit<Name>` folder;
`texture_pack.py ship` then packs it like the other looks.

## Forever client tables

`Tools\build_quest_list.py` reads the client's own tables from `Tools\cache`. It prefers a
Forever export (`<Table>_1.60.1.69913.csv`, made with the open-source **wow.export** from the
local install, semicolon separated) and falls back per table to the Classic Era export from
wago.tools (`<Table>_1.15.9.69722.csv`); the build log says which build served each table.
With `TaxiPath`, `TaxiPathNode`, `Map` and `AreaTable` exported, the data gains Forever's
flight links, every ship and zeppelin route straight from the path table (Stormwind Harbour,
the Southshore stop, Steamwheedle Port to Powderfuse Port, the Zephras Isle crossings), and
the new instances by name. Still worth exporting: `TaxiNodes` (names and factions of the
new flight points, placed from path geometry until then), `AreaTrigger` (entrances of the
new dungeons), `UiMap` and `UiMapAssignment` (Forever's map bounds for the fallback
positions), `AreaPOI`, `CreatureDisplayInfo` and `CreatureDisplayInfoExtra` (race and gender
of the new NPCs for Voice Over).

## Writing a module

Create `Modules/YourModule.lua`, add it to `MelloUI.toc`, and register it:

```lua
local ADDON_NAME, ns = ...
local MelloUI = ns.MelloUI

local M = MelloUI:RegisterModule("YourModule", {
    title = "Your Module",
    desc = "What it does.",
    enabledByDefault = true,
    defaults = { someToggle = true, someValue = 0.5 },
    options = {
        { type = "header", name = "Section" },
        { type = "toggle", key = "someToggle", name = "Some toggle", desc = "Tooltip" },
        { type = "slider", key = "someValue", name = "Some value", min = 0, max = 1, step = 0.05, percent = true },
        { type = "dropdown", key = "mode", name = "Mode", values = { { value = "a", label = "A" }, { value = "b", label = "B" } } },
    },
})

function M:OnInit(db) end                       -- once, after saved variables load
function M:OnEnable(db) end                     -- when switched on (and at login if enabled)
function M:OnDisable(db) end                    -- when switched off
function M:OnSettingChanged(key, value, db) end -- when an option changes
```

Settings are stored per module in the `MelloUIDB` saved variable (account wide).

What the module is, is said in the same call, never in a hand list (the header of
`Core/Core.lua` has every field): `icon` and `flavour` for its page header, `role` for what the
installer's setups do with it ("core", "look", "feature", "adds" or "replaces"), for a
feature folded under UI Modifications `tweak = { label, desc, order }` (its switch, `qol_<Name>`),
and for a window the reskin dresses `window = { label, desc, tab = "Windows" | "HUD", ... }`
(`docs/WINDOW-RULES.md`, section 6). Where its options show in the settings window is one line
each in `Core/ConfigLayout.lua`, `R(page, tab, section, "YourModule.someToggle")`: that file
holds the side list, the pages and every option's one place, so a new option is its schema
entry here and its line there (one with no line lands at the end of its module's page, under
Advanced, and the checks name it).

**A window and the pad** (2.1.49; `Core/Gamepad.lua`, docs/plans/gamepad.md). In the game's
Gamepad UI the D-pad, A and B drive MelloUI's own windows through `MelloUI.Gamepad`, never the
game's pad code. A window made with `Kit:OwnWindow` has it already. A window of its own calls
`MelloUI.Gamepad.Window(frame, { back = fn, first = fn })`, a list or flyout over a window
`MelloUI.Gamepad.Popup(frame, { back = fn })`; `MelloUI.Gamepad.Skip(frame)` keeps a drag strip
or a click catcher out of the stops, `MelloUI.Gamepad.Focusable(frame)` makes a frame of ours
with its own click one. A part that decided something by the mode at its start listens to the
bus's `gamepad` (on / off).

**Frames other addons draw on** (2.1.103; `Core/PublicAPI.lua`, `API.md`, docs/plans/public-api.md).
Other addons reach MelloUI's own frames through `MelloUI_API`, never by a bridge per addon. A module
that makes frames standing in for the game's (action buttons, unit frames, group frames) registers
them once with `MelloUI.PublicAPI.Source(kind, owner, fn)`: `"actions"` (`fn(add)`, `add(button)`),
`"units"` (`fn(unit) -> frame`), `"groups"` (`fn(add)`, `add(frame, kind)`), `"standin"`
(`fn(gameGlobalName) -> frame`), and tells the bus when they are built again (the API's callbacks
follow `ownbars`, `units` and `groupframes`). The suite's f124/publicapi fails on a file that makes a
named secure action or unit button, or a group header, without a source, unless it is listed there
with the reason other addons have nothing to draw on it.

## Notes on the Forever client

- Interface version is `16001` (1.60.1). The addon directory is `_forever_`.
- `WOW_PROJECT_ID` reports mainline; there is no runtime flag for Forever. Use the TOC
  interface number or feature probes instead.
- The retail *secret values* system is active. Never compare or format values coming from
  cast or unit APIs in combat without checking `issecretvalue`. Dark Mode avoids this by
  only touching textures.
- `C_Map.GetMapPosFromWorldPos(continent, worldPos)` answers with the *continent* map and a
  position on it, not the zone; the override form returned only an x here. To find the zone
  ask `C_Map.GetMapInfoAtPosition(continentMap, x, y)` and project with
  `C_Map.GetMapRectOnMap(zoneMap, continentMap)`. Quest List and Route both do this.
- Mask textures do not apply to `Line` textures; clip lines yourself.
- New files listed in the TOC (Lua, XML, data) need a full client restart; edits to existing
  files only need a `/reload`.
- Saved variables are saved and loaded as usual, but can arrive a few seconds after
  `PLAYER_LOGIN`: Core and Route keep checking for them for a while and adopt them when they
  come. The old Macro Backup is gone (0.25.0): `Core\Backup.lua` only frees the macros it left.
- Some maps have no continent above them (Zephras Isle, UiMap 2521, sits right under the world
  map): `C_Map` gives no continent for them, so Route's `ContinentOf` takes such a map as its own
  continent. A map kind or parent that reads secret gives no continent.
