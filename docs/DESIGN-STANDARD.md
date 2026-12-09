# MelloUI Design Standard

The one standard for how MelloUI's Oldschool look reads: its type, its colours, its materials, its borders, its
layout and how a change is checked. It is permanent: a new window, a new text, a new piece of art is made to this
document, and a change to the look changes this document first.

- **Who decides.** The look is the design authority's (ChatGPT, asked with real screenshots of the game: the user's
  deal of 2026-12-07, `docs/plans/design-overhaul.md`). How it is built inside MelloUI is the developer's. A
  value here is not changed because it is easier to build; the question goes back to the design authority with
  a screenshot.
- **Scope.** The Oldschool look, the Character Book included. Modern and Default are not touched by it.
- **A default, not a lock.** This is what MelloUI shows as installed. A player's own font pick (Look > Fonts) and
  own colours (Look > Colours) still win where they are set.
- **Four references, and the rest follows them.** The Character Book, the Backpack, the unit frames and the
  nameplates are what the look is read from: their materials, colours, shapes and weight are the theme, and the
  standard does not redesign them. Every other element (the Quest Tracker, the chat, the tooltip, the minimap,
  the trade window, the Talk Scroll, the action bars' backdrop, the maps, the moments, ...) is changed until it
  sits with those four as one UI, and the design authority is free to draw such an element anew, an earlier
  pick of it included. The user, 2026-12-07: "taking the book, backpack, unitframes and nameplates into
  consideration, have a consistant theme of the ui, modifying all of the other elements to achieve the unified
  look"; the Quest Tracker "not really fitting and is free to change how chatgpt would visualize everything
  fitting together". (Until then this line read "Earlier picks stand": every picked look a fixed input.)
- **Nothing is approved from a description.** A feature is done when its real screenshot from the game was
  reviewed (section 6).
- **Sizes** are screen pixels at 1920 x 1080 with the game's interface scale as MelloUI leaves it (UIParent's
  effective scale 768/1080, measured in the test client 2026-12-07): there one interface unit is one pixel, so a
  size below is the font size as it is written in Lua.
- **In code** nothing below is typed into a module. A text asks the registry for its role, its material and its
  meaning (section 1.4, 2.1, 2.6); the tables of this document are what the registry is made from
  (`Tools/make_design_standard.py`, `--check` in the suite).
- **Where the answers are kept** as they were given: `Workspace/BuildData/output/design_standard/gpt/` (local),
  the screenshots they rest on in `.../design_standard/shots/`.

Contents: 1 Typography, 2 Colour, 3 Material, 4 Border, 5 Layout, 6 Visual QA.

## 1. Typography

### 1.1 Three families

