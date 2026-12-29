-- Each topic lists test file stems, including their underscore-separated
-- subtopics. Overlap is intentional. Quick uses exact files to stay small.
local topics = {
    core = "boot harness groups config registry settings codec storage embedded_lib preset unit_profiles macro_migration",
    units = "blizzard boss_frames focus frame frames player pet target unit portrait elite classification class_icon "
        .. "away_badge hover_highlight hidden_events prebuild ping same_person testmode tap_denied",
    focus = "focus player_hide_in_group target_highlight raid_cell_states",
    party = "party group fade_group player_hide_in_group target_highlight raid_party join_in_combat_auras",
    auras = "aura auras buff_caster_border weapon_enchants dispel countdown_flags join_in_combat_auras "
        .. "mock_identity_filters party_debuff_priority portrait_aura raid_aura raid_indicators raid_debuff raid_debuffs raid_dispel",
    bars = "bar health absorb heal castbar power threat combo_points druid_mana mana_warning five_second_rule "
        .. "shield totem totems party_castbar party_healer party_low_mana",
    combat = "combat range secrets secret status_icons player_hide_in_group join_in_combat_auras big_raid_throttle",
    text = "centre_texts bar_texts elite_marker_text level_color name_group sample_texts surname text texts title power_texts",
    options = "options schema window widgets rows_fill menu_layout key_button hint_tooltip footer_row minimap_button "
        .. "movers chrome frame_menu frame_wishes comment_batch3 spread",
    themes = "theme themes border corner corners mask_limit pixel media_layout font class_color class_colors soft_outline "
        .. "default_look shipped_look",
    locale = "locale news wiki raid_schema schema raid_words raid_language",
    raid = "raid big_raid blizzard_raid party_raid",
    cells = "raid_cell raid_colors raid_damage raid_fonts raid_icon raid_marker raid_power raid_range raid_low_mana raid_hots",
    buffs = "raid_buff raid_smart_buff raid_window_buffs raid_window_blessings raid_indicators raid_hots raid_spell_names",
    panels = "raid_panel raid_own raid_layout raid_header raid_main raid_my raid_size raid_position raid_mover raid_class_order "
        .. "raid_sort raid_refresh raid_pets raid_battleground raid_party raid_testmode",
    click = "click party_click unit_click raid_click raid_window_click raid_spell_names key_button macro_migration",
    profiles = "suite_api community raid_profiles raid_template raid_templates raid_import raid_wizard raid_setting raid_typed raid_party_profile "
        .. "unit_profiles window_profiles raid_window_profiles raid_window_templates preset storage codec",
    raidui = "raid_window raid_menu raid_tools raid_minimap raid_schema raid_wizard raid_switch",
}

local quick = "groups harness preset config codec raid_frames_boot raid_cell raid_layout raid_click_model "
    .. "party player_hide_in_group health castbar aura_container_live secret_lint wiki_current"

local Groups = {}
local files, stems = {}, {}
local listing = assert(io.popen("ls -1 test_*.lua"))
for file in listing:lines() do
    files[#files + 1] = file
    stems[file] = assert(file:match("^test_(.+)%.lua$"))
end
listing:close()
assert(#files > 0, "no test files found")
table.sort(files)

local smoke = {}
for stem in quick:gmatch("%S+") do
    local file = "test_" .. stem .. ".lua"
    assert(stems[file], "missing quick test: " .. file)
    smoke[file] = true
end

local function matches(file, selector)
    if selector == "@quick" then return smoke[file] end
    if selector:sub(1, 1) ~= "@" then return file:find(selector, 1, true) end
    local prefixes = topics[selector:sub(2)]
    if not prefixes then return false end
    local stem = stems[file]
    for prefix in prefixes:gmatch("%S+") do
        if stem == prefix or stem:sub(1, #prefix + 1) == prefix .. "_" then return true end
    end
    return false
end

-- Filter before splitting across workers. Each selector must match, and
-- files always run once, in the same order as a full run.
function Groups.select(selectors)
    if #selectors == 0 then selectors = { "@quick" } end
    if #selectors == 1 and selectors[1] == "--all" then return files end
    local selected = {}
    for _, selector in ipairs(selectors) do
        local found = false
        for _, file in ipairs(files) do
            if selector ~= "" and matches(file, selector) then
                selected[file], found = true, true
            end
        end
        if not found then return nil, "no tests match '" .. selector .. "' (see tests/run --list)" end
    end
    local result = {}
    for _, file in ipairs(files) do
        if selected[file] then result[#result + 1] = file end
    end
    return result
end

function Groups.topics()
    local names = {}
    for name in pairs(topics) do names[#names + 1] = "@" .. name end
    table.sort(names)
    return names
end

return Groups
