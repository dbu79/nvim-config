return {
	"neovim/nvim-lspconfig",
	event = { "BufReadPre", "BufNewFile" },
	config = function()
    vim.diagnostic.config({
		virtual_text = { prefix = "●", spacing = 2 },
		signs = {
			text = {
				[vim.diagnostic.severity.ERROR] = " ",
				[vim.diagnostic.severity.WARN] = " ",
				[vim.diagnostic.severity.HINT] = "󰠠 ",
				[vim.diagnostic.severity.INFO] = " ",
			},
		},
		underline = true,
		update_in_insert = false, -- live updates while typing
		severity_sort = true,
		float = { border = "rounded", source = true },
		})

		vim.lsp.enable({ "lua_ls", "pyright", "clangd", "ts_ls" })
	end,
}