Exactly three, all shipped in `Media/Fonts` under the SIL Open Font Licence (each folder's `OFL.txt`); nothing is
downloaded. The font follows what a text is for, never the material it stands on: a tooltip moved from stone to
parchment changes its colours, not its face, size or order.

| Family | Job | Used for | Never for |
|---|---|---|---|
| **Cinzel** | ceremony and inscription | the Book's and the map's title banner, a window's title, the Game Menu's title, Quest Complete and Level Up, engraved labels, big reward and achievement titles | chat, tooltips, ordinary buttons, bookmark labels, objectives, stats, counters, paragraphs, search fields. Not under 14 px; its working sizes are 18 to 28. Cinzel Black is not used. |
| **Alegreya** | the literary voice | the Book's chapter headings, NPC talk and its speaker, a quest's story and lore, speech bubbles, flavour text, the told descriptions of factions, skills and professions, a dungeon's story | stat tables, item lists, counters, prices, controls, names on the map |
| **Noto Sans** | everything read at a glance | unit frames, tooltips, chat, quest titles and objectives, the tracker, spell and item names, stats, prices, loot rolls, settings, bookmark and ribbon labels, buttons, search, action bar text, gains and combat text, Dungeon Call, bars, lists, names on the map | (it is the default; Fredoka leaves the Oldschool look's default) |

Out of the default: Fredoka, Alegreya SC, Crimson Pro, EB Garamond, Source Serif 4, Spectral, IM Fell English,
Pirata One, Uncial Antiqua, Enchanted Land, Noto Sans Condensed, and the game's Friz Quadrata, Arial Narrow,
Morpheus and Skurri for MelloUI's own texts. Their files stay and a player may still pick them.

### 1.2 The files

| Id | Family | File | Weight | Style |
|---|---|---|---|---|
| C400 | Cinzel | `Media/Fonts/Cinzel/Cinzel-Regular.ttf` | 400 | Normal |
| C600 | Cinzel | `Media/Fonts/Cinzel/Cinzel-SemiBold.ttf` | 600 | Normal |
| C700 | Cinzel | `Media/Fonts/Cinzel/Cinzel-Bold.ttf` | 700 | Normal |
| A400 | Alegreya | `Media/Fonts/Alegreya/Alegreya-Regular.ttf` | 400 | Normal |
| A400I | Alegreya | `Media/Fonts/Alegreya/Alegreya-Italic.ttf` | 400 | Italic |
| A600 | Alegreya | `Media/Fonts/Alegreya/Alegreya-SemiBold.ttf` | 600 | Normal |
| A600I | Alegreya | `Media/Fonts/Alegreya/Alegreya-SemiBoldItalic.ttf` | 600 | Italic |
| A700 | Alegreya | `Media/Fonts/Alegreya/Alegreya-Bold.ttf` | 700 | Normal |
| N400 | Noto Sans | `Media/Fonts/NotoSans/NotoSans-Regular.ttf` | 400 | Normal |
| N400I | Noto Sans | `Media/Fonts/NotoSans/NotoSans-Italic.ttf` | 400 | Italic |
| N600 | Noto Sans | `Media/Fonts/NotoSans/NotoSans-SemiBold.ttf` | 600 | Normal |
| N600I | Noto Sans | `Media/Fonts/NotoSans/NotoSans-SemiBoldItalic.ttf` | 600 | Italic |
| N700 | Noto Sans | `Media/Fonts/NotoSans/NotoSans-Bold.ttf` | 700 | Normal |

### 1.3 Sizes

| Size | For |
|---|---|
| 32 px | Exceptional milestone numbers |
| 28 px | Ceremonial titles and major rewards |
| 26 px | Character Book chapter headings |
| 24 px | Large feature headings |
| 20 px | Main window titles |
| 18 px | Important secondary titles |
| 17 px | Section headings |
| 16 px | Narrative text and prominent names |
| 15 px | Important readable information |
| 14 px | Standard body text |
| 13 px | Compact controls and dense lists |
| 12 px | Secondary labels and small information |
| 11 px | Metadata and compact HUD values |
| 10 px | Micro-labels, keybinds and restricted counters |
| Below 10 px | Prohibited |

14 is the working size of readable text, 13 for dense places, 12 for secondary lines, 10 the floor for what is not
essential. A text never gets smaller because its string got longer.

### 1.4 Roles

Every text MelloUI draws has one of these roles. Font = an id of 1.2; Size in px; Case: Original (as the game or
the player wrote it), Title, Sentence, Upper (only where said; a name from the game is never recased); Gap = extra
line spacing in px; Align = horizontal / vertical (L C R / T M B).

#### Titles and headings

| Role | Font | Size | Case | Gap | Align |
|---|---|---|---|---|---|
| WindowTitle | C600 | 20 | Title | 0 | C/M |
| SmallWindowTitle | C600 | 16 | Title | 0 | C/M |
| BookTitle | C600 | 20 | Original | 0 | C/M |
| ChapterHeading | A700 | 26 | Title | 0 | C/M |
| ChapterHeadingCompact | A700 | 22 | Title | 0 | C/M |
| SectionHeading | N600 | 17 | Title | 2 | L/M |
| SectionHeadingCentered | N600 | 17 | Title | 2 | C/M |
| Subheading | N600 | 14 | Title | 1 | L/M |
| PanelHeading | N600 | 13 | Title | 0 | C/M |
| ListGroupHeading | N600 | 13 | Title | 0 | L/M |
| CeremonialTitle | C700 | 28 | Title | 0 | C/M |
| CeremonialCaption | C600 | 14 | Upper | 0 | C/M |
| EngravedLabel | C400 | 14 | Upper | 0 | C/M |
| EngravedLabelLarge | C600 | 18 | Upper | 0 | C/M |
| AddonBrandTitle | C700 | 28 | Original | 0 | L/M |

#### Body text and information

| Role | Font | Size | Case | Gap | Align |
|---|---|---|---|---|---|
| BodyText | N400 | 14 | Original | 2 | L/T |
| BodyTextBold | N600 | 14 | Original | 2 | L/T |
| CompactBodyText | N400 | 13 | Original | 1 | L/T |
| SmallText | N400 | 12 | Original | 1 | L/T |
| MicroText | N400 | 10 | Original | 0 | L/M |
| SecondaryText | N400 | 12 | Original | 1 | L/T |
| DescriptionText | N400 | 14 | Sentence | 2 | L/T |
| CompactDescription | N400 | 13 | Sentence | 2 | L/T |
| HintText | N400I | 13 | Sentence | 2 | L/T |
| EmptyStateText | N400 | 14 | Sentence | 3 | C/M |
| EmptyStateHeading | N600 | 17 | Sentence | 2 | C/M |
| WarningText | N600 | 14 | Sentence | 2 | L/T |
| ErrorText | N600 | 14 | Sentence | 2 | L/T |
| SuccessText | N600 | 14 | Sentence | 2 | L/T |
| LinkText | N600 | 13 | Original | 1 | L/T |
| InstructionText | N400I | 13 | Sentence | 2 | L/T |
| StatusText | N400 | 12 | Sentence | 1 | L/M |
| StatusTextImportant | N600 | 14 | Sentence | 1 | L/M |

#### Buttons, tabs and controls

| Role | Font | Size | Case | Gap | Align |
|---|---|---|---|---|---|
| ButtonLabel | N600 | 14 | Original | 0 | C/M |
| PrimaryButtonLabel | N600 | 15 | Original | 0 | C/M |
| CompactButtonLabel | N600 | 12 | Original | 0 | C/M |
| GameMenuButton | N600 | 16 | Title | 0 | C/M |
| TabLabel | N600 | 13 | Title | 0 | C/M |
| BookmarkLabel | N600 | 11 | Title | 0 | C/M |
| RibbonLabel | N600 | 11 | Title | 0 | C/M |
| CheckboxLabel | N400 | 13 | Sentence | 1 | L/M |
| RadioButtonLabel | N400 | 13 | Sentence | 1 | L/M |
| DropdownLabel | N400 | 13 | Original | 0 | L/M |
| DropdownOption | N400 | 13 | Original | 0 | L/M |
| InputLabel | N600 | 13 | Sentence | 0 | L/M |
| InputText | N400 | 14 | Original | 0 | L/M |
| SearchInput | N400 | 13 | Original | 0 | L/M |
| InputPlaceholder | N400 | 12 | Sentence | 0 | L/M |
| SliderLabel | N400 | 13 | Original | 0 | L/M |
| SliderValue | N600 | 12 | Original | 0 | R/M |
| PaginationLabel | N600 | 12 | Original | 0 | C/M |
| KeyPrompt | N600 | 12 | Original | 0 | C/M |
| BadgeLabel | N600 | 10 | Original | 0 | C/M |
| SettingsCategory | N600 | 14 | Title | 0 | L/M |
| SettingsOption | N400 | 13 | Sentence | 1 | L/M |

#### Statistics, numbers and progress

| Role | Font | Size | Case | Gap | Align |
|---|---|---|---|---|---|
| StatLabel | N400 | 13 | Title | 0 | L/M |
| StatValue | N600 | 13 | Original | 0 | R/M |
| NumericValue | N600 | 14 | Original | 0 | R/M |
| NumericValueSmall | N600 | 12 | Original | 0 | R/M |
| NumericValueLarge | N700 | 24 | Original | 0 | C/M |
| MilestoneNumber | N700 | 32 | Original | 0 | C/M |
| PercentageValue | N600 | 13 | Original | 0 | R/M |
| StatChangeValue | N600 | 13 | Original | 0 | R/M |
| ProgressBarValue | N600 | 12 | Original | 0 | C/M |
| ProgressBarValueSmall | N600 | 10 | Original | 0 | C/M |
| ProgressBarLabel | N600 | 13 | Original | 0 | L/M |
| ReputationStanding | N600 | 13 | Title | 0 | C/M |
| SkillRank | N400 | 12 | Title | 0 | L/M |
| TalentRank | N700 | 11 | Original | 0 | R/M |
| MilestoneMarker | N600 | 11 | Original | 0 | C/M |
| CurrencyAmount | N600 | 13 | Original | 0 | R/M |
| CurrencyAmountSmall | N600 | 11 | Original | 0 | R/M |
| ItemDurability | N700 | 11 | Original | 0 | C/M |
| StatisticsRowLabel | N400 | 13 | Sentence | 0 | L/M |
| StatisticsRowValue | N600 | 13 | Original | 0 | R/M |
| ListCount | N600 | 12 | Original | 0 | R/M |

#### Items, spells and tooltips

| Role | Font | Size | Case | Gap | Align |
|---|---|---|---|---|---|
| ItemName | N600 | 16 | Original | 1 | L/M |
| ItemNameCompact | N600 | 13 | Original | 1 | L/M |
| SpellName | N600 | 16 | Original | 1 | L/M |
| SpellNameCompact | N600 | 13 | Original | 1 | L/M |
| SpellRank | N400 | 12 | Original | 0 | L/M |
| TooltipUnitName | N600 | 16 | Original | 1 | L/M |
| TooltipBody | N400 | 14 | Original | 2 | L/T |
| TooltipStatLabel | N400 | 13 | Original | 1 | L/M |
| TooltipStatValue | N600 | 13 | Original | 1 | R/M |
| TooltipRequirement | N400 | 13 | Original | 1 | L/T |
| TooltipRestriction | N400 | 12 | Original | 1 | L/T |
| TooltipUseEffect | N400 | 14 | Original | 2 | L/T |
| TooltipEquipEffect | N400 | 14 | Original | 2 | L/T |
| TooltipSetHeading | N600 | 14 | Original | 2 | L/T |
| TooltipSetBonus | N400 | 13 | Original | 2 | L/T |
| TooltipComparison | N600 | 13 | Original | 1 | L/T |
| TooltipHint | N400I | 12 | Sentence | 2 | L/T |
| FlavourText | A400I | 15 | Original | 2 | L/T |
| ItemStackCount | N700 | 12 | Original | 0 | R/M |
| ItemLevel | N600 | 12 | Original | 0 | L/M |
| BagCategoryLabel | N600 | 13 | Title | 0 | C/M |
| BagCapacity | N600 | 12 | Original | 0 | L/M |
| VendorItemName | N400 | 14 | Original | 1 | L/M |
| VendorItemPrice | N600 | 13 | Original | 0 | R/M |
| AppearanceName | N600 | 13 | Original | 1 | C/M |

#### Quests, dialogue and story

| Role | Font | Size | Case | Gap | Align |
|---|---|---|---|---|---|
| QuestTitle | N600 | 15 | Original | 1 | L/T |
| QuestTitleCompact | N600 | 13 | Original | 1 | L/T |
| QuestDetailTitle | A700 | 22 | Original | 2 | C/M |
| QuestObjective | N400 | 13 | Original | 2 | L/T |
| QuestObjectiveCount | N600 | 12 | Original | 0 | R/M |
| QuestDifficultyLabel | N600 | 12 | Original | 0 | L/M |
| QuestMetadata | N400 | 12 | Original | 1 | L/M |
| QuestCompletionStatus | N600 | 12 | Sentence | 1 | L/M |
| QuestRewardLabel | N600 | 13 | Title | 1 | L/M |
| QuestNarrative | A400 | 16 | Original | 3 | L/T |
| QuestNarrativeEmphasis | A600I | 16 | Original | 3 | L/T |
| LoreText | A400 | 16 | Original | 3 | L/T |
| LiteraryDescription | A400 | 15 | Original | 2 | L/T |
| DialogueSpeaker | A700 | 18 | Original | 0 | L/M |
| DialogueText | A400 | 16 | Original | 3 | L/T |
| PopupQuestion | A600 | 16 | Original | 3 | C/T |
| DialogueOption | A600 | 15 | Original | 2 | L/T |
| DialogueOptionKey | N600 | 11 | Original | 0 | R/M |
| NPCInteractionLabel | N600 | 13 | Original | 0 | L/M |
| NarrativeQuotation | A400I | 16 | Original | 3 | L/T |

#### HUD, unit frames and action bars

| Role | Font | Size | Case | Gap | Align |
|---|---|---|---|---|---|
| UnitName | N600 | 13 | Original | 0 | C/M |
| UnitNameCompact | N600 | 11 | Original | 0 | C/M |
| UnitLevel | N700 | 14 | Original | 0 | C/M |
| UnitHealthValue | N600 | 11 | Original | 0 | C/M |
| UnitPowerValue | N600 | 11 | Original | 0 | C/M |
| UnitHealthPercent | N600 | 11 | Original | 0 | C/M |
| UnitClassification | N400 | 11 | Original | 0 | C/M |
| NameplateName | N600 | 13 | Original | 0 | C/M |
| NameplateLevel | N600 | 11 | Original | 0 | C/M |
| CastBarSpellName | N600 | 12 | Original | 0 | C/M |
| CastBarTime | N600 | 11 | Original | 0 | R/M |
| ActionBarKeybind | N600 | 10 | Original | 0 | R/T |
| ActionBarStackCount | N700 | 11 | Original | 0 | R/M |
| ActionBarCooldown | N700 | 16 | Original | 0 | C/M |
| ActionBarMacroName | N400 | 10 | Original | 0 | C/M |
| ExperienceBarValue | N600 | 11 | Original | 0 | C/M |
| ExperienceBarHoverText | N400 | 12 | Original | 1 | C/M |
| BuffDuration | N600 | 11 | Original | 0 | C/M |
| BuffStackCount | N700 | 11 | Original | 0 | R/M |
| PartyMemberName | N600 | 12 | Original | 0 | L/M |
| RaidMemberName | N600 | 11 | Original | 0 | C/M |
| GroupStatus | N600 | 11 | Original | 0 | C/M |

#### Chat and speech bubbles

| Role | Font | Size | Case | Gap | Align |
|---|---|---|---|---|---|
| ChatText | N400 | 14 | Original | 2 | L/T |
| ChatPlayerName | N600 | 14 | Original | 2 | L/T |
| ChatChannelLabel | N400 | 12 | Original | 0 | L/M |
| ChatTimestamp | N400 | 11 | Original | 0 | R/M |
| ChatSystemMessage | N400 | 14 | Original | 2 | L/T |
| ChatInputText | N400 | 14 | Original | 0 | L/M |
| ChatInputChannel | N600 | 13 | Original | 0 | L/M |
| ChatLanguageLabel | N400 | 12 | Original | 0 | R/M |
| ChatTabLabel | N600 | 10 | Original | 0 | C/M |
| ChatUnreadCount | N700 | 10 | Original | 0 | C/M |
| BubbleSpeakerName | A700 | 16 | Original | 1 | C/M |
| BubbleText | A400 | 16 | Original | 2 | C/T |
| BubbleYellText | A600 | 16 | Original | 2 | C/T |

#### Minimap, tracker and route

| Role | Font | Size | Case | Gap | Align |
|---|---|---|---|---|---|
| MinimapZoneName | N600 | 13 | Original | 0 | C/M |
| MinimapTime | N600 | 11 | Original | 0 | C/M |
| MinimapCoordinates | N400 | 11 | Original | 0 | C/M |
| TrackerTitle | C600 | 13 | Title | 0 | C/M |
| TrackerCategory | N600 | 12 | Title | 0 | C/M |
| TrackerQuestTitle | N600 | 13 | Original | 1 | L/T |
| TrackerObjective | N400 | 12 | Original | 1 | L/T |
| TrackerObjectiveCount | N600 | 12 | Original | 0 | R/M |
| TrackerCompletionStatus | N600 | 12 | Sentence | 1 | L/T |
| TrackerTimer | N700 | 12 | Original | 0 | R/M |
| RouteInstruction | N600 | 14 | Sentence | 2 | L/T |
| RouteDistance | N600 | 12 | Original | 0 | R/M |

#### MelloUI's map

| Role | Font | Size | Case | Gap | Align |
|---|---|---|---|---|---|
| MapWindowTitle | C600 | 20 | Title | 0 | C/M |
| MapSearchInput | N400 | 13 | Original | 0 | L/M |
| MapSearchPlaceholder | N400 | 12 | Sentence | 0 | L/M |
| MapZoomValue | N600 | 12 | Original | 0 | L/M |
| MapContinentLabel | N700 | 15 | Upper | 0 | C/M |
| MapZoneLabel | N700 | 12 | Upper | 0 | C/M |
| MapSubzoneLabel | N600 | 11 | Upper | 0 | C/M |
| MapCityLabel | N700 | 12 | Upper | 0 | L/M |
| MapMarkerLabel | N600 | 12 | Original | 0 | L/M |
| MapMarkerCount | N700 | 10 | Original | 0 | C/M |
| MapHoveredName | N600 | 14 | Original | 0 | C/M |
| MapLayerPanelHeading | A700 | 22 | Title | 0 | C/M |
| MapLayerSection | N600 | 13 | Title | 0 | L/M |
| MapLayerOption | N400 | 13 | Original | 0 | L/M |
| MapLayerNote | N400 | 12 | Sentence | 2 | L/T |
| MapLayerDependencyButton | N600 | 12 | Original | 0 | C/M |
| MapFooterZone | N600 | 12 | Original | 0 | L/M |
| MapFooterHint | N400 | 12 | Original | 0 | L/M |
| MapFooterCoordinates | N600 | 12 | Original | 0 | R/M |
| MapFooterCoordinateLabel | N400 | 12 | Original | 0 | R/M |

#### Notifications, moments and the level-up card

| Role | Font | Size | Case | Gap | Align |
|---|---|---|---|---|---|
| NotificationTitle | N600 | 16 | Original | 1 | L/M |
| NotificationText | N400 | 13 | Sentence | 2 | L/T |
| NotificationAction | N600 | 12 | Sentence | 0 | L/M |
| NotificationCounter | N600 | 12 | Original | 0 | R/M |
| QuestMomentCaption | C600 | 14 | Upper | 0 | C/M |
| QuestMomentTitle | C700 | 26 | Original | 2 | C/M |
| LevelUpCaption | C600 | 14 | Upper | 0 | L/M |
| LevelUpTitle | C700 | 24 | Title | 0 | L/M |
| LevelUpMedallionNumber | N700 | 26 | Original | 0 | C/M |
| LevelUpSection | N600 | 14 | Sentence | 0 | L/M |
| LevelUpStatLabel | N400 | 13 | Title | 0 | L/M |
| LevelUpStatValue | N600 | 13 | Original | 0 | R/M |
| LevelUpStatIncrease | N600 | 13 | Original | 0 | R/M |
| LevelUpReward | N600 | 13 | Sentence | 1 | L/M |
| AchievementTitle | C700 | 24 | Original | 2 | C/M |
| AchievementCaption | C600 | 14 | Upper | 0 | C/M |
| DungeonCallTitle | N600 | 14 | Original | 1 | L/M |
| DungeonCallText | N400 | 12 | Sentence | 1 | L/M |
| DungeonCallRole | N600 | 13 | Original | 0 | C/M |

#### Loot rolls, bags and trade

| Role | Font | Size | Case | Gap | Align |
|---|---|---|---|---|---|
| LootWindowTitle | C600 | 18 | Title | 0 | L/M |
| LootItemName | N600 | 14 | Original | 1 | L/M |
| LootItemCount | N600 | 12 | Original | 0 | R/M |
| LootPlayerName | N600 | 13 | Original | 0 | L/M |
| LootRollValue | N700 | 13 | Original | 0 | R/M |
| LootRollStatus | N400 | 12 | Sentence | 0 | R/M |
| LootWinnerName | N600 | 13 | Original | 0 | L/M |
| LootRollInstruction | N400 | 12 | Sentence | 1 | L/T |
| LootWishlistStatus | N600 | 12 | Sentence | 0 | L/M |
| LootQueueStatus | N400 | 12 | Sentence | 0 | C/M |
| TradePlayerName | N600 | 15 | Original | 0 | C/M |
| TradeItemName | N600 | 13 | Original | 1 | L/M |
| TradeMoneyInput | N600 | 14 | Original | 0 | R/M |
| TradeAcceptedStatus | N600 | 14 | Sentence | 0 | C/M |
| MerchantPrice | N600 | 13 | Original | 0 | R/M |

#### Gains, combat text and text over the world

| Role | Font | Size | Case | Gap | Align |
|---|---|---|---|---|---|
| CombatDamage | N700 | 18 | Original | 0 | C/M |
| CombatCritical | N700 | 24 | Original | 0 | C/M |
| CombatHealing | N700 | 18 | Original | 0 | C/M |
| CombatMiss | N600 | 14 | Original | 0 | C/M |
| CombatAbsorb | N600 | 15 | Original | 0 | C/M |
| ExperienceGain | N600 | 15 | Original | 0 | C/M |
| ReputationGain | N600 | 14 | Original | 0 | L/M |
| SkillGain | N600 | 13 | Original | 0 | L/M |
| ItemGain | N600 | 13 | Original | 0 | L/M |
| MoneyGain | N600 | 13 | Original | 0 | L/M |
| GainQuantity | N700 | 13 | Original | 0 | R/M |
| GainProgress | N400 | 12 | Original | 0 | R/M |
| WorldReminder | N600 | 15 | Sentence | 1 | C/M |
| WorldInteractionHint | N600 | 13 | Original | 0 | C/M |
| QuestItemReminderTitle | N600 | 13 | Original | 1 | L/M |
| QuestItemReminderText | N400 | 12 | Sentence | 1 | L/M |
| WorldAlert | N700 | 18 | Sentence | 1 | C/M |

#### The Book's pages

| Role | Font | Size | Case | Gap | Align |
|---|---|---|---|---|---|
| CharacterLevelClass | N600 | 14 | Original | 0 | C/M |
| EquipmentSlotLabel | N600 | 12 | Title | 0 | C/M |
| FactionName | N600 | 13 | Original | 0 | L/M |
| FactionDescription | A400 | 15 | Original | 2 | L/T |
| SkillName | N600 | 13 | Original | 0 | L/M |
| SkillDescription | A400 | 15 | Original | 2 | L/T |
| PvPRankName | A700 | 26 | Original | 0 | C/M |
| PvPRankNumber | N700 | 18 | Original | 0 | C/M |
| TalentSpecName | N600 | 16 | Original | 0 | L/M |
| TalentSpecPoints | N400 | 13 | Original | 0 | L/M |
| TalentUnspentPoints | N600 | 15 | Sentence | 0 | C/M |
| ProfessionName | N600 | 16 | Original | 0 | L/M |
| ProfessionDescription | A400 | 15 | Original | 2 | L/T |
| ProfessionAbility | N600 | 13 | Original | 1 | L/M |
| LegacyPointsValue | N700 | 32 | Original | 0 | C/M |
| LegacyPointsLabel | N600 | 15 | Title | 0 | C/M |
| LegacyRewardName | N600 | 14 | Original | 1 | L/T |
| LegacyRewardDescription | N400 | 13 | Sentence | 2 | L/T |
| LegacyRewardInstruction | N400I | 12 | Sentence | 2 | L/T |
| GuildMemberName | N600 | 13 | Original | 0 | L/M |
| GuildMemberRank | N400 | 12 | Original | 0 | L/M |
| GuildMemberStatus | N400 | 12 | Original | 0 | R/M |
| GroupFinderCategory | N600 | 14 | Title | 0 | C/M |
| GroupFinderRole | N600 | 13 | Title | 0 | C/M |
| GroupFinderListingTitle | N600 | 14 | Original | 1 | L/T |
| GroupFinderListingDetails | N400 | 12 | Original | 1 | L/T |
| GroupFinderLeaderName | N600 | 13 | Original | 0 | L/M |
| CollectionItemName | N600 | 13 | Original | 1 | C/M |
| CollectionCount | N600 | 12 | Original | 0 | C/M |
| CollectionFilter | N400 | 13 | Original | 0 | L/M |

#### The Book: Quest Log, Quest List and a quest's letter

| Role | Font | Size | Case | Gap | Align |
|---|---|---|---|---|---|
| QuestChapterHeading | A700 | 26 | Title | 0 | C/M |
| QuestLogCapacity | N600 | 12 | Original | 0 | L/M |
| QuestZoneBar | N600 | 13 | Original | 0 | L/M |
| QuestZoneCount | N600 | 11 | Original | 0 | R/M |
| QuestListEntry | N600 | 13 | Original | 1 | L/T |
| QuestListObjective | N400 | 12 | Original | 1 | L/T |
| QuestListReadyStatus | N600 | 12 | Sentence | 1 | L/T |
| QuestLetterTitle | A700 | 22 | Original | 2 | C/M |
| QuestLetterMetadata | N400 | 12 | Original | 0 | C/M |
| QuestLetterNarrative | A400 | 16 | Original | 3 | L/T |
| QuestLetterEmphasis | A600I | 16 | Original | 3 | L/T |
| QuestTaskHeading | N600 | 15 | Sentence | 1 | L/M |
| QuestTaskName | N600 | 13 | Original | 1 | L/M |
| QuestTaskCount | N600 | 13 | Original | 0 | R/M |
| QuestTaskDescription | N400 | 13 | Sentence | 2 | L/T |
| QuestPaymentHeading | N600 | 15 | Sentence | 1 | L/M |
| QuestPaymentAmount | N600 | 13 | Original | 0 | L/M |
| QuestRewardItemName | N600 | 13 | Original | 1 | L/T |
| QuestLetterAction | N600 | 12 | Original | 0 | C/M |
| QuestReadButton | N600 | 12 | Original | 0 | C/M |
| QuestRowTooltipTitle | N600 | 16 | Original | 1 | L/M |
| QuestRowTooltipStatus | N600 | 13 | Sentence | 1 | L/T |
| QuestRowTooltipHint | N400I | 12 | Sentence | 2 | L/T |
| QuestListEmptyHeading | N600 | 15 | Sentence | 2 | C/M |
| QuestListEmptyText | N400 | 13 | Sentence | 2 | C/M |
| QuestDependencyInstruction | N400 | 13 | Sentence | 2 | C/M |

#### The Book: Dungeon Info, raids and boss loot

| Role | Font | Size | Case | Gap | Align |
|---|---|---|---|---|---|
| DungeonChapterHeading | A700 | 26 | Title | 0 | C/M |
| DungeonDetailTitle | A700 | 24 | Original | 1 | C/M |
| DungeonFilterChip | N600 | 12 | Title | 0 | C/M |
| DungeonGroupHeading | N600 | 13 | Original | 0 | L/M |
| DungeonGroupCount | N600 | 11 | Original | 0 | R/M |
| DungeonListName | N600 | 13 | Original | 0 | L/M |
| DungeonListMetadata | N400 | 12 | Original | 0 | L/M |
| DungeonPictureCaption | N600 | 12 | Original | 1 | L/M |
| DungeonPictureTitle | N600 | 14 | Original | 1 | L/M |
| DungeonBossSection | N600 | 15 | Title | 1 | L/M |
| DungeonBossNumber | N400 | 12 | Original | 0 | R/M |
| DungeonBossName | N600 | 13 | Original | 1 | L/M |
| DungeonBossTitle | A700 | 24 | Original | 1 | C/M |
| DungeonBossBreadcrumb | N600 | 12 | Original | 0 | L/M |
| DungeonBossPosition | N600 | 12 | Original | 0 | R/M |
| DungeonLootHeading | N600 | 15 | Title | 1 | L/M |
| DungeonLootItemName | N600 | 13 | Original | 1 | L/T |
| DungeonLootMetadata | N400 | 12 | Original | 1 | L/T |
| DungeonLootDropChance | N600 | 12 | Original | 0 | R/M |
| DungeonLootIconCount | N700 | 10 | Original | 0 | R/M |
| DungeonQuestHeading | N600 | 15 | Title | 1 | L/M |
| DungeonQuestNote | N400 | 13 | Sentence | 2 | L/T |
| DungeonStory | A400 | 16 | Original | 3 | L/T |
| DungeonActionButton | N600 | 12 | Original | 0 | C/M |
| DungeonEmptyStateText | N400 | 13 | Sentence | 2 | C/M |
| DungeonChipTooltipTitle | N600 | 16 | Original | 1 | L/M |
| DungeonChipTooltipBody | N400 | 14 | Sentence | 2 | L/T |
| WishlistItemName | N600 | 13 | Original | 1 | L/T |
| WishlistDungeonName | N600 | 13 | Original | 0 | L/M |
| WishlistItemMetadata | N400 | 12 | Original | 1 | L/T |

#### The settings window

| Role | Font | Size | Case | Gap | Align |
|---|---|---|---|---|---|
| SettingsBrandTitle | C700 | 28 | Original | 0 | L/M |
| SettingsSubtitle | N400 | 13 | Sentence | 1 | L/T |
| SettingsPageTitle | A700 | 24 | Title | 0 | L/M |
| SettingsSectionHeading | N600 | 17 | Title | 1 | L/M |
| SettingsNavigationGroup | N600 | 13 | Title | 0 | L/M |
| SettingsNavigationItem | N400 | 13 | Original | 0 | L/M |
| SettingsControlLabel | N400 | 13 | Sentence | 1 | L/M |
| SettingsControlValue | N600 | 13 | Original | 0 | L/M |
| SettingsDescription | N400 | 13 | Sentence | 2 | L/T |
| SettingsVersion | N400 | 12 | Original | 0 | L/M |
| SettingsPerformance | N400 | 11 | Original | 0 | R/M |
| ChangelogHeading | N600 | 15 | Sentence | 1 | L/M |
| ChangelogEntry | N400 | 13 | Original | 2 | L/T |
| SettingsNewBadge | N600 | 10 | Original | 0 | C/M |
| SettingsHelpText | N400 | 13 | Sentence | 2 | L/T |

Every Book page's main heading is `ChapterHeading` (the smaller rounded headings of Professions, Quest Log,
Legacy, Guild and Group Finder go); `ChapterHeadingCompact` only where a row of controls needs the height.

### 1.5 Rules

- **A quest's story is upright.** Alegreya Regular 16; italic only for a quotation, an emphasis, real flavour text.
- **Names keep the game's capitals.** No tooltip, item, spell or creature name is set in capitals. Capitals are
  for short ceremonial captions, engraved labels and the names on the map.
- **No letter-spaced strings** (`Q U E S T`): the plain string in Cinzel.
- **A state never changes the type.** Rest, hover, selected, pressed and disabled share face, weight and size;
  only colour, ground and border change, so a label never moves.
- **Rarity is colour, not type.** A rare, epic or legendary name is not bigger or bolder.
- **Numbers line up by layout.** A label and its value are two texts; values of one column share a right edge.
- **One text, one weight.** The game cannot mix weights inside one text: where a name and its message are one
  string the whole line is Regular and the name is told by its colour. Bold is never faked with doubled text.
- **Ceremony and action differ.** A Quest Moment is Cinzel; a Dungeon Call, which wants an answer, is Noto Sans.
- **On the map** names are Noto Sans in capitals with the game's outline; they keep their pixel size at every
  zoom, and a crowded view hides the lesser names instead of shrinking them.
- **Never, to make a text fit:** shrinking the font, squeezing glyphs, a condensed face, negative line spacing,
  text past its region, clipping in place of scrolling. Fix the layout (section 5).
- **Figures.** Alegreya's figures are old-style (they sit low, like small letters): right inside a told
  sentence, which is never split into two faces for a number in it. A number that stands alone (a price, a
  stat, a level, a percentage, a count, a timer) is Noto Sans.

### 1.6 Other alphabets

Cinzel has Latin letters only. A Cinzel text with letters Cinzel lacks takes Alegreya of the same weight, at
the same size, alignment and letter gap, for the whole text (never single letters of two faces in one title),
and is set in capitals, which keeps the ceremony Cinzel's capitals gave it. Alegreya and Noto Sans draw
Cyrillic with their own letters. (Ruled at the review of batch 01, 2026-12-07.)

| Face | For Cyrillic |
|---|---|
| C400 | A400 |
| C600 | A600 |
| C700 | A700 |

Korean and Chinese are the game's own faces in every role (no shipped face has them).

In code the registry picks the face by the text (`Design:Write`, `Design:Type` with the text): the game
draws a font family's Cyrillic member only when it is the game's own Cyrillic file, never another face of
ours (measured in the test client, 2026-12-07: Cinzel with Alegreya as its Cyrillic member drew boxes).

## 2. Colour

A text's colour is never one value for every ground. The **material** under the text sets what can be read, the
**role** picks the colour within it, a **game meaning** (rarity, class, reaction, difficulty, channel) takes its
place where the text has one. A parchment panel inside a stone window is parchment.

### 2.1 Materials

| Id | Material | Reference ground | Text on it |
|---|---|---|---|
| LP | Light parchment | #DAB982 | Dark ink |
| DP | Dark parchment | #B28B59 | Deep dark ink |
| DS | Dark stone | #252524 | Warm light text |
| CC | Crimson cloth | #621B22 | Warm light text |
| BP | Brass plate | #A98548 | Deep dark ink |
| BI | Blackened iron | #222120 | Warm light text |
| DI | Dark input field | #151412 | Clear light text |
| OW | Over game world | Variable | Outlined light text |
| MC | Map cartography | Variable terrain | Outlined cartographic text |
| PC | Picture caption | Illustration with dark backing | Warm light text |

The reference grounds are targets for the art (section 3), not a claim about today's textures. A dark iron plate
with a brass edge is iron (BI): brass (BP) is only where the text stands on a brass face. PC takes DS's colours
on a dark backing laid under the caption (`#10100D` at 80 to 94 %); MC is the map's own (2.3).

### 2.2 Roles on each material

| Role | LP | DP | BP | DS | CC | BI | DI | OW |
|---|---|---|---|---|---|---|---|---|
| PrimaryText | #302116 | #21170E | #21160B | #F0E7D7 | #F7E5C6 | #EEE5D6 | #F3EBDD | #FFF3DE |
| SecondaryText | #59412C | #392817 | #382713 | #C4B69D | #E1C5A5 | #C8B99F | #C6BBA7 | #E0D4BE |
| MutedText | #514536 | #342A1C | #302619 | #A99B84 | #C8A98D | #A99B83 | #A79C8B | #C5B9A6 |
| DisabledText | #756247 | #51412D | #493416 | #827C70 | #AA8D80 | #858073 | #79756C | #A49B8E |
| HeadingText | #382316 | #28180D | #29190A | #EAD5AC | #FFE7B7 | #E5CFA6 | #E9D7B7 | #FFE4AA |
| SelectedText | #402408 | #30200C | #30200A | #FFE1A0 | #FFF0BA | #FFE0A0 | #FFFFFF | #FFE69C |
| HoverText | #603409 | #422406 | #422407 | #FFEAC5 | #FFF4D8 | #FFF0C9 | #FFF1D8 | #FFF4D5 |
| PressedText | #4E2C12 | #38220F | #34210D | #D6BC8B | #DFC39E | #D1B788 | #D6C5A9 | #DFC69A |
| EngravedText | #594027 | #422D16 | #4C3419 | #B69B6D | #D7B286 | #BFA474 | #C0AD8A | #E0C18C |
| LinkText | #004C82 | #002D51 | #002C53 | #8CC4F0 | #B6DCFF | #8EC9F4 | #91CCFF | #9FD4FF |
| PositiveText | #1B5015 | #11320D | #13320D | #65D65D | #9AE891 | #71D66A | #75DF70 | #80F278 |
| NegativeText | #8A2A23 | #541512 | #541513 | #FF7770 | #FFA39D | #FF7972 | #FF817B | #FF8B81 |
| WarningText | #6E4200 | #412500 | #412500 | #F2C260 | #FFDB80 | #F2C665 | #F5CA70 | #FFD36D |
| ErrorText | #90221E | #57110E | #57110F | #FF6860 | #FFB3A8 | #FF6D65 | #FF736B | #FF7D72 |
| SuccessText | #225624 | #123214 | #133214 | #83D875 | #A7E99B | #88DB7A | #8CE081 | #96F08B |
| SectionAccentText | #713023 | #4E1B15 | #4D1C14 | #D6AD68 | #F2D18E | #D3AC6A | #D9B77D | #F1C77D |
| PlaceholderText | #514536 | #342A1C | #302619 | #A99B84 | #C8A98D | #A99B83 | #A29888 | #C5B9A6 |
| DecorativeCaptionText | #79511E | #51320F | #52330F | #C5A067 | #DCC18F | #C3A370 | #C9AD7C | #E3C181 |
| FocusText | #004C82 | #002D51 | #002C53 | #B5DAFF | #C6E5FF | #B5DAFF | #B8DCFF | #C5E5FF |

What the roles mean: Primary = what is read; Secondary = descriptions and meta lines; Muted = lesser but still
relevant; Disabled = unavailable (its own colour, never a lowered alpha); Heading = titles; Selected / Hover /
Pressed / Focus = the text of a control in that state; Engraved = an inscription; Link = something to click
through (a click hint too); Positive / Negative = a change for the better or worse; Warning = a condition or
something missing; Error = a failure; Success = done; SectionAccent = a section's heading inside a page (The
task, The payment, Bosses, Loot); Placeholder = an empty field's prompt; DecorativeCaption = a ceremonial
caption. Warning is never used just to get a red-brown heading, Muted never for a disabled control.

