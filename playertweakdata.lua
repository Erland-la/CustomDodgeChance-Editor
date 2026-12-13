dofile(ModPath .. "lua/core.lua")

Hooks:PostHook(PlayerTweakData, "init", "CustomDodge_PlayerTweakInit", function(self)
	if self.damage then
		CustomDodge.orig_dodge_init = self.damage.DODGE_INIT or 0
		self.damage.DODGE_INIT = CustomDodge.settings.enabled and 0 or CustomDodge.orig_dodge_init
	end
end)
