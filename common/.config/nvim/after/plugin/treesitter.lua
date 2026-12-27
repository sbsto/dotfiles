local ts = require("nvim-treesitter")

local parsers = {
	"bash",
	"css",
	"fish",
	"go",
	"hcl",
	"html",
	"javascript",
	"json",
	"lua",
	"markdown",
	"markdown_inline",
	"ocaml",
	"python",
	"rust",
	"svelte",
	"terraform",
	"toml",
	"typescript",
	"vim",
	"vimdoc",
	"yaml",
}

ts.setup()

local installed = {}
for _, lang in ipairs(ts.get_installed()) do
	installed[lang] = true
end
local missing = vim.tbl_filter(function(lang)
	return not installed[lang]
end, parsers)
if #missing > 0 then
	ts.install(missing)
end

vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("sbsto_treesitter", { clear = true }),
	callback = function(args)
		if pcall(vim.treesitter.start, args.buf) then
			vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
		end
	end,
})