On the light materials (LP, DP, BP) text has no outline and no shadow and is fully opaque; greens are forest
greens, warnings dark amber, accents oxblood, and selected or hovered text stays dark (the ground shows the
state): bright gold never stands on parchment. On the dark ones (DS, CC, BI, DI) warm ivory is what is read;
brass and gold are kept for headings, captions, the selected control and accents.

#### Names on the map (MC)

| Name | Colour |
|---|---|
| Continent name | #FFE6AD |
| Major city | #F8E3B7 |
| Zone name | #EED9AA |
| Area name | #D9C6A0 |
| Secondary map label | #C9C0AC |
| Hovered label without plate | #FFF2CC |
| Selected label without plate | #FFE3A0 |
| Pin cluster count | #FFF0CF |
| Unavailable marker text | #A99F90 |

### 2.3 Shadow and outline

| Material | Font flag | Shadow | Shadow alpha | Offset x / y |
|---|---|---|---|---|
| LP | None | #000000 | 0% | 0 / 0 |
| DP | None | #000000 | 0% | 0 / 0 |
| DS | None | #080706 | 85% | 1 / −1 |
| CC | None | #20070B | 95% | 1 / −1 |
| BP | None | #000000 | 0% | 0 / 0 |
| BI | None | #080706 | 90% | 1 / −1 |
| DI | None | #000000 | 70% | 1 / −1 |
| OW | OUTLINE | #000000 | 65% | 0 / −1 |
| MC | OUTLINE | #000000 | 65% | 0 / −1 |
| PC | None | #000000 | 90% | 1 / −1 |

Exceptions (text over a fill or an icon that changes under it):

| Text | Font flag | Shadow | Alpha | Offset x / y |
|---|---|---|---|---|
| Unit health and mana values | OUTLINE | #000000 | 75% | 0 / −1 |
| Action bar keybinds | OUTLINE | #000000 | 70% | 1 / −1 |
| Item stack counts | OUTLINE | #000000 | 80% | 1 / −1 |
| Cooldown numbers | OUTLINE | #000000 | 80% | 1 / −1 |
| Talent ranks over icons | OUTLINE | #000000 | 80% | 0 / −1 |
| Progress values over changing fills | OUTLINE | #000000 | 75% | 0 / −1 |
| Large critical combat numbers | THICKOUTLINE | #000000 | 60% | 1 / −1 |
| Standard parchment tooltip | None | None | 0% | 0 / 0 |
| Parchment quest letter | None | None | 0% | 0 / 0 |
| Parchment chat bubble | None | None | 0% | 0 / 0 |

One hard shadow of one pixel is all the game gives a text; no glow, no blur, no second outline layer. Thick
outline only on the big critical combat numbers. A value on a bar is white with the outline, whatever the fill.

Engraved labels (Cinzel, decorative labels only):

| On | Text | Shadow | Alpha | Offset x / y |
|---|---|---|---|---|
| Light parchment | #594027 / 89, 64, 39 | #F3D8A4 / 243, 216, 164 | 45% | 0 / −1 |
| Dark parchment | #422D16 / 66, 45, 22 | #D9B77A / 217, 183, 122 | 40% | 0 / −1 |
| Brass | #4C3419 / 76, 52, 25 | #E5C88A / 229, 200, 138 | 65% | 0 / −1 |
| Dark stone | #B69B6D / 182, 155, 109 | #080706 / 8, 7, 6 | 100% | 0 / 1 |
| Blackened iron | #BFA474 / 191, 164, 116 | #080706 / 8, 7, 6 | 100% | 0 / 1 |
| Crimson cloth | #D7B286 / 215, 178, 134 | #20070B / 32, 7, 11 | 95% | 0 / −1 |

### 2.4 Control states

Tints for the existing dark control art (not flat boxes in its place):

| State | Fill | Border | Text role |
|---|---|---|---|
| Resting | #282624 | #92703D | PrimaryText |
| Hovered | #35302A | #D0A352 | HoverText |
| Selected | #46351D | #E5B75A | SelectedText |
| Pressed | #1B1814 | #96713D | PressedText |
| Disabled | #252423 | #5E574A | DisabledText |
| Focused | #282624 | #8EC9F4 | FocusText |

Rows of a list on parchment (the ink stays dark, an item's name keeps its quality colour):

| State | Highlight | RGB | Alpha |
|---|---|---|---|
| Hovered row | #F2D69C | 242, 214, 156 | 45% |
| Selected row | #E7B85B | 231, 184, 91 | 40% |
| Pressed row | #96632A | 150, 99, 42 | 20% |
| Alternating row | #79502B | 121, 80, 43 | 5% |
| Keyboard focus border | #004C82 | 0, 76, 130 | 100% |

### 2.5 Which material where

| Where | Material |
|---|---|
| Unit-frame name plate | BI |
| Health and mana text | OW with dynamic-fill exception |
| Level medallions | BI |
| Minimap parchment margin | LP |
| Minimap iron controls | BI |
| Quest tracker parchment | LP |
| Quest tracker dark variant | DS |
| Chat panel | DS |
| Chat edit box | DI |
| Action bar keybinds and counts | OW |
| Backpack title banner | CC |
| Backpack body | DS |
| Backpack category plates | BI |
| Backpack money footer | LP |
| Parchment tooltips | LP |
| Dark stone tooltips | DS |
| NPC dialogue scroll | LP |
| NPC vendor rows | LP |
| NPC interaction prompt | LP |
| Parchment speech bubbles | LP |
| Dark speech bubbles | DS |
| Seamless Map title | CC |
| Map search input | DI |
| Map zoom value | DS |
| Map geographical names | MC |
| Map pin information | MC or OW according to meaning |
| Map hovered parchment name plate | LP |
| Map layers panel | LP |
| Map layers section bars | DP |
| Map dependency buttons | BI |
| Map footer | LP |
| Quest Moment plate | DS |
| Level Up card | DS |
| Dungeon Call parchment text | LP |
| Dungeon Call crimson-only text areas | CC |
| Loot Rolls window | DS |
| Gains and reminders | OW |
| Game menu title plate | BI |
| Game menu buttons | CC |
| Settings navigation shell | DS |
| Settings main page | LP |
| Settings controls | BI or DI |
| Book main title banner | CC |
| Book bookmarks and ribbons | CC |
| Book chapter headings | LP |
| Book character model alcove | DS |
| Book stat boxes | LP |
| Book stat heading plates | BI |
| Reputation and skill bars | Dynamic-fill exception |
| Book quest letter | LP |
| Quest zone/group bars | BI |
| Quest task and payment headings | LP, SectionAccentText |
| Dungeon chips | BI |
| Dungeon group bars | BI |
| Dungeon list text region | LP |
| Dungeon illustration captions | PC |
| Boss list | LP |
| Dungeon loot list | LP |
| Boss back plate | BI |
| My Items empty state | LP |
| Quest List empty state | LP |
| Legacy reward track | LP |
| Legacy milestone medallions | BI |
| Guild and Group Finder | LP |
| Collections model area | DS |

The material that is really under the text decides, not the element's name: a part switched from parchment to
stone takes DS by itself.

### 2.6 The game's colours

The game's meanings stay: rare is blue, epic purple, legendary orange, a friend green, an impossible quest red.
They are information, not decoration. Their brightness and depth follow the ground; their family never changes.
WoW Forever has no heirlooms.

| Palette | On | What |
|---|---|---|
| GameLight | LP | Readable coloured ink on light parchment |
| GameDeep | DP, BP | Darker coloured ink on darker parchment and brass |
| GameDark | DS, BI, DI, PC | Recognisable luminous game colours on dark surfaces |
| GameBright | CC, OW, MC | Brighter game colours against crimson or unpredictable imagery |
| GameOriginal | Canonical reference | Original client colours and unmodified gameplay swatches |

#### Item quality

| Quality | Original | Light | Deep | Dark | Bright |
|---|---|---|---|---|---|
| Poor | #9D9D9D | #514B40 | #2F2B25 | #A7A7A7 | #BDBDBD |
| Common | #FFFFFF | #302116 | #21170E | #FFFFFF | #FFFFFF |
| Uncommon | #1EFF00 | #1B5015 | #0F320B | #62E64B | #8BFF72 |
| Rare | #0070DD | #00458A | #002B59 | #489CFF | #75B8FF |
| Epic | #A335EE | #70238E | #42155B | #C17AF3 | #D79AFF |
| Legendary | #FF8000 | #803500 | #4C1E00 | #FF962F | #FFB15C |
| Artifact | #E6CC80 | #614815 | #392908 | #E6CC80 | #F5D991 |

#### Class

| Class | Original | Light | Deep | Dark | Bright |
|---|---|---|---|---|---|
| Warrior | #C79C6E | #604122 | #3C2613 | #D5AD80 | #E2B98C |
| Paladin | #F58CBA | #801F49 | #4D182F | #F58CBA | #FFABD0 |
| Hunter | #ABD473 | #335419 | #1C310B | #ABD473 | #BEE78A |
| Rogue | #FFF569 | #5D4700 | #362A00 | #FFF569 | #FFF78D |
| Priest | #FFFFFF | #302116 | #21170E | #FFFFFF | #FFFFFF |
| Shaman | #0070DE | #00458A | #002B5A | #489CFF | #75B8FF |
| Mage | #69CCF0 | #004D66 | #00303F | #69CCF0 | #91E0FF |
| Warlock | #9482C9 | #50407D | #322252 | #B19BEB | #C6B5FF |
| Druid | #FF7D0A | #803500 | #4D1D00 | #FF962F | #FFB15C |

#### Unit reaction

| Reaction | Original | Light | Deep | Dark | Bright |
|---|---|---|---|---|---|
| Hostile | #FF0000 | #8C201D | #58100E | #FF665F | #FF8E88 |
| Neutral | #FFFF00 | #5D4700 | #362A00 | #F3DF45 | #FFF478 |
| Friendly | #00FF00 | #285321 | #113210 | #58DF53 | #85F87A |
| Tapped | #808080 | #514B40 | #302B23 | #999999 | #B1B1B1 |

#### Quest difficulty

| Difficulty | Original | Light | Deep | Dark | Bright |
|---|---|---|---|---|---|
| Impossible | #FF1A1A | #8C201D | #58100E | #FF665F | #FF8E86 |
| Very hard | #FF8040 | #753711 | #4A1F0A | #FF975C | #FFB17C |
| Normal | #FFFF00 | #5D4700 | #362A00 | #F3DF45 | #FFF478 |
| Easy | #40C040 | #285321 | #143213 | #68D961 | #8BE784 |
| Trivial | #808080 | #514B40 | #302B23 | #A0A0A0 | #B8B8B8 |

#### Chat channel

| Channel | Original | Light | Deep | Dark | Bright |
|---|---|---|---|---|---|
| Say | #FFFFFF | #302116 | #21170E | #FFFFFF | #FFFFFF |
| Yell | #FF4040 | #8D2621 | #551412 | #FF6B64 | #FF938B |
| Whisper | #FF80FF | #752575 | #481745 | #FF80FF | #FFA7FA |
| Party | #AAAAFF | #384286 | #232851 | #AAAAFF | #C1C1FF |
| Raid | #FF7F00 | #803500 | #4C1E00 | #FF962F | #FFB15C |
| Guild | #40FF40 | #285321 | #113210 | #68E760 | #91F58A |
| Officer | #40C040 | #285321 | #163113 | #62D25B | #88E181 |
| System | #FFFF00 | #5D4700 | #362A00 | #F3DF45 | #FFF478 |
| Channels | #FFC0C0 | #703630 | #452024 | #FFC0C0 | #FFD3D3 |
| Emote | #FF8040 | #753711 | #4A1F0A | #FF975C | #FFB17C |

#### Money (only where no coin icon stands beside the number)

| Currency | Original | Light | Deep | Dark | Bright |
|---|---|---|---|---|---|
| Gold | #FFD700 | #624800 | #3A2800 | #FFD700 | #FFE36A |
| Silver | #C7C7CF | #494C54 | #292B31 | #C7C7CF | #E1E1E8 |
| Copper | #EDA55F | #733E1E | #442311 | #EDA55F | #FFBB7D |

#### Item and spell lines

| Meaning | Original | Light | Deep | Dark | Bright |
|---|---|---|---|---|---|
| Positive stat | #00FF00 | #1B5015 | #0F320B | #65D65D | #80F278 |
| Negative stat | #FF2020 | #8A2A23 | #541512 | #FF7770 | #FF8E84 |
| Flavour text | #FFD100 | #654617 | #3C2709 | #E6C776 | #F5D991 |
| Use effect | #00FF00 | #1B5015 | #0F320B | #65D65D | #80F278 |
| Equip effect | #00FF00 | #1B5015 | #0F320B | #65D65D | #80F278 |
| Spell school / normal | #FFFFFF | #302116 | #21170E | #FFFFFF | #FFFFFF |
| Requirement met | #FFFFFF | #302116 | #21170E | #FFFFFF | #FFFFFF |
| Requirement unmet | #FF0000 | #90221E | #57110E | #FF6860 | #FF8E84 |

#### MelloUI's own states

| State | Light | Deep | Dark | Bright |
|---|---|---|---|---|
| Objective incomplete | #59412C | #392817 | #C4B69D | #E0D4BE |
| Objective completed | #225624 | #123214 | #83D875 | #96F08B |
| Ready to hand in | #225624 | #123214 | #83D875 | #96F08B |
| Tracked quest | #614815 | #392908 | #E6CC80 | #F5D991 |
| Missing dependency | #6E4200 | #412500 | #F2C260 | #FFD36D |
| Unavailable action | #756247 | #51412D | #827C70 | #A49B8E |
| Wishlist marked | #614815 | #392908 | #E6CC80 | #F5D991 |
| Wishlist unmarked | #514536 | #342A1C | #A99B84 | #C5B9A6 |
| Drop chance | #302116 | #21170E | #F0E7D7 | #FFF3DE |
| Drop chance unknown | #514536 | #342A1C | #A99B84 | #C5B9A6 |
| Group ready | #225624 | #123214 | #83D875 | #96F08B |
| Group pending | #6E4200 | #412500 | #F2C260 | #FFD36D |
| Group declined | #90221E | #57110E | #FF6860 | #FF8E84 |
| Offline | #514B40 | #302B23 | #A0A0A0 | #B8B8B8 |
| Dead | #514B40 | #2F2B25 | #A7A7A7 | #BDBDBD |
| Combat damage | #8B2920 | #531610 | #FF7770 | #FF8E84 |
| Combat healing | #1B5015 | #0F320B | #65D65D | #80F278 |
| Experience gain | #5F3B82 | #36214E | #BF9AF0 | #D5B6FF |
| Skill gain | #1B5015 | #0F320B | #83D875 | #96F08B |
| Reputation gain | #1B5015 | #0F320B | #83D875 | #96F08B |
| Reputation loss | #8A2A23 | #541512 | #FF7770 | #FF8E84 |
| Roll deciding | #59412C | #392817 | #C4B69D | #E0D4BE |
| Roll passed | #514536 | #342A1C | #A99B84 | #C5B9A6 |
| Roll winner | #614815 | #392908 | #FFE1A0 | #FFE69C |

How they are used:

- **Rarity** colours the item's name and its rarity mark, not its whole tooltip, its stats, its price or its drop
  chance. An icon's quality border keeps the game's own colour round its dark well.
- **Class** colours a player's name (the speaker of a bubble too); dead, offline or tapped comes before it.
- **Reaction** colours a creature's name in its tooltip, on parchment too. A boss in the Book's lists is an entry
  of a reference book, not a hostile unit: primary ink.
- **Difficulty** colours a quest's level and its dot; the quest's name is primary ink, an open objective
  secondary, "Ready to hand in" success. Done never overwrites difficulty, and the story never takes either.
- **Chat**: the message takes its channel's colour, the name may keep its class colour, the time is Muted.
- **Money**: with coin icons the numbers are primary ink and the coins keep their metal; a currency colour only
  where the coin is a letter.
- **Item lines**: plain stats are primary; green is a real gain, a Use or an Equip line; a requirement is red
  only when it is not met; flavour text is its own colour in Alegreya Italic; a click hint is Link, in italics.
- **Drop chances** are neutral: one colour and weight for every known chance.

#### Where the game's colours may stand

Dark parchment (DP) and brass (BP) are structure: headings, section bars, inscriptions, neutral labels. The
Deep palette stays in the registry and stands at its contrast, but its hues lie too close together to be
told apart at a glance (ruled at the review of batch 01, 2026-12-07). So:

- An item's quality name, a class-coloured name and any list in the game's colours stand on LP or DS, never
  straight on DP or BP.
- Where such a text has to sit inside a dark parchment or brass part, it gets a light inset of Aged Vellum
  with the Light palette, no shadow and no outline. One inset for a whole list, never a box behind every
  item.
- Text in the game's colours on crimson stays inside the cloth's measured range (2.9); a selected cloth
  lighter than that is checked on its own.

| The light inset | Value |
|---|---|
| Paper | #DFC18E |
| Darkest behind text | #D8B781 |
| Lightest behind text | #E5C898 |
| Edge | 1 px #947044 |
| Padding | 8 px across, 4 px down |
| Palette | Light |

### 2.7 Bars

Targets for MelloUI's textured fills (only the resources WoW Forever has; a player's class-coloured health bars
stay an option). The default health bar is not a white fill: it tells health or reaction.

