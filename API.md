# MelloUI public API

For addon authors. MelloUI replaces the game's action bars, unit frames and group frames with its own. The game's
frames are still there but hidden, so an addon that draws on `ActionButton1` or `PlayerFrame` draws on something nobody
sees. `MelloUI_API` tells you which frames are on the screen instead.

Add `## OptionalDeps: MelloUI` to your `.toc` and read the API at `PLAYER_LOGIN` or later:

```lua
local MelloUI_API = MelloUI_API
if MelloUI_API and MelloUI_API.API_VERSION >= 1 then
    -- ...
end
```

The table is read-only. `API_VERSION` is `1`; additions may raise it, a change that breaks a contract would get a new
name instead.

## Functions

| Function | Result |
|---|---|
| `StandIn(nameOrFrame)` | MelloUI's frame standing in for a game frame, by its global name or the frame itself (`"ActionButton5"` gives `MelloUIActionBar1Button5`, `"PlayerFrame"` gives `MelloUIPlayerFrame`; the stance, pet and possess buttons too, such as `"PetActionButton3"`), or `nil` while the game's own frame is in use |
| `ActionButtons()` | A new list of MelloUI's action buttons now: Action Bars 1-8 while MelloUI's bars are on, and the controller bars' display buttons while those show. Empty while the game's own bars are in use |
| `ActionSlot(button)` | The action slot a button shows now (its page and ID, read like the game's `CalculateAction`), or `nil, "empty-slot"` |
| `UnitFrame(unit)` | `frame, healthBar, powerBar, portrait` of MelloUI's frame for `"player"`, `"target"`, `"targettarget"`, `"focus"`, `"focustarget"` or `"pet"`, or `nil` while the game's own frame is in use. A part may be `nil` |
| `GroupFrames()` | A new list of `{ unit, frame, healthBar, powerBar, kind }` for MelloUI's shown party and raid frames (`kind` is `"party"` or `"raid"`) |
| `BagButtons()` | A new list of `{ button, bag, slot, view }` for the item buttons MelloUI's bag window and bank show now (`view` is `"bags"` or `"bank"`). They are the game's `ContainerFrameItemButtonTemplate`, so `button:GetBagID()` and `button:GetID()` read as on the game's |
| `IsOn(part)` | Whether MelloUI's own frames stand in now: `"actions"`, `"unitframes"`, `"groupframes"`, or `"bags"` (its bag window or bank showing) |
| `RegisterCallback(owner, event, func)` | Calls `func(event)` on the next frame after MelloUI's frames change. One callback per owner and event; registering again replaces it. Returns `true` when taken |
| `UnregisterCallback(owner [, event])` | Removes that owner's callback for one event, or for all |
| `GetAddonVersion()` | MelloUI's version string |

Events:

- `ACTION_BUTTONS_CHANGED`: MelloUI's bars came, went or were built again (ask `ActionButtons()` again).
- `UNIT_FRAMES_CHANGED`: a unit frame of MelloUI's came or went.
- `GROUP_FRAMES_CHANGED`: the group frames were laid out again or switched between MelloUI's and the game's.
- `BAG_BUTTONS_CHANGED`: MelloUI's bag window or bank laid out its slots again (ask `BagButtons()` again).

Several changes in one frame call each callback once. A callback that raises an error goes to the error handler and does
not stop the others.

## Rules

- MelloUI's buttons and unit frames are secure frames. Never move, resize, show or hide them, and never change their
  attributes. Out of combat this would fight MelloUI's layout; in combat it is blocked and taints.
- Write no fields onto MelloUI's frames. Draw your own regions or frames on them, the way you would on the game's.
- Lists are made per call. Keep what you need and ask again after a callback, not every frame.
- Any answer can be `nil`: MelloUI's part may be switched off, or the game's own frame in use.

## Example: numbers on the action buttons

```lua
local function Draw()
    if not MelloUI_API then return end
    for _, button in ipairs(MelloUI_API.ActionButtons()) do
        local slot = MelloUI_API.ActionSlot(button)
        -- draw your text for `slot` on `button`, as you do on the game's buttons
    end
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
    if MelloUI_API then
        MelloUI_API.RegisterCallback("MyAddon", "ACTION_BUTTONS_CHANGED", Draw)
    end
    Draw()
end)
```

## Example: following the game's frame by name

If your addon already knows the game's frames, ask for the one standing in:

```lua
local frame = MelloUI_API and MelloUI_API.StandIn("TargetFrame") or TargetFrame
```

Questions or requests: the MelloUI GitHub issues (github.com/MelloCro/MelloUI) or its Discord.
