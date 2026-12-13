-- Shared core: settings, saving/loading and tweak-data handling.
-- Loaded by every hook script; only initialises once.
if _G.CustomDodge then
	return
end

_G.CustomDodge = {
	path = ModPath,
	save_path = SavePath .. "custom_dodge.txt",
	menu_id = "custom_dodge_menu",
	settings = {
		enabled = true,
		dodge_chance = 50, -- percent, 0 - 101
		show_hud = false, -- own text indicator; VanillaHUD+ panel is supported natively
		hud_x = 2,  -- percent of screen width
		hud_y = 50, -- percent of screen height
	},
}

function CustomDodge:Clamp()
	local v = tonumber(self.settings.dodge_chance) or 0
	v = math.floor(v + 0.5)
	self.settings.dodge_chance = math.max(0, math.min(101, v))
end

function CustomDodge:Save()
	self:Clamp()
	local file = io.open(self.save_path, "w")
	if file then
		file:write(json.encode(self.settings))
		file:close()
	end
end

-- Diagnostic: writes every dodge component to saves/custom_dodge_dump.txt
-- (and the BLT log) so we can see which one a HUD reads twice.
function CustomDodge:Dump()
	local lines = {}
	local function add(...)
		local parts = {}
		for i = 1, select("#", ...) do
			parts[#parts + 1] = tostring((select(i, ...)))
		end
		lines[#lines + 1] = table.concat(parts, " ")
	end
	local function try(label, f)
		local ok, res = pcall(f)
		add(label, ok and res or ("ERROR: " .. tostring(res)))
	end

	local pm = managers and managers.player
	add("== Custom Dodge dump ==")
	add("enabled", self.settings.enabled, "slider", self.settings.dodge_chance)
	if not pm then
		add("managers.player not available (open this in a heist)")
	else
		try("DODGE_INIT now", function() return tweak_data.player.damage.DODGE_INIT end)
		try("DODGE_INIT original", function() return self.orig_dodge_init end)
		try("armor dodge (modded)", function() return pm:body_armor_value("dodge") end)
		try("armor dodge (original)", function() return self.orig_body_armor_value(pm, "dodge") end)
		try("skill_dodge_chance(stand)", function() return pm:skill_dodge_chance(false, false, false) end)
		try("skill_dodge_chance(run)", function() return pm:skill_dodge_chance(true, false, false) end)
		try("skill_dodge_chance(crouch)", function() return pm:skill_dodge_chance(false, true, false) end)
		try("skill_dodge_chance(zipline)", function() return pm:skill_dodge_chance(false, false, true) end)
		for _, key in ipairs({ "passive_dodge_chance", "run_dodge_chance", "crouch_dodge_chance",
			"on_zipline_dodge_chance", "tier_dodge" }) do
			try("upgrade_value " .. key .. " (modded)", function() return pm:upgrade_value("player", key, 0) end)
			try("upgrade_value " .. key .. " (original)", function() return self.orig_upgrade_value(pm, "player", key, 0) end)
		end
		try("temporary dodge", function() return tostring(pm:player_unit():character_damage()._temporary_dodge_t) end)
	end
	local p = tweak_data and tweak_data.upgrades and tweak_data.upgrades.values and tweak_data.upgrades.values.player
	if p then
		for _, key in ipairs({ "passive_dodge_chance", "run_dodge_chance", "crouch_dodge_chance", "on_zipline_dodge_chance" }) do
			try("table " .. key, function() return table.concat(p[key] or {}, ", ") end)
		end
	end

	-- Which other dodge-related mods/globals exist, and what they contain.
	for k, v in pairs(_G) do
		if type(k) == "string" and k ~= "CustomDodge" and k:lower():find("dodge") then
			add("global", k, type(v))
			if type(v) == "table" then
				local names = {}
				for kk, vv in pairs(v) do
					names[#names + 1] = tostring(kk) .. ":" .. type(vv)
				end
				table.sort(names)
				add("  keys:", table.concat(names, ", "))
				if type(v.settings) == "table" then
					for sk, sv in pairs(v.settings) do
						add("  setting", sk, sv)
					end
				end
			end
		end
	end

	local text = table.concat(lines, "\n")
	log("[CustomDodge]\n" .. text)
	local file = io.open(SavePath .. "custom_dodge_dump.txt", "w")
	if file then
		file:write(text)
		file:close()
	end
end

function CustomDodge:Load()
	local file = io.open(self.save_path, "r")
	if file then
		local ok, data = pcall(json.decode, file:read("*all"))
		file:close()
		if ok and type(data) == "table" then
			for k, v in pairs(data) do
				self.settings[k] = v
			end
		end
	end
	self:Clamp()
end

-- Writes the chosen value into the game's normal dodge tables
-- (tweak_data.upgrades.values.player.*). The values are plain fractions:
-- 0.05 = 5%, 0.50 = 50%, 1.00 = 100%, 1.01 = 101% (always dodge).
-- The original tables are backed up and restored when the mod is disabled.
local DODGE_KEYS = {
	"passive_dodge_chance",
	"run_dodge_chance",
	"crouch_dodge_chance",
	"on_zipline_dodge_chance",
	"detection_risk_add_dodge_chance",
}

function CustomDodge:GetValue()
	return (tonumber(self.settings.dodge_chance) or 0) / 100
end

function CustomDodge:ApplyUpgrades(upgrades)
	upgrades = upgrades or (tweak_data and tweak_data.upgrades)
	local p = upgrades and upgrades.values and upgrades.values.player
	if not p then
		return
	end
	self.upgrades_ref = upgrades

	if not self.orig_values then
		self.orig_values = {}
		for _, key in ipairs(DODGE_KEYS) do
			self.orig_values[key] = p[key] ~= nil and deep_clone(p[key]) or false
		end
	end

	if self.settings.enabled then
		local v = self:GetValue()
		p.passive_dodge_chance = { v, v, v }
		p.run_dodge_chance = { 0 }
		p.crouch_dodge_chance = { 0, 0 }
		p.on_zipline_dodge_chance = { 0 }
		p.detection_risk_add_dodge_chance = { { 0, 3, "below", 35, 0 } }
	else
		for _, key in ipairs(DODGE_KEYS) do
			local orig = self.orig_values[key]
			if orig ~= nil then
				p[key] = orig ~= false and deep_clone(orig) or nil
			end
		end
	end
end

-- The vanilla base dodge (DODGE_INIT) is zeroed while the mod is enabled so
-- the only dodge left is ours; it is restored when the mod is switched off.
function CustomDodge:ApplyTweak()
	self:ApplyUpgrades()

	local damage = tweak_data and tweak_data.player and tweak_data.player.damage
	if damage then
		if self.orig_dodge_init == nil then
			self.orig_dodge_init = damage.DODGE_INIT or 0
		end
		damage.DODGE_INIT = self.settings.enabled and 0 or self.orig_dodge_init
	end
end

-- Built-in on-screen indicator (does not depend on any other HUD mod).
-- Shows the real in-game total: base + armor + skill dodge.
function CustomDodge:GetDisplayValue()
	local ok, value = pcall(function()
		local pm = managers.player
		local init = (tweak_data.player.damage.DODGE_INIT or 0)
		local armor = pm:body_armor_value("dodge") or 0
		local skill = pm:skill_dodge_chance(false, false, false) or 0
		return init + armor + skill
	end)
	if not ok or type(value) ~= "number" then
		value = self:GetValue()
	end
	return math.floor(value * 100 + 0.5)
end

function CustomDodge:UpdateHud()
	self:SyncHudList()
	local text = self._hud_text
	if not text or not alive(text) then
		return
	end
	pcall(function()
		local panel = text:parent()
		if not self.settings.show_hud then
			text:set_visible(false)
			return
		end
		text:set_visible(true)
		text:set_text("Dodge: " .. self:GetDisplayValue() .. "%")
		local _, _, w, h = text:text_rect()
		text:set_size(w, h)
		text:set_x(panel:w() * (self.settings.hud_x / 100))
		text:set_y(panel:h() * (self.settings.hud_y / 100))
	end)
end

function CustomDodge:CreateHud()
	local ok, err = pcall(function()
		local hud = managers.hud:script(PlayerBase.PLAYER_INFO_HUD_PD2)
		if not hud or not hud.panel then
			return
		end
		if self._hud_text and alive(self._hud_text) then
			self._hud_text:parent():remove(self._hud_text)
		end
		local params = {
			name = "custom_dodge_text",
			text = "Dodge: 0%",
			font_size = (tweak_data.hud and tweak_data.hud.small_font_size) or 20,
			color = Color.white,
			layer = 100,
		}
		if tweak_data.hud and tweak_data.hud.medium_font then
			params.font = tweak_data.hud.medium_font
		end
		self._hud_text = hud.panel:text(params)
		self:UpdateHud()
		if DelayedCalls then
			DelayedCalls:Add("CustomDodge_AutoDump", 6, function()
				pcall(function() CustomDodge:Dump() end)
				CustomDodge:UpdateHud()
			end)
		end
	end)
	if not ok then
		log("[CustomDodge] CreateHud failed: " .. tostring(err))
	end
end

-- VanillaHUD Plus compatibility ("%Dodge" panel = HUDList.TotalDodgeChanceBuff).
-- That panel sums several separate sources and is only created after a buff
-- event, so it either vanished or double counted. We make it show exactly the
-- slider value and make sure the panel exists.
function CustomDodge:PatchHudList()
	local cls = HUDList and HUDList.TotalDodgeChanceBuff
	if not cls or cls._custom_dodge_patched then
		return
	end
	local orig_update_value = cls._update_value
	local base = cls.super and cls.super.super

	cls._update_value = function(item, ...)
		if not CustomDodge.settings.enabled or not base then
			return orig_update_value(item, ...)
		end
		local value = CustomDodge:GetValue()
		item:_set_text(string.format("%.0f%%", math.max(value * 100, 0)))
		if value <= 0 then
			base.deactivate(item, "nil")
		else
			base.activate(item, "nil")
		end
	end
	cls._custom_dodge_patched = true
end

function CustomDodge:SyncHudList()
	pcall(function()
		self:PatchHudList()
		local hl = managers and managers.hudlist
		local buff_list = hl and hl:list("buff_list")
		if not buff_list then
			return
		end
		local item = buff_list:item("total_dodge_chance")
		if not item and self.settings.enabled then
			-- Create the panel even if the game never fired a dodge buff event.
			hl:_buff_event("activate", "movement_dodge", {})
			item = buff_list:item("total_dodge_chance")
		end
		if item then
			item:_update_value()
		end
	end)
end

CustomDodge:Load()