| Bar | Fill |
|---|---|
| Health, friendly | #33952C |
| Health, hostile | #B92F29 |
| Health, neutral | #D2AF24 |
| Mana | #245DCF |
| Rage | #B82D2D |
| Energy | #D9BF28 |
| Focus | #C87B2E |
| Experience | #8154BA |
| Rested experience | #487DB6 |
| Skill progress | #287FC0 |
| Talent allocation | #BCA027 |
| Durability, healthy | #399B36 |
| Durability, warning | #D8A32D |
| Durability, critical | #C13931 |

### 2.8 When meanings collide

| Priority | Meaning | Example |
|---|---|---|
| 1 | Critical gameplay state | Dead, disconnected, unavailable |
| 2 | Intrinsic gameplay identity | Item quality, class, reaction, difficulty |
| 3 | Functional status | Completed, pending, selected |
| 4 | Interaction state | Hovered, pressed, focused |
| 5 | Material default | Primary or secondary text |

| Case | Result |
|---|---|
| Selected Epic item | Purple name, selected background |
| Hovered Rare item | Blue name, hovered background |
| Legendary item in wishlist | Orange name, filled gold star |
| Rare item with 5% drop chance | Blue name, neutral percentage |
| Offline Mage | Muted name, optional retained class icon |
| Completed difficult quest | Difficulty-coloured level, green completion line |
| Hostile creature selected | Red name, separate selected indicator |
| Unmet requirement on Epic item | Purple item name, red requirement |
| Disabled button | DisabledText, unchanged typography |
| Ready-to-hand-in trivial quest | Grey difficulty indicator, green completion text |
| Guild chat from a Paladin | Pink speaker name, green message |
| Quest reward with money | Normal numbers, metallic coin icons |
| Dungeon loot row hovered | Quality name retained, parchment highlight |
| Map pin hovered | Original semantic identity retained, separate hover plate |

Using an element must not destroy what it means. Where it can, two meanings get two texts or a mark each.

### 2.9 Contrast

| Text | At least |
|---|---|
| Ordinary functional text | 4.5:1 |
| Small functional text | 4.5:1; preferably 7:1 |
| Quest narrative | 4.5:1; preferably 7:1 |
| Tooltip content | 4.5:1; preferably 7:1 |
| Chat text | 4.5:1; preferably 7:1 |
| Item quality names | 4.5:1 |
| Class-coloured player names | 4.5:1 |
| Large qualifying headings | 3:1 |
| Decorative nonessential inscriptions | 3:1 |
| Disabled text | Internal target of 3:1 |
| World-space labels | Visual testing with outlines required |

Measured on the real texture: the lightest and the darkest spot behind the text. When a colour fails there, the
order of fixes is: calm the texture behind the text, even out the material, give the text a protected area or a
backing, take the darker or brighter game palette, and only then ask for a new colour. Dark parchment and brass
are not reading surfaces by default: small text on them needs a lighter inset.

#### What every colour is measured against

The worst ground a text may stand on in each material (section 3's tables of surfaces: the darkest spot of
a light material, the lightest of a dark one). Every colour of 2.2 and every palette of 2.6 stands on it at
its number: `python Tools/make_design_standard.py --contrast` writes the whole list, and `--check` (in the
suite) fails on a colour under its number.

| Colour | At least |
|---|---|
| DisabledText | 3:1 |
| EngravedText | 3:1 |
| DecorativeCaptionText | 3:1 |
| Unavailable action | 3:1 |
| every other | 4.5:1 |

| On | For | Measured against |
|---|---|---|
| LP | every role | #D8B781 |
| DP | every role | #B28B59 |
| BP | every role | #B28B59 |
| DS | every role | #30302E |
| CC | every role | #78252A |
| CC | PressedText | #55161E |
| CC | SelectedText | #8C3035 |
| BI | every role | #35312B |
| BI | DisabledText | #2D2B29 |
| BI | SelectedText | #46351D |
| DI | every role | #1D1B19 |
| Light | every colour of the palette | #D8B781 |
| Deep | every colour of the palette | #B28B59 |
| Dark | every colour of the palette | #35312B |
| Bright | every colour of the palette | #78252A |

Over the game world (OW) and on the map (MC) there is no ground to measure: the outline carries the text,
and it is judged on real bright and dark scenery.

**The rule for a colour that fails** (the review of batch 01, 2026-12-07): on a light material it is
darkened in proportion (its hue kept), on a dark one blended towards white, until it stands at its number
on that ground. The result is a fixed value in the tables above. Nothing is adjusted while the game draws,
and the game's own colours (Original) are never touched.

### 2.10 What the reviews changed

Every value above that is not the one first given, with the value it replaced. *Ruled*: the design
authority's own value. *As ...*: it was the same colour as a ruled one, or as the ink role named, and
stays the same as it. *The rule*: 2.9's rule.

| On | What | Was | Now | By |
|---|---|---|---|---|
| LP | MutedText | #6C5134 | #514536 | ruled |
| LP | DisabledText | #7A684D | #756247 | ruled |
| LP | PositiveText | #205B18 | #1B5015 | as the ruled colour it was |
| LP | NegativeText | #922C25 | #8A2A23 | the rule |
| LP | WarningText | #744600 | #6E4200 | the rule |
| LP | ErrorText | #95231F | #90221E | the rule |
| LP | SuccessText | #245B26 | #225624 | the rule |
| LP | PlaceholderText | #6C5134 | #514536 | as the ruled colour it was |
| DP | MutedText | #4A351F | #342A1C | ruled, then the rule |
| DP | DisabledText | #5D4931 | #51412D | ruled |
| DP | HoverText | #482807 | #422406 | the rule |
| DP | LinkText | #00345F | #002D51 | the rule |
| DP | PositiveText | #174411 | #11320D | the rule |
| DP | NegativeText | #711C18 | #541512 | the rule |
| DP | WarningText | #553000 | #412500 | the rule |
| DP | ErrorText | #741613 | #57110E | the rule |
| DP | SuccessText | #19461C | #123214 | the rule |
| DP | SectionAccentText | #591F18 | #4E1B15 | the rule |
| DP | PlaceholderText | #4A351F | #342A1C | as the ruled colour it was, then the rule |
| DP | FocusText | #00345F | #002D51 | the rule |
| BP | MutedText | #48321B | #302619 | ruled |
| BP | DisabledText | #554229 | #493416 | ruled |
| BP | HoverText | #432507 | #422407 | the rule |
| BP | LinkText | #002E56 | #002C53 | the rule |
| BP | PositiveText | #163C10 | #13320D | the rule |
| BP | NegativeText | #681A17 | #541513 | the rule |
| BP | WarningText | #4D2B00 | #412500 | the rule |
| BP | ErrorText | #6C1512 | #57110F | the rule |
| BP | SuccessText | #183D19 | #133214 | the rule |
| BP | SectionAccentText | #521E15 | #4D1C14 | the rule |
| BP | PlaceholderText | #48321B | #302619 | as the ruled colour it was |
| BP | FocusText | #002E56 | #002C53 | the rule |
| Light | Item quality: Poor | #665E52 | #514B40 | ruled |
| Deep | Item quality: Poor | #453F36 | #2F2B25 | the rule |
| Light | Item quality: Uncommon | #205B18 | #1B5015 | ruled |
| Deep | Item quality: Uncommon | #123E0D | #0F320B | the rule |
| Light | Item quality: Rare | #004C96 | #00458A | ruled |
| Deep | Item quality: Rare | #00366F | #002B59 | the rule |
| Light | Item quality: Epic | #792B99 | #70238E | ruled |
| Deep | Item quality: Epic | #561B76 | #42155B | the rule |
| Dark | Item quality: Epic | #C078F3 | #C17AF3 | the rule |
| Light | Item quality: Legendary | #994000 | #803500 | ruled |
| Deep | Item quality: Legendary | #702C00 | #4C1E00 | the rule |
| Light | Item quality: Artifact | #735619 | #614815 | the rule |
| Deep | Item quality: Artifact | #513B0C | #392908 | the rule |
| Light | Class: Warrior | #79502C | #604122 | ruled |
| Deep | Class: Warrior | #58381B | #3C2613 | the rule |
| Light | Class: Paladin | #9F3766 | #801F49 | ruled |
| Deep | Class: Paladin | #762447 | #4D182F | the rule |
| Light | Class: Hunter | #3F661C | #335419 | ruled |
| Deep | Class: Hunter | #294710 | #1C310B | the rule |
| Light | Class: Rogue | #796000 | #5D4700 | ruled |
| Deep | Class: Rogue | #554300 | #362A00 | the rule |
| Light | Class: Shaman | #004A98 | #00458A | ruled |
| Deep | Class: Shaman | #00356F | #002B5A | the rule |
| Light | Class: Mage | #006582 | #004D66 | ruled |
| Deep | Class: Mage | #00475C | #00303F | the rule |
| Light | Class: Warlock | #5A418E | #50407D | ruled |
| Deep | Class: Warlock | #412D6B | #322252 | the rule |
| Light | Class: Druid | #9C3F00 | #803500 | ruled |
| Deep | Class: Druid | #722B00 | #4D1D00 | the rule |
| Light | Unit reaction: Hostile | #A32320 | #8C201D | ruled |
| Deep | Unit reaction: Hostile | #781613 | #58100E | the rule |
| Dark | Unit reaction: Hostile | #FF5148 | #FF665F | the rule |
| Bright | Unit reaction: Hostile | #FF7770 | #FF8E88 | the rule |
| Light | Unit reaction: Neutral | #796000 | #5D4700 | ruled |
| Deep | Unit reaction: Neutral | #554300 | #362A00 | the rule |
| Light | Unit reaction: Friendly | #245F1D | #285321 | ruled |
| Deep | Unit reaction: Friendly | #164315 | #113210 | the rule |
| Light | Unit reaction: Tapped | #6C6255 | #514B40 | ruled |
| Deep | Unit reaction: Tapped | #484035 | #302B23 | the rule |
| Light | Quest difficulty: Impossible | #A32320 | #8C201D | ruled |
| Deep | Quest difficulty: Impossible | #781613 | #58100E | the rule |
| Dark | Quest difficulty: Impossible | #FF5D56 | #FF665F | the rule |
| Bright | Quest difficulty: Impossible | #FF8077 | #FF8E86 | the rule |
| Light | Quest difficulty: Very hard | #99451C | #753711 | ruled |
| Deep | Quest difficulty: Very hard | #702E0F | #4A1F0A | the rule |
| Light | Quest difficulty: Normal | #796000 | #5D4700 | ruled |
| Deep | Quest difficulty: Normal | #554300 | #362A00 | the rule |
| Light | Quest difficulty: Easy | #2E612B | #285321 | ruled |
| Deep | Quest difficulty: Easy | #1C451A | #143213 | the rule |
| Light | Quest difficulty: Trivial | #6C6255 | #514B40 | ruled |
| Deep | Quest difficulty: Trivial | #484035 | #302B23 | the rule |
| Light | Chat channel: Yell | #9A2924 | #8D2621 | the rule |
| Deep | Chat channel: Yell | #741C18 | #551412 | the rule |
| Light | Chat channel: Whisper | #96368F | #752575 | ruled |
| Deep | Chat channel: Whisper | #6C2367 | #481745 | the rule |
| Light | Chat channel: Party | #454F9C | #384286 | ruled |
| Deep | Chat channel: Party | #30366E | #232851 | the rule |
| Light | Chat channel: Raid | #984000 | #803500 | ruled |
| Deep | Chat channel: Raid | #702C00 | #4C1E00 | the rule |
| Light | Chat channel: Guild | #235D20 | #285321 | ruled |
| Deep | Chat channel: Guild | #164215 | #113210 | the rule |
| Light | Chat channel: Officer | #30652C | #285321 | ruled |
| Deep | Chat channel: Officer | #20471B | #163113 | the rule |
| Light | Chat channel: System | #796000 | #5D4700 | as the ruled colour it was |
| Deep | Chat channel: System | #554300 | #362A00 | the rule |
| Light | Chat channel: Channels | #8C4247 | #703630 | ruled |
| Deep | Chat channel: Channels | #663035 | #452024 | the rule |
| Light | Chat channel: Emote | #99451C | #753711 | ruled |
| Deep | Chat channel: Emote | #702E0F | #4A1F0A | the rule |
| Light | Money: Gold | #785900 | #624800 | the rule |
| Deep | Money: Gold | #523900 | #3A2800 | the rule |
| Light | Money: Silver | #5E626C | #494C54 | the rule |
| Deep | Money: Silver | #41454D | #292B31 | the rule |
| Light | Money: Copper | #955027 | #733E1E | the rule |
| Deep | Money: Copper | #69361A | #442311 | the rule |
| Light | Item and spell lines: Positive stat | #205B18 | #1B5015 | as PositiveText |
| Deep | Item and spell lines: Positive stat | #123E0D | #0F320B | the rule |
| Light | Item and spell lines: Negative stat | #922C25 | #8A2A23 | as NegativeText |
| Deep | Item and spell lines: Negative stat | #711C18 | #541512 | as NegativeText |
| Bright | Item and spell lines: Negative stat | #FF8B81 | #FF8E84 | the rule |
| Light | Item and spell lines: Flavour text | #78531B | #654617 | the rule |
| Deep | Item and spell lines: Flavour text | #55380D | #3C2709 | the rule |
| Light | Item and spell lines: Use effect | #205B18 | #1B5015 | as PositiveText |
| Deep | Item and spell lines: Use effect | #123E0D | #0F320B | the rule |
| Light | Item and spell lines: Equip effect | #205B18 | #1B5015 | as PositiveText |
| Deep | Item and spell lines: Equip effect | #123E0D | #0F320B | the rule |
| Light | Item and spell lines: Requirement unmet | #95231F | #90221E | as ErrorText |
| Deep | Item and spell lines: Requirement unmet | #741613 | #57110E | as ErrorText |
| Bright | Item and spell lines: Requirement unmet | #FF7D72 | #FF8E84 | the rule |
| Light | MelloUI's own states: Objective completed | #245B26 | #225624 | as SuccessText |
| Deep | MelloUI's own states: Objective completed | #19461C | #123214 | as SuccessText |
| Light | MelloUI's own states: Ready to hand in | #245B26 | #225624 | as SuccessText |
| Deep | MelloUI's own states: Ready to hand in | #19461C | #123214 | as SuccessText |
| Light | MelloUI's own states: Tracked quest | #735619 | #614815 | the rule |
| Deep | MelloUI's own states: Tracked quest | #513B0C | #392908 | the rule |
| Light | MelloUI's own states: Missing dependency | #744600 | #6E4200 | as WarningText |
| Deep | MelloUI's own states: Missing dependency | #553000 | #412500 | as WarningText |
| Light | MelloUI's own states: Unavailable action | #7A684D | #756247 | as DisabledText |
| Deep | MelloUI's own states: Unavailable action | #5D4931 | #51412D | as DisabledText |
| Light | MelloUI's own states: Wishlist marked | #735619 | #614815 | the rule |
| Deep | MelloUI's own states: Wishlist marked | #513B0C | #392908 | the rule |
| Light | MelloUI's own states: Wishlist unmarked | #6C5134 | #514536 | as MutedText |
| Deep | MelloUI's own states: Wishlist unmarked | #4A351F | #342A1C | as MutedText |
| Light | MelloUI's own states: Drop chance unknown | #6C5134 | #514536 | as MutedText |
| Deep | MelloUI's own states: Drop chance unknown | #4A351F | #342A1C | as MutedText |
| Light | MelloUI's own states: Group ready | #245B26 | #225624 | as SuccessText |
| Deep | MelloUI's own states: Group ready | #19461C | #123214 | as SuccessText |
| Light | MelloUI's own states: Group pending | #744600 | #6E4200 | as WarningText |
| Deep | MelloUI's own states: Group pending | #553000 | #412500 | as WarningText |
| Light | MelloUI's own states: Group declined | #95231F | #90221E | as ErrorText |
| Deep | MelloUI's own states: Group declined | #741613 | #57110E | as ErrorText |
| Bright | MelloUI's own states: Group declined | #FF7D72 | #FF8E84 | the rule |
| Light | MelloUI's own states: Offline | #6C6255 | #514B40 | as the ruled colour it was |
| Deep | MelloUI's own states: Offline | #484035 | #302B23 | the rule |
| Light | MelloUI's own states: Dead | #665E52 | #514B40 | as the ruled colour it was |
| Deep | MelloUI's own states: Dead | #453F36 | #2F2B25 | the rule |
| Light | MelloUI's own states: Combat damage | #8E2A21 | #8B2920 | the rule |
| Deep | MelloUI's own states: Combat damage | #681B14 | #531610 | the rule |
| Bright | MelloUI's own states: Combat damage | #FF8B81 | #FF8E84 | the rule |
| Light | MelloUI's own states: Combat healing | #205B18 | #1B5015 | as PositiveText |
| Deep | MelloUI's own states: Combat healing | #123E0D | #0F320B | the rule |
| Light | MelloUI's own states: Experience gain | #68418E | #5F3B82 | the rule |
| Deep | MelloUI's own states: Experience gain | #482D69 | #36214E | the rule |
| Light | MelloUI's own states: Skill gain | #205B18 | #1B5015 | as PositiveText |
| Deep | MelloUI's own states: Skill gain | #123E0D | #0F320B | the rule |
| Light | MelloUI's own states: Reputation gain | #205B18 | #1B5015 | as PositiveText |
| Deep | MelloUI's own states: Reputation gain | #123E0D | #0F320B | the rule |
| Light | MelloUI's own states: Reputation loss | #922C25 | #8A2A23 | as NegativeText |
| Deep | MelloUI's own states: Reputation loss | #711C18 | #541512 | as NegativeText |
| Bright | MelloUI's own states: Reputation loss | #FF8B81 | #FF8E84 | the rule |
| Light | MelloUI's own states: Roll passed | #6C5134 | #514536 | as MutedText |
| Deep | MelloUI's own states: Roll passed | #4A351F | #342A1C | as MutedText |
| Light | MelloUI's own states: Roll winner | #735619 | #614815 | the rule |
| Deep | MelloUI's own states: Roll winner | #513B0C | #392908 | the rule |
| OW | shadow | OUTLINE 80% 1 / −1 | OUTLINE 65% 0 / −1 | ruled |

