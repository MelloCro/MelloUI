# Changelog

## 2.1.129

- Fixed: a route to the other continent could miss the quickest way when it took more than one boat (Stormwind to Theramore went by Booty Bay and Ratchet, not by Auberdine and Menethil Harbor). Boats are also priced for the way they sail, staying aboard past a harbour (Menethil Harbor to Auberdine by Southshore) counts one wait, not two, and a path learned on a pier no longer cuts its dock off from the roads.
- Fixed: a route could lead you through a wall or a cliff beside a dock or a flight master. The way to Stormwind's Park went by the harbour, which has no way up to it; Booty Bay, Freewind Post, Flame Crest, Morgan's Vigil, Kargath and others had the same fault. A spot cut off from the roads (a ledge, a nook between roots) is now led to from the nearest road.
- Fixed: a route in Ironforge could run through walls and the Great Forge's pit. When the game named your destination on Dun Morogh's or the continent's map, the way was looked for on the mountain above the city. A place in Ironforge now always counts as on its streets, and paths learned there that were kept as the mountain's are left out.
- Fixed: a route to the other continent could fill its loading bar again and again without ever showing (Nijel's Point to the Scarlet Monastery), most of all once you had learned many paths of your own. Such long routes are now found, also to a dungeon's door the roads do not reach; and when there really is no way, it is looked for again quietly every half minute. A search begun out at sea no longer keeps later routes to the other continent from being found.
- Fixed: a route could go from Stonesplinter Valley to the Maker's Terrace through the troggs' cave, which has no way there: Uldaman's tunnels run right under it, and paths you learned in both were joined. The two are now kept apart, and a route to Uldaman's door goes in by the Maker's Terrace, not by the cave above it.
- Fixed: the light that runs along a new route as it draws in could stay stuck on the map when the route went away before it finished (a quest abandoned at that moment).
- Fixed: zoomed in on the map, the Gilded Line and Waymarks trails could lose their lines and show only their round joints. The trail is now drawn only where the map shows it (and a little round it), on MelloUI's map and the game's alike.
- Fixed: a flight the route had learned by flying it (Auberdine to Astranaar, say) was drawn and followed as a road. It is now drawn as a flight, the arrow points to its flight master, and a flight once flown is priced by how long it took rather than as a straight line.
- New: while a route is being worked out, the open map (the game's or MelloUI's) shows "Calculating route..." at its top.
- Fixed: when a route was worked out again for a new destination, or after you left it, the old route's lines stayed on the screen until the new one was found. They now go as soon as the new search starts.
- Fixed: Route could hitch for a tenth of a second when a route was worked out, most of all when another addon kept setting new map pins (a book finder, a guide). A search now takes at most about 2 ms of a frame (was 3, and parts of it ran past that): the first search after logging in no longer indexes the whole map in one frame, and the wall checks next to you and the walk grid's search hand the frame back as they go. A pin set again on the same spot no longer starts a new search.
- The first route after a login or /reload is ready sooner, most of all with many learned paths: they took longer to put in than all the built-in roads together. New option Pre-load Routing (off by default; Route > Learning): the roads get ready in the background a few seconds after you log in or /reload, for 30 MB more memory up front, but 6-10 seconds faster loading on the first route you try, even one from the Services bar or an objective before you open the map.
- New: Pathfinding 2.0 Beta (off by default; Route > Beta). When the way goes through a flight master or a boat, the World Marker leads you to it first instead of to the end, and shows which step you are on (1/3 · Flight master: Stormwind). In the air it already points on past the landing; the last step leads to your destination.
- Pathfinding 2.0 Beta: routes count on the fastest way you travel on the ground, a mount or a speed form (Travel Form, Ghost Wolf, the Cheetah's aspect; a talent such as Feline Swiftness once you have used it), so a flight master is only taken when it saves time. Walking far without it out of a fight, you get a gentle reminder now and then.
- Pathfinding 2.0 Beta: a destination nothing reaches (out at sea, walled in) gives up far sooner, in a few frames where it took most of a second. /route stats lists the last searches' work.
- Pathfinding 2.0 Beta: Time The Boats. Where the map knows a boat's times, a route counts the wait for the next boat you can catch (Boat Margin: how early you must be at the dock), so a boat about to arrive can beat a flight, and a flight that catches an earlier boat can beat walking to the dock.
- Pathfinding 2.0 Beta: Avoid Monsters (Off, A little, A lot). With Questie installed, routes keep clear of camps of creatures at your level or above (how far below you still counts is a setting; elites count double).
- Pathfinding 2.0 Beta: swimming is priced at your swim speed (a mount does not swim; a druid's Aquatic Form swims faster). The Mount Up reminder has its own switch and how often it may speak.
- Pathfinding 2.0 Beta: searches look at about a third fewer places (landmarks: the price from a few far-apart spots to every part of each continent, worked out ahead, tell the search which way the walls and flight masters lie). The paths you learn are kept lean: where the built-in paths already go, no new path is learned, and what was learned there is thinned when saved.
- Pathfinding 2.0 Beta: the way to another player. Right-click a group member's or guild member's dot on the map (or a name on the map's Guild page) and pick Navigate, or type /route player Name (/route target for the one you have targeted). The way follows them as they move, worked out again once they have gone far enough to change it; if their place stops coming in (they left the group, went into a dungeon), it leads to where they were last seen until they show up again. Guild members are found while they share their place through MelloUI, GuildMap or OneForAll.
- Pathfinding 2.0 Beta: Hearthstone, and Mage Teleports. A route may begin with your Hearthstone, Astral Recall, a mage's Teleport or a druid's Teleport: Moonglade when that is quicker by a minute and a half or more, and the spell is ready or nearly so. Where you are bound is learned when you set it at an innkeeper or the first time you use your Hearthstone; a capital is known by its name. /route shows where you are bound and the jumps a route could take now. Mage Teleports has a switch of its own, there once a mage has learned one: only the Teleports you know are used, and only with a Rune of Teleportation in your bags.
- Pathfinding 2.0 Beta: Avoid Enemy Towns. Routes go round the other faction's towns and their guards (each of their flight masters marks a town, a capital a wider ring), unless the town is where you are going or the way round is far longer.
- Pathfinding 2.0 Beta: ledges. A path you learn by jumping or falling down a cliff is learned one way only, down: a route no longer sends you up a drop you can only come down.
- Pathfinding 2.0 Beta: Share My Route With My Group (on by default). Group members with MelloUI see where you are heading, and you see theirs; the group leader's new destination is offered in chat (Go there too). The game's menu on a player (their portrait, their name in chat, your target) gets Navigate, Meet Halfway and Go Where They Are Going. Meet Halfway prices every flight master near both of you, and the spot between, from both your places, picks the one where whoever gets there later arrives soonest, and tells them.
- Pathfinding 2.0 Beta: Share My Position With Friends (off by default). A friend with MelloUI can pick Navigate on you (or type /route player Name) and is led to you while you have this on; only friends on your friend list, only while they ask, never from inside a dungeon.
- Pathfinding 2.0 Beta: /route quests. Your tracked quests that are not yet done, in the quickest order to walk through them, one stop after another; a stop whose quest is done meanwhile is skipped.
- Pathfinding 2.0 Beta: stops of your own. Ctrl-Shift-click on MelloUI's map, or type /route add 45.2 63.8 (a zone's name first for another zone), as often as you like; /route go leads you through them in the order you added them, /route go best in the quickest order. /route stops lists them, /route stops clear forgets them. Your stops show as numbered marks on MelloUI's map and the game's world map; right-click one to take it out.
- Pathfinding 2.0 Beta: Route Planner, a new button on the rail beside MelloUI's map. It shows where you are going (Clear, Add To Stops, Next Stop on a trip); your stops (a click shows one on the map, a right click starts from it, moves it or removes it; Go, Quickest Order, Clear); your tracked quests, done in the quickest order with one click; where your group members are heading (a click goes there too, a right click meets them halfway); and the last places you were routed to (a click goes there again, a right click adds it to your stops).
- Pathfinding 2.0 Beta: Repair On The Way (on by default). When a piece of your gear is at or below When Gear Is Below (25%), the way goes past the nearest repair first, if that adds at most a quarter of the way (one to four minutes; up to ten with broken gear). Once you have repaired, that stop is passed. In the Route Planner, Nearest has a button for each of MelloUI's Services (repair, mailbox, innkeeper, flight master, bank, auction house, class trainer, food and drink): a click goes to the nearest one, a right click adds it to your stops.
- Pathfinding 2.0 Beta: Find New Flight Masters On The Way (on by default). A flight master on your side you have not found yet, close to your way, is a stop on it when that adds a minute and a half or less (or a fifth of the way, at most three minutes). Which ones you have is known once a flight master's map has shown them. The Route Planner lists the nearest ones you have not found.
- Pathfinding 2.0 Beta: /route quests (and the Route Planner's Quests) now also takes every quest in your log that is ready to hand in, to its turn-in, and with Pick-Ups Nearby on, the quests you could pick up near you and your other stops (Questie's data; at most six quest givers, no more than two levels above you). One NPC's quests are one stop, passed once they are handed in or taken.
- Pathfinding 2.0 Beta: saved routes. In the Route Planner, give your stops a name and Save As Route; a saved route is led with a click, or loaded into your stops, and can go round (the first stop again after the last, for a gathering loop) or be shared with your group (they get a Save it link in chat). Go Round under your stops does the same for the stops as they are.
- Pathfinding 2.0 Beta: Show Your Party After Joining (on by default). For a minute after you join a group, an arrow round your character points to each party member, with their name in their class's colour and how far off they are. Face them and the arrow becomes a circle in their class's colour where they stand, as the World Marker does. /route party shows them again. Both follow the camera. For that, a map pin of its own is up for the minute when you follow no quest or pin.
- Pathfinding 2.0 Beta: following a group member is smoother: the World Marker and the arrival keep up with them four times a second, and close by the way is worked out again sooner. A guild member's or a friend's place, which comes every few seconds, is carried on along the way they were going in between. Someone coming your way no longer has the way worked out again at every step.

## 2.1.128

- New: Route > Flight Window (off). While you fly, a small window shows where you are going, the time left, the next stop and your gryphon (a wyvern for the Horde) on its way from the start to the landing. A button lands you at the next stop on the way. Drag it anywhere, or size it in Edit Layout.
- New: the Repair button under the minimap is now a Services group. It has the nearest repair and, when your professions need one, Crafting: the nearest anvil, forge, cooking fire or moonwell, each with its distance. A click routes you there. Without such a profession, a click on it still goes straight to the nearest repair. /services anvil, forge, cooking fire and moonwell work too.
- New: the Trainers group also finds the nearest pet trainer for hunters, demon trainer for warlocks and portal trainer for mages.
- New: Block Duels (Quality of Life > Automation > Duels, off). Duel challenges are declined at once and chat says who sent them. Allow From Guild and Allow From Communities let those through.
- New: Faster Auto Loot (Quality of Life > Automation > Loot, off). With auto loot, everything is taken the moment the loot opens.
- New: Screen Effects (Quality of Life > Graphics > World, a new tab; all off). Set the weather density, how far the camera zooms out, the view and terrain distance, grass distance and density, and spell particles, several past what the game's own menus allow. Turning one off puts your own setting back. A change takes effect at the next /reload, which MelloUI asks for.
- New: No Drunken Haze (Screen Effects). Turns off the haze when you are drunk, and with it the game's screen glow.
- New: Game Popups (Quality of Life > On screen). Hide the game's yellow popups about unspent talent points and about items in your bags you can open.
- Chat: new slider Chat History (Minimal Chat View). Up to 1000 lines of each tab come back after a /reload or logging in again, instead of 150.
- Fixed: Quest XP's yellow no longer disappears on the experience bar when your rested XP reaches past it. The shorter of the two shows in front.
- Quest XP's yellow wears the same Bar Texture as the experience bar.
- Fixed: on the minimap, the route and MelloUI's marks could be drawn at the wrong scale in some places and at some zoom levels, so they slid off their places as you moved or zoomed. They now use the game's own minimap range.
- Fixed: on the map, town service marks and guild member dots that gather into one jumped from place to place as you zoomed, worst in Stormwind. Zooming in now only adds marks, and the ones already there stay where they are.
- Fixed: with Questie 12.21, its icons could slide across MelloUI's map as you zoomed if Questie refreshed them while the map was open.
- Fixed: in party and raid frames, the health bar of someone who died or went offline stayed grey after they came back. It gets its colour back at once now.
- Fixed: the Personal Display's bars could stay grey and folded after you came back to life.
- Fixed: bars showed no fill, only their dark background, when the Bar Texture you picked came from an addon that is no longer installed. They use MelloUI's Flat texture then; your pick is kept and comes back with the addon.
- Fixed: the Personal Display's bars moved away from where you put them, most of all after changing character, and jumped when Edit Layout opened. Each character's profile now keeps its own place and camera zoom. You may need to place some bars once more.
- Fixed: an error in the party frames ("attempt to compare local 'on'") that could leave the game's own party frames showing.

## 2.1.127

- Fixed: with the Summons widget on, a warlock's summon could come up with no Accept button anywhere, for example while the Widget Column was faded out. The game's own summon box now stays whenever MelloUI's row can't be seen, and resurrect offers and the corpse box work the same way (thanks to ChaosieKinder).
- French: the Book's quest log is translated, and so are Oldschool's NPC scroll, quest, vendor and loot roll texts, Nearest Quest First's tooltip and Combat Text's preview. In Oldschool's quest animations the French objective and its count no longer sit too close together (thanks to woofix).

## 2.1.126

- New: GuildMap and OneForAll work with MelloUI (Addons > Compatibility). Your guild members show on MelloUI's map as dots in their class colour, each member once even with both addons. Pointing at one says which addon told us where they are; a right click whispers or invites. Map Layers > People and more > Guild members shows or hides them all. You don't need either addon yourself: without it, MelloUI hears the positions its users send to the guild directly.
- New: Map > Guild Members. Your guild's MelloUI players can share their places with each other too, no other addon needed (Share My Position With My Guild, off until you switch it on; off, nothing of yours goes out). Offline members stay on the map, faded, where they were last seen, for 7 days or as long as you set, and the guild's MelloUI players pass these places on to each other. Someone who logged out in another zone than that, after a hearthstone out of a dungeon say, shows in the middle of the zone they logged out in. Dot Size sets how big the dots are, and Bigger When Zoomed Out grows them as you zoom the map out.
- New: a Guild button on the map's sidebar, under the dungeon door. It lists your whole guild, online members first, then by when each was last on; click a name and the map goes to that player. Guild members standing close together on the map gather into one dot with a count: point at it to see who is there, click it to zoom in until they part, right-click to whisper or invite any of them.
- Map Layers: a gear next to Guild members' switch opens a small menu to show or hide offline members, share your position and grow the dots as you zoom out.
- Map Layers tidied: the HandyNotes vendors have one Vendors switch, with each kind ticked in its gear. The estimated boats and the boat-time sharing are in the gear of Boats, zeppelins and portals. Zone and area names, caves and the painted map have a Map group of their own. Other addons' pins has a gear with a tick for each addon that puts pins on the map and has no rows of its own (GatherMate2, RareScanner, TomTom and the like; HandyNotes, Questie, GuildMap and OneForAll keep their own).
- Fixed: with Questie 12.21, its quest givers, turn-ins and other icons were missing from MelloUI's map. They show again, with their tooltips. Older versions of Questie work as before.
- Fixed: the resting "zzz" on your player frame could show as a grid of tiny dots, with Reduce Motion on or after the frame was hidden. Under Reduce Motion it now shows one still "zzz".
- Fixed: on non-English game clients, Services could not find your class trainer (thanks to woofix).

## 2.1.125

- French: the bank's Deposit and Take Out buttons read better, and Discard's messages, its question and its tooltip and the /sfx sound messages are translated (thanks to woofix).

## 2.1.124

- Fixed: the Profession Cooldowns widget could throw "C_Timer.After duration is too large" errors over and over with a Salt Shaker in your bags, mostly after a computer restart.
- Restock: Forever's own potions, elixirs, scrolls, food and drink (Minor Arcane Elixir, for one) now show under their kind in the Restock List when you carry one, so you can add them.
- Dungeon Call works with a controller: a new key binding, "Dungeon Call: answer the newest call" (Key Bindings > AddOns, or your controller addon), and /mellocall open the newest call's card, where the controller picks your role and joins.
- Fixed: with a controller, actions could get blocked at vendors for the rest of the session when your bag slots sit under the bags (Hide the Bag Bar). If it still happens, /mellobug now names what caused it.

## 2.1.123

- New: Route > Own Trail Colour. Draw the route's trail (the beads' middle, the line or the dashes) in a colour you pick instead of red or gold, for when it is hard to see, with colour blindness too.
- Fixed: with the AddOns Group off, other addons' minimap buttons sat inside MelloUI's minimap, often on top of one another. They stand on its edge again and follow it when you change its Width, Height or shape.
- Quest XP: the rested part of the experience bar now shows on top of the yellow, so you can see both where they overlap.
- Painted map: towns and cities such as Stormwind stay drawn for three more zoom levels as you zoom out.
- Fixed: an item in the Loot Roll Window could show up without its icon.
- Fixed: MelloUI's tooltips could run off the edge of the screen.
- French: more of the configurator is translated (Mail, Discard, Combat Text, Widgets, Quality of Life and the bank's categories).

## 2.1.122

- Fixed: Loot Sparkles stopped the game's Self Highlight (the circle and outline around your character) from showing. While Self Highlight is on, Loot Sparkles leaves the game's outline alone, so the quest item sparkle waits.

## 2.1.121

- Fixed (Oldschool): with Parchment off, the frame around Questie's tracker was wider than the tracker, with a see-through strip on the left. It lines up with the minimap again.

## 2.1.120

- Fixed: the bank's Deposit and Take Out buttons were missing if you use the game's own bags instead of MelloUI's bag window. They show up in the bank and the guild bank for everyone now. If you don't want them, turn off Deposit By Kind (Windows, with the bank picked).

## 2.1.119

- Fixed: with the Legacy talent Reagent Economy, rogues couldn't make poisons in the Character Book (Create was greyed out). Create works again, and Create Several's count and second Create button are there too.
- Fixed: Create Several didn't show up in the game's own professions window for poisons made with Reagent Economy.

## 2.1.118

- Fixed: a rogue's Poisons was still missing from the Character Book's Professions if you also had two professions plus Cooking, Fishing and First Aid. Poisons now has its own green ribbon at the bottom of the book.

## 2.1.117

- This is part 2 of 3 of the Oldschool look's big update. Part 1 was 2.1.116 (the book); part 3 is still to come.
- New (Oldschool): NPC Talk Scroll. Walk up to an NPC and a small tag by them shows the key that starts the talk, if you have the game's Interact Key on (a right click or A on a controller starts it too). Their words, your answers, quests and rewards then open on a scroll beside them instead of the game's windows, and it rolls up when you walk away or say farewell.
- NPC Talk Scroll: number keys pick a line, a quest you take or hand in gets a wax seal, and the scroll is paper or dark stone with the chat bubbles' Parchment. Its switch and options are under Oldschool > Painted Skins, its motion on the Animations page.
- NPC Talk Scroll: a vendor's shop is on the scroll too. Click a ware to buy it, Shift-click to pick how many, repair everything with one line, and sell from your bags like always. A line opens the game's shop window when you need buy back or single repairs. Trainers, flight masters and the like still open their own windows.
- Oldschool tooltips are calmer and easier to read: no more banner, plate or iron frame. They're plain paper (with the Parchment background) or dark stone with a thin worn edge. The item's or spell's icon sits at the top left with the name beside it, in its quality colour, over a thin line. Each kind of line has its own size and colour made for the paper or the stone (requirements you don't meet in red, Use and Equip effects in green, flavour text in the book's italics), with even spacing between groups. Creatures show their level under the name, players their class icon, and the health bar is slim with no number on it.
- Tooltips: the lines that tell you what a click, drag or key does ("Click: ...", "Right-click: not now", "Shift-click: ...") are in italics now, so the actual information stands out. That's every MelloUI tooltip: reminders, the map's pins, the Quest List, the Quest Tracker, the bags, the Book's pages and the rest. Fonts without an italic style keep them upright.
- Oldschool: the chat now sits in the Character Book's frame, with its tabs on a stone band down the left as before and its round buttons along the bottom.
- Oldschool: the Quest Tracker (MelloUI's and Questie's) sits in the Book's frame, with its title on the Book's plate.
- Oldschool: a new "Book" action bar backdrop (the Book's iron rail with brass corners on its stone). It's the new default for the bars, the micro menu and the bag bar. A backdrop you already picked stays as it is.
- Oldschool: the minimap has a new "Book frame" (an iron rail with brass corners, the Services buttons on a rail under it). It's the new default Square Border; the Chart frame is still there to pick.
- Oldschool: the loot window and Loot Rolls have a new painted look: an iron frame with a crimson banner on parchment, item names in their quality colour, and painted Need, Greed and Pass buttons. Loot Rolls has a close button now: it clears the rolls that are over or that you've answered, and a roll still waiting for you stays.
- Oldschool: the trade window wears the Book's look: a red Trade banner, portrait rings with name plates, parchment item lists with the Book's slots, and a gold glow around the side that has accepted.
- Oldschool: the game's popups and MelloUI's own windows (your questions, Restock, the copy window, Fight History, the installer, Keybind Mode) sit in the Book's frame, with the main answer on a crimson plate. The world refresh notice, the play time alert and the Battle.net toast are on the Book's parchment too.
- Oldschool: the bank, the auction house, the merchant, the mailbox, the calendar and the Level Up window wear the Book's look. The calendar shows big dates on a parchment grid, and the mail's To and Subject boxes are the Book's own.
- Oldschool: your buffs and debuffs are round brass rings, the new default Aura Border, with the type colour on the ring.
- Oldschool: zone text is the Book's serif with the zone name in gold, the subzone in ivory and brass flourishes beside the PvP line. The breath and fatigue timers sit on a painted plate.
- Oldschool: the cast bars, the stopwatch, the damage meter and the small widget rows (Threat among them) are painted in the Book's style, and so are Edit Layout's dock and its settings box.
- Oldschool: the durability figure is an iron knight on a dark plaque, gold where a piece is worn and red where it's broken. The talking head window and the battleground parts (the capture bar, the scores at the top, an encounter's power bar and the queue eye) wear the Book's look too.
- Oldschool: quest accepted and complete, Level Up and the Gains lines show on the Book's banners.
- Oldschool: item quality in the Backpack and on the Book's character page is a soft light from behind the slot's brass frame, with lit corners, instead of a flat coloured square. Common and empty slots stay plain.
- Oldschool: the Quest XP stretch on the experience bar is amber glass.
- New: Dungeon Call reminder. A call you haven't answered stays above the chat until the group fills or the call ends, the oldest nearest the chat and three at most. Click it to open the call, right-click to put it away. It stays still and quiet after it arrives, stays over a faded chat, and comes back after a reload while the call lasts. Move it in Edit Layout.
- Fixed: MelloUI's own text fonts now show. The Oldschool tooltip, the NPC Talk Scroll, the chat bubbles and the Book's italic lines could stay in your picked font instead of their own (the quest text on the scroll was never in italics).
- Fixed (controller): setting your first map pin of a session with the map open could lead to blocked actions later on. Your route and the pin on MelloUI's map still show right away; the game's own pin and its arrow follow as soon as you close the map.
- Fixed: clicking a quest in Questie's tracker opened MelloUI's map and the game's map together. It opens the quest in the Book's Quest Log again.
- Fixed: Questie's tracker had no scroll bar when its list was longer than the panel. The wheel, the arrows, the track and the knob all work.
- Fixed: Use on a worn item in the Character Book, and a pet spell's Auto-cast choice, did nothing when clicked.
- Fixed: a rogue's Poisons had no ribbon in the Character Book's Professions.
- Fixed: Dungeon Call's class colours.

## 2.1.116

- New: Dungeon Call (on by default). List yourself in the Group Finder for a dungeon and other MelloUI players who fit it get a small call near the top of their screen: their level is in the dungeon's range, they are not in a group, and their class can take a role you still need. A click shows the call; they pick a role and join.
- Dungeon Call: the caller gets one list of everyone who joined, with their role, class and level and an Invite button each. Call Again sends the call once more after two minutes; End Call stops it.
- Dungeon Call: a new button on the Services bar under the minimap switches it off and on, and its picture shows which. Its settings are in Quality of Life > On screen, its motion on the Animations page.
- New: Quest XP on the experience bar (on by default). The XP your finished quests would give you when turned in shows in yellow past the bar's fill, up to the end of your current level. Pointing at the bar lists those quests with their XP. Its switch is under Action Bars > XP & Rep.
- New (Oldschool): the Character window is a book now (on by default). Your gear and stats sit on one painted page, with each piece's durability and Enchant Mark on its slot, and your average item level and durability with your stats; Titles and Equipment Sets open as pages of their own in the stats' place. The game's Character key and button open it; the bookmarks along its top open the other windows. Switch it off in Windows > MelloUI Character Book.
- Character book: open Equipment Sets and each gear slot gets an arrow. Click it, or hold Alt over a slot, to swap in another piece from your bags, put the worn one in your bags, or leave that slot out of the set you're saving, the same as on the game's own window.
- Character book: right-click a trinket or any worn item to use it in a fight too. In a fight the book opens and closes with its key, its close button, Escape and the Character button as always, but it can't be dragged until the fight ends.
- Character book: an enchant, an armor kit or anything else that asks for an item opens the book instead of the game's window, shades the pieces it can't go on, and picks a piece of your gear right in the book.
- Character book: Reputation is a page of the book now. Its ribbon or the game's Reputation key opens it: your reputations on the left, the one you pick on the right with At War, Move to Inactive and Show as Experience Bar. The ribbons and keys turn pages in a fight too.
- Character book: Skills is a page too. Your skills on the left with their rank always on the bar, the one you pick on the right, and for a weapon skill your chance to hit and crit against an enemy of your level and a raid boss, with glancing blows.
- Character book: PvP is a page too. Its ribbon or the game's PvP key opens it: your rank and rank points on the game's own dial and when the season ends, and on the right the weekly cap, your total progress and the rewards at your next rank with where to buy them.
- Character book: Currency is a page too. Its ribbon or the game's Currency key opens it: your currencies on the left with their amounts, the one you pick on the right with its weekly and total caps. Show on Backpack puts it on the foot of MelloUI's bag window, or the game's backpack, at once.
- Character book: Statistics is a page too. Its ribbon opens it: the categories on the left, and on the right the one you pick with everything under it. Money statistics show in gold, silver and copper, where the game's own tab only showed "--".
- Character book: on the Reputation, Skills, PvP, Currency and Statistics pages, the name you pick (a faction, a skill, your rank's title, a currency, a category) is carved into the parchment, like the Spellbook's page names.
- New (Oldschool): the Spellbook is a book too, switched with the Character book. General spells stay on the left page, and the right page shows the line you pick with the ribbons down the side (your class's lines and your pet's). Each page turns on its own with its arrows or the mouse wheel, and shows its page number when it has more than one page. Each page's name is carved into its parchment, your class's own lines included.
- Spellbook: click a spell to cast it or drag it to your bars, in a fight too, and the pages turn in a fight. Search finds spells by name and shows them on the right page. The cog next to the search holds the game's options: Hide Passives, Group Similar Spells on Flyouts and Show All Spell Ranks, the last for every class (the game leaves it out for warriors and rogues). Right-click a pet spell for autocast.
- Spellbook: a spell group like your portals opens its spells in a row next to it. Pick one to cast it.
- New (Oldschool): Talents open in the book too, next to the Spellbook. The left page sums up your three trees with their points, and the right page shows the tree you pick with each talent's rank and the arrows between them. Click a talent to learn a rank, right-click to take back one you haven't applied yet, then Apply Changes or Undo. With dual spec, the Primary and Secondary tabs show each spec and Activate switches to the one you're looking at. Search lights up the talents that match.
- New (Oldschool): Professions open in the book too. The Overview has your two professions on the left and Cooking, Fishing and First Aid on the right, each with its rank, its spells and Unlearn. Open a profession and its recipes are on the left page in the game's categories, favourites on top, with a coloured mark for how much skill each can still give and how many you can make. The right page is the workbench: the item, its reagents with how many you have, Track, and Create or Create All. The cog holds the game's filters and links the profession to chat, and search finds recipes by name or item level. A profession opens from the book in a fight too.
- Professions: with a controller, A picks a recipe, X creates it and Y makes it a favourite; LB and RB switch between the Overview and the open profession.
- New (Oldschool): the Quest Log opens in the book too. Your quests are on the left page under their zones, each with a coloured mark for how hard it is, a tick when it's tracked, and what's left to do under it. Pick one and the right page reads like a letter from whoever gave it: the story signed with their name and where they are, the task as a checklist with your progress, and the rewards. Show, Route, Share, Track and Abandon sit at the bottom, and search finds quests by name or objective.
- Quest Log: L and the Quest Log button open it, and clicking a quest in the Quest Tracker opens it at that quest; Show on Map still opens the map. The cog hides the objectives under each quest. With a controller, A opens a quest, X tracks it and Y follows it.
- Quest Log: the Quest List has its own ribbon in the book. The left page lists the quests you can still pick up, grouped as the Quest List groups them, with who gives each one; the plate at the top picks the group and the cog holds the Quest List's options. Pick a quest and the right page tells whether you can take it now, where it begins, who takes it back, its chain step by step and who else has it. Show, Route, Hide and Open (once it's in your log) sit at the bottom. With a controller, LB and RB switch between the two ribbons.
- Quest Log: Dungeon Info has its own ribbon in the book too. The left page lists the dungeons or raids, sorted by whether they fit your level, each with its picture, zone, levels and how many of its quests you can pick up; My Items lists the drops you starred. The right page has the dungeon's bosses with their best drops, the trash's drops and its quests, and a click on a boss opens his whole loot. Show, Route, Pick Up Quests, Story and Floor Plan sit at the bottom, and Dungeon Info's key, its button and the map's dungeon doors open this page while the book is on.
- New (Oldschool): the Legacy window opens in the book too. Reward Track shows your Legacy Points on a road with each reward where you earn it. Challenges has the categories on the left, with a dot on the ones with new challenges, and their challenges as cards on the right: click one to open it, track it or link it in chat. Trees sums up your three trees on the left and shows the one you pick on the right, with Apply Changes and Undo; Reset asks first. The search on the banner finds challenges. Until Legacy is unlocked its bookmark is greyed and says why. With a controller, LB and RB switch between the three.
- New (Oldschool): Guild is in the book too. The hall puts the message of the day, coming events and who's online next to your guild chat. The roster gives each member a page (rank, notes, whisper, invite, remove), Guild Info has Preferred Play and the guild news, and the guild's name on the banner switches to your other communities. The Guild key and button open it.
- New (Oldschool): the Group Finder is in the book. Create Listing, the Group Browser and the Who List each get a ribbon: pick a category and your dungeons on one side, see a group's leader, members, roles and bosses down on the other, and /who people with class, race and zone filters. The Group Finder key, the Who key, /who and the button open it. You type your group's description right on the page.
- New (Oldschool): Collections is in the book. Your mount, pet or toy stands on a big stage in a stone alcove, with the list on the right page and your favourites at the top of it. Appearances puts your gear slots around the stage like the Character page, shows the looks for the picked slot and dresses you in the one you pick. Mounts, Pets, Toy Box and Appearances each have a ribbon, the Collections keys and button open it, and toys still work in a fight.
- Books: turning to another page turns a real page. It lifts at the corner and lays over to the other side with the sound of a page, jumping past other bookmarks flips through up to three, and the ribbons inside a window and the pages of the Spellbook, Toy Box and Appearances turn the same way. Switch it off on the Animations page.
- New (Oldschool): tooltips match the books. With the Parchment background they're paper with the name on a plate, without it dark stone with the name on a red banner and a gem in its colour, in an iron frame either way. The text is in the books' own font and ink with room between the lines, Use and Equip lines sit under a rule, and the sell price shows its coins. The comparison tooltip's label gets its own tab, and the health bar sits in a trough at the bottom with the health written on it. Players and creatures get a card: their lines centred under the name, a player's guild, level and class, and race and faction each on one line, with the class emblem by the name. Lines and icons other addons add show on it too, and it stays sharp at any tooltip scale.
- New (Oldschool): MelloUI's bag window matches the books. A stone page in an iron frame with its name on a red banner, every item in a brass rim, each kind's name in light ink in the middle of its own plate, the kinds of a row spread across it with faint seams between them, the group plates centred, and Clean Up, Discard and the settings as round brass buttons. However many kinds and bags you have, it grows without seams. A special bag's slots get rims in its colour, and the Reagent Bag's tabs hang as ribbons down the side.
- New (Oldschool): the minimap matches the books too. It's square now and sits in a chart frame: the zone name on a parchment label, the clock in its own box, and the tracking, calendar, mail and zoom buttons on brass caps. The Services buttons sit on a rail under it that takes another row when there are more than nine. Turn off Parchment: Minimap for a stone frame instead. The other frames are still in Square Border, and Shape: Round brings the ring back. If you picked a shape or border before, you keep it.
- New (Oldschool): Dungeon Call matches the books. The call is a parchment bar with a little gate in its niche that opens as it arrives, and the call's window and your list of who joined are parchment under a gatehouse arch with red curtains, the roles in brass rings on little plates.
- New (Oldschool): chat bubbles match the books (on by default). A thin gold edge with a red ribbon hanging under it, paper with Parchment: Chat Bubbles and dark stone without, and the speaker's name on its own line at the top in their class colour, in party chat too. Where the game doesn't let addons touch its bubbles, its own show as before. Switch them off in Painted Skins.
- New (Oldschool): the map matches the books, with the book on. It's unrolled on a scroll between two wooden rollers in an iron frame, its name on a red banner, the search and the icon size slider under it, and the mouse hints on a parchment strip at its foot. The cog on the top roller opens Map layers on a scroll of its own beside the map, the groups on painted bands and a tick box on each layer. The quest log and the Quest List are in the book's Quest Log now, so the map keeps only its layers.
- Map: with HandyNotes: WoW Forever, its dungeon and raid entrances wear MelloUI's marks on MelloUI's map, show MelloUI's tooltip with the plugin's own notes, and open Dungeon Info when you click them. Where it marks a door, MelloUI's own mark of it steps aside, so every door has one mark; the doors only MelloUI marks, like Naxxramas and Dire Maul's other wings, stay.
- Map: area names start at the same zoom in every zone. Before, a big zone like Feralas or Tanaris named its areas well before a small one like Silithus did. Now they all show once you're zoomed in close, and not before.
- New (Oldschool): MelloUI's own controls match the books. Buttons are brass plates, tick boxes and text fields are the books' own, sliders sit in an iron frame with a brass knob and a - and a + that step the value, a dropdown is the books' dark chip in a brass frame and its list opens on dark stone with a gold tick on your choice, MelloUI's scroll bars (the configurator's page and side list, the chat, the Quest Tracker and more) are the books' thin iron groove with a brass knob, the little links on a settings page (like "Chat Size: 100%" under On Look) are ink words with a gold line under them instead of boxes, and the close button on every MelloUI window is small, round and red. The game's own controls and the Modern and Default looks stay as they were.
- Fonts: a font you change in the configurator shows at once on every text that uses it, also on parchment text, slider values, bar texts and unit frame texts.
- Fonts: MelloUI's hints (the muted lines that say what to do, or that a list is empty) are in italics where the font has an italic cut.
- Large text: with the text size sliders turned up, the configurator keeps its shape. The line under a page's title stays clear of the tabs, the version line in the corner no longer overlaps, and a name or a dropdown value that's a little too long is drawn a bit smaller instead of being cut off. It follows while you drag the slider.
- Oldschool unit frames: the two Frame Backdrop options are gone. The Frame Sets replaced the look they belonged to.
- Faster login: the stutter right after the loading screen is much shorter with MelloUI's group frames on, and Route's minimap layer no longer eats memory every second while you stand still.
- Controller: in the game's Gamepad UI the Character book and the Spellbook open over the game's own windows. The D-pad walks the page, LB and RB turn the Character book's pages, and B closes it. The book steps aside in a fight and comes back after. On the Character page A opens a slot's item list (or repairs, or takes an enchant), X shows your character up close, Y opens More (compare, bind to a bar, use, or pick the enchant to track), and the buttons you can press show under the book. On Reputation, Skills, Currency and Statistics the D-pad walks the list (A picks or folds a row), the right stick scrolls it, and Right goes over to the page's boxes. In the Spellbook A casts a spell (or opens a group like your portals, its spells walked with the D-pad), X puts a spell on your controller's bars the same way as an item from your bags, LB and RB pick the line, the D-pad off a page's outer edge turns that page, and Y on a pet spell switches its autocast. A on the cog opens the game's options, and X clears the search.
- Controller Forever: with it in use, Bind to Action Bar (from your bags, the Character book's More, or X in the Spellbook) opens Controller Forever's own setup window, since its buttons press what that window puts on them. Pick the button there, then the spell or item in its list. The book steps aside until the window closes.
- Fixed (controller, Controller Forever): a window of Controller Forever's opened over a MelloUI window, like its spell setup next to the Spellbook, could lose its buttons to the MelloUI window under it. It keeps them now until it closes.
- Fixed: flight masters showed twice on MelloUI's map again after HandyNotes: WoW Forever's latest update, its grey icon on top of MelloUI's. Only MelloUI's show while Flight masters is on in Map Layers.
- Fixed (Default skin): the role pictures (Role Picker, Dungeon Call) were cut off-centre, with bits of the other roles showing at their edges.
- Fixed: right-clicking a pet ability like Growl on MelloUI's action bars to switch its autocast was blocked by the game. It now goes through the game's own pet command.
- Fixed: selling items with a right-click at a vendor could be blocked by the game for a whole session. That session MelloUI had just switched on the game's Combined Bags option, which its bag window uses. It now only changes that option while the game loads or logs out. If the bag window is switched on while the option is off, it asks for a /reload.
- Fixed: the fold arrow on MelloUI's bag bar had the same problem with the game's own bag bar setting. The arrow still folds and opens the bar at once, and your choice is saved when you log out or /reload.
- Fixed: with the Parchment window background, the money in MelloUI's bag window turned light with an outline while the mouse was over it. It keeps its ink now.
- Fixed: on a fresh game start the chat could show "Error in module 'Chat' (OnEnable): FontString:SetText(): Font not set".
- Fixed (Oldschool): with the Parchment background, the heading and help line above a list in the configurator, like Bags > Kinds, were pale on the paper. They're dark ink now.
- French: Route's arrival and landing messages, Services' messages, the friendly nameplate settings and their preview, the chat's speak buttons and the last English lines of the configurator are translated (thanks to woofix).

## 2.1.115

- Controller, map: D-pad Right from the map now lands on the buttons beside the quest log first, the same way going left does, instead of jumping straight into the quest list.
- Controller, map: pressing the left stick on a quest icon routes to that quest, the same as A. Your own marker is placed only where there is no quest icon.
- Fixed (controller, map): the crosshair could start in the bottom-right corner instead of the middle of the map.
- Fixed (controller, map): with Questie, the icons of available and completed quests could not be selected with the crosshair. A routes to them now, and the crosshair shows their tooltip.

## 2.1.114

- Action Bars: a pet ability you keep on your own bars (Growl, Blood Pact and the like) shows the autocast sparkle, and a right-click switches its autocast on or off, the same as on the pet bar.
- Personal Display: new switch Follow Your Jump (Unit & Group Frames > Personal > Behaviour). Off, the bars and the Shield Column stay still when you jump.
- Reminders: what you pick is each character's own now: Which Buffs, Buffs By Name, Which Tracking, Track By Name and Which Enchants. A new character starts with empty lists instead of a copy of another character's, and loading a profile no longer changes them.
- Reminders: in Which Enchants, pointing at an enchant in a slot's list shows its tooltip, so you can see what it does before you pick it.
- Reminders: new switch Enchant Marks (on). On the character window, each gear slot an enchant goes on has a small cog: click it to pick that slot's enchant right there. A slot with a pick shows a tick while its enchant is on and a cross while it is missing.
- Fixed: pressing a pet key in combat could end in a blocked action from the pet bar, reported from a battleground.
- Fixed: with MelloUI's map on, clicking a quest in the Quest Tracker (MelloUI's or Questie's) could open the game's own map and quest log next to MelloUI's. Only MelloUI's map opens now.
- Fixed (controller): after closing the map, a stick could do nothing until it was let go once. The map now waits until the game has seen both sticks at rest before it takes them, and in its quest view both sticks stay the game's, so you can walk there.

## 2.1.113

- Fixed (controller): with Bank By Kind on, opening the bank in the controller UI could end in blocked actions afterwards, like a merchant or loot window whose buttons the game refused.

## 2.1.112

- Fixed: the target's and the focus's portrait was missing since 2.1.109, in the Modern and the Oldschool look.
- Unit Frames: the mirrored target and focus frames of 2.1.109 are switched off for now. Both frames are back on their 2.1.108 layout; the mirrored one returns once it shows the portrait in the game.

## 2.1.111

- Fixed (controller): after you picked the map on the Start wheel and closed it with B, a stick could do nothing until you let go of it once, and the next wheel ignored its first push. MelloUI's map no longer keeps the stick's return to its middle from the game.
- Controller, map: the crosshair answers at once. MelloUI's own dead zone and curve are gone, so it moves the way the game's own map cursor does, at the faster speed.
- Fixed (controller, map): the crosshair's lines flickered while it moved.
- Fixed (controller, map): icons, tooltips and quest areas flickered while the unseen mouse pointer lay over the map. The crosshair is the pointer until you move the mouse.
- Fixed (controller, map): gray bars stood beside the map when it was narrower than the game's map window, as with the quest log folded.
- Fixed (controller, quest log): after scrolling with the right stick the selection could jump to a button beside the quest log, and LB / RB could move onto the tabs.
- Fixed (controller, quest log): on a quest's page Down from Back goes to the quest's buttons, and Back has one highlight, as wide as its words.
- Fixed (controller): the A hint no longer covers a quest's Tracked box and is no longer cut off on Abandon.

## 2.1.110

- Bank: Deposit and Take Out each have a small arrow next to them. A click on it opens that button's list of kinds, so the list no longer hides behind a right-click. The right-click still works.
- Fixed (guild bank): Deposit Items and Take Out Items stood on the start of the tab's Remaining Daily Withdrawals line. They are at the top left of the guild bank now, level with the search box.

## 2.1.109

- Fixed (Offhand): with Offhand on two screens, a game window that had a saved place in MelloUI jumped between two places for as long as it was open, or opened partly off the screen. The game's own windows now stand where Offhand puts them while it spans two screens. The places MelloUI saved for them are kept for when Offhand is off.
- Bank: Deposit By Kind. The bank and the guild bank get two buttons. Deposit moves every stack of the kinds you ticked from your bags into the bank, Take Out moves its own ticked kinds back out. Right-click a button to pick its kinds: reagents, each type of trade goods (Cloth, Leather, Herb and the rest), gems and recipes, and the bag window's other kinds one step in. Deposit starts with the crafting materials ticked, Take Out with none. Its switch is on the Windows page with the bank picked.
- Unit Frames: the target and focus frames are now the exact mirror of the player frame in the Modern and Oldschool looks: the same frame from the other side, with the portrait, the bars and the name in the same places. Before, they followed the game's own target layout, which sits a little higher and is slightly smaller than the player's. The Default look keeps the game's own frames.

## 2.1.108

- Map: the open sea is drawn by its depths: lighter water over a shelf round every coast, darker the farther from land. The sea no longer ends in a box round each continent.
- Map: zoomed all the way out, a few clouds drift over the map and a bank of cloud lies along its edges. Both leave as you zoom in. Map Clouds switches them (the Map page), Animated Clouds their drift (the Animations page).
- Fixed: a game window with a saved place landed on top of a second open one. Mello's layout saves a place for the Character window, so it covered the trade window or the dressing room and you could not drag an item across. A saved place now gives way while it would cover another open window, and the game sets the two side by side.
- Restock: with the Legacy talent Reagent Economy your class reagents (Flash Powder, runes, symbols, seeds, ankhs and the like) are no longer counted or asked for. Their lines in the list say not needed.
- Professions: Create Several. A recipe that needs no reagents, such as a poison with the Legacy talent Reagent Economy, gets a count and a second Create button beside the game's Create, as the game offers no Create All for it. Its switch is on the Windows page with the professions window picked.
- Quest Tracker: Quest Kind shows a quest's kind after its name, as the game's quest log writes it: (Dungeon), (Elite), (Raid) or (PvP). Its switch is under Quest Tracker, Behaviour.
- Fixed (Oldschool): a nameplate's level badge that you moved or resized in the Nameplate Designer stayed pinned to the painted frame, and only its number slid out of place. It now moves and grows as you place it.

## 2.1.107

- Nameplates: Cast Timer shows the seconds left on a cast at the right end of the nameplate's cast bar. Off at first: switch it on for enemies, friendly NPCs or friendly players on their Cast bar tab.
- Controller: a Lua error from any addon no longer ends in blocked controller buttons. While the controller UI is on, MelloUI keeps errors out of the game's error window, says so in chat and lists them in /mellobug.
- Controller: when buttons do get blocked, /mellobug now says for each of the last key sets the game made whether it was still the game's own, so a report names what broke them.
- Map: the quest log shows a quest's kind after its name, as the game's own log does: (Dungeon), (Elite), (Raid) or (PvP).
- Map: Fog Of War works on the painted map. Places you haven't explored lie under dark, drifting fog, and the fog blows away from a place when you discover it. Animated Fog on the Animations page keeps it still.
- Map: area names. Inside a zone the map names its areas again, the places the game's exploration counts. One you haven't explored stands dimmer, and no name sits on a mark. Area names on the map's layers page switches them.
- Action Bars: an experience or reputation bar fitted to the action bars beside it is fitted by its frame's outer edges now, so the frame ends where the buttons end. Before, the bar alone was fitted and its frame stood out past the buttons.
- Mello's layout: a new arrangement. The unit frames stand in the top-left corner, your buffs and debuffs right above the action bars, and action bars 3 and 4 either side of the main bars. A new setup gets it; the layout you have stays until you fit Mello's layout again.
- Mello's layout fits more screens. Where it is drawn too wide for a screen, the layout and MelloUI's own bars now shrink together until they fit: 16:10 screens, 1920 x 1080 at larger UI scales and several smaller sizes that ended with overlapping parts before.
- Fixed: an error at quest progress lines in languages that number the words of those lines.
- Fixed: a saved or exported profile carried the controller bars' mark of the character it was made on.

## 2.1.106

- Reminders: Buffs By Name, under Quality of Life > Reminders. Type a buff, or an item that gives one such as a scroll, an elixir or food, and Your Buffs reminds you when it is missing. Every rank counts, an item is reminded while you carry one, and a click uses it.
- Reminders: a weapon's oil, sharpening stone or poison can be typed into Buffs By Name too. Pick the hand it goes on (main hand, off hand or both): Weapon Buffs then reminds you about that one on that hand, and a click puts it on the right weapon.
- Reminders: Your Buffs no longer asks for a buff that cannot go on with one you have. Only one plain intellect, stamina, spirit, strength or agility buff stays on at a time, whether from a scroll, an elixir or a class buff such as Arcane Intellect: with one on, the others of that stat are not asked.
- Reminders: Track By Name now says when a typed name is not a tracking your character knows.
- Fixed: an error when your target cast a spell with Oldschool's Frame Set on.

## 2.1.105

- Reminders: every reminder by your portrait now sits in one place, under Quality of Life > Reminders: Your Buffs, Which Buffs, Weapon Buffs, Well Fed, Bags Almost Full, Talent Points and Tracking (they were on the Widgets tab).
- Reminders: Track By Name adds any tracking you know by its name or spell ID for the Tracking reminder to watch.
- Reminders: Gear Enchants, off at first. In Which Enchants, set for each gear slot the enchant it should have (any enchant, or the one you pick), and a reminder shows when an item you wear is missing it.
- Reminders: Weapon Buffs (was Weapon Poisons & Oils) reminds you about a shaman's weapon imbues too (Rockbiter, Flametongue, Frostbrand and Windfury Weapon), as it does sharpening stones, weightstones, oils and poisons. A click casts it again.
- Fixed: Find Treasure was missing from Which Tracking. Trackings the game lists without a spell, and known ones it leaves out of its list, show there now.

## 2.1.104

- Map: the painted map draws narrow roads whole: the climb from Mulgore's north-west fields is there, and roads no longer break into dashes where they thin. The trails across the plateau west of Mulgore, the roads through Deadwind Pass and down to Karazhan, Stonetalon's road down to the Barrens, the path from Hearthglen in the Western Plaguelands, Stranglethorn's jungle trails, the Shimmering Flats' racetrack, Dun Morogh's roads across the snow and Silithus' road are drawn too, like roads. Zephras Isle floats in the sky: clouds round its cliffs, the rock beneath it and its shadow on the sea far below, with its pier, floating islets and airship towers drifting beside it, no square of sea round it anymore. Zooming in and out is smoother: the map keeps the detail it just showed ready, so it no longer blinks or loads again when you zoom back, and Zephras Isle no longer flickers. Swamp water (Dustwallow Marsh, Un'Goro Crater, the Swamp of Sorrows, the Wetlands, Desolace) is drawn dark, as the game draws it, instead of pale lines that looked like roads. Up close, town walls, fences and gates now show with the buildings, such as the walls round Powderfuse Port in Riverglades, and so do the docks of the boat between Steamwheedle Port and Powderfuse Port, Forever's other new piers along the Riverglades coast, Forever's own walls, tents, walkways, watchtower and the bridge of the hex-tower town in Riverglades, and the camps and small buildings all over the map: tents, huts, ogre mounds, tauren windbreaks, windmills, farmhouses, flight master roosts, battlements, ruins, shipwrecks and the thorn walls round Razorfen, each in its own shape.
- Map: hold Shift over a quest objective's mark for the quest's details (its level, the dungeon it is in, who takes it back and where, its place in its chain and the quest after it), as Questie's own icons do. Without Shift the tooltip says so. On MelloUI's map and on the game's.
- Reminders: a new Tracking reminder tells you when none of your trackings is on, such as Find Minerals or Find Herbs, and turns it back on with a click. It is off at first: switch it on under Reminders > Widgets, where Which Tracking picks the ones it watches (the gathering ones at first).
- Fixed: a reminder or widget you click to cast (a missing buff) lights up as big as its ring again when you point at it, and square reminders in the Oldschool look (New Mail and the like) glow and light up square instead of round. So do the service buttons under the minimap in the Oldschool look.
- Fixed: in the Oldschool look the mouseover glow on a raid frame fits the frame again after the raid frames change size, instead of a smaller box at its top left.
- Fixed: on the Oldschool configurator's parchment, the lists inside Which Buffs and the Personal Display's Tracked Spells are written in dark ink and readable, and Which Buffs' switches show whether each buff is on.
- Fixed: with the target of target moved in Edit Layout, the game's own target of target portrait no longer stays behind at its old spot.
- Controller: the /mellobug report is now short enough to paste into one comment: one line per blocked action and its way, each session's findings once. /mellobug full still shows everything. It also catches the moment the controller's buttons stop being the game's own, with what ran just before, so the next report can name the cause.

## 2.1.103

- DoesItDiePlus: its damage and healing numbers, its Trigger Glow and its range dimming now show on MelloUI's action bars, the controller's display buttons too (before, it only reached the game's own buttons, which MelloUI's bars hide). On the Addons page, with its own switch.
- DoesItDiePlus: its cast prediction, DoT marks, shields and heal prediction on MelloUI's unit frames, group frames and mana bar too.
- Can I Mog It?: its transmog marks on the items in MelloUI's bag window and bank (before, only on the game's own bags, which MelloUI's window replaces). On the Addons page, with its own switch.
- Other addons can now find MelloUI's action bars, unit frames, group frames and bag window through MelloUI_API, instead of the game's hidden ones. For addon authors: API.md in the addon's folder and on GitHub, linked at the bottom of the Addons page's Compatibility tab.

## 2.1.102

- Nameplates: With Your Pet (Nameplates, the enemies' Threat tab). Your pet counts as a group, so the threat line and the threat colours show in your solo fights while your pet is out: you see the mobs about to leave your pet for you, and the ones that have.
- Logging out with Route on is quicker. What you walked in a session that never asked Route for a way is kept as it is and added to Route's roads the next time they are built, instead of building all of them while the game logs you out. And only the continents you walked on are worked out again.
- Fixed: shift-clicking a quest's reward in the map's quest log now links it in chat, and ctrl-click tries it on, as in the game's own quest log.

## 2.1.101

- Fight History: it now shows everything the game's own meter records. Taken and Deaths sit next to Damage and Healing, and More holds absorbs, interrupts, dispels, avoidable damage and damage to enemies. Click anyone for their spells, in one fight or over the whole run. Deaths shows who died, when, killed by what, and what hit them. No more switching MelloUI's meter off to look into a fight.
- Fixed: quest items in the Quest Tracker can be used in a fight now. While you fight, the list holds still (no scrolling or reordering) so every item stays where you see it.
- Fixed: a name hidden for friendly NPCs in the Nameplate Designer (your pet's too) no longer comes back after a fight or when you revive your pet.

## 2.1.100

- Bags: the currencies you tick Show on Backpack in the game's Currency tab show at the bottom left of MelloUI's bag window, with their count, and pointing at one shows its tooltip. Windows > Look > Currencies turns them off.

## 2.1.99

- Map: boat and zeppelin times get more accurate over time. MelloUI measures each route's loop from your rides and other MelloUI players' and keeps it, so a boat seen hours ago is still placed right. A time that may be off says by how much, and a less sure time no longer replaces a better one.

## 2.1.98

- Map: Kalimdor, the Eastern Kingdoms and Zephras Isle are painted anew from the game's own world. Every coast, river, road, forest, rock and town is where it really is, and the map stays sharp from the whole world down to a village. Forests open up along roads, rivers, buildings, dungeon entrances and caves, and every building, bridge, dock and pier shows the game's own picture of it, sharp up close: Booty Bay's harbour, Stormwind's streets and canals, Thandol Span.
- Map: Painted map on the map's layers page switches back to the game's own map art.
- Map: calmer marks. The whole world shows zone names and capitals only, dungeons, docks and towns join in at a continent, flight masters at a zone, and caves, spirit healers and town services only when zoomed in close. Where two marks would touch, the more important one stays and a small number on it counts the ones behind it. Zone names win over the small marks. Dungeons, raids, docks, flight masters and mailboxes show their picture without its round or square frame, all at the size of the rares and chests.
- Map: a town's services gather into one mark with its three most common kinds and a count, until you zoom right in. Point at it for the list, click it to zoom in.
- Map: zone and city names are in small capitals with a dark edge and a soft glow instead of a dark band, smaller when zoomed out, and the level range sits small under a zone's name in its difficulty colour. A name whose spot is taken by another name or a mark moves aside instead of disappearing, so far more zones are named when zoomed out.
- Map: the boat and zeppelin lines are short fading starts out of each dock. Point at a dock to see its whole routes.
- Map: boats and zeppelins show where they should be right now, sailing their routes with a small clock on them, and each dock shows when the next one comes in or how long until it leaves. The game doesn't tell addons where they are, so MelloUI learns each one's timing when you ride it, when a zeppelin master calls out an arrival, and from your party, your guild and other MelloUI players (Map > Share Boat Times, and Boat Times From Every MelloUI Player, which joins a chat channel named MelloUI). Boats and zeppelins (estimated) on the map's layers page switches them off.
- Map: water wears its own colour from the game's data: Felwood's fel green, lava in Searing Gorge, Burning Steppes and on Fire Plume Ridge, Un'Goro's tar pits, swamps, hot springs and sandy pools.
- Map: close in, the waves along the coasts roll in toward the shore. Animations > Travel > Animated Waves keeps them still.
- Map: cave entrances are marked when zoomed in close, with the Caves switch on the map's layers page.
- Fixed: with Spoken narrating as you logged in, Voice Over could show an error ("attempt to index field 'db'").

## 2.1.97

- Route: type /way 45.2 63.8 to be shown the way to that point of your zone's map, or /way Westfall 45.2 63.8 for another zone (also /route 45.2 63.8). With TomTom installed, /way stays TomTom's, and Route follows its arrow as before.
- Route: coordinates people post in chat, such as 45.2 63.8 or 45, 63, become a link: a click shows the way there. Route > Clickable Coordinates In Chat switches it off.
- Fixed: a dungeon's other entrance far from its first had no pin on MelloUI's map, such as Uldaman's side entrance to the Hall of the Keepers. Every entrance shows now, Maraudon's, Dire Maul's and Gnomeregan's too.

## 2.1.96

- Spoken: MelloUI works with Spoken, the voice-over addon for quests, books, zones and bosses. While Spoken reads quests, MelloUI's Voice Over stays quiet for quest dialogue and NPC greetings, and for books while Spoken reads those.
- Spoken: MelloUI's Voice Over widget is one of Spoken's narrator styles, "MelloUI". Spoken offers it once (it is also in Spoken's settings); picked, Spoken's lines show in the widget with the speaker's face, the ring and its buttons.
- Spoken: Read on the quest log plays Spoken's recording of the quest where it has one. The Quest Tracker's right-click menu has Play Voice-Over, and Dungeon Info's dungeon and boss pages have a Story button for Spoken's stories.
- Spoken is on the Addons page, with its own switch.
- Fixed: Read on the quest log read nothing for a quest the voice pack has no recording of while Read Unvoiced Lines was off. It reads it now: that setting is for the dialog that plays by itself.

## 2.1.95

- Unit Frames: the Target of Target can be moved on its own in Edit Layout (Target of Target). Until you move it, it stays at the target frame as before.
- Unit Frames: Detach Cast Bar (Unit Frames > Target > Layout) puts your target's cast bar on its own, to move anywhere in Edit Layout (Target Cast Bar). It shows the same casts as the game's bar, which is hidden while it is on. Off by default.

## 2.1.94

- Fixed: with MelloUI's action bars, using an item in the game's bags could fail with "MelloUI tried to call UseContainerItem()", often after visiting the bank. The bag bar now opens bags through the game's own buttons. During combat, bag bar layout changes wait until the fight ends.

## 2.1.93

- Fixed: in a German game, both buttons of the question before abandoning a quest said "Abbrechen". The one that abandons it says "Quest abbrechen" now (Abandon Quest in English), the game's own words, in the question and in the Quest Tracker's right-click menu.

## 2.1.92

- Fixed: since 2.1.90, Buffs & Debuffs could stop at login with "Anchoring disallowed ... UntrustedLayoutScriptExecution" when the target's buffs and debuffs were on. Your nameplates' auras were then not MelloUI's, and the game's own row under the target frame stayed seen beneath MelloUI's.
- Fixed: in the Minimal chat view, clicking the language's name on the line you type in did nothing, and the view's scroll bar could not be dragged. The game's own chat window lies hidden under the view, and its scroll bar, resize grip and other buttons still caught the mouse there; they no longer do, and the language switch sits above the line you type in. A click on the name also no longer closes an empty line before the game's menu can open.
- Map: spirit healers are on MelloUI's map and the minimap (Map Layers > Travel > Spirit healers, on). Their places come from Questie, or from the game where it lists them. The Spirit healers row under HandyNotes is gone: its plugin had none to show.
- Map: a Rares switch in Map Layers, under HandyNotes, for the rares a HandyNotes plugin such as HandyNotes: WoW Forever puts on the map and the minimap. On as before.
- Map: chests are drawn as MelloUI's chest icon alone, without the round plate, like the rares: a HandyNotes plugin's (such as HandyNotes: WoW Forever's) and RareScanner's, on the map and the minimap, in every look. An opened chest is faded.
- Fixed: flight masters showed twice on MelloUI's map with HandyNotes: WoW Forever, its own icon beside MelloUI's. While Flight masters is on in Map Layers, only MelloUI's show.
- Fixed (Oldschool, with MelloUI's map off): a quest found with the quest log's search would not open when clicked, and its title moved down a little with each click. While a search was typed in, the log kept rebuilding its list under the mouse; it no longer does.
- Fixed: a Lua error at login, "Texture already has the maximum number of mask textures (3)", from the game's party frames, for example after a cinematic. Bar Textures took every mask slot of their bars, and the game could not add its own again; it always keeps one free now.

## 2.1.91

- Chat: the Minimal chat view lets you switch the language you speak. While you type, the language's name stands at the right end of the line; click it for the game's chat menu, with Language, emotes and macros in it. It shows for a character who speaks more than one language.

## 2.1.90

- Buffs & Debuffs: hovering a buff or debuff under the target frame shows that aura's own tooltip again. On a target with both, the pointer also reached the game's hidden icons under MelloUI's, so another aura's tooltip showed, and the target frame lit up as if the pointer were on it.
- Controller: MelloUI's copy window (/mellobug, /mellolog) no longer takes the keyboard from the game's chat line. With the Gamepad UI on that could leave the game refusing pad actions later. Click the text to select it.
- Controller: /mellobug now says where the game's pad buttons first stopped being the game's own.

## 2.1.89

- Map: on a battleground's map, hover a group member's dot to see who it is. Their name shows at the pointer in their class colour, and every name when several dots lie together, as on the game's own map.
- Quest Tracker: its scroll bar works with the mouse now. Drag the thumb or click the bar to scroll the list; it only showed where you were before.
- Chat: the Minimal chat view has a scroll bar at its right edge while a tab holds more lines than fit. Drag it to go back through the chat; the wheel works as before.
- Discard: hold Shift at a vendor and the button sells the cheapest stack of everything, also what it would keep because the auction pays more (with AHledger). The tooltip names what Shift would sell and follows the key.

## 2.1.88

- Nameplates: Class Coloured Player Names. Players' names on their nameplates in their class colour, with one switch for enemy players (Nameplates > Enemies, the Name part) and one for friendly players (Nameplates > Friendly players, the Name part). Both are off by default. NPCs keep the game's colours, and your own class colours from Look > Colours are used when you picked any.

## 2.1.87

- Nameplates: an enemy player's name no longer shows twice over itself after you target them (their first name over their full name). It happened with Show Names As on a short form and the name moved in the Nameplate Designer, and stayed until the plate left the screen.
- Nameplates: a name you hide in the Nameplate Designer is now hidden on players shown by a short name too, and the shade behind it goes with it.

## 2.1.86

- Combat Text: Healing Numbers look like healing now, not like a hit on your friend. A heal has a + before its number, swells in softly and floats up with a soft light in the healing colour behind it. No white flash, no streak and no shake, and a crit heal gets a ring of that light in place of the crit hit's effect.
- Combat Text: in a group, the numbers of your weapon swings no longer go missing after you healed someone.

## 2.1.85

- Combat Text: clearer names. Combat Text Style is now Personal Combat Text Style, and Your Damage is Combat Damage Style. The Text section has one size for each: Personal Combat Text Size (it was Text Around You, on Look > Fonts) and Combat Damage Size. Game Damage Numbers Size (it was Numbers Over Enemies) sizes the game's own numbers and no longer changes MelloUI's.
- Combat Text: Personal Combat Text Style has the same three new looks for the text around your character: Pop, Slam and Stamp, with an effect of their own for a crit you take and a crit heal. Lanes, Feed and Classic are still there.
- Combat Text: with Pop, Slam or Stamp each kind of line has its own area: Damage Taken, Healing, Procs and Resources. Edit Position (Quality of Life > Combat Text) opens Edit Layout with only these four: drag one to move it, use the wheel to size its text. They are not in the normal Edit Layout.
- Combat Text: Combat Damage Style is redone to land harder. Three new looks replace Rise, Beside, Fan and Stack: Pop (a hit lands above the plate with a hard pop), Slam (thrown out of the plate on an arc) and Stamp (a tidy column beside the plate). Hits are on screen about half as long. If you used Rise, Beside or Fan you now have Pop; Stack became Stamp.
- Combat Text: your crits have an effect of their own in each look: a flash with a ring and rays (Pop), a gold slash with sparks (Slam), a bar of light with a ring on the plate (Stamp). With Reduce Motion the number just appears and fades.
- Combat Text: Combat Damage In Groups (a test: try it and tell us how it goes). In a group MelloUI now shows your own hits in its look too, told from everyone else's by the game's combat log. It needs the Combat Log's filter on My actions, and your pet's hits are not shown in a group. Off: the game's own numbers in a group, as before.
- Combat Text: Healing Numbers. With a Combat Damage Style on, your heals show in the same look too, at the nameplate of the friend you heal, in place of the game's own healing numbers. It needs friendly nameplates shown and the Combat Log's filter on My actions. Where MelloUI cannot draw them (friendly nameplates off, or inside dungeons and raids, where the game keeps friendly nameplates to itself) the game's own healing numbers show as before.
- Combat Text: damage over time ticks are small and have a lane of their own at the plate's end, so they no longer crowd your hits.
- Combat Text: Number Outline (Thick, Thin or None) for your damage numbers. Thick is the default. None brings back the soft shade behind them.
- Combat Text: a spell's hit is in its school's colour: fire orange, frost blue, nature green, shadow violet, holy pale gold, arcane pink. Weapon hits stay white and their crits gold.
- Oldschool: the Borders tab is shorter. Nameplate Border and Level Orb are gone: your Frame Set draws the nameplates' frame and the level badge, so those two rows no longer changed what you see. The shortcut to the Minimap's Square Border is gone from that tab too; the setting itself is on the Minimap page.

## 2.1.84

- Configurator: on Unit & Group Frames, Nameplates, Bars and Minimap a frame's tab now shows everything it has in one scroll: the frame's own settings first, then each part's under its own heading. Before, only one part's settings showed at a time.
- Configurator: click a part on the preview or in the Parts list and the page jumps to that part's settings and outlines them. A click on the frame's tab goes back to the top.
- Configurator: beside a preview the Parts are a list, with a Show switch on the parts you can hide. That switch is now the one place for a part's Show; the Show row inside each part's settings is gone. On Bars the Parts line stays under the preview while you scroll.
- Unit frames: Hide PvP Badge, Hide Status Glow and Hide Combat Flash are now the Show switches of PvP badge, Status glow and Combat glow in that list. They work the other way round: on means shown. Your settings are kept.
- Configurator: a feature's switch is in one place now, a bar on top of its tab with its name and what it does. Before it sat in the page's header, in a tab's first row or inside a frame's own settings. With the switch off the tab says what off means.
- Configurator: the side list shows every page without scrolling. Home, Edit Layout, Profiles, Addons and Supporters are icon buttons above the search box (their names are in their tooltips), and Look is the first entry under The look. Buffs & Debuffs and Chat are entries of Frames and bars, and Quality of Life of Quests and travel.
- Configurator: a dot beside each page in the side list shows whether its features are on, partly on or off.
- Home: a What's new line that is about a setting opens it with a click. An arrow marks those lines, and Back to Home beside the tabs brings you back.
- Configurator: parts with nothing to set are no longer listed: the cast bar's Icon, Spell text and Timer, and the action bars' Keybind text.
- Oldschool: the line under a designer's preview is in dark ink. It was hard to read on the parchment.
- Quality of Life: four tabs in place of twelve: Automation, On screen, Reminders and widgets, and Tooltip. Each is one scroll with every helper under its own switch, and Jump to takes you to one. Role Picker is a helper of its own under Automation.
- Profiles: the page is four cards: This character, Profiles, Share and Import. Import reads a pasted string first and says what it holds and the screen it was made for before you take it. Copy the string shares this character's profile as it is now.
- Configurator: on Unit & Group Frames, Nameplates, Bars and Minimap a frame's and a part's own line is the strong one now (gold, larger, one rule under it), and the sections under it are small labels. Before, every section had its own gold title and rule.
- Mail Recipients: the list beside Send Mail is redone. Every name has its class picture and its level, a friend who is playing has a green dot, and the list scrolls with a bar.
- Mail Recipients: groups of your own. Pinned is the first; the group button on a name puts it in a group or makes a new one, and any name goes in: your own character, a friend's, someone you wrote to. The cog on a group renames, moves or deletes it.
- Mail Recipients: your characters show their two professions, and the Professions view lists who has which, best skill first. A character's professions are noted when it logs in or stands at a mailbox, and the one you are on is in that view too. Point at a profession icon to see its name and skill.
- Mail Recipients: what you type in To narrows the list, and looks through your guild and friends list too (Guild And Friends While Typing). Typing a profession finds its characters.
- Mail Recipients: Recent, the last five names you sent a letter to (Recent Names, on by default).
- Fixed in Mail Recipients: characters you had deleted stayed in the list. They move to Hidden at the list's foot by themselves, the bin on a name takes any name off, and Hidden brings one back.
- Fixed in Mail Recipients: a character whose class MelloUI did not know was white, like a Priest. It has a ? now and a dimmer name; click the ? to pick the class. The class is also learned when that character logs in, or from your guild.
- Fixed in Mail Recipients: a character was never noted (no class, level or professions) when the game gave no realm name during its sessions and it had not been noted before.
- Fixed in Mail Recipients: two of your characters with the same first name shared one entry, so each login wrote over the other's class, level and professions. Each has its own now; log in once on each.
- Fixed: with Hide At Full Health on, a friendly nameplate at full health still showed the mouseover highlight round its hidden bar. The highlight is hidden with the bar now.
- Blocked actions report (/mellobug): with a controller, it also says when the game's controller code ran from inside MelloUI's own code, with the way there, and which control the pad's cursor stood on when the game's controller values first changed.

## 2.1.83

- Nameplates: the designer has three kinds of plate now, each with its own preview, places and sizes: Enemies, Friendly NPCs and Friendly players. Before, what you set under Enemies (a moved name, its size, the plate's size, the health numbers, the cast bar) was laid on friendly plates too. Friendly plates start at the game's own layout: if you had moved or resized parts, your friendly plates go back to it with this update, and you set them in their own tab.
- Nameplates: the Friendly players preview shows a friendly player's plate with the Party Markers medallion over its name.
- New: Hide At Full Health for friendly nameplates (Nameplates > Friendly NPCs or Friendly players > Health bar). At full health only the name shows; the health bar and its level badge show as soon as they are hurt, and go again once they are back at full health.

## 2.1.82

- Fixed: with Nearest Turn In on (the check mark in the quest tracker's header), the navigation jumped back to a quest ready to hand in within a second, whatever you had just chosen: a step of a guide such as RestedXP, your own map pin (it vanished), or the way to your corpse. Nearest Turn In now waits while you are on one of those, and follows the nearest quest to hand in again once it is gone.

## 2.1.81

- Fixed (controller): with the game's Gamepad UI on, a click on a name or a link in MelloUI's chat opened the game's menu, its chat line or its item window from MelloUI's own code, and the game then blocked the controller's buttons ("MelloUI has been blocked ..."). With a controller MelloUI no longer opens those. A link still shows its tooltip under the pointer; whispers and the player menu go through the game's own chat button. The quest tracker's links follow the same rule.
- Fixed (controller): MelloUI's own buttons inside the game's windows (Discard on the loot window and the bags, the half on the split box, the recipients on the mail window) are kept out of the game's controller navigation. Its cursor could land on them, which could end in blocked buttons too.
- The blocked-actions report (/mellobug) names more of what led to a block with a controller.

## 2.1.80

- Fixed: without Questie, some quests in your log got no mark or area on MelloUI's map and the minimap. MelloUI reads the game's quest places from every zone now, as the game's own map shows them, and again when they arrive after a login or a quest taken. With Questie, the same fills in the quests Questie has no places for. /qlmap game lists what the game gives for each quest in your log.
- Fixed: the game hands out all quest places only while its option Show Quest POIs & Blobs (Options > Preset) is on, and MelloUI itself turned that option off to hide the game's blue quest markers. MelloUI keeps it on now while its quest marks are on, and Hide The Game's Quest Areas (Quest List > Map) hides the game's own markers and areas on the game's map by itself. Your own setting comes back when you turn MelloUI's quest marks off.

## 2.1.79

- Fixed: Profession Cooldowns showed a notice for every transmute when the transmute cooldown was over, though they all share one cooldown. Recipes of one profession whose cooldowns end together now give one notice ("Transmute ready"), and one click clears it.

## 2.1.78

- Fixed: without Questie, the minimap showed the game's own blue quest circles next to MelloUI's marks. While MelloUI marks your quests on the minimap and Hide The Game's Quest Areas is on (Quest List > Map), the game's quest areas on the minimap are hidden now, as they already were on the map. They come back when you turn that switch or MelloUI's minimap marks off.
- Fixed: with MelloUI's map turned off, the game's own world map showed no quests at all without Questie. It shows MelloUI's quest areas there now too.
- Fixed: when an addon showed or hid its minimap button during a fight, the game blocked MelloUI from moving the Services bar and the minimap's frame (seen with a controller). They now settle once the fight is over.
- Controller: with the Minimal Chat View on, Background Opacity no longer writes into the game's hidden chat windows. Those writes could make the game block actions after you opened the chat with a controller.
- Blocked actions report (/mellobug): with a controller, it also names the game's chat values an addon changed.
- French: loot rolls, the layout picker, the Addons page, auras, nameplates, Group Frames, Fight History, bag rules, key bindings and many more lines are translated (thanks to woofix).

## 2.1.77

- Map and minimap without Questie: the quests in your log now show the game's own quest areas and points, drawn in MelloUI's look (the gold edge and glow in your colours, MelloUI's marks), as the game's own map shows them. Before, without Questie MelloUI's map showed no quests at all. Done quests show their turn-in mark. With Questie, nothing changes.

## 2.1.76

- Easter egg added.

## 2.1.75

- Fixed: with MelloUI's Damage Meter turned off, the game's own damage meter sat in a corner of the screen with no way to move it, because Edit Layout hid its plate. While MelloUI's meter is off, the game's meter now has its plate in Edit Layout, so you can drag it anywhere.
- Fixed: friendly nameplates that show only the name no longer get the plate's border round the name on mouseover.
- Fixed: the Minimal Chat View no longer gives a tab to channels that other addons join to talk to each other in the background (such as one named GIFM). A channel you join, or put in a chat window, keeps its tab.
- Chat: One Line Per Message, new (Chat > Messages > Text, off until you turn it on): the Minimal Chat View shows each message on one line, with the time, the channel, the name and the words in the order the game's own chat uses, instead of the name over the message. A long message wraps back to the left edge.
- Chat: Tab Switches Channel, new (Chat > Messages > Behaviour, off until you turn it on): while you type, Tab moves to the next chat you can speak in (Say, Party, Raid, Instance, Guild, then your channels) and Shift-Tab goes back, your words kept. Name suggestions, whisper targets and slash commands keep their own Tab, and channels other addons use in the background are skipped.
- Chat: Short Channel Tags now work on game clients in every language, and in both chat views. A channel without a tag of its own is shortened to its first character (综 for 综合, A for Allgemein), with the first character of a part in brackets added where there is one (交服 for 交易（服务）). Before, on a Chinese client the Game Windows view drew half a character and the Minimal view showed the whole name. Forever's own channels (Newcomer Chat, Trade (Local), Trade (Services), OOC, Hardcore Deaths and more) have tags in English too.

## 2.1.74

- Map and minimap with Questie: a quest in your log that Questie has no places for (new zones such as Riverglades) now shows the game's own quest area, drawn as MelloUI's own areas are: the gold edge and glow, in your colours, with MelloUI's mark. The minimap shows it the same way, and Route can lead you there. Until the area is ready, MelloUI's mark stands at the game's point for it, and once a quest Questie doesn't know is done, the turn-in mark shows where you hand it in. Quests Questie knows look as before.

## 2.1.73

- Unit & Group Frames > Personal: the Personal Display has its own preview, like Player and the nameplates: the bars, the cast bar, the shield column, the swing badge, the big cooldowns and the text all at once, in the look your display wears. Click a part to open its settings, and drag the cast bar, the text, the swing badge or the big cooldowns to a new place on it: your display follows. The wheel sizes the swing badge and the big cooldowns. Right-click a part and pick Default place to put it back.
- Map: inside a battleground, its bases, towers, graveyards and camps show on the map in the game's own icons, which change with who holds them (Alliance, Horde, contested or nobody). Hover one for its name and state.

## 2.1.72

- Nameplate Designer: the health number and the percent are two parts now, Health number and Health percent: drag each one anywhere on the plate, hide either, and give the percent its own size (Percent Size, smaller than the number if you like).
- Nameplates: Name Size, new (Nameplates > Enemies > Name): the names on the plates in the size you pick. The wheel over the name in the Designer sets it too.
- Fixed: with Percent Beside The Bar, the swing badge on your target's plate covered the percent. It now stands past it.
- Lueur: while its glow is on, Loot Sparkles' glints over ore, herbs and quest objects step aside and leave the game's soft targeting settings to it, so the two no longer fight over them. The quest item sparkle stays. On the Addons page, with its own switch.
- GatherMate2: every ore and every herb now has its own MelloUI icon on the map and the minimap: copper, tin, iron, mithril, thorium and the rest each in their own colour, and each of the 30 herbs drawn as itself (Peacebloom, Silverleaf, Kingsblood, Black Lotus ...). Before, all veins shared one icon and all herbs another.

## 2.1.71

- Nameplate Designer: the preview now wears the look your nameplates wear. With the Oldschool look, the frame set's painting round the health bar, the level in its round socket and your target's glow; with Dark Mode on, its darker bar backing. Before, the preview always showed the game's own plate.
- ManaRise: its mana, rage and energy fill now shows on MelloUI's action bars, the controller's display buttons too (before, it only reached the game's own buttons, which MelloUI's bars hide). On the Addons page, with its own switch.

## 2.1.70

- Nameplates: Health Text Size, new (Nameplates > Enemies > Health text): the health numbers on the plates in the size you pick, smaller for small plates, the names as they are. Game's keeps the game's size.
- Nameplates: Percent Beside The Bar, new (off until you turn it on, beside Health Text Size): when the game shows both the health number and the percent on the plates, the number stands in the middle of the bar and the percent beside it.
- Nameplate Designer: the health numbers are a part of their own, Health text. Drag them anywhere on the plate, size them with the wheel, or hide them. Showing them while the game shows none turns on the game's own number and percent.
- Personal Display: Percent Position has a third choice, Number On The Bars, Percent Beside: your health and power amounts in the middle of the bars, whole, and the percents beside them.
- Personal Display: Text Size and Text Colour, new (Unit & Group Frames > Personal, Text): the size and the colour of all of its text. The colour starts as the palette's text colour and follows it until you pick one.
- Fixed: on MelloUI's map, Only The Tracked Quests and Focused Quest Only (Quest List > Map) took effect only the next time the map opened or your quest log changed. They change the open map at once now. /qlmap focus says which quest Focused Quest Only marks, and why (every quest while you follow none).
- Fixed in Chinese: titles and headings came out about a quarter larger than their size, and lines of text could run into each other. Chinese letters now take the size the text asks for. On some Chinese clients a few titles showed boxes instead of Chinese letters; they show the letters now.

## 2.1.69

- Blocked actions report (/mellobug): with a controller, it also watches the game's controller navigation as it looks through a window for its buttons, and names the part of the window where an addon first got in its way, to track down the actions the game blocks in the Gamepad UI.

## 2.1.68

- Map: Focused Quest Only, new (off until you turn it on, Quest List > Map, under Objective Marks): the map and the minimap mark only the quest you follow, as the game's own map does. Click a quest's mark in the Quest Tracker to follow it; with none followed, every quest is marked.
- Loot All Key, new (off until you turn it on, Windows > Loot windows): while a loot window is open, your Interact key (or a key you pick) takes everything at once, then goes back to its own job. In a fight the key keeps its own job; it takes over again once the fight ends.
- Personal Display: Click Through (off by default, Unit & Group Frames > Personal, Behaviour) lets clicks and camera drags over the bars pass through, so a click-cast addon like Clique no longer casts from them.
- Edit Layout: the totem and minion timers (a hunter's hawks, a shaman's totems) can be moved and sized, and keep their place in fights.
- Edit Layout: the battleground and zone objectives at the top of the screen (timers, scores, flags) can be moved and sized ("Zone objectives").

## 2.1.67

- Fixed: the game's Press and Hold Casting (a spell keeps casting while you hold its key) did nothing on MelloUI's action bars. With it on, your keys now go through the game's own buttons, which cast the same spells, and MelloUI's buttons still light up as you press them.

## 2.1.66

- Cast Marks, new (off until you turn it on, Bars > Cast Bar > Bar): the end of each cast is hatched for the spell queue window and your latency (once the fill reaches it, the next spell queues), and a thin mark shows where each tick of a channelled spell lands, such as Drain Life, Mind Flay or Arcane Missiles. On the game's cast bar and the Personal Display's.
- Cooldown Timers: Numbers In Fights (on by default). Off, the game's own countdown numbers stay hidden while cooldown times are hidden from addons in fights, so the global cooldown no longer counts on every button. Sweep Darkness: Dark or Darker for the sweep over an action button.
- Demon Grimoires, new for warlocks (off until you turn it on, Quality of Life > Vendor): MelloUI notes what each of your demons knows whenever it is out, and marks each grimoire at the vendor as Known or New, with a line in its tooltip. Summon each demon once first.
- Fixed in Mail Recipients: when the game named no realm, your own characters showed a realm behind their names, you were on your own list, and some characters came twice.

## 2.1.65

- Blocked actions report (/mellobug): with a controller, it also notes what first changed the game's controller values and the way it got there, to track down actions the game blocks in the Gamepad UI.
- Map's quest log: Show on a quest with no place on the map, such as a crafting writ, now says so instead of doing nothing. A quest whose place MelloUI does not know goes to the map the game gives it.
- Fixed: Reminders detached from the portrait forgot the size you gave them in Edit Layout. After a reload they came back at their normal size, somewhere else. They now keep the size and place you saved, through reloads and profile switches.
- Map with Questie: holding Shift over a quest icon opens its full tooltip at once, and letting go folds it again. Before, the mouse had to leave the icon and come back.
- Fixed: your corpse was missing from the map and the minimap after you died. Both show it again, in the game's own corpse picture. On the minimap it waits at the edge while it is further away.
- Fixed in the Oldschool look: an empty parchment could stand over the map, beside or over the Quest List tab. It was the Quest List's page, left behind where the game's quest log lies. It now goes with the page.
- Fixed in the Oldschool look: the Quest List tab on the map wrote its headings and quest names in the parchment's dark ink on the map's dark panel, hard to read. They are now light, in the same colours as the Quests tab. The game's quest log keeps its dark ink on its parchment.
- Fixed: with Buffs & Debuffs anchored to the Unit Frame, your buffs and debuffs covered a druid's Druid Forms row on the player frame. They hang under the frame's lowest bar now, in every look, and move back up when the row is switched off.
- Fixed: a pet frame you moved in Edit Layout could jump under the player frame, over your buffs, as each fight started, and only come back after it. It now stays where you put it through the fight, with the pet's happiness and debuffs.
- Fixed: after you let MelloUI copy the game's Edit Mode layout, a plain /reload never switched to the copy, so elements you moved, such as the totem bar, jumped back to the game's place in every fight. Your next /reload now switches to it with every place you moved, and the game keeps them in fights too.
- Personal Display: Percent Position puts the health and power percents On The Bars, centred on each bar like Druid Forms' numbers, in every look. Beside The Bars stays the default.
- Mail Recipients: Subject from the First Item (on by default). An empty subject takes the name of the first item you attach, with its count for a stack; what you type yourself stays.
- Configurator: a designer tab's name in the search results and on the Back button is in your language. A few stayed in English.
- Supporters page: a Contributors part under the banners names the people whose code and translations are in MelloUI, sent as pull requests on GitHub, each with what they helped with. It is kept up to date with every release.

## 2.1.64

- Map's quest log: every zone's heading has a tracked box, and an All quests line on top has one for the whole log. A click shows all of those quests in the Quest Tracker, or takes them all off when every one is there already.
- Quest Tracker with RestedXP: the step arrows' Back goes back in RestedXP to a step not done yet. A done step is only shown, and RestedXP stays on its own step; Forward walks back up to it. With no step before to show, Back is greyed instead of gone.
- Dungeon Info: loot lists for six of Forever's own dungeons that had none (The Drowned City, Blackmaw Hold, Alcaz Prison, The Shaper's Terrace, Krol'dok Stronghold, City of Dalaran), and Forever's own lists for more classic bosses, from DungeonMaster 1.12.1. Drop rates players measured for Everloot show in Razorfen Kraul, Scarlet Monastery and Dalaran.

## 2.1.63

- Guides: RestedXP, Zygor, Polestar, Follow The Arrow and Azeroth Pilot Reloaded each get Guide steps in on their card under Addons > Installed. MelloUI's Quest Tracker stays the default. Its own window gives the guide back its own window, arrow and map marks, and MelloUI leaves its steps alone. Both shows the tracker and the guide's own window side by side.
- World Marker: on a followed quest it stands on the game's own point for it, at its real height. Before, standing on a hill above the place could make MelloUI put up a pin of its own there, and the marker floated at your height. `/route gamepoint` switches back to MelloUI's own pin.
- World Marker: off screen, its arrow rides an oval round the middle of the screen, in the place's exact direction, as the game's own focus marker does. Before, it circled a smaller ring round your character.
- World Marker: the game's own in-game navigation is switched on while the World Marker is on, so the game's marker stands in wherever MelloUI's steps aside. Switching the World Marker off gives back your own setting.
- Quest Tracker with Polestar: a guide step shows its heading (the place or the NPC) under its title and Polestar's note for it under its goals. The note follows Polestar's own Show Notes setting.
- Leveling guides: a step whose quest is already in your log (its objectives or its turn-in) focuses that quest in place of a map pin, so the World Marker stands on the game's own point for it, at its real height. A step to a place, or to accept a quest, keeps its pin, and a map pin of your own still wins.
- Fixed with Polestar: when MelloUI gave its window back, the window could stay taller than its height limit.
- Fixed: an action button's range colour could stick after a vehicle's, a possession's or a form's bar had been up: red while in range, or plain while out of range.
- Fixed: cooldown numbers could vanish from the action buttons while the game hides cooldown times from addons (in some fights, encounters and places). The game's own numbers count them then, from your Minimum Duration up, in the game's plain style.

## 2.1.62

- Damage Meter: the race bar can show more than one row. Race Bar Shows has a new choice, Your Pick, with ticks for Damage, Healing and Threat, one row under the other. Auto stays the default and stays one row. Threat shows in a group or with your pet out, and its line turns from yellow to red as you get close to pulling.
- Mail Recipients: the button beside the To field opens a list beside the Send Mail window in place of its menu: your characters on top, your Battle.net friends under them, each friend unfolding their characters in place. A second click closes it, and it stays open or closed as you left it.
- French: Edit Layout's controls, the Quest List's filters, Follow The Arrow's menu, Voice Over's Read and Stop buttons, the Stats tooltip and the boat route markers are translated.
- Fixed in the Oldschool look: on the party frames the portrait's ring cut across the level badge. The badge and its border are drawn over the ring now.
- Fixed: a text drawn very early at login could lock MelloUI to English for that session although another language was chosen. The language is read once your saved settings are there.
- Fixed in Mail Recipients: a friend's character on another layer of your own server counted as being on another realm, and the letter got an address the game refused.

## 2.1.61

- Loot rolls have a window of their own in every look: what dropped, everyone's pick and number, your Need, Greed and Pass, and a raid's forty in a scrolling table. A favourite from your Dungeon Info list stands out, and the item flies to the winner's frame. Under Master Loot it shows what the loot master hands out, and the loot master gets Roll and Assign for each item on the boss.
- Quest Tracker with Polestar: click a goal line, or the guide's title, to follow that quest, and hover it for the quest's tooltip. The guide's next step lets the quest go again.
- Quest Tracker with Polestar: the guide's step shows the distance to its spot and its quest item button, a goal line lights up once when it is done, and a tab button in the heading switches between Polestar's open guide tabs.
- Quest Tracker with Polestar: step numbers match Polestar's window. While you look at another step its count is greyed, and a click on it goes back to the live step.
- Quest Tracker: a guide's goal lines line up with the quest titles, a long heading is cut short before its buttons, and a new guide step brings the list back to the top.
- Map and minimap: a rare is marked by its skull alone, without the round plate behind it. Treasures and events keep their plate.
- Map and minimap with GatherMate2: its nodes wear MelloUI's own icons, one a kind: a leaf for herbs, a boulder for veins, a fish for fishing pools and the chest for treasures, on MelloUI's map and on GatherMate2's own minimap pins. Its tracking circle stays its own.
- Druid Forms on the player frame: a druid's other two powers (of mana, energy and rage) in one more row under the power bar, split in two, each with its number. The numbers follow Bar Values. Its own switch on the player frame's page, on by default.
- Personal Display: health, power and a druid's form row share one border with a separator between each two, in every look. In the Oldschool look each bar had a frame of its own; the cast bar keeps its own. Druid Forms' two slim bars are one row there, split in two, with a number on each half.
- Fixed with Polestar: the guide section no longer vanishes on a step that is only a heading, on a past step whose goals no longer apply, or behind a TomTom arrow until a /reload.
- Fixed: a priest's Mind Control, and any other possession, hid the pet bar and with it the controlled creature's abilities. The pet bar stays now.
- Fixed: after a /reload during a fight the game refused a name setting MelloUI wrote at its start (a line in the blocked actions report). It is written once the fight is over.
- Blocked actions report (/mellobug): in the Gamepad UI it names which of the game's controller values are no longer the game's and who changed them, and each entry shows where the blocked run began as well as where it ended.

## 2.1.60

- Fixed: with Questie installed, the game hitched at every quest update (an item picked up, a kill counted, a quest finished). MelloUI read the places of every quest in your log from Questie's data again each time; it keeps them now.
- Personal Display: Mana Regen Pause. After a spell costs you mana, a light runs along the power bar for the five seconds Spirit does not regenerate your mana, and the bar lights up when regeneration starts again (Unit & Group Frames > Personal > Behaviour).
- Personal Display: Druid Forms. For a druid, two slim bars under the power bar show the powers it does not show right now: energy and rage in caster form, mana and rage in cat form, mana and energy in bear form. /mello personal druid shows them on any class.
- Restock: Shopping List Below. The shopping list at a merchant has a share of its own, apart from Remind Below, so it can open sooner than the reminder comes up. An item you are reminded of always opens it.
- Bag window: a weapon or armour piece you are wearing, dropped on a + slot, goes into a free slot. Before, it went back on.
- Dungeon Info: on a client in MelloUI's language, dungeons and zones carry the game's own names, and with Questie the bosses do too. A boss row's drop pictures show the item's tooltip, and Shift- or Ctrl-click links the item or tries it on.
- Quest List and map: zone and dungeon names in the client's language there too, and a search finds a zone by either name.
- Damage Meter (Oldschool): the bars' places are put back more safely when the meter's rows are rebuilt or the look is switched.
- German: the configurator and the installer were checked line by line by a German player, and the map, the Quest List and Dungeon Info speak German.
- French: the chat (tabs, menus, the whisper window, Copy Chat), the map's boats, zeppelins, portals and tram, the damage meter's summary and the profession trainer menu are translated, and several lines read better.

## 2.1.59

- Quest Moments: the item picked up animation stays on the screen longer, in every look. Its icon and count now stay two seconds before it flies to your tracker, and the flight is a little slower. Before, it was gone in under a second.
- Quest Moments: the counted arcs of the ring round the item's icon are gold again. They were drawn white.
- Oldschool: the three quest animations wear your Frame Set. The icon sits in the set's ring, its count on a small plate of the set, and the words of a finished objective or quest stand on a plaque of the set's frame. The lights are the painted ones.
- Oldschool and Default: the small lights of the map pins, the quest marks, the reminders, the combo points, the quest tracker and Combat Text are drawn in the look's own art. Before, they used the Modern look's in every look.
- Oldschool: progress bars wear your Frame Set's own bar frame in place of the bracket with diamond caps: reputation, skills, professions, the experience bar, tooltips and the damage meter. It is the first choice of Borders > Progress Bar Border, named Frame Set, and the other looks there are as they were.
- Oldschool: list rows are calm lines on a dark ground in place of thick gold bars: friend cards, guild and ignore rows, quest log, profession and collection lists. A picked row has a gold marker at its left.
- Oldschool: the Reputation window no longer shows empty rows when it is the first window you open after logging in. Before, the names and the standing texts were missing until you opened it a second time.
- Mail Recipients: a button beside the mailbox's To field lists every other character of your account and your Battle.net friends' characters, in their class colour with their level where MelloUI has met them. Click one and its name is filled in. Its switch is under Quality of Life > Mail.

## 2.1.58

- Controller: a mouse click on the MelloUI button under the Game Menu now closes the menu, as its Y / Triangle button does. Before, the menu stayed open over the configurator.
- Controller: the D-pad no longer stops on a window's close button or its tabs. B closes and LB / RB switch tabs, so the focus starts on the first real option or button.
- Controller: the game's yellow pointer no longer shows over a MelloUI window that has the controller, MelloUI's map over the game's among them.
- Map: with a controller, the D-pad reaches the three buttons between the map and the quest list. Left from the list goes onto them, left again onto the map.
- Map: with a controller, closing MelloUI's map with the mouse on its X also closes the game's map under it. Before, the game's map came back as soon as you moved.
- Map: the controller's Marker button on your pin now removes it.
- Map: the crosshair moves faster with the stick.
- Controller: the letters in the button prompts sit in the middle of their circles, and the L and R stick icons are easier to read.
- Chat: with a controller, picking Chat on the game's ring menu gives MelloUI's chat the controller. LB / RB switch its tabs, the D-pad or the right stick scrolls, and B leaves. The game's yellow pointer no longer shows at its edge.
- Discard: answering Discard on its question now throws a white item away. Before, the game refused it every time and the chat said the game did not let MelloUI throw it away, so no white item could go.
- Discard: an item the game itself keeps no longer blocks the button. Discard passes over it until you log in again and takes the next cheapest, and its chat line shows the game's reason when the game gives one.
- Tooltips: with Questie and Polestar, a creature's or an object's quest objectives were listed twice. Questie's lines are the ones now, and Polestar's of the same kind are left out while Questie writes them. Who does what on the Addons page says so.
- Tooltips: with Questie, MelloUI's own Quest line on an item one of your quests asks for steps aside, as Questie already lists it.
- Oldschool: the unit frames, the cast bar, the Personal Display, the nameplates and the chat have new frames, in three sets to choose from: Gilded Stone, Forged Iron and Carved Wood (Oldschool > Borders > Frame Set). Each frame is one painting that stretches to any size with its ornaments whole, and the level sits in a badge of the set's own style.
- Oldschool: your target's nameplate glows in the shape of its frame, and so do your unit, party and raid frames for your target and under the mouse. The old orange target tint is gone.
- Oldschool: the nameplates keep the same size as in the Modern look, at any Plate Width and Plate Height.
- Oldschool: Frame Set takes the place of the Unit Frame Border, Cast Bar Border, Personal Display Border and Portrait Ring choices.
- Oldschool: elites, rare elites, rares and bosses wear their own ring on the target and focus frames, drawn in the frame set's style: a gold dragon, a silver dragon, a silver star with laurels and a horned skull. Their nameplate shows a small one on its level badge. Both follow the Elite and Rare Marks switches (Oldschool > Frame Art).
- Oldschool: Frame Set is easier to find. It is first on Oldschool > Borders, each frame it dresses links to it (Unit & Group Frames' Player, Target, Focus, Pet, Party and Personal, Nameplates' Enemies), Home's Your setup shows it with a Change… button, and /mello frameset opens it.
- Oldschool: switching from the Oldschool look to another no longer prints an error about the damage meter in the chat.

## 2.1.57

- Map: with RareScanner and a HandyNotes plugin that also marks rares (HandyNotes: WoW Forever), a rare was marked twice. Now one addon draws the rares: while RareScanner shows them, the plugin's rare marks are left out on MelloUI's map and on the minimap. Its treasures stay.
- Map: without RareScanner, or with its rare icons switched off in its own options, the plugin's rares now wear MelloUI's rare seal, the same look as RareScanner's rares, on MelloUI's map and on the minimap. The plugin's own tooltip and clicks stay.

## 2.1.56

- Map: with Questie, its quest ! and ? on MelloUI's map are bigger, the size of the map's other marks, and follow the Icon Size slider. They were Questie's own small size before.
- Map: a click near a Questie ! or ? now starts the route there. Before, only a click on the small icon itself counted, and a near miss zoomed the map in.
- Questie: every version of its database is read now. Before, an older or a newer one could leave MelloUI acting as if Questie was not installed.

## 2.1.55

- Controller Forever: MelloUI now works beside it. With it running, the controller's buttons and binds are its own, and MelloUI's own gamepad bars are no longer shown on top of them.
- Controller Forever: while a MelloUI window is open its buttons step aside, so the D-pad, A and B walk MelloUI's window. Before, it took the A button back after a few seconds.
- Controller Forever: where MelloUI has the part (unit frames, party frames, minimap, chat, damage meter, bags, automatic quests) its own version steps back, and its menu says Off (MelloUI). It has a card on the Addons page with a switch.
- Role Picker: as you enter a dungeon or a raid in a group, the roles your class can take drop in above your character. Click one and it is yours. With Offhand it stands on the main game screen. Its switch is in Quality of Life > Role Picker.
- Role Picker: tick Remember for future dungeons and the next ones set that role by themselves, with no picker. Role On Entering changes or forgets it, and its motion has a switch on the Animations page.
- Addons page: it opens again with MaxDPS installed. Before, /mello addons and the Addons entry stayed on the Profiles page.
- Controller Forever: its healer mode knows MelloUI's party and raid frames, so the member you pick is highlighted on them.
- Quest Tracker: with a controller, a new Quest Tracker action steps into the tracker. The D-pad walks its quests and a leveling guide's heading, A does what a click on the part does, X uses the quest's item, Y opens its menu, and left and right on a guide's heading are its Back and Skip arrows. B leaves. It is in the game's Key Bindings, and /mellotracker does the same from a macro.
- Quest Tracker: a new Next Quest action (/mellonext, also in Key Bindings) marks the next quest in the tracker and clicks it, without taking the controller from you.
- Map: the Layers page has a new Levels group with three switches. All three start off.
- Map: Zone levels puts each zone's level range under its name, in the game's difficulty colours for your level. It needs Questie: the ranges are worked out from its creatures.
- Map: Creature levels shows a pill with the levels of the creatures living there when you zoom into a zone, coloured by how hard they are for you. Point at one for the creatures in it. It needs Questie too.
- Map: Fishing levels puts a badge on each zone's coast, lakes and rivers with the fishing skill the water needs, coloured by your own skill. The minimap shows the creature and fishing badges near you as well.
- Whispers: with a controller, the whisper window takes the D-pad. Walk the people, the header's buttons and the reply box, A picks, LB and RB turn the conversation back and on, B closes. Typing a reply still needs a keyboard.

## 2.1.54

- Profiles: a profile now carries the Edit Mode layout you really use. Since 2.1.46 a logout or /reload wrote the game's preset Modern into it instead, so a new character got the preset, and loading a profile could put the preset over your own layout.
- Profiles: each character now keeps the game's frames in an Edit Mode layout of its own, named "MelloUI" and the character's name, filled from its profile. Moving or sizing the game's frames on one character no longer changes them on another.
- Profiles: a new character's first login gets the layout its copied profile holds, and loading a profile puts that profile's layout on the character you are on. When the layout in use had to be rewritten, one line asks for a /reload.
- Profiles: a character whose shared layout another character changed gets its own layout back as its profile had it, once, at its next login.
- Profiles: loading a profile lays the bag bar the way that profile has it at once, vertical or not. Before, it changed only after a /reload.
- Custom Sounds: the Spellbook and Talents window, the profession windows, the toy box's tabs and other newer windows play MelloUI's sounds now. With Custom Sounds on they were silent.
- Custom Sounds: Your Sounds has a new Windows and bags group with five rows: Window Opened, Window Closed, Window Tab, Bags Opened and Bags Closed. A window or the bags can now have a sound apart from Page Turn and the item sounds. Each starts on the sound it had.
- Custom Sounds: one sound a moment. The character sheet no longer opens with a click on top of its own sound, and one window taking another's place plays only the opening.
- Quest Tracker: a new Guide: Next Steps slider shows up to five of a leveling guide's next steps under its current one, dimmed, with RestedXP Guides. It starts off.
- Quest Tracker: the items a RestedXP step names are now the game's item links. Point at one for its tooltip, click it for its card, shift-click to link it in the chat. A step's own link opens a window to copy its address.
- RestedXP Guides: its Active Targets wears MelloUI's look while its guide is followed.
- Zygor Guides: its steps move on by themselves again when they are done. With its window tucked away beside the Quest Tracker, every step needed Skip Step.
- Quest Tracker: a leveling guide's heading has Back and Skip arrows beside its cog. They run the guide's own step back and skip, with RestedXP, Zygor, Azeroth Pilot Reloaded, Follow The Arrow and Polestar, and work while the section is folded. They replace the Skip this step box under the step, and RestedXP gets a whole-step skip there for the first time.
- Quest Tracker: after a step back, the right arrow walks forward again with Follow The Arrow and Polestar, as their own windows do, without skipping the steps between.
- Quest List and map: in a group, a party mark and a count after a quest's name show how many others have it, on the Quest List and the map's Quests tab. Its tooltip lists them in their class colours, with how far they are when they run Questie, and the quest's marks on the map and minimap list them too.
- Edit Layout: hold Alt to put the dock out of the way and reach an element that lies under it. The dock says so when something does.
- Cooldown numbers: MelloUI's countdown no longer keeps an old time when the game changes a cooldown that is already running.
- Buffs & Debuffs: a new Timer Position setting on the Your Buffs page puts the time left under your buff and debuff icons, above them or on them. The icons under your player frame keep it on the icon. Enemy nameplates have a Timer Position of their own, on the icon as before until you pick.
- Buffs & Debuffs: the time on MelloUI's buff and debuff icons reads 45s, 60m or 2h in every language. In some languages it showed 60min.
- Buffs & Debuffs: type borders can be switched now. Debuff Type Borders colours a debuff's border by its type (Magic blue, Curse purple, Disease orange, Poison green, Bleed red) on your icons, the target's and, new, enemy nameplates. Untyped Debuffs Too gives physical debuffs a border too, and Buff Type Borders colours your own buffs and the target's, where it shows the buffs you can purge or steal, with Only Stealable. Your and the target's debuff borders stay on as before; the rest start off.
- Buffs & Debuffs: the type border is now the game's white debuff outline tinted in the type's colour, laid over the icon's own rim or border style so the frame takes the colour, and Look > Colours has a Debuff Type Colours card: a colour wheel for Magic, Curse, Disease, Poison, Bleed and untyped debuffs, the game's colours until you pick.
- Bags: a stack dropped on a + slot of the bag window now goes into a free slot, split or whole. Before, it went back where it was.
- Group Frames: no longer asks for a /reload at every login and every reload on a slower computer.
- Discard: items in the Reagent Bag count now. With Trade Goods Too on, the cheapest material there was passed over for a dearer one in your bags. The loot window's button still frees a slot in your bags only.
- German: the bag window, the map's quest log, the widgets, the reminders, the chat and Edit Layout are translated now, and Route's and Services' distances, travel times and tracking lines. In German, distances show in metres.
- French: the on-screen lines, the tutorial tips, the reminders, the map's layers, the quest log, Services, Restock and Route's distances and times are translated now, and follow a language change at once. In French, Route's and Services' distances show in metres.
- Dungeon maps: Santiago Reyes' maps of The Drowned City, Krol'dok Stronghold, Alcaz Prison, Blackmaw Hold and The Shaper's Terrace, a map for each part of a dungeon (Blackmaw Hold has six). City of Dalaran, Ruins of Lordaeron, The Hall of Thanes and Excavation Site: Wetlands show his newest versions, all of them sharper than before.
- Dungeon Info: The Drowned City, Krol'dok Stronghold, Alcaz Prison, Blackmaw Hold and The Shaper's Terrace have pages of their own, with their bosses and level ranges. No drops are known for them yet.
- Map: clicking a dungeon's entrance opens its page in Dungeon Info with its map, for the new dungeons too. An entrance you found by walking in now shows on MelloUI's map as well.
- Level Up card: remade in the Quest Moments' look. A spark flies from your character and stamps your new level on a gold seal, the gold line draws out of it and opens into the card, the stats count up and the new spells land one by one.
- Quest Moments: a place and a Scale of their own in Edit Layout. A moment grows from its middle and still flies to its quest in the Quest Tracker.

## 2.1.53

- Offhand: Quest Moments now play in the middle of your main game screen. With Offhand's two screens they played in the gap between the screens.
- Offhand: the Level Up card, the on-screen line, Combat Text, Gains, the reminders and the Personal Display now start on your main game screen too, until you give them a place of your own. Places you already set stay as they are.
- Map: important NPC places now show on MelloUI's map and on the minimap, in MelloUI's own icons, with the addon HandyNotes: NPCs (Forever) installed: the auction house, the bank, riding trainers, mount sellers, trainers of your professions and your class, innkeepers and mailboxes. Only your side's and the neutral ones are shown. Point at one for its tooltip, click it for a waypoint.
- Map layers: a new HandyNotes group with a switch for each kind of place. Repair, stable masters, vendors by what they sell, battlemasters, weapon masters, guild masters, transmogrifiers and spirit healers start off, so a city stays readable. Stable masters start on for a hunter.
- Map: one addon draws a kind of place. With HandyNotes: NPCs (Forever), Questie's innkeepers and mailboxes and other addons' pins of the same kinds are not shown a second time on MelloUI's map.
- Addons page: HandyNotes: NPCs (Forever) has a card of its own. With its MelloUI's look switch off, it shows its own icons, chosen in its own menu.
- Party and raid frames: a group you join during a fight now shows its frames at once. Before, your own frame and your party's showed only when the fight was over.
- Party and raid frames: the Lockouts group works now. It shows the debuffs your own spells left on a member, such as Weakened Soul after your shield or Forbearance after your blessing. The game does not let a debuff be picked by its spell, so another player's are not shown, and a debuff typed as a spell of its own now says so instead of never showing.
- Widgets: up to four loot rolls show at once, each its own row with its own ring and Need, Greed and Pass. Rolling on one takes only its row away; a fifth waits, counted on the last row.
- Widgets: hovering a loot roll now lists who has rolled on it so far, under the item's tooltip: each player in their class colour with Need, Greed or Pass, and who is still deciding.
- Party and raid frames: the indicators a frame starts with no longer lie on its name, its health text or its raid mark. On raid frames your heals over time stand bottom right above the bars, shields on the right edge, other players' defensives beside the raid mark and the boss debuff on the left edge. On party frames with portraits they stand in two short rows beside the frame, past the Damage Meter's values where those show. Indicators you placed yourself stay where you put them.
- Party and raid frames: a new indicator's time left and stack count no longer lie on each other. Both are smaller, and the count hangs on the icon's corner. Indicators you already have keep their own sizes.
- Questie's tracker: it now follows the Quest Tracker page's settings: Width or Match The Minimap's Width, Height, Text Size, Header Text Size, Nearest Quest First and Reset Position. Dragging its corner sets Width and Height. Questie's own sizes come back when MelloUI's look or Quest Tracker is switched off, and the settings Questie's tracker has nothing for are greyed out while it lists your quests.
- Questie's tracker: a leveling guide's steps no longer vanish when you have no quest. They stand on their own in the Quest Tracker's place until Questie's tracker shows again.
- Zygor Guides: its steps now show on the Quest Tracker and Route follows them, as with RestedXP, with Zygor's own window and arrow tucked away. Until now this only worked after typing /route zygor on. Its switch is on the Addons page, where Show its own arrow too keeps Zygor's arrow beside MelloUI's World Marker, and with more than one guide on, the question at login lists Zygor too.
- Nameplates: the cast bar in a fight now stands where the Nameplate Designer's preview shows it. With Own Plate Size on, or the cast bar moved on the preview, it lay behind the health bar. While you have not changed it, the preview now shows the game's own cast bar layout.
- Nameplates: the Cast bar has a tab of its own on the Nameplates page, with a new Height slider for the preview and every enemy plate alike. Game's keeps the height the game gives it.
- Nameplates: a new Threat Colours By Role switch on the Health bar tab colours an enemy's health bar in group fights by its threat on you. Tanks see the mobs they hold, are losing and have lost; healers and damage dealers see the mobs close to turning on them and the ones that have. Green, amber and red to start, each with a colour wheel of its own.

## 2.1.52

- Quest Moments: the game's yellow quest lines in the middle of the screen become moments. An item picked up counts up in a gilded ring and flies to its line in your quest tracker, a finished objective closes its ring with a flare of light and a tick, and a finished quest lands a gilded crest with its title. Each can be switched off on the Animations page.
- Quests: MelloUI's quests now come from Questie. With Questie installed, the map, the minimap, the Quest List and Route to a quest use its quest data. MelloUI no longer ships quest data of its own.
- Quests: without Questie, no quests are shown. The map's layers page and the Quest List say so, with a Get Questie button that opens Questie's card on the Addons page.
- Addons page: Questie's switch is now named MelloUI's look. On, Questie's quests wear MelloUI's look. Off, Questie shows its own icons and its own tracker, on MelloUI's map too, and the Quest List and Route to a quest keep working.
- Quest List: quests that Questie does not know are no longer listed, and the Attunements view is gone. So are the map options Include Givers You Are Done With and Hide Grey Quests: with the quest givers being Questie's, its own settings decide both.
- Route: the First: loot line, for an item a quest needs before its objective, is gone. It came from MelloUI's own quest data.
- Map: with Questie, every quest ! and ? on the map is Questie's, in MelloUI's look: its quest givers take the place of MelloUI's own, so Questie's quest level options decide which quests show. The map's Quest givers switch shows or hides them, pointing at one shows its quests, and clicking one sets Route's way there. Zoomed out past a zone, the map no longer shows MelloUI's own pin for each quest in your log.
- Configurator: Buffs & Debuffs, Chat and Quality of Life line up with the other categories in the side list: evenly spaced, with a small icon and a gold name like theirs.
- Configurator: a label or its "also ..." tag no longer runs under its slider or dropdown, and rows and lists whose text was cut short show it whole now.
- Configurator: on Buffs & Debuffs, Icon Size is hidden while your buffs hang under the player frame, where it did nothing. On Nameplates, the combo points' Offset sliders give way to the preview's Place once you drag them there, and the CC icon and Quest icon have one Size slider each.
- Nameplates: the CC icon, the Quest icon, the Threat line and the Combo points have one switch each. The preview no longer offers a second Show or Hide for them, and one hidden there before stays hidden by its switch.
- Party and raid frames: an indicator group taken off the frame comes back at its place with its settings, a new indicator no longer lands on the name or the health text, and removing an indicator on the preview keeps the Indicators tab open.
- Questie's tracker: the gold line under its title no longer runs through the first zone's name, and the panel's gold rim stays on the screen where the tracker touches the screen's edge.
- Questie's tracker: where you have not moved it, it hangs under MelloUI's minimap, so a taller minimap or a second row of Services buttons no longer lies over it.
- Questie 12.9: its quest givers and other icons show on MelloUI's map again. Questie 12.9 shares its map pins in a new way, which MelloUI did not find.
- Map: a quest opened from the quest tracker or the map's search now shows its page when the map's panel was left on the Quest List, the layers or Dungeon Info. Before, the map opened and the page stayed hidden.
- Map: places you explore while the map is closed now show as explored the next time you open it.
- Map: explored areas stay inside their zone's outline, so they no longer cover the neighbouring zone's art, and the art at a zone's border no longer changes as you pan across it.
- Installer: a brand-new character now gets the installer once its intro cinematic is over. Before, the game closed it as the intro ended and it was never offered again.
- Addons page: on a new install, a Use with MelloUI switch turned off before the first /reload or logout is kept now. It was lost before.
- Bags: with the Collapse Arrow on, the backpack stays still when the bag bar folds or opens, and the key ring fits a vertical bag bar.
- Restock: a new Fill All Ammo Bags switch on the Restock List's Ammo page keeps your quivers and ammo pouches full, with no amounts to set. A single arrow or bullet on the list now goes up to 2000, and the Ammo page lists the best ammunition first.
- Game Menu: with Polestar, its button and the MelloUI button no longer share a row, so both can be clicked.
- French: the map, Dungeon Info, the quest tooltips, Services, Restock and Discard are translated now, and the Quest Tracker follows a language change at once.
- Action Bars: MaxDPS's spell recommendations now light up MelloUI's action buttons, the controller's bars too. MaxDPS has its card and switch on the Addons page.

## 2.1.51

- Dark Mode: the minimap's tracking and calendar icons stay bright instead of turning dark.
- Dungeon Info: Ctrl+Click on an item tries it on and Shift+Click links it in chat. In 2.1.50 both did nothing.
- Chat: in the Minimal view, the Combat Log's My actions and What happened to me? tabs no longer cover its first lines, and a bar shows its loading progress, like the game's.
- Minimap: with Questie, the minimap looks as it does without it. No second ! or ? beside the game's own quest marks, no extra quest or town icons of Questie's, and its objective icons no longer come back as you move.
- Discard: a new Trade Goods Too switch lets cheap crafting materials like light leather or boar meat go too, and the button's tooltip now says what a left-click does.
- Restock: the way to a shop for drink, food or ammo passes by shops that only sell worse than you carry. A shop with only worse says so on screen.
- Action Bars: the pet, stance and possess bars follow a smaller Icon Size from Edit Mode, so their icons no longer lie over each other.
- Addons page: Follow The Arrow, Azeroth Pilot Reloaded, Guidelime and FlowUp are listed now, and the guides' cards have Show its own arrow too, beside the World Marker.
- Route: with Offhand on two screens, the World Marker's arrow and wisp and the Level Up card's wisp center on your character's screen, not between the screens.

## 2.1.50

- Map: the world map stays smooth however many quests you carry: no pause on open and no grey map at the middle zooms. The quest areas look exactly as before.
- Restock: every row of the shopping list at a merchant has a tick box. Untick an item to skip it there and at every shop until you tick it again.
- Restock: drink, food and ammo of a lower level than the best you carry are no longer offered, and the list says what it left out.
- Discard: a new Consumables Too switch beside Discard Button lets food, drink, potions and other consumables go too, never what your Restock list keeps.
- Discard: right-click the Discard button to always keep the item it would throw away. The Restock List's new Never Discard page lets one go again.
- Discard: with AHledger, an item is worth its auction price when higher, and at a vendor Sell skips what sells for clearly more at auction. AHledger has its switch on the Addons page.
- Minimap: with Questie, its own quest icons no longer show beside MelloUI's quest marks on the minimap.
- Minimap: RareScanner's rares, treasures and events wear the same look as on MelloUI's map, also right after a reload. With MelloUI's map off, both show RareScanner's own icons.
- Minimap: while MelloUI's map shows Flight masters, the minimap shows the same flight master icons, the ones you have not learned paler, and hides Questie's.
- Widgets: Ctrl+Click the item on the Loot Rolls card to try it on in the dressing room, and Shift+Click to link it in chat. Dungeon Info's loot works the same way.
- Widgets: the Crafting card's time now counts down the whole stack you asked for, not only the item being made.
- Quest Tracker: a new Nearest Turn In check mark beside the Nearest Quest First arrow follows the nearest quest ready to hand in, then the next one. Needs Route.
- Services: hunters get a Stable Master button that leads to the nearest stable master. With Round Icons off, the buttons now keep a small gap instead of touching.
- Chat: a new Fake Link Warning catches links dressed up as something else, like a Community invite written as an item. Its words turn grey with a red FAKE LINK, a click opens nothing, and pointing at it says what it really is.
- Chat: clicking a Community invite in the Minimal chat or the whisper window no longer gives an Action Blocked error. It says that invites open from Guild & Communities.
- Languages: more of the bag window, the profiles, Restock, Discard, Services and the copy window is translated (French so far), and switching language no longer doubles a page's heading.

## 2.1.49

- Gamepad: MelloUI works with a controller in the game's Gamepad mode: its windows, the configurator and their lists are walked with the D-pad, with the controller's buttons shown.
- Gamepad: MelloUI's map opens on its quest list; the left stick moves the map's cursor without walking you, and the D-pad switches between the map and the quests.
- Gamepad: the action bars show the game's controller bars in MelloUI's look; hold one trigger or both and that bar grows. Bind and Edit Action Bars work as in the game.
- Gamepad: each part of the controller bars moves on its own in Edit Layout, and your Action Bars 1-4 are copied to the controller's bars once, into empty slots only.
- Gamepad: in MelloUI's bag window A picks up, X uses or sells and Y opens More: Bind to Action Bar, Split Stack, Destroy Item and Feed to Pet.
- Gamepad: the controller's Game Menu opens MelloUI with Triangle.
- Bags: the Bags by Kind switch is now called MelloUI Bag Window, which is what it turns on and off.
- Bags: with Baganator, Bagnon, ArkInventory or BetterBags installed, MelloUI's bag window steps aside, so B opens one bag window. The Addons page lists them, each with its switch.
- Chat: the whisper window now keeps your Battle.net friends' conversations over a logout too, and answering still reaches them after you log in again.
- Minimap: quest objectives look the same as on MelloUI's map, with the glowing quest areas, the same icons and a dot for each spot, and they show right after you log in.

## 2.1.48

- Minimap: the tracking and calendar buttons on the minimap's top bar take their clicks again, instead of opening the world map.

## 2.1.47

- Profiles: a /reload or a login no longer switches your Edit Mode layout back to Modern; your character keeps the layout you picked.

## 2.1.46

- Profiles: each character now keeps its own profile and gets it back at login, so setting up an alt no longer changes your main. A new character starts with a copy of the one last used.
- Profiles: your changes are saved into your character's profile as you play, at every logout and /reload, so loading it later never brings back an older copy.
- Profiles: a profile now carries your Edit Mode layout too, so the action bars, bags and every frame you moved stand in the same place on every character that uses it.
- Chat: with the Minimal Chat View, the Combat Log tab now shows your fights as they happen, and closing the game's combat log filters no longer dumps old fight lines into it.
- Chat: the Combat Log tab has the game's two filters back as tabs over its lines, My actions and What happened to me?

## 2.1.45

- Custom Sounds: a new Your Sounds tab changes any sound, Level Up and Rare Alert included, to another of MelloUI's, the game's own, none, or a SharedMedia sound, your own files too.

## 2.1.44

- Configurator: a new Addons page lists the addons MelloUI works with: what it does with each, their links, who does which job, and a switch to stop MelloUI using one.

## 2.1.43

- Map: with RareScanner installed, its rares, treasures and events show on MelloUI's map as MelloUI's icons on a plate; the rim shows if you just saw one, haven't found it yet or are done.
- Minimap: RareScanner's icons on the minimap wear the same look.
- Rare Alert: a rare RareScanner finds comes up in MelloUI's Rare Alert with its place; RareScanner's own alert button is switched off once, switch it on in RareScanner to keep it.
- Map: with Questie installed, its objective icons (swords, sacks ...) no longer show over MelloUI's quest areas and marks; MelloUI now knows Questie's icons by their kind, not their picture.
- Map: Questie's flight master icons stay hidden while the map's Flight masters layer shows MelloUI's own.
- Map: quest areas that touch now show one outline instead of a stack of rings; each objective keeps its marks where it is done, and hovering a mark shows its own area inside.
- Minimap: quest areas that touch show one outline there too, and hovering a quest mark lifts it and shows its own area, as on the map.

## 2.1.42

- Map: a Fog Of War option keeps the places you haven't explored hidden on the map, as on the game's own world map, until you walk there.
- Chat: the whisper window now stays on top of other windows, like the map and the bags, while it is open.
- Chat: right-click a person in the whisper window to remove that conversation, or all of them; they are gone from the saved history too.
- Chat: the whisper window lists every conversation the first time it opens after logging in, not only the first two.
- Swing timer: Swing Ring Width (Thin, Medium, Thick) and Swing Ring Colour options for the ring that fills round the swing badge; the part still to fill is now a dark track, easier to see.
- Edit Layout: the game's own swing timers no longer show there while MelloUI's swing badge takes their place.
- Dark Mode: an action button's gold frame for an active stance or a queued spell stays bright, as do its pressed, hover and out-of-range frames; only the plain frames darken.

## 2.1.41

- Map: a Map Coordinates option shows your coordinates in the line under the map, and the mouse's while it is over the map.
- Minimap: a Minimap Coordinates option shows your coordinates under the minimap, and the mouse's in gold while it is over the minimap. It takes the place of Hide Minimap Coordinates.
- Dark Mode: gold words no longer darken with it, like the MelloUI button in the Game Menu, the chat's headers and the map's quest counts; only the frames and backgrounds darken.

## 2.1.40

- Bags: the new Reagent Bag With The Bags option shows the Reagent Bag's items in your bags' one view, its slots in lime and its free slots counted in an Empty slot of their own.
- Chat: the short channel tags (G, P, R ...) wear the game's own chat colours, and with Short Channel Tags on the Minimal Chat View's headers show only the tag.
- Chat: a Chat Timestamps option on the Chat page sets the game's own chat timestamps, None hides them; the Minimal Chat View follows it.
- Chat: a Copy button on the whisper windows puts the whole conversation in a window to copy, links and long messages included.
- Map: the first time you open the map after logging in, it shows your current zone (a city's own map in a city) instead of the whole world.
- Map: Krol'dok Stronghold's entrance (levels 40-45) shows in the Riverglades, at the cave west of the fortress, and Route takes you there.

## 2.1.39

- Quests: with Questie installed, the Quest List, its map pins, the objective marks and Route use Questie's quest database for the newest quest data; MelloUI's own fills any gaps.
- Quest List: with Questie installed, a quest you cannot take yet (an earlier quest, a breadcrumb, a spell or a profession first) waits in the list, no longer shown as ready.
- Map: with Questie installed, MelloUI's quest givers, objective marks and quest areas stay and Questie's icons of the same kind hide, no more double icons; its others wear MelloUI's pictures.
- Map: an Icons slider in the map's title row sizes every icon on the map, from 50 to 200 %, Questie's too.
- Map: with Questie installed, hovering one of Questie's icons no longer lists the quests MelloUI's own marks already show nearby (a dungeon's quests at its entrance).
- Map: more colour in the quest tooltips: a mob's name red, an NPC's green, levels in their difficulty colour, and an objective's count red until done, green once done.
- Quest Tracker: each quest's XP beside its name (Quest XP).
- Quest Tracker: with Questie's tracker on, MelloUI's steps aside and Questie's wears MelloUI's look (panel, gold headings, fonts, buttons); never both at once.
- Quest Tracker: with Questie's tracker in MelloUI's place, its quests stay open in dungeons: Questie's Minimize In Instances is switched off once; switch it on in Questie to keep it.
- Quest Tracker: with Questie's tracker on, a leveling guide's steps (RestedXP, Follow The Arrow, APR), and tracked recipes where Questie lists none, dock under it in MelloUI's look.
- Quest Tracker: each quest in Questie's tracker carries MelloUI's quest mark, on any Questie version: a click follows it with Route, a right-click opens Questie's menu.
- Quest Tracker: with MelloUI's map on, a click on a quest in Questie's tracker opens it in MelloUI's map and its quest log, and Questie's Show on Map opens MelloUI's map.
- Nameplates: with Questie installed, its own quest icons over the plates are switched off once for MelloUI's Quest Icon; switch them on in Questie to keep them.

## 2.1.38

- Chat: shift-click an item, spell or quest to link it in MelloUI's whisper window and whisper popups, as in the game's chat box.
- Action bars: the stance bar's backdrop fits the stances you have again, instead of the width of ten buttons.

## 2.1.37

- Bags, Fight History and the Restock list: drag the title bar to move them and the grip in a corner to size them (the bags: the columns), like the map.
- Chat: the Minimal Chat View's channel list folds to its icons (the small handle on its edge, or Channel List As Icons on the Chat page), leaving more room for the messages.
- Supporters page: the names now hang on three animated banners, one for each tier, with MelloUI's Patreon and Discord in a copy box.

## 2.1.36

- Map: drag the grip in its bottom-right corner to size the map (the quest log beside it keeps its size), and drag its title bar to move it, no Edit Layout needed.

## 2.1.35

- Minimap: while a herb or ore addon scans the minimap, your buffs beside it no longer jump to the screen's edge, and the minimap's frame always comes back after the scan.

## 2.1.34

- Minimap: with a herb or ore addon that scans the minimap (NodeSight and the like), MelloUI's minimap frame no longer follows your cursor; it hides with the map during each scan.

## 2.1.33

- Oldschool: the painted look no longer switches off after an update when CurseForge brings MelloUI before MelloUI_Oldschool; any Oldschool from the same 2.1 series fits.

## 2.1.32

- SharedMedia (a test: try it and tell us how it goes): fonts, bar textures and backgrounds from SharedMedia packs show in MelloUI's lists, also from packs that load after MelloUI.
- Tooltip: a Border choice for the Dark background: Dark, the game's own, none, or a SharedMedia border. SharedMedia backgrounds work for tooltips, the chat and party and raid frames.

## 2.1.31

- Dark Mode: tooltips keep their gold titles and hints readable: the map's cities and dungeons, the Services bar, reminders, the Quest Tracker and the rest.

## 2.1.30

- Buffs & Debuffs: a page of its own. Buffs and debuffs stand apart, each with its own size and rows; pick an Anchor, and Free ones show in Edit Layout at once.
- Configurator: Animations, Buffs & Debuffs, Map and Supporters have icons of their own in every skin.
- Route: following a guide such as Polestar no longer gets stuck leading to an earlier step until a /reload when the game refuses a step's map pin.
- Party and raid frames: a member who comes back into range is no longer left faded until the fight ends; the fade now follows them in and out of range as they move.
- Impact Effects: hits flash on your target's nameplate in dungeons too, where the game hides how much a hit did.
- Nameplates designer: your plate size and the parts you placed stay after a /reload, on the plates already on screen too.

## 2.1.29

- Edit Layout: an element the game hides (the Tooltip, the loot window ...) shows with one click on its eye in the Elements list, and with Show all; it took a double-click before.
- Installer: Keep my layout now keeps your own Edit Mode layout; MelloUI's layout went in all the same.
- Dark Mode: the map's tooltips stay readable, and the boat and zeppelin lines and quest areas on the map keep their colours.
- Nameplates designer: the elite icon is a part of its own to drag, size or hide; moving the raid marker no longer takes the elite icon and the enemy's buffs with it.
- Nameplates designer: changes now show at once on the plates already on screen.
- Chat: the Minimal chat takes clicks again (its lines, links and the Copy Chat button); since 2.1.24 a hidden chat window could cover it.

## 2.1.28

- Reminders: Which Buffs (Widgets tab): switch single buffs off, each with its own switch for you and one for the group, so you are only reminded about the ones you want.

## 2.1.27

- Micro menu: moved to a place of its own, it no longer jumps back (after a vehicle, or when the action bar shows again), and its Edit Layout size now applies to the buttons.
- Maps: quest givers and turn-ins in Stormwind, Light's Hope Chapel, Lakeshire and Mulgore now sit where they stand (Sprite Jumpsprocket in the Dwarven District), as the route shows.

## 2.1.26

- Bags: items in a special bag (a mining bag, an herb bag, an ammo pouch, a quiver ...) wear that bag's colour, and the window's foot lists those bags with how full they are.
- Bags: your own kinds can hold several rules: an item matching any one of them goes in the kind (one Profession Tool kind for mining picks and fishing poles).
- Personal Display: Track By Name (Big Cooldowns' tab): type any buff or debuff, like Fingers of Frost, to see it in the Tracked Spells row while it lasts on you.

## 2.1.25

- Bags: items in MelloUI's bag window no longer get blocked with "MelloUI took an action reserved for the Blizzard UI": its item buttons are never made during a fight.

## 2.1.24

- Chat: a Copy Chat button shows at the chat's top right corner while your mouse is on it; it opens the tab's lines in a window to copy, each with its time.
- Personal Display: Tracked Spells (Big Cooldowns' tab): tick your class's spells, like Weakened Soul or Renew, to see them under the bars while they last on you.
- Nameplates designer: drag and size every part of the enemy plate (cast bar, buffs, debuffs, level, raid marker, icons) and set its own width and height; overlaps are outlined red.

## 2.1.23

- Maps and Route: the entrance of Excavation Site: Wetlands now sits at the dwarves' dig camp east of Whelgar's Excavation Site, where its portal stands.

## 2.1.22

- Party and raid frames: members standing near you no longer look out of range; a member fades only when the game has measured them as too far away.

## 2.1.21

- Click-casting: Clique and other click-cast addons now work on MelloUI's player, target, focus, target of target and pet frames, its party and raid frames, and the Personal Display.
- Chat: Parchment now works with the Game Windows chat view too, in all three skins: the chat windows on parchment, their lines in dark ink.
- Dark Mode: parchment is no longer dimmed (the chat, the Quest Tracker, tooltips, windows and pages), so its dark ink stays readable.

## 2.1.20

- Animations: a new Animations page (The look) holds every animation MelloUI plays, with Reduce Motion on top and a tab for each place they play: frames, nameplates, bars and windows, travel.
- Animations: press Play beside an animation to see it once before you choose.
- Swing Badge: the gold ring round your weapon fills up as your next swing nears.
- Personal Display: the Big Cooldowns are square in the display's gold rim, their seconds drawn and coloured as on your debuffs on the nameplates (shown even with Percent And Spell Text off).
- Personal Display: with Over The Personal Display, the swing badge and the Big Cooldowns share one row on the bars, the badge in the middle and the cooldowns beside it.

## 2.1.19

- Nameplates: the swing badge shows in the nameplate preview, with a Swing Badge Size setting from 50 to 200 %.
- Nameplates: Only My Debuffs for your debuffs on enemy nameplates (on by default).
- Nameplates: your debuffs on enemy nameplates no longer show a clock sweep, and their numbers are coloured by the time left, red under 5 seconds.
- Nameplates: the combo points can be moved with a horizontal and a vertical offset.
- Nameplates: the nameplate preview shows the enemy's name centred above the bar, as the plates do.
- Personal Display: Over The Personal Display puts the swing badge centred above the display instead of on your target's nameplate.
- Action Bars: class flyouts such as the hunter's Aspects, the warrior's stances and the druid's forms open on MelloUI's action bars, and their spells cast.
- Action Bars: the game's hidden stance, pet and possess bars no longer take clicks where they stood once MelloUI's bars are moved (thanks, Baine).
- Map: inside a battleground, the map shows you, your group and the battleground's flags.

## 2.1.18

- Restock List: now a catalogue by kind (drink, food, ammo, potions, elixirs, scrolls, poisons, reagents) with a search: tick each item to keep and set how many.
- Restock: hunters can keep pet food by diet (meat, fish, bread, cheese, fruit, fungus), and the list holds 40 lines.
- Fixed: the text in MelloUI's search and input boxes starts at the left again instead of the middle.

## 2.1.17

- Fixed: keys bound in Keybind Mode in place of a default key, such as those of action bar 1, now stay after logging in again.
- Fixed: inside a battleground, MelloUI's map opens on the battleground's own map, with you and your group on it.
- Fixed: dead players and ghosts no longer keep a debuff or threat glow around their frames.
- Route: a Follow Guide Addons switch (Route > General) turns off showing RestedXP's and other guides' steps in the Quest Tracker.
- Glowing Bars now lights MelloUI's own action bars and stance bar in every skin, instead of the hidden game bars underneath.

## 2.1.16

- Fixed: in dungeons, the target of target and other unit frames no longer keep showing an old name.
- Fixed: party, raid and other unit frames now show empty health and power bars for dead players and ghosts.

## 2.1.15

- /mellobug's report now also shows how the bag buttons were made, to help track down items the game blocks in the bags.

## 2.1.14

- Fixed: the target of target's and focus target's health and power bars no longer look dark when a bar texture is chosen.

## 2.1.13

- /mellobug's report now shows what led up to a blocked action, to help track down items the game blocks in the bags.
- Fixed: asking a guard for directions now puts its marker on MelloUI's map.
- Fixed: a kind's settings low in the Bags by Kind list are no longer cut off: the list grows with them and scrolls with the page.
- The target of target frame now shows in every skin: MelloUI switches the game's setting on, and the frame appears after your next /reload or login. The Target page has a switch to turn it off.
- Fixed: with the Default skin, the whisper window opens without a Lua error and has the game's look again.
- New: Detach From Portrait on the Reminders page gives the reminder button its own place, moved in Edit Layout.
- Fixed: the reminder button's line and extra buttons no longer run off the screen: they open on the side with room.

## 2.1.12

- Fixed: on Chinese, Korean and Russian game clients, the floating combat text and the names above characters no longer show as squares.

## 2.1.11

- UI Shade: the Personal Display now follows it, with a switch of its own and the Shade Strength slider.
- The glow under icons on the maps and the minimap is now always on: it no longer depends on UI Shade.

## 2.1.10

- Fixed: Zygor Guides could not start with MelloUI 2.1.9 ("ERROR initializing"). It starts again.
- New: Separate Debuffs, on the Buffs page. Your debuffs get a block of their own, with their own place in Edit Layout and their own size and rows.
- Fixed: with MelloUI's buff icons off, the game's Buffs bar can be moved in Edit Layout again.

## 2.1.9

- New: Look > Colours has a colour wheel for every class, each power (mana, rage, energy, focus) and NPC standings. Your colours show on MelloUI's frames and bars, in chat, tooltips and the damage meter; the game's own windows keep theirs.
- Bars > Action Bars: the switches for the shadow behind your bars now sit under a heading that says so, Backdrops And Shadows, and the search finds them by "shadow" too.

## 2.1.8

- Fixed: the Names setting (such as Name and initial) did nothing in the Minimal chat view and the whisper window. They now show every player's name in the form you picked, the lines already there too.

## 2.1.7

- Fixed: MelloUI's map kept showing a quest's "?" after you handed it in. Its quest marks now follow your quest log: quests taken, ready and handed in.
- The Quest List is up to date with the live server: 2 new quests in The Drowned City, corrected levels on 52 quests, and The Drowned City's quests show its name instead of a number.
- Fixed: Voice Over stayed silent when another addon, such as a levelling guide, accepted or handed in a quest the moment its window opened.

## 2.1.6

- The Unit Frames, Nameplates and Action Bars switches now turn off everything MelloUI shows there: with one off, that part is the game's own again (values, portraits, buffs, debuff and cooldown icons, bar textures, effects, MelloUI's own bars), while every other feature keeps working.
- New: an Action Bars switch on the Bars page. "Unit Frame Tweaks" and "Nameplate Tweaks" are now called Unit Frames and Nameplates.

## 2.1.5

- Fixed: quest givers' marks on MelloUI's map no longer show as stretched yellow blobs.

## 2.1.4

- Fixed: on Oldschool's frames the power bar now keeps a small gap under the health bar (player, target, focus, pet and party), and the target's and focus's power bar no longer reaches past the health bar on the far side.
- Fixed: the Backpack's and the Reagent Bag's tabs beside the bag window showed no icon.
- MelloUI's map shows Questie's quest givers, turn-ins and objectives in MelloUI's own icons, in every skin, instead of Questie's stretched ones; a quest the map already shows appears once.

## 2.1.3

- Fixed: after a level-up the micro menu moved away from the place you gave it in Edit Layout, until Edit Mode was opened. It stays in place now when the game shows a new button.
- Outlined Text's description names everything it outlines again: the zone text and the messages in the middle of the screen too, while Text Shade is on.

## 2.1.2

- Fixed: Russian, Korean and Chinese letters showed as boxes in MelloUI's own texts: Combat Text, the zone's name, the Quest Tracker's headings, window titles and the frames' texts. They draw in the game's own letters for those alphabets now, next to MelloUI's fonts.

## 2.1.1

- The frame previews in the configurator stand on the left, with room around the frame and its parts under it; the settings sit beside them in one column. A tab without a preview keeps its two columns, and the Bars preview stays across the page for its twelve buttons.
- Escape in the configurator goes one step at a time: it closes an open list or panel first, then lets go of a picked part, then clears the search, and only then closes the window. Edit Layout opened from the configurator brings you back to the page you were on when you leave it.
- The configurator's search finds the words players use too (color, alpha, transparency, hotkey, hp, castbar, absorb, overshield, bigger ...), and the row it opens is ringed in gold for a moment.
- A tab that waits on a switch somewhere else has a button that takes you to it. Links to settings of the other skin (Oldschool's window borders, the chat's parchment) stay hidden while they don't apply, and the Fader no longer lists action bars the game's Options turned off.
- Settings that live on another page no longer look like a row of their own: each section ends with one line of small chips ("On Look: Border Opacity: 100%, UI Shade: On"). A click on one opens the setting, and that page shows a Back button to where you were.
- The configurator's side list starts with Home, shows Chat and Quality of Life as plain entries instead of groups of one page, has a thin scroll bar, and its tooltips open to the left so they no longer cover the page.
- The Player preview in Unit & Group Frames shows your own character: your name, level, class colour and portrait. Target, Focus, the pet and the group keep their stand-ins.
- Look > General has a Settings Window Scale slider (90 to 130 %) for the settings window, the same size Edit Layout gives it. A drag takes effect when you let go, and the window never grows past the screen.
- Page subtitles and the settings' helper lines are at the full text size.
- Map and Dungeon Info share one Map page: Dungeon Info is its second tab, with its own switch on top.
- A spell group dropped on the frame in the Designer brings its settings into view.
- The fake raid shows 5, 10, 25 or 40 members: Size buttons beside "Show the fake raid on screen" in the Designer. The Preview's Raid Fight shows as many.
- Edit Layout: Grid, Snap, Dim the world and Coordinates are in one View menu on the bar, each by name with its switch, with the grid spacing and the gap between snapped elements as sliders there. An element's options box stays on the screen when it grows.
- Deleting a profile, and the Fader's Fade Everything and Fade Nothing, now ask first.
- A tab waiting on another setting's choice (Chat > Whispers, Voice Over > Voices) has a button to it too. Settings that do nothing in your setup stay hidden: the painted chat's Border Opacity outside Oldschool, the game's chat tab options with the Minimal Chat View.
- Fixed: the Chat text font picked on Look > Fonts now reaches the Minimal Chat View's lines.
- Fixed: under the Default skin a ticked box shows the game's whole tick, not only its long stroke.
- Fixed in the configurator: a long label no longer runs under its slider, a switch's cog opens its panel inside the page and shows on Oldschool's parchment, another tab opens at its top, and the Cast Bar tab no longer says "Nothing to set" twice. Oldschool > Frame Art names its two Elite and Rare Marks and its unit frames' UI Shade.
- Edit Layout: the bar's buttons keep their tooltips away while their list is open, and Share's text window lies over everything and is the first thing Escape closes.
- The map, Dungeon Info and the installer, opened from the settings, bring you back to the page you were on when you close them, and Keybind Mode started from Edit Layout brings you back to Edit Layout.
- The Windows page lists only the windows that have settings in your skin, and tabs of one or two settings are part of their page's first tab (Route's Flights, the Quest Tracker's Objective Tracker, Chat's Messages and Whispers).
- Dark Mode no longer darkens the settings window. UI Shade's Chat, Bags and Event Widgets show only with Oldschool, whose painted pieces they shade; with the Minimal Chat View the chat's Background offers Dark and None.
- Values' Position and Offsets now also move values you dragged on the frame preview, keeping their size.
- Spell groups for every class: one party and raid indicator layout for all your characters, every group holding every class's spells (your own first; Anyone's shows other players' too), and a spell you switch on or off is your class's own tweak. Each character's earlier layout is kept: Copy from in the Designer brings it back.
- Empty action bars show their empty slots while the settings or Edit Layout are open, so a bar you switch on can be seen and filled.
- Fixed: the Whispers tab's yellow light stayed on over its icon; it lights once for a new whisper, the count stays.
- Fixed: Holy Nova, Prayer of Mending, Holy Shock, Earth Shield and Healing Rain show their heal effect on your party and raid frames, at every rank. Holy Shock cast at an enemy shows nothing on your own frame.
- Fixed: clicking a button on the Stance Bar (a Rogue's Stealth, a Warrior's stance, a Druid's form), the Pet Bar, the Possess Bar or Action Bar 1's page arrows only lit it up while the game casts on key down; it acts again.

## 2.1.0

- Edit Layout: Revert puts one element back where it was when you opened Edit Layout, and Default place puts a game element back where the game puts it, as Edit Mode does.
- Edit Layout: a Layout list in the bar to switch Edit Mode layouts and to make, copy, rename, delete, import and share them. A change shows after a /reload.
- Fixed: your other characters are asked again whether to use MelloUI's Edit Mode layout. Since 2.0.0 only Oldschool asked, so with the Modern or Default skin the others kept the game's own layout under MelloUI's windows.
- Fixed: when the game turns MelloUI's Edit Mode layout down, the installer says so in the chat and over the Keep countdown instead of finishing quietly.
- The game's Edit Mode tells you when it still shows your layout from before a MelloUI change: close it without saving to load the change. /mello layout apply says when a /reload is needed.
- New: /mello layout check, a report of your Edit Mode layout to copy and send when it does not look right.
- Fixed: MelloUI's Edit Mode layout now goes in on every screen and UI scale, from the installer and from every profile load. Where it can't fit exactly, it is fitted as close as the screen allows and the installer says which parts overlap; it never leaves the game's own layout.
- Fixed: loading a profile on the screen it was made for now offers MelloUI's Edit Mode layout when it is not the active one, so the action bars, the experience bar, the bags and the micro menu go where the profile places them.
- Fixed: a change in Edit Layout while the game's Modern or Classic preset is active uses MelloUI's copy of it made before, instead of making another copy ('Modern (MelloUI) 2', '3' ...) each time.
- Edit Layout: switching, making or deleting an Edit Mode layout from the Layout list, or saving into a copy of the game's preset, now takes effect with the list's Reload now button (the game switches layouts only with a reload).
- Edit Layout: drop one of the game's elements snapped against another and it attaches to it, as in Edit Mode: it follows the other one after a /reload. Its box says what it is attached to, with Detach.
- Edit Layout: the game's damage meter's Frame Width and Height show at once while you change them.
- Edit Layout: the player frame's box takes in the damage meter's tab on its side, so it moves and snaps with the tab; under Oldschool the party frames' box reaches over their tabs too.
- Default skin: the player frame wears the Forever client's own high-resolution pictures (the frame, its class-resource and vehicle frames, the rest glow and the level circle), so it stays sharp when scaled up.
- Loading a profile made on a screen of another size or shape offers Fit to this screen, so a shared layout lands right on your screen. A saved profile remembers the screen it was saved on.
- A Supporters page in the settings, under Profiles, lists the people who help keep MelloUI going. Thank you, all of you!
- The map zoomed out to the whole world shows the capitals with a gold seal and their name, the boat and zeppelin docks, the dungeon and raid entrances and your quests. Towns show as small seals once you zoom into a continent.
- Every boat and zeppelin connection is drawn on the map as a soft gold trail from dock to dock.
- Map pins of one kind that touch become one with a count; click it to zoom in. The map's layers menu can hide Cities and towns.
- Dungeon maps: inside a dungeon or raid the map opens on its own map, with Dungeon Info's bosses and loot beside it. The classic dungeons and raids show Blizzard's own drawn maps; Forever's own dungeons (City of Dalaran, Ruins of Lordaeron, Hall of Thanes, Excavation Site) the fan-made maps of Santiago Reyes, used with his kind permission. From outside, click a dungeon's door on the map or its row in Dungeon Info to see its map. Turn it off on the Map page (Dungeon Maps).
- Dungeons of several floors or buildings come in floors, named as the game names them (Blackrock Depths: Detention Block and Shadowforge City; Scarlet Monastery's Graveyard, Library, Armory and Cathedral). Pick one above the map; the map opens on the floor you stand in and follows you into the next.
- The map window shows the whole map with a panel beside it, never over it: your quest log (with the Quest List), the map's layers and Dungeon Info. A column of round buttons between them picks one; click the lit one to fold the panel away and the window narrows to the map. The layers are a page of switches with their map icons, grouped Quests, Travel and People and more.
- Zephras Isle is on the map: its land, its name from the widest zoom, its docks and quest givers, and the airship trails from Alterac and Mulgore ending at its docks. Your arrow, Find me and the search work there too. Its airships are called airships and wear the zeppelin pin, and its villages Shen'dar, Valanaar and Thendal show as towns.
- Each capital on the zoomed-out map wears its own emblem in its seal: Stormwind's lion gate, Ironforge's mountain gate, Darnassus's tree under the moon, Orgrimmar's spiked gate, Thunder Bluff's mesa, the Undercity's ruined tower.
- The map's icons follow the skin: the game's own map pictures under Default (the dungeon and raid doors drawn bigger), the painted ones under Oldschool. Switching the skin with the map open updates every map icon at once.
- Oldschool: a lit square button glows square, no longer round.
- Oldschool: the action bars keep their painted frames after a log-in, a reload or a profile load (they showed Modern's frames until hovered).
- Route follows Polestar's guide steps too: its step in the Quest Tracker, its spot on the map, one arrow and one route on the minimap at a time.
- With Polestar on, its own features go first: MelloUI's matching ones (selling, repairing, its guide's quests, the corpse run, rare alerts, the flight map's help and a few quest marks) step aside while Polestar's are on.
- The map shows Polestar's step: the goals it does not show yet, as its own objective marks and areas; a click leads there.
- A guide's new step always shows its own title in the Quest Tracker.
- Quest marks on the minimap show their objective when you hover them, as on the map.
- Route: on a quest that needs an item first, the World Marker points where the route goes, the item's source, also after picking the quest in the Quest Tracker or passing the spot (Marla's Last Wish).
- Level Up Card: it has its own place at the top of the screen (it no longer moves with the on-screen notices), moves in Edit Layout as "Level Up Card", and is bigger, with everything inside it.
- Personal Display: the shield column keeps each shield's school colour and icon in a fight, after a /reload, a zone change and the Preview; the shields' amount always shows under it.
- Unit frames: your player, target, target of target, focus (with its target) and pet frames are MelloUI's own now, in every skin, with the same look and place, and the game's own never show through.
- Bars: the experience, reputation and honour bars and the bag bar are MelloUI's own now, in every skin, with the same look and place: Edit Layout and your profiles place them, and the game's own never show through. The bag bar's Vertical and Bags On The Other Side are in its Edit Layout box.
- Action bars: MelloUI's own action bars 1-8, in every skin, with the same look and places. Every setting in their Edit Layout box (orientation, rows, icons, icon size, padding, when the bar shows, empty buttons) changes the bar at once instead of after a /reload; in a fight it waits for the fight's end.
- The experience and reputation bars have a width in pixels, from 20 up to your screen's whole width, so they can match your action bars exactly.
- Action bars: the stance, pet and possess bars are MelloUI's own too, with the same look and places; their buttons cast through the game's own, in a fight too, and right-clicking a pet ability still toggles its autocast.
- The micro menu's place is MelloUI's own: Edit Layout, your profiles and the installer place it directly, and its buttons stay the game's own (their windows, alerts and tooltips as before).
- Fixed: Gains, the on-screen notice and the widget column stand where the layout made them on any screen shape: Gains no longer lands in the middle of a wide screen after the installer.
- Mello's layout is the new wide-screen arrangement: Action Bar 2 right above Action Bar 1, the party frames in toward the middle at the game's own size, the bag window on the right; fitted to every other screen.
- Keep My Layout also keeps where you put MelloUI's own parts in Edit Layout: Gains, the notice, the widget column, Combat Text, the meter, the Personal Display, the group frames.
- Fixed: the Personal Display's shield column keeps your shield's school colour and icon when you put it on yourself in a fight, whichever order the game reports it in, and stays down after the shield breaks.
- New: /mello shield, a report of the shield column to copy and send when it does not look right.
- The MelloUI button sits inside the Game Menu now, under Options, in the menu's own style.
- Party frames with portraits stand closer together (Vertical Spacing, Unit & Group Frames > Party, sets the gap), and the installer puts them at the game's own size instead of larger.
- Fixed: the installer said MelloUI Oldschool was switched off when it wasn't installed; now it offers the link to get it.
- Party and raid frames: a member out of your range fades to the Out Of Range Opacity (now 40%) in every skin, the portrait party frames and their pets too; a member in another phase counts as out of range, and one the game cannot range is judged by the interact distance out of a fight. The Designer's preview shows a member out of range.
- Shields on every health bar: your player, target, target of target, focus and pet frames, the party and raid frames and the Personal Display show a shield, striped, after the health and the incoming heals; a shield bigger than the missing health (an overshield) shows whole from the bar's far end, over the health.
- Party and raid frames: with MelloUI's on, the game's own never show, in any case (a fight, a roster change, a zone change, Edit Mode, a /reload). The portrait party frames are MelloUI's own now: the same look, steady in a fight, the members the game's own distance apart.
- Personal Display: an interrupted or failed cast no longer shows on the game's cast bar while the game's cast bar is hidden; the display's own cast bar says "Interrupted" or "Failed", even with its text off.
- Fixed: Dungeon Info's My Items no longer leaves your starred items over the dungeon list when you switch back to Dungeons or Raids.
- Fixed: the Quest List and the map's quest givers no longer show other classes' quests from Forever's own class quests (Zephras Isle's first class quests, Taming the Beast, Call of Fire and more): they go by the class the game gives each quest.
- Fixed: Dungeon Info shows each item in the quality the game gives it now, so Forever's changes show (Deathcharger's Reins is rare), and so will any the game makes later.
- Fixed: the World Marker no longer flickers out when a guide's next step is right where you stand, as when skipping through steps at one quest giver. A place set that close shows its marker; it counts as arrived once you have walked off and come back.
- Fixed: Dungeon Info lists each boss once. Blackfathom Deeps, the Temple of Atal'Hakkar and Gnomeregan showed most of their bosses two or three times.
- Profiles keep where everything stands: saving one stores the places of the action bars, the bag bar, the micro menu, the experience bars and every part and game element you moved, even the ones still following the game, and loading it puts them all back, Swing Timers' bars and the Level Up Card too.
- Fixed (Oldschool): a boxed Unit Frame Border (Single, Backdrop and the square styles) no longer runs through the name over the health bar, and its corner studs no longer sit on the portrait ring.
- Super-ultrawide screens (32:9): the installer and Fit to this screen put the chat, the meter, the minimap, the quest tracker, the micro menu and the bag bar in the screen's own corners instead of a narrower strip in the middle; the action bars and unit frames stay centred. Windows open at the screen's edges too. Installed before? Fit to this screen on the settings' Home page moves them.

## 2.0.0

- Heal and cooldown effects on the unit frames are bolder and play across the whole frame: the portrait and the bars each get their own part of the moment, and the gold border lights all round the frame, its top where the name is too.
- A heal bursts with a shockwave and stars flung off the frame, a heal over time seals onto the portrait, a shield's barrier closes round the frame in its own shape, Blessing of Protection stamps its crest onto the portrait, Lay on Hands drops a column of light, a resurrection unfolds wings behind the frame, a group heal runs through the group as a wave, Chain Heal bursts along the bars of every frame it reaches.
- Cooldowns: a roar sends square shockwaves out of the frame, a taunt springs a red !, Shield Wall, Barkskin and Dispersion clamp steel guards onto it, Last Stand and Vengeance beat a heart, Divine Shield, Divine Protection and Ice Block grow a golden barrier, Evasion and Deterrence leave afterimages.
- In a raid they stay inside each frame. The Quiet look keeps its own.
- Buff Landings: a buff landing on your group plays on its frame: motes spiral round the portrait into the buff's star while a light runs along the frame, in its school's colour (Fortitude gold, Mark of the Wild green, Arcane Intellect blue, Shadow Protection violet, Battle Shout amber), whoever cast it. A group buff runs out from the caster's frame, a buff on your target lands on the target frame too, and in a raid each frame only glints. Buffs you can only cast on yourself play nothing. Its switch is in Heal Effects.
- Party frames: Flip Horizontally (Party > Layout) mirrors the party portraits for a party on the right side of the screen: the portrait on the right, the name, level, bars, icons and buffs to its left. The effects play mirrored too.
- The frame previews in the configurator: a part you drag stays inside the preview, and the preview fits the frame with every part shown on it. The party portraits' preview shows the members' aura row as the game does.
- Indicators: right-click one on the preview to remove it, and size its time and stacks right under the preview (Party or Raid > Indicators).
- Indicators: spell groups (Party or Raid > Indicators). Drag a whole group onto your frame: your heals over time, your shields, your other buffs, defensives from others, their own defensives, haste and power, speed and freedom, group buffs, lockouts (Forbearance, Weakened Soul), and debuffs by their kind. Each group holds every class's spells, read from the game's own spell data, each with its switch; move a spell to another group, add one by name, or show them in your own order with a colour each. Every class starts with a set of its own; lists you made yourself stay as they are.
- Party and raid frames: one look. A party in raid frames now wears the look you set on Raid; the Party page is for the party frames with portraits.
- Hide Combat Flash, unticked, now shows a soft halo round each unit frame's own shape while it has threat: amber when close to pulling, red while holding the enemy. It fits the player, target, focus, pet and party portraits in every skin, and the game's own flash, which never fitted the frames, stays hidden.
- Hide Heal Numbers (Unit & Group Frames > Player, its portrait): your portrait no longer shows the green numbers of the heals you take; damage, misses and mana gains still show.
- Your party stays in one place when you switch between raid frames and portraits, and your raid frames keep their top-left corner when you change how many stand in a column (the top-right for a party flipped to the right).
- Damage Meter: your numbers and your party's now sit in a small tab on the end of the name plate, on your player frame and on each party frame, in the frame's own look; yours move, scale and fade with your frame (Your Values no longer has its own box in Edit Layout). The party's no longer turn on the game's Show Party Pets, which is back to your own setting.
- Preview (the configurator's footer): Solo Fight, Party Fight and the new Raid Fight. Each shows only its own group frames: none alone, your party in the look you picked, the raid in a raid.
- Oldschool has its own icons, hand-painted RPG pictures in square iron frames. The icons follow your skin: Default shows the game's own, Modern MelloUI's, Oldschool its painted set.
- Modern has its own sounds. Custom Sounds follows your skin: Modern plays its own clicks, windows, items and alerts, Oldschool keeps the iron and leather ones, and the Default skin keeps the game's own.
- Fixed: Show Yourself In Your Party did nothing with Party Frames (Portraits). Your frame now shows on top of your party with your role and the leader's crown, and the members stand under it, Party Spacing apart.
- Party Frames (Portraits) are a size larger at 100%, about as tall as your own frame; Edit Mode's Frame Size and Edit Layout's size still change them.
- Mouseover Highlight: the party and raid frame under your mouse lights up, its gold brighter with a soft glow behind and a crisp outline round its shape; the plate of whatever your mouse is over gets the outline too. Each has its switch (Party, Raid and Nameplates, Behaviour).
- Skin (Look > General): Default gives MelloUI's own windows the game's own look and keeps everything they do: the game's window frame with its round portrait, title bar and red close; the bag window as the game's backpack, the money in its coin box; the chat's channels as the game's chat tabs along the top; the whisper window like the game's Guild & Communities; the Quest Tracker under the game's tracker headers; the minimap column in the game's window border. The configurator keeps its own painting.
- Under Default MelloUI's buttons, tabs, check boxes, icons and fonts are the game's, its grounds the game's dark grey and a selection a dark gold, and the unit frames and action buttons are the game's own. Modern stays as it is.
- Skin (Look > General) lists Default, Modern and Oldschool and shows the one in use; Oldschool's Painted Kit Reskin switch is now its Oldschool choice there, and picking it switches UI Modifications on.
- Fixed: with MelloUI Oldschool installed, the Personal Display wore Oldschool's painted frame in the Modern and Default skins too.
- Fixed: a new player with MelloUI Oldschool installed gets the installer at the first login again, and switching UI Modifications on by hand shows Oldschool's painted look.
- One setup for every skin: the installer gives Default, Modern and Oldschool the same MelloUI setup and sets your skin on top. MelloUI's own places for the minimap, the chat, the damage meter and the Quest Tracker now win over the Edit Mode layout's, and a Fit to this screen keeps them.
- The installer lays MelloUI's places out for your screen's shape: on a wide screen the chat stays at the left edge, and the minimap with the Quest Tracker under it at the right.
- Moved frames keep their distance from the nearest screen edge (or the middle), as Edit Mode does: change your window's shape or resolution and they stay at the same edges. Frames you placed before keep their spot until you move them once.
- The installer shows real pictures of MelloUI in your skin, where a picture helps: the skin, the party frames, the nameplates, the chat, the minimap and its column, and the bag window. Each picture is shown at its own shape and never blurred.
- The installer reloads the UI when you keep your new setup, so everything takes it at once (in a fight, Keep waits for the fight's end).
- A new installer: everyone goes through it step by step. Your skin comes first (Default, Modern or Oldschool), then your layout, party and raid frames, quests and travel, combat, chat, minimap, bags and sounds, each with a picture of what you pick, in your skin. It replaces the four setups and Fresh start.
- Fixed: the Damage Meter's Parchment switch could not be changed without MelloUI Oldschool. It is on the Damage Meter page now (Look) and works in every skin.
- Under Default, the heal and cooldown effects play the same moments with pieces painted like the game's own spell light. Under Oldschool they play them too, painted like its RPG art.
- Under Default, the party frames wear the Forever client's own high-resolution party frame, a size larger and sharp when you scale them up (Flip Horizontally too), and the raid frames the game's raid frame look (unless you picked a Bar Texture for them); the heal, cooldown and threat effects sit on each frame's own ring and border. Route, the map, the Quest List and Voice Over use the game's own marks and buttons, and the damage meter has no parchment, its list of everyone on the game's see-through chat box.
- Fixed: the plain buttons in Dungeon Info and on the map made no sound. They click now.
- Chat: more room for your messages. The installer sets the chat's text to 14 (the game's own setting, still yours to change), MelloUI's layout makes the chat taller, and the whisper window is taller with more space round its bubbles. Its list of people lines up with the chat's tabs, and under Default its bubbles keep their text inside the game's bubble border.
- Chat: the text size picked in a chat window's menu now stays after a /reload.
- Chat: the chat's Background opacity, from your Background Opacity or the game's colour picker (right-click a tab), shows on Chat View's box at once, each tab with its own.
- The configurator is one painted window in each skin: its pages down the left, the page's title, switch and tabs across the top, Reset this page, Language, Preview, Install… and Close along the bottom; only the middle changes as you go. While it is open its painting moves a little: flames along Modern's lines and its compass roses, which swing as you change page, a lamp's glint on Default's metal, candlelight and embers on Oldschool's stone. Reduce Motion keeps it still. Under Oldschool the pages lie on its parchment, written in dark ink. Parts of its design come from EllesmereUI, used with its author's kind permission (thanks on Home's Help card).
- The frame designers (Unit & Group Frames, Nameplates, Bars, Minimap): the frames are the page's tabs, and the parts are quiet chips in one row under the preview.
- Fixed: MelloUI's own texts did not follow the game's Interface text size.
- The configurator's page tabs are plain words in one row: the open one in gold over a short glowing line; a row too long for the header scrolls, with an arrow and the mouse wheel.
- Profiles and share strings keep every setting exactly: the Unit Frames Designer's parts, lists of items and spells, and positions to the last digit come back as saved.
- An exported profile remembers the screen it was made on, so its places fit another player's screen shape.
- A feature addon you turned off no longer puts your own data (flight points, saved game settings) into profiles or share strings, and the bag window's record of the items you have seen stays yours too.
- Importing refuses a string that is damaged or far longer than any profile.
- The options stand two to a line, each one's note under its name; a module's own switch, long lists and headings take the whole width. Options that only work while a switch is on are no longer greyed out: they show as soon as you switch it on, and a switch's own settings sit behind the cog beside it. A search for a hidden option takes you to the switch that shows it.
- Quality of Life: Automation, Screen Text, Reminders & Widgets and Tooltip are one page now, their tabs side by side (Vendor, Restock, Quests, Notices, Combat Text, Gains, Error Messages, Reminders, Widgets, FPS / Latency, Tooltip), and the side list is shorter.
- Look holds every font and every bar texture. Fonts: the Font Style, its sizes and faces, then a card for each part with fonts of its own (Unit Frames, Party & Raid, Buffs & Debuffs, Personal Display, Quest Tracker, Combat Text, FPS / Latency). Textures: Every Bar, then each kind of bar (Same as Every Bar until you pick one), the tooltip's and the chat's backgrounds and borders. Colours: the health bar colours and the execute range. The frames' pages show a link to each.
- Oldschool's configurator is easier to read: the stone under the page list is quieter, and on the frame designers the frames and their parts are written in ink on the parchment (the picked one in red, underlined), the preview on a warm dark in a bronze edge. A Parts row too long for the page fades into the parchment under its scroll arrows.
- One Game Menu for every skin: MelloUI Oldschool no longer paints its own menu.
- Edit Layout: a slim dock across the top of the screen in place of the bar in the middle: Elements, Grid, Snap, Dim the world, Coordinates, Keybind Mode, Reset all, How it works, Exit and Save & Exit. Right-click Grid for its spacing, Snap for the gap it keeps.
- Edit Layout's Elements list: every part you can move, in groups (Frames, Action Bars, Combat, Text & Notices, Map & Quests, Chat, Windows, Misc), with a search. Show or hide each part's box, lock a part in place, or show one group or one part alone; the part under your mouse lights up. Your choices are kept.
- A part's box in Edit Layout (right-click) holds the game's Edit Mode settings for it: the action bars' rows, icons and size, the unit frames' sizes, the cast bar, buffs and debuffs, the chat window's width and height, the minimap and the rest. They are saved with Save and show after a /reload.
- Quest Tracker: a Background Opacity slider (Quest Tracker > Look), also in its Edit Layout box with Height and Text Size; the Opacity and Text Size you save for the game's tracker in Edit Mode reach it too.
- Numbers Over Enemies (Quality of Life > Combat Text > Text) is back on Forever: it sizes the game's damage numbers over enemies, and MelloUI's Your Damage follows it.
- Level Up Card: each level shows a small window with the stats you gained and the spells now at your class trainer, with a route to the nearest trainer (Bars > XP & Rep). It opens from a spark rising off your character; several levels at once make one card.
- Services: the AddOns group takes every addon's minimap button now, not only the ones made with LibDBIcon: an addon's own button, one it shows or makes later, and those of addons loaded later. Map pins and the game's own minimap buttons stay on the map.
- Edit Layout: an action bar's Bar Visible offers On Mouseover too: the bar fades until you point at it, the same choice as on the Fader page.
- Edit Layout shows every part of the game's Edit Mode, the ones the game hides right now too (party, raid and boss frames, the loot window, durability, timer bars, the cooldown viewer, the damage meter and the rest of Edit Mode's own list): turn on a part's eye in the Elements list to show, move and set it. The game's own switches (Cooldown Viewer, Damage Meter, Loot window under the mouse ...) are in their boxes.
- Edit Layout: one highlight. The part you pick, and the part you drag, shows a gold border and a soft glow; the gold wash over it is gone, so the part shows through.
- Dark Mode: one Brightness for the whole interface: MelloUI's own windows and frames too, the game's art and the painted reskin. Icons and text keep their colours; the micro menu's and bag bar's icons are no longer darkened. Reskin Brightness is gone.
- Dark Mode reaches MelloUI's own unit, party and raid frames, action bars, experience bars, the Personal Display's bars and shield, the cast bar and every window, in each skin. All its switches are on its own tab (Look > Dark Mode), with a new Windows switch; the chat's Background no longer turns it on or off.
- The Fader lists everything that fades, on four tabs (General, Frames, Bars, Chat, Map & More); the Focus Frame and the FPS / Latency readout can fade too. Each part's page links to its Fade.
- Every option's description is shorter and plainer.
- Removed: Swing Timer Border (unused since the swing badge) and Shade: Buffs (it showed nothing at the default spacing; the buffs' shade follows the UI Shade).

## 1.2.3

- Route: Repair, Innkeeper, Flight Master and the other service buttons route to the nearest one at once again. Since 1.1.0 a click could take several seconds while far ones were measured that could never be the nearest.
- Route: routes to the other continent are found faster, and while one is found "Loading navigation..." shows with its bar, as on the first route of a session.
- Route: a route to a place the roads don't reach (inside a building, on a ledge, behind a fence) starts at once instead of after several seconds.
- Fixed: after one route from a spot the roads don't reach, routes to the other continent could keep failing until you learned a new flight point.
- Route uses less memory: the roads go in with about half the memory thrown away, and finding a route leaves far less behind, so MelloUI's memory reading swings much less.
- Swing Badge: the strike shows when your blow lands, not when the swing starts, and a critical hit or a parry shows on the blow it belongs to.
- Fixed: an error in fights from the Personal Display's Big Cooldowns when the game keeps aura updates secret.

## 1.2.2

- Dungeon Info: each dungeon and raid has a Trash section: the rare and epic drops of its other creatures, with who drops each and the chance.
- Dungeon Info: a new look. Every dungeon and raid shows its picture, cut to fit and never stretched (Forever's own dungeons, such as the Hall of Thanes, the Excavation Site and Dalaran, their loading screen): on its row in the list, behind its name at the top of its page, and on its bosses' pages.
- Dungeon Info counts what falls in front of you: a boss's kills and drops, and the corpses you loot with their rare drops, so drops the data does not know get a chance too. `/dungeoninfo export` puts what you have seen in a text to post in MelloUI's Discord; it goes into the next update for everyone.
- Dungeon Info: with DungeonJournal installed, its loot lists for the bosses and the trash show in Dungeon Info too.
- Dungeon Info: the bosses of Forever's own dungeons (the Hall of Thanes, the Ruins of Lordaeron, the Excavation Site) list their loot, and the classic dungeons Forever changed (the Deadmines, Wailing Caverns, Shadowfang Keep ...) show Forever's drops: from DungeonMaster's lists, by MalkDev. A drop's chance shows once it has been seen falling.
- Dungeon Info shows the drop rates players collect for Everloot (everloot.app, CC BY-SA 4.0) for the bosses of Forever's own dungeons, whose loot is not in the game's files, as they come in.

## 1.2.1

- Fixed: after learning a new stance or form, the game could block MelloUI's actions in a fight and drop to a few frames a second until a restart. A blocked action now costs MelloUI next to nothing, so the game recovers by itself, and `/mellobug` counts repeats instead of listing each one.
- Fixed: the installer said your screen was too small for Mello's layout, at any UI scale, whenever some of your own settings did not fit it. It now says it is your settings.
- Combat Text: an aura that comes and goes again within a few seconds (a warlock's Demonic Knowledge as the pet moves in and out of range) is shown once, not every time.
- Fixed (MelloUI Oldschool): popups that ask you to type something, such as renaming a hunter pet, show their text box again.
- The Dungeon Info button on the map is drawn from a copy made for its size, sharp like the other icons.

## 1.2.0

- Dungeon Info (new): every dungeon and raid beside MelloUI's map. Open it with the door button over the map, a click on a dungeon's door on the map, `/dungeoninfo` or a key binding. A dungeon's page shows its picture, its bosses in order with their best drops and its quests; a boss's page shows every drop with its chance. Drops the data doesn't know are learned the first time a boss falls in front of you.
- Dungeon Info: star any drop to put it on your list (My Items). When one of them drops, its loot roll gets a gold star, sun rays and a lit rim, and its Need button comes out lit.
- Dungeon Info: Pick Up Quests takes you to every quest of the dungeon you can take now, in the fastest order from where you stand, then to its door. MelloUI's map shows every stop numbered, the way to the next one in full and the later ones fainter, and a stop off the map at its edge. A stop is passed once its quests are in your log; the trip's page has Skip This Stop and End The Trip.
- Dungeon Info: At A Dungeon's Door (new, off): near a dungeon's door, or inside it, a widget row with its bosses and your items there, its page and its quests a click away.
- Route: follows more levelling guides, as it follows RestedXP Guides: Follow The Arrow, Azeroth Pilot Reloaded and TomTom's arrow. The guide's step gets the map pin, so the route and the World Marker lead there; its lines and a Skip this step box show in the Quest Tracker, its items in the quest item widget, and the guide's own arrow and window step aside. With several running, the one whose step changed last is followed.
- Route: Guidelime (and its guide packs) is followed through TomTom: turn on Guidelime's "Use TomTom arrow" option.
- Route: with two or more levelling guides on (RestedXP Guides, Follow The Arrow, Azeroth Pilot Reloaded, Guidelime, ForeverWisp), MelloUI asks once at login which one to keep; the others are switched off in the AddOns list for that character, and a /reload finishes it. Keep them all is remembered.
- Route: `/route guide` turns following the guides off and on (`/route rxp` still works).
- Route: "Loading navigation..." shows Route's badge and a loading bar with how far the roads are in.
- Route keeps its roads in about 20 MB less memory, every route the same as before.
- The on-screen notices ("Loading navigation...", "Tracking ...", the rest) show above the world map and every other window.
- Personal Display: the Swing Badge replaces Swing On The Rails. Your swing timer is a small badge on your target's nameplate, right of its level: your weapon in a gold ring, its shade turning off as the next swing nears. It winds up and strikes into the target's health bar as the swing lands, sun rays sparking from the weapon (bigger and gold on a critical blow), and bounces off grey on a dodge, parry or miss. An off hand has a smaller badge beside it.
- Personal Display: your shots on the Swing Badge turn red for the aim (stand still; moving holds it) and fire into the target's plate; a wand gathers its bolt. With no nameplate for your target, the badge waits at the display's left end.
- Swing Timers: the bars are replaced by the same swing badge, on your target's nameplate or just above your cast bar while there is no plate (drag it in Edit Layout). Shots, Melee Swings and Off Hand pick which swings it shows; the weapon turns red out of range. While the Personal Display shows its Swing Badge, that one shows your swings.
- Personal Display: Big Cooldowns pop in with a ring of light, slide aside as others come and go, glow ember in their last second and a half, and flash as they end.
- Player portraits in the modern look: new class portraits in MelloUI's own style (a sword and shield for the Warrior, a holy hammer for the Paladin, a fel skull for the Warlock ...), on your own, your target's, your focus's and your party's frames. The painted look keeps its medallions; NPCs keep their own portraits.
- MelloUI's windows framed in gold: the map, the minimap column, the Quest Tracker, the chat and the whisper window, the bags, the configurator and every window of MelloUI's own wear a gold rim, their inner lines a fine gold. Windows snapped edge to edge share one rim, as the minimap and the Quest Tracker under it, or the whisper window out of the chat.
- The widget column (loot rolls, whispers, Voice Over, the corpse run ...): each row's lines sit on a dark card in a gold rim. A row coming up pops in with a ring of light while the rows above glide up to make room; a row that is done gets a tick drawn on it and folds away; Not now slides it off to the right; a timer has a light on its ring's moving end, turns ember in its last 10 seconds and flashes at 0; a new message pops the count and rolls the new line in; a row lifts a little under the mouse; a row past Most Widgets Shown shrinks into the fold row.
- Personal Display: a new look, its bars framed in gold: health and power share one frame with a fine gold line between them, the cast bar has its own frame with the spell's icon in a gold ring at its left, and the shield column its own.
- Personal Display: Cast Motion (new, on): the cast bar opens from its middle with a light running on its head; a cast that lands flashes, sends a light off the bar's end and folds away; an interrupted one turns red, jolts, says Interrupted and drops; a pushback shows where the bar was a moment.
- Personal Display: a heal lights the health it gave with a light at its end, and a glint runs along the bar when you are back at full; a critical blow breaks the health it took into falling shards; a big cost drops off the power bar as a block; a broken shield cracks apart.
- Personal Display: into a fight the bars open from a gold line; out of it they rest slimmer, their percents hidden. At death they grey and fold, and open again when you are back.
- The icons' gold rings stay sharp while they pop, strike and shrink (Big Cooldowns, the swing badge).
- Icons stay smooth and sharp at every size and UI scale: MelloUI's icons, the class and faction medallions and the map's marks are each drawn from a copy made for their size on your screen, picked again when the scale changes.
- World Marker: its flag never shrinks below a readable size, and the edge arrow's soft shade keeps the arrow's own shape as it turns.
- Quest Tracker: Progress Motion's light is a soft gold band running under the line as the count rolls; a finished objective's tick glints as it is drawn, a sheen crosses the title of a finished quest and Ready for turn-in slides in.
- Level Up: the experience bar runs full and bursts, your level on the player frame turns over to the new one inside a ring of light, and the notice shows the level in gold over a gold line, the quests it opened beneath.
- Combat Text: a critical hit of yours over an enemy punches in bigger with a gold flare and a small shake, then settles.
- Nameplates: combo points pop in one by one, glint at five, and a finisher sweeps them down into the target's health bar, which flashes gold.
- Reputation Gain (new, Bars > XP & Rep): the reputation bar lights the stretch you just gained, and a new standing runs the bar full with a burst and says it in gold, with the faction's name.
- Quest Tracker: a quest you pick up slides into the list, the others glide to their new places, and a quest you hand in fades away while the rest move up.
- Reminders: no more pulsing glow. A reminder comes up once with a ring of light, its line sliding in, and when you deal with it (repair, restock, read the mail) a tick is drawn on it before it goes. The Glow setting is Steady or Off.
- Impact Effects: On Your Target Frame (new, on): your target frame's health bar flashes on hits, keeps the part a hit took for a moment, glows gold on a crit and flashes out on the killing blow, as your target's nameplate does.
- The zone's name gets a gold line drawn out under it as it comes in, as the new notices have.
- Quest areas: where an objective is done shows as a smooth gold area that follows the spawns, a soft glow inside its edge: a lone spawn is a circle, spawns near each other one area. They show on the game's map, on MelloUI's map and, thin and under the route, on the minimap, and stay when you zoom in, with the spawn dots inside. Objectives with the same places share one area, their marks side by side.
- Quest marks in motion: the first time you open a map after your quests changed, new areas are drawn round and their marks pop in, the nearest first. Hovering a mark lifts it and lights its area; a count going up rings the mark and swells its area; a finished objective's marks get a tick and shrink away as its area draws back; a quest ready to hand in drops its gold ? in with a ring of light.
- Minimap: quest marks shrink a little as they reach the rim and slide onto it, their arrow fading in; far ones fade out instead of vanishing. Stepping into a quest's area lights its edge once.
- Map: the land between zones that no zone's map covers is painted in, in the map's own style: Ahn'Qiraj south of Silithus, the country west of Dun Morogh, north of the Plaguelands, the Wetlands' coast, between Ashenvale and Mount Hyjal, and more. Coastal zones now reach the true coast.
- Map: zooming in keeps the painted map much longer. The game's minimap ground now fades in over the painting only when you are very close (from about 20 times the whole world), never fully replacing it, and every fade eases in and out.
- Map: the mouse wheel zooms smoothly, a fast spin running on as one motion; you can drag while it zooms, and a drag let go at speed glides on.
- Fixed: Map: the middle of Silithus and parts of Mulgore, Azshara, Tirisfal Glades, the Eastern Plaguelands, Dun Morogh and the Wetlands are no longer cut out of their zones.
- Fixed: Edit Layout's Chat box covers the whole minimal chat, its tabs and its row of buttons too, and keeps all of it on the screen.

## 1.1.0

- Languages: the configurator and the installer speak German, French, Spanish, Portuguese, Russian, Simplified Chinese and Korean. A Language dropdown at the left of the configurator's top line picks the language, starting on your game's own; a line not translated yet shows in English. The game's own words are used for the game's things, as each client names them.
- Languages: the translations are a first draft; corrections are welcome on CurseForge's translation page for MelloUI.
- MelloUI's own windows keep the game's letters for Cyrillic, Chinese and Korean, so such names show in them instead of boxes.
- Buttons in MelloUI's windows grow to fit a longer label instead of cutting it.
- Map: Forever's new dungeons are on the map with their levels: the City of Dalaran (the Horde's gate and the Alliance's sewers, each side sees its own), the Excavation Site: Wetlands, the Ruins of Lordaeron and the Hall of Thanes, and the coming Drowned City and Shaper's Terrace. Route leads to your side's door.
- Route: its ways are laid over the game's own walkable ground, so in every zone it leads close to the shortest way instead of round in circles: stairs, ramps, bridges and walkways followed as they run, Ironforge's and Undercity's streets under the ground above them, and boats and zeppelins chosen by their real wait and ride time.
- Game menu: MelloUI's button under the Escape menu is a gold pill with MelloUI's badge, which glows softly the first time you open the menu.
- Fixed: a dead or unconscious target or focus shows only the game's Dead (or Unconscious), no longer a 0 written over it.
- Fixed: Buffs & Debuffs: the cooldown spiral no longer sweeps over the icons' borders (the target's rows, yours and the nameplates'); the border and the debuff's dispel colour stay whole on top of it.

## 1.0.0

- Map: one seamless map of the whole world in a window of MelloUI's own (MelloUI_Map, on by default). The mouse wheel zooms from Azeroth down to a village, a drag looks around, a click glides into the zone under the cursor and a right-click goes back out. Your map key (M) opens it, always centred on you.
- Map: the world's painting lies under everything, with each continent's and zone's own art in soft edges, places you haven't explored yet faint, and the zone names on a soft shade. Zoomed in close, it shows the game's own minimap ground and the caves' tunnels (mines, caves, crypts, underground halls) right where they lie under the hills.
- Map: on it are you and your party, Route's way and goal (drawing in as you set it), flight masters (paler where not learned), boats, zeppelins and portals, dungeons and raids with their levels, the quest givers, and your quests' objectives on the whole map at once. A click on a giver or an objective sets a waypoint, and the gear button switches each layer on or off.
- Map: your quest log opens beside it (your quest log key, L): your quests and their pages with objectives, story and rewards, plus Show, Route, Share, Track, Abandon and Voice Over's Read. The Quest List is its second tab and follows the zone you look at.
- Map: search places, dungeons, flight masters, docks, your quests and quest givers from the title bar. Ctrl-click sets your pin (Route leads you there), and Shift-click shares it in the chat as the game's own map link.
- Map: Questie's, HandyNotes' and GatherMate2's pins show on the whole map with their own tooltips, and other addons can add pins of their own.
- Quest List: the tracked quest's map pin stands after its name instead of over its icon.
- Configurator: the painted reskin's switches, borders and parchment sheets moved from Look to Oldschool, and Look keeps the palette, shade, fonts, icons, Dark Mode, bar texture and Fading (the Fader's settings).
- Configurator: Automation is a new page (Vendor, Restock, Auto Accept and Hand In); Gains is a tab of Screen Text, the FPS / latency readout is on Reminders & Widgets, and the damage meter has its own page.
- Screen Text: Chat Notices, Outlined Text and the combat text sizes are on its Notices and Combat Text tabs.
- One look: MelloUI's own parts wear MelloUI's look whether the painted reskin is on or off: the Quest Tracker, the quest log and Quest List touches, and the rest of MelloUI's own windows and bars.
- Gilded Slate: MelloUI's look has one colour palette of its own, slate panels with gilded trim and warm off-white text. The eight palettes (Ember, Obsidian, Royal Azure, Fel Ember and their Vibrant versions) belong to the painted reskin and are picked on Oldschool; your choice is kept for it.
- Fredoka: MelloUI's text and titles wear one round, friendly font, Fredoka, with or without UI Modifications. It is also the new default Font Style for the whole interface (Look > Fonts), the damage numbers included; a style you chose stays yours. Fredoka is in every font list too, so any text can wear it.
- Unit & Group Frames: drag the name and the health and power values on the Player, Target and Focus frames' preview (the pet's name too) to move them where you like; the mouse wheel sizes them, a right-click hides one or puts it back in the frame's own place. The real frames follow.
- Configurator: the previews of the unit frames and the action bars wear what the real ones wear: MelloUI Frames' pictures, the level badge, the elite and rare dragons and the button frames.
- Configurator: every page and group in the side list has its own picture from the new icon set. The dropdowns, the page tabs and the designers' chips wear the new pieces (the picked chip gold), and every heading has a gold divider with a diamond.
- A new icon set, sharp at every size, for MelloUI's own buttons and marks: the Quest Tracker, the Quest List and its map, Route, the chat and the whisper window, the bags, the damage meter, Services (Errands and AddOns too), Reminders, the widgets, Voice Over, Combat Text and the Configurator's check boxes, sliders and buttons. Under the painted reskin its painted rims stay.
- Map icons: the new icons on the world map and the minimap stand out from the ground: a soft gold glow round the round pins (instances, boats, Route's goal, quest objectives), a soft dark shade round the skulls, quest marks, the loot bag and the chest. It is part of UI Shade (Look > General, Shade: Map Icons) and follows its strength.
- Quest Tracker: each quest's mark is a round button of the set, a hand-in once the quest is done; the quest you follow wears Route's goal flag. When a quest is done its mark pops, a quick squash and bounce in front of a soft burst of golden light (Progress Motion; none with Reduce Motion).
- Route: shorter, smarter ways. The route cuts straight across open ground you can walk instead of following every bend of a road, finds its way out of rough hills and narrow valleys instead of sending you to a far dock and back, and a place no known ground reaches gets a way to the nearest ground, the last stretch shown as a guess. In the capitals it keeps to the streets and the lifts (Thunder Bluff's elevators). A route you are following is kept unless a new one is clearly quicker, so it no longer turns you round.
- Route: the World Marker's arrow at the screen's edge is MelloUI's own sapphire arrow.
- Route: the goal is one flag on the map, the minimap and the World Marker, red with the beads and cream with the line or dashes; on the minimap it stands on a small pointer over the spot.
- Nameplates: the quest mark over an enemy shows what your quest wants: a skull to slay it, a bag for what it drops, a ! otherwise.
- Action bars: Backdrops work without the painted skin. Switch a bar's backdrop on (Action Bars > Backdrops) and the bars you snap together share one soft dark shade that fades out at its edges, with no frame line. With the painted skin on, the gems and border styles stay as they were. Your backdrop switches carry over.
- Action bars: Hide Page Arrows is on for everyone by default, painted skin or not (Action Bars > Bars).
- Action bars: MelloUI Frames (on by default, Bars > Action Bars > Button): every action button in MelloUI's frame, a dark iron rim with a gold line, brighter under the pointer, bright gold while its aura or stance is on, red out of range, a dark slot when empty. The painted skin's bars keep their own.
- Action bars: Cooldown Ready Flash (on by default, Bars > Action Bars > Button): when an action's cooldown runs out, a golden light runs smoothly once round its button. Never for the global cooldown alone.
- Experience and reputation bars: MelloUI Frames (on by default, Bars > XP & Rep): a slim iron frame with gold diamond ends close round the bar, a dark track, gold notches between the bar's parts and a short light on the filling edge as you gain.
- Edit Layout: more of the game's windows can be moved without the painted reskin: the auction house, trainers, guild bank, inspect, gem socketing, the PvP scoreboard and results, the calendar, the clock, chat channels, the help window, the addon list and the game's options.
- Combat Text: Your Damage Size (Screen Text > Combat Text > Text, 70% by default) makes Your Damage's numbers over the enemies smaller or bigger. They had no size of their own on this client, and were too big.
- Quest List: the tooltips of the list and of the givers' map marks are short: what level the quest needs, where it begins (its giver, or the item and where it drops), how it stands for you and one line for what a click does.
- Tooltip: switching the Background from Dark back to Game gives the tooltips the game's look at once (it waited for a reload). Without MelloUI Oldschool the Background offers Dark and Game only.
- Configurator: without MelloUI Oldschool, nothing of the painted reskin shows anywhere: its palettes, borders and parchment switches and the rows that need a painted skin are gone, and the configurator opens on a fresh install. The Windows page stays, with the bag window's settings (Bags by Kind, the kinds, the layout), the bank's, Discard and the split box's.
- A new logo and banner: the gold map badge in the addon list, the configurator and the installer, whose banner fades softly into the window. MelloUI Oldschool keeps the old emblem.
- Installer: Full experience sets up MelloUI's new look: its Edit Mode layout and every setting of the new setup, Dark Mode's strengths and the dark chat background included, fitted to your screen. With MelloUI Oldschool on it sets up the painted look as before.
- Configurator: the rows of Bar Values, Buffs & Debuffs and Cooldown Timers rest, dimmed with a line saying why, while none of their frames' switches is on.
- Configurator: lists with long choices are wider, so nothing is cut (Show Names As, the bar texture lists, Health Bar Colour, Heal Flight's Look, the party and raid sorting, the tooltip's Anchor); the pictures heading the pages sit in sharp frames, and the unit frames' preview is bigger, easier to drag.
- Tooltip: Coloured Lines (Tooltip > Look, on): in a unit's tooltip the guild is green, Alliance blue and Horde red, the level line in the colour of how hard the unit is for you, a quest's title gold and its objectives cream while still to do, green once done.
- Heal Flight and Frame Effects: new art made of soft light in MelloUI's look: the crosses, leaves, drops and sparks of a heal, the shields and crests, the rings and the streaks; the loot, level-up and XP lights too. With the painted reskin on (Oldschool) the old art stays.
- Party frames: each member's level shows at the end of its name line, every number in one column.
- Unit frames: a soft dark band sits behind the player's, pet's, target of target's and party members' names, the same length on every frame.
- Unit frames: MelloUI Frames (on with Unit Frame Tweaks, Unit & Group Frames > Player, Target, Focus, Party): the player, target, focus, target of target, pet and party frames exactly as the game lays them out, each one picture in MelloUI's look: a gold ring round the portrait, a dark level badge and gold-lined iron borders round the name, health and power. Elite and boss targets wear a golden dragon round the portrait, rare ones a silver one. The heal and shield lights stay under the level badge.
- Unit frames: Level Up and XP Gain work without the painted skin and follow Unit Frame Tweaks. Without the skin, Level Up is the experience bar's light and the level-up notice.
- Party and raid frames: names shown in a short form (Show Names As) are no longer written again on every health update, which is lighter in big fights.
- Minimap: MelloUI's minimap for everyone: Width and Height, the square shape on the Chat panel and the Services bar merged under it, with or without the painted reskin.
- Minimap: the Minimap page has its own switch, MelloUI Minimap. Off gives you the game's own minimap, and Edit Mode's Size works on it again.
- Minimap: the painted Minimap skin is on Oldschool (Painted Skins > Minimap) and only paints the minimap; its Shape, Round with the painted ring and the zone plate or Square, is beside it. Without it the map is square, and a painted square border shows as the Chat panel.
- Minimap: the zone name, tracking button, clock and calendar sit inside the Chat panel's top row again with the game's new minimap header (the game's update of 2026-10-16), and Dark Mode darkens the new header too.
- Quest log and Quest List: the section headings, the difficulty gem before each quest and the round icon rims show for everyone, not only with the painted quest log skin. Switching the skin off takes away only the dark parchment ink.
- Quest log with the Gamepad UI and without the painted skin: no difficulty gems on the game's own rows, so the map stays smooth with a controller.
- MelloUI's windows have a new look without the painted reskin. The configurator has no title bar: the logo and MelloUI head its side list, and its buttons sit on one line above the pages.
- The question dialog, the copy window, the Restock List, the installer and the bag window have a slim title strip: the emblem in a round rim, the title and the close. The soft shade round the windows follows UI Shade's Windows switch and strength.
- Swing Timers: your weapon's icon in a round rim beside a flat dark bar, the seconds just past its end. The shot bar shows your bow, the melee bar your weapon, or your wand while it shoots; the icon turns red out of range. The Framed and Hairline looks are gone, Label And Time is now Seconds, and the Swing Timer Border no longer frames them.
- Damage meter: the race bar is a slim line. Round class pins ride on it, your share is filled in your class colour, and the whole bar sits on a soft shade; its line stays where the old bar's was. The list when you point at it uses MelloUI's flat panel.
- Damage meter: new Race Bar Thickness (Bars & Meters > Damage Meter, and in Edit Layout) sets how thick your share is. It replaces Race Bar Height.
- Fight History: the title and your class's face head the fight list, the fight's name and the close share one line, and the window drags by its top. Each player's face sits in a round rim, their share a thin rail in their class colour; your spells use the same rail.
- Quest Tracker: a quest's item shows its whole picture on a small dark tray with a soft shadow; its edge turns gold under the pointer.
- Route: the flight map marks the flight point your route flies to with a bead of the route's trail instead of the gem.
- Chat View: its tabs, its round buttons and the whisper window wear MelloUI's new icons and the title font, with or without the painted reskin.
- Quest Tracker: Parchment is its own switch on the Quest Tracker page (Look) and in the setup's Parchment step, on or off with the painted reskin on or off.
- Route: the Direction Arrow row in the widget column is gone, with its Landing Countdown: the World Marker shows the way. The flight map marks your route's flight point with a bead of your trail.
- Route: the line and the marks on the minimap move smoothly with it as you walk (they stood still, then jumped), and the line starts at your arrow when you stand off the path.
- Route: follows RestedXP Guides. When its arrow moves to a new step, MelloUI's map pin, route and World Marker go there; a map pin of your own stays. The guide's current steps show at the top of the Quest Tracker, each with a box to tick it off or skip it; a click on the step marks it on the map again, a right-click takes its mark off. The cog there opens RestedXP's own menu (pick a guide, settings), a right-click its settings. While a guide runs, RestedXP's arrow, window and item buttons stay out of sight: the item or spell a step asks for (a quest item, your hearthstone, a teleport) shows in the Quest Items widget, a click uses it. /route rxp turns it all off and on.
- Nameplates: Impact Effects (Nameplates > the plate > General, on by default): your target's plate answers the fight. A hit flashes its bar, the part a hit took stays lit and drains away, a critical hit glows gold, a dodge, parry or miss flicks off its side, an enemy's cast glows hotter towards its end and shatters when you interrupt it, and the killing blow flashes the bar out. Each has its own switch.
- Combat Text: Your Damage has a Beside look: the numbers rise from the side of the enemy's plate, so its name stays readable.
- Personal Display: the bars answer the fight, each effect its own switch (Personal Display > Behaviour, all on). The part a hit takes stays lit and drains away, a heal lights ahead of the bar, and the rage, energy or mana you spend or gain shows the same way, a big gain with a spark. A critical or crushing blow flashes the bars' rim red and dips them, your dodge, parry or block flicks its word off the bar, under 35% health the bar turns ember, a stun, fear or silence runs its time down on a line under the bars in place of the game's banner, and out of combat the bars settle a little lower. Class Colours puts the health bar in your class's colour.
- Action bars: Hide Bar Art (Action Bars > Bars, on by default) ticks the game's own Edit Mode setting for Action Bar 1 on your own Edit Mode layouts, so every bar looks alike; untick it in Edit Mode and MelloUI leaves it. Shows after a /reload.
- Chat: Parchment is its own switch on the Chat page (Chat Frame > Look), for the Chat View and the whisper window, with the painted reskin on or off. Background offers Dark, Game or None; the painted chat skin has its own Painted Skin row.
- Fixed: Group Frames: profiles and share strings keep your indicators, and loading an older profile no longer empties them.
- Fixed: with UI Modifications off, the stone rail borders (the configurator's search box and dropdowns) and the other shared pictures show again.
- Macro Backup is gone: the game keeps your settings. The account macros it kept (MelloUI1, MelloUI2 ...) are removed at your next login, so their slots are free again, and /mello backup goes with it.
- Quest Tracker: the Painted Skin switch is gone; the tracker always wears MelloUI's look.
- Nameplates: a soft shade behind the names of enemies and NPCs, as long as the name, with or without the painted reskin (Name Shade, part of Nameplate Tweaks).
- Nameplates: Show Names As no longer rewrites every plate's name on each health update, which is lighter in big pulls. A name lifted over your combo points stays centred over its bar.
- Show Names As shortens players' names only: NPCs keep their whole name.
- The configurator: Unit Frames, Group Frames, Frame Effects and the Personal Display are one page, Unit & Group Frames, a designer. Pick a frame on top, then a part of it (Name, Health bar, Values ...): the part's options come first and the whole frame's under them. A setting several frames share is marked Shared. The painted reskin's own settings moved to an Oldschool page, the cast bar's to Bars & Meters > Cast Bar, and Level Up to XP & Reputation.
- Bar Textures: each kind of bar (unit frames, raid frames, nameplates, the Personal Display, experience bars, cast bars, the Cooldown Manager, the tooltip) has its own Bar Texture: Shared (the Look page's), the game's own art (Plain on MelloUI's own bars), or a picture of its own. Your Apply To switches carry over.
- Unit & Group Frames: the Party and Raid frames show your frame large at the top. Drag a name, the health text, an icon or an indicator to move it, click a + to put it on a spot, the mouse wheel sizes it and the arrow keys move it by 1 px (Shift: 10); right-click it for what it shows, Show and its default place. The Party frame switches between Group Frames and Portraits there.
- Unit & Group Frames: each text has its own Font: the names (player, target, focus, pet, their targets and the party portraits), the bar values, the party's and raid's names, health text and indicator numbers, the buff numbers and the Personal Display's text. Shared keeps Look > Fonts' face.
- Unit & Group Frames: fewer switches. Names are always centred and the target's name band always clear with Unit Frame Tweaks on, the frame art keeps its full opacity, the Personal Display always hops when you jump (not with Reduce Motion) and heals always land quietly in a raid: Centre Names, Transparent Name Band, Frame Art Opacity, Hop When You Jump and Landing In A Raid are gone.
- Fewer switches, nothing lost: Bar Text's Format has Short / Max, Full / Max and Short / Max + Percent (Show Maximum is gone); Out Of Range Opacity at 100% is no fade (Fade When Out Of Range is gone); Cooldown Effects' Whose picks yours, your group's or both. Your settings carry over.
- The Party and Raid frames' large frame has Normal | Dead / Offline chips: see your frame as a fallen member shows it, and its Status text part to pick.
- Your Indicators: Show the fake party on screen on the Party frame -- a made-up party where your Group Frames party stands, with its own indicators (also Preview > Group Frames Party).
- The installer leaves your Group Frames indicators and the places of your frames' parts as they are, on install and on Revert.
- Buffs & Debuffs has no master switch any more: Your Buffs And Debuffs, the target's (Target Frame) and Enemy Nameplates are its switches, each where its rows are; the installer's Buffs & Debuffs switch sets the three. What you saw stays: with the old switch off, the three start off.
- Bar Values and Class Icons have no master switch either: each frame's Values On This Frame and Player Portraits are their switches. What you saw stays.
- Cooldown Timers has no master switch either: On Action Bars and Nameplate Auras are its switches. What you saw stays.
- Level Up and XP Gain (Bars & Meters > XP & Reputation) no longer go off with Unit Frame Tweaks: they are switches of their own. What you had stays.
- The configurator: Nameplates is a designer too. Pick Enemies, Friendly players (Party Markers) or Objects (Loot Sparkles), then a part of an enemy's plate for its settings: Enemies shows a sample plate drawn with your settings, a click on a part opens its settings, and Your target adds the combo points and the threat line. Friendly players shows a party member's marker drawn with your settings. The painted Nameplate Kit's own settings moved to Oldschool.
- The configurator: Bars is one designer for your bars. Pick Action Bars, Menu & Bags, Cast Bar, Swing Timers, XP & Rep or Cooldowns (the game's Cooldown Manager), then a part of it; Keybind Mode is in the page's header. Action Bars shows your bars as strips beside the picked one, drawn large with your settings (Cooldown, Out of range and Pressed show the timers, the range colours and the press light): a strip picks the bar the Layout rows set, in place of Which Bar. The painted action bar skin's settings moved to Oldschool, the cooldown timers' text size, tenths, colours and minimum duration to Look > Icons, and Bars & Meters is now Meters (the damage meter and the FPS / latency readout). Swing Timers' one-choice Look is gone.
- The configurator: the designers' chips (the frames, the parts, the plate states) show in the game: pick Target, Party, Raid and the rest above the sample, and a part on the Parts line. A dimmed row's reason no longer covers its "also ..." mark.
- The configurator: the Party and Raid samples sit under their chips and over the hint line, no longer behind them. A party member's level keeps a gap after a long name.
- The configurator: a link to Unit & Group Frames no longer covers its value, and a frame's or bar's description stops before Copy from… (the whole line in its tooltip).
- The configurator: Unit & Group Frames' Player, Target, Focus and Pet show a copy of the game's own frame, drawn with your settings at the game's size, as sharp as your frames. The party frames' stand-ins follow the game's new party frame.
- The configurator: Minimap is a designer. Pick Minimap or Services, then a part (Coordinates, Border; the Services button, the Tray) for its settings. Square Border is on the Border part (Look > Borders links it), the map's Fade is its last Behaviour row, and Route trail and Objective marks say where their settings are.
- Nameplates: the painted plate's Whole plate shade is the Nameplate Kit's own Whole Plate Shade (Oldschool > Frame Art); your choice carries over.
- One Health Bar Colour for every frame (Look > Bar Texture): the unit frames, the nameplates and your party and raid frames, with My Colour and your Full / Half / Low colours for By health (Group Frames' until now). Class & Reaction is the new default; a colour you had picked is kept (the unit frames' first). An NPC's nameplate keeps the game's own colours, threat too, unless By health. Each frame's Health bar in Unit & Group Frames links to it.
- Party frames: the game's party frames wear the game's own sharp art in the player frame's style (its ring and plates, at double resolution) instead of the blurry party art, with Unit Frame Tweaks on.
- Bars: every bar MelloUI textures has soft, dimmed ends and a soft top and bottom edge: the unit frames, the party and raid frames, the nameplates, the cast bars, the experience bars, the Personal Display, the swing timers and the damage meter.
- Dark Mode darkens party frames that appear after login too (a group joined later), and keeps them dark when their art changes.
- Heal Flight, Frame Effects and the debuff glow fit the game's new player and party frames: the light round the portrait sits on its ring, and the health and mana bars no longer turn grey while an effect plays.
- Text Shade (Look > General > Text) is the one switch for every soft shade behind MelloUI's text: the zone name, the messages in the middle of the screen, the World Marker, the names on the unit frames (yours, your pet's, your targets' targets' and the party's) and on the nameplates, and the tags and links on the chat's parchment. The nameplates' Name Shade and the chat's Shade Behind Tags and Links are gone; their pages link to Text Shade.
- The soft band behind a unit frame's name stays inside its name plate.
- The configurator: every designer's preview stands on the same dark ground, across the whole preview area.
- Group Frames: your Group Frames party and your raid frames each keep their own places for the name, the health text and the icons, and their own indicators; what you had is carried over to both.
- Group Frames: Your Indicators (the Party and Raid frames' Indicators) is the list and the picked one's look, colour and text; a pick there picks it on the large frame.
- Group Frames and the Personal Display: a Scale row on the Party, Raid and Personal frames and the Personal Display's Shield column, the same size as Edit Layout's Size. It waits while Edit Layout is open.
- Edit Layout: an element's box keeps Size, Position and Snap to. Its own settings (spacing, width, thickness) are in the configurator, one click away with Design >.
- Fader: no switch of its own any more. An element fades as soon as you set it to In Combat or On Mouseover. If your Fader was off, your saved choices go back to Always, so nothing changes on your screen.
- Fader: each frame's and bar's Fade is on its own page now, the last Behaviour row of the Player, Target, Pet, Buffs, Party, Raid and Personal frames, the action bars, the micro menu, the bag bar, the XP bars, the Reminders and the minimap. The Fader page keeps how the fading works and the rows of the chat, the trackers, the widgets and the route.
- Quality Gems show on every item in the game's own bags, bank and guild bank and in Bags by Kind, painted look or not; Grey Out Junk lays a grey copy over a junk item's picture, so the game's own grey for a locked item stays as the game sets it. Your choices carry over.
- Quest Tracker: the chat's look. In the painted look the tracker drops its stone frame and title plate for the chat's dark panel, or its parchment sheet with Parchment on: "Objectives" and the Quests and Professions headings sit on thin lines (Quests with how many you watch), each quest's mark sits in a round rim, a gem before a quest's title shows its difficulty on parchment (in place of the five pips, so titles keep their line; point at the quest for its name), objective counts stand at the right of their lines, and the quest you follow is highlighted like the open conversation in the whisper window. With the reskin off it keeps the game's look.
- Quest Tracker: the game's clicks. Click a quest's mark to follow it, its way shown, and click it again to stop following; click the quest to open it on the map; Shift-click it to link it into the chat line you are typing, or, when you are not typing, to stop watching it; right-click it for the game's quest menu: follow, quest log, map, stop tracking, share with your group, link in chat and abandon (asked first).
- Quest log and Quest List: the chat's look. Their headers are small headings on a thin line, the Quest List's markers sit in round rims, and on the parchment a quest's difficulty is one gem before its title, in place of the five pips, so the titles keep their whole width.
- Minimap: Square Border has a new Chat panel. The square map on the dark panel the chat and the Quest Tracker wear: the zone name at the top left on a thin line, the clock and calendar at the right, a thin line round the map, and Services as a small heading over its buttons.
- Map: clicking the zone name on the minimap opens it. The installer's Features step offers the Map; FPS / Latency is set on its own page.
- Fixed: action bars and other frames you move in Edit Mode stay where you put them after a reload.
- Fixed: action buttons no longer stay blue for lack of mana when you have enough.
- Fixed: the shield on your health bar fits inside the bar.

## 0.23.1

- Chat View: the chat keeps its history. After a /reload or logging in again, each tab shows its last lines again (up to 150), and the whisper window its conversations (your 30 latest, their last 100 lines, and how many you have not read yet). Battle.net conversations start fresh each login.

## 0.23.0

- Chat: Chat View (Chat > Chat Frame > Look: Minimal). A quieter chat in one dark panel: a rail of round tabs on its left, one per chat window, each with its name and a count of the lines you have not seen (the mouse wheel scrolls the rail when they do not all fit); each line under its sender's name in their class colour, the channel's short tag ([G] Guild, [T] Trade) and the time, a run of lines from one person under one name; and a row of round buttons under the lines: S, P, R, I, G, Y, W and E open the line you type in on Say, Party, Raid, Instance, Guild, Yell, Whisper or Emote, then Channels, Friends, the Fight History and the chat settings. The mouse wheel scrolls the lines (Shift: faster), links and names click as in the game's chat, and an item or a spell shows its tooltip under the pointer. While you type, the lines rise above the line you type in. Game Windows keeps the game's chat as it was.
- Chat View: the whisper window. A whisper puts a count on the chat's Whispers tab (its rim lights once) and shows the Whispers widget as before; a click on either grows one whisper window up out of the chat's top edge with every conversation in it: the people on its left (their class picture, an unread count, a dot while a friend or guild member is online, how long ago, their last line), the conversation in bubbles, theirs on the left and yours on the right, their name, level, class and zone at the top with Add Friend, Invite, Ignore and Report, and a box to answer in. The Whispers tab or the close cross fold it back down, Escape closes it. It takes the place of the Whisper Popup Window while Chat View is Minimal.
- Chat View: right-click a tab for the game's own window menu, exactly as on the game's chat tabs: rename it, make a new chat window (on General) and choose in its Settings which chat and channels it shows, close it, lock it, set its font size. New, renamed and closed windows come and go on the rail, and each window keeps its own font size.
- Chat View: the channels you make (/join) get a tab of their own on the rail with their lines; right-click one to speak in it or leave it. Drag the tabs up or down to put them in your order (kept per character), a scroll bar comes when they no longer fit, and their names grow and shrink with Chat Size.
- Chat View: the lines and the whisper window's bubbles glide when you scroll (Smooth Scrolling; off, or with Reduce Motion, they step as before), and stop with the oldest line at the top.
- Chat View: the whisper window has scroll bars for its people and its conversation, and its answer box shows only while you type (Input Box Only While Typing): a Reply line stands in its place, a click on it or on a person opens it.
- Chat View: the chat's Background works on it too. Parchment puts the lines and the whisper window on the parchment sheet in dark ink, None leaves the panel clear, and Set The Background Opacity sets how solid the panel is.
- Round borders are sharp at small sizes: the Services row's buttons and the Round Border styles drew their thin ring as a dotted, cut-off line when small; their rings are now solid and even.

## 0.22.1

- Unit Frames: XP Gain (Bars & Meters > XP & Reputation > Look, on). When you gain experience, the stretch of the experience bar you just gained lights up while a light runs along it to the new end.
- Bags by Kind: Items Glide (Windows > Bags, on). When the bag window sorts again (an item looted, used, sold or moved), the items glide from their old slots to the new ones, an item that changes row slides in from the side, and new items fade in. Switching between the Backpack and Reagent Bag tabs fades the window's items over.
- Bags by Kind: Rolling Money (Windows > Bags, on). The bag window's money rolls up or down to its new sum, its numbers warm going up and red going down. With Loot Flight on, coins you loot fly into it as coins and count it up as they land.
- Bags by Kind: Bags Full Warning (Windows > Bags, on). With your bags full, the Empty kind shows a slot with 0 on it, and when the game says "Inventory is full." that slot shakes once and flashes red; with the bags closed, the backpack button flashes red instead.
- Services: Trays Slide Out (Minimap > Services Bar > Look, on). A group's list slides out from the minimap column like a drawer when you click its button, its rows coming in one after another, and slides back in when it closes.
- The new animations play by command to see them: /mello player xp, /mello bags money (bags open) and /mello bags full. Reduce Motion turns all of them off.

## 0.22.0

- Installer: Mello's layout now fits screens at many more UI scales (1920 x 1080 from the game's own scale up to 0.90, for example), where it said "too small" before.
- Installer: when Edit Mode already keeps the five account layouts it allows, the Your screen step offers Install Without The Layout, and to delete an older MelloUI layout made for another screen (asked first), instead of leaving you stuck.
- Bags by Kind: the Reagent Bag in the bag window. With one on, two tabs on the window's left side, Backpack and Reagent Bag, each showing its items by kind; move items between them as anywhere in your bags, or drop an item on a tab to put it in that bag's first free slot (hold it over a tab a moment and the tab opens). The Reagent Bag's button opens the window on its tab. Before, the Reagent Bag opened in the game's own window, and items could not be moved between it and your bags.
- Services: your addons' minimap buttons (Questie and the others that put a round button on the minimap's edge) are gathered into one more group in the Services row, AddOns: click it for a list of them, and a click on one there is that addon's own, its tooltip too. Off (Minimap > Services Bar > AddOns Group), they go back on the minimap.
- Split Stack: in the box that splits a stack (Shift-click it), the mouse wheel changes the amount, one at a time or ten with Shift held, and a ½ button at the amount's left end sets it to half the stack (191 makes 95; at a merchant, in whole bundles). Both on Windows > Split stack, on by default.
- Fixed: Minimap: on the square map the day / night moon stood half on the zone name's plate and the frame; it now sits in the map's top right corner, clear under the zone name.
- Fixed: Group Frames: a yellow box sometimes appeared beside your party or raid frames, whenever you targeted someone. It was the game's own hidden frame's target highlight showing through; that highlight, the game's ready-check marks and its "not here" icon now stay hidden with the rest of the game's frames.
- Fixed: Heal Effects: casting a heal again and again could leave the light gathering on your cast bar for seconds after the cast ended, with nothing casting. Each cast now keeps its own light even when you press the next one early, and the light never outlasts your cast bar.

## 0.21.3

- World Marker: cleaner and smaller. A smaller flag mark, a slim beam that stands still with a small glow at its foot, and near the place one gold chevron pointing down instead of three rippling ones.
- World Marker: the Wisp (Route > Arrow & Marker: Firefly, Embers or Off). When you pick a new destination, a small light takes off from your character at once, rises, hangs a beat and darts to the place, the same flight every time, and lights it: the beam rises and the mark pops in as it lands. It follows the place as you turn the camera; with the place off the screen it settles into the arrow beside your character.
- Quest Tracker: Progress Motion (Quest Tracker > Look, on). A count going up rolls over to its new number as a soft light runs along its line, a finished objective gets a tick in its dash's place, and a finished quest's last count rolls first before a light runs over its title, its map button turns to the hand-in ? and its turn-in line comes in. It takes the place of the glow behind a line that counted up.
- Bags by Kind: Loot Flight (Windows > Bags, on). An item you loot flies from where you picked it up into its slot, or onto the bag button with the bags closed, and the rarer it is the more it does: a green streak, blue rays and a ring, purple sparks and a shockwave, and a legendary rising in a pillar of light, flashing the bag window's border and saying its name. Turning in a quest, its reward item flies the same way and its money flies as coins into the bag window's money, which counts up as they land.
- Unit Frames: party members show their level in a circle at their portrait, as your player frame does (the game's party frame has none), in your Level Orb look.
- Unit Frames: Level Up (Unit Frames > Frame > Look, player, on). Gaining a level turns your player frame's level number over to the new one with a ring of light, runs a light along the experience bar, and the notice says the level and how many quests it opened in your zone; their givers pop onto the world map the next time it shows them.
- Route: Route Draws In (Route > Route > Look, on). A new route grows from you to the destination on the world map and the minimap, the beads popping in one after another or the line drawn with a light at its head, and the flag pops in as it arrives.
- The new animations play by command to see them: /mello route draw, arrive or wisp; /mello tracker progress; /mello bags loot (poor to legendary, or all) and /mello bags coins; /mello player level.
- Route: Arrival Light (Route > Arrow & Marker, on). As you arrive (at a pin, at a followed quest's giver or turn-in, or into its objective area), the place is put out: the marker's mark sinks onto it in a ring of light with a few sparks, and the Direction Arrow's ring closes, a light running round it, before its row fades away.
- Configurator: the link rows and a few option names (Painted Kit Reskin, Reskin Brightness, Discard Button On Loot and others) are written in Title Case like every other name, and four help texts name the rows they mean instead of pointing above or below.
- Quest List: quest titles, levels and the levels to pick them up now come from the game itself, and 75 more of Forever's quests are listed (on the map once their quest giver is known).
- Data from the game's latest patch: Big Cooldowns knows Sniper Shot and Will of the Forsaken, Heal Effects knows Rotmending, and the weapon buff reminder knows the patch's new sharpening stones, Lesser Wizard Oil and the Scroll of Imbue Chillknife; two spells the patch took out are gone. Spells that only break you free and keep you from being controlled (Will of the Forsaken, Berserker Rage, Escape Artist, the PvP trinket) count as immunities in Big Cooldowns, shown first.
- Route knows many more roads (recorded in game) and finds better ways with them; turn-in and pick-up places know the Riverglades and Mount Hyjal flight points, Stormwind Harbor, Coldridge Valley and the crafting shops.
- Cleaner and quicker after a login or /reload: the interface stays out of sight until MelloUI has dressed all of it, then fades in at once, instead of the game's own look showing first and MelloUI's arriving piece by piece. Preload Artwork loads its pictures during the loading screen again, your party frames (in a raid, your raid frames) and the Personal Display are there with the rest, Route is ready to guide you about three times sooner ("Loading navigation..."), the Services buttons no longer all go grey for a few seconds, and what the Fader fades starts faded.
- Tooltip: Hide Issue Report Line (Tooltip > Look, on). The beta's "Press F6 to submit an issue for this ..." line, and the gap above it, are left out of tooltips; the key still opens the issue report.
- Fixed: Route sent you cross-country, or the long way round, from or to a place whose nearest roads are a side road or a lone point not joined to the rest; such a place now also finds its way onto the nearest main road.
- Fixed: with the Personal Display set to fade in the Fader (In Combat or On Mouseover), an invisible layer over the whole screen caught the mouse, so right-click no longer turned the camera.

## 0.21.2

- Fixed: action bars faded by the Fader (On Mouseover or In Combat) left their out of range and out of mana colours on the screen as coloured squares.
- Action Buttons: the red and blue colours now leave with a faded bar and come back the moment it shows again.

## 0.21.1

- Bags by Kind: kinds of your own. Add kind on Windows > Bags > Kinds makes one; it takes the items you drop on its + slot and the ones its rule matches (an item type and subtype, a word in the name, a quality), before the game's kinds, the higher on the list first. Any kind can be renamed (double-click its name), and a kind's cog opens its settings under it.
- Bank by Kind (Windows > Bank, on): your bank in the same kinds as your bags, inside the game's bank window, with the Kinds list's order, lines, groups and your own kinds, the empty slots folded into one and a + slot in every kind while you hold an item. Deposit and take out as always; the window grows to fit.
- Bags by Kind: Split By Type for any kind, a heading for each item type in its place (Consumable into Potion, Elixir, Food & Drink ...). Split Trade Goods is now Trade Goods' own Split By Type; yours carries over.

## 0.21.0

- Personal Display (new, a module of its own, off by default): your health, power and cast bar under your character in the unit frames' bracket, as Legion's resource display had them, and a shield column beside your character, every shield on you (spells, talents and items, the ones against one kind of damage too), each its own part in its school's colour with its icon beside it, that fills when a shield goes up, drains as it takes hits, turns amber when low and breaks when the last one is gone. The cast bar shows only while you cast. The display hops when you jump, and with Follow Camera Zoom (on) it keeps under your feet as you zoom the camera, never over your character. Place it in Edit Layout at the zoom you play at; Width and Height size the bars. Preview plays a made-up fight on it. The game's own Personal Resource Display is off while it is on, and Hide The Game's Cast Bar (on) hides the game's cast bar too. With Heal Effects (Frame Effects > Heals), Heal Light From Your Character gathers a heal's light at your character instead of the cast bar and flies it from there to your party or raid frames. Your swing timer rides on the bars' rails with no bar of its own: two sparks run out to the ends of the health bar's top rail as your next swing comes due (the off hand's along the power bar's foot). Shots run on the seam between the health and power bars: the reload in cream, then the aim as a red line growing back to the middle, held while you move.
- Personal Display: Big Cooldowns. The buffs you give yourself on a cooldown (Shield Wall, Shield Block, Evasion, Ice Block, Recklessness, a trinket's, every class's from the game's spell data) show as icons above the health bar with their time and seconds, the most important first. Big Cooldown Size sizes them.
- Personal Display: its frame follows Look > Borders > Personal Display Border, every bar look there (Ornate by default, the cast bar's, the thin rims, Single rail, Stone rail, Backdrop) or none, on the bars and the shield column alike. Its bars wear the Bar Texture of the Unit Frames page's Personal Display pick (the pick and its rows were called Personal Resource).
- Fader: a Personal Display row (Always or In Combat). On In Combat it fades out of combat and comes back in a fight, and while you cast. The rows for the Personal Display, the Quest Tracker, the Widget Column and the World Marker are dimmed while their module is off.
- Settings: links where a shared setting is felt: Window Border and Window Title on the Windows page, Level Orb on Unit Frames, Hide The Game's Cast Bar on Unit Frames > Cast Bars, the Painted Skin, Raid Frame Border and Bar Texture on Group Frames, Swing On The Rails on Swing Timers, Notices In Title Font on Screen Text > Combat Text.
- Frame Effects: every text now calls its two parts by their switches' names, Heal Effects and Cooldown Effects.
- Swing Timers stand down while the Personal Display shows your swing on its rails, and the game's own swing timers stay off meanwhile.
- Fixed: the game could crash after a while with the Single rail round the bars: each nameplate's border made a new copy of itself for every size the plate took. It now reuses its one set.
- Fixed: Fader: the Quest Tracker set to On Mouseover did not come back when you pointed at your quests (only after a fight). It does now.
- Fixed: `/mello widgets column` lists what the widget column holds (`/mello widgets` alone opens its settings, so the list never showed).
- Fixed: Fader: an error at login (and the faded parts not fading) when a faded part held the game's new aura buttons, which refuse to be watched for the mouse. Those buttons are now passed by.
- Fixed: Fader: the player frame set to On Mouseover came back while your health or mana was below full; it now stays faded until you point at it (In Combat still brings it back when you are hurt).

## 0.20.5

- Fixed: a parchment tooltip fading out showed a box inside it (the paper laid under its burnt edges). The parchment is cut anew so nothing lies under anything: it fades as one, in tooltips and everywhere else it shows. Restart the game fully once after updating (new parchment textures).
- Fixed: the game's own portraits (Class Icons off) had a square corner at the bottom right of the unit frames' ring; they are round now.
- Fixed: borders round bars (unit frames, cast bar, nameplates, the personal resource display) and auras sat a little away from them. The Single rail now closes on the bar, and the bar's dark background runs in under every border, so nothing shows between the two.
- Fixed: the loot window's stone stopped short of its border, and the world showed through around the items. It reaches the border again.

## 0.20.4

- Chat: Input Box Only While Typing (Chat > Chat Frame > Behaviour, on): the chat input box no longer stays on screen. Press Enter (or /) and it appears; send the line or press Escape and it goes again. It uses the game's own Classic chat style, and gives your own Chat Style back when you switch it off.
- Bags by Kind: the kinds follow the game's item types (Hearthstone, Consumable, Quest, Weapon, Armour, Reagent, Trade Goods, Recipe, Projectile, Bag, Quiver, Key, Miscellaneous, Other, Junk, Empty) and show in the order you choose: Windows > Bags > Kinds, drag a row up or down. Hearthstone starts on top.
- Bags by Kind: a line between sections, and groups (Equipment, Crafting) with a heading you click to fold them. Add your own lines and groups on the Kinds list, rename a group with a double-click. Untick a kind and its items go to their own type or to Other; your old kind switches carry over.
- Bags by Kind: a big kind shares a row with the small ones before it, so Hearthstone and Consumable sit side by side.
- Bags by Kind: pick up an item and every kind shows a + slot: drop the item there and it always goes under that kind. Drop it on its own kind's + to put it back; Items You Placed > Forget (Windows > Bags) puts them all back.

## 0.20.3

- Parchment Style (Look > Parchment): pick how the parchment looks wherever it shows, the sheets you switched on and the quest log, quest and spell book pages. Burnt paper, the new one, stays the default; Classic vellum brings back the vellum with painted brush-stroke edges from before 0.20.1. It switches at once, no /reload.
- Fixed: Edit Layout's Minimap plate covers the minimap as you see it (its frame, the zone name and Services), and the minimap now goes all the way into a corner of the screen, there after a /reload too.
- Fixed: hovering a weapon buff (a shaman's imbue, an oil or a poison) gave an error instead of its tooltip.

## 0.20.2

- Action Bars > Backdrops: each switch now decides its own element's backdrop. On, the bar gets its backdrop and merges into one with the other switched-on bars placed next to it; off, it has no backdrop and no longer joins a neighbour's. A bar you had off beside one that was on drops out of that backdrop: switch it on to keep it inside.
- Action Bars > Backdrops: Totem Bar, a backdrop for the shaman's totem bar.
- Unit frames: the PvP icon has no circle of its own any more; it sits on the top of the level ring, on the player, target and focus frames.
- Fixed: a target too high to tell (and a corpse) shows its skull on the level ring again; the ring's dark disc hid it.
- Edit Layout moves the game's frames too: the unit frames, the cast bar, the party and raid frames, every action bar, the stance, pet, possess and totem bars and the rest Edit Mode places. Their places are saved into your active Edit Mode layout as well (a game preset is copied first, after one question), so Edit Mode shows them after a /reload; their size and other settings stay in Edit Mode.
- Group Frames: Raid Spacing, the room between the raid's frames, now separate from the party's (Party Spacing). Right-click the party or raid frames in Edit Layout for their spacing (the raid also for the gap between its columns).

## 0.20.1

- Windows: a thin stone rail round every window (Look > Borders > Window Border) and a title bar at the game's own size, a red ribbon or a plain band with a rail line (Window Title). The double rail with gem corners stays a choice.
- Windows keep the game's own portrait and its ring in the top left corner, at the game's size, the backpack too. With the Double rail and the Red plate header (Look > Borders), the rails and the plate run behind that ring.
- A new parchment everywhere it shows (tooltips, chat, the trackers, the meter, popups, the character window, quest and spell book pages): warm paper with burnt edges, at any size. Big pages get curled corners.
- Two new backgrounds in every Background choice: Dark gradient and Dark round gradient.
- Stone rail: a new border with its own dark trough for buttons, bars, unit frames, nameplates, raid frames, cooldowns and the minimap (Look > Borders).
- Stone ring: a new Round Border and Portrait Ring with its own dark ground. Level Orb (Look > Borders): the kit's orb or a stone badge round the level on the unit frames and nameplates.
- Swing Timer Border (Look > Borders, also on the Swing Timers page): the swing timers' frame, any of the bar borders. The Cast Bar look is now called Framed.
- Group Frames > Bars: Background puts one of MelloUI's backgrounds (stone, parchment, the dark gradients...) behind the health bar, or none, on the party and raid frames alike, the Designer's preview and the fake raid too.
- Bar borders fit thin bars: slimmer round the reputation and skill bars and the nameplates, and the selected row's highlight is as tall as its bar's frame.
- Nameplates: the cast bar is as wide as the health bar above it, and with a border from the library the level circle sits just past the bar's end.
- Buffs & Debuffs: the debuffs on nameplates count down in plain seconds, without the "s".
- Buffs & Debuffs: the times on your rows, the target's and the player frame's are shorter (59m instead of 59 m), so they fit their icons.
- Fixed: weapon buffs on your buff rows: a shaman's imbues now show, with stones, oils and poisons, first on the rows as on the game's buff bar.
- Attach To The Player Frame (Unit Frames > Player > Buffs & Debuffs): your debuffs, buffs and weapon buffs under your player frame, as the target's are under the target frame, with the same icons and timers. They move with the frame; pick their Direction (left to right or right to left) and Icon Size On The Frame.
- Fixed: nameplates and swing timers that appeared during a fight kept the old frame instead of the border you picked.
- Fixed: /mello auras gave an error instead of its report.
- Minimap: with a border from the library (the Stone rail, the thin rims) the zone header sits on the frame's top at the map's width, and Services joins the frame under the map, as with the Window frame.
- Fixed: the experience and reputation bars could show the old ornate frame over the Stone rail after logging in, or hide the reputation bar's fill, until a /reload.
- Fixed: the backpack's portrait in the bag window fits inside its ring, as in the game's own bag window.
- Fixed: on parchment, text beside an icon or a check box (the character window's resistances, the reputation's check boxes, a reward's name) is written in ink like the rest.
- Fixed: the titles over the character window's details (a faction and its standing, a skill, your rank) are written in ink on the parchment.
- Divider lines: one size in every window (the spell book's and the quest log's were drawn much heavier), and the rail runs on unbroken where it meets its gems.
- Character window: the detail panes' title, line and bar are centred over the text and plates under them, clear of the window's rail, and the line above your PvP rank shows whole.
- New font: MelloFont (Regular and Bold) in the font lists.
- Loot Sparkles (Nameplates > Sparkles, off until you switch it on): the game's sparkle on quest items you can loot stays on through its graphics presets, and golden glints mark the ore vein or herb you walk up to (dim out of reach, bright in reach, grey when your skill is too low). The game settings it needs come back as you had them when it is off.
- Windows: the title bar's maximize and minimize buttons sit on the same steel plate as the close button.
- Fixed: the group finder's close button sat on the end of its title plate; it sits inside the plate now, as on every window.
- Fixed: the macro window's and the tabard designer's title plates were empty; they read Create Macros and the vendor's name again. The stable's plate reads the stable master's name.
- Fixed: the loot window's close button sat on the end of its title plate; it sits inside the plate now.
- Fixed: the Options window's close button sat on the end of its title plate, its Close button in the plate; the close button sits inside the plate now and Close and Apply stay at the bottom, clear of the frame.
- Calendar: the month arrows sit on the title plate either side of the month, the close button inside the plate, and the Filters button just under it (the arrows were hidden behind the plate).
- Edit Mode: with the Double rail the frame's bottom rail lies below Revert All Changes and Save instead of under them, and the close buttons sit inside the title plate.
- Guild bank: the money line shows again below Withdraw and Deposit, and the guild's crest with its gold vines rides the top of the frame, as in the game's own look.
- Fixed: a window's title plate could show its left end beside the portrait ring when the window first opened, until it was opened again.
- The game's bag windows (Bags by Kind off), the merchant, the mailbox, the trade window, the guild window, the collections, the macro window, the trainers, the bank, the guild bank, the auction house, the inspect window, the dressing room, the tabard designer, the stable, the loot window and the AddOns list: with the Double rail the frame wraps the window instead of covering its edge slots, the money, the buttons at its bottom (the guild's Invite Member, Guild Control and View Log, the pet journal's) and the backpack button; their tabs move with it.
- Mailbox: the inbox's Next label no longer runs under its arrow, and no grey bars stick out beside the attachments.
- Trade window: the title plate reads Trade and both players' names stand in full on the band under it, each over its own side; the other player's portrait ring no longer covers the plate with a dark bar.
- Bag window: with the Double rail and Red plate its close button sits inside the plate and the plate runs behind the backpack's ring, as on the game's windows; the search box is as tall as the buttons beside it, and the items' panel, the sort button and the money sit inside the frame's thick rails.
- Windows with the Double rail: controls the game places at a window's edge (the talents' filter button, Apply Changes; the map's quest log gear, scroll bars and side panel button; a quest's Abandon, Share and Track buttons; the quest giver's and the gossip window's text and their Accept, Decline, Complete and Goodbye buttons; the professions' Create All, count and Create row, with the recipe list's end) move inside the frame instead of hiding under it, and search boxes line up with the filter button beside them. The quest log's last quest scrolls clear of the frame.
- Header bands are flat now: the colour of your palette's raised panels with a thin gold line under it, instead of the plate with gem ends (the Legacy challenges' titles and points, the character window's titles and item level, the guild and column headers, the money strip, the quest tracker's and the damage meter's headers, the Battle.net band, the cast bar's text box, the chat windows' header and the minimap's Services band).
- Legacy window: the dividers on the Challenges and Tree pages end at the frame instead of running through it, the challenge list's scroll bar stays inside the frame, a challenge that cannot be opened no longer shows a + over the start of its description, every challenge's + looks the same, and the tree page's rings no longer sit on a dark cut-out band.
- The new social window (O): dressed like the others, with the frame round it, side tabs, friend cards on plates, the search field and the lists kept inside the frame.
- Fixed: the configurator's What's new had stopped at 0.18.1; it shows this version and the four before it again (Earlier versions).
- Search and edit boxes and dropdowns: one look everywhere (the spell book's and the bags' search, the chat and whisper windows' edit box, the configurator's fields and number boxes, every dropdown and filter button): the Stone rail round a dark field, lit while you type or point at it, the dropdowns with a gold arrow.

## 0.20.0

- Group Frames: MelloUI's own party and raid frames, with a page of their own under Unit Frames (and an addon of their own, MelloUI Group Frames). They stand in place of the game's party and raid frames. Show yourself in your party, and on your own while solo. Set their size and spacing, which way the party grows and its order (by role, group order or name), and how the raid is grouped (by group, role or class) and laid out. Move them in Edit Layout. Members out of range fade.
- In A Party (Group Frames > Frames): these frames, or the normal party frames with portraits. The normal ones get indicators of their own, and the Designer designs them too (move or size their buffs, name, role icon, leader icon and ready check), and their role icons are the sharp round badges Group Frames show. With them, you show as a normal party frame while solo, so you can watch your heals and indicators land on it. Both kinds move only in Edit Layout (Party Frames), as the raid frames do.
- Group Frames' bars: the health bar in the member's class colour, a colour of yours, or by health (three colours you pick, from full to low), with its opacity, fill direction and smooth bars. The background and the missing health each take a colour of their own. A power bar for healers or everyone, in its power's colour, the class colour or yours. Incoming heals, shields and the debuff glow show on them as on every frame.
- Group Frames' texts: the name (white, class colour or yours, shortened if you like), the health as a percent, the current health or what's missing, and Dead or Offline.
- Every colour of your own is picked on a colour wheel.
- Indicators: put your own aura indicators on the group frames. Pick a buff by its spell (yours or anyone's, every rank of it) or a debuff by its kind (dispellable by you or your group, Magic, Curse, Disease, Poison, boss debuffs, crowd control). Show it as an icon with its time as a sweep, a draining icon, a square that drains, a bar along an edge, or the health bar's colour while it is on. Put it on one of nine spots with an offset, size it, colour it, and set its time and stacks text (size and place). They work in a fight.
- The Designer (Group Frames > Designer) shows your frame as large as it fits, exactly as the frames look: drag an indicator to move it, scroll over it to size it. Its frame parts move, size or hide the name, the health text, the role icon, the raid mark, the ready check and the centre icon. Under it, a made-up group at the frames' size, and Show the fake raid on screen (also in the Preview menu as Raid Frames).
- Each class starts with a set of indicators of its own: a priest's Renew and Power Word: Shield, a druid's Rejuvenation, Regrowth and Rejuvenation's green health bar, the debuffs you can dispel, and the boss debuff. Each spec keeps its own list, and Copy from takes another spec's.
- Frame Effects (a page of its own under Frames and bars, and an addon of its own, MelloUI Frame Effects), Heals: your heal gathers on your cast bar and flies to the frame of the one you heal; an instant one lands at once. Each kind lands its own way: a heal over time sinks in and pulses at each tick, a shield wraps the frame, protection puts a crest on it, a heal to full raises a column of light, a resurrection lights the fallen one. Group heals reach everyone; Chain Heal hops. Four looks: Holy, Nature, Water and Quiet (By Class picks one). Flying Light off lands it at once; in a raid a calmer landing by default.
- Frame Effects, Cooldowns: your group's big moments on their frames, from the game's own spell data for every class: a roar's fiery ripples, a taunt, Shield Wall's steel crest, Last Stand's heartbeat, an immunity's gold barrier, Evasion's afterimages. Yours, your group's, or both.
- On frames with a portrait (your player frame, the normal party frames) the effects play on the portrait's ring and on the bars, under the ring and the level badge. What lands on you shows on your player frame too.
- /mellofx plays them on your own frame: every heal kind, /mellofx heal for a whole heal from your cast bar, /mellofx fx for every frame effect, /mellofx stop to clear them.
- Hide PvP Badge (Unit Frames > Frame > Look, on by default): the diamond honour badge, or the faction icon, beside the player, target and focus portraits while flagged for PvP is gone.
- Fixed: with Player Portraits on, your own frame no longer shows the game's portrait after a /reload or while the game keeps your class hidden (as while flagged for PvP).
- /mellobug now also reports blocked actions from MelloUI's own feature addons (Group Frames, Frame Effects, Chat and the rest).

## 0.19.9

- Keybind Mode: point at an action button and press a key, a mouse button or the mouse wheel to bind it, with Shift, Ctrl or Alt if you like. Right-click clears a button's keys. Done keeps your changes, and Cancel or Escape undoes them. While it is on, every button shows its key big in the middle. Open it with the Keybind Mode button on the Action Bars page or in Edit Layout, or with /mello keybind.
- Quest List: every group shows how much of it you have done, as a share and a bar. The quests you still have to do come first, and the ones you have done fold into a Done section at the bottom of the group: click it to open it.
- World map: a zone map shows the zone's progress in its corner, a ring of the quests you have done, with how many are left and how many of those you can take now (Zone Progress On Zone Maps, Quest List > Map). A quest giver's tooltip says how many of its quests are left.
- Quest tooltips: the Quest List and the map's quest givers name your other characters who have done a quest or have it in their quest log (Your Other Characters On Quests, Tooltip > Behaviour). Each character is noted when it logs out. /mello alts lists them, and /mello alts forget <name> drops a deleted one.
- Action bars: set a bar's rows, icons, icon size and padding on the Action Bars page (Bars > Layout, pick the bar under Which Bar), with a picture of the bar's shape. They are saved into your active Edit Mode layout once you let go of a slider, and the bar changes after you type /reload (MelloUI reminds you once). If that layout is one of the game's presets, MelloUI asks once and makes a copy to change.
- Buffs & Debuffs: Icon Size, Spacing, Per Row, Grow (left or right) and New Rows (down or up) on Unit Frames > Buffs & Debuffs > Layout. They set MelloUI's own buff rows while those show, else the game's buff and debuff bars in your Edit Mode layout (shown after a reload).
- Quests: the Classic and Forever logos are gone from the Quest Log, the Quest List and a quest's details.
- Quest log: the difficulty diamonds sit under the tick box, so they no longer cover a long quest name or the Dungeon tag.
- Chat, Combat Text, the Quest List, Route and Voice Over are addons of their own now (MelloUI Chat, MelloUI Combat Text, MelloUI Quest List, MelloUI Route, MelloUI Voice Over), each with a checkbox in the game's AddOns list: untick one you don't use and it isn't loaded at all. Their settings stay in MelloUI, and Route's learned roads move into its own saved file at your first logout. Restart the game fully once after updating.
- Fixed: with Route switched off for a whole session, logging out no longer clears the roads it had learned.
- Edit Layout: a Gap box beside Snap sets the room (0 to 10 px) kept between bars and windows you snap side by side. Edges and centres you line up stay exact.
- New art for the controls: the close buttons, check boxes, arrows, + / - buttons, settings cogs and icon buttons (like the bags' Discard and Clean Up), in the game's windows and MelloUI's own, are steel plates with gold studs that light up gold under the mouse. Small arrows and + / - show just their symbol.
- A new portrait border: the windows' portrait ring is a winged border, and the unit frames can wear it too (Look > Borders > Portrait Ring > Winged border).

## 0.19.8

- Action buttons: while you hold a button's key, or press it with the mouse, the whole button lights up in your colour scheme's highlight colour. Its icon turns red while your target is out of range, deep blue while you lack the mana for it, and grey while it can't be used. Switch them with Light While Pressed and Range And Resource Colours (Action Bars > Bars), with the painted skin on or off.
- Borders: a new Raid Frame Border (Look > Borders) sets the border on each raid frame: the Single rail they wear today, one of the thin rims, or the Backdrop with its corner gems. Button Border and Aura Border now also offer the Single rail and the Backdrop, and Minimap Square Border the five thin rims, drawn heavier at the map's size. The Backdrop's gems follow your action bars' Backdrop colour.
- Borders: Raid Border Placement (Look > Borders, under Raid Frame Border) puts that border on each raid frame, round each raid group, or both. The group border shows while Edit Mode's Display Border is on for the raid frames.
- Backdrops: the backdrop round your action bars, micro menu and bag bar can now wear any of the border styles as well as the red or iron gems (Backdrop, Action Bars > Bars). Its inner corners are mitred, and the styles with corner studs show them on every corner, inside ones too.
- Rings: two new rings, Four diamond studs and Plain heavy ring. Round Border offers them, and a new Portrait Ring row (Look > Borders) puts one round the unit frames' portraits in place of the gem ring. An elite, rare or boss shows it in gold, silver or red-bronze with its crest, as the gem ring does.
- Unit frames: Frame Backdrop (Unit Frames > Frame) puts stone behind the player, target and focus frames, framed by the action bars' gems or any border style. It's off by default, and Frame Backdrop Background picks the stone.
- Quests: Auto Accept Quests and Auto Hand In (Quest List > List), both off by default. Talk to a giver and the quest is accepted; talk to whoever takes it and it's handed in, including picking it from their list. Grey, repeatable and daily quests, a hand-in that costs money, and a choice of rewards are left to you. Take The Upgrade picks the reward with the best item level over what you wear, or the one that sells for the most. Hold Shift (the Skip Key) to see the dialog as usual. Voice Over still reads the quest first.
- Cooldown Manager (Bars & Meters > Cooldown Manager): Centre Rows puts a shorter row centred under the full ones, Key Bindings shows each spell's key on its icon, Light While Pressed lights an icon as you press its button, and Count Size scales the charges and stacks numbers. Cooldown Manager Border (Look > Borders) gives its icons any of the border styles. Ready alerts and hiding a spell stay in the game's own Cooldown Manager settings.
- Borders: the unit frames, the cast bar and the personal resource display now have borders of their own (Look > Borders): Unit Frame Border, Cast Bar Border and Personal Resource Border (a frame round both bars, off by default). Progress Bar Border no longer changes the unit frames; whatever you had chosen there carries over to Unit Frame Border. Every bar border now also offers the Single rail and the Backdrop, drawn round the bar so it keeps its full width.
- Borders: four new styles on every border row: "Medium iron, corner studs", "Thin gold, corner studs", "Hairline, corner nubs" and "Heavy bevel, corner studs". Each is drawn at a weight that suits the element, from a button's light rim to the minimap's heavy frame.
- Two new backgrounds wherever you pick one (Window, Backdrop and Button Background): Brushed dark metal, tinted to your colour scheme, and Aged parchment, with dark ink on it as on the other parchment.
- Logging in and /reload: MelloUI now switches its parts on over the first moments after the loading screen instead of all at once. The game limits how long one addon may run at a time, and past that limit it cut MelloUI off for a few seconds after logging in: tooltips, nameplate names and the game menu button threw errors when you moved the mouse over a unit.
- Fixed: matching the micro menu's spacing to the bag bar no longer runs the game's own layout of the menu, which could leave the game's micro buttons throwing errors. MelloUI also no longer stores anything on the game's own frames, which keeps the game's code clear of it.
- Fixed: inside an action bar backdrop, the experience and reputation bars keep their own border and the dark groove behind the fill, instead of the fill sitting on the bare stone.

## 0.19.5

- Quest List map: quests you can't pick up are left off the map: other classes' quests, the earlier steps of a chain you've moved past, quests whose breadcrumb is in your log (the tooltip says which to hand in first) and quests the server only offers under special conditions.
- Quest List: hide a quest you don't want with Alt-click, on its giver's mark on the map or on the quest in the list. Hidden quests stay off the map and the list for that character until you take them; the list's gear menu has Show hidden quests to bring one back.
- Quests no database places (Forever's own) learn their objective spots as you play: each time an objective's count goes up, the spot is remembered for all your characters, and the objective marks and Route use it from then on. Restart the game once after updating: a /reload is not enough, as the spots are kept in a new save file.
- Quest List map: Hide Grey Quests (Quest List > Map) leaves quests far below your level off the map until you take them, using the game's own grey. Quests in your log and the one you track still show.
- Quest List map: objective marks. For the quests in your log, the world map shows where each open objective is done: a faint area with an outline and one mark with the objective's kind (kill, collect, use, explore) and your progress. Zoom in and the area gives way to a dot for every spot. Its tooltip names the mob or object, its level and the drop chance; a click sets a waypoint there. The same marks show on the minimap for the objectives near you, with a small mark and arrow on its edge for the nearest ones just beyond it (needs Route on). Switch them with Objective Marks and On The Minimap, or show only your tracked quests (Quest List > Map). While they are on, the game's own blue quest areas and quest markers on the world map are switched off (Hide The Game's Quest Areas), and come back as you had them when you turn the marks off.
- New /mellobug: if the game ever says MelloUI was blocked from an action, MelloUI keeps what a report needs (the action, whether you were in combat, MelloUI's frame times), and /mellobug shows it ready to copy and send.
- Route: pick how the way is drawn on the world map and the minimap with Trail Look (Route > Look): Red Beads (Route's red dots, now in a gold ring), Gilded Line (one pale gold line) or Waymarks (short pale gold dashes). The destination is now MelloUI's own flag in a gold ring, on the minimap too, where it sits on the edge with a small arrow while it's farther away. Route Dot Size is now called Trail Size.
- World Marker: the destination's mark is now the same flag in a gold ring. Its light beam and the ring of light at its foot follow the Trail Look: red with Red Beads, gold with Gilded Line and Waymarks.

## 0.19.4

- Nameplates: elites, rares, rare elites and bosses wear a new mark. A metal line runs over the name with a crest on its middle: gold, crowned and winged for an elite, silver with a star for a rare, silver with a gold star and wings for a rare elite, and for a boss red-bronze scrollwork round a skull with a wing on each end of the line. The plate itself keeps its own look (no more gold or silver end caps). Switch it with Elite and Rare Marks (Nameplates > Plates).
- Settings: a setting that does nothing in the current setup is now dimmed, with a line saying what wakes it. For example the chat's Hide Input Box and Hide Tabs under the painted chat, the tooltip's health bar settings while Hide Health Bar is on, Dark Mode where a painted skin covers the frames, the unit frame tweaks under the painted unit frames, Combat Text's kinds on the Game style, and the Quest Tracker's Width while it matches the minimap. The Voice Over voices stay live with the voice packs off, since every line is then read aloud.
- Settings: Windows Fade In moved to Windows, as it works without the Fader. The Nameplate Icons switch is now called Nameplate Tweaks, and its tooltip lists everything it switches. Clearer descriptions throughout, among them UI Modifications' switch, the reskin (it also turns Custom Sounds on and puts the layout in once), Chat Tweaks, Class Coloured Names, Remind Below and Tabs Only On Mouseover (it adds to the Fader's chat fade).
- Fonts: Font Styles no longer change the size of text that has its own size slider (the Quest Tracker's headers, Combat Text and the chat). Interface Text Size and Titles & Headers Size are now only your own size on top of the style, and your current look is kept. A Font Style picked while Custom Fonts was off is applied when you turn Custom Fonts on.
- Fonts: removed the Game Text Around You slider, as the game sizes that text itself.
- The Quest Tracker and the FPS / latency readout follow a font change at once. The Quest Tracker's Height and Width can no longer be set so small that nothing fits.
- A new Bar Texture now reaches the tooltip's health bar, the swing timers and the damage meter's race bar at once, without a /reload. The swing timers now follow the Cast Bars bar texture instead of the Experience & Reputation one. Switching Player Portraits on shows the class medallions at once.
- Character window: its parchment is one choice now, Look > Parchment > Character Window: Off, Right pane or Whole window. Window Background no longer offers Parchment; a character window you had on parchment keeps its look.
- Chat: the Dark background is now the chat's own dark panel, with or without Dark Mode. The window and its button column sit on the palette's Inner Panel with a thin border, and the tabs and the input box match it, the open tab edged in the selected trim colour. Background Opacity sets how solid it is.
- Removed the PvP Flag Icon switch (Unit Frames), as this client never showed it.
- Bags by Kind: the bag window now shows the Window Background you pick on Windows > Bags, as the bank does. On Parchment the gold count is in dark ink.
- Unit frames and nameplates: the soft band behind each name keeps one strength of its own, like the on-screen notices. Shade Strength now sets only the UI Shade, the nameplates' Whole plate shade included.
- Cooldown Timers: Colour By Time Left is now Colour And Size By Time Left, as it also makes the last 5 seconds larger and minutes and hours smaller.
- Notices you send to the chat (Send To Chat Instead) now show there even while Chat Notices is off.
- A new route destination plays one sound: the World Marker's own, without the tracking notice's chime. The chime stays when the marker is off or silent.
- Fixed: Health Bar Colour's Class colour for players turned enemy and neutral NPC nameplates green. They keep the game's colours now.
- Fixed: the Default bar texture with Green tinted the game's own health bar art.
- Fixed: switching Bags by Kind off in the settings gave an error.
- Fixed: Frame Art Opacity was lost when the painted unit frames were switched off.
- Tooltip Scale now also scales the comparison tooltips and a linked item's tooltip.
- Distance Under The Minimap now shows with Route On The Minimap off.
- Voice Over: trying a voice in the settings no longer stops the line being read or the lines waiting after it. They go on once the sample ends.
- Bringing the bag bar back (Hide Bag Bar or Bag Slots on Bag Window off, or Edit Mode opened) puts the bag slots in place without running the game's own bag bar layout. Nameplates and Party Markers no longer write onto the game's nameplates, and turning off the large CC icon no longer runs the game's own nameplate layout.
- Custom Sounds: the Equipment and Vendor sounds now follow Inventory, as their greyed rows show. With one of them off, a drop on a gear slot or at the merchant plays the normal drop sound. Selling an item by dropping it on the merchant plays the sell sound.
- Custom Sounds: the quest giver's list rows and Decline follow the Windows switch, and no longer go silent with Clicks off. No error knock for a message Error Messages hides.
- Custom Sounds: Scroll Wheel no longer searches the whole interface at login and every ten seconds. It finds a window's lists when the mouse reaches it.
- Ready Check widget: the ready-check alert sound and the taskbar flash are back.
- Restock: an open Restock List shows a new Remind Below share at once. Its "Restocked:" chat line no longer follows Report In Chat while Vendor Automation is off.
- Reminders: the switch's tooltip now says what it turns off. The widgets' portrait reminders keep their own switches.
- Bags by Kind: with Recent Lasts set to Until Hovered, an item now leaves Recent as soon as you point away from it.
- Dark Mode: Keep Dispel Colours no longer greys out when Buffs & Debuffs is off; it also covers the Cooldown Manager's icons.
- Fader: Fade Everything and Fade Nothing now apply in one step.

## 0.19.3

- Fixed: the Quest List marked quests on the map that the quest giver would not offer yet. A yellow "!" now means the quest is really there for you: a quest that needs an earlier quest of its chain, a profession's skill or a standing with a faction waits until you have it (its tooltip in the list says what it needs), quests for other races, quests you have outlevelled and the other choice of an either-or quest are left out, and holiday quests show on the map only while they are in your log or the list shows Events.
- The Quest List learns from the quest givers themselves: when you talk to one and a quest the list expected is not offered, its "!" goes away for that character, and its tooltip says so. It comes back to be checked when you level up, learn a profession, hand in a quest to that giver or talk to them again.

## 0.19.2

- Fixed: on some characters, right after logging in, a flood of Lua errors ("attempt to call a nil value") from the action bars, tooltips and unit frames, and now and then "MelloUI has been blocked from an action" when using an item from the bags. The Quest List now spreads its start-up work over the first seconds, so MelloUI never asks the game for too much at once.
- Fixed: while MelloUI's World Marker shows, the game's own navigation marker is hidden instead of being dimmed again every frame.

## 0.19.1

- Bag bar: a small arrow beside the backpack folds the bag slots away so only the backpack shows, and brings them back with another click. While you hold an item they come out by themselves, so a new bag can go straight into a slot. The game remembers which way you left it. Switch it off with Collapse Arrow (Action Bars > Bag Bar).
- One look for every control: the check boxes, dropdowns, search and text boxes, tabs, sliders, scroll bars, close buttons and the small +, -, arrow and icon buttons in every window now look like the ones in MelloUI's settings, the game's windows included. Text buttons such as OK, Accept and Create wear the red plate, now with plain closed ends and no diamonds on the sides. With the reskin off they keep the game's own look.
- Settings: every border, every text size and font, and every parchment switch now sit together on Look. Borders has the Nameplate, Minimap Square, Tooltip Class / Reaction and Chat Border Opacity settings beside the kit's borders. Fonts has each element's text size and font: chat, unit frame bars, cooldown timers, FPS / latency, the Quest Tracker, notices and combat text. Parchment has the chat and tooltip switches too. Each element's own page still names its setting, with a button to it.
- The world map's waypoint pins are sharp again: their gem is drawn from the painting's full-size art, nearly four times the detail it had, in every palette.
- New palette: Ember Vibrant, a brighter take on Ember: ember-black panels, vivid bronze trim, bright cream-gold text and a jewel ember red for the selection. Like Ember it comes in Warm iron and Bronze: pick it and its Kit Colours in Look > General, or in the installer, where its card sits under Ember's.

## 0.19.0

- Bags by Kind: your bags in one window sorted by kind, each kind under its own heading: what you picked up lately, gear, quest items, consumables, junk, trade goods and the rest. Small kinds sit side by side, so the window stays about as big as before. All your empty slots fold into one slot that shows how many are free (drop an item on it to put it in a free slot); a special bag's free slots, such as a mining bag's, get a slot of their own. Click a heading to fold that kind into one slot. Junk shows what it sells for, and at a vendor a Sell Junk button sells it all. The bags still open and close as before: with the bag key, at a vendor, the bank, the mailbox, a trade and the auction house. On by default; switch it off on Windows > Bags to get the game's bag window back.
- Bags by Kind, your way (Windows > Bags): switch each kind on or off, split Trade Goods into Cloth, Leather, Metal & Stone, Herbs and the rest, choose how long Recent lasts (until the bags close, until you hover the item, or 5 minutes), and set the columns, the item size, whether the empty slots fold into one, and the order inside each kind (quality, name, newest first or item level). The gear button on the bag window opens these settings.
- Fixed: the Discard button showed the plate's own cog under its bin; its middle is black now.
- Unit frames: Incoming Heals. The heals on their way to someone show on their health bar after the health: your heals in teal, other healers' in a darker teal, shields striped. Forever's player, target and focus frames had none; the party, pet and raid frames keep the game's own. On by default (Unit Frames > Bars).
- Unit frames: Debuff Glow. When a friend has a debuff that can be removed, their frame glows in its colour: Magic blue, Curse purple, Disease brown, Poison green. On the raid frames the border takes the colour too. Debuff Glow Shows picks every removable debuff (the default), the ones your group can remove, or only the ones you can. On by default (Unit Frames > Buffs & Debuffs).
- Unit frames: Bar Background. Pick what lies behind the health and power bars: the painted trough, a flat dark, your Bar Texture in the dark, or nothing, and how solid it is (Unit Frames > Bars). The incoming heals lie on it, under the bars' borders.

## 0.18.5

- Nameplates: Combo Points. For a rogue, and a druid in Cat Form, your five combo points sit in a row on the top edge of your target's health bar, in the game's own art: empty sockets as soon as you target an enemy, lit as you build them, glowing when all five are lit. The name moves up a little to make room. Combo Point Size sets how big they are (Nameplates > Plates).
- Action Bars: every bar can have a backdrop now, each with its own switch (Action Bars > Backdrops): Action Bars 1 to 8, the stance, pet and possess bars, the micro menu, the bag bar and the experience and reputation bars. Off on a new install; the backdrops you had stay on.
- Action Bars: whatever you place together shares one backdrop, in any shape: stacked bars, a column beside a row, the micro menu and bag bar on the end of a bar. Its corners get gems, its inner corners a turned joint, and it shows when one of the bars in it has its backdrop on. It takes the look of the first of them: Action Bar 1, the other bars, the micro menu, the bag bar.
- Action Bars: the experience and reputation bars fit a backdrop they are in, taking the width of the bars beside them (within a limit, so they never stretch far).
- Widgets: Rare Alert. A rare or rare elite nearby, seen on the minimap, as a nameplate, as your target or under the mouse, comes up in the widget column with its face, its name and how far it is and which way, glowing and with a sound as it appears. Click its face to target it; Lead Me There shows the way (Reminders > Widgets).
- Fixed: the target frame's combo points sit outside the portrait ring instead of over its border.

## 0.18.4

- Voice pack: if you have not got it yet, download the voice pack remade for 0.18.3, both parts: [MelloUI_VoicePack_Part1.zip](https://github.com/MelloCro/MelloUI/releases/download/v0.18.3/MelloUI_VoicePack_Part1.zip) and [MelloUI_VoicePack_Part2.zip](https://github.com/MelloCro/MelloUI/releases/download/v0.18.3/MelloUI_VoicePack_Part2.zip) (delete the earlier `MelloUI_VoicePack` folder first, then unzip both into `AddOns`). It is the same pack as in 0.18.3: if you already downloaded that one, there is nothing to download again.
- Route: a quest whose item you make from other items (Traditions of the Bluff: buy four things from four vendors in Thunder Bluff and combine them) now leads you to each of those items in turn, and the Quest Tracker says what to get from whom, then "Next: use ... to make ..." once you have them all. This works for every such quest, Classic and Forever alike.
- Route: a Forever quest item that a vendor sells now leads you to that vendor.
- Widgets: the Quest Items widget also comes up for an item you made yourself and use at the objective (Traditions of the Bluff's Prepared Incense at the burner), where the game names no quest item, for every such quest.
- Quest Tracker: when an objective needs several items first, its "First: ..." line names the one the route is heading for.
- Widgets and Edit Layout: the glow round the widgets, and round an element you drag in Edit Layout, is smaller and softer.
- Widgets and Services: a round button now lights up with a round glow under the mouse, and a square one with a square glow. The widgets' round buttons showed a square light cut into a circle.
- Fixed: Edit Layout let you pick "Container Frame Container", an invisible frame the size of the whole screen (the game's holder of the bag windows).
- Fixed: Route went back to the vendors of a made item after you had made it, when the quest's line words it differently ("Incense created").
- World Marker: near the place it rises above it, with the distance and the name over it and gold chevrons rippling down to it, so it never covers the NPC you are looking for. It glides between its far and near looks instead of popping.
- World Marker: it no longer jumps. Picking another quest or place brings it up afresh there with its beam rising, and when its spot moves to a nearer creature it glides there.
- World Marker: a soft sound as it changes and when a new destination comes up (Marker Sounds, Route > Arrow & Marker, on by default).
- World Marker: the gem and its light beam get smaller the farther the place is, as things do in the world; the distance and the name stay readable.
- World Marker: the arrow beside your character turns smoothly at any frame rate (it moved at most 60 times a second, so it stuttered on faster screens), and its ring follows the camera's zoom.
- Fixed: the World Marker sank into the ground while following a quest, often far below it (the game puts a quest's point at sea level). It now stands on Route's own map pin on the ground, at the place the route leads to.

## 0.18.3

- A new voice pack, remade for this version: every voice at a better pace (each one chosen by ear), the Forever Narrator reads every quest's objectives, and the new quests are voiced. Download it again, both parts (2.5 GB): [MelloUI_VoicePack_Part1.zip](https://github.com/MelloCro/MelloUI/releases/download/v0.18.3/MelloUI_VoicePack_Part1.zip) and [MelloUI_VoicePack_Part2.zip](https://github.com/MelloCro/MelloUI/releases/download/v0.18.3/MelloUI_VoicePack_Part2.zip). Delete the earlier `MelloUI_VoicePack` folder first, then unzip both parts into `AddOns`. The earlier pack still plays until you swap.
- Chat: Border Opacity (Chat, Look) sets how solid the painted border round the chat windows and their button column is.
- Tooltip: Fade Delay (Tooltip, Behaviour) sets how long the tooltip of a creature or an object stays fully visible after your cursor leaves it, before it fades out: 0.1 to 1 second, 0.4 by default.
- Quest List: 96 new Forever quests, and about 200 quests that showed for both factions now show only for their own.
- Fixed: the painted nameplates flickered as they moved: the health bar, its border and the level ring slid a pixel against each other, and the bar's colour sometimes showed past the border. The whole plate now moves as one, as the game's own does.
- Fixed: the Friends button in the chat's button column could show a second ring and background, the game's own, under the painted one.

## 0.18.2

- Discard (a player's request): a button left of Sort on the bag window frees a slot by throwing away your cheapest grey or white junk (at a vendor it sells it instead). It never touches white gear, food, drink, potions, scrolls, conjured items, crafting materials, reagents, ammunition, quest items, keys or anything on your Restock list, never a stack worth 1 gold or more (Never Throw Away Items Worth), and a white item asks first. The same button sits under the loot window's list, and frees a slot only when the loot is worth more.
- Fixed: names on the unit frames, most visibly the party frames, were drawn twice, a little apart, so they looked garbled (since 0.18.1, which removed the plate behind them).
- Fixed: the line you type in the chat began in the middle of the box (since 0.18.1, with the Fonts module on).
- Fixed: the check marks before a creature's quest objectives in its tooltip were hidden behind the tooltip's parchment and stone.
- Fixed: with the tooltip at the cursor (Tooltip, Anchor), the tooltip of a creature or an object vanished the moment you moved off it; it now fades out as the game's own does, so you can still read it for a moment.

## 0.18.1

- Quest List: no window beside the world map any more. It is a page of the map's quest log: a button on the log's top row switches between the Quest Log and the Quest List, and the map remembers which one you left open. The group buttons are one dropdown, and the filters sit in the gear's menu.
- Route knows the streets of the six capitals (Stormwind, Ironforge, Darnassus, Orgrimmar, Thunder Bluff and Undercity): it leads you in through the gates and along the streets instead of round the walls or across them.
- Route takes the portal between Rut'theran Village and Darnassus and the Deeprun Tram between Stormwind and Ironforge, both ways, and counts their time in the arrival time. The world map shows them with the boats and zeppelins.
- The navigation arrow now sits in the widget column, turning in its round button with the place and the distance beside it; the separate arrow on the screen is gone. Its Stop really stops the route: a tracked quest's route no longer comes straight back. Pick a quest, set a map pin or choose a place to start again.
- Chat: the Friends button moved into the button column left of the chat, at the top, above Channels.
- Unit frames: the plate behind the names is gone, so long names fit; the soft shade the nameplates have lies behind every unit frame's name instead. The level sits on a dark disc, as on the nameplates, and the disc is fully dark on both now.
- Fixed: Chinese and the other alphabets in the chat and the whisper windows no longer turn into boxes when the Fonts module sets a font.
- Fixed: Execute Range no longer turns a dead target's health bar purple.

## 0.18.0

- With the painted reskin off, all of MelloUI now takes the game's own look, not only the widgets and the race bar. Its windows (the settings, Fight History, Restock, the copy window) use the game's window frame, buttons, tabs, check boxes, dropdowns, sliders and list highlights, and its menus and tooltips the game's tooltip frame. The damage meter's numbers, the notices, Combat Text, Gains, threat, Services, Restock and the swing timers use the game's fonts, colours and art. Route's World Marker becomes the game's waypoint icon with its edge arrow and map pin, without the beam. The Quest Tracker uses the game's buttons, quest arrow and map pin icon; the Quest List follows the Quest Log's look; the chat shows no shade behind names. Switching the reskin changes everything in place, and the installer's first run still shows MelloUI's painted look.
- Quest List: a minimize button on its title bar folds it away beside the map. A bookmark tab with "Quests" and your done / total count stays on the map's edge; click it to bring the list back. It remembers whether you left it folded or open.
- Swing Timers: the shot bar now has two stages. First the reload, cream and shrinking to the middle, while you can move. Then the aim in the last half second, red and growing from the middle with "Hold": stand still. Moving holds the shot back; the red empties ("Moving") and starts again when you stop.
- Fixed: the Quest List's quest marks no longer vanish from the world map when you click the map, and the list's title bar no longer covers the map's when you click the list.
- Fixed: the Swing Timers' shot bar no longer disappears during a fight.
- Fixed: the first shot or swing after a /reload shows on the swing timers (the bar came up empty for it).
- Fixed: the game's own swing timers can no longer show together with MelloUI's. Switched on in the game's settings while MelloUI's are on, they go off again (after the fight); your choice comes back when you switch MelloUI's off.

## 0.17.1

- Fixed: short freezes while walking with a quest tracked (Route's new ground checks). Routes are worked out a little at a time, so they never stall the game, and the tracked quest's places are priced in one go.
- Fixed: Route no longer sends you the long way round (by boat or far off) when you or the place you go to stand at the edge of a slope or in a building.
- Swing Timers (new, off by default; Frames and bars): a shot bar and a melee bar in MelloUI's look in place of the game's swing timers. The shot bar counts Auto Shot down, the melee bar each swing of your main hand (and a wand's shots), with a thinner off-hand bar under it. Two looks, Cast Bar (with the bar's name and the seconds left) and Hairline; In Combat or Always; Width and Height; out of range a bar dims. Move them in Edit Layout.
- With the painted reskin off, MelloUI's own parts now take the game's own look instead of MelloUI's painted one: the widget column (every widget, Voice Over's too) and the reminders beside your portrait sit on the game's tooltip frame in its fonts and colours, with the game's round button rings and cooldown sweep, and the race bar is the game's meter bar with its round class icons. Switching the reskin changes them in place.
- Damage Meter: the number on raid-style frames. On every raid-style party frame and every raid frame, one small number on the right, beside the health: a damage dealer's DPS (gold, the sword), a healer's HPS (green, the cross). In a fight it is live wherever MelloUI can tell who the frame is (you, and anyone whose class no one else in the group has); after the fight it shows that player's number from the last fight. Point at a frame for this fight, this run and healing. On Raid-Style Frames (Damage Meter page) switches it.

## 0.17.0

- Gains: your money shows too, with the game's coins (loot, quest rewards, sales, mail; several gains add up on one line), and so do other currencies with their own icons. Item Names In Quality Colour (off) shows item names in their quality colour.
- Combat Text: the text over your character in a fight (damage taken, heals, Dodge and Parry, procs, resources) can be drawn in MelloUI's soft look, in one of three styles: Lanes (damage falls on your left, healing rises on your right, procs above your head), Feed (one column over your portrait, newest on top, with the healer's name) or Classic (one stream over your head, restyled). Game stays the default. Preview plays a sample, each kind has its switch, Shade Size makes the shade behind the lines smaller (or none), and each style moves in Edit Layout. The same tab (Screen Text, Combat Text) has the game's switches for the damage, DoT, pet and healing numbers over enemies.
- Combat Text: Your Damage draws the numbers of the damage you deal in MelloUI's look too, at each enemy's nameplate, in one of three ways: Rise (straight up, as the game's), Fan (up, left and right in turn) or Stack (a short column beside the enemy). In the Game Numbers Font, as the game's own. Crits are gold and bigger, spells violet, a dodge or parry a word; it keeps the game's feel: as big, starting on the enemy, the killing blow too. Only your own and your pet's hits on the enemies you fight show, never another player's. In a group, or with enemy nameplates off, the game's own numbers show (only they know whose hit it is). Game, the game's own numbers, stays the default.
- Damage Meter: MelloUI's own meter replaces the game's (its windows no longer show while it is on; switch it off to get the game's back). Three numbers on top of your frame (movable in Edit Layout) and of each party frame (this fight's DPS, this run's, healing), a race bar for the group in fights in the painted bar frame, with class medallions and your gold pin (its Width and Height in the settings and in Edit Layout), a summary in the widget column after each fight, and a Fight History window with every fight of the session grouped by run, opened from a new chat button. Pets count for their owner.
- Fixed: the frame rate dropping in fights (from about 160 to 66) while the target of target showed a player: MelloUI no longer redraws its portrait, power bar and name over the game's every frame. The class medallions, bar textures and short names look the same.
- Edit Layout: right-clicking an element can show its own settings too (the race bar's Width and Height), the same as in the settings window.
- Fixed: a widget's dark shade covers all of its text, also Voice Over's name and long subtitles (the last lines and the name sat outside it).
- Fixed: Execute Range shows its purple on the target frame with Bar Texture: Default too (it came out almost black).
- Fixed: Health Bar Colour's class, reaction and By health colours show on the unit frames with Bar Texture: Default too (they came out a grey-green).
- Preview: a new button in the settings window's top bar plays a short scene of how your interface behaves in a fight, with made-up names and numbers: resting, the pull, the fight and after it. Solo Fight and Party Fight play everything (in a group: stand-in party frames where yours sit, the meter's race bar, a healer drinking, a loot roll); or pick one part to see it alone: the Fader, the reminders, the widget column, the party frames, the damage meter, Combat Text or Gains. Out of combat only; Stop ends it. `/mello preview` does the same.
- Fixed: with a Health Bar Colour other than green, an enemy someone else tapped (no loot for you) is grey again on its nameplate and the target frame, as the game shows it.
- Fixed: the square minimap's zone name sits on its frame's top rail also with Services off or not merged into the frame (it floated above the frame), with the clock beside the calendar.
- Fixed: loading a profile (or the installer's setups) no longer changes your own Dark Mode chat setting.
- Fixed: a bag moved near the screen's edge in Edit Layout no longer pushes the other open bags off the screen (the game stacks them on it); the whole stack is kept on the screen.
- Chat: the chat's own buttons are back, beside the chat in round buttons: the chat menu (Say, Party, Guild, Yell, emotes and the language you speak), Channels and Friends. While you speak more than one language, the one you speak shows on the line you type in. Chat Buttons (Chat, Look) switches them.
- Fader: a new page (The look) to fade parts of the interface away while you do not need them. Each frame, each action bar, the stance, micro menu and bag bars, the experience bars, the chat (with the line you type in), the minimap, the trackers, the reminders by your portrait, the widget column and Route's arrow and World Marker can show Always, In Combat (faded out of combat, back in a fight, with a target or when you point at it) or On Mouseover (faded until you point at it, fights too). Fade Everything fades the whole interface out of combat at once. Unit Frames' Fade Out Of Combat is the Fader's Player Frame now (your setting carries over), and Windows Fade In and the chat's Tabs Only On Mouseover moved onto the page too.
- Settings: one size per thing on the screen on Screen Text, Combat Text: Text Around You (MelloUI's styles), Game Text Around You (the game's own) and Numbers Over Enemies (it was World Text Scale; it sizes Your Damage too), each dimmed when it does nothing; the search still finds the old names. The game's meter skin is dimmed while MelloUI's meter is on, the race bar's sizes are Race Bar Width and Height, and the Widgets tab names the Fight Summary.
- Route goes round mountains: it knows the walkable ground of both continents and Zephras Isle, measured from the game's own terrain, so the dots lead round a ridge or a cliff instead of over it (Northshire to Stone Cairn Lake leads out of the valley and round). Where no ground is known, the straight line is marked as a guess: "straight · no known way" instead of a time.
- Services' nearest innkeeper, flight master and the rest: one in your own zone wins a near tie (from Deathknell the innkeeper is Brill's, not the Sepulcher's), and Tirisfal's and Silverpine's roads are fixed (the route to Brill no longer went round through Silverpine).
- Two more widgets in the column: Quest Items shows a quest's item while you stand in its objective area and carry it (the objective's progress on its ring, how many you have), and a click uses it (out of combat). Healer Drinking tells a tank between pulls that a healer of the group is drinking, so you wait before the next pull. Each has its switch on the Reminders page's Widgets tab.
- Buff reminders by your portrait: a poison, an oil or a sharpening stone that ran out on a weapon (or has two minutes left) while you carry one to put back on; one of your own buffs missing on you (Arcane Intellect and a mage's armor, Fortitude, Inner Fire and Divine Spirit, Mark of the Wild, a warlock's armor); and your group buffs missing on the others in your group, with their names when you point at it. Only buffs you can cast. Each stays up until it is back on, anywhere and in fights too, and a click puts it back on: the poison or oil on its weapon, the buff on you, or on the next one in your group who lacks it (out of combat: the game allows that click only then). Each has its switch on the Reminders page's Widgets tab.

## 0.16.0

- Voice Over is a small widget now: the speaker's face in a round frame, their name and the line, and a gold ring round the face that fills as the line plays, with the time left (a book: the whole book, "Page 2 of 5"). Point at it for Pause, Skip, Lines (each line's length and the whole wait) and the padlock; right-click stops. Subtitles and 3D Portrait stay; move and size it in Edit Layout.
- New widgets in one column, each with a gold ring for its time: loot rolls (Need, Greed and Pass on it, in place of the game's roll windows), the way back to your corpse (Resurrect on it once you are there), a timed quest's clock, summons and resurrect offers (Accept or Decline; the game's own popup turns see-through meanwhile), the leader's ready check (Ready or Not Ready on it, in place of the game's box), whispers (the conversation's window opens when you click Reply), a pet that is not happy (Feed Pet), outbid, sold, won and expired at the auction house (click for the way to a mailbox), your crafting batch ("Crafting 12 of 20", Stop) and a profession cooldown that is ready again. Each has its switch on the Reminders page's new Widgets tab; move and size the column in Edit Layout or, unlocked, drag any widget; Lock The Widgets keeps it put.
- The column keeps order: Voice Over holds the bottom place, so nothing moves what is being read, and a fight never stops it (Compact In Combat shrinks it to the face and ring). Loot rolls, summons, resurrect offers and ready checks sit right above it, then the rest. At most four show at once (Most Widgets Shown, 2 to 6); the others wait in a slim "+2 more" row, a click lists them. Whispers, the auction house, profession cooldowns, Feed Pet and crafting step aside in a fight and come back after it.
- Threat without a meter: in a group fight a thin bar in the bottom rail of an enemy's nameplate (where no cast bar covers it) fills toward the point where it would turn on you, gold while safe, amber when close and red once it is on you (for a tank: red when a mob is not on you), nothing else on the plate. The Threat widget says "Ease off" or "Aggro" only when it matters, and for a tank how many mobs are not on you; point at it for the group's threat on your target. Threat Line is on the Nameplates page, Threat on the Widgets tab.
- Nameplates: the level circle now sits on the right end's diamond, covering it, and the name is centred on the plate.
- Route: the way on the map and the minimap is a line of red dots, and the World Marker's gem is lit by its beam, with a ring of light on the ground at the beam's foot.
- Bags: junk items show grey in your bags, the bank and the guild bank (Grey Out Junk, beside Quality Gems).
- Bags: a special bag's slots (a mining pack, an herb bag, a quiver ...) have their border in the bag type's colour.
- Three more reminders by your portrait: bags almost full (Free Slots, 2; a click shows the way to a vendor; it stays until you make room, fights too), talent points to spend and Well Fed's last two minutes. Reminders there stay up in towns like Sentinel Hill or Lakeshire too, not only in inns and cities.
- Whisper windows have four small buttons on their header: Add Friend, Invite To Group, Ignore (it asks first) and Report, which opens the game's own report window for their last whisper. A button dims when there is nothing to do, and its tooltip says why; a Battle.net conversation has Invite and Report.
- Gamepad UI: the Quest List's map marks are back with a controller. Point the cursor at a quest giver, an entrance, a dock or a zone badge for its tooltip, and press A to use it; the map stays smooth.
- Fewer settings that meant the same thing, your choices carried over: one Show Names As on Look for the unit frames, nameplates and chat (with the chat's five forms); one Class Coloured Names for chat and tooltips; one Text Shade for the zone text, the messages in the middle of the screen and Route's arrow and World Marker.
- The tooltips and the chat windows have one Background choice each: Painted, Parchment, Dark or Game (the chat also None). Nameplates: Name Shade's Whole plate replaces the UI Shade's Nameplates switch, and the shade follows the UI Shade's Shade Strength.
- The tooltip's health bar texture is an Apply To switch on Bar Textures; Dark Mode's Icon Border is part of its Buffs & Debuffs switch; Route's announcements follow On-screen Notices and Notice Sounds; Restock's reminder is part of the Restock switch.
- The Quest Tracker's and the Route arrow's size is Edit Layout's (the mouse wheel), as for every other element; a size you set before is kept.
- New files: restart the game once after updating (/reload doesn't load new files).

## 0.15.0

- Gamepad UI: Escape > Options no longer shows "MelloUI has been blocked from an action only available to the Blizzard UI", and Escape no longer freezes the game. The world map no longer freezes with a controller either: the Quest List's map marks (quest givers, zone badges, entrances, boats and zeppelins) are off while the Gamepad UI is on and come back when it is off. The MelloUI entry of the Escape menu is hidden while the Gamepad UI is on (type /mello); without the Game Menu reskin it now sits under the menu. If a "blocked" popup turned MelloUI off, turn it back on in the AddOns list.
- MelloUI's questions (load a profile, go back to "Before install", restore or delete the macro backup, Restock's Suggested, the Edit Mode layout question on another character) now ask in MelloUI's own window; Escape there closes only the question. With the Gamepad UI on, a new character is not asked at login: a chat line says where to pick the layout.
- Route: an objective that needs an item first now leads you to where the item comes from. Marla's Last Wish sends you to Samuel Fipps for his remains before Marla's Grave, with the arrow, the World Marker and a "First: loot Samuel's Remains from Samuel Fipps" line in the Quest Tracker; the moment it is in your bags they all go to the objective. 33 quests work this way.
- World Marker: far away a beacon with the distance and travel time under it, faint in the middle of the screen; within 100 yards a pin that stays on the place (the NPC, the object, the item to pick up); hidden inside a quest's objective area; steady at every border, no flicker. The first route of a session shows "Loading navigation..." while the roads load, and the arrow shows it is working.
- Active buttons stand out: whatever is on, checked or selected now wears one clear look, a thick gold ring with a soft glow around and inside it, its icon a little brighter. Your stance, form or aura on the stance bar (in combat too), auto attack and other active abilities on every action bar, the pet bar, the possess and vehicle bars and the extra action button, an open bag on the bag bar, the micro menu button of a window you have open, the selected tab of every window and of the settings window, side tabs, the spell book's tabs, the selected row in lists and the friend you selected in your friends or ignore list, ticked check boxes and your choices in the installer. It follows your palette, and it belongs to the painted look, so without the reskin the game's own look stays.
- Nameplates show the level number on a dark disc. Elites, rares, rare elites and bosses get metal marks: a crest before the name on nameplates, and the portrait ring and level orb in the metal on the target and focus frames (gold crown, silver star, gold star in silver, red-bronze skull). Each can be switched off.
- Minimap: back to its normal size by default (it came in at 150 %), with new Width and Height sliders on the Minimap page instead of the size; the border, buttons and zone name keep their size, and the Quest Tracker now hangs right under the map, as wide as it, moving and resizing with it. A size you set yourself in Edit Mode is kept; layouts fitted by 0.14.0 are offered "Fit to this screen" once.
- Quest List: 19 real quests with "Test" in their names were missing and are back: Test of Faith, Endurance, Strength and Lore, The Test of Righteousness, The Test of Skulls, The Gordok Taste Test, Toxic Test and The Final Test.
- /mello on its own opens the Configurator again.
- A calmer settings window: the Configurator was rebuilt. The side list has one entry per part of the game in five groups that fold; every page has its tabs on top and the same sections (General, Look, Text, Layout, Behaviour, Sound, Advanced), and every option is in exactly one place (the settings for the whole interface live on Look; other pages show a link row that jumps there). Unit Frames, Action Bars and Windows pick the frame, bar or window at the top of the page, with Copy from... and an All button on a row that differs between them; Unit Frames has a live preview. Rows that don't apply are dimmed with a line saying why, never hidden. Search shows where an option lives and jumps to it, lit for a moment. The calmer look: the stone only round the window, flat buttons and tabs, thin sliders with a box you can type a number into; the installer and the Restock windows wear it too. Dynamic UI Modification's window is gone: its choices are pictures right on the pages. Reset this page (it asks first) puts a page back to its defaults and leaves your own preferences, Dark Mode's too.
- Edit Layout: the one place to move things, from the Edit Layout button at the top of the Configurator or /mello edit; it replaces Unlock the Windows, Auto Snapping and Reset positions, and your saved places are kept. Drag anything, the mouse wheel resizes it, right-click opens its size, position, what it snaps to, its reset and All options >; Ctrl+right-click resets it, Shift keeps a drag in a straight line and the arrow keys nudge the one you clicked. Elements snap to their neighbours' edges and centres with a guide line. Nothing sticks until you press Save (Discard puts it all back, Reset all asks first); a fight pauses it and keeps your changes. The action bars and the game's other Edit Mode parts show Move via Edit Mode, which opens the game's Edit Mode, and Edit Mode has a MelloUI Edit Layout button to come back.
- The Quest Log and the Quest List look like they belong together: the Quest List's rows are the Quest Log's (the same fonts and sizes, spacing, columns, section headers, search box and scroll bar), with a small round bullet before the line under a title and the difficulty pips and the Classic / Forever stamp in one column on every row, both stamps as wide as each other. On parchment the stamps are ink stamps and a hovered row keeps its ink dark; the logo beside a quest's name on its page is the same stamp.
- A new voice pack, MelloUI_VoicePack: every quest line (the offer, the objectives, progress and turn-in), every greeting and gossip page, and every page of a book, letter, note, plaque or sign is voiced, each NPC with one voice for all of its lines, a narrator for stage directions, for quests an object or an item gives and for the books. It is a separate download in two parts from the releases page (unzip both into the same folder) and replaces the old pack, which is no longer offered: put MelloUI_VoicePack next to MelloUI and tick it in the AddOns list. With only the old pack installed, Voice Over still plays it and says once where to get the new one.
- Voice Over: quest objectives play only from the voice pack, in the quest giver's voice, after a quest offer and with the quest log's Read button. One switch, Quest Objectives, replaces Include Objectives and Read The Objectives Too, and text-to-speech never reads objectives or their counts.
- Voice Over reads books, letters, notes, plaques and signs aloud, the whole book: open it and the narrator reads from that page to the last, with no page turning, and goes on when you close it or walk away. Turning a page reads on from there, another book takes over, Stop ends it, and a page waits behind a quest line instead of cutting it off. Read Books And Letters Aloud (on) switches it off.
- Voice Over's Voices tab: Speed, Volume and the NPC voices are under Text-to-Speech, since they only change text-to-speech (recorded lines play at their own pace, at the Sound Channel's volume); they are dimmed while Read Unvoiced Lines is off. Race Pitch & Speed and Profile Strength are gone.
- Fixes: Use Guild Funds no longer says the guild bank paid when the shop closed before the repair went through: it looks at your gear and says when the guild bank could not pay. The copy window (/mellolog, a profile's share string) wears MelloUI's window look with its title on the plate. The damage meter's "not active" line is dark ink on its parchment. The tooltips' Dark Backdrop and Dark Border, the Dark background of the bags and the professions window and every portrait disc follow your palette. The Services list's Stop route button is flat and its hint full-size. The Configurator's tour has all its steps again.
- New files: restart the game once after updating (/reload doesn't load new files).

## 0.14.0

- Six new palettes beside Ember, MelloUI's warm brown and bronze: Obsidian (black glass and pewter), Royal Azure (deep navy and gold) and Fel Ember (charred black, fel green and void purple), each with a Vibrant version. Every palette has its own painted kit, so the rails, gems and plates change with it, and MelloUI's windows, texts and highlights follow the one you pick. Choose it on Home > Your setup (Palette, above Kit Colours), in Dynamic UI Modification or on the installer's Look step in Fresh start. Kit Colours then offers the palette's own kit or the Original; under Ember it is Warm iron, Bronze and the Original as before. Full experience and Reskin only put in Ember; No reskin keeps yours. The download is bigger for the new art (about 31 MB).
- A soft shade for the whole UI: every outline of the painted kit casts a soft dark shade that follows its own shape, so windows, bars and frames stand out from the world. It covers the windows with their title plates, rings and crests, the action bars, micro menu and bag bar, the cast bars, the unit and party frames, the chat windows, tabs and whisper popups, the bags, the minimap column with the Services bar, the objective tracker and the Quest Tracker, your buffs and debuffs, the battleground and event widgets, and the nameplates on Whole plate. It is on at 70 %: UI Shade and Shade Strength (30-90 %) are on UI Modifications' General tab, and Dynamic UI Modification has them too, with a switch for each area.
- Centre Text Shade (Tweaks, on by default, after Zone Text Shade): the game's messages in the middle of the screen in the zone text's look. Red errors, yellow quest progress lines, raid warnings and boss emotes each sit on a soft dark shade that fades with the line, without the heavy outline, in the game's own colours. Outlined Text brings the outline back; off, the game's own look. Private boss emotes keep the game's look.
- Reminders, a new page under Quests and travel: one small round button beside your portrait reminds you of an errand, then tucks itself away after a few seconds. Restock (supplies running low), New Mail, Repair Gear (at the durability you choose; broken gear goes first) and Trainer (new class spells at your level, a profession's next rank). Several at once show as one button with a count: point at it and the others slide softly out of it, and the tooltip lists them all. A click routes you to the nearest place for it; close to the NPC the glow brightens and a click targets them. Right-click is Not now. A gentle gold glow pulses for a few seconds, then stays steady (Glow: pulse, steady or off; Reduce Motion keeps it still). In an inn or a city every reminder stays up until it is done (restocked, a mailbox opened, gear repaired, the spells or the rank learned) or you leave, and Not now there hides it until you next enter one (Stay Up In Rest Areas, on). The button sits left of, above or right of the portrait (Place); with the player frame hidden it has a place of its own to drag while the windows are unlocked. It is on after this update; the Reminders page switches it, and each reminder, off.
- Restock: each character keeps a list of what to carry (drink, food, arrows or bullets, class reagents), starting with suggestions for its class from level 5 (a new character is not nagged before it has any gold), and older, lower-level stock counts too. A line that drops below half its amount (Remind Below) brings up the reminder, and a click routes you to the nearest shop that sells it. At a shop that has it, a small list beside the shop window shows each item, how many, the price and the total, with Buy, Not now and Edit list. Nothing is bought until you click Buy, and never more than you can afford or carry. The Restock List window (Edit on the Reminders page, or /restock) takes items dropped from your bags or a shop. Vendor's Report In Chat says what was bought.
- Gains, a new page under Quests and travel: short lines beside your character show what you just gained, each on the on-screen notice's soft dark shade, without an outline. A skill that goes up says "+1 Defense 57 / 80" (weapon skills, Defense, professions, secondary skills and languages); a new rank learned from a trainer only changes the numbers after the name. An item that comes into your bags says "+3 Linen Cloth" with a small gem in its quality colour before the name (loot, quest rewards, crafted items, mail and trades); what you buy from a merchant, buybacks too, says so with a quiet "bought". Gaining the same skill or item again while its line shows adds to that line and brings it to the top; the newest line is on top, at most five show, and each fades after a few seconds (Show For, 5 s), the oldest first. When one loot brings more items than that, the best of them are shown. Moving items between your bags, the bank and your gear never counts, and money is never a line. Skill Ups, Show Skill Values, Looted & Received Items, Bought Items and Junk Items switch each part. Unlock the Windows shows sample lines to drag it where you like; Reset positions puts it back. It is on after this update.
- The Services bar has a sixth group, Errands: your reminders (Restock, Mail, Repair Gear, Trainer), each with how it stands, one click from where it sends you. The row of groups is a little shorter to fit six. On a map where you can't be placed the bar now says so, instead of saying none are known on your continent, and First Aid trainers called medics are found too.
- The Quest Tracker puts the nearest quest first, the quest you follow staying on top, with each quest's distance beside its name ("240 yd", "1.2 km"), and a finished quest says who takes it and where ("Turn in: Gryan Stoutmantle, Sentinel Hill"). Nearest Quest First, Distances and Turn-in Line are its new options, and the arrow on the tracker's title switches the order. It needs Route.
- Quest tooltips (Quest List, Tooltips): an item one of your quests asks for shows the quest and your progress ("Quest: Red Linen Goods (4/6)"), and an NPC who takes one of your quests back says "Turn in here" once it is ready, or a quieter "Quest ends here" while it is in progress.
- Flights (Route, Flights): at a flight master the flight map's title band says where your route flies and about how long it takes, and a small gem marks that flight point; pointing at a flight point shows its flight time. While you fly, the Direction Arrow points at your landing and counts down to it, also with no route set, and Route Announces says the take-off and the landing. Flight times are learned as you fly.
- Zephras Isle: Route places you on the isle and routes there, the Services bar finds its innkeeper, trainers, repairer and vendors, and the Quest List shows the isle's quests on its map and in its Continent filter. Characters not yet in a faction see what is open to both. Where Route can't place you it says so once, and /route status names your map.
- Fade Out Of Combat (Unit Frame Tweaks, off by default): your player frame fades away while nothing needs it. It comes back in a fight, with a target, while your health or mana is below full, when you are dead, when you point at where it sits, and while the windows are unlocked or Edit Mode is open. Faded Opacity (0-50 %) keeps some of it in view. Pet Frame Too (on) fades your pet's frame with it and brings it back while your pet is hurt; switched off, the pet frame always stays.
- Quality Gems: every item in your bags, the bank and the guild bank shows a small gem in the top-left corner of its slot, in the colour of its quality (the gem the parchment tooltips put before item names): grey for junk, white for common, then green, blue, purple and orange, so junk and better items stand out at a glance. The stack count keeps its corner. While the game shows its own mark in the top-left (the junk coin at a merchant, the upgrade arrow, the "!" on an item that starts a quest, the quality badge on a crafting reagent) the gem moves to the top-right corner, and an item the search box dims has its gem dimmed too. It is on by default: Quality Gems (UI Modifications, Windows tab, Item Slots) switches it for all three windows. The gems belong to the painted slots, so a window without the reskin shows none.
- Tooltips on parchment: an item's name gets a small gem in its quality colour and a player's name a gem in their class colour, so qualities and classes can be told apart again. Items, and players shown in their class colour, are written in dark ink. The parchment inks are a touch darker so every line reads clearly, and grey lines stay a neutral grey.
- Macro Backup is now a switch on the Profiles page, off for everyone: the game keeps your settings. Switched on, a copy is kept in account macros, and it comes back only when you ask (Restore on the Profiles page, or /mello backup restore). The old MelloUI1, MelloUI2… macros are removed by themselves once your settings have loaded normally, which frees their slots. /mello backup and /mello status say how the copy stands.
- New tags: every option this update adds has a small gold New tag in the settings window, right after its name. The tags also show the way there: on its page in the side list (and on a group's name while it is folded), on the tab that holds it and the side-list shortcuts that open that tab, inside the Dynamic UI Modification button, and at the top of What's new. The next update's new options take the tags over.
- A search box at the top of the settings window's side list: type two letters or more and the list shows the options that match, best first: a name that matches, then the page, tab or section an option is on, then what it does. Each result shows its page and tab over its name, and its New tag when it is new; point at it for its whole place and what it does. Click one, or press Enter on the one marked (Up and Down move), and its page opens right at that option, lit up for a moment. Escape or an empty box brings the side list back, and a fight that starts while you type gives the keys back to your character. It also finds Your setup on Home, Macro Backup, the Layout switches, and Dynamic UI Modification, which it opens.
- Items you can't use and spells you can't learn stay on dark red under every palette (merchants, trade and trainers).
- Known issue: with the game's Gamepad UI on, opening the world map can still freeze the game. This needs more work and will be fixed in an update. (Two causes are already fixed: the route drawn on the map always stops, and MelloUI no longer builds its map pieces inside the open map one by one.)
- Smaller fixes: the window borders you chose are right again after loading a profile; the chat's Background Opacity row follows the game's opacity slider while the settings window is open; the Quest Tracker keeps clear of the minimap column after /mello layout apply and after switching the reskin on too; Fit to this screen now says "Your layout was fitted to this screen."; the installer places the Quest Tracker and your buffs right under a bigger minimap at once (its fit now measures the minimap's frame as the game draws it); a long dropdown list (the fonts and any other long list of choices) no longer runs off the screen: it shows up to 18 choices (never more than half the screen) with a scroll bar, scrolls with the mouse wheel, and opens at the choice you have; tooltips on parchment stay dark ink during a fight: a spell on cooldown (from the action bars, the spell book, talents or a macro), a buff or an item no longer turns back to the game's bright colours with an outline, the "Press F6 to submit an issue" line included, and a party member's name keeps its class gem
- If you put Mello's layout in with an earlier version, press Fit to this screen once on Home > Your setup (or type /mello layout apply): the Services row under the minimap is shorter now, and the fit closes the gap under it.
- New files: restart the game once after updating (/reload doesn't load new files).

## 0.13.7

- Lighter textures: the painted kit, the window art and the icons now ship compressed (BLP), small pieces packed into a few atlas sheets, and art drawn smaller than its size scaled to what the screen shows. The textures take about 30 MB instead of 96 MB, and a look loads 113 files instead of 330 during the loading screen (12.6 MB instead of 45.8 MB), so first opens and loading screens are quicker. Every compressed piece was checked against its original; pieces where compression would show stay uncompressed.
- New logo: the MelloUI emblem in the AddOn list and the configurator, the whole logo on the configurator's home page.
- A first-time setup: on your first login MelloUI opens its installer and asks how you want to start. Full experience is Mello's own setup (the reskin, the features and Mello's Edit Mode layout, fitted to your screen); No reskin keeps the game's look with MelloUI's features on; Reskin only is the painted look with the features off; Fresh start walks you through the look, the minimap (Round or Square), parchment and dark mode, fonts, the features, your screen, chat and windows one step at a time. In Fresh start every feature starts off: switch on the ones you want, or every one with All features, and each one you switch on comes with Mello's own settings for it. The Review page lists what will change before anything does, your setup is saved as the profile "Before install" first, and after Install you have 15 seconds to Keep the new one, or it goes back by itself (Revert at once). Install… at the top of /mello (or /mello install) and Install again on its Home page run it any time; your UI scale is never changed. The welcome popup is gone: the installer's last page offers the tour, and after an update you get one short line in chat instead. Switching the reskin on by hand, or /mello layout apply, now puts Mello's Edit Mode layout in fitted to your screen too.
- A new configurator: the MelloUI emblem stands on the top rail with the window's name on a short plate under it. The top bar holds the Layout group on the left (Unlock the Windows, a new Auto Snapping switch and Reset positions, which were on the UI Modifications page: dimmed, with a note, while UI Modifications is off) and Install…, Dynamic UI Modification and the close button on the right. With Auto Snapping off a dragged window stays exactly where you drop it. The modules sit in a side list by group (The look, Quests and travel, Chat and sound, Frames and bars), each with its icon; a folded feature there (Dark Mode, Fonts, Chat, Unit Frames, Nameplates, Tooltip) opens UI Modifications right at its switch, a group folds away with a click, and a name too long for the list shows in full when you point at it. Pages slide and fade into place and tabs fade (at once with Reduce Motion), and the side list glides on the wheel like the pages. Home has the whole logo, the Tutorial, What's new (the older versions a click away), Your setup (your profile, Kit Colours with a Change… button, your screen, Install again) and Help. Loading a profile, from Home or from the Profiles page, asks first; /mello profile load still loads at once. The window stays where you drag it, and at a large Font Style it grows wider so UI Modifications' tabs keep to one row.
- One on-screen notice for all of MelloUI: the line in the upper third of the screen that Route, the Services bar and the Quest List show now matches the rest of the UI. Soft text in the palette's colours (gold for a new destination or an arrival) sits on a dark shade with soft, blurred-looking edges instead of an orange outline, follows your Font Style, and works with Route switched off. Unlock the Windows shows a sample line to drag it where you like; Reset positions puts it back. Its options sit beside Chat Notices: On-screen Notices, Send To Chat Instead, Notice Sounds and Outlined Text. Route's Tracking Notice and Notice Sound are now Route Announces and Announce Sound, and keep what you chose.
- The game's zone text in the same look: the zone's name that shows when you enter a new area, the subzone under it and the PvP line ("Contested Territory", "Sanctuary") each sit on the notice's soft dark shade, without the heavy outline, so they read on bright ground. They keep the game's colours (friendly green, hostile red, contested orange, sanctuary blue), its sizes and its fade. Outlined Text brings the outline back for both. Zone Text Shade, under the notice options, switches it off: the game's own look.
- A soft shade behind nameplate names: with the Nameplate Kit on, the name above each health bar sits on a dark band as long as the name, with soft ends, so it reads on bright ground. Name Shade (UI Modifications, HUD, under Nameplates) chooses Name, Whole plate (the shade also follows the plate's own shape: round the level circle, round each end gem and along the bar, in every Nameplate Border look) or Off, and Shade Strength how dark it is. The shade's shapes come in a new texture file: restart the game once after updating.
- Route shows travel time: the Direction Arrow and the World Marker give about how long the rest of the way takes beside the distance ("1.2 km · about 2 min", "under a minute" near the end). It comes from the route itself, flights and boats at their own times, and from how fast you are really moving, so it follows you onto a mount; it hides while you are off the path or on a flight. The tracking notice says it too ("Tracking Stormwind: 1.2 km, about 2 min"), and arriving says how long the way took ("Arrived: Stormwind (2:48)"). Travel Time (Route, Drawing) switches it off. The arrow, its distance, the marker's distance and the distance under the minimap now use the palette's gold, and the arrow and the marker rewrite their distance only when it changes.
- Route's Direction Arrow and World Marker get the nameplates' soft shade, so they read on bright ground: their distance and name lines sit on dark bands with soft ends, each as wide as its text, the marker's gem has a soft shadow of its own shape, and the arrows a round soft shade. Text Shade (Route, Drawing, beside Travel Time) switches it off. The gem's shadow is in the same new texture file as the nameplates' shade.
- The Quest Tracker matches the minimap's width: MelloUI's Quest Tracker is as wide on the screen as the minimap above it (the round map, or the square map's frame), so the two line up. Make the minimap bigger in Edit Mode (Minimap, Size) and the tracker follows. Match The Minimap's Width (Quest Tracker, on by default, needs the Minimap Kit) switches it off; off, the tracker keeps its own Width.
- Buffs beside the minimap: with Buffs & Debuffs on, your buffs line up level with the map's top, growing away from it, and your debuffs sit on the line under them. They follow the minimap when it moves or changes size (after a fight, if it changes during one). Attach To The Minimap Column (Buffs & Debuffs, on by default, needs the Minimap Kit) switches it off; off, they stand where the game's buff bar is.
- The Services bar in groups: one row of five buttons as wide as the minimap (Travel, Trade, Repair, Trainers, Looks). Click a group for a small list beside the minimap with each of its services and the distance to the nearest one, then click a service to route there; Repair routes at once, and the profession trainer still asks which profession. A group is grey while none of its services is known on your continent. Merged into the square minimap's frame, the row sits under the "Services" rail that parts it from the map, Route's distance shares that rail while you track something, and the clock moves beside the zone name. Button Layout (Services) brings back All Buttons, the two rows as before. The list from the minimap button now shows each service's icon in the palette's colours, and Escape closes it; the minimap button keeps to the map's edge when the map grows, and sits on the square map's edge right after login and when you switch the shape.
- No more stalls when opening things: the configurator builds a page's visible part at once and the rest over the following frames (the first click on UI Modifications no longer freezes the game for a moment), tab clicks and hovering rows make no garbage, and Dynamic UI Modification starts over a few frames. The friends window and the group finder dress what you see first and the rest right after; the quest log's updates cost a third of what they did; the bags and the spell book do less on their first open. The Services bar no longer checks every service at once, and custom sounds make no garbage per sound (/sfx shows how long the game takes to play each file the first time).
- Route's road network and its quest objective places now live in a second folder, MelloUI_Companion, which loads only when a route is needed, and the road graph is built over a few frames the first time you route somewhere instead of at login: several MB less memory whenever you are not routing. The download holds both folders: copy MelloUI and MelloUI_Companion into AddOns and restart the game once. /route status says whether the road data is loaded.
- Less memory for the painted kit: its textures, the game art it fades and the text inked on parchment share their handlers instead of each carrying its own.
- Hidden parts stay quiet: the player's resting glow and the pet's attack glow no longer keep pulsing while Hide Status Glow hides them, the micro menu's skin rests while the menu is hidden, the quest tracker no longer re-applies its fonts on every update, the target-of-target portrait is only refitted when it changes, and a hidden tooltip health bar is no longer recoloured.
- Text on parchment no longer flickers white: a nameplate, a unit frame or an action bar passing behind a window no longer puts its text back in the game's colours for a moment (only the window's own plates count), switching the character window's tabs shows the Reputation, Skills and PvP text in ink at once, and new rows in those panes are inked as they appear. Tooltips on parchment are inked the moment the game fills them, including the Game Menu button's latency lines and the unit frames' names, which the game refreshes while you hover.
- Visiting a flight master no longer stalls the game for a moment: Route stops re-reading every zone's flight points once it knows your own.
- Profiles keep what is yours: loading a profile (or a module's Defaults) no longer erases your characters' known flight points, the game settings MelloUI borrowed (whisper mode, world text scale, chat class colours, surname display) or steps done once, and shared profile strings no longer carry any of it, your character IDs included. Strings shared before are cleaned when imported. Dark Mode is your own preference now: no profile or shared string carries it, loading a profile leaves yours as it is and no installer setup changes it (Fresh start's dark mode row is you choosing it). A new character starts with it off; if yours was running, it stays on. Loading a profile also no longer switches Custom Sounds back on or puts Mello's Edit Mode layout in by itself, and with UI Modifications off it no longer leaves parts of the painted look running.
- Record Dialog Lines (Voice Over) is off by default: it is only for making new voice lines. Turn it back on under Voice Over if you use it.
- Voice Over: Read Unvoiced Lines (under the sound packs, on by default) can be switched off, so only recorded lines are heard and a quest or greeting without a recording stays silent. The quest log's Read button still reads.
- Less work while nothing happens: the Stats readout, custom sounds' hover look and the dungeon entrance check no longer run every frame or every few seconds when there is nothing to do, and whispers from a big guild no longer look through the whole guild list each time.
- Help lists every command players use, What's new covers this whole release, and no text in the game points at developer tools any more.
- Button rims without the constant checking: the painted kit no longer looks at every button ten times a second. A rim changes the moment its button is clicked, a key is pressed, the bars change state or a fight ends; a hover or press the game never reported still clears within a second, and a right-click that ends repair mode takes the gold off the repair button at once.
- Reduce Motion works with UI Modifications off too: the route marker, the tracking notice, the Quest List's flash, the Voice Over subtitles, the chat's scrolling and the configurator's hover all follow it. The tracking notice no longer runs every frame while it waits to fade.
- Less work when windows change: the bank, mail, merchant and eleven other windows refresh their look in one shared pass a frame and make no garbage; collapsing a Quest Tracker section no longer lays every background again; scaling the tracker, tooltips, the Voice Over overlay, the configurator or a window you scale with the wheel lays only that window's backgrounds again; and the character window and spell book, built ahead after login, wait until the end of a fight's catch-up work.
- MelloUI's Edit Mode layout for wide (21:9) screens is the new Immersive arrangement: fewer bars on screen, the middle of the screen left free for what pops up (loot, loss of control, boss bars), the damage meter and raid frames in the top-left corner and the bag bar on the micro menu. Applying MelloUI's layout works again on the patched game client, which changed the format of shared layouts. Its minimap is bigger (Size 150 %), about as wide as the Quest Tracker, with the tracker right under it and your buffs beside it; on a smaller screen the minimap is only as big as leaves room for both. Where your buff rows would reach into the middle of the screen, the installer tells you which Icons Per Row and Icon Size (Buffs & Debuffs) keep them clear.
- Values the game protects from addons are checked the same safe way everywhere: class icons, the error filter, names in chat and on frames, inked tooltips and several windows' portrait art no longer run into an error when the game hides a class, a name or a message.
- MelloUI's own windows move and reset like every other window: the whisper popups, the Route arrow, the Voice Over overlay and the Quest Tracker follow Unlock the Windows and go back with Reset positions, also while UI Modifications is off.
- Look switches without a /reload: the Quest Tracker, the whisper popups, the Voice Over overlay, the configurator and Dynamic UI Modification change to or from the kit look as soon as you flip their switch. The Quest Tracker's kit look has its own switch under UI Modifications, Windows.
- The column under the minimap lines up: Route's distance line sits under the minimap's frame instead of on the Services plate or the border, and the Quest Tracker keeps clear of the column. It is never drawn behind the minimap or the Services row any more (a click on the minimap used to bring them over it until a /reload), and while it stands where the game or the installer put it, it moves down under the whole column, the painted frame's gems and the game's own frame round the map included, whenever the minimap's size, the Services bar's layout or the UI scale changes, also after an install. A tracker you moved yourself stays where you put it. Scrolling the Quest List no longer fades its rows again.
- Custom Sounds covers every MelloUI sound: Dynamic UI Modification, Voice Over, the Quest List and UI Modifications no longer play the game's sounds directly.
- World Text Scale (Tweaks) keeps your own game setting: it is saved once and given back when you turn the option or the module off (after a reload it used to be overwritten).
- A test switch for window frames drawn from one texture instead of eight (fewer textures per window, the same look): /mellokit slices on|off, and /mellokit slicetest shows both side by side. Off by default.
- Smoother play, measured with /melloperf: the parchment ink no longer re-reads whole windows every second (a 40-50 ms hitch each second while the quest tracker or a parchment window was shown); it inks new and changed text as it appears, in slices of about a millisecond, and makes almost no garbage. Opening a parchment window no longer stalls. The Services bar, custom sounds, cooldown numbers, tooltips, the Quest List and the bags stop working while nothing changes, instead of every frame.
- Rarely used windows are dressed the first time you open them instead of at login (shops, mail, bank, trainers, books, charters, inspect, the dressing room, barber, socketing, the stable, PvP, calendar, clock, channels, help, macros, Edit Mode, the AddOn list, Options, group finder, collections, legacy, guild, professions, social): less memory and a faster login, with no flash of the plain window on the first open. The character window is built ahead in small steps after login, so its first open is quick.
- Less memory: the road network is no longer kept twice once Route has read it, a route search makes a tenth of the garbage it did and stops searching again for a destination it cannot reach until something changes, quest objectives are kept packed until Route needs one, and the Quest List and Voice Over keep their quest data leaner. /route reset keeps the traced roads and forgets only what you walked.
- /melloperf load now also shows the memory each file and each module makes while loading and switching on.
- Performance check: /melloperf (or /mello perf) shows what MelloUI costs, from the game's own addon profiler (MelloUI's time per frame, its share of the frame, its slowest frames) and from MelloUI's own measure. /melloperf record [seconds] measures every file and every handler while you play (time per frame, calls, the slowest single calls, the memory each one makes and what runs every frame) and opens a report to copy; /melloperf load lists how long each file took to load and each module to switch on. Measuring only runs while you record.
- More windows in the kit, each with its own switch under UI Modifications, Windows: the Macros window (Macros Kit: the portrait in its ring, the tabs, the macro grid and the chosen icon in the Button Border, the command box, the icon picker), Edit Mode's windows (Edit Mode Kit: the HUD Edit Mode window, the settings of a selected element and the layout dialogs, purely in looks laid over them, so saving a layout and combat afterwards are untouched), the AddOn list (AddOn List Kit: the list on its dark panel with the quest log's hover, the check boxes, the search box, the character dropdown with its arrow, the buttons in pairs) and the game's Options window (Options Kit: the category list and every settings page, their check boxes, sliders, dropdowns, key-binding fields and buttons in the kit, other addons' pages left as they are).
- Six more windows in the kit, each with its own switch under UI Modifications, Windows: the quest dialogs and the gossip window (Quest Dialogs Kit: the NPC in the portrait ring and their name on the title plate, the quest log's parchment page with its painted edge, the text in dark ink, the rewards in the Button Border), merchants (Merchant Kit: the vendor in the ring, the goods on the dark panel, each on its own card, items you can't use on a dark red one, the repair and sell junk buttons, the Buyback tab, the page arrows and your money on the coin plate), the auction house (Auction House Kit: the Buy, Sell and Auctions tabs, every list on the dark panel with the quest log's hover, the search box, dropdowns, column headers and buttons in the kit, the item slot's rim in its quality colour), trainers (Trainer Kit, class and profession trainers alike: the trainer in the ring, the list on the dark panel, the chosen row in gold and the ones out of reach in dark red, the category headers, the rank bar and the Train button), the guild tabard vendor (Tabard Kit: the emblem choices on full-size labels, the kit's arrows, the preview on a dark backdrop) and the flight map (Flight Map Kit: the window's rail and title plate round the map, the map, its routes and flight points untouched).
- The rest of the game's windows in the kit, each with its own switch under UI Modifications, Windows: the mailbox (Mailbox: the inbox and a letter you read on the parchment page in dark ink, what you write in the dark ink too, the address and money blocks on the dark panel, both tabs on one stone), the bank (Bank: in your bags' Window Background, Item Border and Item Background, following them as you change them, its side tabs in the Side Tab Border), the guild bank (Guild bank: the guild's emblem in the ring, the slots as your bags', the bank tabs in the Side Tab Border, the logs and the info on the dark panel, the tab settings like the macro icon picker), trade (Trade: both players in their rings and their names on the title plate, the items on dark panels), the loot window and the group loot rolls (Loot windows: the roll timer in the Progress Bar Border), books, plaques and letters (Books and letters: every material on the kit's parchment page in dark ink), the guild charter and the guild registrar (Guild charter), the inspect window (Inspect: like your character window), the dressing room, the barber shop, gem socketing, the pet stable, the battleground scoreboard and its results (PvP windows), the battlefield map's frame (the map untouched), the ready check, split stack and colour picker (in the popup dialogs' look, following Parchment: Dialogs), the calendar and its event windows (the month and year on the title plate, the days as dark cards, today in gold), the clock and the stopwatch, the chat channels window and the help window. A window this client doesn't have is left alone.
- Check boxes and radio buttons: the game's checked, highlight and disabled art no longer shows through the kit's check box on buttons without a pressed look.
- No eye strain: every text-heavy area of the reskin -- lists, option sections, settings pages, rosters, chat, tooltips, the trackers, the damage meter, dialogs -- now lies on the palette's darkest tone inside its rail instead of on the plain brown stone, rows striped in a neutral dark. Where a frame has a Parchment option, the dark panel is there only while the parchment is off.
- Every window's title sits on its title plate in the title face your Font Style sets, and a window's round portrait ring always shows its icon: the Macros window's title and icon, the character window's own portrait (with Class Icons off) and the spell book's icon were off before.
- Dialogs: a button's label keeps its own colour on the parchment and sits over its red plate, readable; the world refresh notice's text is in the dark ink.
- Configurator and Dynamic UI Modification with more depth, easier on the eyes: every option section lies on a dark panel of the palette inside its iron rail, its rows striped in a neutral dark instead of brown. Dynamic UI Modification is wider, each column on its own dark panel with striped rows, the text at the interface's full size in the palette's text colour and the headings in its gold.
- Popup dialogs in the kit (Dialogs Kit, UI Modifications, Windows: Popup dialogs): the game's popups -- confirmations, the world refresh notice, Release spirit, a guild invitation (its own window with the guild's tabard too, where the game has one) -- on the kit's stone inside its single rail, their buttons on the red plates. A Parchment option for them (Dynamic UI Modification, Parchment: Dialogs) lays the paper with its painted edge on the stone, the message in dark ink set for the sheet.
- Chat: smooth scrolling. The mouse wheel, the scroll buttons and page up / down glide the chat windows and the whisper windows instead of jumping a line at a time; a fast spin runs on smoothly, a message that arrives while you read further up keeps the view still, and jumping to the bottom or the top is at once. Smooth Scrolling (Chat Tweaks) switches it off, and Reduce Motion keeps the old jumps.
- Chat: one background opacity for every chat window. Set The Background Opacity (Chat Tweaks, off by default) gives every chat window, whisper tabs and windows you open later included, the Background Opacity under it (100 % by default), and profiles carry it, so a new character's chat looks like your main's instead of the game's faint default. While it is on, the game's own opacity slider on a chat tab moves every window together. Switched off, the windows keep what they have and the game's slider works per window again.
- UI Scale: changing the game's UI Scale (or the resolution, or a size in Edit Mode) no longer leaves the reskin out of step. Once the game has settled, the backgrounds are laid again at their one density, the action bars' backdrops, tabs and joins follow the bars, windows saved near a screen edge are kept on the screen, the grid of Unlock the Windows is drawn for the new screen, the quest tracker and the square minimap are placed again, and the configurator shrinks to fit a screen it would run off. `/uiscaledump` shows the scale and what was laid again.
- Unlock the Windows: while you drag a window and scale it with the mouse wheel, a small plate over it shows its size against its normal size ("Size 115%") and how to get back. The wheel steps by 5 % of the normal size and stops at 100 % with a click, so a window is easy to bring back exactly. A window dropped at its normal size keeps no scale, and Reset positions returns each window to its own normal size.
- Tooltips can have a parchment sheet too (Dynamic UI Modification, Parchment: Tooltips): the paper with its painted edge on every reskinned tooltip, following its size, and the lines in dark ink by the parchment rule: titles and text dark, item quality, red and green lines and class colours as dark shades of their own. Money and the health bar keep their colours. The tooltip's inks are set for the sheet's darker paper, at 4.5 : 1 or better.
- Character window: its parchment ends in the same painted brush strokes as the quest log's, on every side. The Parchment sheet now lies on the pane's open paper instead of running under the divider and the rails, and the Parchment window background keeps the window's stone with a parchment layer inside the rails, its edges torn over the stone.
- Reputation and Skills tabs: the progress bars' borders are drawn 15 % smaller, in every Progress Bar Border look, the fill fitted into the smaller opening. Other windows' bars are unchanged.
- Equipment Manager: the equipment sets' icons, the set icon picker's icons and the slot flyout's buttons wear the Button Border like every other slot, the chosen set and icon with the gold rim, and they change with the Button Border.
- Voice Over overlay in the kit while the reskin is on: the rail and stone, the 3D portrait in the round portrait ring, a parchment sheet with the painted edge for the lines, the speaker's name on the red title plate and the kit's stop and skip glyphs, in all three Kit Colours looks. With the reskin off it is as before. Subtitle pages no longer fade in with Reduce Motion on.
- Quest List: a quest row's mouseover border is the Quest Log's own, fitted to each row whatever it held before (a header or a quest) and after the panel's width changes; a zone header lights up on mouseover again after the list refreshes, and only the row under the mouse lights when the reskin comes on.
- Route: the on-screen notice, the Direction Arrow's texts, the World Marker's texts and the distance under the minimap follow the Fonts options (their face, size and outline, the Font Styles too), at once when they change. The names are in the interface text face, the distances in the chat and numbers face.
- Contacts window: its portrait icon is shown at the size every window's portrait has, inside the ring's opening.
- Dark Mode's Brightness slider is now Default UI Brightness, saying that it darkens the game's own art; the Font Style row says that it is a preset that changes every font at once.
- Chat on parchment has its own inks: each kind of chat is a dark shade of its own colour, designed to read on the paper and to stay apart from the others (say in dark brown, guild green, party blue, raid amber, raid warnings red-orange, whispers plum, Battle.net whispers teal, channels rosewood, yells red, system messages ochre, loot green). Your own chat colour choices are recognised. Lines the game protects from addons (often in instances and combat) take their ink too.
- Chat on parchment keeps its class-coloured names and its links: the channel tag, the player's name, a coloured sender and the links on a line's first row keep their bright colours, each on a small soft band of warm dark brown behind it (Shade Behind Names, Chat Tweaks), so they read without an outline; the rest of the line, NPC speech included, is dark ink with no band. The whisper windows follow the same rules on their own parchment.
- Names In Chat (Chat Tweaks): write players' names in full, as initial and surname (P. Skillybones), as name and initial (Professor S.), or as the first name or surname alone, in the chat and the whisper windows. The name is still a link to the player.
- The chat reads in your reading face: Chat text now follows the Interface text face unless you choose another (it used to fall back to the narrow Chat & numbers face, so under a Custom style the chat stayed in the numbers' font). Chat on parchment has its own font choice and size (Text tab, Chat on parchment): by default the chat's face in its semibold cut where it has one, heavier so the dark ink reads on the paper, and each Font Style sets it. The chat's lines keep the chosen font whatever resets them, and the whisper windows follow. Switch the parchment off and the chat's own font is back at once.
- Configurator reorganised: UI Modifications is now switches and sliders on eight tabs instead of fifteen: General (the reskin switch, Dynamic UI Modification, fading, reduced motion, names), Windows and HUD (which areas the reskin dresses, and what to hide), Combat, Unit Frames & Bars, Chat & Tooltips, Text and Dark Mode / Other. Each feature starts with its own switch and its options sit under it, dimmed while it is off; an option that needs another (Icon Size under Your Buffs, Use Guild Funds under Auto Repair, Backdrop Opacity under Dark Backdrop) sits indented under it and says which switch wakes it. The same goes for the Quest List, Route, Services, Custom Sounds and Voice Over pages.
- Dynamic UI Modification is the one place for the look of the reskin: the borders, Kit Colours, every background and backdrop, the minimap's shape and border, and now the parchment sheets, Hide Page Arrows and Merge With Services too. These are no longer rows on UI Modifications. It opens with any part of the reskin on (the action bars reskin is no longer needed), and UI Modifications' General tab has a button for it.
- Buffs & Debuffs and Error Messages moved into UI Modifications (the Combat tab) from pages of their own; each keeps whether it was on. Tweaks lost its own switch: its options (hide the micro menu or the bag bar, the minimap coordinates, chat notices, the world text scale) each switch one thing and sit on the HUD, Combat and Chat & Tooltips tabs.
- Fonts: the Text tab puts the Font Style and the four size sliders first; the single faces per role are under Advanced.
- Route: Marker Size is now Route Dot Size, on the Drawing tab beside the routes it sizes; the Notice tab is Arrival.
- Borders, one choice per kind for every window: Dynamic UI Modification has a Borders section with Button Border (the action bars, micro menu, bag bar, bags, equipment slots and spells), Side Tab Border (every window's side tabs and the spell book's category tabs), Progress Bar Border (every progress bar: reputation and skills, professions, legacy, guild, experience, the tracker, tooltips, the damage meter, the unit frames), Nameplate Border, Round Border (every round icon's rim: passive spells, the legacy, guild and group finder rings, the Services bar's round buttons: the gem ring or a thin ring in the buttons' looks) and Aura Border (your buffs and debuffs, the target's and the nameplates': the plain black edge or a thin rim, the debuff colour kept). Each changes every window at once; the border choices the notes below mention per window are these.
- Dynamic UI Modification opens one overview: every border and every bar's and window's backgrounds as dropdowns in one panel. Clicking a bar or window still opens its backgrounds with pictures.
- Action bars: the buttons wear a thin iron rim instead of the gem-cornered slot (the spell icon filling it to the rim's bevel), and one backdrop frames Action Bar 1 instead: the slot's rim drawn round the whole bar, with the four red gems on its corners only and stone behind the buttons. A bar snapped to Action Bar 1 in Edit Mode (or to one snapped to it) joins it: as wide a bar widens the backdrop, a narrower one such as the stance or pet bar gets a tab of the same frame tucked under it. The orbs at the bar's ends keep their red gems. Dynamic UI Modification has two new choices for the action bars: Button Border (Thin iron, Hairline, Rounded corners, Iron with gold line, or Sunk: a soft shadow inside the rim) and Bar Backdrop (Red gems, Iron gems or None), in any combination.
- Micro menu and bag bar: the same as the action bars. Thin rims on the buttons, one backdrop round each bar with its four gems, and their own Button Border, Backdrop, Backdrop Background and Button Background choices (in Dynamic UI Modification).
- Micro menu matched to the bag bar: its buttons are the size of the bag slots and spaced as they are, and both backdrops keep the same distance to the rims, so at the same Edit Mode size the two bars line up as one set. The game's spacing comes back with the reskin off.
- Backdrops that meet become one shape: where a narrower one sits on a wider one (the bag bar on the micro menu, a bar snapped to Action Bar 1) the narrower one's side rails run on into the wider one's rail through an L-shaped joint, its corner gems and the rail between them drop away, and the backgrounds meet. Backdrops side by side join too: a horizontal bar against an upright one (the micro menu against a vertical bag bar) becomes one L shape, and two bars of the same height side by side become one frame. The backdrops' top and bottom rails are heavier than their sides, as the rest of the kit's frames are, and every backdrop's rails are the same size.
- New Dynamic UI Modification button at the top of the configurator: it closes the configurator, darkens the world and lets you pick the action bars' look on the bars themselves. Hover the action bars, the micro menu or the bag bar and click one: a panel shows every Button Border, Bar Backdrop, Bar Background and Button Background (Stone, Cracked concrete, Iron plate, Parchment, Leather, Dark or None) as a picture, and each one goes onto the bars as you click it. Done or Escape finishes; clicks on the bars cast nothing meanwhile. Button Border now changes without a reload. The new Button Background choice sets what an empty button shows inside its rim.
- Bags: the item slots wear the same thin rims as the action bars instead of the gem-cornered slots; the item's quality colour stays round its icon. Dynamic UI Modification has, for the bags, Window Background (the page stone, or stone, cracked concrete, iron plate, parchment, leather or dark over the whole window), Item Border and Item Background (what an empty slot shows) choices, with pictures when you hover your bags (it opens them if none is open) and click. An empty bag slot, in the bag windows and on the bag bar, now shows the chosen background instead of the game's empty-slot picture.
- Backgrounds never stretch: every background in the interface (window stone, list boxes, the stone and parchment pages, the backdrops round the bars, empty slots) now repeats at one resolution on the screen. A bigger window, or one scaled up with the mouse wheel or in Edit Mode, shows more of its stone instead of a blown-up copy, and every window's stone is equally sharp. The stone and parchment pages are now seamless textures taken from the middle of their old pictures, so the carved window columns at the sides of the stone page are gone.
- Bags: Window Background's "Page stone" and "Cracked concrete" were now the same texture and are merged into Cracked concrete, the default.
- Professions book page: the profession spells wear the Button Border (each rim hugging its icon), the rank bars the Progress Bar Border, and a Book Page Background choice (Dynamic UI Modification, while the book page is open) sets what lies behind the profession cards.
- Crafting page: the reagent slots wear the Button Border (each rim hugging its icon), the rank bar the Progress Bar Border and the finished item the Round Border. Professions (Dynamic UI Modification, while the crafting page is open) has Crafting Page Background and Recipe List Background choices.
- Spell book: the spells wear the thin rims the buttons wear, each hugging its icon, and Spell Book (UI Modifications, under Spell book, and Dynamic UI Modification while the spell book is open) has a Spell Border choice: the gem slot or one of the five thin looks. Passive spells keep their round rim. The category tabs above the spells follow Side Tab Border: with a thin look each tab is a square rim with its icon filling it.
- Side tabs: every window's side tabs (collections, group finder, guild, legacy, quest log, professions) take the character window's size and look, and one Side Tab Border choice (Dynamic UI Modification) changes them all together: the character window's gem slot (the default) or one of the thin rims the buttons wear.
- Reputation and skill bars: a Progress Bar Border choice (Dynamic UI Modification, with previews) for the bars in the reputation and skills lists and their details, one choice for both: the ornate bracket with its diamond ends (as before), the cast bar's, or the thin rims the buttons wear made into bars (thin iron, hairline, rounded, iron with a gold line, sunk). It changes at once.
- Character window: the equipment slots wear the same thin rims as the action bars and bags instead of the gem-cornered slots, the item's icon filling the rim and its quality colour kept round it; an empty slot still shows what goes there. Dynamic UI Modification has, for the character window, Window Background (its own stone, or stone, cracked concrete, iron plate, parchment, leather or dark) and Item Border choices, and Dynamic UI Modification offers them too (it opens the window if it is closed).
- Character window: the panes no longer lay a second stone over the window's own, so the Skills, Reputation, Honor and Currency tabs and the space behind the character show one continuous stone.
- Square minimap: Minimap (Dynamic UI Modification) has a Shape choice, Round (the painted ring) or Square (the whole square map), and a Square Border for it: the windows' frame with its gem corners, a single iron rail, the action bars' heavy frame with red or iron gems, or none. Dynamic UI Modification offers both with previews. Other addons' minimap buttons are told the map is square.
- Square minimap merged with the Services bar (Minimap Kit, Merge With Services, on by default): with the square shape and the window frame or single rail border, one frame runs round the map and the service icons under it. A Services plate separates the two, the icons spread across the map's width on the frame's stone, and the zone name rides the frame's top rail on the red header the windows wear, with the tracking button and the calendar on its ends. Switched off (or round, or a heavy border), the minimap and the bar are as before.
- Configurator: the icons in its side list and its page headers wear the Button Border every window's buttons wear (Thin iron, Hairline, Rounded corners, Iron with gold line or Sunk, in the Kit Colours look) instead of the gem-cornered slot, the icon filling the rim. Changing the Button Border in Dynamic UI Modification changes them at once.
- Configurator: smooth scrolling. The mouse wheel glides the page instead of jumping it, a fast spin runs on smoothly, and jumping to a section glides there too. Reduce Motion keeps the old jumps.
- Text on parchment is dark ink across the interface: wherever the background behind text is parchment (the Parchment options for the objective tracker, the quest tracker, the chat and the whisper windows and the character window, Parchment chosen as the character window's or the professions recipe list's background, and the quest log and quest list pages), the text turns dark and loses its outline. Colours that mean something stay recognisable as dark shades of themselves: item quality, class names, chat channels, a recipe's skill-up colour, red and green values. Headers and rows on their own plates, bars and item counts keep their colours. Switch the parchment off and every text is back in its own colours at once, the chat's and whisper windows' lines included. The combat log keeps its colours.
- Quests on parchment are written in dark ink: in the quest log and the quest list while the reskin is on, and in the quest tracker with its parchment sheet (Dynamic UI Modification, Parchment), quest titles and objectives are dark brown without an outline, easy to read on the paper. How hard a quest is shows as 1 to 5 diamonds beside its title instead of the title's colour: grey 1 (trivial), green 2, yellow 3, orange 4, red 5, readable by their count without the colours too; point at them for the word. The pips follow the game's own verdict on each quest, as the quest log's colours did. Trivial and finished quests are a lighter ink that still reads clearly, and the quest list's own texts (the zone, its count, the check boxes, the empty list's line) are in ink too. Pointing at a quest in the quest log keeps its ink. Off the parchment the titles keep the game's difficulty colours.
- Quest tracker: a new Header Text Size setting (Quest Tracker options) sizes its All Objectives title, which was fixed at the game's large font size. The title now sits in the middle of its red plate instead of riding high on it. Text Size now says that it also sizes the section headers.
- The All Objectives quest tracker moves like every other window while the windows are unlocked: the screen darkens with the grid, its border lights, its corner snaps, and the mouse wheel scales it while you drag (saved as its Scale setting). Reset positions puts it back too.
- Fewer red gems: the red diamonds on the painted interface (window corners, action and bag slots, title, row, header and tab ends, the small buttons, sliders, the portrait ring and the level orb) are now dark iron studs that belong to the metalwork. Red is kept where it means something: a row, tab or slot lights its gems red when you point at it or pick it, the unit frames keep the four gems round the portrait and the gem at the end of the health bar, the red buttons and title bands stay red, and so do the route's destination and dots.
- Window headers: every window's title plate now rides the window's top rail instead of standing on top of it. It is the red plate with the red gem caps (the look of a selected tab), and its gems sit on the frame's top corners in place of the frame's own corner gems, so the header and the frame read as one border. On windows with the round portrait ring in the top-left corner, the ring stands as the window's corner: the header and the frame's top and left rails run behind the ring and its icon and disappear there, and nothing of them shows past it.
- A colour palette for the whole interface: warm dark browns for the windows and panels, parchment for text, bronze for hover, and gold and deep red for what is selected. The configurator uses it first: its text, headings, lines, hover, borders, dropdowns, tooltips and profile names now take the palette's colours. Hints, descriptions, tooltips and the page names in its side list are in the full text colour, easier to read (the current page's name in gold); only switched-off modules are dimmed.
- Professions: the painted profession pictures (the cards on the Professions tab, cooking, fishing and first aid included, and the crafting page's backdrops) are shown at a tenth of their colour, quiet behind the text and the frames; the crafting page's backdrops are also darkened, so the recipe's name and reagents read clearly over them.
- Contacts window: the friends, recent allies and raid lists (and the ignore list) lie on the dark list stone inside their frame instead of the page's cracked stone, so the names and their details read clearly.
- Kit Colours (Dynamic UI Modification): the painted frames, headers, rows, buttons, slots and bars in the new palette. Warm iron (the default) keeps the metal but turns its cool grey into warm browns; Bronze adds gold to the bevels; Original keeps the painted grey iron and bright red. Reds become the palette's deep red in both new looks, and the cracked concrete page stone (the bags' and other windows' default page) is toned down in them to a calm dark stone, so the text on it reads clearly. It changes at once, without a reload. Pictures keep their own colours. The game menu (Escape) follows the choice too: its stone and iron in the look's browns, its plates and gems in the deep red and its header in the palette's gold.
- Fonts: eleven new font families to choose from in every role of the Fonts options (interface text, chat and numbers, titles and headers, damage numbers): Alegreya, Alegreya SC, Cinzel, Crimson Pro, EB Garamond, IM Fell English, Noto Sans (also condensed), Pirata One, Source Serif 4, Spectral and Uncial Antiqua, most in regular, semibold and bold, each with its italic. All are free fonts under the SIL Open Font License.
- Fonts: a new Chat text choice for the chat windows' messages, the chat's input box and the whisper windows, the same as Chat & numbers unless you pick another face. The Font Styles set it to their reading face (Alegreya, Source Serif 4, Spectral, Crimson Pro or Noto Sans), so the chat reads like the rest of the text while the numbers keep the narrow Noto Sans Condensed.
- Whisper windows follow the chat's font: the conversation and the answer box use the main chat window's face, size and outline, so the Fonts options (Chat & numbers, the Font Styles) and the chat's font size menu change them too.
- Fonts: a Font Style choice at the top of the Fonts options sets the titles, the interface text and the chat and numbers in one click: Scriptorium (Cinzel over Alegreya), Chronicle (Alegreya SC over Source Serif 4), Old Tome (IM Fell English over Spectral), Warband (Pirata One over Crimson Pro), Clarity (Cinzel over Noto Sans) or Gothic (Enchanted Land over Alegreya), each with Noto Sans Condensed for the numbers and sized so the text reads as easily as the game's own. Change any font or size afterwards and the style shows Custom.
- Route: a destination on another continent no longer leaves the World Marker and the Light Beam stuck in the middle of the screen. The marker, the beam and the game's own destination marker lead to the boat or zeppelin where your route leaves the continent you are on (for Kalimdor from Westfall, the boat in Booty Bay), with its name under the gem. Your map pin moves to that dock meanwhile; once you are on the destination's continent your own pin, or the tracked quest, is back and the marker leads there. Removing the pin at the dock ends the route as usual, and switching the World Marker off puts your pin back at once.

## 0.13.6

- Chat: new Whisper Popup Window option (UI Modifications, Chat): a whisper opens a small window of its own, one per person, with the conversation and a box to answer in, instead of a new chat tab. Whispers still show in the main chat, and switching it off puts the game's own whisper setting back.
- Chat: the whisper popup's title bar is a header band you drag the window by, with the person's name in their class colour and their level when the game knows it (group, target, friends, guild, Battle.net friends).
- New Preload Artwork option (UI Modifications, on by default): the reskin's artwork loads during the loading screen, so a window opened for the first time after a reload, like the professions window and its crafting tabs, shows its art at once instead of a moment later. It keeps about 50 MB of artwork in memory; switch it off to load each piece only when a window needs it. `/mello preload` shows how much is loaded.
- Bar Text keeps its format in combat: when the game hides a unit's exact health or power, the text is still shown short (8.2k), as a percent or with the maximum, as you set it, instead of falling back to the raw number.
- Nameplates: the larger crowd-control icon is now sized without touching the game's own nameplate layout values, one less way for the nameplates to end up blaming MelloUI for an error.
- Painted edges: the spell book's two parchment pages, the stone pages of the professions overview and crafting page and of every tab of the Legacy window (rewards, challenges, tree), the crafting page's profession picture, the quest log's pages, MelloUI's quest list and the voice-over window's parchment now end in painted brush strokes on every side instead of straight edges. The chat windows, the damage meter, the objective tracker's backdrop and the whisper popup keep their stone and rails and get a parchment sheet on the stone with the same edge.
- Voice Over: subtitle pages now follow the voice more closely. Each page is timed by how long it takes to say, pauses at full stops and commas included, against the recording's own length, and each new page fades in.
- Route: new World Marker option (on by default). A gem over the destination itself, with the distance, stays on it as you move the camera; when the place is off screen, an arrow at the screen's edge points the way to turn. It takes the place of the game's own destination marker while it is on. With it comes a red Light Beam rising from the destination into the sky, so the place can be seen from far away; it flares up when a destination is set and fades as you arrive.
- New Windows Fade In option (UI Modifications, on by default): every window fades in when it opens, like the character window, talents and spells, professions, the bags, social, guild, the map and the game menu, with the reskin on or off. The whisper popup rises into place as it opens and fades out when closed.
- Bar Textures: new By health choice for the health bar colour, shading from green at full health through yellow to red when low, on the unit frames and nameplates. It keeps working in combat, and the class colour now does too.
- Profiles can be shared: Share on a profile gives one short string to copy, and Import as turns a string from someone else into a profile of yours (it is only used once you load it). Also `/mello profile export <name>` and `import <name>`.
- Unlock the Windows: opening a window in combat (talents, for example) no longer causes "ADDON BLOCKED" messages. A moved window the game protects during combat, such as the chat or the talents, is put back in its saved place once the fight is over, and can't be dragged until then.
- Action bars: the painted end caps in place of the gryphons now hide when Edit Mode's Hide Bar Art is ticked, and come back with it.
- Voice Over: the window's text is clean again with the Fonts outline on. The outline was being forced onto its dark text and smudged the letters.
- Spell book: the rims of the class and specialization tabs no longer pile their corner gems on top of each other; neighbouring tabs now share one gem where they meet, like the action bars.
- New Quest Tracker module (off by default): a quest tracker in the game's tracker's place that scrolls with the mouse wheel, so every watched quest can be reached. Click a quest to follow it, Shift-click to stop watching it, right-click to open it in the quest log; quest items are used with a click. It takes its place and height from the game's tracker in Edit Mode, or is moved by its header with Unlock the Windows; a grip sizes it, and Width, Scale and Text Size are in its settings. Tracked recipes show under Professions with their reagents. Each quest has the game's map button, the text is laid out as on the game's tracker, and the Quests and Professions sections fold away on their own minus buttons.
- Quest Tracker: an objective line glows briefly when it counts up (and the turn-in line when a quest is ready), and when you are scrolled to the end the list stays at the end as quests are added.
- New Error Messages module (off by default): hide the red error messages you choose from the middle of the screen, a kind at a time: not enough energy / rage / mana, not ready yet, out of range, facing and target, busy or moving. The messages you keep show as always, sound included.
- New Buffs & Debuffs module (off by default): MelloUI's own aura rows on the target frame, on enemy nameplates (your debuffs) and in place of the game's buff bar (your buffs, then your debuffs, weapon enchants included; right-click cancels a buff). They are drawn by the game itself, so they keep working in combat, with dispel-coloured borders on debuffs, stacks, time left and a cooldown swirl. The game's buff bar comes back while Edit Mode is open.
- Parchment is now a choice, off by default: UI Modifications has a Parchment section with one switch each for the objective tracker, the Quest Tracker, chat, the whisper popup, the damage meter and the character window. Off, the stone backdrop shows alone. The painted edge of every parchment is also softer, with rounded tears instead of spikes.
- New Reduce Motion option (UI Modifications): every MelloUI animation ends at once, so windows open without fading, the whisper popup appears in place and the quest tracker's lines do not glow.
- Chat: the short channel tags and hidden brackets are now written after the game has added a line, instead of by changing the game's own chat formats and channel naming. The chat looks the same, and the game's chat code no longer runs on MelloUI's values, which could get in the way of messages the game hides from addons. The bag buttons' rims are fitted the same way, without adding a field the game reads.
- Nameplates: the name no longer sinks into the bar on the smallest nameplate size, the quest icon shows beside the bar instead of hidden behind its gem, and the level circle is as tall as the bar at every size.
- Quests: every quest carries the Classic or the Forever logo, in the Quests list (top right of each quest) and beside the quest's name in the quest log and at a quest giver, so the quests Forever added stand out from the original ones. The quest data also covers 5,882 quests now, with most of Forever's quest givers and turn-ins placed on the map.
- Quests: a quest that starts from an item or an object now says so instead of "quest giver unknown" (Furlbrow's Deed: "Item: Westfall Deed"). An item that drops is placed where most of the creatures that drop it stand, and a single boss or chest on its own spot; clicking the quest routes there. In the Quests list and on the world map these quests get their own icons instead of the "!": crossed swords for an item you kill creatures for, a treasure chest for one picked up from the ground or a chest. On the map they show until you have the quest, and the tooltip names the zone. An item or object found only inside a dungeon or raid (the Dire Maul books, the Head of Onyxia) is listed under that instance, gets the dungeon or raid entrance icon beside the entrance on the world map with the quests it begins in its tooltip, and a click routes to the entrance. About 440 quests gained a starter this way.
- Quests: a Filter button at the top right of the Quests panel shows or hides quests by what they start from: a quest giver, a mob drop, an item picked up, or not known yet. It filters the map pins of quests you have not taken as well (also in the Configurator).
- Quests: a "Hide 5+ levels above me" check box under the Filter button of the Quests panel, a shortcut to the Hide Quests More Than N Levels Above Me setting: checked, the quests 5 or more levels above you (the red ones) leave the list and the map; unchecked, no limit again. Hide completed moved up beside it, under the Filter button.
- Route: a tracked quest is now routed to its objectives themselves: the nearest creature to kill, object to use, place where the item drops or vendor who sells it, or place to explore, for the objectives you have not finished. The nearest few places are compared by route, so one across a river or behind a cliff loses to a slightly farther one you can walk to, and the route moves on as you finish objectives. Covers about 1,470 Classic quests and 420 of Forever's own (on the two continents); a complete quest still leads to its turn-in.
- Route: routes follow the roads across zone borders. The traced roads were joined only within each zone, so a long route found no road out of it and cut straight across the hills, to a boat for example; the roads of neighbouring zones now meet, a road that ends at a zone border (like Westfall's at the bridge into Duskwood, where Duskwood's map paints no road) is carried on to the next zone's road, and the few gaps where the map shows no road are bridged by the shortest way across.
- Route: flights are only used between flight points your character has discovered. Each time you open a flight master, Route remembers which points that character knows (kept through restarts); until the first flight master is opened, it walks and sails instead of assuming every flight point is known, and flights learned by another character are no longer offered.
- Route: the route on the world map is drawn above the fog of war, so it shows through areas you have not explored yet.
- Route: choosing a quest to track while a map pin is set now removes the pin and routes to the quest; the pin used to stay, the route kept going to it, and after untracking the quest the arrow round the character froze pointing at it. The arrow round the character also only shows while the game is tracking the route's own destination.
- Bar Textures: new Execute Range option. An enemy's health bar turns purple below the percentage you set (20% by default) on the target and focus frames and on nameplates, with every health bar colour. It keeps working in combat, when the game hides the exact health.
- Chat: whisper tabs now get the chat reskin and the chat options (hidden art, tabs on mouseover, input box on top, hidden buttons) like every other chat window.
- Fixed Lua errors in combat: the damage meter's fight timer after its window had been moved, and reskinned buttons checking their hover and pressed state.
- Damage meter: the bars' brackets are scaled down to fit inside their rows; the gem caps no longer stick out of the row or into the window's border.
- Damage meter header: the damage type dropdown ("Damage Done", "Healing Done" ...) gets the kit's down arrow, the session dropdown a band that fits its small size instead of a squashed plate, and the settings button shows only the kit's cog (the game's gear was drawn on top of it).

## 0.13.5

- A Discord for MelloUI: [discord.gg/gdpQ6ep7bW](https://discord.gg/gdpQ6ep7bW), for help, bug reports and every new release.
- Unlock the Windows no longer takes the mouse away from a chat window. Its grab covered the whole chat body, so while the windows were unlocked the links, the scroll buttons and the wheel all stopped answering; it is now a strip along the window's top edge and everything under it is the chat's again. The damage meter is now dragged by its header instead of its bars: the grab is the band between the header's own controls, so the timer, the dropdowns, the cog and the minimize button all keep their clicks and the list is left alone entirely. While the windows are unlocked every drag area now shows as a gold band with a thin edge, brighter under the mouse, so it is clear what can be taken hold of and where. The unlocked state is kept across sessions and showed nothing on screen, so it now also puts a plate at the top of the screen that says the windows are unlocked and locks them again when it is clicked.
- Settings written straight into the saved variables (the kit tuning and the kit editor's own) now survive the client handing its saved variables over late: they were carried across for modules and profiles but not for these, so anything changed in the first moments of a session was thrown away.
- UI Modifications now says what it does. A module that drives others is told it is off at start-up as well (`applyWhenDisabled`), so the reskin no longer stays on screen while its tile reads off, and switching the tile on no longer looks like it turns the reskin off. When every area of the reskin is switched off while the reskin itself is on, its page says so and offers a Switch every area on button.


## 0.13.4

- Cast bars (player, pet, target, focus) dressed in the kit: the gem-capped bracket around the game's bar, the name on a header plate, the glow effects silenced. /cbdump.
- Minimap in the kit: the painted ring around the map with the zone name on a title plate standing on it, the tracking button in a round rim, plus / minus zoom buttons. /mmdump.
- Objective tracker in the kit: title plate on the header, header plates on the sections with centred titles, kit collapse glyphs, a stone backdrop with a border that follows Edit Mode's opacity and retracts when collapsed, quest items in rims, progress bars in the bracket. /trdump.
- Social window in the kit: the shell with the contacts / raid icons filling the ring, list rows with the plate hover, invite headers and the Battle.net band on plates, raid groups in stone boxes, the raid info popup's headers; tabs on every window are now stone cards on a single rail (lit while open) with steady text. /socdump.
- Title plates use the brighter red middle throughout; the tracker's section headers no longer show the game's band over the plate after their fade-in animation.
- Chat windows in the kit: the single rail around a stone body at the chat's own transparency, stone-card tabs, the edit box on a plain-ended plate (no search glyph), chat buttons on cog plates, the kit arrow on scroll-to-bottom; the chat no longer fades when the mouse leaves. /chdump.
- Damage meter in the kit: stone body with a border at the meter's transparency, header plate with its controls fitted inside, every bar in the gem-capped bracket with the name and value inside it, class medallions on the rows, kit collapse glyph and cog; the breakdown window the same; hovering a bar now shows the resize grip. /dmdump.
- A black shade under the quest text, darkest down the middle and fading out to both sides, so the text reads on the stone and the parchment: the objective tracker, the quest log's list and the Quest List window.
- Objective tracker: the collapse / expand buttons get the kit's minus / plus (the atlas name's case had hidden them).
- Character pane: the skill and reputation bars' brackets at 0.85 of the bar.
- Titles and headers in the "Enchanted Land" face (window titles, tracker and damage meter headers, the minimap's zone name); everything else keeps the game's font.
- Tooltips in the kit: the stone box with the single rail on every tooltip, the unit health bar in the bracket. /ttdump.
- Nameplates in the kit: the health bar in the gem-capped bracket (its iron turns gold on your target), the name centred on the bracket and the level orb just above the rail, the cast bar on the single rail with stone (its rail on the bar's edge), the level circle on the orb; threat colours, aggro effects and auras are the game's. /npdump.
- Unlock the Windows (UI Modifications): every kit window can be dragged by its title plate, the minimap by its zone band, the tracker by its header, the damage meter and the chat by grabbing them; the rails glow and an outer glow appears while dragging, the screen dims behind, a grid with gold centre lines shows, the bottom-left corner snaps lightly (16 px) to the 50 px grid with the target lines lit, the mouse wheel scales the window (5 % a notch, 50-200 %, the window staying under the cursor), and positions and scales are kept across reloads; a Reset positions button puts everything back. Grab areas show as a gold wash while unlocked.
- Dark Mode darkens the painted reskin too (a "Reskin brightness" slider; the gems keep their colour) and the default art where the reskin is off.
- Bar Textures: the game's own textures as a choice, and the health colour can override the game's threat / aggro colouring (nameplates included); the reputation bar keeps its standing colour (it read as experience purple).
- Fonts: the "Titles & headers" choice drives the kit's title plates too (the face was fixed in the kit and the setting changed nothing there); Enchanted Land is its default, Keep the game's puts Morpheus back everywhere.
- Fonts: one font per role (interface text, chat and numbers, titles and headers, damage numbers) with what each changes, the Gothic face in the list; a size slider per role (the chat windows scale on top of the game's chat font size, the titles slider also sizes the kit's own title face on the painted plates); outline below.
- Settings backup: nested settings (the window positions) survive a reload now.
- Backgrounds no longer change between the light and the dark stone from one load to the next: a window whose background is the page stone had the outer rail's own stone tile over the whole window as well, at the same level, and the client drew one or the other on top at random. Every window has one background at one level now (the configurator, the bags, the guild and social windows). `/kitwhat` lists the kit textures under the cursor for the next odd background.
- Stone that looked blurred on every tab but the first: a box sized while hidden never re-tiled its stone on this client (no size event for hidden frames) and showed one tile stretched over it; every tiled piece re-tiles when it shows.
- The Services bar and its nearest-service menu on the kit while the painted minimap is on: the stone box with the single rail, the icons in the kit's round rims (square rims for square icons).
- The configurator itself is on the kit: the double rail and title plate, the page stone, the icon strip in a stone box with larger named icons, stone-card tabs, boxed sections with banded rows and header-plate sub-headings, kit check boxes, sliders, buttons and dropdowns, boxed tiles on the Home page.
- The Bottom Bar module is gone (its rail, orbs and texture); the chat and bags keep the game's own anchoring.
- Voice Over: quest lines are read once the quest panel has settled (the client can still report the previous quest, or none, when the event fires), keyed so a repeated event does not read twice; a vanilla quest Forever renumbered plays its old recording through the title; lines recorded only per player gender play either file instead of nothing; the quest log's Read button finds the giver through the pack when the quest list has none; /vo packs keeps the last eight lookups. The line collector no longer counts every recorded line as missing, so the "new lines" notices stop.
- Action bar rims no longer stay lit, pressed or checked after a click (a check button flips its flag on the C side, past the call the rim listened to): every rim re-reads its button's state once a second and right after each mouse release. `/abdump states` lists any rim not at rest.
- The class medallions re-cut as full circles: the sheet's medallions overlap its grid, and the old cut had flattened the ring's top on the mage, paladin and rogue (and the bottom gems on most); the cutter now takes each medallion's circle from the whole sheet, keeps its own gems, drops the neighbours' and rebuilds the ring where a neighbour's gem was painted over it. Every place a medallion shows benefits (portraits, tiles, the party markers).
- Custom Sounds, a new module, off by default: the interface's sounds replaced by the custom library (Media/Sounds/SFX, the first variant of each; `Tools/import_sfx.py` brings them in). The game's own files are muted (MuteSoundFile) and the replacement plays from a hook on PlaySound for the sounds the game's Lua plays, and from the matching event for the ones the engine plays itself: clicks (light, heavy for Okay/Accept, a latch for Cancel/Quit/abandon), windows (page turn open, latch close, the spell book's pages, the bags as a pouch), inventory (picked up, moved, put down, looted; a rare item apart), equipment (armour, weapon, jewellery, taken off), vendor (buy, sell, the automatic grey sale), whispers and invites, the group finder (queued, left, ready, ready check), crafting, a quest turned in, the red error messages, targets selected and lost, the level up, coins looted, spell icons dragged and placed, the minimap ping; the scroll wheel (a notch per step) and hover ticks as additions, the wheel on, hover off. One toggle per family, the sound channel, a Preview tab with a Play button per sound. `/sfx` (state, `play`, `list`, `log`, `kit`), `/sfxdump`.
- Party Markers, a new module: a class medallion above every party or raid member's friendly nameplate (larger than a portrait's, the medallion alone), ringed in green, blue or red for an assigned healer, tank or damage role; mark every friendly player instead, size and height. Open world only: inside instances the game keeps friendly nameplates to itself. `/pmdump`.
- Names: "Show Names As" (first name, last name, both) under UI Modifications, one setting for the player, target, focus, pet, party and raid frames, the nameplates and the name over your own head (the client's UnitSurnameOwn setting), for this client's first-name-plus-surname characters. Other players' overhead names without a nameplate are the engine's and have no setting.
- Switching the reskin on (UI Modifications, or its Painted kit reskin toggle) brings the full reskin and Custom Sounds only, and puts the Edit Mode layout the reskin is drawn for (Media/EditModeLayout.lua, the game's share string) into Edit Mode as the account layout "MelloUI", made active; the quality-of-life tweaks stay off. `/mello layout apply|export`.
- A fresh install starts with every module off: the built-in "Everything Off" profile (made from the module list at each login; not deletable) is the default profile for an install with no settings. A guided tour of the settings window on the game's own help tips (the Tutorial button on the Home page, `/mello tutorial`); on the first login one of the game's dialogs says everything is off and offers the tour.
- Unlock the Windows: the tracker's grab stops short of its minimize button, which stays clickable while unlocked.
- Unlock the Windows works with the reskin off: every window has an invisible grab over the game's title strip (the interaction windows too: merchant, gossip, quest, mail, bank, trade, macros, flight master), the minimap its zone band, the tracker its header, the damage meter its list, a chat window its body; with the reskin on the kit's plate is a second handle and its rail still lights.
- Settings backup: sixteen macros (4000 characters) instead of eight; the eight were full, so every change past the limit was refused and the old settings came back on the next reload. Window positions are stored compactly (a tenth of a pixel, the scale to a hundredth, the anchor only when it is not the usual one). `/mello status` shows the length against the capacity.
- Audit (settings and core): profile names keep their case in `/mello profile ...`; the macro backup refuses a write that would not fit instead of cutting it (a cut prefix came back as wrong values), says why once, and no longer treats the echo of its own first write as a restore (which restarted every module a few seconds into a fresh session); the modules UI Modifications drives are not written into the backup or profiles any more (their switches are), and old flags land on those switches; the driven modules are switched in load order on every path, not only at login; window positions are stored to a tenth of a pixel; the Defaults button no longer shares a module's table defaults with its live settings; an unknown `/mello` word is reported instead of closing the window; Tweaks puts the combat text scale back to what it was; Dark Mode respects the kit's cover when a component is switched on, and shades the personal resource display's power bars when the health bar is missing.
- Audit (windows): the game menu goes back to the game's border, header, fonts and layout when the reskin is off; the professions window's portrait fits once the window is laid out and keeps the game's icon for the restore; the kit's title face is tried again after a module was switched off and on.
- Audit (quality-of-life tweaks): Class Icons off means off (unit frame portraits and the PvP flag go back); the chat edit box returns to the game's own anchors and only when it was moved; the tooltip health bar keeps the game's bar when Bar Textures is on "Default (Blizzard)"; cooldown numbers leave forbidden cooldowns alone; the nameplate tweak's restore reads the client's scale safely and waits for combat to end; Bar Textures restores the game's colour with its texture, lets the game's threat colour stand on a relaid nameplate unless "Colour Overrides Threat" is on, hands the nameplates back on "green", and no longer tints the game's own power atlas; the unit frame tweaks move names and glows out of combat only.
- Audit (HUD): the unit frame and cast bar skins put the game's anchors back out of combat only (a disable in a fight lost them for good); the nameplate health bar's inset is taken once per game layout and restored on disable (it grew per off / on cycle); the bag and social windows' dark disc goes with the ring (it stayed behind when the skin was off); the tracker's and meter's minus / plus plates show one at a time after an off / on cycle; an interrupted cast bar fills as the game intends (its spark animation is no longer stopped); anchor names read off nameplates, tooltips, the meter's bars and the party frames are checked for secret values.
- Route: the arrow is lenient about the path (45 yards off it for two seconds before a new route, instead of 20 yards at once), keeps the route you are following instead of rebuilding it every three seconds, advances when you cut a corner, looks farther ahead the farther you are from the road, and a fresh plan prices the road behind you higher than the road ahead, so a shortcut no longer turns the arrow around.
- Audit (quest list, route, services): recorded pins are written at logout with Route off too; the quest list's events and 3-second ticker stop with the module; a routed entrance or dock stays when the waypoint could not be set; `/route arrow reset` survives a restart; `/route reset confirm` keeps the traced roads; baked route points keep their links when rounding moved them into the next cell; a world position the client cannot map yet is asked again later; flight masters are named on the map; known profession trainers are not learned again as duplicates; `/qlmap` without the data file says so.
- Docs: the command table lists `/mello help`, `/mellolog`, `/route dots` and the dump commands; the removed minimap stand text is gone and the minimap / tracker sections describe the kit; the quest data header lists all 27 fields.
- Voice Over tools: `Tools/export_vanilla_lines.py` lists every vanilla quest line the pack never had (5,228 for the quests Forever has; most are progress lines) as a manifest for the generator; the export tool reads the merged pack, handles `$G` in either case and skips lines voiced through a renumbered quest's file; the packer keeps a title's NPC / text table instead of flattening it; the generator builds from the manifest it was given.
- Configurator: one "UI Modifications" entry (first, marked important with a glowing icon) holds the painted reskin — one important switch, then a toggle per area — and the quality-of-life tweaks for nameplates, tooltips, chat and unit frames, plus Tweaks, Vendor, FPS / Latency and Fonts, each a tab, all working with or without the reskin; those modules are no longer listed one by one, and the remaining tiles are sorted: look settings first, features after.
- Backpack and bag windows in the kit: the window shell with the bag icon in the ring, item slots in gemmed rims with the icons filling them and stone in the empty ones, the quality border kept on the icon, the money on a header plate, search box and sort button on the kit. /bagdump.
- Action bars, stance / pet bars, bag bar and micro menu in the kit: every button in a gemmed slot rim sized to the bar's spacing, icons filling the rims, empty slots on stone, the main bar's gryphons replaced by the rail's orb caps behind the bars, the micro menu's buttons in square rims with the game's own glyphs fitted inside on stone, the page arrows hidden (option); the experience and reputation bars in the bracket with tick marks on their segments. /abdump.
- Raid frames (and raid-style party frames) on the single rail with stone under the fills, group borders on the rail, totem buttons in round rims. /rfdump.
- Party frames (members and their pets) dressed in the kit like the unit frames, the name plate centred over the health bar; Edit Mode's party backdrop on the single rail.
- Unit frames (player, target, focus, target of target, pet) dressed in the kit on the game's own layout: the portrait ring, the bar brackets ending on the ring, the orb under the level, the title plate under the name; Dark Mode and the chat art toggles step aside for whatever the kit covers. /ufdump.
- Legacy, quest log and guild & communities windows dressed in the kit on the game's own layout (first pass: frames, tabs, pages, lists, bars, buttons, scroll bars; the cards and page-specific art await the catalogue picks). Shared window helpers in Kit; /legdump, /qldump, /gdump.
- Bottom Bar module: a painted strip along the screen's bottom edge; its left orb collapses the chat, the right one opens the backpack, both anchored to their orb and sized to the real screen and UI scale.
- Profession cards illustrated: cooking, fishing and first aid painted in colour while learned and in grey while not; the primary cards on cracked stone, the band under the title on a seamless dark stone (Media/Textures/StoneDarkTile.tga, shared). The crafting page rebuilt on the book page's frame in its style: the rank bar in the band, a card-style recipe list box on cracked stone, a card-style schematic box with a parchment sheet, carved plates for the buttons.
- Backpack frame grows with the bag: the carved slot is one sprite laid per item slot in the game's own order, one painted band per row, so any bag size fits; empty slots show the carving; the bottom bar's bag anchor keeps its margin at every bag scale.
- Game Menu Panel module: the Escape menu on a painted frame with red plates for its buttons.
- Character Panel module: the character window on a painted stone and iron frame, with Blizzard's slots, model, stats, sidebar tabs and the other tabs (reputation, skills, PvP, currency, statistics) laid over it.
- Voice Over window redrawn on a scroll: the model in a dark square frame, the lines in ink on parchment.
- Roads traced from the zone maps ship with the addon (Media/RoadData.lua), so routes follow roads from the first login; learned paths refine them. Tools/trace_roads.py builds the data, Tools/roads_review.html corrects it.
- Painted class medallions replace the class icon on the character sheet and every player portrait (yourself, target, focus, party); painted faction medallions replace the faction icon and the PvP flag icon. Class Icons module, on by default.
- Kit: the painted UI kit (Media/Kit, 208 pieces at 2x, incl. the profession still-life backdrops cooking / fishing / first aid in colour and greyscale) with a nine-slice window, cap/mid/cap strips, bars and icon slots as reusable blocks for the panels; `/kitdemo [scale]` shows them.
- Class medallions: a plain variant without the diamonds for the character window's portrait, which sits inside the kit ring; the paper doll shows the medallion too (the game's square spec icon is replaced there).
- Character Panel now dresses the game's default window in the kit instead of relaying it on a picture: stone nine-slice with gem corners, the ring around the portrait, rune title plate, kit close button, framed viewport and stats pane, slot rims over the equipment slots and the side tabs (gold when selected), header and row strips in the stats list. Nothing is moved, so the game's layout and behaviour stay. Every border comes from one mapping table (the game's art name to the kit piece), so the same art gets the same piece in every window.
- Character Panel: a gem cover on every junction of the pane divider (under the title plate, at the stats box's top, on the window's bottom rail), so the rails no longer meet with a bare step.
- Reset to the game's defaults, per the restore-first rule, ahead of their rebuild in the kit: the action bars, unit frames, backpack, minimap cluster, world map and quest log (and the framing of MelloUI's quest list), spell book, talents, legacy window, social / raid window, group finder and appearances; then the chat frame, the damage meter, the objective tracker, the top bar, the minimap stand (the service icons stay on a plain bar under the minimap) and the cast bar. Their painted-page modules and textures are gone (git history keeps them; the tools that made the art remain).
- Kit textures stored at about 1.3-1.5 x the size the windows show them at, piece by piece (the painted 2x art was 2.5-4 x that, like nothing Blizzard ships): 33 MB instead of 58, the pictures at ~1:1, the plates and rails crisp at every UI scale.
- Spell Book Panel: rebuilt on the kit, on the game's own layout — the window frame and tabs, the book page on the stone page painting, category tabs in slot rims, the spells on gemless plates with square / round rims, the kit's search box, arrows and buttons; the Talents page keeps the game's art for now. `/sbdump` lists the window's art.
- `/mellolog`: a copy window with everything MelloUI printed to chat (select all, copy); the layout dumps open it with their own output.
- Professions Panel: rebuilt on the kit, on the game's own layout (the painted book and crafting pages are gone): the window frame, tabs and the book page — each primary profession's painted banner on its card (stone where a slot is empty), the cooking / fishing / first-aid still-lifes on the secondary cards (grey until learned), slot rims on the spell icons, the rank bars in the gem bracket; the crafting page too — the recipe list in a stone box with the kit's search box, filter dropdown, category plates, row plates and scroll bar, each profession's painting behind the schematic, slot rims on the output icon and reagents, red kit buttons for Create / Create All, the kit spinner; the whole window on the user's stone page painting. `/profdump` lists the window's art.
- Windows: the outer border is the painted double rail with the gem corners from the window sheet, grown outward from the window so it no longer covers the content; inner frames stay single-line.
- Character Panel: every scroll bar in the window on the kit (dark trough track, gem-slab thumb that stretches with the content, arrow steppers) and the reputation / skill progress bars in the painted gem bracket, the game's coloured fill inside it.

## 0.13.3

- Chat notices (learned entrances, restored settings, hints) can be turned off: Tweaks > Chat Notices.
- One-time hint at login about the MelloUI button in the game menu.
- "Report a problem" link on the Help page; icon, website and license in the addon list.
- Quest List code split into three files; no change in behaviour.
- Release workflow skips a tag that already has a release; luacheck runs on every push.
- Route arrow follows the path loosely: it aims a few yards ahead along the route, bends back gently after a cut corner, and a new route is planned within a second once you are off the path. The distance counts down as you walk.
- Route on the world map is drawn as soon as the map opens and shows on every zone: the line was hidden under the map art in some zones. Straight guesses are pale blue instead of grey.
- Clicking a dungeon or raid door on the map now answers: a page sound, a notice with the instance's quest count, and the panel scrolls to that instance with a gold pulse on its header.
- Route arrow a quarter smaller and turning every frame.

## 0.13.2

- Configuration window with its own button in the game menu; no Options > AddOns entry.
- Minimap stand: ring and legs around the map, the objective tracker chained to it.
- Services bar: round medallions, profession trainer button asks which profession.
- Map: click a boat, zeppelin or flight master to route there; Shift-click a dungeon or raid door.
- Bag slots dock under the bag window while the bag bar is hidden.
- Dungeon and raid entrances are learned on the way out as well as on the way in.
- Minimap coordinates hidden (Tweaks).
- Dark Mode shades the minimap stand and the medallion rims.

## 0.13.1

- CurseForge project id in the TOC, releases built from version tags.

## 0.13.0

- First public release. Voice pack (1.6 GB) attached to this release.
