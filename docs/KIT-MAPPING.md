# Kit mapping: which kit piece replaces which game art

The rule (HANDOVER.md 3.9): a kit skin **replaces** the game's art one to one and **adds nothing**. A panel
module never chooses a piece; it hands the game region to `MelloUI.Kit:Replace(region, opts)` and the
library looks the piece up in `Kit.Replacements` (Modules/Kit.lua), keyed by the art's **atlas name** (or a
texture file's base name, or a name of ours for art without an atlas). The piece is built on the region's
own rectangle, sized to it, as a child of the region's frame, and the original is faded (alpha 0, kept by
a post-hook). **Draw order is part of the element:** before mapping, check the art's frame strata, frame level
and draw layer and what the game draws over it (icons, quality borders, text); the piece goes at the same place
in the stack (`under` for a slot picture beneath the icon, `level` relative to the parent for frames and strips).
This file is the readable copy of that table: **change both together.**

**Borders are single-line and one weight** (rules, 2026-09-21): every `frame` and `edge` mapping uses the single-rail family `window/single_*` (`Kit.framePrefix`) at ONE scale, `Kit.frameScale` = 1.6 (the user's pick B1), unless the user states otherwise for a specific element; no rule carries its own weight. The window's double-rail edge (`window/frame_*`) is used only for the OUTER border of a window (`NineSlicePanelTemplate`), with its painted gem corners.

**States share one rectangle:** the kit normaliser (`normalize.py`) resizes every state of a piece onto the first state's opaque box, because the game's hover and selection cover the same rectangle; a state must never change a piece's size.

## Kinds

| kind | what the library builds on the rect |
|---|---|
| `frame` | an inner nine-slice from the single-rail family `window/single_*` (default; `prefix = "window/frame"` only when the double rail is asked for); mitred corners, stone body; `scale` defaults to `Kit.frameScale` (one weight per window; a rule sets its own only when the user asks); `body = false` for edges only; `open = "l"` (or r/t/b) leaves a side without edge or corners: attached borders; `checkedTint` colours the iron when the module's `checked()` says so |
| `edge` | one repeatable edge tile (`piece`) on the rect: divider lines |
| `strip` | a cap / mid / cap strip (`base`): its OPAQUE part (the piece's `box`, recorded by the builder) is fitted to the rect's **height** (or kept at the kit's natural size with `natural`, spanning `widthFrac` of the rect, for lines inside glow atlases) — or to `opts.fitHeight` / `rep:SetFitHeight(h)` (a row pitch) — and centred on the rect's centre line, since the art is not centred in its canvas; with a first `state`. **A family in `Kit.flatStrips` is drawn flat** (0.20.1: `lists/header`, the header plate — the user's pick E of `output/header_sketch`, "E for everything"): its pieces' sizes kept, none of their art; the palette's `raisedPanel` at 0.92 over the plate's painted box, a `border` line on top, a `selectedTrim` hairline at its foot (Kit:Paint, painted again with the palette); every rule and every direct `Kit:Strip` of the family wears it |
| `slot` | the `buttons/slot` rim on a button, over the game's icon; states hover / pressed / checked (`checked` = a function of the module's choosing); `rest` fixes the look and `glow` adds the rim additively for selected / hover |
| `state` | a state texture on a button (`base`), e.g. the close button; `rect = "normal"` takes the button's normal texture rect |
| `texture` | one piece (`piece`); `square` sizes it to the rect's shorter side and centres it on `opts.center` |
| `tile` | a repeatable tile (`piece`) filling the rect at its native scale |
| `flat` | (0.19.1) **the Configurator's flat control** over the game's (`flat` = `button`, `check`, `dropdown`, `edit`, `close`, `arrow` with `dir`, `plus`, `minus`, `cog`, `tab`, `tabActive`, `track`, `thumb`, `slider`, `knob`; 0.19.9: `check`, `close`, `arrow`, `plus`, `minus` and `cog` draw the NewUI2 kit pieces, below): `MelloUI.Widgets.FlatOver` / `FlatState` on a holder of ours on the rect, painted by the control's state (hover, pressed, checked, disabled, an edit box's focus) as a rim follows its button; `rect = "normal"`; the call's opts: `left` (an edit box's fill reaching left over its glass: Kit:SkinSearchBox's only), `body = false` (the edge alone), `fitHeight` (a centred height); `rep:SetState("focused" / "normal")` lights an edit field's edge; `parts.partial` mutes a check's tick (on for some characters). No shade: the Configurator's controls wear none. 0.20.1: `edit` and `dropdown` are THE text field (W.Field: the Stone rail round its dark trough, lit with the keyboard / under the pointer; the user's picks E of editbox_sketch and A of dropdown_sketch), the dropdown with the kit's gold caret; `glyph = true` keeps a + / - / arrow its bare glyph at any size |

**One control style (0.19.1; the user, 2026-10-04: "now we have a lot of different looking icons which serve the same
function ... from now on only use the same style as we have in the Configurator").** Every control the kit dresses is
the `flat` kind now: the panel buttons and the red buttons (were B1's red plate), the check boxes and the quest log's
tick (the kit's check box), the dropdowns (D1, B6), the round dropdown arrow and every icon button's plate (K2's cog),
the search, quantity and chat edit boxes (S1 / N1), the window tabs (TB6), the close / expand / condense buttons (the
red cross, the kit's arrows), the steppers and page arrows, the + / - plates, the minimal slider (SL1's track, the gem
thumb, its arrows) and the scroll bar (T2 / H1 / S1). The catalogue picks named below for those controls are history:
the rows say what each control WAS mapped to; the table keeps them so a window's other rows still read. MelloUI's own
windows use the Configurator's widgets directly (`W.Button`, `W.Switch`, `W.Dropdown`, `W.Slider`, `W.FlatSearch`,
`W.FlatTab`, `W.CloseButton`, `W.PlateButton`); no part of MelloUI draws a kit control piece by hand
(`v190/flatcontrols` O5).

**The NewUI2 controls (0.19.9; the user's picks 2026-10-08, "0A 1A 2B 3B 4c 5A", docs/plans/newui2-glyphs-close-portrait.md).**
The one control style keeps its one system, now with the user's NewUI2 art (`Tools/make_newui2_glyphs.py`): the check
box, the close button, the arrows, the + / - and the settings cog of the flat controls -- over the game's windows
(`W.FlatOver` through the `flat` kind) and MelloUI's own (`W.Switch`, `W.CloseButton`, a dropdown's caret, the Quest
Tracker's toggles) -- are the kit pieces `buttons/checkbox_<off|on|hover|onhover>`, `window/close_<state>`,
`buttons/arrow_<dir>_<state>`, `buttons/plus_` / `minus_<state>`, `buttons/cog_<state>` (steel at rest, gold under the
pointer, dim pressed, the close dark red; disabled = the rest piece at half; a ticked box under the pointer the gold
plate with the tick), recoloured per look with their gold kept gold (`kit_palette.GOLDEN`). One texture on the control's
rect: the plate's solid box at the rect's shorter side (never under 18 for a check box, 19 for a cog: the quest log's
15 px settings button and 14 px tick box get the plate at about its natural size, centred, as K2 stood); under 20 UI
units an arrow or a + / - is its glyph alone (`glyphs/<kind>_<state>`: the steppers, page arrows, the minimap's zoom,
the tracker's buttons, the list headers' + / -; a dropdown's caret always). A ticked box wears no active look (its
plate says "on"). The game look (reskin off) keeps the game's own art. Every icon button's plate (the `button` kind: the
plates under the game's glyphs -- the bags' Clean Up, the tracker's filter, the chat column's, the friends list's
invite, the square icon buttons -- and `W.PlateButton`: the Discard buttons) is the cog plate blank,
`buttons/iconplate_<state>` (the user's pick A, 2026-10-09), never under 19; the bag window's Settings is the cog plate
itself (`W.PlateButton(..., "cog")`, the game's gear in the game look only). The other flat kinds (dropdown fields, edit
boxes, tabs, sliders, scroll bars) are unchanged.

## The table

Window frames and their parts

| game art (atlas / key) | where it is | kit piece |
|---|---|---|
| `NineSlicePanelTemplate` (the frame's `NineSlice` + `Bg`) | every PortraitFrame / ButtonFrame window | `frame` from the window sheet as painted (user, 2026-09-21: "ideal on every window as an outer border"): the DOUBLE rail `window/frame_*` at 1.0 with the painted gem corners `window/frame_gem_*` over the edges (`corners = "gem"`; `Tools/make_gem_corners.py` scales the corners to the edge's rail and fades their arm ends into it; their `overhang` puts the gem 12 px past the frame's corner). The frame is `outset` 42 px: it grows OUTWARD from the window (the rails lie outside it, only the 6 px inner bevel on its edge), so the wider border does not eat into the window. A window whose corner is a portrait ring passes `skip = "tl"`. This is the one border the single-line rule does not cover. |
| `TitleBar` | window title bar: in this client `TitleContainer` holds only the text, no background art (`/cpdump title`), so this is an AGREED ADDITION on the container's rect, under the text (`noFade`); where a client does paint a title background, that texture is what gets replaced | `strip tabs/top` in a `title` look: the `open` pieces (rune caps, red plate; catalogue pick **H**) with the red re-tinted to the red button's (F: mean RGB 111/2/2 instead of 140/10/9), fitted to 1.5 x the bar's 20 px (`heightScale`), the width unchanged. **H3** (user, 2026-09-21, `kit_raw/titlemid_catalog.png`): the MIDDLE is the open tab's brighter red (`tabs/top_mid_open`) on the title caps — a library alias (`STRIP_ALIAS` in Kit.lua, `Kit:StripPieceName` resolves it) so every title plate follows (window titles, the minimap band, the tracker header, the unit frame name bands) |
| `_UI-Frame-TopTileStreaks` | the band under the title bar | `frame` (single rail, `Kit.frameScale`) |
| `UI-Frame-PortraitMetal-CornerTopLeft` | the nine-slice's portrait corner (the ring) | `texture rings/r5` (0.19.9, the user's pick 4c: the NewUI2 winged border, `Tools/make_newui2_glyphs.py`; it was `window/portrait_ring`), square with `body = "window/portrait_ring"`: its round body where the gem ring's was, its wings past the rect; centred on the portrait, which is fitted to its opening (`Kit:MedallionSize`); the title plate and rail cut round its body (`Kit:TitleBehindRing` by its radius). The minimap's round frame, the Configurator's crest and the unit / party frames keep the gem ring (the unit frames' Portrait Ring offers the border as "Winged border") |
| `RedButton-Exit` (+ pressed / highlight / disabled faded) | close buttons | `state window/close` on the normal texture's rect |

Inset frames and backdrops

| game art | where | kit piece |
|---|---|---|
| `common-insideframe`, `-2x` | the stats scroll box `Border`, any inset panel | `frame` (single rail, `Kit.frameScale`) |
| `UI-Character-Info-General-BG` | left pane backdrop picture (no rail of its own at the pane seam) | `tile tiles/stone`, no edges |
| `UI-Character-Info-Stat-BG` | right pane backdrop picture (no rail of its own at the pane seam) | `tile tiles/stone`, no edges |
| `UI-Character-Info-Stat-StoneBG`, `-StoneBG2` | the stone plate under the level line (paper doll only; follows the game's visibility) | `frame` (single rail, `Kit.frameScale`) |
| `common-framedivider` | the vertical line between the panes (unnamed child of `RightPaneHost`) | `edge window/single_l` (`Kit.frameScale`) |

Lines, plates and list rows

| game art | where | kit piece |
|---|---|---|
| `UI-Character-Info-ScrollLine` | the divider under a side pane's title (reputation, currency, skills, PvP; hidden with `SetEmpty`) | `strip window/divider` |
| `UI-Character-Info-ScrollLine-Long` | the lines above and below a scroll box's rows (reputation, currency, skills, statistics) | `strip window/divider` |
| `UI-Character-Info-Honor-LevelBG` | the line under the PvP tab's rank name: a thin line inside a large soft-glow atlas, whose box says nothing about the line | `strip window/divider` at its NATURAL kit size (`natural`), centred on the atlas, spanning half its width (`widthFrac` 0.5) |
| `UI-Character-Info-Title` | stat category headers | `strip lists/header` |
| `UI-Character-Info-ItemLevel-Bounce` | the "Level N Class" plate | `strip lists/header` |
| `UI-Character-Info-Line-Bounce`, `-Bounce2` | stat rows: a plain line in the game, no diamonds; it backs every other row (the plate shows only where the game's does) | `strip lists/plate` plain / hover: the GEMLESS plate (`Tools/make_plain_plate.py` closes the row mid with its own rail; no gems, unlike `lists/row`), fitted to the rows' PITCH (`fitHeight`), so stacked plates butt exactly |
| `common-button-list-collapseExpand` (+ its additive hover copy faded) | reputation / currency / skills / statistics category headers; the game's art is the same collapsed or open (only the +/- glyph changes) and prints its name at the left edge | `strip lists/catplate` (`closed` look always): the category mid closed with its own rail (`make_plain_plate.py`), so cap and mid are ONE texture (no stitch), no chevron under the game's text, no leftover label. The gemmed / glyphed `lists/category` is not used. |
| `charactercreate-customize-dropdown-linemouseover-middle` (+ `-side` ×2 faded) | reputation / currency / skills / statistics entry highlight (`Content.BackgroundHighlight`) | `strip lists/plate` (the GEMLESS plate; the gemmed `lists/row` overshoots a list row and its gems get clipped) on the highlight's rect; shown under the game's conditions (`IsSelected`, `IsMouseOver`, `IsAtWar`), selected / hover / plain |

Backdrops without a frame

| game art | where | kit piece |
|---|---|---|
| `ModelSceneBackground` (the four race-landscape quadrants of `CharacterModelScene`; the `RaceBG-Overlay` vignette stays the game's, on top) | behind the character model | `tile tiles/stone` on the quadrants' union, at the scene's level — which is ABOVE the pane host's backdrop, exactly as the landscape is in the default (the host frame stays hidden under it there too) |

The equipment manager (`PaperDollFrame.EquipmentManagerPane`, shown by the sidebar tab)

| game art | where | kit piece |
|---|---|---|
| `common-insideframe` (`Border`) | the pane's inset | the table's row (single rail) |
| `UI-Character-Info-OutfitCard` / `-Hover` / `-Selected` (`HighlightBar` / `SelectedBar` shown and hidden by the game) | outfit cards, 152 x 49 | `strip lists/plate` plain / hover / selected as regions of the card (BACKGROUND 0 / 1 / 2), the bars following the game's Show / Hide |
| `_128-RedButton-Center` (`EquipSet`, `SaveSet`: the same three-slice as the crafting page's Create) | Equip / Save, 99 x 28 | the table's row (B1) |
| `common-button-tertiary-normal` / `-hover` / `-pressed` / `-disabled` (`NewSet.StateTexture`, re-atlased in `OnButtonStateChanged`) | New Set, 180 x 34 | `strip buttons/redbtn` (B1) from the button's state, the game's + icon and text on top |
| `MinimalScrollBar` | the outfit list | T2 / H1 / S1 |

## The spell book (Modules/SpellBookPanel.lua)

User's picks, 2026-09-21 (`kit_raw/spellbook_catalog.png`: P2 C1 H3 K4 T1). The window frame, portrait ring, title, close, search boxes and the small dropdown arrows are the table's existing rows. The TALENTS page stays the game's (class paintings, nodes, tree headers, dividers, the unspent box, Apply) until the user's per-class art arrives; only its search box, dropdown arrow and top tabs are skinned.

| game art | where | kit piece |
|---|---|---|
| `spellbook-Page-Right-C60` / `-Left-` (`BookBGHalved` / `BookBGLeft` / `BookBGRight`, the game shows the halved one minimized, the pair maximized) | the book page, 806 x 702 | the user's parchment page painting `backdrops/page_parchment` (parchmentnew.png, 2026-09-21, painted at the page's 1.15 aspect, stored at 1024 px), `picture` cropped from the middle, one level UNDER the SpellBookFrame (which sits at level 100, above the window's skin and below its own controls); followers of the game's Show / Hide |
| `spellbook-Tab-Frame-C60` (+ `-Glow-` and the gradient, shown while selected) | the category tabs, 43 x 38 icon squares (`TabSystemButtonArtTemplate` in square mode) | **C1**: `slot buttons/slot` as a SQUARE around the icon the game draws (the game re-anchors and resizes that icon on tab changes: it is left alone, the square follows it and is sized so the icon fills the rim's opening), gold (checked) while `tab.isSelected` |
| `spellbook-list-backplate` | the header's backplate behind "General" | **H3**: faded (the text on the page) |
| `spellbook-divider` | the 652 px line under the header | **H3**: `strip window/divider` |
| `spellbook-item-backplate` | a spell card, 256 x 64 | **K4** (re-picked from K1 on sight): faded — the rim and the text on the page |
| `spellbook-item-iconframe` / `-inactive` / `-passive` / `-passive-inactive`, and `talents-node-circle-gray` (what this client puts on passives) — the game re-atlases `Button.Border` per spell | the icon frame, 52 x 48 (active) / 40 x 40 (passive) | `slot buttons/slot` for the square (active) frames, `buttons/roundslot` for the passives' (their icons are round), one rim per atlas seen (`Kit:StateIconReps`), every rim on the game's active frame rect (52 x 48; its passive frame is only 40 px) at 1.0 (the user tried 1.15 and came back); the icon is NOT touched (user, 2026-09-21: the game's 36 px); the border shadow and hover glow faded; the sheen and unassigned-glow animations stay the game's |
| `uiframe-tab-left` / `-center` / `-right` and `uiframe-activetab-*` (`TabSystemButtonArtTemplate`: the game shows the plain set or the active set in `SetTabSelected`) | the top tab system (Spellbook / Specialization / Talents; Talents' Primary / Secondary), 156 x 32 | **TB6** (user, 2026-09-21; was T1): `frame` — the single rail with the stone card on the tab's rect, the plain set at level 0 with a hover lift, the active set lit gold (`lit`), each following the game's choice; `Kit:SkinPanelTab` holds the tab's text centred |
| `common-dropdown-a-button` | the settings / search-options arrow, 27 x 27 | `state buttons/cog` under the game's arrow (K2) |
| `RedButton-Expand` / `-Condense` | maximize / minimize | `state buttons/arrow_up` / `_down` on the button's normal texture; followers |
| `UI-SpellbookIcon-PrevPage-Up` / `-NextPage-Up` | the paging arrows, 32 x 32 | the table's arrows at the button's height |

Agreed additions (the only pieces without a game element under them)

| key | where | kit piece |
|---|---|---|
| `ViewportFrame` | around `CharacterModelScene` (the character viewport), over its backdrop | `frame` from the SINGLE-rail family `window/single_*` at 1.6 (catalogue pick **B1**, `kit_raw/viewport_catalog.png`), edges only, OPEN on the right where it meets the pane divider (one rail at the seam, as in the default), one level above the scene. The window's own edge is a double rail; `Tools/make_single_rail.py` makes the single one from the bar frame's rail. The user asked for this frame explicitly; it is passed with `noFade` and is the documented exception to rule 9. |
| `MelloUI-Crest` | MelloUI's own windows, where no game window has a ring: the configurator's crest, centred left to right with its centre on the outer rail's middle line (`Kit:RailMiddle()`), and the installer's Keep ring | `texture window/portrait_ring`, square, `level` 1 (the corner ring's rule under a key of its own), at 1.25 x the kit's portrait ring for the configurator (decision D1) and 110 px on the installer's Keep page; the disc is `Kit:RingDisc(rep, "innerPanel", holder, 6)` and the emblem (`LogoIcon.tga`) `SetAllPoints` on it with the round mask (2b: never an empty ring). Its own key, so it registers no shell ring and `TitleBehindRing` cuts no plate for it. Approved sketch, 2026-09-24; `Kit:OwnWindow` with `ring = { at = "top" }` (Modules/KitWindow.lua). |
| `MelloUI-TitlePlate` | the configurator's short title plate, under the crest | `strip tabs/top`, `open`, `heightScale` 1.5: the `TitleBar` look without `onRail`, 200 wide, fitted to 20 px, its top 8 over the crest's bottom, the title on it in `Kit:TitleFont`. The one recorded exception to WINDOW-RULES 2c (the installer and every other window keep the full-width plate on the rail). `Kit:OwnWindow` with `plate = "crest"`. |
| `RailJoint` | on the junctions of rails (T and +), where the game paints nothing: the pane divider's top under the title plate, the stats box's top edge (the inset's top rail and the stone plate's bottom rail both meet the divider there) and its bottom on the window's bottom rail | `texture inputs/slider_thumb_normal` at the kit's natural size (the gem in a dark bezel: catalogue pick **K**, `kit_raw/joint_catalog.png`, chosen for EVERY junction), centred on the crossing by `Kit:Joint` — the rail's centre line comes from the piece's box (`Kit:RailInset`), never from a guessed offset. Lives on the divider's own frame (level 505 in the game's layout) so it collapses with it; the stats one shows with its box. User's pick, 2026-09-21. |

Slots and tabs

| game art | where | kit piece |
|---|---|---|
| `UI-Character-Info-GearSlot` (inside the 1 × 1 `BorderFrame`) | equipment slot border; the game's pictures overlap so neighbouring slots SHARE their corner diamonds | `slot` rim centred on the picture, sized from the slot pitch (`gemSpan` 97/135 × 92/130: the rim's gem centres land half a pitch from the slot centre, so neighbours share a gem exactly as the game does), drawn UNDER the button (`under`) like the game's picture, so the icon and its quality border sit on top of the rim |
| `common-sidetab` (`Background`, gold on every tab) + `SelectedTexture` + `TabGlow` (additive) + `HighlightTexture` | the window's side tabs | `slot` gemmed rim, resting in its gold `checked` look on every tab (catalogue pick **I**), as the game's background is; the selected tab wears the active look (its `SelectedTexture` + `TabGlow`; 0.15.0, was the same rim additively at 0.7), a hovered tab the rim additively at 0.35 (its `HighlightTexture`). The attached bracket (`frame` with `open`) stays available for tabs that should read as attached.; the tab's icon (drawn by the game 3 px off-centre, 50 px, clipped by its own mask that is faded with the art) is fitted into the rim's opening (`icon`), re-fitted after the game's press / release re-anchoring |

Small controls

| game art | where | kit piece |
|---|---|---|
| `checkbox-minimal` / `checkmark-minimal` | check boxes | `state buttons/checkbox` (off / on / hover) |
| `common-button-list-plus` / `-minus` (a header's `StateIcon`, re-atlased with the collapse state; the recipe list's `CollapseButton.Icon` likewise) | category headers in every list (reputation, skills, currency, statistics, recipes) | `state buttons/plus` / `buttons/minus` at natural size on the glyph's rect — one replacement per atlas the glyph has shown, the current one visible (`Kit:StateIconReps`), refreshed on the row's initialisation |
| `campaign_headericon_closed` / `_open` (+ `pressed` faded) | a reputation sub-header's toggle button (`RefreshIcon`) | `state buttons/plus` / `buttons/minus` on the button's normal texture, the same per-atlas switching |
| `UI-SpellbookIcon-PrevPage-Up` / `-NextPage-Up` (file textures the game swaps in `UpdateRightPaneToggleButton`) | `CharacterFrame.RightPaneToggleButton`, the arrow that folds the stats pane away: left while open, right while collapsed | `state buttons/arrow_left` / `_right` at the button's height, one per texture, the current one shown (`Kit:StateIconReps` after the game's update) |

Scroll bars and progress bars (user's picks, 2026-09-21: `kit_raw/scroll_catalog.png`, `bar_catalog.png`)

**Rule: T2 / H1 / S1 is THE scroll bar** — every `MinimalScrollBar` gets exactly this look, nothing else is used for a scroll bar.

**Rule: a progress bar's fill sits BEHIND the bracket** (user, 2026-09-21) — in every skinned bar (skills, reputation, the detail panes, any bar mapped later) the game's fill spans the bracket's WHOLE height (its rows from the top rail's outer edge to the bottom rail's, `into = 1`) and a little under the caps' gems; its Mask is sized the same, since the mask clips the fill to its own height, and the bracket art is drawn over it so the rails and gem bezels cover the fill's edges. The bracket and trough are therefore REGIONS of the bar's own frame (trough in the replaced background's layer, bracket in BORDER above the game's fill and below its ARTWORK text), never a child frame under it.

| game art | where | kit piece |
|---|---|---|
| `minimal-scrollbar-track-middle` (+ `-track-top` / `-bottom` faded) | `MinimalScrollBar.Track` (8 px wide): the stats boxes, the reputation / skills / currency / statistics lists, the paper doll's title and equipment panes, the side panes' description | **T2**: `edge bars/trough_v` (the bar trough stood upright, `Tools/make_scroll_pieces.py`) on the whole Track, one level under it; the game shows / hides the bar and the track itself |
| `minimal-scrollbar-small-thumb-middle` (+ `-top` / `-bottom` faded; the `-over` / `-down` atlases the game swaps in are the same three regions) | `Track.Thumb`, an EventButton whose height follows the content | **H1**: `vstrip lists/scrollthumb` (cap_t / mid / cap_b cut from the painted thumb, normal = dark slab, hover = red slab, `make_scroll_pieces.py`) on the thumb's rect at 1.25 x its width, the state read from the button's `over` / `down` after `OnButtonStateChanged`; the gem caps shrink on a thumb shorter than both |
| `minimal-scrollbar-arrow-top` / `-bottom` (+ `-over` / `-down`) | `Back` / `Forward` stepper buttons, 17 x 11 | **S1**: `state buttons/arrow_up` / `arrow_down` at the kit's natural size (16 x 15) centred on the stepper's texture |
| `common-stat-bar-BG` | `ColoredProgressBarTemplate` (160 x 29): reputation and skill rows, the reputation detail's `StandingBar`, the skill detail's `RankBar` | **P1** at `heightScale` 0.85 (user, 2026-09-21: the borders 15 % smaller; the bracket centred on the bar, the fill fitted into its opening), and on the Reputation and Skills tabs (rows and both detail panes) the panel's `artScale` 0.85 on top (user, 2026-09-24: the border textures 15 % smaller again, in every Progress Bar Border look; the bracket ~0.72 of the bar's height, the fill in its smaller opening; a bar on another tab's pane keeps the rule's size): `bar bars/frame` — the hollow gem bracket fitted to the bar's height with `bars/trough` in its opening, as regions of the bar's frame: the trough in BACKGROUND, the bracket in BORDER above the game's `Fill` (tinted per standing) and below its `Text`. The fill and its `Mask` are moved onto the bracket's whole height (see the rule above); the fill's `SetAtlas` is post-hooked too, since the skill rows re-atlas it with the atlas size on every initialisation. `thicken` on the rule would make the bracket taller than the bar (tried at 50, reverted: the rows are 30 px apart) and `SetFillWidth` is post-hooked to scale the game's percent x width onto the opening's width; both are put back when the skin is off. This is the one place the game's fill geometry is touched: the opening is where the replaced background's bar was. |

## The professions window (Modules/ProfessionsPanel.lua)

Book page (user's picks, 2026-09-21: `kit_raw/card_catalog.png` A / F crop 1 / K1). The frame, portrait ring, title, close and the seven side tabs are the table's existing rows (`SidePanelTabButtonMixin:SetChecked` shows `SelectedTexture`: that is the tabs' checked state).

| game art | where | kit piece |
|---|---|---|
| `Profession-Background-Overview` (`ProfessionsFrame.Bg`) | the book page's backdrop behind the cards | `picture backdrops/page_stone` — the user's grey cracked-stone page with gothic pilasters at its sides (sheet c71f07ff, painted at the page's 1.17 aspect, stored at 1024 px wide), level 0. Tried and rejected before it: the kit's soft stone, `tiles/crackle`, a plain grey. |
| `Profession-overview-Card` (a primary card with no profession in it) | the two primary profession cards, 664 x 142 | **A**: `frame` — single rail 1.6 with the stone body, one level under the card |
| `Profession-overview-Card-Alchemy` … `-Blacksmithing`, `-Enchanting`, `-Engineering`, `-Herbalism`, `-Leatherworking`, `-Mining`, `-Skinning`, `-Tailoring` (the game re-atlases the card's `Background` per profession in `FormatProfession`) | a primary card with that profession | `picture cards/<profession>` (the user's banner sheets, 2026-09-21: the still-life at the right on stone; `Tools/cut_cards.py`), shown WHOLE at the card's height against its right edge (`fit = "right"`: the card is wider than the banner, so a crop would cut the still-life — user, 2026-09-21), the banner's own left stone columns mirrored across the rest of the card, the single rail over it. The panel keeps one replacement per atlas a card has shown and shows the one for its current atlas (`RefreshCard` after `FormatProfession`). |
| `Profession-overview-card-generic-Cooking` / `-Fishing` / `-FirstAid` | the three secondary cards, 225 x 275 | **F, crop 1**: `picture backdrops/profession_<name>` cropped to the card's aspect from the BOTTOM of the panel (the objects), the `_grey` twin while the card's `missingHeader` shows (not learned), the single-rail edges over it (`frame`); re-picked after the game's `FormatProfession` |
| `Profession-square-frame` (`IconTextureOverlay`, 48 x 48 over the 40 px icon) | the profession spell buttons on every card | `slot buttons/slot` on the overlay's rect, OVER the icon as the game's frame is |
| `Profession-ProgressBar-BG` (+ `Profession-ProgressBar-frame` faded) | the cards' rank bars (`ProfessionsRankBarTemplate`: full-width flipbook `Fill` revealed by the `Mask`'s width, the `Flare` at its end, all ARTWORK 1-3) | **P1**: `bar bars/frame` with the bracket's caps in ARTWORK 4 and its middle in ARTWORK 3 (both above the fill's ARTWORK 2; a strip's middle sits one sublevel under its caps) and the trough in BACKGROUND; the fill on the bracket's whole height, the mask's width post-hooked from ratio x bar width to ratio x opening width, the mask's HEIGHT untouched (resizing this mask blanks the fill in this client; its 18 px band sits centred in the bracket, the rails cover its edges); the Flare stays the game's |
| `Profession-button-red-crossmark` | the unlearn button | left as the game's (a glyph) |
| the portrait (`PortraitContainer.portrait`, set by `SetPortraitToAsset`: the professions side-tab icon on the book page, the profession's spell icon on a crafting tab) | the ring at the top-left | the user's round icons (sheets 4ea91585 / 4f78b4a9, `Tools/cut_icons.py`, 192 px cut and clipped to the circle, stored at 96 px for the 62 px portrait): `icons/professions` (crossed pick and hammer) on the book page, `icons/profession_<name>` on each tab, chosen by the profession's name; the game's last asset is put back on disable |

The tall colour panels `backdrops/profession_<profession>` (the 3 x 3 sheet) are cut and in the kit, not mapped yet: candidates for the crafting page's schematic backdrop.

Crafting page (user's picks, 2026-09-21: `kit_raw/controls_catalog.png` S1 D1 B1 N1 R1 O1 K2 L1 T1; the `/profdump` of the page, 135 regions, is the inventory)

| game art | where | kit piece |
|---|---|---|
| `Profession-Background-Template2` (the page's unnamed BACKGROUND texture) | the crafting page's backdrop | `picture backdrops/page_stone` (the same page stone as the book's), one level under the page |
| `Professions-background-summarylist` (`RecipeList.Background`) | the recipe list box, 304 x 517 | **L1**: `frame` — single rail 1.6, stone body |
| `common-search-border-middle` (+ `-left` / `-right` faded) | the recipe search box (192 x 20) and the quantity spinner's box (36 x 20; its second, file-based border set is faded too) | **S1 / N1**: `strip inputs/edit`, `focused` while the box has focus; a rect narrower than the two caps shows the middle alone (the spinner) |
| `common-dropdown-b-button` (`FilterDropdown.Background`) | the filter dropdown, 100 x 26 | **B6** (re-picked from the button catalogue, 2026-09-21): `frame` — single rail 1.6 with stone, one level under the button, its states a tint of the whole skin (hover 1.25, pressed 0.75, disabled 0.6) |
| `_128-RedButton-Center` / `-Center-Disabled` (+ `Left` / `Right` / the highlight faded) | Create and Create All, 80 / 104 x 28 | **B1**: `strip buttons/redbtn` normal / hover / pressed / disabled from the button, at 0.8 x the button's height (the 22 px of the spinner's arrows: level with them) with the gem caps reaching 0.35 of their width past the button's ends (`capOverhang`); the cap facing the count spinner is dropped (`dropCap`: Create All's right, Create's left) and closed with the plate's gemless END piece (`buttons/redbtn_end_l/r_<state>`, `Tools/make_plain_plate.py`); the buttons are re-anchored FLUSH to the spinner's - / + after the game's `SetControlAnchors`, one continuous bar (the user's mockup) (the user's layout; put back on disable), as the game's own Left / Right pieces sit outside its Center — at 28 px the two caps would otherwise cover the whole 80 px button |
| `UI-SpellbookIcon-PrevPage-Up` / `-NextPage-Up` (file textures; the key is passed by the panel) | the spinner's - / + buttons, 23 x 22 | **N1**: `state buttons/arrow_left` / `_right` at natural size |
| `Professions-Slot-Frame` (`IconBorder`, 48 x 48 over a 39 px icon; `Professions-Slot-bg` under the icon stays) | reagent slots (pooled by the schematic form: skinned once each after `SchematicForm:Init`) | **R1**: `slot buttons/slot` over the icon |
| `auctionhouse-itemicon-border-white` (`OutputIcon.IconBorder`, quality-coloured, + its highlight copy faded) | the output icon, 68 x 68 | **O2** (changed from O1 on sight): `slot buttons/roundslot` over the icon — the icon is round — tinted with the border's vertex colour (post-hook on `SetVertexColor`, re-applied after hover), shown / hidden with the border |
| `common-button-tertiary-square-normal` (`LinkButton.Background`) | the chat-link button, 23 x 23 | **K2**: `state buttons/cog` at natural size in BACKGROUND, the game's chain-link icon on top |
| `Professions_Recipe_Hover` (a HIGHLIGHT-layer texture the engine shows on mouse-over) / `Professions_Recipe_Active` (shown / hidden by the game) | recipe rows | `strip lists/plate` hover / selected, one level under the row (under its text); shown on the row's enter / leave, and after the game's Show / Hide of the selected overlay |
| `common-button-list-collapseExpand` (unnamed ARTWORK texture + additive HIGHLIGHT copy) | category headers (`ListHeaderVisualTemplate`) | the catplate row of the table |
| `Profession-background-card-<Profession>` (`SchematicForm.Background`, re-atlased in `ProfessionsCraftingPageMixin:Refresh`, hidden in the minimized view) | the schematic backdrop, 360 x 484 | **T1**: `picture backdrops/profession_<profession>` (the 3 x 3 colour sheet: the same 0.744 aspect) with the single rail on the same holder (`frame`), one level under the form — the form sits at the page's own level, so a deeper level fell under the page's backdrop (the video showed page stone where the panel should be); the form's `common-insideframe` texture is faded with it. One replacement per atlas seen, the current one shown. `-Cooking` / `-Fishing` / `-FirstAid` use `backdrops/schematic_<name>`: the user's tall strips (sheet 3d259005) cut at the schematic's aspect on the band with the most colour (the still-life), stored 1:1 like the primaries' panels. |
| `checkbox-minimal` | Track Recipe | the table's row |
| `Professions-skillbar-bg` (+ `-frame` faded) | the crafting page's rank bar | P1, as the book's bars (`Profession-ProgressBar-*`); the same `SkinRankBar` |
| `MinimalScrollBar` | the recipe list | T2 / H1 / S1, via `Kit:SkinScrollBarsIn` |
| left as the game's | the skill-up arrows, the favourite star, the chain-link icon, `Professions-Slot-bg` under a reagent's icon |

## Shared controls met in the legacy, quest log and guild windows (2026-09-21)

Helpers in `Modules/Kit.lua` (`Kit:SkinWindowShell`, `SkinSideTab`, `SkinSearchBox`, `SkinRedButton`,
`SkinCheckButton`, `SkinCollapseButton`, `SkinStatusBar`, `RimRect`, `FitPortrait`, `HookScrollBoxRows`,
`DumpWindow`) carry the code the first three panels had inline; the new panels are thin.
`Kit:RimRect` sizes a rim for an icon the game rings thinly (a masked round icon): the icon's edge runs under
the MIDDLE of the bezel (`into` 0.5), so a 67 px tree icon gets an 84 px rim, a 50 px challenge icon 63, a 64 px
reward icon 82 — the game's own ring sizes, give or take (user, 2026-09-21: the full-opening rims overlapped).

| game art | element | kit piece |
|---|---|---|
| `UI-Panel-Button-Up` (keyed by hand) | `UIPanelButtonTemplate` (Left / Middle / Right file pieces: Apply, Abandon, Share, Track, Back, Guild Control, ...) | B1: `strip buttons/redbtn` as a region of the button at 0.8 x its height, caps 0.35 past its ends — the 128-RedButton rule; via `Kit:SkinRedButton` |
| `UI-CheckBox-Up` (keyed by hand) | the classic check box (`UICheckButtonTemplate`) | the kit's check box, as `checkbox-minimal`; `Kit:SkinCheckButton` |
| `questlog-icon-ticksquare` | the quest log's tracking tick (a Frame: tick square, a CheckMark the game shows / hides, a hover copy) | the kit's check box, `checked` read from the CheckMark's visibility |
| `common-dropdown-textholder` (+ `common-dropdown-a-button` arrow faded) | a text dropdown (`WowStyle1DropdownTemplate`) | D1: `strip inputs/dropdown` on the button, hover from it |
| `ui-journeys-delve-arrow-small-left` / `-right` | a reward track's scroll arrows | `buttons/arrow_left` / `_right` natural |
| `128-redbutton-plus` / `-minus` | a card's expand glyph | `buttons/plus` / `minus` natural, one per atlas seen |
| `UI-Background-Rock` (keyed by hand) | `ButtonFrameTemplate`'s rock background, a column display's band | the page stone as a REGION of the frame (`picture`, `owner`) |
| `UI-Background-Marble` (keyed by hand) | the marble strip under a list's scroll bar | faded (the trough is the bar's) |

**Mechanics added:** the `picture` kind takes `owner = true`: the picture is a region of the replaced texture's
frame in that texture's layer / sublevel — a page backdrop under the page's own children whatever their levels,
with no holder and so no level tie (the legacy pages sit at level 100 with children at 800; the character /
professions holders at ±1 stay as they are). `Kit:SkinStatusBar` is P1 for a StatusBar whose bracket art is one
of its own textures: bracket and trough become regions of the bar on the background's rect, the StatusBar itself
is moved into the opening (its fill spans the bracket's height behind the rails), put back on disable.

## The legacy window (Modules/LegacyPanel.lua)

`LegacySystemFrame` (Blizzard_LegacySystem, on demand): the Reward Track, Challenges and Legacy Tree pages
(level 100 children of the window, their own children up to 800). The tree's nodes are talent buttons and stay
the game's, as the talents page does. User's picks (`kit_raw/legacy_catalog.png`, 2026-09-21): LC1 LR1 LD2 LT4 LS1.
`/legdump [frames|reps]`.

| game art | element | kit piece |
|---|---|---|
| `NineSlicePanelTemplate`, `TitleBar`, `RedButton-Exit`, `_UI-Frame-TopTileStreaks`, `UI-Frame-PortraitMetal-CornerTopLeft` | the window (`Kit:SkinWindowShell`) | the table's rows; the game's shield portrait (`Legacy-up-c60`, 45 x 62) fitted into the ring like the medallion, aspect kept (`Kit:FitPortrait`) |
| (agreed addition, user 2026-09-21) | the ring's opening around the shield | `Kit:RingDisc`: a disc in the palette's `innerPanel` (painted by its key with `Kit:Paint`, so a new palette paints it again; a caller may pass another palette key) masked round with the game's circle mask, in the PortraitContainer's BACKGROUND under the OVERLAY portrait, the class medallion's size (0.759 x the ring); shown / hidden with the ring |
| `common-sidetab` | the three side tabs | the table's row (`Kit:SkinSideTab`) |
| `Legacy-Rewards-Tracker-background`, `Legacy-Challenge-BG`, `Legacy-Tree-Frame-background` | the pages' backdrops | the page stone as a region of the page (`picture`, `owner`) |
| `Legacy-Tree-Frame-divider-Vertical` | the pane divider (12 x 503) on both pages | `edge window/single_l`, as the character window's divider |
| `Legacy-Progressbar-Frame` (+ `Legacy-Progressbar-BG` faded) | `LegacyProgressBarTemplate` StatusBars: the reward track's, the challenge points', a criteria row's | P1 via `Kit:SkinStatusBar`: caps ARTWORK 2, middle 1 over the fill (ARTWORK 0), the text (OVERLAY) over both |
| `common-dropdown-b-button`, `common-search-border-middle` | the challenge list's filter and search | B6 / S1 (the crafting page's rows) |
| `common-button-list-collapseExpand`, `Legacy-Challenge-Left-Sub-Tab`, `-selected` | the category list: a header's normal texture, a leaf's (re-atlased with the selection, one rep per atlas seen), the additive highlight faded | the category plate; `lists/plate` plain (hover from the button) / selected as regions of the button |
| the header's `CollapseButton.Icon` | +/- glyph | `Kit:SkinCollapseButton` (the plus / minus rule) |
| `Legacy-Challenge-Cards-Bar` | a criteria row's bar (180 x 30), shown by the game when no progress bar is | `lists/plate` plain as a region of the row, following the game's Show / Hide |
| `Legacy-Tree-Frame-icon-frame` | a challenge card's icon frame (the 50 px icon masked round by `UI-Frame-IconMask`) | O2: `roundslot` on a square rect whose opening is the icon (`Kit:RimRect`) |
| `Legacy-Tree-Frame-Points-Icon`, `UI-Legacy-Points-icon-c60`, `Legacy-Challenge-Cards-Date-BG`, `Legacy-Rewards-Tracker-Icon` | shields and the date plate | left as the game's (decorative pictures) |
| the Tracked check box | `AchievementCheckButtonBaseTemplate` | the kit's check box (`Kit:SkinCheckButton`, keyed from its normal texture, else `UI-CheckBox-Up`) |
| `Legacy-Rewards-Tracker-Icons-Frame` / `-Disable` | a reward card's icon border (80 on a 64 icon, re-atlased per `Refresh`) | R1: `slot` on a rect whose opening is the icon, one rep per atlas |
| `Legacy-Tree-Frame-Card-Ring`, `Legacy-Tree-Frame-Ring-big` | a tree card's ring (70 on a 67 masked icon), the selected tree's (130 on 110) | O2: `roundslot` on a rect whose opening is the icon |
| `Legacy-Tree-Frame-Card`, `-Card-Glow` | a tree selection card's picture and selection glow | **LT4**: faded — the rim only, lit (its hover look additive, `glow`) while the card is checked, refreshed on the game's `RefreshSelectionVisuals` |
| `Legacy-Tree-Frame-level-circle` | the spent-points circle under the big ring | **LS1**: `texture deco/gem_large` square on its rect as a region under the frame's text |
| `Legacy-Challenge-Cards` / `-Disable`, the tiled `-top` / `-vertical` / `-bottom` trio | a challenge card's body (collapsed picture, or the trio when expanded) | **LC1**: one `frame` (single rail + stone) on the card's rect, the trio faded with it; the game's `SelectedOverlay` stays |
| `Legacy-Challenge-Cards-Ribbon-Brown` / `-Blue` (+ `-Disable`) | the card's title ribbon (blue = account-wide), re-atlased on Saturate / Desaturate | **LC1**: `lists/header` as a region under the Label, one rep per atlas seen |
| `Legacy-Rewards-Tracker-Cards` / `-Green` / `-Disable` | a reward card's body, re-atlased per `Refresh` | **LR1**: one `frame` (single rail + stone) on the card's rect |
| `Legacy-Rewards-Tracker-Diamond` / `-Disable` | the card's level diamond | **LD2**: `texture deco/gem_large` square on its rect, the Level text over it; one rep per atlas |
| `Legacy-Tree-Frame-Points-Bar` | the "Available points" plate | `lists/header` |
| `UI-Panel-Button-Up` | Apply Changes | B1 (`Kit:SkinRedButton`) |
| `talents-button-reset`, `Legacy-Tree-Frame-reset-button` | Reset / Undo (`IconButtonTemplate`: an icon, no plate) | left as the game's |
| `MinimalScrollBar` | the category list, the detail pane | T2 / H1 / S1 |

## The quest log (Modules/QuestLogPanel.lua)

`QuestMapFrame`, the side panel of the world map window (`WorldMapFrame.BorderFrame`, a
`PortraitFrameTemplateMinimizable`); Camelot hides the Events and Map Legend tabs. The map canvas and its own
controls (nav bar, tracking and filter buttons, zoom) are the map's and untouched. Pending the user's picks
(`kit_raw/questlog_catalog.png`; QP2 parchment picked 2026-09-21; the user called the window done as it stands, so QS / QR / QC stay the game's unless asked) the story header's `StoryHeader-BG`,
the rewards box (`questlog-reward-*`) and the campaign headers stay the game's. `/qldump [frames|reps|log]`.

| game art | element | kit piece |
|---|---|---|
| the window rows | `WorldMapFrame.BorderFrame` (`Kit:SkinWindowShell`): outer rail, title, close, maximize / minimize, the ring on the book icon (fitted like the medallion) | the table's rows |
| (agreed addition, user 2026-09-21) `MapTitleBand` | the map window's title band (window top to the title container's bottom), bare once the title plate stands on the rail and the body is off for the canvas | `picture backdrops/page_stone` on a helper frame inside the outer rail, at the border frame's level (its buttons are above) |
| `common-sidetab` | the Quests tab (hidden in Camelot) | the table's row |
| `QuestLog-main-background` | the list's page (a region of `QuestScrollFrame`); also MelloUI's own Quests panel (`QuestListPanel`), filled to the outer rail's bevel | **QP2** (user, 2026-09-21): `picture backdrops/page_parchment` as a region — the parchment, as the spell book's page |
| `QuestDetailsBackgrounds` | a quest's details page | the same parchment, cropped from the top |
| `questlog-frame` (+ `questlog-frame-filigree`, `questlog-frame-gradient-bottom` faded) | `QuestLogBorderFrameTemplate` around the list and the details | `frame` edges only (single rail) |
| `QuestLog-frame-devider` | the separator, the story header's line | `window/divider` |
| `common-button-list-collapseExpand` + `CollapseButton.Icon` | a quest header (`QuestLogHeaderTemplate`), and the Quests panel's | **0.24.0** (the chat's look, the user's pick 2A / 2B): the plate, its highlight and the game's name faded, the chat's heading drawn over it: the name in the title face (MelloUI's own string over the game's, which its button re-fonts on hover), the palette's gold (the title ink on the parchment), a hairline under it; the plus / minus glyphs (the painted skin's). Since onelook D8 the core's (Modules/QuestPages.lua, `Kit:Fade`, on for every player), with no `Kit.Replacements` rule: `QuestHeadingChat` (a `fade`) has no user left (Kit.lua, for stage I). Was the category plate. |
| `questlog-quest-glow-yellow` | a quest title's highlight (shown on hover and on the called-out quest) | `lists/plate` hover as a region of the title, following the game's Show / Hide |
| `questlog-icon-ticksquare` (+ `questlog-icon-checkmark-yellow`, the hover copy faded) | the tracking tick box | the kit's check box, checked while the CheckMark is shown |
| `common-search-border-middle`, `questlog-icon-setting` | the search box, the settings button | S1; the `flat` cog (0.19.9: the NewUI2 cog plate in place of the game's gear; 0.19.1 left a bare plate) |
| `UI-Panel-Button-Up` | Back, Abandon, Share, Track | B1 |
| `QuestListFilter` / `-Selected` (keyed by hand) | The Quest List's switch on the quest log's count box (a `UIPanelButtonTemplate`; until 0.18.0 the side window's eight filter buttons) and the Auction House's category rows | **F7** (user, 2026-09-21; `kit_raw/filter_catalog.png`): `lists/plate` plain as a region of the button (hover from it); the selected plate on the Auction House's chosen category |
| `MinimalScrollBar` | the list and the details | T2 / H1 / S1 (the map canvas is skipped when walking) |
| `Waypoint-MapPin-Untracked` / `-Tracked` / `-Highlight` | the map's waypoint pin (`WaypointLocationPinTemplate`, pooled by the map; the Quests panel's row pin too) | **I6 / I7** (user, 2026-09-21; `kit_raw/pure_icons.png`): `inputs/slider_thumb_normal` untracked, `_hover` tracked and on hover — applied to the game's own texture after each `SetAtlas` (`SkinPinTexture`), the atlas put back on disable |
| `Interface/Common/Indicator-*` (Route's dots) | MelloUI's tracking route on the map and the minimap (`Modules/Route.lua`, STYLE) | **I2**: `deco/gem_small` for every style, the style's tint and alpha kept; the game's dots are the fallback without the kit |
| `QuestSharing-QuestLog-Button`, `questlog-storylineicon`, `TaskPOI-Icon`, the POI buttons | pictures | left as the game's |

## The guild and communities window (Modules/GuildPanel.lua)

`CommunitiesFrame` (Blizzard_Communities, on demand): a `ButtonFrameTemplateMinimizable` with the communities
list at the left, the chat / roster / guild benefits / guild info pages at the right, side tabs on the right edge.
Nearly all of its art is file textures (the `GuildFrame` and `bluemenu` sheets, cut by texcoords), which this
client reads back as numeric ids: every piece is keyed by hand from the templates. User's picks (`kit_raw/guild_catalog.png`, 2026-09-21): GC1 GH1 GP1. The Benefits tab (perks / rewards) is not shown in
this client. `/gdump [frames|reps]`.

| game art | element | kit piece |
|---|---|---|
| the window rows + `UI-Background-Rock` | the window (`Kit:SkinWindowShell` with `bg`): outer rail, page stone on the rock, streaks, title, close, maximize / minimize, the ring on the portrait (the avatar or the guild's three tabard textures, each fitted like the medallion) | the table's rows |
| `InsetFrameTemplate` (the frame's `Inset`) | the inset | `common-insideframe`: the single rail, one level UNDER the window (its `useParentLevel` children sit at the window's level) |
| `SpellBook-SkillLineTab` (keyed by hand) | the side tabs (`RightSideTabTemplate`, 32 px) | `common-sidetab`: the gold rim, the icon fitted, glow while checked |
| `bluemenu-main` (the list's `Bg`, filigrees) → `CommunitiesListBody`; the gold border + `InsetFrame` → `CommunitiesListBox` | the communities list's box | L1 in two parts: the stone body (`tile window/single_body`, `owner`) as a region of the list under its rows; the single rail on the `InsetFrame` rect at that frame's own level (200), OVER the rows |
| `bluemenu-main` (an entry's `Background`) → `CommunitiesListEntry`; `-selected` (its `Selection`) faded | a communities list entry (68 px tall) | R3 (user, 2026-09-21): the single-rail card with stone, its iron lit gold while the game shows the Selection, hover from the button |
| `communities-ring-gold` | an entry's icon ring | O2: `roundslot` on a rect whose opening is the icon, following the game |
| `common-dropdown-textholder` | the list, stream, member list and add-to-chat dropdowns | D1 |
| `InsetFrameTemplate` | the member list's and the chat's insets | `common-insideframe` at the inset's own level (100), over the rows (user, 2026-09-21: the border was behind the bars) |
| `GuildFrame` sheet (a member row's normal texture), `UI-FriendsFrame-HighlightBar` | a roster row | `lists/plate` plain as a region of the row, hover from it; the highlight faded |
| `CollapsibleHeader` Left / Middle / Right, `Char-Stat-Plus` / `-Minus` | a roster profession header and its glyphs | the category plate; the plus / minus plates following the game's two icons |
| `UI-CheckBox-Up` | Show Offline | the kit's check box |
| `UI-Background-Rock`, `_UI-Frame-TopTileStreaks` | the column display's band | the page stone as a region; the streaks faded |
| `UI-ChatInputBorder-Mid2` (+ Left / Right) | the guild chat's input line | S1's middle only (`capless`: no search glass, it is a chat line), focused while typing |
| `UI-Panel-Button-Up` | Invite, Guild Log, Settings, Guild Control, Recruitment, Jump to Unread | B1 |
| `GuildFrame` sheet → `GuildFrame-Bar` (BG; Left / Middle / Right / Shadow faded) | the guild reputation bar (`CommunitiesGuildProgressBarTemplate`, a `Progress` texture the game widens to value x (width - 4)) | P1: the bracket on the BG's rect, the fill moved into the opening, its width re-scaled onto the opening's width on the game's `SetWidth` |
| `UI-Frame-Inner*` loose pieces → `UI-Frame-InnerBorderPiece` | the roster column band's and the info page's two columns' inset borders (separate textures) | faded — the member list's rail and the pane divider stand in |
| the info page's `InsetBorderRight` | the line between the Info and News columns | `common-framedivider`: the single rail edge (the pane divider) |
| `GuildFrame` sheet pieces → `GuildFrame-Sheet` | the info and news columns' sheet backgrounds | faded, the page stone shows |
| `UI-ClassTrainer-HorizontalBar` | the info page's bars over its headers | faded (a divider's gems on top of the header plate's read as clutter); the header plate alone marks the section |
| `UIDropDownMenu` (Left / Middle / Right file art, keyed by hand) | the preferred play settings' two old-style dropdowns | D1 fitted to the 24 px box in the middle of the 64 px art, the arrow button faded |
| `GuildFrame` headers (`Header1..3`, News `Header`) → `GuildFrame-Header` | the guild info / news page headers | **GH1** (user, 2026-09-21; `kit_raw/guild_catalog.png`): `lists/header` as a region under the text |
| `WhoFrame-ColumnTabs` (Left / Middle / Right, keyed by hand) → `ColumnDisplayButton` | the roster's column header buttons, re-laid by the game's `LayoutColumns` | **GC1**: `lists/header` per column, cap-less on all (the one wide column's gem sat under its text), hover from the button |
| the news rows' `UI-FriendsFrame-HighlightBar-Blue` → `GuildNewsRow` | a guild news row | **GP1**: `lists/plate` plain under the row, hover from it; the blue highlight faded |
| `UI-Background-Marble` | the strip under the roster's scroll bar | faded |
| `MinimalScrollBar` | every list | T2 / H1 / S1 |

## The group finder (Modules/GroupFinderPanel.lua) and the collections (Modules/CollectionsPanel.lua)

First pass (2026-09-21). This client's group finder is the VANILLA-STYLE one (`LFGParentFrame`,
Blizzard_GroupFinder_VanillaStyle): the Listing, Browse and Who pages on side tabs, each page its own
`PortraitFrameTemplateNoCloseButton`, the eye portrait the parent's (one ring per page, on the eye). The
collections (`CollectionsJournal`, Blizzard_Collections) shows the Appearances tab in this client. Both lean on
`Kit:SweepControls`, which finds every common control under the window by what it IS and gives it its fixed
look: scroll bars, search boxes (S1), PanelTab tabs (T1, `Kit:SkinPanelTab`), red buttons (B1), check boxes,
text dropdowns (D1), filter dropdowns (B6), insets (`Kit:SkinInset`: the single rail, edges only, at the inset's
own level over the rows; only the inset's ART is faded, never the frame — an inset may hold content). The
collections window's body is OFF (its holder sat over the wardrobe's slot buttons): the rock is the page stone
as a region under everything. The dumps: `/gfdump`, `/coldump`.

| game art | element | kit piece |
|---|---|---|
| the window rows, `common-sidetab` | the pages' shells, the side tabs | the table's rows |
| `UI-LFG-BlueBG` (keyed by hand) | the listing's role band | faded (the window's one page picture runs under it); only the inside of the inset rail is the darker stone |
| `groupfinder-background-page` (the browse page's `BackgroundArt`) | the browse page's page-level painting over its inset | faded (the window's page stone is under it; the inset's darker stone shows) |
| `groupfinder-background` (the insets' CustomBG); `common-insideframe` → `WhoListBody` | the listing's category area, the browse list's inset, the who list's box | the darker list-box stone (`tile window/single_body`) as a region under the rows (user, 2026-09-21) |
| `UI-CheckBox-Up` | the role buttons' and activity rows' check boxes | the kit's check box (the role pictures stay) |
| `UI-MinusButton-UP` / `UI-PlusButton-UP` (read from the game's `SetNormalTexture`) | an activity row's expand glyph | the minus / plus plates, one per glyph |
| `OptionsIcon-Brown` → `common-dropdown-a-button`, `UI-SquareButton-Up` (keyed by hand), `common-button-tertiary-square-normal` | the option cogs, the browse refresh, the who search | K2: the cog plate under the game's icon |
| `shop-list-rule` | the activity list's rule | `window/divider` |
| `LFGBrowse-Result` (a colour texture, keyed by hand), `groupfinder-highlightbar-yellow`, `-blue` | a browse result row (50 px tall), its selection and hover bars | **R3** (user, 2026-09-21; `kit_raw/tallrow_catalog.png`): a `frame` — single rail + stone under the row, its iron lit gold (`checkedTint`) while the game shows the Selected bar, brighter on hover; the bars faded. THE look for any tall list row |
| `LFGBrowse-Grouping` | a grouping header (short) | `lists/catplate` closed |
| `QuestLog-icon-Expand` / `-shrink` | a grouping header's glyphs | plus / minus plates following the game |
| `common-button-list-large` / `-selected` / `-hover` | a who list row (58 px tall) | R3, as the browse rows |
| `groupfinder-Stat-StoneBG`, `glues-characterSelect-searchbar` | the who list's header band, its search box's own backdrop | `tiles/stone` as a region; faded (S1 stands in) |
| `groupfinder-button-cover` (+ `groupfinder-button-*` paintings, `PvPMegaQueue` selection kept) | the four painted category buttons (Dungeons / Quests & Zones / Battlegrounds / Custom) | the single rail, edges only, at the button's level over the painting (user, 2026-09-21); the painting, selection and hover stay the game's |
| `UI-Background-Rock` (CollectionsJournalBg) | the collections window's rock | the page stone as a region |
| `collections-background-tile`; `-shadow-large` / `-small`, `-corner` faded | an icon grid's backdrop (the wardrobe's items, toys, heirlooms) | the page stone as a region under the slots; the shadowed edges faded |
| `PetList-ButtonBackground`, `PetList-ButtonSelect`, `WhiteIconFrame` (keyed by hand) | a mount list row | `lists/plate` plain (hover) / selected (following the game); the square rim on the icon |
| pending the dump | the wardrobe's slot cells and models, the pet list, toy / heirloom slots | — |

## The HUD: unit frames (Modules/UnitFramePanel.lua, 2026-09-21)

The player, target, focus, target-of-target and pet frames (this client: the Dragonflight layout with
Camelot overrides — the level circle and the PvP badge are separate regions, `UI-HUD-UnitFrame-SmallCircle`).
User's picks from `kit_raw/unitframe_catalog.png` (`UITest/tools/unitframe_catalog.py`): **B3 R1 L1 N3**.
`/ufdump [player|target|focus|pet|tot|party] [frames|reps]` (reps also prints the portrait, mask, bars and
ring cover with their levels). Covers the Dark Mode group `unitframes` while on.

**2026-12-06:** the rows `UnitFramePortraitRing`, `UnitFrameBar` / `UnitFrameBarMirrored` and the tuck below describe
the look from before the Frame Sets. Its code went with 2.1.116's clean-up and these keys (with `UnitFrameHealthBar` /
`UnitFrameHealthBarMirrored`) are out of `Kit.Replacements`: the Frame Sets draw the frame as one picture
(`KitSets.lua`). The party's ring key `UnitFramePortraitRingParty` stays (the ready check's).

| game art | where | kit piece |
|---|---|---|
| `UI-HUD-UnitFrame-Player-PortraitOn` / `-Target-PortraitOn` / `-TargetofTarget-PortraitOn` (`FrameTexture`, `PetFrameTexture`; the vehicle / class-resource / rare / minus variants are the same region re-atlased) | the frame's ONE picture: ring, name band, both bar rims | faded; the pieces below stand on the frame's own sub-rects, as regions in this picture's layer or of the bars |
| the same region, `UnitFramePortraitRing` (keyed by hand) | the portrait (60 / 58 / 37 px) | **R1**: `window/portrait_ring` (or the Portrait Ring's ring style: `rings/r1`, `r3`, 0.19.8; `r5` the winged border, 0.19.9) with its OPENING on the portrait's rect (`opening = true`), a region in the picture's layer (BACKGROUND 2 under the bars). The portrait (and a mask with its own anchors, the player's) fitted to the medallion size, 0.759 × ring (rule 2b), re-fitted on every portrait update; Class Icons puts the plain medallion inside a kit ring (`melloKitRing`). The elite / rare / boss rings (`-Boss-Gold`, `-Silver-Winged` …) faded; the kit ring wears the unit's metal instead (the marks, below: 0.15.0; the old gold / silver tint went) |
| the same region, `UnitFrameBar` / `UnitFrameBarMirrored` | the health bar (124 × 20 / 126 × 20 / 70 × 10) and the power bar (124 × 10 / 134 × 10 / 74 × 7), the bracket on the BAR's own rect | **B3**: the P1 `bars/frame` bracket as regions of the bar, one layer above its fill (the health fills draw at BACKGROUND → BORDER; the power bars have no drawLayer → ARTWORK → OVERLAY 0, under the OVERLAY 1 text), the trough one layer below; ring side capless (`dropCap`), the far gem cap grown OUTWARD past the rect (`capOut`) so the fill keeps its width. Bar Textures drops its shaped mask on a bracketed bar (`melloKitBracket`, `M:RefreshMask`) |
| the bars' ring-side end (their own anchors) | the game runs the bars into the ring's opening (the target's power bar 8 px past its health bar: the DF art tucked them under its ring) | TUCKED (user, 2026-09-21): each bar's ring-side edge re-anchored to the ring's round BODY (KitLayout `radius`, measured off the compass gems) at the bar's height, 2 px under it — a clean butt joint on the curve, the fill readable to its end (a deeper tuck hid the last per cent of health); far edge and height kept, relative to the frame the game anchors it to; put back on disable. Re-applied on `CheckClassification`, the player's art swaps, frame show |
| `UI-HUD-UnitFrame-SmallCircle` (`LevelBackgroundCircle`, 39 px) | the level badge's circle | **L1**: `buttons/orb` square on the circle's rect as a region under the frame's own level text, following the game's show / hide, with the nameplates' dark disc (`Kit:OrbDisc`, 2026-10-03: user, "circle with a black background"), the level number lifted to OVERLAY 7 over it (the circle and the number share OVERLAY) |
| `UI-HUD-UnitFrame-SmallCircle` as `PvpBackgroundCircle` (key `UnitFrame-PvpBackgroundCircle`) | the PvP badge's circle | faded, no orb (0.20.2, the user: "remove the circle border and background from the PVP icon, and just place the icon on the top side of the Level Border"); its faction icon (`PvpBackgroundIcon`) anchored on the level orb's top edge, OVERLAY 6 (UnitFramePanel `PvPOnLevel` / `PlacePvPIcons`) |
| `UI-HUD-UnitFrame-Target-PortraitOn-Type` (`ReputationColor`, 135 × 18) → faded | the target's reaction strip = the name band; the player's band is the same rect mirrored (a sizer, TOPLEFT +75 for the target's TOPRIGHT −75) | the name centred on the band's rect (width = the band's, justify CENTER; the Unit Frames tweak leaves names alone while covered). **N3 retired 2026-10-03** (user: longer names did not fit the `tabs/top` title plate): no plate; the nameplates' soft name shade (`MelloUI.Shade` band on the name's measure, BACKGROUND −8 of the container, under the ring and the bars) behind every unit frame's name — player, target, focus, their targets, pet, party members |
| `-InCombat` flashes, `-Status` rings, `-CornerEmbellishment`, `-Vehicle`, `-ClassResource` | combat / threat flash, rest-status ring, the corner flourish, the art variants | faded (decoration) |
| left as the game's | the portrait render / medallion, level and name text, the rest zzz, leader / guide / role / PvP / raid-target / quest / boss icons, the auras, the heal-prediction and absorb fills (still masked to the DF shape), the class resource bars, the ToT / pet name (their art has no band to replace) | — |

Party frames (`PartyFrame`'s pooled `PartyMemberFrameTemplate` 120 × 53 and each member's pet frame, in the
same module, 2026-09-21 — the same picks, no catalogue; covers `partyframes`):

| game art | where | kit piece |
|---|---|---|
| `UI-HUD-UnitFrame-Party-PortraitOn` (`Texture`, ARTWORK 0 of the member frame; the pet's lowercase twin at half scale), `-Vehicle`, `-InCombat`, `-Status` | the member's picture and its variants | faded |
| the same region, `UnitFramePortraitRingParty` | the 37 px portrait (pet: 18) | R1 as above, but at BACKGROUND 2 (`layer` / `sublevel` on an owner-mode texture rule): the party picture is drawn ABOVE its portrait with the name after it in ARTWORK, so the ring must sit under the name |
| the bars (70 × 10 health at BACKGROUND, 74 × 7 power at ARTWORK; the pet's 71 × 10 at half scale) | | B3 brackets, tucked, ring cover — as the player's |
| the name (`Name`, 57 × 12 at TOPLEFT 46, −6) | the party art's name band | the name centred on a sizer over the health bar on the name's line (the player band's height scaled by the portraits' ratio (37 / 60) × 1.2); re-laid on `UpdateNameTextAnchors` / `UpdateArt`; the soft name shade behind it (the N3 plate retired 2026-10-03) |
| `PartyFrame.Background` (Edit Mode's optional backdrop, `BackdropTemplate` pieces `Center` / edges / corners faded) → `PartyFrameBackground` | the party backdrop | L1: the single rail with the stone body, as its child (follows the opacity slider) |
| left as the game's | leader / guide / role / PvP / disconnect / not-present icons, ready check, auras, the pet's name | — |

The member frames are released and re-acquired from the pool on every `PartyFrame` show
(`InitializePartyMemberFrames`): the skin runs from that post-hook and marks each frame once.

Agreed addition for the HUD (a stacking device, not a new element):

| key | where | kit piece |
|---|---|---|
| `RingCover` (`UnitFramePanel` `RingCover`) | the strip where the bars meet the ring: the bars' vertical span, from their ring-side edge to the ring's far edge | the ring's OWN pixels drawn once more (the same piece, cropped by `SetTexCoord` to that strip) on a holder one level above the bars, because the ring is a region under the bar frames and the user wants the border over the bars' ends (2026-09-21). Follows the ring's tint and the piece it wears (a mark's metal twin: the same crop in the twin's uv); re-laid with the bars; covers nothing else (badge, zzz, leader icons and raid marks lie outside the strip) |

### The Elite / Rare / Rare Elite / Boss marks (0.15.0; Modules/KitMarks.lua)

The user's approved sketch (2026-09-28, `MelloUI-BuildData/output/elite_sketch`): Elite gold with a crown, Rare
silver with a star, Rare Elite silver with a gold star, Boss red-bronze with a skull; no crest has wings (user,
2026-09-28: the rare elite's is sketch A's, the size of every other crest) (`Kit:MarkOf`:
`UnitClassification`, `worldboss`, an encounter's boss: `UnitIsBossMob` or a boss1-5 unit, re-marked on
`INSTANCE_ENCOUNTER_ENGAGE_UNIT`; a hidden level, -1, is no boss: the game hides it for any unit ten levels above
the player). The art is baked by `Tools/kit_marks.py` (run by `build_kit.py`) into the group `marks/`, its metals
and crests never recoloured by a palette (the metals mean what a unit is; a ring's compass gems are the plain
ring's, recoloured in each look as the plain ring's are: `kit_palette.py` `GEM_TWINS`): each marked piece has a METAL TWIN of the same canvas and geometry (`box`, `open`,
`radius` copied), so a mark is `Kit:WearMark(tex, piece, kind)` — a piece swapped on the texture already there,
nothing laid out again, its shade partner fitted to the twin by `Kit:Apply` (the twins share their plain piece's
shadow; the rings and crests have their own). Each place has its switch (`marks`, on, New in 0.15.0).

| place | game art under it | kit piece |
|---|---|---|
| unit frames (style B): the target's and focus's ring, their targets' rings | `UnitFramePortraitRing` (above) | `marks/ring_<kind>`: the ring in the metal (its compass gems the look's, as the plain ring's) with the crest on its top gem (a rare elite's ring wears its gold star) |
| unit frames: the target's and focus's level circle | `UI-HUD-UnitFrame-SmallCircle` (above) | `marks/orb_<gold / silver / boss>` |
| nameplates (style A): the bracket's left cap | `NamePlateHealthBarBG` (any Nameplate Border family) | `marks/cap_<family>_<metal>` |
| nameplates: the level circle | `ui-hud-nameplates-levelindicator` | `marks/orb_<metal>` |
| nameplates: every plate's level number (0.15.0); the unit frames' level number (2026-10-03) | the orb's inside | `marks/orb_disc` (`Kit:OrbDisc`, KitMarks.lua, one for both): a white disc inside the orb's ring, painted the palette's `innerPanel`, opaque (0.85 until 2026-10-03: the user, 100 %), a region of the number's frame one sublevel over the orb, under the number (lifted to the top of its layer where it shares the orb's: the unit frames'); shown while the orb shows; no shade of its own |

Agreed addition (the approved sketch): the nameplate CREST, `marks/crest_<kind>`, a region of the name's frame
made on a plate's first marked unit, before the name's first letter (on the name's measure, `Shade:Measure`, while
the name is centred on the bracket; else on the name's left edge), 0.7 of the bracket's height, shaded on Whole
plate like the plate's pieces. The game's own elite / rare icon (`ClassificationFrame.classificationIndicator`)
is faded while the crest shows (one mark a plate) and put back after, looked at again after each of the game's
`UpdateClassificationIndicator` (hooked on the plate's first crest: the game's handler may run after ours). The
target highlight's orange leaves a marked plate's metal left cap white.

## The HUD: cast bars (Modules/CastBarPanel.lua, 2026-09-21)

The player's cast bar (`PlayerCastingBarFrame`, standalone 208 × 11 and locked-to-frame 150 × 10 looks),
the overlay bar, the pet's, the target's and focus' spell bars (`TargetSpellBarTemplate` 150 × 10). User's
picks (`kit_raw/castbar_catalog.png`, `UITest/tools/castbar_catalog.py`): **C1 T1**. `/cbdump [player|pet|
target|focus|overlay] [frames|reps]`. Covers the Dark Mode group `castbar`.

| game art | where | kit piece |
|---|---|---|
| `ui-castingbar-frame` (`Border`) | the bar's rim | **C1**: `bars/castbar` (gem-cluster caps) as regions of the bar one layer above its fill (`Kit:BracketLayers`), the bar's own rect as its opening and the caps OUTSIDE it (`capOut`); the bar narrowed by the caps' arms after each of the game's `SetLook` (saved width put back on disable) so the whole reads the game's width; the spell icon moved out past the cap by the same arm |
| `ui-castingbar-background` (`Background`) | the trough art | faded; the bracket's trough |
| `ui-castingbar-textbox` (`TextBorder`, 208 × 23 from the bar's top to 12 px under it; shown by the standalone look only) | the spell name's box | **T1**: `lists/header` on the box's lower 12 px (a sizer from the bar's bottom to the box's bottom), following the game's show / hide |
| `ui-castingbar-full-glow-standard` (`Flash`, `ChargeFlash`), `castbar_shadow_embedded`, the glow / flake / wisp / sparkle / shine regions (`CastBarFX`, keyed by parentKey) | the effects | faded; their animation groups (`FlashLoopingAnim`, `StandardFinish`, `InterruptGlowAnim` …) stopped on `Play` — they drive alpha past the fade hook. The bar's own fade-out animations stay |
| left as the game's | the fill (Bar Textures drops its shaped mask on a bracketed bar), spark, icon, uninterruptible shield, texts, empower stage pips and tiers | — |

Under the target frame every rect reads SECRET, our own regions' included: those bars fit to the
template's sizes (`fitHeight` / `fitWidth` fallbacks, `KNOWN` in the panel), and strips never read their
own cap or middle sizes back (`strip.wl` / `wr`, `mid.kitTileW`).

## The HUD: compact raid frames and totems (Modules/RaidFramePanel.lua, 2026-09-21)

`CompactUnitFrameTemplate` (raid members, raid-style party members, pets / mini frames; 72 × 36 by default,
Edit Mode sizes them) and `CompactRaidGroupTemplate`'s border. User's picks (`kit_raw/raidframe_catalog.png`,
`UITest/tools/raidframe_catalog.py`): **F1 G1**. `/rfdump [frame name] [frames|reps]`. Covers `raidframes`.

| game art | where | kit piece |
|---|---|---|
| `raidframe-hp-bg-white` (`background`, the frame's dark backing; the health bar inset 1 px with its fill at BORDER) | a compact frame | **F1**: a `frame` in OWNER mode — the single rail at 0.8 × the window weight with the stone body, as REGIONS of the frame: stone at BACKGROUND 1 (above the faded backing), rails at ARTWORK −1 (above the BORDER fills, under the ARTWORK role / status icons and name, the OVERLAY target edge and the aggro glow). Set up from the game's `DefaultCompactUnitFrameSetup` / `DefaultCompactMiniFrameSetup` post-hooks |
| `options_frame_child` (`borderFrame.Background`) | a raid group's border (Edit Mode 'display border' with separate groups) | **G1**: the single rail 1.6, edges only, a child of the border frame (shows / hides with it); skinned from `CompactRaidGroup_UpdateBorder` |
| `UI-HUD-UnitFrame-TotemFrame` (`Border`, 30 px OVERLAY over the 22 px round icon) | a totem button | O2: `buttons/roundslot` square on the border's rect, a region in its layer; the pooled buttons skinned from `TotemFrame:Update` |
| left as the game's | fills (and their heal-prediction / absorb overlays), name, status text, role / ready-check / centre-status icons, the white selection edge, the red aggro glow, the dispel / buff / debuff icons, the manager side panel (its buttons are a later pass) | — |

Same-level frames share ONE layer order (the health bar, `useParentLevel`, draws its BORDER fill under the
frame's own ARTWORK name): a piece that must sit between a child bar's fill and the frame's icons is a REGION
of the frame in the layer between — `Kit:NineSlice` owner mode (`owner`, `bodyLayer` / `edgeLayer`).

## The HUD: action bars, micro menu, bag bar, status bars (Modules/ActionBarPanel.lua, 2026-09-21)

User's picks (`kit_raw/actionbar_catalog.png`, `UITest/tools/actionbar_catalog.py`): **X2 M1**, "no custom icons
on the micro bar"; the buttons are the rule book's R1. `/abdump [bar|micro|bags|xp] [frames|reps]` (the main
bar's prints the measured pitch, the xp one the fill's state). Covers `actionbars`, `micromenu`, `bagbar`,
`statusbars`. `Kit:SkinActionButton(button, replace, pitch)` does a button; the pieces sheet is
`kit_raw/hud_pieces.png` (`tools/hud_pieces_sheet.py`).

**With the Backdrop on Book (2.1.117, the default; `docs/plans/design-overhaul.md`, the action bars' entry):** the
parts are ChatGPT's own paintings, cut by `Tools/make_book_bar.py` into `MelloUI_Oldschool/Media/Bar` and laid by
`Modules/KitBookBar.lua` (`Kit.BookBar`). Nothing new is added: each stands where a mapped piece stood.

| What it stands in for | Where | The painting |
|---|---|---|
| the backdrop's rails, corners and stone (`KitBackdrop.lua`'s drawer, the holder's pools `brail` / `bcorner` / `binner` / `stone`) | the group's outline, as every Backdrop look | `Media/Bar/frame.tga`: a corner block whole on each outer corner, the rail's painted turn in each inner one, each side its own painted rail in whole rivet-to-rivet stretches; `Media/Bar/stone.tga` inside while the Backdrop Background is Stone |
| a bar button's rim (the slot rule of `Kit:ButtonRimRule()`, itself on the game's `NormalTexture`) | the rim's rect and layer, shown and hidden with it (`Kit:BookSlot`: `rim.libraryBorder` + `rim.standIn`, the rim at alpha 0) | `bslot_edge` / `_lit` / `_pressed` / `_checked` by the rim's states; `bslot_empty` under the icon while Button Background is Stone (the kit's slot stone at alpha 0 meanwhile); the icon in the edge's opening, its own dark border trimmed. `_pressed` is ChatGPT's pressed slot with its face (`bar_slot_pressed_face_take1`: the sheet's brass, the face a third darker); Action Buttons' Light While Pressed stands down on it (`Slot.paintsPress`) |
| the button's cooldown swipes (the template's `cooldown` and `lossOfControlCooldown`: a square 3 px inside the icon) | the icon's rect, out of a fight; the template's inset, solid swipe and colours back when the slot goes | `Media/Bar/swipe.tga` (the edge's opening as its alpha), the icon's part of it (`SetTexCoordRange`); the swipe's colour the template's, written again after the texture |
| the status bars' bracket and trough (`UI-HUD-ExperienceBar-Frame`, `-Background`) and the segment ticks (`-Divider`) | under the fill, on the trough's holder; its opening on the container's rect | `bxp_trough` in three (its pointed ends whole); the bracket, the kit's trough and the ticks hidden while it lies (`ApplyBookTroughs`) |
| the status bars' fill (the game's `UI-HUD-ExperienceBar-Fill-*` atlases; elsewhere the player's Bar Texture) | the bar's own fill, cut at its value by the bar | ChatGPT's neutral strip whole, `Media/Bar/fill.tga`, through `BarTextures:SetLookFill` (the Shared Bar Texture's place; a picture picked for these bars wins); the experience bar in the concept's purple, the other kinds in the game's colour raised by the strip's gain; no shape mask, no soft ends |
| the button's key, count and macro name (the template's font objects) | the same texts | the Design Standard's `ActionBarKeybind` / `ActionBarStackCount` / `ActionBarMacroName`, outlined (`TypeBookTexts`); the font objects again when the slots go |

| game art | where | kit piece |
|---|---|---|
| `UI-HUD-ActionBar-IconFrame` (`NormalTexture`; `-Down` pushed, `-Mouseover` highlight / checked) | every action-style button: `ActionButtonTemplate` and `SmallActionButtonTemplate` (main, multi bars, stance, pet, possess) and the Camelot square bag slots | **R1**: `buttons/slot` on the button at the NormalTexture's ARTWORK (sublevel 2: above the Flash, under the OVERLAY name, equipped border, highlights, and the level-500 keybind / count), sized to the bar's PITCH (`gemSpan` 97/135 × 92/130: the first button's size + `bar.buttonPadding`) so neighbours share a gem; the icon fitted into the opening with its rounded `IconMask` / `SquareMask` taken off; pushed / highlight / checked faded (the rim's states). Re-sized from the bar's `UpdateGridLayout` (`rep:SetPitch`) |
| `UI-HUD-ActionBar-IconFrame-Background` (`SlotBackground`), `ui-hud-actionbar-iconframe-slot` (`SlotArt`) | an empty slot | `tiles/stone` in the rim's opening at BACKGROUND −1 (under the icon), shown while the slot is EMPTY (the game hides the icon then — its own backing only shows on a bar whose art is hidden; on the main bar the faded frame art was the empty look); the ornament faded |
| `UI-HUD-ActionBar-IconFrame-Border` (`Border`) | the equipped-item border | faded; the rim tinted green while the game shows it |
| `UI-HUD-ActionBar-Frame` (`BorderArt` of the main bar, micro menu, bag bar), the main bar's pooled `-Divider-ThreeSlice-*` frames, `MicroMenu.BackgroundArt` | the bars' frame art | faded: it lies under the pitch-sized rims |
| `ui-hud-actionbar-gryphon-left` / `-right` (`EndCaps.LeftEndCap.Texture`, 154 × 95) | the main bar's end caps | **X2**: `deco/rail_cap_l` / `_r` at the gryphon's height on its inner bottom corner, on holders at the BACKGROUND strata (user: the caps behind ALL the bars and the status bars), following the caps' rects and `EndCaps`' show / hide |
| `ui-hud-actionbar-pageuparrow-up` / `-pagedownarrow-up` (+ down / mouseover / disabled) | the page arrows | `buttons/arrow_up` / `_down` at their size — and the whole `ActionBarPageNumber` faded with its mouse off by the module option "Hide Page Arrows" (user, 2026-09-21; on by default) |
| `bag-arrow` (`BagBarExpandToggle`'s normal art; its pushed / highlight faded) | the bag bar's fold arrow (Tweaks' Collapse Arrow shows it; this client hides it) | (0.19.1) the flat arrow (`flat`, `rotates`): the art points left unturned and the game turns it with `SetRotation`; the flat arrow follows a quarter turn at a time (`W.FlatDir`) |
| `UI-HUD-MicroMenu-ButtonBG-Up` / `-Down` (`Background` / `PushedBackground`) | a micro button's plate | the R1 slot rim, SQUARE at the bar's pitch (the spacing between neighbours, 27 px for 32 px buttons: the game's plates overlap) so neighbours share a gem, centred on the tall button (OVERLAY, over the glyph's edges), the game's glyph fitted into the rim's opening (its pushed / highlight / disabled states and the character portrait anchored to it, the fit redone after every state-atlas set), the stone tile (`tiles/stone`) in the opening under the glyph as an empty action slot has it (an agreed addition, user 2026-09-22: "a background to those icons"); the character button's portrait is its icon, fitted into the opening on the stone like the glyphs (user, 2026-09-22: "only the real icons", "but the custom borders", "square rim at the button's width"; M1's cog plates are gone) |
| `UI-HUD-ExperienceBar-Frame` (`BarFrameTexture`, 1192 × 17), `-Background` | a status bar container (XP / reputation / honour; two may stack) | P1: `bars/frame` bracket as the container's OVERLAY regions with the caps OUTSIDE the bar (`capOut`); the trough on a holder at the LOW strata one level under the fill's status bar (the fill is a LOW frame under the MEDIUM container: an opaque trough on the container hid it); Bar Textures drops its mask (`melloKitBracket`). The containers by name (the manager's `barContainers` is filled on this client too); re-fitted from `LayoutBars` / `UpdateBarsShown` |
| `UI-HUD-ExperienceBar-Divider` (pooled `StatusBarDividerTemplate` frames, 20 per bar) | the segment dividers | `bars/tick` at its size on each, re-skinned from `UpdateDividers` |
| left as the game's | icons, keybinds, counts, cooldowns, the auto-attack flash, spell-alert / proc glows, the new-action glow, the rested tick (`ExhaustionTick`) and rested fill, the bag bar's expand arrow and "bag open" highlight, the micro glyphs and the character portrait, `ExtraActionBar` / `ZoneAbilityFrame` | — |

## The backpack and bag windows (Modules/BackpackPanel.lua, 2026-09-21)

`ContainerFrameCombinedBags` and `ContainerFrame1..7` (`PortraitFrameFlatTemplate`). User's pick
(`kit_raw/bag_catalog.png`, `UITest/tools/bag_catalog.py`): **B2**. `/bagdump [1-7|combined] [frames|reps]`.
Covers `backpack`.

| game art | where | kit piece |
|---|---|---|
| the flat window: `NineSlice`, `Bg` (`FlatPanelBackgroundTemplate` pieces `uiframebackground-nineslice-*`), `PortraitContainer.portrait`, `TitleContainer`, `CloseButton` | the shell | `Kit:SkinWindowShell` with `bg`: outer rail, ONE page stone inside it (the picture holder honours `inset` now), the ring on the bag icon fitted to the medallion size on the dark disc (2b: a square item icon), the title plate on the rail (2c), the close button; the Bg pieces faded |
| `UI-Quickslot2` (the item button's `NormalTexture`), pushed / highlight | a bag slot (`ContainerFrameItemButtonTemplate`, pooled, re-laid by `UpdateItemLayout`) | R1 via `Kit:SkinActionButton` with `emptyStone`: the rim sized to the grid's pitch (from the first two buttons' positions), the icon filling it, stone in an empty slot's opening (there is no backing region: the stone replaces the NormalTexture's empty look), pushed / highlight faded |
| `WhiteIconFrame` (`IconBorder`, the quality border) | an item's quality | LEFT THE GAME'S, anchored to the icon so it sits inside the rim with it — the rim is NOT tinted by the quality (user, 2026-09-21; unlike the windows' O2 / R1 rule) |
| `UI-Bag-Components` (`ItemSlotBackground`, keyed `BagSlotBackground`), `UI-Bag-1Slot` | the combined bags' slot-cell picture, a one-slot bag's picture | faded |
| `common-coinbox-left / -center / -right` (`MoneyFrame.Border`) | the money strip | **B2**: `lists/header` on the border's rect; the money frame raised one level above the item buttons while on (the bottom row's pitch-sized rims reached over the coins), put back on disable |
| `BagSearchBoxTemplate` (`BagItemSearchBox`, re-parented among the bags) | the search box | S1 (`Kit:SkinSearchBox`) |
| `bags-button-autosort-up` (`BagItemAutoSortButton`) | the sort button | K2: the cog plate UNDER the game's round button (its glyph is its plate: kept, not faded) |
| (MelloUI's own, Modules/Discard.lua, 0.18.2) the Discard button, a child of the sort button left of it; the same button under the loot window's list | the bag and loot windows | the user's pick A of `discard_sketch`: K2 (the cog plate, the kit size fitted to the sort button's 28 width, its hover / press following the button) with the `bin` glyph in the palette's text; without the kit (areas `backpack` / `loot`) the game's round column plate `chatframe-button-up` with the glyph white (Look.ColumnButton). The search box is 30 shorter while it shows (the game's width kept from `SetSearchBoxPoint`) |
| left as the game's | icons, counts, cooldowns, the new-item / flash glows, junk coin, quest and upgrade marks, the search dimming, the filter icon, the free-slot count, the bag-icon dropdown, the bank | — |

**The Book's Backpack and character page** (MelloUI_Book: BookBag.lua dressing MelloUI's own bag window, BookCharacter.lua;
2.1.117, the user's pick C of the QG0 sheet, docs/plans/quality-glow.md): the quality border is NOT the game's there.
`WhiteIconFrame` (`IconBorder`) is set aside (alpha 0 while the Book's look dresses the slot, the game's show / hide
followed), and the character page's own quality strips and tinted `bags-glow-white` are gone: `Book.Quality`
(BookQuality.lua) lays ChatGPT's QG1 halo (light from behind the frame, under the slot buttons; its glow fitted to
the room beside a neighbour, two lit slots dark between; a side with no neighbour glows as made) and QG2's lit corners (on the corners' studs alone, the brass
between them plain) for uncommon and better; common, poor and empty keep the plain brass.

## The minimap cluster (Modules/MinimapPanel.lua, 2026-09-21)

This client (Blizzard_Minimap/Camelot/Skin.lua): a round frame `UI-HUD-Minimap-Frame` (215 × 226, `-Pointer` +
`-Circle` underlay when rotating) around the 198 px map, the zone band `BorderTop` (175 × 16) above it, the
tracking button on its left. User's picks (`kit_raw/minimap_catalog.png`, `UITest/tools/minimap_catalog.py`):
**R1 Z2**, the ring then "25 % smaller, the map untouched". `/mmdump [frames|reps]`. Covers `minimap`.

| game art | where | kit piece |
|---|---|---|
| `UI-HUD-Minimap-Frame` (`MinimapCompassTexture`, OVERLAY of `MinimapBackdrop`), `-Circle` underlay | the round frame | **R1 × 0.75**: `window/portrait_ring` sized from the map's opening (`opening = true`) × `openingScale` 0.75, its rim over the map's outer ~25 px, on a holder ONE LEVEL ABOVE the map (parent the cluster); the band, its text, the tracking button, the indicators and the calendar raised one level above the ring while on (game levels put back on disable). The compass letters go with the frame |
| `BorderTop` (a nine-slice of textures, keyed `MinimapZoneBand`) | the zone band | **Z2**: `tabs/top` title plate as the band's own regions (BACKGROUND, under the OVERLAY zone text of its sibling at the same level), standing on the ring's top rim |
| `ui-hud-minimap-button` (`Tracking.Background`) | the tracking button's round plate | `buttons/roundslot` on its rect, the game's glyph on it |
| `ui-hud-minimap-zoom-in` / `-out` (+ down / mouseover / disabled) | the zoom buttons (shown on hover) | `buttons/plus` / `buttons/minus` at their size |
| left as the game's | the map, the calendar, mail and crafting-order icons, the landing-page button, the day / night dial, the queue status, the addon compartment, MelloUI's Services bar and Route dots | — |

## The objective tracker (Modules/TrackerPanel.lua, 2026-09-21)

`ObjectiveTrackerFrame` and its modules. User's pick: **T2**; on sight: header texts centred, the toggles left of
the caps' gems, a backdrop with a border that follows Edit Mode's opacity and retracts when collapsed.
`/trdump [frames|reps]`. Covers `tracker`. Agreed addition (user, 2026-09-22): a black shade over the backdrop's
stone under the text, 60 % down the middle fading to nothing at both sides (two gradient halves on the backdrop's
holder at BACKGROUND 2, above the body, under the rails).

| game art | where | kit piece |
|---|---|---|
| `ui-questtracker-primary-objective-header` (`Header.Background`, 260 × 32) | the tracker's header band | **T2**: `tabs/top` title plate as the header's regions; the text centred on it; the minimize button moved left past the cap's gem (57 % of the title cap, measured) |
| `UI-QuestTracker-Secondary-Objective-Header` (a module's `Header.Background`, 260 × 26) | a module's header band | `lists/header`; text centred; the toggle left of the gem (23 % of the header cap) |
| `ui-questtrackerbutton-collapse-all` / `-expand-all` / `-secondary-collapse` / `-secondary-expand` | the collapse / expand toggles | `buttons/minus` / `buttons/plus`, switched with the atlas the game sets (`Kit:StateIconReps` on the normal texture's `SetAtlas`) |
| `ui-questtrackerbutton-filter` | the filter button | K2: the cog plate under the game's glyph |
| the container's `NineSlice` (`common-opacity-background`, Edit Mode's opacity box) → `ObjectiveTrackerBackground` | the tracker's backdrop | L1: `frame`, with a parchment sheet on its stone ending in the dry-brush edge (TrackerPanel, user 2026-09-23) (single rail + stone) on the NineSlice's rect as the TRACKER's child at its level, its alpha following the game's `SetBackgroundAlpha` (Edit Mode's opacity, 0 by default), retracting to the header while collapsed (`SetCollapsed`); the game's box pieces faded |
| `UI-Quickslot2` (a quest item button's NormalTexture, pooled right-edge frames) | quest items | R1 via `Kit:SkinActionButton` (no stone) |
| `UI-Character-Skills-BarBorder` (a progress bar's `BorderLeft` / `Mid` / `Right`, keyed on the middle) | a tracker progress bar | P1 as the bar's regions above its fill |
| left as the game's | block texts and their hover colour, POI buttons (the map's pin rules apply where the game re-atlases them), timers, the auto-quest pop-ups, the header shine / glow FX | — |

A module header's `AddAnim` fades its `Background` back in (an Alpha animation with `setToFinalAlpha`, run by the
client past the fade's `SetAlpha` hook): the game's band came back over the plate's middle (user, 2026-09-21). While
the kit is on, that Alpha animation is retargeted to 0 -> 0 and the band re-faded on `OnFinished`; the glow, shine and
button parts of the animation still play (`SilenceAddAnim` in TrackerPanel).

## The social window (Modules/SocialPanel.lua, 2026-09-21)

`FriendsFrame` (Camelot's own XML: Contacts with its Friends / Ignore / Recent Allies top tabs, the Raid pane from
the classic `Blizzard_RaidUI`, Quick Join). User's pick: **G3** (`kit_raw/social_catalog.png`); the tabs **TB6**
(`kit_raw/bottomtab_catalog.png`, chosen here and applied to every tabbed window). `/socdump [frames|reps]`. Covers
`social`.

| game art | where | kit piece |
|---|---|---|
| the flat window shell (`NineSlice`, `Bg`, `PortraitContainer`, `TitleContainer`, `CloseButton`) | the shell | `Kit:SkinWindowShell` with `UI-Background-Rock`: outer rail, one page stone, the ring on the dark disc with `FriendsFrameIcon` at the medallion size (2b, as every window's portrait: the 1.3 x of 2026-09-21 outgrew the ring — user, 2026-09-24; re-fitted on every `SetTexture`), the title plate on the rail, the close button |
| `Inset` (`InsetFrameTemplate`) | the list box | `Kit:SkinInset`: single rail (L1) |
| `FriendsFrameTab1..4` (`PanelTabButtonTemplate`) and the `FriendsTabHeader.TabSystem` tabs | bottom / top tabs | **TB6** via `Kit:SkinPanelTab` |
| `battlenet-friends-main` (the Battle.net tag band's first texture) | under the top tabs | `lists/header` as the band's regions |
| `UI-QuestLogTitleHighlight` file art (a friend / ignore / raid-info row's highlight, keyed `FriendsRowHighlight`) | list rows | `lists/plate` hover as the row's region, shown on hover only (the game's highlight draws itself on hover; a replacement region is shown by hand — `HoverPlate`) |
| `UI-Background-Rock` + arrows on a pending-invite header (keyed `FriendsPendingHeader`) | invite headers | `lists/catplate` closed, the game's arrows on it, the `Flash` faded |
| `UI-FriendsFrame-OnlineDivider` | the online / offline line | `window/divider` |
| `friendslist-invitebutton-default-normal` | the invite icon button on a row | K2: the cog plate under the game's glyph |
| `UI-RaidFrame-GroupOutline` (a raid group box's 162 x 80 outline picture) | the raid pane's eight group boxes | **G3**: `frame` at 0.8 (the raid frames' weight) with the stone body; the rows stay bare text |
| `WhoFrame-ColumnTabs` file pieces (`RaidInfoInstanceLabel` / `RaidInfoIDLabel`, keyed `ColumnDisplayButton`) | the raid info popup's column headers | GC1: `lists/header` |
| `UI-RaidInfo-Header` (`RaidInfoDetailHeader` / `Footer`) | the raid info popup's bands | faded (the dialog's own border stands) |
| red buttons, dropdowns, check boxes, scroll bars, edit boxes on the window, the raid pane and the raid info popup | controls | the fixed looks by `Kit:SweepControls` (again on every show: the tabs and pooled frames come and go with the window) |
| the ignore list window (`IgnoreListWindow`) | a second small window | the shell without a ring, its inset and rows the same |

The client's newer `SocialUIFrame` (`Blizzard_SocialUI`, 0.20.1): side tabs from `socialTabPool` (rebuilt on each
show), content frames (`FriendsList`, `RecentAlliesList`, `QuickJoinFrame`, `FriendRequestsList`,
`RecruitAFriendFrame`, `RaidFrame`) hung under the Battle.net bar. Same shell and rules as above, plus:

| game art | where | kit piece |
|---|---|---|
| the shell (`UI-Background-Rock`, wrapped outward) with `TopFade`, `BottomFade`, `BattleNetBar.Background` | the shell | `Kit:SkinWindowShell`; the fades faded |
| `battlenet-friends-main` on the Battle.net bar | the band | `lists/header` as a follower |
| the pooled side tabs | left side | `Kit:SkinSideTab` |
| `friends-card-default` / `-battleNet` / `-disabled` / `-quickJoin` | a friend card's background | `lists/plate` plain (`owner`, BACKGROUND 1); hover via `HoverPlate`, the selected card's `SetHighlightLocked` via `RowLocked` |
| `common-button-list-collapseExpand` header rows | a list's group headers | `lists/catplate` + the kit's collapse button |
| `perks-divider-short` | lines between list parts | `window/divider` (natural) |
| `SearchBoxNineSliceTemplate` (one `Background`) | the search field | `Kit:SkinSearchBox` |
| the content frames | the pages | kept `Kit.RAIL_GAP` inside the double rail (`Kit:RailEdges`, nudges `railsTL` / `railsBR`); the menu button cleared by `Kit:ClearRails` |

### The shared window shell in the Book look (2.1.117; MelloUI_Oldschool/Modules/KitBookWindow.lua)

A window on the Book list (`Kit:SkinWindowShell`'s `book`: the social window, the old friends window, the AddOn list)
wears ChatGPT's painting of the concept's window (Media/Window, cut by `Tools/make_book_window.py`;
docs/plans/window-shell.md) IN PLACE of the shell above, and its controls wear the painted pieces in place of the
kit's: `Kit:BookControl`, asked first by the kit's dressers (a control in no Book window keeps the rows above).

| game art | where | Book piece |
|---|---|---|
| `NineSlice`, `Bg`, `TopTileStreaks`, `TitleContainer`, the portrait, the close button's art | the window | `frame.tga` WHOLE on a frame of ours under the window, laid at one density (`BH.Sheet`'s `cols`): rails, brackets, straps, the banner, the ring and the seat, the stone; `window_emblem_<name>` in the ring; the game's title mirrored on the cloth (Design role `WindowTitle`, or the player's own Titles face); `window_close` (rest / lit / pressed) on the seat |
| `Left` / `Center` / `Right` (`128-RedButton`, `UI-Panel-Button`) + highlight art | a text button | `window_plate_dark_*` (rest / lit / pressed / off; three-slice), `window_plate_crimson_*` where `book.crimson` names the button, `window_plate_green_*` where `o.green` does (the Ready Check's Ready) |
| `common-searchbar-a` / `Left` / `Middle` / `Right` | a search box | `window_field` (three-slice), the game's glass kept |
| `common-dropdown-textholder` + `Arrow`, `common-dropdown-b-button` | a dropdown | `window_drop_rest` / `_lit` (three-slice, its arrow on the cap) |
| the check button's normal / checked / pushed / highlight / disabled art | a check box | `window_tick_*` / `window_ticked_*` (rest / lit; greyed when it cannot be used) |
| `common-sidetab` + `-selected` + `-hover` + the glow | a side tab | `window_tab_rest` / `_lit` (under the pointer), `window_tabsel_rest` (the gold face while selected), the game's icon kept |
| `common-button-tertiary-square-*` | the Battle.net menu button | `window_square_*`, the game's icon kept |
| `perks-divider-short`, `Options_HorizontalDivider` | a list's rule | `window_rule` (three-slice), shown with the game's line |
| `minimal-scrollbar-*` (track, thumb, the step buttons' art) | a scroll bar | `window_track`, `window_thumb_rest` / `_lit` / `_pressed` (three-slice down), `window_arrow_rest` / `_lit` / `_pressed` / `_off` (the lower one turned over) |
| a list row's highlight art | an AddOn list row | `window_light_hover` (the panel's own hover test), `window_light_selected` |
| the inset's `Bg` and `NineSlice` | the AddOn list's list | `list.tga` (the dark list panel, laid at one density on a frame of ours one level under the list: `BH.Sheet`'s `cols`) |

The small panels (sheet 4; each panel's own Book branch, its other looks unchanged; no close button on any of
them, and a kit skin never adds one, so they wear `frame_small_noseat.tga`, the small frame painted without the
seat, its cloth ending in a folded tail: Kit.BookWindow takes `<which>_noseat` for a window without a close button):

| game art | where | Book piece |
|---|---|---|
| `Border` (`DialogBorderTemplate` / nine-slice), the dialog's `Bg`, `AlertIcon` | the confirm dialog (`StaticPopup<n>`, DialogPanel.lua) | `dialog_l.tga` + `dialog_r.tga` (one painting cut at its medallion, the halves meeting in the dialog's middle), `window_emblem_alert` in the medallion, the medallion's lower edge `BW.MEDAL_IN` under the dialog's top; `card.tga` (the parchment card) under the text and buttons, its text in dark ink; Yes / Okay on `window_plate_crimson_*`, the others on `window_plate_dark_*`. A game popup's question in the Design Standard's `DialogueText` (the player's own Interface text face at that size where they picked one), set as it shows and stepped down (16, 15, 14, then the game's own font object, put back by name) where what the game laid cannot hold it (`o.wear`, `o.fits`); its buttons' labels ours in `DialogueOption` on the plates (the game's faded: `o.label`); the plates up to 5 units past the button over and under it and 3 at its sides, only where the card has the room (`o.plateRoom`). Its second line (`SubText`) in `SecondaryText`; a wide text or the progress bar past the card: the card and painting wider and longer round them (`o.cover`, `BW.COVER_IN`); the progress bar itself the game's (kept, never faded); the gold / silver / copper boxes of a money input the Book's field; a money frame's numbers in the parchment's ink; the game's close button (`closeButton`) under `window_close` laid on it (no seat on this painting); the plain alert triangle (`showAlert`) faded under the medallion's "!", a gear or a custom icon kept. Never part of the popup's layout (our frames `ignoreInLayout`); a popup hung under another: its painting on our stack host (`BW.StackHost`), its medallion tucked under the popup above |
| `SocialToastTemplate`'s backdrop (`BACKDROP_TOAST_12_12`) | the world refresh notice (`ShardTransferImminentFrame`) and the play time alert (`TimeAlertFrame`): text-sized toasts (DialogPanel.lua, `toast = true`) | dressed round their TEXT, never the game's box: several lines on `dialog_l.tga` + `dialog_r.tga` with `window_emblem_alert` whole on the top rail and `card.tga` 9 / 10 round the text (a frame of ours `TOAST_PAD` round it; larger than the game's box where the text asks), the text in the parchment's dark ink; one line (the notice folded) on the feed's band (`Media/Moments/feed_band.tga`, whole, its solid part under the text) in the standard's OW ink. The minimize button and `BNToastFrame` keep the game's look |
| `StackSplitFrame`'s background picture(s) | Split Stack (StackSplitPanel.lua) | `frame_small_noseat.tga` (the window's painting at the small panels' density, the cloth over the box's top: `above`), "Split Stack" on the cloth (our own text, `o.titleText`: the box has no title string; the user's "Write the title"), `window_emblem_split` in the ring; `window_field` on a frame of ours under the amount; the two arrows `window_arrow_*` turned a quarter (kind "arrow"); Okay crimson, Cancel dark, their labels ours in `DialogueOption` (`o.label`) |
| `ReadyCheckListenerFrame`'s `NineSlice`, `Bg`, `TitleContainer.TitleText` | the ready check (ReadyPanel.lua) | `frame_small_noseat.tga`, the title on the cloth, the initiator's portrait IN the ring (`o.face`: where the game puts it, put back on disable); `card.tga` right of the ring under the message (dark ink) and the buttons; Not Ready crimson, Ready on `window_plate_green_*` (`o.green`; S5), their labels ours in `DialogueOption`; the message in `DialogueText` while it stays clear of the buttons (else the game's own face: `o.wear`, `o.fits`). The dungeon and battleground ready popups keep the kit's dress |
| `ColorPickerFrame`'s `Border`, `Header` (`LeftBG` / `CenterBG` / `RightBG`, its `Text` mirrored) | the colour picker (ColorPickerPanel.lua) | `frame_small_noseat.tga`, `window_emblem_wheel` in the ring (S4c), the title on the cloth; the hex box on `window_field`, each swatch on a `window_field` 3 units wider a side than the swatch; Okay crimson, Cancel dark, their labels ours in `DialogueOption`; the wheel, the value and opacity bars and their thumbs stay the game's |

### Trade, merchant, bank, guild bank and auction house in the Book look (2.1.117; each panel's Book block, MelloUI_Oldschool/Modules/KitBookGoods.lua)

Each window wears the shared shell above (`Kit.BookWindow`, `which = "standard"`) IN PLACE of the kit's dress, its
controls on `Kit:BookControl`'s pieces, and the goods' own pieces where the shell has none: `Kit.BookGoods` (Card,
Money, Ring, Divider, Glow, Tick; Media/Goods, cut by `Tools/make_book_goods.py`, `--check`; docs/plans/windows-sheet3.md).
The bottom tabs, the Auctions page's sub-tabs, the auction lists' column headers and the guild bank's tab icon picker
keep the kit's cards and plates (the shell has no bottom tab or header band yet).

| game art | where | Book piece |
|---|---|---|
| the frame art, the player's portrait | the trade window (TradePanel.lua) | the shell's frame, the player's portrait IN its ring (put back on disable); the other player's portrait in `goods_ring` where the game draws it (its metal corner faded); both names on the cloth beside their rings (strings of ours, the standard's `TradePlayerName`, smaller where a name is long: down to the size its first 12 letters fit at, never under half, then cut) |
| `TradeFrame`'s divider art | the trade window | `goods_divider` (standing, its middle repeated) with `goods_swap` in its middle |
| each row's `NameFrame` (`UI-QuestItemNameFrame`) and `SlotTexture`, the item button's art | the trade rows | `goods_card_rest` / `_lit` (from the slot to the row's end, lit under the pointer); the item button on `window_square_*` |
| the money boxes' art | the trade window | `goods_money` (the parchment plate), the other player's amounts in ink |
| `TradeHighlightPlayer*` / `TradeHighlightRecipient*` | a side that accepted | `goods_glow` (a nine round the side) + `goods_tick` at its top right, shown and hidden with the game's own frames (theirs faded) |
| Trade / Cancel | the trade window | `window_plate_green_*` / `window_plate_crimson_*` |
| `MerchantItem<n>`'s `NameFrame` (`UI-Merchant-LabelSlots`) and `SlotTexture`, the item buttons' art | the merchant (MerchantPanel.lua) | `goods_card_rest` / `_lit`; the item, buyback, repair-all, repair-one, guild repair and sell-junk buttons on `window_square_*` (the game's icons kept); the page arrows on `window_arrow_*` turned (the game's Prev / Next words faded: the concept has the arrows alone), "Page 1 of 2" in the standard's dark-stone `SecondaryText` ink; the filter on `window_drop_*`; the vendor's portrait in the ring, the vendor's name on the cloth; each name on ONE line at 0.215 of its card (the shell's compact item face, the player's pick), the price line's middle at 0.72 of the card (its faded name plate, which the game anchors the price to, moved; put back on disable) |
| the money and currency boxes, the list inset, the buyback wash (`BuybackBG`), the foot art (`MerchantFrameBottomLeftBorder`) | the merchant | `goods_money` under the money and the extra currencies (amounts in ink); the rest faded (the painting's stone) |
| `BankFrame`'s frame art, the banker's portrait, `BankPanel`'s `NineSlice` / `EdgeShadows`, each slot's background | the bank (BankPanel.lua) | the shell's frame, `window_emblem_bank` (the vault door) in the ring over the portrait (faded); every slot and bag slot on `window_square_*`; the page tabs on `window_tab_*`; Purchase / Withdraw / Deposit and MelloUI's Deposit / Take Out on `window_plate_dark_*`; the search on `window_field`; the divider on `window_rule`; the money bar's box on `goods_money` (amounts in ink); the sort button the game's |
| `GuildBankFrame`'s frame art (corners, rails, marble, black page, the tab name and limit bands), the tabard, the columns' backgrounds, the bank tabs' pictures | the guild bank (GuildBankPanel.lua) | the shell's frame; in the ring the guild's tabard (the game's `Emblem` drawn again from `GetGuildTabardFiles()`: background, border and emblem in the game's four mirrored quarters, its 80 x 60 box inside the ring's round, after the game's own `UpdateTabard`), `window_emblem_bank` (the vault door) only while the guild has no emblem; the game's portrait and tabard faded; the guild's name on the cloth; every slot on `window_square_*`; each bank tab's button on `window_tab_*` (the open one on `window_tabsel_*`: the shell reads the checked state, the game's checked light faded); Deposit / Withdraw / Purchase / Save and MelloUI's Deposit Items / Take Out Items on `window_plate_dark_*`; the search on `window_field`; the log's scroll bar on the shell's; `MoneyFrameBG` on `goods_money` (its lines in ink); the logs and the info on the painting's stone |
| `AuctionHouseFrame`'s `NineSlice`, `Bg`, `TopTileStreaks`, `TitleContainer`, the portrait | the auction house (AuctionHousePanel.lua) | the shell's frame, `window_emblem_auction` (the gavel) in the ring over the auctioneer (faded), the page's name on the cloth |
| each box's `Background` + `NineSlice` (categories, results, forms, your auctions and bids) | the auction house | `list.tga` (the shell's `inset`) |
| a list row's highlight, `SelectedHighlight`, a category's grey plate | the auction lists | `window_light_hover` / `_selected` (the shell's `light`: lit under the pointer and while the game shows the row selected); a row whose text the game draws in its `BACKGROUND` layer (your auctions' summary) keeps the game's own (the light would cover it) |
| the search and price boxes, the Filter / Duration dropdowns, Buyout Mode and the other check boxes, the scroll bars, the favourites / refresh buttons | the auction house | `window_field`, `window_drop_*`, `window_tick_*`, the shell's scroll bar, `window_square_*` |
| the text buttons (`Left` / `Middle` / `Right`) | the auction house | `window_plate_dark_*`; the buy pages' Buyout and Buy on `window_plate_crimson_*` |
| `MoneyFrameInset`'s `Bg` / `NineSlice`, `MoneyFrameBorder`'s gold edge | the auction house | `goods_money` on the money box, the amounts in ink; the item slots keep the game's round art |

## The chat windows (Modules/ChatPanel.lua, 2026-09-21)

`ChatFrame1..10` (`FloatingChatFrameTemplate`), their tabs, minimized tabs, edit boxes, side button frames and the
menu / channel / voice buttons. User's picks: **CH1 CT2** (`kit_raw/chat_catalog.png`); and **no chat fade**: the
tabs, the side button frame, the edit box (the game's inactive 0.35) and the minimized tabs are held at full alpha by
a `SetAlpha` post-hook while the module is on, the background held at the alpha slider's value (`chatFrame.oldAlpha`,
re-applied after `FCF_SetWindowAlpha`) instead of brightening under the mouse; the rail never follows an alpha.
`/chdump [n] [frames|reps]`. Covers `chat` (the `Chat` tweak module's art toggles act only while this is off).
The body is the stone tile at the slider's alpha (2026-09-21, after the round: "only a solid dark colour").

| game art | where | kit piece |
|---|---|---|
| `UI-ChatFrame-BorderCorner` / `-BorderTop` / `-BorderLeft` file pieces (the eight `<name>TopLeftTexture`... around `<name>Background`; keyed `ChatFrameBorder` on the top-left corner) | the window's border, the side button frame's | **CH1**: `frame` with no body, as REGIONS of the chat frame in the pieces' BORDER layer, `outset` 8 so the rail is centred on the Background's edge (the pieces reach 4 px past it) |
| `ChatFrameBackground` file art (`<name>Background`, the flat translucent black; keyed `ChatFrameBody`) | the window's body, the side button frame's | `tile window/single_body` as a region in its place (user, 2026-09-21: the dark cracked stone, not a flat colour), its alpha the slider's value (`chatFrame.oldAlpha`, re-read after every `SetAlpha` the game makes by name and after `FCF_SetWindowAlpha`) |
| `ChatFrameTab-BGLeft` / `-Mid` / `-Right` (`Left` / `Middle` / `Right`), `-Selected*` (`ActiveLeft`..., shown by `FCFTab_UpdateColors`), `-Highlight*`; the `-min` set on a minimized tab | the chat tabs | **CT2** = TB6 via the `uiframe-tab-left` / `uiframe-activetab-left` rules on a sizer 8 px under the tab's top (the art is bottom-anchored in the 32 px tab); the text held centred on the card (the game puts it 5 px under the tab's centre) |
| `UI-ChatInputBorder-Left2` / `-Mid2` / `-Right2` and the `-Focus-*` set | the edit box | S1 (`UI-ChatInputBorder-Mid2`) with `dropCap = "l"`: the plate's left cap carries the search glyph, so on a chat box it is dropped and the plate closes with `inputs/edit_end_l` (the right cap mirrored, made 2026-09-21); the focused look while typing; the game's own 15 px header inset then puts "Say:" and the text in the field |
| `UI-ChatIcon-Chat-Up` (menu), `-Minimize-Up`, `-Maximize-Up` (keyed `ChatIconButton`) | the icon buttons | K2: the cog plate at its natural size under the game's glyph (the minimize / maximize buttons; the menu's since 0.17.0: the row below) |
| `UI-ChatIcon-Chat-Up` (ChatFrameMenuButton), `chatframe-button-up` (ChatFrameChannelButton), `quickjoin-button-friendslist-up` (QuickJoinToastButton), keyed `ChatColumnButton` | the chat column's chat menu, Channels, Friends (0.17.0) | the user's pick C of `chat_menu_sketch`: the round rim (the Round Border) on a 22-unit rect centred in the column, the palette's inner-panel disc and the glyph (`chat`, `channels`, `friends`) in its opening, the whisper header's look; the game's art faded, the friends count raised over it; the voice buttons keep K2 |
| `chatframe-button-up` (the channel / voice buttons' own round plate, the glyph on their `Icon`) | the channel / voice buttons | K2: the cog on the plate's rect, the pushed / highlight art faded, the glyph kept |
| `minimal-scrollbar-arrow-returntobottom` | scroll-to-bottom | `buttons/arrow_down` on the button's rect (its new-message flash stays, an FX) |
| `MinimalScrollBar` | the scroll bar | T2 / H1 / S1 by the sweep (its mouse-away fade is the game's, left) |
| left as the game's | the resize grabber (`UI-ChatIM-SizeGrabber`), the dock's overflow arrow (`chat-tab-arrow`), the tabs' new-message glow / flash, the combat log's filter bar (`CombatLogQuickButtonFrame_Custom`), the social toast button | — |

## The damage meter (MelloUI_Oldschool/Modules/DamageMeterPanel.lua)

`DamageMeter` (Blizzard_DamageMeter, an Edit Mode system) and its session windows `DamageMeterSessionWindowN` with
their source / spell breakdown window, in the Book look below. `/dmdump [n] [frames|reps]`. Covers `damagemeter`.
The kit dress of 2026-09-21 (the user's pick D1 = P1, `kit_raw/dpsmeter_catalog.png`: L1 body, the header plate, P1
brackets on the entries, the class medallions, minus / plus, the cog plate, B6 on the session dropdown, the "not
active" line inked on the meter's parchment) was removed 2026-12-09 with its five mappings
(`ui-damagemeters-bar-shadowbg`, `ui-damagemeters-header-bar`, `damagemeters-background`,
`DamageMeterSourceBackground`, `DamageMeterSettingsIcon`): unreachable since the Book look (DamageMeterPanel.lua's
`SkinSession` builds the Book whenever `Kit.BookMeter` exists, and it exists whenever Oldschool's own Media loads).
The Book is dark only: the meter's Parchment is the Fight History's (Modules/MeterHistory.lua).

The hover effect (the resize grip and the scroll bar fading in) starts from each window's own `OnEnter`, which a cursor
landing on a row never fires (the rows take the mouse; the main window's poll only runs while a session timer is
live): every row's `OnEnter` hands it on to its window (`HandOnHover`).

### The damage meter in the Book look (2.1.117; DamageMeterPanel.lua's Book section, KitBookMeter.lua)

While Oldschool's paintings are there (`Kit.BookMeter`, Media/Meter cut by `Tools/make_book_meter.py` from ChatGPT's
MTR1-MTR3; docs/plans/hud-meter-threat.md) a session window wears the concept sheet 5's "Damage" panel IN PLACE of the
kit dress above, built at the window's first show, and its breakdown window (the game's `SourceWindow`) the same
painting from under its band. The session switch (a one-letter WowStyle2 button, 18 wide; 32 where a language's short
names take two letters) stands on the Book's coin, its letter on it; both scroll bars wear the Book's shared controls
(the window shell's `Kit.BookWindow.Host(win)`, `Kit:BookControl` "scroll", on and off with this dress); the type keeps
its painted icon (no box, as the concept); the breakdown's close button keeps the kit's dress, the open dropdown menus
the game's look.

| game art | where | Book piece |
|---|---|---|
| `ui-damagemeters-header-bar` (`Header`) + `damagemeters-background` (`MinimizeContainer.Background`) | the window | the painting WHOLE on a frame of ours under the window, laid at one density by `BH.Sheet`'s `cols` (its middle cut or turned over across, its body again down, its foot over the end): `frame.tga` (rails, caps, the band with its bracket and the settings seat, the band's line on the header's foot), `body.tga` under it (the stone inside the rails, its alpha the game's Background Transparency); the rails stand out past the window (`Kit.BookMeter.Out`); folded to its header: the band alone |
| `common-dropdown-bg` (the breakdown window's `Background`) | the breakdown window | the same painting from under its band (its first row the band's line, under the settings seat's ring: no band, no header) on a frame of ours under the window, in from its edges by `Kit.BookMeter.UnderIn` (a side where the meter window's painting ends, so the two meet; the line and the foot clear of the list); the body's stone at the meter window's Background Transparency |
| `ui-damagemeters-bar-shadowbg` + `-shadowedge` (an entry's `StatusBar.Background` / `BackgroundEdge`) | every row (the list, the pinned local player row, the breakdown's rows) | `meter_trough` (three-slice) on the shadow band's rect, under the fill |
| `UI-HUD-CoolDownManager-Bar` (the entry's `StatusBar` texture) | the rows' fill | `fill.tga` as the status bar's texture (the game's colour over its grey; the atlas handed back with the look) |
| the settings dropdown's `Icon` | the settings button | `meter_gear` (rest / lit / pressed) in the band's seat, its ring over the seat's own |
| `ui-questtrackerbutton-collapse-all` / `-expand-all` (+ pressed, highlight) | the minimize button | `meter_minus` / `meter_plus` (rest / lit / pressed) at the band's right end, before its bracket |
| the session dropdown's `Background` + hover `Arrow` | the session switch | the Book's coin, `round_plain_rest` / `_lit` / `_pressed` (Media/Hud, `Kit.BookHud.Round`), the minimize button's ring across (the switch's width less 6 where it is wider), the game's letter on it; not the shared dropdown plate, whose caps (9 + 23 units) are wider than the button; the meter's own `meter_plate_*` pieces stay cut but unused |
| `MinimalScrollBar` (`Track` Begin / Middle / End, its `Thumb`'s, `Back`, `Forward`) | the meter window's and the breakdown window's scroll bars | the Book's track, thumb (rest / lit / pressed) and arrows (the window shell's control "scroll"); the game's 0.3 alpha on the meter's bar carries them |
| the type dropdown's `Arrow` | the type's button | the type's icon (`meter_icon_damage`, `_healing`, `_absorbs`, `_interrupts`, `_dispels`, `_taken`, `_avoidable`, `_deaths`, `_enemy`; Enum.DamageMeterType), its name beside it up to the timer |

**MelloUI's own meter (Modules/Meter.lua, MeterBar.lua, MeterHistory.lua; 0.17.0)** replaces these windows while it
is on (the game's `damageMeterEnabled` off, its windows never shown), so this panel's dressing only matters with it
off. Its parts are agreed ADDITIONS, not replacements (the user, 2026-10-01, the sketches in
MelloUI-BuildData/output/meter_sketch): the three values lines (own frames: yours under the player frame's stack,
the party's on top of each party frame, the game's Show Party Pets giving them room), the race bar (its own mover
`meterbar`), the summary (a widget column row) and the Fight History window (Kit:OwnWindow, the meter's parchment
area). None of them writes a game region (CLAUDE.md hard rule 1, the cover rule). The header's small diamonds for the
game's windows (meter-and-gains.md section 3) are not done yet (low priority).

## The tooltips (MelloUI_Oldschool/Modules/TooltipPanel.lua; MelloUI's own tooltip, 2.1.116; redone 2.1.117)

Every GameTooltip that is not forbidden or embedded. Since 2.1.117 the panel is ChatGPT's own painting (the
user, 2026-12-07, of the concepts against the rebuilt art: "using the thing that he made for you"; built 2026-12-08,
docs/plans/design-overhaul.md "Tooltip built"): **B** the parchment with the Parchment background, **C** dark stone
without, each inside its twisted gilded rope with a knot a corner; no header plate, no banner, no gem. **Not a reskin
and no `Kit:Replace`:** a panel of MelloUI's own (a child frame of the tooltip, 20 levels over it, opaque), the game's
lines copied onto it after every show and data post-call, and once more on the next frame (the PrettyTooltip way).
The game's tooltip stays shown under it (addons keep writing to it); its box is made the panel's with SetPadding.
The art (`Media/Tooltip`, cut by `Tools/make_book_tooltip.py` from the masters `tooltip_panel_take1`,
`tooltip_panel_dark_take2`, `tooltip_parts_take1`, `tooltip_tab_dark_take2`; numbers `Media/TooltipBook.lua`) is laid
by the Book's painted-frame layer, `Kit.BookChat` (`Frame:Panel`): the SHEET (the painting inside its rope, one file
a look, cut in nine by the laying: its shaded edges as painted, its even middle alone growing) under the ROPE (four
knot blocks whole at the corners, each side's strip at the painted density only, back and forth turned over on a
long side; never stretched). The tooltip's box is the rope's outer outline. Nothing is cut by the client's slicing
(this client measures a tile otherwise than its box, 2026-12-05); the trough is laid as crops of its art side by
side. The layout is the whole-screen concept's tooltip, measured (`TooltipBook.lua`'s `layout`). Covers `tooltip`.

**The Design Standard's tooltip (2.1.117, docs/DESIGN-STANDARD.md 5 and F1.6; `MelloUI.Design`, Core/Design.lua):**
type, inks and spacing are asked of the standard, never typed here. A line's type is its role's (`FIT.RowRoles`,
`FIT.Dress`: ItemName, TooltipBody, TooltipStatLabel / Value, TooltipRequirement, TooltipRestriction, TooltipUseEffect,
TooltipHint, FlavourText in Alegreya italic); its colour is the game's meaning on the material, paper "LP" or stone "DS"
(`FIT.Tone`: a rarity, a class, a reaction, a Use line, an unmet requirement, flavour text; a name asks the rarity
and class rows first; the game's gold is the material's heading ink). The name stands as the game wrote it (no
capitals), in Noto Sans SemiBold 16 on both materials (ChatGPT's ruling, 2026-12-08: the concept's serif is
illustrative). There is NO rule under the header. A tooltip has ONE rule, ChatGPT's painted line for the material
(`FIT.Line`, the look's `rule` of parts.tga, 2.4 units deep, 16.5 from each side): before the flavour text, without
one before the first Equip / Use / Chance on hit line, never over the first line under the icon; a unit's before
the lines after its own; a group's gap (9) each side of it. The box (the concept's, measured): the text 20 from the
sides, the first line 16.5 under the top, the body 7 under the name, 15 under the last line; a line's box is as tall
as its size, its role's gap under it. The health bar's fill is ChatGPT's neutral strip (`fill.tga`) in the
standard's colour of what the unit is to the player (`Design:Fill("bars", ...)`), given times one over the strip's
mean grey with no channel past 1 (`FIT.BarColour`), in ChatGPT's trough. Without the standard's data (an older
MelloUI under a newer Oldschool) the concepts' inks and Noto Sans stand in (harness check X1).

| game part | while the panel shows | the panel's |
|---|---|---|
| `NineSlice` (the box) | alpha 0 | ChatGPT's painted panel (BACKGROUND -8 up: the sheet, the rope's strips, the knots; `Frame:Panel`) |
| TextLeft / TextRight lines, money frames, line pictures (AddTexture) | alpha 0 (a side table; alpha 1 when the panel goes) | the header (the icon in ChatGPT's frame top left, the name beside it as the game wrote it, a right-hand text muted at the right, the lines that end by the icon's foot beside it, no rule under it), a row per line in its role's type and box, wraps, the one painted rule (before the flavour text, else the first Use / Equip line), the sell price's coins at the right, each picture on its line's row |
| `StatusBar` (the unit's health, a fraction 0 to 1) | alpha 0 | its own slim StatusBar in ChatGPT's trough, the game bar's values passed on (secrets as they are), its fill ChatGPT's neutral strip in a colour (`FIT.BarColour`): a player's class colour (Tooltip's Class / Reaction Health Colour), else the standard's for hostile, neutral or friendly (a tapped creature the game's own); no number on it |
| `CompareHeader` ("Equipped") | alpha 0 | ChatGPT's small roped tab of the material over the panel's top (`Frame:Sheet`) |
| `CloseButton`, other addons' frames on the tooltip | raised over the panel | -- |
| `ItemTooltip`, `BottomFontString`, `widgetContainer`, status / progress bar pools, a picture on no body line | -- | none: the game's own tooltip shows (nothing lost) |
| `Tooltip-NineSlice-CornerTopLeft` (TT1, `frame`) | the tabard window's box only now | the single rail and stone |

The header's icon (`FIT.Icon`): the tooltip data's item, toy, spell, aura, currency or mount picture; a player's class
square (`UI-CharacterCreate-Classes`, `CLASS_ICON_TCOORDS`) in its place; none for a creature or a text. One that
does not read (a fight) is the one kept at the tooltip's last plain lay, as the name's widths are. A unit's lines
(`CARD`): left-aligned; the level line under the name (a player's "Level 15 Paladin", the level and class in their
colours; a creature's as the game wrote it, its number in the difficulty colour); a player's guild, then "Race [crest]
Faction" composed, beside the class square while they end by its foot; the unit frame's frame-settings hint left out;
other addons' and quest lines under the painted rule. Any of its lines read secret: the game's lines as they come.

Past what a string reads of itself (`FIT`, the user's game 2026-12-06): a width that reads secret on a plain text (a tooltip placed on a
minimap icon) is measured on an unseen twin of the same face and size (`FIT.Twin`, on a frame of our own on UIParent); a text with
line breaks takes that many lines (word wrap on at no width); a title the game wraps (or one with line breaks, or a wrappable one
over `FIT.NAME_LONG`) is the body's first line with no header; a secret name is given a room from the game's box (`FIT.NameEst`).
A secret text on the body (a fight) and nothing the panel lays itself (bar, card, pictures, money): each row stands on its game line
in the line's own font (TOPLEFT, and TOPRIGHT + 1 where it may wrap), the game's box padded left / top / bottom so its lines sit where
the rows go (`FIT.Follow`, `FIT.MirrorPads`); a game line without a font object: the game's own tooltip.

## The chat bubbles (MelloUI_Oldschool/Modules/ChatBubblePanel.lua; MelloUI's own bubbles, 2.1.116)

Every chat bubble the game hands to addons (`C_ChatBubbles.GetAllChatBubbles(false)`), by the user's pick (2026-12-06,
docs/plans/chat-bubbles.md): concept **D with the name line**: a thin gold edge with rivets, the books' crimson ribbon
hanging under it in place of a tail, paper (`b`) with Parchment: Chat Bubbles, dark stone (`c`) without; the speaker's
name on its own top line in the class colour (QuestInk's `NameInkOf` on the paper), a gold rule under it, the text
centred below in the tooltip's Alegreya. **Not a reskin:** a frame of MelloUI's made the bubble's child (it shows, hides
and follows the head with the game's bubble), scaled to the UI's units, centred on the game's box (the game's `Tail` is
a hook standing left of its middle), its ribbon's tip where the box meets the tail (the tail's top: the whole bubble
above the head; the box as tall as the text draws, `GetStringHeight`).
The speaker comes from the chat line that made the bubble (its sender and GUID), matched by the text; a line never heard
has no name line. ChatGPT's piece sheet of concept D, cut by `Tools/make_book_bubble.py` into `Media/Bubble/` (corners
whole, each edge and the fill one repeat, wrapped by the client with `SetTexture(file, "REPEAT", ...)`), its numbers in
`Media/BubbleBook.lua`. No event names a bubble: looked at a frame after each chat line that makes one, and once more a
little later.

| game part (ChatBubbleTemplate) | while ours shows | ours |
|---|---|---|
| the template frame (`NineSlice` "ChatBubble", `String`, `Tail`) | its alpha 0 (alpha 1 when ours goes) | fill (BACKGROUND -7), edges and corners (BORDER 0 / 1), ribbon (BACKGROUND -8), rule (ARTWORK), name and text (OVERLAY) |
| a forbidden bubble (dungeons and raids, as far as known), a secret text | -- | none: the game's own bubble shows |

## The moments on the painted banner (MelloUI's own; 2.1.117, docs/plans/hud-moments-feed.md)

Concept sheet 5's banners (the brain's GO, 2026-12-08), ChatGPT's paintings used as made: the orders MOM1 (the quest
banner: crimson cloth over a parchment plate), MOM2 (the level banner: an oxblood band in brass rims), MOM3 (the
crimson and the green medallion, the laurel's gold disc, the "!" and the tick), cut by `Tools/make_book_moments.py` into
`Media/Moments/` (`banner_quest`, `banner_level`, `parts`), their numbers in `Media/MomentsBook.lua`; laid by one system,
`Modules/KitBookMoments.lua` (`Kit.BookMoments.Banner`: its two ends whole, between them an odd count of whole copies
of its even middle, every second turned over, drawn out 1.75 / pressed 0.5 at the most; `Kit.BookMoments.Piece`). No
game region is covered: the pieces lie on MelloUI's own moment frames, while Oldschool's effects are on
(`Kit:IsOn("effects")`); with them off, or in another look, the moments as the core draws them.

| moment (who asks) | ours |
|---|---|
| Quest Complete, Quest Accepted (`Core/QuestMoments.lua`'s dress, `QuestMomentsPainted.lua`), every frame set | the quest banner (ARTWORK 0) unrolling from the medallion, the medallion and its mark (ARTWORK 1 / 3) on a frame above it, the core's letters lifted onto it ("Quest Complete" / "Quest Accepted" as the concept writes them: QuestMomentTitle's serif stand-in, `Kit.BookMoments.Words`, in the cloth's cream-gold), the quest's name on the parchment (QuestMomentCaption's stand-in, dark ink, its own case); no rays behind it, a thin light on the plate's lower gold edge; no "Ready to turn in" |
| the level line, a new standing (`Core/Notice.lua`'s `MelloUI.NoticeDress`, `MomentLinePainted.lua`) | the level banner on the notice's frame, the laurel's disc with the level (LevelUpMedallionNumber; none for a standing), the title on the band (LevelUpTitle's serif stand-in, the concept's case and cream-gold), the line's second line under it, the wide painted rays behind the whole banner, standing; the notice's text, band and rule stand down |
| a quest's progress, an objective done (the same dress; MOP1, `BuildData/output/hud_moments_feed/concept_progress_take1.png`, the user's "Yey"), every frame set | MOP1's ring (PRG1 / PRG1B: `ring_base` the rims and the empty well, `ring_dim` the unlit channel with the well cut out, `ring_lit` the lit one, `ring_clamp` a clamp in a square of its own, cut and registered by `make_book_moments.py`) on a frame of its own, placed and scaled whole: the well's picture under a round mask (the item's icon; a creature's portrait where a unit of that name is at hand; else the objective's emblem, PRG3's dark slate disc with its gold relief -- `emblem_kill` crossed swords, `emblem_use` an open hand, `emblem_explore` a map with a flag, `emblem_loot` a tied sack, `emblem_quest` an "!" -- the core's own mark only should a piece be missing), the channel lit to the count's share by the game's radial sweep with `ring_lit` as its swipe (whole at the full circle), a clamp at each segment's start; progress: PRG2's crimson ribbon and finials behind (`prog_ribbon`), the count's plate over the ring's foot (`prog_plate`), the count on it in the title's serif figures and dark ink, then the flight to the tracker; objective: the quest banner beside and under the ring, the objective's words on the cloth (a kill as the game's own kill line words it, never "slain" twice), "Complete" on the parchment, the green tick badge (`prog_badge`) landing on the ring's foot. The set's ring, plaque and plate stand down from these two |
| Gains' lines (`Modules/Gains.lua`'s dress `M.dress`, `GainsPainted.lua`; the user's "As concept") | each line on the feed band (FED1B: the slate between two gold rules, whole, BACKGROUND), the slot 52 units; a picture at its left: an item's, a bought item's or a currency's icon on the brass frame's well (FED1: the frame ARTWORK 0, the icon 1, the frame's ring with the well cut out 2), the coin pile for money, the shield for reputation, the XP badge with "XP" for experience (FED2), none for a skill; the sentence beside it ("You receive: [item] x3" in the quality colour, the painted coins in the money line, the game's own reputation, experience and skill sentences) at the concept's size on the player's own face (the font object's + 5), the lead in the heading's ink, the game's meanings as on dark stone, reputation in the chat's faction colour brightened; Gains' own texts, gem and soft band stand down, its pooled lines, place, hold and fade kept. The reputation and experience lines are Oldschool's alone (the user's "Old school only"): none while no dress draws the lines (Gains' `DRESS_ONLY`), their rows asleep outside the Oldschool skin |

## The whole UI's shade (Modules/KitShade.lua, 0.14.0)

Not a replacement: an agreed addition for every element (user, 2026-09-26: "on by default, strength 70% (slider
30-90%), outline pieces only"; WINDOW-RULES 2g). Each OUTLINE piece of a mapping above gets a shade partner from the
shadow sheet (`Media/Textures/KitShadows.tga`, UI-KIT 8d), painted `innerPanel` at the UI Shade's strength and drawn
under the element by its shade frame (`Kit:ShadeElement`), so nothing lands on a window's stone or an icon.

| element | its partners (area) |
|---|---|
| a window on a shell (`NineSlicePanelTemplate`) | the outer rail's nine (outside only, the ring's corner cut), the gem corners, the `TitleBar` plate, the portrait ring, the configurator's crest and short plate (windows; bags for `ContainerFrame`s) |
| action bars, micro menu, bag bar, status bars | each backdrop's eight nine-parts with their own cut (a part a join hides takes its shade along), the opened rails' segments, the end caps at their drawn scale, the XP / status bracket; with Backdrop None the bars' own rims; one shade frame per group at BACKGROUND level 0 (actionbars) |
| cast bars | the bracket and the text plate, on the bar's first show (castbars) |
| unit frames (player, pet, target, focus, targets of target, party members and pets, the party backdrop) | the portrait ring and orbs at their drawn size, the bar brackets (the capless ring side fades out softly), the party backdrop's rail; never the trough, the ring cover or the faded pictures (unitframes) |
| chat windows, tabs, the minimized card, the input box, whisper popups | the rail's nine (outside only), the tab card's nine with its foot open, the whole card, the edit plate cut to its free side, the popup's rail (chat) |
| the minimap column | round: the ring, the zone plate, the tracking rim; square: the window / single rails' nine with the gem corners apart, red and iron through `Kit:CutNine`; the Services bar's box (hidden while merged) (minimap) |
| the objective tracker, MelloUI's Quest Tracker | the backdrop's rails and title plate (under MelloUI's own holder, never on the game's tracker); the single rail's nine and the title plate (tracker) |
| aura buttons (player, target) | the thin rim's own shadow at its drawn size, or `shade/square` fitted to the icon in the black-edge look, drawn by the button at BACKGROUND -8 (buffs); nameplate auras none |
| event widgets (capture, status, double and power bars, tug of war; score and timer lines) | `shade/capsule` cut as a nine round each bar, the soft text band behind each line, on frames of MelloUI's own (widgets) |
| nameplates on Whole plate | the plate's own shapes: the level circle, the end gems, along the bar (nameplates) |
| the Reminder widget | each `W.RoundIcon`'s round rim, drawn by the button itself (the unit frames' area) |

## MelloUI's own reminder widget, Restock and the palette parts (0.14.0)

Not game windows. The Reminder widget (Core/Reminders.lua) follows the kit's unit frames (`look:unitframes`): kit on, its
round buttons wear the kit's round rim; off, the minimap's tracking rim.

| part | kit piece (key) |
|---|---|
| a reminder button, the ones that slide out of it | `W.RoundIcon`: the icon round-masked, `Kit:Slot` kind `roundslot` (the SR2 rim, as the Services icons) fitted round it; plain look: `MiniMap-TrackingBorder`. The count on a small dark `innerPanel` disc at its lower right |
| its glow | `SoftGlowRound.tga` (`MelloUI.Shade:Glow`, agreed addition): round, `selectedTrim`, added as light, pulsing then steady; never a square |
| Restock's shop list, beside the merchant | `W.TrayBox`: the L1 box (`Professions-background-summarylist`, dim) with its buttons on B1 plates, Buy with the gold trim |
| the Restock List window | `Kit:OwnWindow` (the standard corner ring and the plate on the rail), its rows on the dark body, B1 / D1 / SL1 as the configurator's |
| the Services' Errands group | a sixth cell of the row of groups (SV1 box, SR2 rims), its tray a list like the other groups' |
| the Quest Tracker's nearest-first switch | `buttons/arrow_up_normal` / `_hover` on the title plate's left gem, dimmed while off |
| the flight map's wanted flight point | no kit piece since the one look (stage B, the user's pick B): one bead of the route's own trail (Route.lua's painter `Dot`, style `M.flight.BEAD`), 10 units on the point's 16-unit button, pulsing through `Anim:Pulse`; shown only while the map shows that button (was `deco/gem_small`) |
| the palette pickers (the configurator's Look > General, the installer's Look step) | `W.PaletteSwatch` (a strip of a palette's colours) beside a D1 dropdown; the installer's `W.Card`s in the palette look; Home's Your setup names the palette in use (`W.PaletteName`) with Change… to its row on Look |

### The widget column's rows in the Book look (2.1.117; MelloUI_Oldschool/Modules/WidgetRowPainted.lua)

The user, 2026-12-08, of the concept WGT0 (`masters/gilded_chronicle/sheets/widget_rows_concept_take1.png`): "1. Yey".
While Oldschool dresses the unit frames (`Kit:IsOn("unitframes")`) every row of the widget column (Core/Reminders.lua's
column: Threat, Summons, Corpse, the meter's summary, Voice Over, ...) wears the concept's row, ChatGPT's paintings
WGT1-WGT4 (`widget_frame_empty_take1`, `widget_parts_take1`, `widget_glyphs_take1`, `widget_emblems_take1`) cut by
`Tools/make_book_widget.py` (--check) into `Media/Widget/` (frame.tga, parts.tga) and `Media/WidgetBook.lua`
(`Kit.BookWidget`, KitBookWidget.lua). The core's hook: `Rem.SetRowDress(d)` (`Col.Wear` at each fill; `d.Metrics`
the places of the core's lines and buttons, `d.Row` / `d.Button` after a fill and a button's picture, `d.RowOff` hands
everything back). With no dress, or the look off, every row is as it always was (f124/widgetbook proves it against
HEAD's core). Nothing made at login: a row's parts at its first fill under the dress, a button's coin at its first
picture.

| core part | Book piece |
|---|---|
| the row's band (`row.band`, the Shade band) | the painting `frame.tga` WHOLE (`BH.Sheet`, one density): the iron rail with its brass caps on the right, the dark stone, from the face's middle (its left end under the ring) to the row's right; the band away |
| the face's kit rim (`roundslot`) | `w_ring`, the brass portrait ring, through `Kit:BookCoin` (a hollow ring OVER the picture; lit under the pointer); the picture in the ring's opening (`rim.ownOpening`) |
| the face's picture | a unit's portrait, a 3D face, an item's or a spell's icon as the core gives them; a row whose face is its kind's stand-in icon (corpse, timed, summon, resurrect, ready, whisper, auction, the meter's summary, threat) its painted emblem `w_emb_<kind>` |
| the title | on `w_plate` (three-slice, the square end under the ring, the angled end past the title, at most to the time) |
| the ring's swipe, track and spark (the time, a share) | veiled for a bar under the lines: the meter's `meter_trough` and painted fill (`Kit.BookMeter.FILL`), the game's gold (`NORMAL_FONT_COLOR`) for a time, its red (`RED_FONT_COLOR`) for the threat; held while paused; back in a compact row (a fight) |
| the count's disc and edge (`Look.Count`) | `w_badge`, the red badge in its brass ring, a layer under the number |
| the crest (a rare's) and the mark's star | `w_star_silver` (rare) / `w_star_gold` (rare elite, a mark) at the ring's upper left |
| a button's plain rim, kit rim, disc, hover light and lit glow | the coin `w_yes` (a tick), `w_no` (a cross), `w_coin` (the rest), rest / lit / pressed, greyed while it cannot act; the glyph `w_<glyph>` painted on it (pause, play, skip, stop, list, padlock, open padlock, check, cross, way, reply; the core's drawn one veiled), a game icon on the stone as it is |

## MelloUI's own services bar (Modules/Services.lua, 2026-09-22)

Not a game frame either: the bar under the minimap and its nearest-service menu. User's picks **SV1 SR2**
(`kit_raw/services_catalog.png`). The look goes with the minimap area of the reskin (`Kit:IsCovered("minimap")`),
the game's backdrop and tracking rims otherwise.

| part | kit piece (key) |
|---|---|
| the bar, the menu | **SV1**: `Professions-background-summarylist` (L1 box) on an invisible anchor, one level under the frame; the frame's own backdrop off |
| the icons | **SR2**: the kit's round rim (`Kit:Slot` kind `roundslot`), the button grown to the rim's size and the icon fitted into its opening (`SlotPlaceIcon`), the round mask kept; with "Round Icons" off the square R1 rim instead |

## MelloUI's own configurator (Core/Config.lua; the redesign of 2026-09-26)

Not a game window. Since the redesign (the approved sketch of 2026-09-24) it is built on the own-window shell
(`Kit:OwnWindow`, Modules/KitWindow.lua) and the widget set (`MelloUI.Widgets`, Core/Widgets.lua): the kit look is
`Kit:IsOn("config")` and switches live on `look:config` (the pages are kept per look, at most two sets a session). Every
region handed to `Kit:Replace` where a widget has none comes from `shell:Anchor`. User's picks from before, kept:
**SI1** icon rims, **SL1** slider, **CR4** rows, **SH3** sub-headings, **CA1** tabs (`kit_raw/config_catalog*.png`); the
rest are the fixed looks, through the existing keys. The icon strip (ST5) and the Home tiles (CT2) are gone with the
redesign.

| part | kit piece (key) |
|---|---|
| the window | `NineSlicePanelTemplate` (outer double rail with gems, outward) on `shell:Anchor`; `UI-Background-Rock` (page stone) in place of the plain look's tinted rock, inset by `Kit:OuterRailInset()`. Plain look: the rock tinted with the palette's main window, in the game's GenericMetal frame |
| the crest | `MelloUI-Crest` (agreed addition, above): the portrait ring at 1.25 x, centred on the top rail's middle line, the emblem on its `innerPanel` disc. Plain look: the emblem alone, 88 px, on the top edge |
| the title plate | `MelloUI-TitlePlate` (agreed addition, above): 200 wide under the crest, "MelloUI" in `Kit:TitleFont` (the 2c exception). Plain look: a `raisedPanel` box with a `trim` edge, the title in `selectedTrim` |
| the drag strip | nothing drawn: `shell.grab` from the top edge down to the top bar is the mover's handle (Core's one mover, key `MelloUIConfigFrame`) |
| the top bar | `Kit:StoneDim` over the calm ground (inner panel 0.8, 2e); no band art of its own. Right: `RedButton-Exit` (close), **Edit Layout** on a flat plate (`W.Button`, 0.15.0: a `raisedPanel` fill in a 1 px `border` edge, no gem caps; while the build has Edit Layout, which replaces the Layout group that stood on the left), **Install…** on a flat plate with the gold trim: its label and its 1 px edge in `selectedTrim`, drawn with the palette (no new art, no catalogue). Plain look: an `innerPanel` fill with a `border` line |
| the side list | an L1 box (`Professions-background-summarylist`, dim 0.8) round the `W.NavRail`; the group headers in gold with the fold glyphs `common-button-list-plus` / `-minus`; each entry a 22 px icon in the **SI1** R1 rim (the Button Border) and its name in the `text` colour; the selected entry a `raisedPanel` marker with a 2 px `selectedTrim` left edge and its name in gold; the hover wash `hover` at 0.5. Plain look: an `innerPanel` box with a `border` edge, the same marker |
| page header | a 58 px icon in the R1 rim (UI Modifications' pulses while its page is open), the title in the kit's title face, the flavour line in the `text` colour |
| a page's tabs | **CA1** TB6 via `Kit:SkinPanelTab` (PanelTopTabButtonTemplate) |
| a section | L1 box (`Professions-background-summarylist`, level -1 under the section), rows set in by `SEC_INSET`; Home's What's new and Your setup cards and its Help the same |
| option rows | **CR4**: a faint band on every other row, `FriendsRowHighlight` (the plate's hover look) faded in on the hovered row (`W.RowPlate`) |
| sub-headings | **SH3**: `GuildFrame-Header` (the header plate), the text past its gem cap |
| switches | the kit's check box (`Kit:SkinCheckButton`) |
| sliders | **SL1**: `_Minimal_SliderBar_Middle` (inputs/slider track) at the piece's own thickness (`fitHeight` from its box), `Minimal_SliderBar_Button` gem thumb, `Minimal_SliderBar_Button_Left/Right` arrow steppers |
| buttons, dropdowns | B1 red plates and D1 by the kit's control sweep (`W.Dress` over `Kit:SweepControls`) |
| left as they were | the window's scroll bar (the classic UIPanelScrollFrame bar in the page area's 30 px gutter; the kit's T2-H1-S1 needs the minimal one, a later step), the profile name box (InputBoxTemplate) |

## MelloUI's own installer (Core/InstallerWindow.lua, 2026-09-26)

Not a game window: the second window on the own-window shell, always in the kit (area `installer`, `Kit.Areas` row
`always = true`, decision D4). The approved sketch of 2026-09-24.

| part | kit piece (key) |
|---|---|
| the window | the configurator's: `NineSlicePanelTemplate` on `shell:Anchor`, `UI-Background-Rock` inset by `Kit:OuterRailInset()` |
| the ring | `UI-Frame-PortraitMetal-CornerTopLeft`: the standard corner ring with the emblem on its disc (2b); the outer rail skips that corner |
| the title plate | `TitleBar` on the rail (`onRail`, 2c), the step's title on it in `Kit:TitleFont` |
| the close button | `RedButton-Exit` (hidden while the Keep countdown runs) |
| the steps rail | an L1 box (`Professions-background-summarylist`) round the numbered `W.NavRail` (no icons); a done step shows `common-icon-checkmark`; the current step the configurator's marker |
| the body | one `Kit:StoneDim` (inner panel 0.8, 2e) under the step pages |
| setup cards | `W.Card` in the palette look in both looks: a `mainWindow` fill (0.85) with a 1 px `border` edge; the chosen one a `raisedPanel` fill with a 2 px `selectedTrim` edge and its title in gold (the side list marker's "selected" look); the hover wash from `W.RowPlate`, none on the chosen card |
| headings | **SH3**: `GuildFrame-Header`, the text past its gem cap |
| the Keep ring | `MelloUI-Crest` (agreed addition, above), 110 px, the emblem at 35 % on its disc, the seconds over it in the title face in gold |
| buttons | B1 red plates (`W.Button`); Install with the configurator's gold trim |

## The active look (Kit:SetActive, 0.15.0)

Not a replacement: an agreed addition on every element that can be active, checked or selected (user, 2026-09-28:
"people cant see in which stance they are as a warrior ... dont just make the stance bar, do it across the board";
option C of the sketch, 2026-09-28: A's ring and glow with the icon lifted). ONE look (`Media/Textures/ActiveLook.tga`,
`Tools/make_active_look.py`): a thick gold ring added as light (the palette's `selectedTrim`), a soft halo outside it
and a soft glow inside its edge, the ring's two dark edge lines blended over it (`innerPanel`), and the icon's ADD
copy at 0.2 (about 1.2 x as bright, no tint). One texture a layer (a whole cell, drawn round a 45-unit square and
scaled with the button) round a square button or a round rim; the cell cut into nine round a tab, a row or a card (at
0.7); regions of the element's own frame in its OVERLAY layer, made the first time it shows active. Where it stands in
for the element's own checked look, that look gives way. Review fixes (2026-09-28): a tab, a row or a card hold text,
so their cut stops at the ring's inner dark line (ring, lines and halo, no inner glow over a label); the round cell is
for the round rims' families only (`buttons/round*`: Button Border's "Rounded corners", `buttons/rimround`, is a
square); only a rim with a checked source of its own drives its button's look (one look a host: a hover-only icon rim
on a list row never switches off the row's selected plate's); a flag that reads secret leaves the look as its own
`SetChecked` showed it (a look first made for one is its two layers only), again after a palette's repaint.

| element | its active state | the look stands in for |
|---|---|---|
| action, stance, pet, possess bars, the bags' / bank's slots, spells, macro icons, side tabs, the spell book's category tabs, icon boxes (every `slot` rim) | the button's checked flag (`SetChecked`, a panel's `checked()`); a secret flag in combat through `SetAlphaFromBoolean` | the rim's `_checked` colour (the rim keeps its normal / hover / pressed art); a rim's selected `glow` (it stays the hover glow) |
| micro menu buttons | the window it opens is open (its `PushedBackground` shown: `SetPushed` / `SetNormal`) | nothing (the rim keeps its pressed art) |
| the bag bar's slots (item buttons: no checked flag) | its bag is open (its `SlotHighlightTexture` shown: `UpdateBagButtonHighlight`) | the `SlotHighlightTexture` (faded) |
| the friends list's selected friend, the ignore list's selected name (SocialPanel) | the game's `LockHighlight` | nothing (the row's highlight is faded under the kit) |
| the extra action button, the vehicle bar's buttons | checked (`ActionButtonActiveLook`, kind `active`) | the button's `CheckedTexture` (faded); where it has none (the extra action button), an addition |
| check boxes (`buttons/checkbox`: every window's, the Configurator's switches) | checked | nothing: the tick (`on`) stays |
| the open tab's card (`uiframe-activetab-left`, `active = true`: TB6 on every window, the Configurator's tabs, the spell book's text tabs, the chat tabs, the calendar's today) | while the card shows | nothing (its iron stays lit) |
| a list's selected plate (`lists/plate` / `lists/row` in the `selected` state: every owner-mode selected rule, rows whose plate the panel moves to `selected`) | while it shows in that state | nothing |
| tall R3 rows (`frame` with `checked()`: group finder, communities, the who list) | `checked()` | nothing (the iron stays lit by `checkedTint`) |
| MelloUI's own windows: the chosen `W.Card` (the installer's setups, palettes), the marker of a `W.NavRail` of text rows (the installer's steps), and of an icon rail while a search's results show (the Configurator's side list) | selected, while the window wears the kit | the widget's 2 px gold edge (its 1 px border stays; gold on gold burned out to near white); the installer's pages clip 6 units wider (`W.Pager` `bleed`) so a chosen card keeps its halo |

## Deliberately left as the game's (no kit piece yet)

| game art | reason |
|---|---|
| PvP tab `RankProgressBarDisplay` (a radial Cooldown with `Honor-Bar-BG-Glow`, `Background`, `Bar`, `FactionBadge`) and `NextRewardLevel` | a radial progress dial; no kit equivalent |
| Blizzard's own hover on stat rows / headers | the kit's hover states cover rows; category plates have none, so the game's additive hover is faded, not replaced |

## Adding a mapping

1. Read the template in `F:\Download-Backup\Project Web\MelloUI\Workspace\GameData\wowui-src` (Camelot file first, then Mainline): find the region, its atlas,
   its anchors (useAtlasSize? centred? a 1 × 1 holder frame?), and every method that shows / hides / re-skins it.
2. Add the atlas to `Kit.Replacements` with the kind that matches what the art *is* (a frame, a line, a plate,
   a rim), never what would look nicer.
3. In the module: `Kit:Replace(region, { as = "<atlas>", ... })`, mirror the game's state with post-hooks on the
   game's own methods, register the replacement for enable / disable.
4. Add the row here.