## 3. Material

One family a material. A surface is a controlled variation of its family, never a texture of its own. The
values are targets for the art: *behind text* is the darkest and the lightest spot a text may stand on,
measured on the real texture (with whatever shows through it), not on the art's decorative edge.

| Material | Base | Used for |
|---|---|---|
| Aged Vellum | #DAB982 | Primary parchment |
| Blackened Slate | #252524 | Primary dark stone |
| Oxblood Velvet | #621B22 | Crimson cloth |
| Blackened iron | #222120 | Structural metal |
| Aged brass | #A98548 | Structural accent |
| Polished gold | #D4AE63 | Selected and ceremonial |
| Aged wood | #765133 | Scroll rollers |
| Dark recess | #151412 | Inputs and troughs |

### 3.1 Parchment: Aged Vellum

Warm, naturally aged parchment: honey and wheat, a fine grain, darker only towards its edges. Not yellow
paper, orange leather, burnt card or brass. The Character Book's page is the reference; a tooltip's or the
tracker's paper is its smaller, calmer relative.

| What | How it looks |
|---|---|
| Colour | Muted honey, wheat and tan |
| Texture | Fine organic grain with minimal large-scale variation |
| Ageing | Concentrated near the outer edges, never through the reading area |

| Tone | Colour |
|---|---|
| Highlight | #EAD0A3 |
| Light reading area | #E5C898 |
| Master parchment | #DAB982 |
| Warm middle tone | #D1AD77 |
| Dark parchment | #C4A06A |
| Structural shadow | #B28B59 |
| Aged edge | #947044 |
| Deep edge | #76512D |

| What | Limit |
|---|---|
| Dominant hue | 32–39° HSL |
| Interior saturation | Approximately 36–62% HSL |
| Standard paper grain | Fine, low-contrast |
| General reading-area texture variation | Maximum ±4 RGB levels around the local base colour |
| Dense tooltip and tracker texture variation | Maximum ±3 RGB levels |
| Low-frequency pigmentation | Maximum ±6 RGB levels in broad reading areas |
| Stain opacity inside reading area | 0% for distinct visible stains |

Per surface, the paper behind text:

| Surface | Base | Darkest behind text | Lightest behind text |
|---|---|---|---|
| Character Book page | #DAB982 | #D8B781 | #E5C898 |
| Book stat-box inset | #DEC08D | #D8B781 | #E7CDA0 |
| Dark parchment section bar | #C4A06A | #B28B59 | #D0AE7B |
| Tooltip paper | #DFC18E | #DAB982 | #E8CC9D |
| NPC dialogue scroll | #DEC08D | #D8B781 | #E8CC9D |
| NPC vendor scroll | #DEC08D | #DAB982 | #E5C898 |
| Speech bubble | #E1C38F | #DAB982 | #EAD0A3 |
| Quest tracker | #DEC08D | #DAB982 | #E5C898 |
| Map layers panel | #DAB982 | #D8B781 | #E5C898 |
| Map hover-name plate | #DFC18E | #DAB982 | #E8CC9D |
| Map footer | #DFC18E | #D8B781 | #E7CDA0 |
| Bag money footer | #DFC18E | #D8B781 | #E7CDA0 |
| Settings page | #DAB982 | #D8B781 | #E5C898 |

Ageing belongs to the edge, which is outside the area a text may use:

| Surface | Aged edge, wide | Outer line |
|---|---|---|
| Book page | 8–12 px | 1–2 px |
| Stat-box inset | 3–4 px | 1 px |
| Tooltip paper | 3–5 px | 1–2 px |
| Dialogue scroll | 5–7 px | 1 px |
| Speech bubble | 3–4 px | 1 px |
| Quest tracker | 4–6 px | 1 px |
| Map layers panel | 6–9 px | 1–2 px |
| Map footer | 2–3 px | 1 px |
| Bag footer | 2–3 px | 1 px |
| Settings page | 8–12 px | 1–2 px |

- No round stains, watermarks, burn marks, heavy orange, dark bands behind text, repeating noise or long
  scratches through a reading area: old, never dirty.
