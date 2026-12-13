dofile(ModPath .. "lua/core.lua")

-- Temporary dodge buffs (self._temporary_dodge_t) and smoke-screen dodge are
-- applied inside the damage functions on top of the normal dodge value.
-- While the mod is enabled we hide them for the duration of the call so they
-- can't stack with the custom value.

local function without_bonus_dodge(self, orig, ...)
	if not CustomDodge.settings.enabled then
		return orig(self, ...)
	end

	local pm = managers.player
	local saved_temp = self._temporary_dodge_t
	local saved_smoke = pm and pm._smoke_screen_effects

	self._temporary_dodge_t = nil
	if pm then
		pm._smoke_screen_effects = {}
	end

	local result = table.pack(pcall(orig, self, ...))

	self._temporary_dodge_t = saved_temp
	if pm then
		pm._smoke_screen_effects = saved_smoke
	end

	if not result[1] then
		error(result[2])
	end
	return unpack(result, 2, result.n)
end

for _, name in ipairs({ "damage_bullet", "damage_melee" }) do
	local orig = PlayerDamage[name]
	if orig then
		PlayerDamage[name] = function(self, ...)
			return without_bonus_dodge(self, orig, ...)
		end
	end
end
