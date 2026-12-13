dofile(ModPath .. "lua/core.lua")

-- The game's own formula (skill_dodge_chance) is left untouched. It now reads
-- the edited tables from tweak_data.upgrades.values.player, so:
--   passive_dodge_chance = chosen value, every other skill dodge table = 0.
-- Since the upgrade only counts if the player owns the skill, upgrade_value is
-- told to always return the edited value, so it works without any skills.
-- Armor dodge is zeroed here, base dodge in core.lua (DODGE_INIT) and
-- temporary/smoke dodge in playerdamage.lua. Nothing stacks.

local orig_upgrade_value = PlayerManager.upgrade_value
local orig_body_armor_value = PlayerManager.body_armor_value

CustomDodge.orig_upgrade_value = orig_upgrade_value
CustomDodge.orig_body_armor_value = orig_body_armor_value

local ZERO_KEYS = {
	run_dodge_chance = true,
	crouch_dodge_chance = true,
	on_zipline_dodge_chance = true,
	tier_dodge = true,
	tier_dodge_chance = true, -- Burglar perk (read by VanillaHUD+ panel)
}

function PlayerManager:upgrade_value(category, upgrade, default)
	if category == "player" and CustomDodge.settings.enabled then
		if upgrade == "passive_dodge_chance" then
			return CustomDodge:GetValue()
		elseif ZERO_KEYS[upgrade] then
			return 0
		elseif type(upgrade) == "string" and upgrade:sub(-12) == "_dodge_addend" then
			return 0 -- Crook perk armor addend
		elseif upgrade == "detection_risk_add_dodge_chance" then
			return default
		end
	elseif category == "team" and upgrade == "crew_add_dodge" and CustomDodge.settings.enabled then
		return 0
	end
	return orig_upgrade_value(self, category, upgrade, default)
end

function PlayerManager:body_armor_value(category, ...)
	if category == "dodge" and CustomDodge.settings.enabled then
		return 0
	end
	return orig_body_armor_value(self, category, ...)
end

-- Some HUDs read dodge straight from the upgrade tables using the skill level.
-- Make that level point at the edited value (and 0 for the other dodge tables).
local orig_upgrade_level = PlayerManager.upgrade_level

function PlayerManager:upgrade_level(category, upgrade, ...)
	if category == "player" and CustomDodge.settings.enabled then
		if upgrade == "passive_dodge_chance" then
			return 1
		elseif ZERO_KEYS[upgrade] then
			return 0
		end
	end
	return orig_upgrade_level(self, category, upgrade, ...)
end