- A torn edge (the tooltip's) moves its outline by a pixel or two and never reaches text, icons or a rule.
- A colour that fails on the darkest allowed paper gets a stronger ink from the design authority; it is
  never fixed with an outline on parchment or a colour made up in a module.
- The map's painting and a dungeon's picture are illustrations, not parchment: no sepia filter, no
  recolouring, and the paper's limits do not apply to them. Text over the map uses MC, text over a picture
  the protected paper or PC.

### 3.2 Dark stone: Blackened Slate

Dark, matte, finely grained stone with a restrained warm undertone. Not plastic, polished marble, asphalt
or cracked lava. A dark surface is not made better by deeper cracks and brighter grain.

| Tone | Colour |
|---|---|
| Deep recess | #151514 |
| Dark slate | #1C1C1B |
| Master slate | #252524 |
| Raised slate | #30302E |
| Stone highlight | #41413D |
| Decorative edge | #53514A |

| Surface | Base | Darkest behind text | Lightest behind text |
|---|---|---|---|
| Major window body | #252524 | #20201F | #30302E |
| Backpack interior | #252524 | #20201F | #2D2D2B |
| Dark tooltip | #1C1C1B | #181817 | #242423 |
| Dark NPC dialogue | #252524 | #20201F | #2C2C2A |
| Dark NPC vendor list | #252524 | #20201F | #2C2C2A |
| Dark speech bubble | #20201F | #1C1C1B | #292927 |
| Dark quest tracker | #252524 | #20201F | #2D2D2B |
| Chat background | #20201F | #181817 | #2C2C2A |
| Loot roll background | #20201F | #1C1C1B | #2D2D2B |
| Level Up card | #252524 | #20201F | #30302E |
| Restock panel | #252524 | #1C1C1B | #2D2D2B |
| Settings navigation | #252524 | #20201F | #30302E |
| Action bar backing | #222221 | #1B1B1A | #2D2D2B |
| Model alcove | #20201F | #151514 | #30302E |
| Dark input field | #151412 | #11100F | #1D1B19 |

| What | Rule |
|---|---|
| Colour direction | Warm-neutral charcoal grey |
| RGB channel separation | Normally no more than 5 levels in reading regions |
| Fine grain | ±3 RGB levels |
| Broad tonal variation | ±5 RGB levels in text-bearing areas |
| Cracks in text regions | Prohibited |
| Polished highlights in text regions | Prohibited |
| Repeating texture seams | Prohibited |
| Decorative cracks | Permitted in non-text-bearing structural stone |
| Lighting | Restrained, upper-left direction |

Not every dark surface is equally dark (the tooltip stays darker than a window's body), but all read as
one stone. The model's alcove in the Book is scenery, not a reading surface.

### 3.3 Crimson cloth: Oxblood Velvet

The Book's title banner and its bookmarks are the reference: rich, heavy cloth whose folds stay out of
the words.

| Tone | Colour |
|---|---|
| Deep fold | #350C12 |
| Fold shadow | #4A131A |
| Master crimson | #621B22 |
| Raised cloth | #75232A |
| Cloth highlight | #8C3035 |
| Selected cloth | #78252A |

| Surface | Base | Darkest behind text | Lightest behind text |
|---|---|---|---|
| Major title banner | #621B22 | #50151C | #75232A |
| Bookmark | #621B22 | #4A131A | #78252A |
| Side ribbon | #621B22 | #4A131A | #78252A |
| Standard crimson button | #621B22 | #50151C | #78252A |
| Selected crimson control | #78252A | #621B22 | #8C3035 |
| Pressed crimson control | #421218 | #350C12 | #55161E |
| Decorative curtain or tail | #621B22 | Not a reading area | Not a reading area |

- Fabric grain: subtle, approximately ±2–3 RGB levels.
- Text-bearing middle: at least 70% of the usable width should be visually calm.
- Wrinkles: concentrated at the ends and upper/lower edges.
- Highlight width: soft and restrained; no narrow white specular lines.
- No glossy lacquer appearance.
- No heavy diagonal folds crossing words.
- No bright emissive red selected state.

### 3.4 Blackened wrought iron

The structural metal: frames, rails, button bodies, plates, icon wells, recessed controls. It reads as
metal next to stone:

| Stone | Iron |
|---|---|
| Matte, granular surface | Fine, smoother metallic texture |
| Soft tonal variation | Narrow directional bevel |
| Broad material areas | Thin structural elements |
| No sharp specular edge | Restrained edge highlight |
| Organic grain | Subtle abrasion and wear |

| Tone | Colour |
|---|---|
| Deep recess | #121211 |
| Structural shadow | #181817 |
| Master iron face | #222120 |
| Raised iron face | #353431 |
| Worn bevel | #4F4D47 |
| Edge highlight | #77746A |

| Surface | Base | Darkest behind text | Lightest behind text |
|---|---|---|---|
| Dark plate | #222120 | #1A1918 | #2D2B28 |
| Button face | #282624 | #211F1D | #35312B |
| Selected plate | #352D20 | #28221A | #46351D |
| Recessed input | #151412 | #11100F | #1D1B19 |
| Disabled control face | #252423 | #20201F | #2D2B29 |

A thin light edge up and left, a darker one down and right; on a small control one pixel each. No stack
of bevels, engraved lines and inner frames round one small button. The light bevel tones are for thin
edges only, never a face a text stands on.

### 3.5 Aged brass and gold

Brass is the warm accent that ties stone, parchment, iron and cloth together. Polished gold is kept for a
selected state, an important emblem and a ceremony.

| Tone | Colour |
|---|---|
| Patina / deep shadow | #5D4227 |
| Aged edge | #75532D |
| Structural brass | #92703D |
| Master brass | #A98548 |
| Raised brass | #BC995A |
| Polished gold | #D4AE63 |
| Fine highlight | #E5C88A |
| Selected highlight | #E5B75A |
| Exceptional ceremonial highlight | #F2D28F |

| Surface | Base | Darkest behind text | Lightest behind text |
|---|---|---|---|
| Brass inscription plate | #C19D60 | #B28B59 | #D2AF70 |
| Polished text-bearing brass | #D4AE63 | #C19D60 | #E5C88A |
| Structural caps and rivets | #A98548 | Not a reading area | Not a reading area |
| Selected ornament | #D4AE63 | Not a reading area | Not a reading area |

- No small body text, item names or long descriptions straight on structural brass: they get the light
  reading inset.
- An ordinary frame is not made of gold. A corner ornament keeps its size when the window grows; the
  straight rails take up the length.
- An everyday button's rim is never as bright as a selected bookmark.
- Polished gold, a yellow attention mark and the Legendary orange stay three different meanings.

### 3.6 Wood: the scroll rollers

The rollers of the map and of the talk scroll are dark aged wood with brass caps: structure, never a
surface for text, and never replaced by iron rails. Caps keep their size; the middle repeats.

| Tone | Colour |
|---|---|
| Deep wood shadow | #38251A |
| Dark wood | #59402A |
| Master wood | #765133 |
| Raised grain | #98704B |
| Restrained highlight | #B18B5D |

### 3.7 A surface with a parchment and a stone version

Switching the material keeps the part what it is. The same on both:

- Outer dimensions and padding.
- Font family, weight, size and alignment.
- Icon dimensions and positions.
- Dividers and control positions.
- Scrollable viewport dimensions.
- Content wrapping and line breaks for the same text.

What changes: the fill, the edge's material, the divider's colour, the text's colour and its shadow.

### 3.8 How solid a surface is

| Surface | Rule |
|---|---|
| Parchment reading area | Fully opaque |
| Dark tooltip | Fully opaque reading area |
| Dark NPC scroll | Fully opaque reading area |
| Dark speech bubble | Fully opaque reading area |
| Book pages | Fully opaque |
| Inventory window | Fully opaque reading area |
| Loot Rolls | Prefer fully opaque reading area |
| Settings | Fully opaque reading area |
| Restock | Fully opaque reading area |
| Game Menu | Controlled opacity; text-bearing surface must remain within stone limits |
| Chat | Configurable opacity, with a readable default |
| Quest Moment | Limited transparency only where contrast is protected |
| World-space reminders | Localised contrast backing where required |

A player's own transparency setting stays; the default has to pass the limits above with the world behind
it, bright and dark.

### 3.9 What is never repainted

The standard refines the look; it does not replace what MelloUI is known by.

- **The Character Book:** The painted outer cover and stone construction; the central spine; the visible stacked page edges; the large brass corner fittings; the sculpted character-model alcove and pedestal; the heraldic icons on the nine top bookmarks; the existing bookmark silhouettes; the side-ribbon silhouettes; the crimson title banner; the painted page borders; the central curved page-divider flourish; the existing progression and chapter concepts.
- **MelloUI's map:** Painted terrain and oceans; geographic colours; clouds; existing cartographic detail; compass emblem; crimson title banner; main wooden rollers; independent layers-panel scroll; parchment footer; existing pin icon identities; resize-grip concept.
- **Tooltips:** the plain panel the user picked: simple rectangular silhouette; thin worn edge; icon at the upper left where applicable; clear name and body hierarchy; slim health bar for creature tooltips; dynamic sizing according to content. No banner, end caps, ornate corners or title plate.
- **The talk scroll:** the small scroll beside the NPC, its rollers, the paper or stone choice, the numbered
  answers and the shop on the scroll.
- **Speech bubbles:** the small page with the crimson bookmark tail, the name line and its rule, both
  materials, a size that follows the message.
- **Icons:** spell and item icons, class marks, portraits, dungeon pictures, map pins and quest marks keep
  their own colours; only their frames and places change.

| Moment | Its own art, kept |
|---|---|
| Quest Moment | Ceremonial medallion and golden celebration effect |
| Level Up | Illuminated level medallion |
| Dungeon Call | Gatehouse, portcullis and crimson curtains |
| Legacy | Heraldic shield, reward emblems and milestone concept |
| Loot Rolls | Actual item icons and gameplay decision symbols |
| Restock | Compact panel with item icons, check rows and purchase actions |

A ceremony (a quest moment, a level) may be richer than an everyday button: it is short and it matters.
Its text stays readable all the same.

## 4. Border

One construction for every frame: dark structural material, a restrained bevel, aged brass accents and
corner ornaments of a fixed size. **The slim-frame principle:** a frame is as thick as its job needs.
A big window may carry sculpted ornament; a small control may not, and a small frame is not a big one
scaled down: it has fewer layers. The inside belongs to the content.

### 4.1 Thickness

The visible structure a side, without corner caps, single ornaments and the shadow outside.

| Element | Standard | At most |
|---|---|---|
| Character Book outer structure | Existing painted asset | Approved exception |
| Major standalone window | 5 px | 7 px |
| Seamless Map outer rails | 5 px | 7 px |
| Medium functional window | 4 px | 5 px |
| Backpack window | 4 px | 5 px |
| Loot Rolls window | 3 px | 4 px |
| Settings shell | 4 px | 5 px |
| Game Menu | 3 px | 4 px |
| Level Up card | 3 px | 4 px |
| Quest Moment plate | 3 px | 4 px |
| Restock panel | 2 px | 3 px |
| Chat window | 3 px | 4 px |
| Quest tracker | 3 px | 4 px |
| Inner parchment panel | 2 px | 3 px |
| Book stat-box inset | 2 px | 3 px |
| Tooltip paper or stone | 1 px | 2 px |
| Speech bubble | 2 px | 3 px |
| NPC scroll side edge | 1 px | 2 px |
| NPC scroll roller | 6 px | 8 px |
| Map scroll roller | 12 px | 16 px |
| Standard heading plate | 2 px | 3 px |
| Small section bar | 1 px | 2 px |
| Standard button | 2 px | 3 px |
| Compact button | 2 px | 2 px |
| Filter chip | 2 px | 2 px |
| Bookmark | Existing painted asset | Approved exception |
| Side ribbon | Existing painted asset | Approved exception |
| Input field | 2 px | 3 px |
| Dropdown | 2 px | 3 px |
| Checkbox | 1 px | 2 px |
| Slider track | 2 px | 2 px |
| Progress bar | 2 px | 3 px |
| Personal health/mana bar | 2 px | 3 px |
| Cast bar | 1 px | 2 px |
| Standard icon well | 1 px | 2 px |
| Action bar slot | 1 px | 2 px |
| Equipment slot | 2 px | 3 px |
| Large emblem or portrait | 3 px | 4 px |
| Minimap structural border | 3 px | 4 px |
| Ordinary list row | 0 px | 0 px |
| Selected list row | 0 px | 1 px focus line |
| Divider or rule | 1 px | 2 px for exceptional major separation |

The Book's painted cover, spine, page edges, bookmarks and ribbons are a drawn object, not a rectangle:
they keep their art. So do the scrolls' rollers.

| Element | Inside, at least |
|---|---|
| Large parchment panel | 90% of available width |
| Tooltip | 90% of available width where dimensions permit |
| Item icon well | 85% of outer width |
| Action bar icon well | 85% of outer width |
| Minimap | 90% of map-bearing frame width |
| Standard button | Sufficient for text plus Part B padding |
| Progress bar | At least 65% of total height |
| Cast bar | At least 70% of total height |

### 4.2 Corners and ornaments

| Frame | Corner ornament, at most |
|---|---|
| Major windows | 24 × 24 px |
| Medium windows | 16 × 16 px |
| Small windows | 10 × 10 px |
| Chat and quest tracker | 10 × 10 px |
| Speech bubbles | 6 × 6 px |
| Buttons and plates | 4 × 4 px |
| Item slots | 3 × 3 px |
| Checkboxes | No independent corner ornaments |
| Tooltips | No corner ornaments |

- The size counts the ornament's reach along both rails; it does not mean a corner filled with gold.
- No new skulls, gems, heraldic beasts or diamond studs on ordinary frames.
- The tooltip's title rule is a plain line: its small diamond goes.
- The Book's painted flourish between its pages stays: it is part of the picture.

### 4.3 Frames that stretch

- Corners never stretch.
- Horizontal rails extend horizontally without changing their height.
- Vertical rails extend vertically without changing their width.
- Interior stone and parchment textures remain consistent in apparent grain scale.
- The resizing operation must not enlarge scratches, rivets or decorative end caps.
- No visible tile seams, transparent cracks or doubled borders.
- All structural rails align to whole screen pixels at the reference resolution.

### 4.4 Plates, section bars and dividers

Three kinds of heading, and no others:

| Kind | Where |
|---|---|
| Dark iron heading plate | Bag categories, compact stat headings, collapsible Book group bars |
| Dark parchment section bar | Map layers sections |
| Plain accented heading with rule | Quest tasks, payments, dungeon bosses, loot sections and ordinary Book subsections |

Not every heading gets a metal plate of its own. A list row has no border: spacing, a faint separator
and the hover and selection washes carry it. No rule under every line.

| Divider | Colour | Thick | Alpha |
|---|---|---|---|
| Standard parchment rule | #947044 | 1 px | 75% |
| Subtle parchment row separator | #79502B | 1 px | 22% |
| Dark stone rule | #92703D | 1 px | 70% |
| Subtle dark row separator | #A98548 | 1 px | 18% |
| Crimson cloth rule | #BC995A | 1 px | 65% |
| Major decorative separation | #A98548 | 2 px maximum | 85% |
| Tooltip parchment title rule | #947044 | 1 px | 80% |
| Tooltip dark title rule | #A98548 | 1 px | 75% |
| Speech bubble name rule | Material-specific rule | 1 px | 75% |

A tooltip's title rule starts at the text's column when an icon stands top left and runs to the other
edge of the content; without an icon it takes the whole width. Straight, thin, unbroken.

### 4.5 Scrollbars

| What | Size |
|---|---|
| Visible scrollbar track width | 6 px |
| Visible thumb width | 8 px |
| Minimum thumb height | 20 px |
| Preferred interaction width | 16 px |
| Minimum clearance from text | 8 px |
| Clearance from viewport edge | 4 px |
| Track end-cap length | 3 px maximum |
| Track border | 1 px |
| Thumb border | 1 px |

| Part | On parchment | On a dark material |
|---|---|---|
| Track interior | #A18154 | #151412 |
| Track edge | #76512D | #4F4D47 |
| Resting thumb | #A98548 | #A98548 |
| Hovered thumb | #D4AE63 | #D4AE63 |
| Dragged thumb | #BC995A | #BC995A |
| Disabled thumb | #85745A | #6B665B |

The thumb shows how much there is to scroll where the client allows it. An empty list shows no thumb that
looks ready to drag. The area that takes the mouse may be wider than the art.

### 4.6 Shadows under windows

A shadow separates a window from the world; it does not lift it far above. Background art, not a text's
shadow; it fades to nothing at its outer edge, and no black slab stands behind an icon or a label.

| Element | Spread | Darkest | Offset X / Y |
|---|---|---|---|
| Character Book | 12 px | 55% | 0 / −3 px |
| Major standalone window | 10 px | 50% | 0 / −3 px |
| Medium window | 8 px | 45% | 0 / −2 px |
| Small functional panel | 5 px | 40% | 0 / −2 px |
| Tooltip | 4 px | 45% | 0 / −2 px |
| NPC scroll | 5 px | 45% | 0 / −2 px |
| Speech bubble | 3 px | 35% | 0 / −1 px |
| Notification | 5 px | 40% | 0 / −2 px |
| Ordinary button | None outside control | — | — |
| Item slot | None outside slot | — | — |
| Progress and cast bars | 2 px maximum | 30% | 0 / −1 px |
| List rows | None | — | — |

### 4.7 Controls: six states

| State | Means |
|---|---|
| Rest | Available, no active interaction |
| Hover | Pointer is currently over the control |
| Selected | Persistent active choice |
| Pressed | Physical activation in progress |
| Disabled | Currently unavailable |
| Focus | Keyboard or controller navigation target |

Hover and selected are two things, and pressed is not a brighter hover. A control can be focused and
selected at once. The text's colour per state is in section 2; this is the art.

**Iron buttons and filter chips**

| State | Face | Rim | Art |
|---|---|---|---|
| Rest | #282624 | #92703D | Normal upper-left bevel |
| Hover | #35302A | #D0A352 | Brighter brass rim, slightly raised illumination |
| Selected | #46351D | #E5B75A | Persistent gold rim, warmer interior |
| Pressed | #1B1814 | #96713D | Darkened face, visually reversed/recessed bevel |
| Disabled | #252423 | #5E574A | Desaturated metal, reduced bevel contrast |
| Focus | Current state face | #8EC9F4 focus accent | Thin external focus line |

- Standard rim: 2 px.
- Hover does not enlarge the artwork.
- Pressed does not move or resize the text.
- Disabled does not reduce the entire control's alpha.
- Focus adds a separate 1 px line outside the normal rim.
- No oversized outer glow.

**Crimson buttons**

| State | Cloth | Rim |
|---|---|---|
| Rest | #621B22 | #92703D |
| Hover | #75232A | #D0A352 |
| Selected | #78252A | #E5B75A |
| Pressed | #421218 | #96713D |
| Disabled | #393031 | #5E574A |
| Focus | Current cloth state | #8EC9F4 focus accent |

A hovered crimson button never glows red: the brass rim carries the signal. Something that wants
attention (What's new) gets a small mark, never a permanently lit button.

**The Book's bookmarks and side ribbons**

| State | Look |
|---|---|
| Rest | Dark crimson, restrained aged-brass edge |
| Hover | Slightly brighter edge and cloth, no persistent selection geometry |
| Selected | Existing raised silhouette and polished gold edge |
| Pressed | Darkened cloth and recessed lighting |
| Disabled | Muted cloth and desaturated emblem |
| Focus | Thin cool-blue focus accent independent of selection |

- Its label remains on the same baseline as the resting bookmarks.
- Its icon remains the same size.
- Adjacent bookmarks do not move.
- The selected artwork does not change the Book's dimensions.
- The selected gold bloom extends no more than 2 px beyond its visible rim.

**Checkboxes and radio buttons**

| What | Size |
|---|---|
| Visible outer size | 16 × 16 px |
| Border thickness | 1–2 px |
| Checkmark width | 2 px |
| Checkmark colour | #E5C88A |
| Minimum row interaction height | 22 px |
| Label gap | 8 px |

A small recessed iron well with a gold tick. A ticked setting is not green: green stays a meaning of the
game (done, better). A quest objective's tick may be. A radio button is the same well with a round dot.

**Sliders**

| What | Size |
|---|---|
| Overall visible height | 18 px |
| Track interior height | 6–8 px |
| Track border | 1–2 px |
| Knob size | 12–14 px |
| Minus/plus end region | 18 px each |
| Minimum interaction height | 22 px |
| Gap to numeric value | 8 px |

| State | Look |
|---|---|
| Rest | Aged-brass knob, dark iron trough |
| Hover | Polished-brass knob |
| Pressed/dragged | Slightly darker brass with recessed bevel |
| Disabled | Muted iron/brass without glow |
| Focus | 1 px cool-blue accent around the slider |

**Input and search fields**

| What | Size |
|---|---|
| Standard height | 26 px |
| Compact search height | 22 px |
| Rim thickness | 2 px |
| Icon size | 12–14 px |
| Icon-to-text gap | 6 px |
| Horizontal padding | 8 px |
| Focus line | 1 px |
| Caret width | 1 px |

An input is recessed and dark on every material; it never turns to parchment because its window is.

**Round buttons, close buttons, favourites**

| Control | Size | Rim |
|---|---|---|
| Major window close button | 26 px diameter | 2 px |
| Small window close button | 20 px diameter | 1–2 px |
| Standard service button | 22–26 px | 1–2 px |
| Small utility button | 18–22 px | 1–2 px |
| Favourite star | 16–22 px | No independent frame required |
| Model rotation/reset button | 26 px diameter | 2 px |

- Favourite star, unmarked: dull pewter #858073.
- Favourite star, hovered unmarked: brighter pewter #B2AA99.
- Favourite star, marked: polished gold #D4AE63.
- Favourite star, hovered marked: #E5C88A.
- Favourite star, pressed: #A98548.
- Favourite star, disabled: #5E574A.

**Bars and the cast bar**

Every bar is a dark trough with quiet ends; its fill's colour is the game's meaning (section 2), and the
frame never changes with the value. The cast bar belongs to the player's health and mana cluster:

| What | Target |
|---|---|
| Personal resource cluster outer width | 174 px, retaining approximately the supplied width |
| Cast bar outer width | Same as personal resource cluster |
| Cast bar outer height | 18 px |
| Cast bar border | 1–2 px |
| Cast bar fill height | 14 px with a 2 px border |
| Gap below personal resource cluster | 4 px |
| Spell-name horizontal inset | 6 px |
| Cast-time horizontal inset | 6 px |
| Cast name | Noto Sans SemiBold, 12 px |
| Cast time | Noto Sans SemiBold, 11 px |

| State | Fill |
|---|---|
| Normal casting | #C7A047 |
| Completed cast | #65A55A |
| Interrupted cast | #B94137 |
| Failed cast | #9C332E |
| Channelled spell | #658DB4 |
| Empty trough | #151412 |

### 4.8 What the review of the controls ruled

Binding targets for the art, from the review of batch 02 (2026-12-07). The pieces are made to them by
`Tools/make_book_controls.py`, which reads these tables.

- **Rim.** A plate, a chip, an input and the slider's frame have a structural rim of 2 px in all, their dark outline counted in; a notched corner may reach 3 px. The tick box keeps its 2 px. The height and the label stay: what the rim gives up goes to the face.
- **Crimson.** The cloth made by the tool stays (its fine nap, its soft shade inside the rim); no fold and no bright stripe behind the label.
- **Focus.** One line of #8EC9F4, 1 px, 1 px clear of the rim, no glow, following the control's own outline: notched round a plate, a circle round a round button, a rectangle round an input, a list row and a square slot. It lies over the state the control is in: a selected control stays selected under it.
- **Slots.** The bags': a standard well, a rim of 1 to 2 px. The bars': a compact recessed well, 1 to 2 px. The equipment's: 2 px, 3 at a corner. The icon at least 85 % of the slot's width; an item's quality in the game's palette of its ground.
- **The cast bar's text.** White, OUTLINE, a black shadow at 65 % one pixel down; the name left and the time right, 6 px in; the time's region at least 32 px wide and 6 px clear of the name, which is cut short in its own region and never runs into the time's.
- **Locked.** The iron and crimson plates, the chips, tick boxes, sliders, inputs, scroll bars, rules, close buttons, focus lines and the dropdown as the second review saw them are approved: no further redesign.
- **One density.** A plate in nine slices has a rim of exactly 2 px at every height. A chip is three slices and may have 1.75 to 2.25 px (about 1.8 at 22 high, 2.0 at 24, 2.2 at 26); its focus line follows.
- **A slot's icon and rim** (built with the bags, the bars and the Book's equipment): the icon 32 px in a bag's 36 and in a bar's 36 to 37, at least 42 in an equipment slot of 49 and 44 in one of 51; the rim 2 px (a bar's 1 to 2), a corner at most 2 px (the equipment's 3); an item's quality is one 1 px line in the rim or on its inner edge, never 2 px more inside a thick frame; the three outlines and the equipment's placeholder pictures stay.
- **A crimson banner that resizes** is 28 (compact), 36 (standard) or 42 px (a large ceremonial one where the art needs it) high and keeps that height at every width within a feature; it is never stretched in height. Its ends are whole and fixed per height; its middle is laid in whole copies of the painted middle, an odd count, every second one turned over and the centre one not, each pressed to 0.50 of its width at the least and drawn out to 1.75 at the most, with no seam; the text's place does not follow the count (`Kit.BookHud.LayBanner`). The cloth behind its text stays inside crimson's limits. Its title, where a feature has no registered role of its own: compact N600 12 in CC's primary ink, 8 px clear of the ends (never Cinzel made small); standard C600 20 and ceremonial C600 24 in CC's heading ink, 12 px clear. A long title gets more width or the approved cut, never a smaller font. The Book's painted banner is exempt.
- **A frame's bands.** The wide stone bands of the chat's and the tracker's frame are places for controls, not border: the slim rim's limit does not count them as long as they hold controls.
- **Paper's grain** (an aim, below the limits; never noise added to reach it): a tooltip's, the tracker's and a footer's reading area about 2 to 4 levels either way, a stat box's and trade's inset 3 to 6, the Book's page 4 to 8; the Book's decorated edge keeps its painting.
- **The Book's painted pages** are corrected inside a mask of the reading area only (every place a text can stand: rows that scroll, wrapped lines, headings, number columns): its light and its orange brought to the base, its fine grain kept; the page's aged rim, the spine's shadow, the carved divider, the cover and the metal untouched; the change fades over 8 to 12 px outside the reading area and a text keeps 4 px from that fade. Never one flat overlay over the whole picture. The original files stay until the user has seen original and corrected side by side and accepted. As the third review approved it (`Tools/make_book_paper.py`, the Quest Log's spread): the paper inside each page's stitched border, full from 8 px inside the border, so a text keeps 12 px from the stitched border; the page's broad shade, its mottling and its grain each pressed into a share of the room round the base (4 %, 19 % and 14 % of the painting's stay), 3 levels kept clear of each limit (the game's own drawing shifts a pixel by up to 2: this allowance is never given up); the painted rules, the list's groove and the stitched border drawn again as dark as they were; the frame, the binding, the bookmarks and the banner untouched. The limits are not widened and the mottling not raised to win texture back: the page's character is its painted edge, spine, metal and cloth. Every spread is corrected and measured by itself.
- **Who changes the art** (the user, 2026-12-07): ChatGPT makes every changed picture itself, from the shipped original and a real capture of its window in the game. The developer cuts that picture into the game's files without changing its look, installs it, captures it in the game and reports the measured values back. A copy made by a tool (`Tools/make_book_paper.py`'s page, the art tools' re-levelled papers, stone and plates) is a stand-in for measuring and never ships as it is. The user sees the real window (MelloUI's own map, the Book's own page), never a fixture, when asked about art.
- **Art: three hands.** The user approves the artwork, ChatGPT makes the artistic change, the developer integrates and measures. The developer may: resize once (Lanczos, the alpha handled), crop, align to the shipped geometry, use the original's transparency, keep the original's decorative parts, lay new paper under the original's details, blend a join with a narrow mask (never to change the reading area's tone) and convert the format. The developer may not: change brightness, contrast, hue or saturation, remove or add grain, paint over stains, repaint details or normalise colours. A join that shows is reported, not repaired.
- **The Book's pages from ChatGPT's picture:** the shipped frame stays and only the two parchment reading interiors are taken from ChatGPT's picture. The outside, the stone and iron frame, the brass corners and rivets, the binding, the bookmarks and the picked one's glow, the banner, the search plate, the close button, the stitched perimeter, the right page's carved rule and the left page's groove are the shipped original's. The fade of 8 to 12 screen px is 14 to 20 px of the source at the Book's 0.5865. The shipped file is kept; the result is a separate candidate until the user says yes. ChatGPT's third painting of the Quest Log's spread (v3: its rim kept, cropped by 10 px, nothing repainted by the developer) passes on the file level and is its approved candidate; the real Book in the game and the user's yes are still to come.
- **Seams and lifting** (ChatGPT's ruling on its first art request): the developer may blend a tile's opposing boundaries, a strip's repeat boundary and a corner's join over at most 8 art px each, lift a piece off a flat reference ground, and lay a lifted outline over the same painting's own paper (the painted pixel plus the paper where the outline is clear). Correcting hue or saturation, recolouring a band away and repainting an ageing gradient stay prohibited. A seam's blend must not bring a reading pixel out of range, and the composited background is measured wherever a text can stand. Its generator paints darker and more orange than asked: it sets itself compensated targets, and the result is measured against the final limits. The construction that cuts reliably: the flat fill and one complete rectangular outline on a flat dark ground.
- **The tooltip's parchment** (art request 1): ChatGPT's second painting is the candidate, cut by `Tools/book_tooltip_paper.py` at 0.44 art px a painted px. Fill mean #E0C292 (nominal #DFC18E), every reading tone inside #DAB982 to #E8CC9D, the wrap closed over 7.9 art px; ageing zone 13.2 art px; the composited paper where a text can stand #DEC08F to #E1C494. The worn rim measures 1.8 art px against 3 to 6: accepted provisionally, to become a documented exception for this artwork alone if the real captures show the edge whole, steady while the tooltip resizes, and clear of bright scenery. No enlargement, no adjustment.
- **One parchment** (art request 2): the tooltip's painting is the one paper of the tooltip, the chat's and the Quest Tracker's frame, the trade inset and the stat box, "at the same grain size on screen as the tooltip" ("the family must match by perceived on-screen texture, not by hidden art-scale history"); a surface gets a painting of its own only if real captures show a problem of its own. A painted px is 0.1557 units on the screen everywhere. The chat's and the tracker's paper: one square tile of the fill, 600 painted px, in a 256 px file (a file that repeats is a power of two), drawn 93.4 units a repeat; mean #E0C292, reading tones #DFC090 to #E2C595, inside its limits. A piece with an edge of its own (the trade inset's aged rim) needs ChatGPT's ruling on that edge: the old rim is never recoloured to meet the new paper.
- **The trade inset** (art request 3): the paper is the tiled v2 fill, never stretched; round it an outline ChatGPT painted for it (a moulded line of 1 unit, an aged band gone by about 4 units, clipped corners), cut at 18 painted px a unit by `Tools/book_inset_outline.py` and drawn with its own transparency over the live paper: fixed corners, each edge whole repeats between them, only the edge fitted to the panel's size. Text keeps 8 units from the outer boundary. Its colours are accepted as painted for the candidate; a repaint follows only if a real capture shows the rim orange or heavy beside the fill. A structured content panel does not wear the tooltip's worn edge, and never a plain line alone.
- **The Bags' stone** (art request 4): ships exactly as painted. The limits for stone behind text govern the tones a letter stands on, not single specks of grain; nothing presses or re-levels it.
- **The Bags' footer** (art request 5): the painted border, stone band, rail and brass corners stay exactly as they are; only the paper inside the border's inner dark line is replaced, by the tiled v2 fill at the family's density, with no inner shade (the cut follows the line's inner side and its clipped corners, its edge about 2 px of the picture). The paper is 28 units tall. What is written on it: the left block 6 units from the paper's left edge, the money's last coin 6 units from its right edge, at least 5 units clear above and below, both blocks centred on the paper's middle, at least 8 units between them; when room is short the money is kept and the left text shortened. Measured as laid, where letters stand: mean #E0C292, reading tones #DFC090 to #E3C696, none outside #D8B781 to #E5C898. The map's footer waits for its own request.
- **The static plates** (art request 6): the Quest Tracker's heading plate (24 high) and trade's name plate are painted anew by ChatGPT, whole, on a flat ground, in their final colours; no tone curve is applied to them and neither shipped plate is kept ("Do not grandfather either shipped plate"). **Trade's name plate is 20 high** (this replaces the 22 of the static plate's entry above: "20 is what the build actually draws", "the right fit beside the portrait ring"). Their middles stretch and never repeat. Trade's section plate is drawn nowhere and is removed ("If no code draws it, do not keep or repaint it"). A static plate's metal has a third tone, the bevel's shadow **#70532E** (it "supplements the existing static-plate specification"); its straight rails are 1.8 units on the heading plate and 1.5 on the name plate, never over 2; its face is evenly lit right up to the metal, with no shadow cast by the rim and no long cracks ("Structural cracks belong on the larger decorative stone surfaces, not small text-bearing plates"). Both plates are ChatGPT's own files (`heading_plate_take3.png`, `name_plate_take2.png`), locked at file level: lifted off their ground, one resize, three parts across, nothing else.
- **A heading plate keeps its height; its band grows.** "Restore the specified 24-unit plate height. Increase the containing header band rather than reducing the plate or font size." The Quest Tracker's title band is at least 28 units inside: the plate 24, 2 clear above and under it, the title and the row's controls on the band's middle, the title at least 8 units from the cap's metal and every glyph at least 2 from the inner metal edge. MelloUI's own tracker lays its title row 34.5 units tall for it (the frame's rail takes 1.5, its lower line 5).
- **The container follows the player's type** (ChatGPT, on the tracker's Header Text Size): "Adapt the container to the player's typography, not the typography to the container." A player's size setting is honoured over its whole range and its slider shows the rendered size ("Silently clamping the player's choice ... contradicts the owner's rule that personal settings take precedence"). The heading plate keeps its 24 units up to a 16-unit title and grows past it, the glyphs at least 2 units inside the rim's inner edge, the band always the plate and 2 units above and under it, the title and the row's controls on its middle, the list moved down. The role's own size (TrackerTitle 13) is the option's default; where the option is every look's (Header Text Size, default 16) its default is the user's to change. The plate's height is the larger of 24 and ceil((size + 4) / 0.85): the glyphs' height (the size) and 2 units clear each side, inside a rim that is 7.5 % of the plate's height a side and grows with it (24 at 16 units, 29 at 20, 33 at 24).
- **The same material is the same colour everywhere** (ChatGPT's colour-distance rule, after the user saw the chart minimap coloured differently from the rest): "Use CIE76 (dE76) consistently". Between two elements' equivalent resting material: 0 to 3 a preferred match, above 3 to 6 an acceptable controlled variation, above 6 to 10 review required, above 10 revision required unless explicitly authorised. "The normal maximum for equivalent resting materials is dE76 = 6." "Compare representative material regions under equivalent conditions. Do not compare brass highlights against brass shadows, resting controls against selected controls, or decorative parchment rims against reading interiors." "The distance limit supplements the existing HEX, luminance, contrast and sharpness requirements, it does not replace them." Reference tones: the shared paper #E0C292 (reading tones #D8B781 to #E5C898, nominal #DEC08D); resting brass body #92703D, its bevel shadow #70532E, its resting highlight no lighter than #B69A68. Measured with `Workspace/Test/tools/vm/material_colours.py`. First case, the minimap's chart frame (parchment 14.7 from the shared paper, brass 21.4 from the HUD's): "a material correction, not a redesign", by ChatGPT from the masters, on the user's yes.
- **A text stands on a plate by its glyphs, not by its box** (ChatGPT, of a title centred by its line box: "use actual glyph bounds rather than the estimated 0.96 multiplier"; "verify the clearance with player-selected fonts and Cyrillic titles, rather than assuming Noto Sans metrics apply universally"). The glyph bounds are read from the font file (Noto Sans: 0.760 of the size over the baseline, 0.240 under it). Where the client sets a line is measured in the real client, a face at a time, and is never taken from the simulator: Noto Sans has its baseline 0.785 of the size (its ascent over its ascent and descent) under the string's top, rounded down the screen to a whole pixel (measured 2026-12-07 on the tooltip's name: 13 px at 15.36 units); Alegreya's capitals stand 0.11 of the size higher than that model (measured in the owner's game, 2026-12-05). A text placed by these numbers is hung by its top, since the height the client gives a string's box is not measured. A face without measured numbers (a player's own pick, another alphabet's stand-in) stands by its box. The simulator sets every line lower (Noto Sans: 1.069 of the size under the top), so a simulator picture never decides a text's vertical place: only a real-client capture does. ChatGPT's binding rule: "Vertical text placement must be calibrated in the real game client for each typeface, weight and relevant size. Font-file metrics inform placement but do not establish the client's actual baseline. Simulator captures may verify container geometry, spacing and artwork construction, but must never constitute final evidence of glyph alignment, baseline placement or text clearance." And: "The supplied Noto Sans Bold measurement is useful evidence, but its coefficient must not automatically be assumed correct for SemiBold or every font size"; "Do not reuse Alegreya's offset for Noto Sans"; a player's own font: "Box-based centring is accepted provisionally. Verify actual glyph clearance in the client." "Final typography approval requires real-client captures."
- **Another addon's interface that MelloUI only dresses** (ChatGPT's rule): "Preserve the host addon's geometry and functionality. Apply the appropriate material, typography and colour roles wherever supported. Omit optional decorative artwork when insufficient space exists. Never compress text or artwork merely to force a decorative component into an unsuitable space." Its first case, Questie's tracker title (ChatGPT: no heading plate there, the title on the stone band), reverses what the user asked for in the game, so that case waits for the user's decision and Questie's title keeps its plate until then.
- **When a painting cannot reach its limits** (art request 6, after two paintings of the heading plate missed the same limits): "Generative painting remains the primary method for original artistic assets. ChatGPT may directly process its own artwork when exact geometry, material colours or luminance limits cannot reliably be achieved through generation. ChatGPT performs and verifies those corrections before delivering the resulting PNG. The developer remains restricted to approved technical extraction, resizing, compositing, integration and measurement. Material limits must not be weakened simply because a generated painting fails them." The developer measures the delivered file again and corrects no colour himself. (This is ChatGPT's amendment to the rule below, which left this case to the user; the user, 2026-12-07: "Yes allowed".)
- **Artwork is judged at the size the game draws it** (the user's rule, 2026-12-07: "at full resolution the artwork looks fine, but ingame when its sized down looks way too sharp", it "caused eyestrain"; ChatGPT's wording): "Artwork is judged at the size the game draws it, not at its original painting resolution. All artwork must remain comfortable to read and look at during extended gameplay. Fine grain, metallic highlights, bevels, engraved details and decorative borders must not become excessively sharp, noisy or visually tiring when reduced to their actual rendered dimensions. Preserve material character through controlled tonal variation rather than excessive microdetail. Where downsampling introduces harshness, shimmering or distracting contrast, the artwork must be corrected before approval. Full-resolution appearance alone is never sufficient for artwork approval. The owner's native playing resolution and UI scale are mandatory review conditions."
- **The three review sizes.** Every art request carries its piece's drawn size, and every delivered file is reviewed as a full-resolution measurement and a native-size render (nothing enlarged; close-ups only beside it) at 1.875 screen px a unit (the owner's 2560 x 1440 at UI scale 1), 1.406 (1920 x 1080 at UI scale 1) and 1.000 (1920 x 1080 pixel-exact).
- **Sharpness in numbers** (the RMS of a px's luminance against its 3 x 3 mean, 8-bit levels, a material region at a time; silhouette edges, structural rules, icon edges and glyphs left out), preferred / maximum: parchment reading surface 1.0 / 1.5; dark stone reading surface 1.5 / 2.5; static plate face 1.5 / 2.0; crimson cloth behind text 2.0 / 3.0; decorative stone 3.0 / 5.0; brass and iron surface details 4.0 / 6.0; decorative frame and corner details 5.0 / 8.0. The client's own sampling of the stored file may add at most 0.5 levels on a reading surface and 1.0 on decorative art over the painting properly resampled, with no visible shimmering, broken rails, excessive grain or distracting highlights. "These are initial engineering acceptance thresholds established for MelloUI, not medically validated eyestrain thresholds. The owner's actual visual comfort takes precedence even when numerical measurements pass."
- **How a file is stored** (the client draws an addon's file with a plain bilinear filter and no mipmaps: a file much bigger than it is drawn skips texels and comes out harsher than its painting; one drawn bigger than it is stored comes out soft): preferred 2.0 stored px a UI unit, at most 2.8; one final resize, with a high-quality antialiased filter; no sharpening after the resize, no added grain, no oversizing without a reason. "Power-of-two file requirements may be accommodated through texture padding or documented exceptions, provided the effective artwork sampling density and rendered sharpness remain compliant." Locked art is not reopened for this rule alone: it is checked in its real-client review and only a shown failure is corrected. The developer's model of the client's sampling (`Workspace/Test/tools/vm/drawn_size_model.py`) is preliminary evidence, never a substitute for a capture from the real client at the owner's resolution.
- **Units, not pixels.** Every size in this standard is in UI units; how many screen px a unit is depends on the player's UI scale and screen (1 px at the pixel-exact 1080p setting, 1.406 px at UI scale 1 on a 1080p screen, 1.875 px at UI scale 1 on 2560x1440: the user's own screen).
- **A unit's health bar on a tooltip:** the fill is the registered gameplay colour, plain and dynamic; no painted fill ("a painted fill would introduce unnecessary tonal variation into an important gameplay indicator"). The trough: 10 screen px outside, a 1 px rim, 8 px of fill, empty #151412, restrained blackened iron and aged brass, no end ornaments; its art is ChatGPT's to make from the shipped original.
- **Measured, then reviewed.** After the user's yes to a candidate's look it is installed, captured empty and with real text and the game's colours, and reported page by page: the mean, the darkest and lightest luminance, the 1st and 99th percentiles, the worst contrast of functional text and of the game's colours (4.5) and of disabled text (3), and the pixels out of range (count, share, place); borders, the groove and the rule are left out where no text stands. A painting outside its limits goes back to ChatGPT for another. If repeated paintings cannot reach the range, the user decides: never a silent correction by script.
- **ChatGPT's order for the stand-ins:** the tooltip's paper, the HUD's paper, the HUD's panel, trade's inset (once with the panel if the art is the same), the Bags stone, the Bags footer, the tracker's heading plate, trade's section plate, trade's name plate. Each request brings the shipped original untouched at its own size (the whole sheet where parts share one), a real capture of where it shows, its own and its drawn size, how it is drawn (three parts, nine parts, tiled, whole), its slice lines and its format.
- **MelloUI's map** keeps its frame, compass, rollers, banner, terrain, parchment perimeter and pins. ChatGPT makes new art for the Layers panel's paper (LP), its section bars (DP) and the footer's paper (LP) in the map's batch; the search field, the slider, the checkboxes and the scroll bar take the shared controls. The terrain is never held to the paper's limits.
- **The Quest Log's zone bar** is a dark plate and stays one (BI inks; 20 high, label N600 13, the count N600 11 in the secondary ink 8 px from the right, the marker's region 12 with 6 px to the words). A bar of dark parchment (the map's layers panel) is another part: sharing a job does not make two bars one material.
- **Closed.** The papers, the stones and the static plates as the third review saw them in the game are approved and locked with the controls: the baked HUD and tooltip paper, trade's inset, the Bags footer and reading stone, the tracker's heading plate and trade's section and name plates. They are variations of one family inside their limits and are not adjusted further to look the same. A feature's own layers over them are still checked in that feature's review.
- **Structural stone.** A text never stands on a frame's structural stone (the chat's, the tracker's, trade's, the Bags window's): it stands on a static plate, a control or a patch of the reading stone.

**The metal of a rim**

A rim's painted light and dark stay, pressed between these three: no resting highlight as bright as a selected rim.

| State | Shadow | Rim | Highlight |
|---|---|---|---|
| Rest | #5A4022 | #92703D | #B69A68 |
| Hover | #87622E | #D0A352 | #E0BD78 |
| Selected | #9C7733 | #E5B75A | #F0D18A |
| Pressed | #5D4528 | #96713D | #AA8953 |
| Disabled | #403C34 | #5E574A | #777064 |

**The iron face behind a label**

Cracks and grain stay, inside these limits (the bevel and the edge not counted): the grounds the contrast of 2.9 was measured against.

| State | Face | Darkest | Lightest |
|---|---|---|---|
| Rest | #282624 | #22201E | #302E2B |
| Hover | #35302A | #2D2924 | #35312B |
| Selected | #46351D | #3B2C19 | #46351D |
| Pressed | #1B1814 | #15120F | #211D18 |
| Disabled | #252423 | #20201F | #2D2B29 |

**The tick box**

The brass-rimmed box stays. A disabled ticked box and a disabled empty one are told apart without their label. No radio button: nothing uses one.

| Part | Colour |
|---|---|
| Unchecked recess | #151412 |
| Checked recess | #252524 |
| Hover recess | #302A20 |
| Pressed recess | #11100F |
| Active checkmark | #E5C88A |
| Disabled recess | #363431 |
| Disabled rim | #5E574A |
| Disabled checkmark | #A99A7A |

**A disabled slider**

Its own art at full alpha, never the resting frame dimmed. The knob at the least and the most stays inside the track, clear of the minus and the plus.

| Part | Colour |
|---|---|
| Trough | #20201E |
| Frame | #5E574A |
| Frame highlight maximum | #777064 |
| Knob | #6B665B |
| Minus/plus symbols | #858073 |

**An input**

Pewter, never a raised brass button. The selection lies behind the selected letters only; focus and selection are two colours.

| Part | Colour |
|---|---|
| Face | #151412 |
| Lightest text-area background | #1D1B19 |
| Resting pewter rim | #665F54 |
| Maximum resting rim highlight | #8B8274 |
| Hover rim | #A98548 |
| Focus accent | #8EC9F4 |
| Caret | #F3EBDD |
| Selection background | #355F80 |
| Selected text | #F3EBDD |
| Disabled rim | #5E574A |
| Disabled face | #1D1B19 |
| Disabled text | #79756C |

**The round close button**

The painted round button stays, 26 and 20 across (a rim of 2 px, 1 to 2 on the small one). Its states are their own pieces, not the whole button lighter or darker. No selected state.

| State | Face | Rim | Cross |
|---|---|---|---|
| Rest | #621B22 | #92703D | #E5C88A |
| Hover | #75232A | #D0A352 | #FFF0C9 |
| Pressed | #421218 | #96713D | #D1B788 |
| Disabled | #393031 | #5E574A | #A99A7A |

**A slot**

Three families (the bags' well, the bars' compact well, the equipment's well), one construction.

| Part | Colour |
|---|---|
| Empty interior | #151412 |
| Ordinary iron edge | #4F4D47 |
| Restrained brass accent | #92703D |
| Selected edge | #E5B75A |
| Focus line | #8EC9F4 |

**An open dropdown**

Closed it is the chip (26 high, 22 compact; label N400 13, 8 px in, an arrow region of 16 with 6 px to the text). Open it is a list on dark stone in a 2 px rim, rows at least 22 high, 8 px in; no frame of its own round an option.

| Part | Colour |
|---|---|
| Selected row | #46351D |
| Hovered row | #35302A |
| Focus | #8EC9F4 |

**The pewter of a recessed control**

An input, the slider's resting frame and an open list's frame. The pieces as approved keep their own stops, which lie inside these.

| State | Shadow | Rim | Highlight |
|---|---|---|---|
| Rest | #403C34 | #665F54 | #8B8274 |
| Hover | #5A4022 | #A98548 | #B69A68 |
| Disabled | #403C34 | #5E574A | #777064 |

**The crimson face behind a label**

For a control's own label in its state. A text in a game colour on crimson is still measured against #78252A (2.9), unless it was tested on the state it stands on.

| State | Face | Darkest | Lightest |
|---|---|---|---|
| Rest | #621B22 | #50151C | #78252A |
| Hover | #75232A | #6A1C23 | #78282E |
| Selected | #78252A | #621B22 | #8C3035 |
| Pressed | #421218 | #350C12 | #55161E |
| Disabled | #393031 | #342B2C | #403738 |

**A recess**

The dark inside of a tick box and of a disabled input.

| Part | Face | Darkest | Lightest |
|---|---|---|---|
| Unchecked tick box | #151412 | #12110F | #1A1917 |
| Checked tick box | #252524 | #20201F | #2B2B29 |
| Disabled tick box | #363431 | #302E2B | #3D3B37 |
| Disabled input | #1D1B19 | #1A1816 | #211F1D |

**A static plate**

A heading's or a section's plate that is not a control (the Quest Tracker's heading 24 high, trade's section 20 and name 22, a bag category 20, the Book's collapsible section bar 20, a chat tab at its feature's height): one iron face with the buttons', a rim of 2 px (1 to 2 on the 20 high ones), its end shapes kept, no second gold rule inside and no extra layer of metal. Its label in its registered role (the tracker's heading TrackerTitle, N600 13, in BI's heading ink; trade's name TradePlayerName, N600 15, in the primary ink: it names a person; a section's and a category's N600 13), centred by eye, at least 8 px in, no shadow. It never looks like a control that is selected for good.

| Part | Colour |
|---|---|
| Face | #242220 |
| Darkest behind text | #1A1918 |
| Lightest behind text | #2D2B28 |
| Rim | #92703D |
| Highest resting highlight | #B69A68 |

**Paper behind text**

One family, Aged Vellum. Where 3.1's table says otherwise, this later ruling stands. The papers are corrected to it; the inks of 2 are not touched, 3.1 is not widened, the Book gets no ink set of its own.

| Surface | Base | Darkest | Lightest |
|---|---|---|---|
| Character Book page | #DEC08D | #D8B781 | #E5C898 |
| HUD and Quest Tracker paper | #DEC08D | #DAB982 | #E5C898 |
| Tooltip paper | #DFC18E | #DAB982 | #E8CC9D |
| Stat box and trade inset | #DFC18E | #D8B781 | #E7CDA0 |
| Bag and map footer | #DFC18E | #D8B781 | #E5C898 |

**Stone behind text**

The control's and the tooltip's stone stay as dark as they are. The fractured stone of a frame is structure: where a text stands on it, the stone there is brought inside the reading surface's limits or the text gets a backing of the reading stone.

| Stone | Base | Darkest | Lightest |
|---|---|---|---|
| Reading surface | #252524 | #171615 | #30302E |
| Control and list stone | #141414 | #0D0D0D | #222221 |
| Tooltip stone | #151412 | #0E0B0C | #22201E |
| Frame stone under a text | #252524 | #171615 | #30302E |

## 5. Layout

The right font in the wrong place still reads badly. Padding is measured from the inner edge a text may use,
not from the art's outermost pixel; in the Book the spine, the carved page edges and the painted borders are
outside it.

| Region | Sideways | Up and down |
|---|---|---|
| Standard tooltip | 12 px | 10 px |
| NPC dialogue scroll | 14 px | 12 px |
| Book narrative region | 14 px | 10 px |
| Book list panel | 10 px | 8 px |
| Chat content viewport | 8 px | 6 px |
| Quest tracker content | 10 px | 8 px |
| Notification content | 10 px | 6 px |
| Standard description block | 8 px | 6 px |
| Compact text plate | 6 px | 3 px |
| Speech bubble | 10 px | 8 px |

| Between | Gap |
|---|---|
| Major window title to content | 12 px |
| Chapter heading to divider | 6 px |
| Divider to first content | 10 px |
| Section heading to content | 6 px |
| Independent content sections | 16 px |
| Paragraph to paragraph | 8 px |
| List name to secondary description | 2 px |
| Icon to associated text | 8 px |
| Checkbox to label | 8 px |
| Tooltip title block to divider | 6 px |
| Tooltip divider to body | 6 px |
| Separate tooltip information groups | 6 px |

| Control | Least height | Text padding |
|---|---|---|
| Standard button | 26 px | 10 px each side |
| Primary button | 30 px | 12 px each side |
| Compact button | 22 px | 6 px each side |
| Game menu button | 32 px | 12 px each side |
| Standard input | 26 px | 8 px each side |
| Compact search field | 22 px | 6 px each side |
| Dropdown | 24 px | 8 px each side |
| Checkbox row | 22 px | 8 px between box and label |
| Text-only tab | 24 px | 8 px each side |
| Standard list row | 22 px | 6 px each side |
| Dense list row | 18 px | 5 px each side |

The Book's painted bookmarks and ribbons keep their size; their labels are fitted inside the art.

| Text | What it does when it is long |
|---|---|
| Window title | Single line; preserve controls and close button clearance |
| Book chapter heading | Up to two lines for genuinely long names |
| Bookmark label | Maximum two lines |
| Ribbon label | Maximum two lines |
| Button label | Single line; expand control where possible |
| Quest title | Wrap; never lose essential quest information |
| Quest narrative | Wrap and scroll |
| NPC dialogue | Wrap and grow or scroll within screen limits |
| Item tooltip name | Wrap to two or more lines if necessary |
| Spellbook entry | Wrap to two lines |
| Player name | Truncation permitted in fixed HUD regions |
| Stat label | Wrap where necessary; preserve the associated value |
| Stat value | Never truncate |
| Currency amount | Never truncate |
| Search placeholder | Truncation permitted |
| Settings description | Wrap and grow vertically |
| Chat message | Wrap naturally |
| Notification title | Up to two lines |
| Notification description | Wrap and expand within the component's limits |

- A cut name (a player's, in a fixed HUD place) is whole in its tooltip. A story and anything a quest needs is
  never cut with dots.
- A label is centred in the usable inside of its button or plate, not in the texture with its transparent rim
  and ornaments; the art's unevenness does not move a text.
- A text beside an icon is centred on the icon. Texts of one column share one anchor. Numbers are right-aligned
  unless their role says centred. A story is left and top.
- A chapter heading is centred on its page's content, not on the Book's window.
- The last correction is by eye, in whole pixels, on a real screenshot: a face's own metrics can sit a text off
  centre while the frame says it is centred.
- A quest's letter has four parts: its title and its meta line fixed, the content scrolling (story, task,
  payment), the buttons fixed. Nothing scrolls under the buttons.
- A row with a picture (the dungeon list) keeps its text on opaque parchment; a long line makes the row taller
  and never runs into the picture.

### The Book's pages

Every chapter uses the same content bounds, measured from the page's usable inside, not from the Book's
whole texture:

| Region | Target |
|---|---|
| Page content | Inside painted page edges, excluding spine and decorative border |
| Heading | Centred on actual page content region |
| Horizontal narrative inset | 14 px from usable content boundary |
| Horizontal list inset | 10 px from usable content boundary |
| General vertical padding | 8–10 px |
| Heading to painted divider | 6 px |
| Divider to content | 10 px |
| Independent sections | 16 px separation |
| Standard list row | 22 px minimum |
| Dense list row | 18 px minimum |
| Icon to associated text | 8 px |
| Scrollbar clearance | 8 px |
| Fixed footer controls to scrolling content | 8 px minimum clear gap |

### Nothing overlaps, nothing is cut

| Case | Rule |
|---|---|
| Text overlapping text | Never acceptable |
| Text overlapping control border | Never acceptable |
| Text hidden underneath fixed footer | Never acceptable |
| Text hidden underneath fixed header | Never acceptable |
| Item name colliding with price or drop chance | Never acceptable |
| Text colliding with scrollbar | Never acceptable |
| Icon covering a required numeric value | Never acceptable |
| Speech bubble covered by NPC prompt | Never acceptable |
| Geographic names overlapping one another | Never acceptable for addon-rendered labels |
| Tooltip outside actual screen bounds | Never acceptable |
| Tooltip covering an unrelated window temporarily | Acceptable when purposeful and non-disruptive |
| Long name ellipsis in fixed HUD | Acceptable only under approved truncation rule |
| Narrative text permanently truncated | Never acceptable |
| Temporary clipping within valid scrolling viewport | Acceptable only when content remains fully reachable and controls are unobstructed |
| Window deliberately opened above game world | Acceptable |
| New persistent overlay covering player character | Never acceptable |

| Between | At least |
|---|---|
| Ordinary icon/text gap | 8 px |
| Compact icon/text gap | 6 px |
| Text to scrollbar | 8 px |
| Scrolling content to fixed footer | 8 px |
| Text to neighbouring numeric column | 8 px |
| Adjacent map labels | 3 px |
| Adjacent compact buttons | 4 px |
| Adjacent normal buttons | 8 px |
| Text to usable window edge | As specified by component padding |
| Tooltip to actual screen edge | 8 px target |
| Interaction prompt to speech bubble | 8 px |

### How exact

| Measured | Tolerance |
|---|---|
| Common list-column anchors | ±1 px |
| Comparable numeric right edges | ±1 px |
| Repeated control dimensions | ±1 px |
| Repeated icon dimensions | ±1 px |
| Intended centred label position | ±1 px, subject to optical inspection |
| Repeated row spacing | ±1 px |
| Major window alignment | ±2 px |
| Border thickness | Within the exact class range from Part E |

One pixel off is still wrong when it visibly breaks a row of buttons or icons.

The per-feature corrections, their order and the states to capture are the work list:
`docs/plans/design-overhaul-corrections.md`.

## 6. Visual QA

How a change to the look is proven. The game is the source of truth; source code is not a review.

1. Capture the feature in the real client at 1920 x 1080 with MelloUI's default settings: every state (empty,
   filled, long strings, hover, selected, disabled, both materials where it has a switch).
