local M = {}
local colorschemes = require("config.colorschemes")

local config = {
	themes = colorschemes.names(),
	default = "catppuccin",
	state_file = vim.fn.stdpath("state") .. "/theme.txt",
}

vim.g.transparent_enabled = true

local transparent_groups = {
		"Normal", "NormalNC", "NormalFloat", "SignColumn",
		"EndOfBuffer", "LineNr", "CursorLineNr", "FoldColumn",
		"MsgArea", "Pmenu", "PmenuSel", "WinSeparator", "VertSplit",
		"FloatBorder", "FloatTitle", "WinBar", "WinBarNC",

		"DiagnosticSignError", "DiagnosticSignWarn", "DiagnosticSignInfo", "DiagnosticSignHint",
		"DiagnosticSignOk", "DiagnosticSignErrorLine", "DiagnosticSignWarnLine",

		"SnacksStatusColumn", "SnacksStatusColumnFold", "SnacksStatusColumnSep",
		"SnacksNormal", "SnacksNormalNC", "SnacksBackdrop",
		"SnacksPicker", "SnacksPickerBorder", "SnacksPickerNormal",
		"SnacksPickerTitle", "SnacksPickerInputBorder", "SnacksPickerBoxBorder",
		"SnacksExplorer", "SnacksExplorerNormal", "SnacksExplorerBorder",
		"SnacksExplorerTitle", "SnacksWinBar", "SnacksWinBarNC",

		"TelescopeNormal", "TelescopeBorder", "TelescopePromptNormal",
		"TelescopePromptBorder", "TelescopeResultsNormal", "TelescopeResultsBorder",
		"TelescopePreviewNormal", "TelescopePreviewBorder",

		"FzfLuaNormal", "FzfLuaBorder", "FzfLuaTitle",

		-- bufferline.nvim
		"BufferLineFill",
		"BufferLineBackground",
		"BufferLineBuffer", "BufferLineBufferSelected", "BufferLineBufferVisible",
		"BufferLineTab", "BufferLineTabSelected", "BufferLineTabClose",
		"BufferLineTabSeparator", "BufferLineTabSeparatorSelected",
		"BufferLineIndicatorSelected",
		"BufferLineSeparator", "BufferLineSeparatorSelected", "BufferLineSeparatorVisible",
		"BufferLineModified", "BufferLineModifiedSelected", "BufferLineModifiedVisible",
		"BufferLineCloseButton", "BufferLineCloseButtonSelected", "BufferLineCloseButtonVisible",
		"BufferLineNumbers", "BufferLineNumbersSelected", "BufferLineNumbersVisible",

		-- gitsigns.nvim
		"GitSignsAdd", "GitSignsChange", "GitSignsDelete",
		"GitSignsAddNr", "GitSignsChangeNr", "GitSignsDeleteNr",
		"GitSignsAddLn", "GitSignsChangeLn", "GitSignsDeleteLn",
		"GitSignsAddInline", "GitSignsChangeInline", "GitSignsDeleteInline",
		"GitSignsCurrentLineBlame",
	}

local function index_of(name)
	for i, theme in ipairs(config.themes) do
		if theme == name then
			return i
		end
	end
end

local function set_transparent()
	for _, group in ipairs(transparent_groups) do
		local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
		hl.bg = "none"
		vim.api.nvim_set_hl(0, group, hl)
	end
end

local function persist(name)
	vim.fn.mkdir(vim.fn.fnamemodify(config.state_file, ":h"), "p")
	vim.fn.writefile({ name }, config.state_file)
end

local function read_persisted()
	if vim.fn.filereadable(config.state_file) == 0 then
		return nil
	end
	return vim.fn.readfile(config.state_file)[1]
end

local function apply(name, opts)
	opts = opts or {}
	if not index_of(name) then
		vim.notify(("Unknown theme: %s"):format(name), vim.log.levels.ERROR)
		return false
	end
	local ok, err = pcall(vim.cmd.colorscheme, name)
	if not ok then
		vim.notify(("Failed to load theme %s: %s"):format(name, err), vim.log.levels.ERROR)
		return false
	end
	-- the ColorScheme autocmd already applied transparency
	if opts.persist ~= false then
		persist(name)
	end
	if opts.notify then
		vim.notify(("Theme: %s"):format(name))
	end
	return true
end

function M.current()
	return vim.g.colors_name
end

function M.set(name, opts)
	return apply(name, opts)
end

function M.cycle(step)
	local current_index = index_of(M.current()) or index_of(config.default) or 1
	local next_index = ((current_index - 1 + (step or 1)) % #config.themes) + 1
	return apply(config.themes[next_index], { notify = true })
end

function M.select()
	vim.ui.select(config.themes, {
		prompt = "Select theme",
		format_item = function(item)
			return item == M.current() and (item .. " (current)") or item
		end,
	}, function(choice)
		if choice then
			apply(choice, { notify = true })
		end
	end)
end

function M.toggle_transparent()
	vim.g.transparent_enabled = not vim.g.transparent_enabled
	-- reloading the scheme restores original backgrounds; the autocmd re-clears them if enabled
	vim.cmd.colorscheme(vim.g.colors_name or config.default)
	vim.notify("Transparency: " .. (vim.g.transparent_enabled and "on" or "off"))
end

function M.setup(opts)
	config = vim.tbl_deep_extend("force", config, opts or {})

	vim.api.nvim_create_autocmd("ColorScheme", {
		group = vim.api.nvim_create_augroup("ThemeTransparency", { clear = true }),
		callback = function()
			if vim.g.transparent_enabled then
				set_transparent()
			end
		end,
	})

	vim.api.nvim_create_user_command("Theme", function(cmd)
		if cmd.args == "" then
			M.select()
		else
			M.set(cmd.args, { notify = true })
		end
	end, {
		nargs = "?",
		complete = function(lead)
			return vim.tbl_filter(function(t)
				return t:find(lead, 1, true) == 1
			end, config.themes)
		end,
	})
	vim.api.nvim_create_user_command("ThemeNext", function() M.cycle(1) end, {})
	vim.api.nvim_create_user_command("ThemePrev", function() M.cycle(-1) end, {})

	vim.keymap.set("n", "<leader>ts", M.select, { desc = "Theme select" })
	vim.keymap.set("n", "<leader>tb", M.toggle_transparent, { desc = "Toggle transparency" })

	-- load the saved theme, falling back to the default
	local name = read_persisted() or config.default
	if not apply(name, { persist = false }) and name ~= config.default then
		apply(config.default)
	end
end

return M
