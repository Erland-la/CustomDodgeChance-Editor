dofile(ModPath .. "lua/core.lua")

-- Edit the game's real dodge value tables right after they are created.
Hooks:PostHook(UpgradesTweakData, "init", "CustomDodge_UpgradesInit", function(self)
	CustomDodge:ApplyUpgrades(self)
end)