2. The design authority gets the real screenshots, labelled, cropped 1:1: no mock-ups, no source, no art files.
3. Its corrections are built by role, material and meaning from this document; a value that is missing is asked
   for and added here, never invented in the module.
4. Capture again; compare before and after; the design authority reviews the after pictures.
5. Repeat until it approves. The first build is never assumed right, and a test is never reported that was not
   run.
6. Edge cases: the longest names, a full list, an empty list, other alphabets (Cyrillic), the smallest and the
   largest window, both materials.

The running record, feature by state through 19 stages, is `docs/plans/design-overhaul-checklist.md`.

### What a review picture has to be

| What | Standard |
|---|---|
| Screen resolution | 1920 × 1080 |
| Crops | Native 1:1, no resizing |
| Full screenshot | Required for placement, collisions and screen boundaries |
| Detail crop | Required for typography, frame and material inspection |
| Scaling | Record actual UI scale and effective screen-pixel sizes |
| Text overrides | Disabled for official default-design review |
| Image editing | No retouching, sharpening or mock-up replacement |
| Material options | Both parchment and dark stone wherever supported |
| Interaction states | Rest, hover, selected, pressed, disabled, focus where applicable |
| Content extremes | Empty, normal and full or overflowing |
| Localisation | English, representative long German strings, Cyrillic |
| World backgrounds | Bright and dark areas where the component appears over scenery |
| Resize support | Minimum, typical and maximum supported dimensions |
| Tooltips | Complete screen placement, including near corners and edges |

