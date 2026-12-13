dofile(ModPath .. "lua/core.lua")

-- Create the dodge indicator whenever the player HUD is built.
Hooks:PostHook(HUDManager, "_setup_player_info_hud_pd2", "CustomDodge_HudSetup", function(self)
	CustomDodge:CreateHud()
end)

-- VanillaHUD+ creates its HUDList slightly after the player HUD; sync a bit later
-- (and once more, in case the first try was too early).
Hooks:PostHook(HUDManager, "_setup_player_info_hud_pd2", "CustomDodge_HudListSync", function(self)
	CustomDodge:PatchHudList()
	if DelayedCalls then
		DelayedCalls:Add("CustomDodge_SyncHudList1", 1.5, function() CustomDodge:SyncHudList() end)
		DelayedCalls:Add("CustomDodge_SyncHudList2", 6, function() CustomDodge:SyncHudList() end)
	end
end)
