dofile(ModPath .. "lua/core.lua")

Hooks:Add("LocalizationManagerPostInit", "CustomDodge_Localization", function(loc)
	loc:load_localization_file(CustomDodge.path .. "loc/english.txt")
end)

Hooks:Add("MenuManagerSetupCustomMenus", "CustomDodge_SetupMenus", function(menu_manager, nodes)
	MenuHelper:NewMenu(CustomDodge.menu_id)
end)

Hooks:Add("MenuManagerInitialize", "CustomDodge_Callbacks", function(menu_manager)
	MenuCallbackHandler.custom_dodge_toggle = function(self, item)
		CustomDodge.settings.enabled = (item:value() == "on")
		CustomDodge:ApplyTweak()
		CustomDodge:UpdateHud()
		CustomDodge:Save()
	end

	MenuCallbackHandler.custom_dodge_show_hud = function(self, item)
		CustomDodge.settings.show_hud = (item:value() == "on")
		CustomDodge:UpdateHud()
		CustomDodge:Save()
	end

	MenuCallbackHandler.custom_dodge_hud_x = function(self, item)
		CustomDodge.settings.hud_x = item:value()
		CustomDodge:UpdateHud()
		CustomDodge:Save()
	end

	MenuCallbackHandler.custom_dodge_hud_y = function(self, item)
		CustomDodge.settings.hud_y = item:value()
		CustomDodge:UpdateHud()
		CustomDodge:Save()
	end

	MenuCallbackHandler.custom_dodge_dump = function(self, item)
		CustomDodge:Dump()
	end

	MenuCallbackHandler.custom_dodge_chance = function(self, item)
		CustomDodge.settings.dodge_chance = item:value()
		CustomDodge:Clamp()
		CustomDodge:ApplyTweak()
		CustomDodge:UpdateHud()
		CustomDodge:Save()
	end
end)

Hooks:Add("MenuManagerPopulateCustomMenus", "CustomDodge_PopulateMenus", function(menu_manager, nodes)
	MenuHelper:AddToggle({
		id = "custom_dodge_enabled",
		title = "custom_dodge_enabled_title",
		desc = "custom_dodge_enabled_desc",
		callback = "custom_dodge_toggle",
		value = CustomDodge.settings.enabled,
		menu_id = CustomDodge.menu_id,
		priority = 100,
	})

	MenuHelper:AddSlider({
		id = "custom_dodge_chance_slider",
		title = "custom_dodge_chance_title",
		desc = "custom_dodge_chance_desc",
		callback = "custom_dodge_chance",
		value = CustomDodge.settings.dodge_chance,
		min = 0,
		max = 101,
		step = 1,
		show_value = true,
		menu_id = CustomDodge.menu_id,
		priority = 90,
	})

	MenuHelper:AddToggle({
		id = "custom_dodge_show_hud_toggle",
		title = "custom_dodge_show_hud_title",
		desc = "custom_dodge_show_hud_desc",
		callback = "custom_dodge_show_hud",
		value = CustomDodge.settings.show_hud,
		menu_id = CustomDodge.menu_id,
		priority = 85,
	})

	MenuHelper:AddSlider({
		id = "custom_dodge_hud_x_slider",
		title = "custom_dodge_hud_x_title",
		desc = "custom_dodge_hud_x_desc",
		callback = "custom_dodge_hud_x",
		value = CustomDodge.settings.hud_x,
		min = 0, max = 100, step = 1,
		show_value = true,
		menu_id = CustomDodge.menu_id,
		priority = 84,
	})

	MenuHelper:AddSlider({
		id = "custom_dodge_hud_y_slider",
		title = "custom_dodge_hud_y_title",
		desc = "custom_dodge_hud_y_desc",
		callback = "custom_dodge_hud_y",
		value = CustomDodge.settings.hud_y,
		min = 0, max = 100, step = 1,
		show_value = true,
		menu_id = CustomDodge.menu_id,
		priority = 83,
	})

	MenuHelper:AddButton({
		id = "custom_dodge_dump_button",
		title = "custom_dodge_dump_title",
		desc = "custom_dodge_dump_desc",
		callback = "custom_dodge_dump",
		menu_id = CustomDodge.menu_id,
		priority = 80,
	})
end)

Hooks:Add("MenuManagerBuildCustomMenus", "CustomDodge_BuildMenus", function(menu_manager, nodes)
	nodes[CustomDodge.menu_id] = MenuHelper:BuildMenu(CustomDodge.menu_id)
	MenuHelper:AddMenuItem(nodes.blt_options, CustomDodge.menu_id, "custom_dodge_menu_title", "custom_dodge_menu_desc")
end)
