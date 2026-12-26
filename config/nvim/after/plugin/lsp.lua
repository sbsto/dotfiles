local capabilities = require("cmp_nvim_lsp").default_capabilities()

-- Setup LSP servers
-- Install via mise or npm as needed
local servers = {
	lua_ls = {
		settings = {
			Lua = {
				diagnostics = {
					globals = { "vim" },
				},
			},
		},
	},
	ts_ls = {
		cmd = function(dispatchers, config)
			local executable = "typescript-language-server"
			if config.root_dir then
				local local_bin = vim.fs.joinpath(config.root_dir, "node_modules", ".bin", executable)
				if vim.fn.executable(local_bin) == 1 then
					executable = local_bin
				end
			end
			return vim.lsp.rpc.start({ executable, "--stdio" }, dispatchers, {
				cwd = config.cmd_cwd or config.root_dir,
				env = config.cmd_env,
				detached = config.detached,
			})
		end,
	},
	jsonls = {},
	gopls = {},
	rust_analyzer = {},
	-- Add more as you install them
}

for server, config in pairs(servers) do
	vim.lsp.config(server, vim.tbl_deep_extend("force", {
		capabilities = capabilities,
	}, config))
	vim.lsp.enable(server)
end

-- Formatting also works in buffers without a language server.
vim.keymap.set("n", "<leader>fm", function()
	require("conform").format({ async = true, lsp_format = "fallback" })
end, { desc = "Format buffer", silent = true })

-- Keybindings
vim.api.nvim_create_autocmd("LspAttach", {
	callback = function(args)
		local bufnr = args.buf
		local opts = { buffer = bufnr, noremap = true, silent = true }

		-- LSP actions
		vim.keymap.set("n", "<leader>ra", vim.lsp.buf.rename, opts)
		vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)
		vim.keymap.set("n", "<D-k>", vim.lsp.buf.hover, opts)
		vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, opts)
		vim.keymap.set("n", "<leader>gd", vim.lsp.buf.definition, opts)
		vim.keymap.set("n", "<leader>gi", vim.lsp.buf.implementation, opts)
		vim.keymap.set("n", "<leader>gr", vim.lsp.buf.references, opts)
		vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)
		vim.keymap.set("n", "gD", vim.lsp.buf.declaration, opts)
	end,
})

-- Diagnostic configuration
vim.diagnostic.config({
	virtual_text = false,
	signs = {
		text = {
			[vim.diagnostic.severity.ERROR] = "E",
			[vim.diagnostic.severity.WARN] = "W",
			[vim.diagnostic.severity.HINT] = "H",
			[vim.diagnostic.severity.INFO] = "I",
		},
	},
})