### A review's four answers

- **Approved:** everything that applies is met for the state shown.
- **Revision required:** right in substance, with named smaller defects left; the exact corrections follow.
- **Rejected:** a critical defect is left, the build contradicts the standard, or it looks worse than before.
- **Not verified:** the picture does not show the state, the behaviour or the measure asked for.

An approval is for one state. The resting paper tooltip approved says nothing about its stone version, a
long name, an Epic's colour or its place at the screen's edge. A feature is approved when every state it
has is. Priorities: **P1** unreadable, overlapping, cut, hidden or a wrong game colour; **P2** against the
standard (font, material, border, alignment, spacing, state art, colour role); **P3** finish. P3 is still
done; it only never holds up P1 and P2.

| Field | Holds |
|---|---|
| Feature | Name of feature being reviewed |
| Specification | Relevant Part A–F references |
| Submitted screenshot | Exact screenshot filename and revision |
| Previously identified defects | Original screenshot references |
| Corrected items | Corrections verified in the new screenshot |
| Remaining defects | New or unresolved issues |
| Exact next correction | Pixel target, role, colour, material or artwork change |
| Priority | P1, P2 or P3 |
| Missing states | Captures still required |
| Verdict | Approved, Revision required, Rejected or Not verified |

### Type and alignment: checked against

| Point | Passes when |
|---|---|
| Font family | Uses the approved family for its semantic role |
| Font weight | Matches the approved weight; no artificial bold |
| Font size | Matches the specified effective screen-pixel size |
| Case | Preserves game/user text; follows approved casing for addon-authored labels |
| Line spacing | Matches the semantic role without cramped or excessive lines |
| Alignment | Correct horizontal and vertical alignment |
| Optical centring | No visible offset within the actual usable control region |
| Font consistency | No independent unapproved font choices inside modules |
| Narrative | Alegreya Regular for sustained story reading |
| Decorative titles | Cinzel where prescribed; no rounded Fredoka remnants |
| Small functional information | Readable without relying on unusually close inspection |
| Multilingual rendering | Supported glyphs and fallback behaviour without layout breakage |

### Contrast: checked against

| Text | At least |
|---|---|
| Functional text | 4.5:1 |
| Small text | 4.5:1; preferably 7:1 |
| Narrative | 4.5:1; preferably 7:1 |
| Tooltip content | 4.5:1; preferably 7:1 |
| Item-quality text | 4.5:1 |
| Class-coloured names | 4.5:1 |
| Large qualifying headings | 3:1 |
| Nonessential decorative inscriptions | 3:1 |
| Disabled labels | 3:1 internal target |

Measured on the picture as composited. A pair that fails is written down like this and corrected in the
one palette or in the material, never in the module:

| Field | For example |
|---|---|
| Screenshot | F33_bossloot_parchment_v02.png |
| Text role | DungeonLootItemName |
| Gameplay meaning | Rare |
| Material | LP |
| Foreground | #004C96 |
| Darkest sampled background | Actual sampled HEX |
| Measured contrast | Calculated ratio |
| Result | Pass/fail |
| Correction | Approved ink adjustment or material correction |

Sample the text's registered colour (or the inside of a glyph, never an antialiased edge) and the bare
background under the same text. Over the world and for outlined text the number alone is not enough: the
rendered picture is judged. A colour is not accepted because it stands in this document: the tables are
first targets, proven per material in the game.

### Material and border: checked against

| What | Result |
|---|---|
| Parchment | Recognisably one Aged Vellum family |
| Dark stone | Recognisably one Blackened Slate family |
| Crimson | Restrained Oxblood Velvet, not glossy saturated red |
| Iron | Blackened structural metal with controlled bevel |
| Brass | Aged accent; no excessive gold coverage |
| Grain | Within specified limits and never obscuring text |
| Stains | None visibly interfering with reading areas |
| Edge ageing | Restricted to approved perimeter zones |
| Window frame | Correct thickness for class |
| Tooltip edge | Plain 1–2 px worn perimeter |
| Buttons/chips | 2 px common rim unless explicit exception |
| Dividers | Thin and purposeful |
| Corners | Fixed-size and proportionate to component |
| Scrollbars | Slim artwork with sufficient usable interaction region |
| Shadow | Restrained and consistent |
| Resizing | No stretched corners, oversized rivets or visible seams |

More detail does not make an asset better: if it takes reading room or competes with the content, it fails.

### The game's meanings: checked against

| Information | Has to |
|---|---|
| Rare item | Remains recognisably blue |
| Epic item | Remains recognisably purple |
| Legendary item | Remains recognisably orange |
| Common item on parchment | Readable dark ink |
| Class colour | Correct actual class identity |
| Unit reaction | Correct actual reaction |
| Quest difficulty | Correct actual difficulty |
| Completed quest | Completion indicated independently of difficulty |
| Met requirement | Ordinary readable information |
| Unmet requirement | Correct red failure state |
| Positive stat change | Positive green |
| Negative stat change | Negative red |
| Chat message | Correct channel meaning |
| Currency | Correct denominations |
| Loot drop chance | Neutral numeric information |
| Favourite star | Correct marked/unmarked state |
| Disabled control | Clearly unavailable but still readable |
| Selected quality-coloured item | Quality colour retained |
| Offline/dead player | Correct state takes precedence where appropriate |

A handsome picture with a wrong game meaning is rejected as P1.

### A control's states and the material switch

A control keeps its text's place, its font size and its usable shape in every state (the Book's selected
bookmark and ribbon are the one exception, and even they keep their baseline and their neighbours). A
hover that looks selected fails; so does a selection that goes when the pointer leaves.

| Property | May it change with the material? |
|---|---|
| Background material | Yes |
| Edge material | Yes |
| Text colour | Yes |
| Gameplay colour adaptation | Yes |
| Shadow/outline treatment | Yes |
| Divider colour | Yes |
| Font family | No |
| Font weight | No |
| Font size | No |
| Text alignment | No |
| Content padding | No |
| Icon size | No |
| Text wrapping | No, for identical data and dimensions |
| Control positions | No |
| Viewport dimensions | No |
| Selected gameplay state | No |
| Scroll position | Should remain stable where the switch is applied live |

### Rules that are never traded away

- Exactly three default font families: Cinzel, Alegreya and Noto Sans.
- One parchment family, one stone family and one crimson cloth family.
- Semantic typography and colours resolved centrally.
- World of Warcraft item quality, class, reaction, difficulty and gameplay meanings remain intact.
- Parchment and dark-stone variants remain geometrically identical.
- No unintended overlapping, clipped, inaccessible or unreadable information.
- No independent font shrinking to compensate for inadequate layout.
- Slim functional frames with fixed ornamental corners.
- Existing Character Book and seamless Map artwork preserved.
- No new permanent obstruction of the player's character.
- Every supported interaction state remains visually distinguishable.
- Nothing is considered finished without real in-game visual review.

### Type: accepted when

- [ ] Only Cinzel, Alegreya and Noto Sans are used by the default MelloUI design.
- [ ] Every visible text element references an approved semantic typography role.
- [ ] Fredoka is no longer visible in the default interface.
- [ ] All primary Book chapter headings follow the same hierarchy.
- [ ] Tooltip names preserve original game capitalisation.
- [ ] Tooltip typography is identical across parchment and stone variants.
- [ ] Quest narrative uses Alegreya Regular rather than full-passage italic.
- [ ] Item names, rarity colours, class colours and game meanings remain recognisable.
- [ ] Every button and plate label is optically centred.
- [ ] All comparable numerical columns are correctly right-aligned.
- [ ] No text touches borders, ornamentation or adjacent icons.
- [ ] No text overlaps another label, button or content region.
- [ ] No narrative text is clipped or hidden underneath controls.
- [ ] No functional text uses unapproved font shrinking.
- [ ] Hovering, selecting and pressing controls does not shift label positions.
- [ ] Long item names, quest names and localised strings have been tested.
- [ ] Cyrillic text and supported fallback alphabets have been tested.
- [ ] World-space text remains legible against bright and dark environments.
- [ ] The existing painted Book artwork has been preserved.
- [ ] Real 1920×1080 screenshots have been reviewed by the visual design authority.

### Colour: accepted when

- [ ] All eight original materials have the correct semantic colour profile.
- [ ] Map cartography and picture captions use their dedicated rendering profiles.
- [ ] No conclusions from the original default World Map remain in the implementation.
- [ ] Light and dark parchment have independently resolved text colours.
- [ ] Common and Priest white correctly become dark ink on parchment.
- [ ] Rare blue, Epic purple and Legendary orange remain recognisable on every applicable material.
- [ ] All nine class colours are implemented.
- [ ] All four unit reaction colours are implemented.
- [ ] All five quest difficulty colours are implemented.
- [ ] All ten specified chat channels use their proper colours.
- [ ] Quest difficulty and quest completion remain independent.
- [ ] Item quality colours remain unchanged when rows are selected or hovered.
- [ ] Dungeon drop percentages remain neutral and right-aligned.
- [ ] Dungeon picture captions have sufficient dark backing.
- [ ] Dungeon list text does not disappear into its picture band.
- [ ] Quest letter narrative uses primary ink without shadow or outline.
- [ ] Task and payment headings use SectionAccentText rather than WarningText.
- [ ] Map footer hints and coordinates use the correct hierarchy.
- [ ] Map unavailable-layer rows remain readable.
- [ ] Coin icons retain their metallic appearance.
- [ ] Disabled controls do not use arbitrary text-alpha reduction.
- [ ] World-space text uses the specified outline treatment.
- [ ] Engraved text uses only the permitted single hard shadow.
- [ ] No important text relies exclusively on colour to communicate completion or availability.
- [ ] Contrast is checked against actual textured backgrounds.
- [ ] Real in-game screenshots have been visually approved.

### Material and border: accepted when

- [ ] All parchment assets belong to the Aged Vellum family.
- [ ] Each parchment variant stays within its specified text-area brightness limits.
- [ ] No distinct stains or excessive grain appear behind readable text.
- [ ] Tooltip parchment has a restrained worn edge.
- [ ] Dark stone variants belong to the Blackened Slate family.
- [ ] Dark stone grain does not compete with text.
- [ ] Dark and parchment variants preserve identical content geometry.
- [ ] Translucent backgrounds pass contrast checks after compositing.
- [ ] Crimson cloth uses the approved Oxblood Velvet range.
- [ ] Cloth folds do not interfere with window titles or button labels.
- [ ] Ordinary metallic structures use blackened iron.
- [ ] Aged brass is restrained and polished gold is reserved for emphasis.
- [ ] Scroll rollers and their wooden material remain intact.
- [ ] Ordinary frame thicknesses match their element class.
- [ ] Corner ornaments remain fixed-size when windows resize.
- [ ] Stretchable rails preserve their width and material texture.
- [ ] Tooltips have no ornate corner caps or decorative title diamonds.
- [ ] Buttons, chips and inputs use consistent thin rims.
- [ ] Item wells maximise the usable icon area.
- [ ] List rows do not have unnecessary individual frames.
- [ ] Dividers use the specified thickness and material-specific colours.
- [ ] Scrollbars are visually slim and have adequate interaction areas.
- [ ] Window shadows remain restrained.
- [ ] Rest, hover, selected, pressed, disabled and focus states are distinguishable.
- [ ] Selected Book bookmarks retain their intended silhouette.
- [ ] Disabled controls remain readable.
- [ ] Material switching does not shift labels, icons or buttons.
- [ ] The personal cast bar follows the approved resource-cluster alignment.
- [ ] Protected Character Book artwork remains intact.
- [ ] Protected seamless Map artwork remains intact.
- [ ] Unobserved interaction states have been captured and reviewed.
- [ ] Actual textured surfaces have passed contrast verification.
- [ ] Final real 1920×1080 screenshots have been visually approved.

### Measuring a material

At the game's own resolution, on the real texture:

| Check | How |
|---|---|
| Nominal base colour | Sample an unobstructed central material region |
| Darkest background | Inspect the darkest actual texture pixels underneath the intended text area |
| Lightest background | Inspect the lightest actual texture pixels underneath the intended text area |
| Grain strength | Compare local brightness and RGB variation |
| Edge thickness | Measure native screen pixels perpendicular to the rail |
| Corner footprint | Measure its maximum width and height |
| Scaling | Compare the same component at small and large dimensions |
| Transparency | Test against both bright and dark world scenery |
| Control states | Capture the same component in every supported state |
| Readability | Apply Part D contrast targets and inspect the rendered text visually |

A colour range alone proves nothing on a texture: one dark patch under a blue item name fails the
surface. A text colour that misses its contrast on the darkest allowed spot is reported (the text's
colour, the background's colour, the real screenshot) and corrected by the design authority, so no module
grows a colour of its own.
