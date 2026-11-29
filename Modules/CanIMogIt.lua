--------------------------------------------------------------------------------
-- MelloUI - Can I Mog It? compatibility (2.1.103, the public API's next stage: docs/plans/public-api.md)
--
-- Can I Mog It? (TorelTwiddler, CurseForge can-i-mog-it; no licence in its repository: All Rights Reserved -- nothing
-- of it copied, only its public calls used) marks the items you can learn the look of. In bags it walks the game's own
-- bag windows (ContainerFrameCombinedBags, ContainerFrameContainer), so MelloUI's bag window and bank, which stand in
-- for them, had no marks. Its plugins for other bag addons (LiteBag's) use two of its globals, the same two here:
--   CIMI_AddToFrame(button, ContainerFrame_CIMIUpdateIcon)   its overlay made on the button (once; its own frame)
--   ContainerFrame_CIMIUpdateIcon(button.CanIMogItOverlay)  the mark worked out again (it reads the button's
--                                                            GetSlotAndBagID: ours are the game's
--                                                            ContainerFrameItemButtonTemplate, read as the game's)
-- on every item button MelloUI's bag window shows (MelloUI_API.BagButtons), each time the window lays its slots out
-- again (the API's BAG_BUTTONS_CHANGED: an open, a bag change, a sort). Its marks are its own frames on our buttons.
-- The Addons page's switch (Use with MelloUI): off, none are handed over. Nothing at login but the callback.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI

local CIMI = {}
MelloUI.CanIMogItCompat = CIMI   -- (the tests, the Addons page's part check)

-- its two public calls there (it loaded, and a version that has them)
function CIMI.Ready()
	return type(rawget(_G, "CIMI_AddToFrame")) == "function"
		and type(rawget(_G, "ContainerFrame_CIMIUpdateIcon")) == "function"
end

-- every shown item button of ours: its overlay made once, its mark worked out again; the count handed over
function CIMI.Update()
	local I = MelloUI.Integrations
	if I and I.Use and not I.Use("CanIMogIt") then
		return 0
	end
	local api = MelloUI.PublicAPI and MelloUI.PublicAPI.BagButtons
	if not (api and CIMI.Ready()) then
		return 0
	end
	local add, update = rawget(_G, "CIMI_AddToFrame"), rawget(_G, "ContainerFrame_CIMIUpdateIcon")
	local n = 0
	for _, e in ipairs(api()) do
		local b = e.button
		pcall(add, b, update)
		local overlay = rawget(b, "CanIMogItOverlay")
		if overlay then
			pcall(update, overlay)
			n = n + 1
		end
	end
	return n
end

-- (the API missing -- a /reload after an update made while the game runs cannot open its new file -- nothing)
if MelloUI.PublicAPI then
	MelloUI.PublicAPI.RegisterCallback("CanIMogIt compatibility", "BAG_BUTTONS_CHANGED", CIMI.Update)
end
