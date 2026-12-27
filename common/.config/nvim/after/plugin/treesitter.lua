require("nvim-treesitter.configs").setup({
	ensure_installed = {
    "css",
		"go",
    "hcl",
    "html",
    "javascript",
    "lua",
    "markdown",
    "markdown_inline",
    "ocaml",
    "python",
    "rust",
    "svelte",
		"terraform",
    "typescript",
		"vim",
		"vimdoc",
	},

	sync_install = false,
	auto_install = true,

	highlight = {
		enable = true,
		additional_vim_regex_highlighting = false,
	},

	indent = {
		enable = true,
	},
})

-- Work around nvim-treesitter master (archived v0.10.0) expecting a single TSNode
-- in query predicates/directives. Neovim 0.13 removed `opts.all = false` and always
-- passes TSNode[] lists in `match[capture_id]`.
if vim.fn.has("nvim-0.13") == 1 then
	require("nvim-treesitter.query_predicates")
	local query = require("vim.treesitter.query")
	local opts = { force = true }

	local function first_node(captured)
		if type(captured) == "table" then
			return captured[1]
		end
		return captured
	end

	local html_script_type_languages = {
		importmap = "json",
		module = "javascript",
		["application/ecmascript"] = "javascript",
		["text/ecmascript"] = "javascript",
	}

	local info_string_aliases = {
		ex = "elixir",
		pl = "perl",
		sh = "bash",
		uxn = "uxntal",
		ts = "typescript",
	}

	query.add_predicate("nth?", function(match, _pattern, _bufnr, pred)
		local node = first_node(match[pred[2]])
		local n = tonumber(pred[3])
		if node and n and node:parent() and node:parent():named_child_count() > n then
			return node:parent():named_child(n) == node
		end
		return false
	end, opts)

	query.add_predicate("is?", function(match, _pattern, bufnr, pred)
		local node = first_node(match[pred[2]])
		if not node then
			return true
		end
		local _, _, kind = require("nvim-treesitter.locals").find_definition(node, bufnr)
		return vim.tbl_contains({ unpack(pred, 3) }, kind)
	end, opts)

	query.add_predicate("kind-eq?", function(match, _pattern, _bufnr, pred)
		local node = first_node(match[pred[2]])
		if not node then
			return true
		end
		return vim.tbl_contains({ unpack(pred, 3) }, node:type())
	end, opts)

	query.add_directive("set-lang-from-mimetype!", function(match, _pattern, bufnr, pred, metadata)
		local node = first_node(match[pred[2]])
		if not node then
			return
		end
		local type_attr_value = vim.treesitter.get_node_text(node, bufnr)
		local configured = html_script_type_languages[type_attr_value]
		if configured then
			metadata["injection.language"] = configured
		else
			local parts = vim.split(type_attr_value, "/", {})
			metadata["injection.language"] = parts[#parts]
		end
	end, opts)

	query.add_directive("set-lang-from-info-string!", function(match, _pattern, bufnr, pred, metadata)
		local node = first_node(match[pred[2]])
		if not node then
			return
		end
		local alias = vim.treesitter.get_node_text(node, bufnr):lower()
		local match_ft = vim.filetype.match({ filename = "a." .. alias })
		metadata["injection.language"] = match_ft or info_string_aliases[alias] or alias
	end, opts)

	query.add_directive("downcase!", function(match, _pattern, bufnr, pred, metadata)
		local id = pred[2]
		local node = first_node(match[id])
		if not node then
			return
		end
		local text = vim.treesitter.get_node_text(node, bufnr, { metadata = metadata[id] }) or ""
		metadata[id] = metadata[id] or {}
		metadata[id].text = string.lower(text)
	end, opts)
end
