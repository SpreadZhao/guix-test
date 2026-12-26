local M = {}

-- Tree-sitter languages installed under ~/.local/share/nvim/site/.
M.languages = {
	"bash",
	"c",
	"cmake",
	"cpp",
	"css",
	"diff",
	"dockerfile",
	"git_config",
	"git_rebase",
	"gitcommit",
	"gitignore",
	"go",
	"gomod",
	"gosum",
	"html",
	"ini",
	"javascript",
	"json",
	"kdl",
	"lua",
	"luadoc",
	"make",
	"markdown",
	"markdown_inline",
	"nix",
	"python",
	"query",
	"regex",
	"rust",
	"scheme",
	"toml",
	"tsx",
	"typescript",
	"vim",
	"vimdoc",
	"xml",
	"yaml",
}

function M.can_compile()
	return vim.fn.executable("tree-sitter") == 1 and vim.fn.executable("cc") == 1
end

function M.sync(timeout_ms)
	timeout_ms = timeout_ms or 600000
	if not M.can_compile() then
		error("tree-sitter and cc must be on PATH to sync parsers")
	end

	local ts = require("nvim-treesitter")
	local config = require("nvim-treesitter.config")

	-- Prune parsers and queries removed from M.languages while keeping required deps.
	local expected = {}
	for _, lang in ipairs(config.norm_languages(M.languages, { unsupported = true })) do
		expected[lang] = true
	end
	local stale = {}
	for _, lang in ipairs(config.get_installed()) do
		if not expected[lang] then
			table.insert(stale, lang)
		end
	end
	if #stale > 0 then
		table.sort(stale)
		ts.uninstall(stale, { summary = true }):wait(60000)
	end

	-- Install missing parsers and queries, then update any whose locked revision changed.
	local ok_install = ts.install(M.languages, { summary = true }):wait(timeout_ms)
	if not ok_install then
		error("nvim-treesitter install failed for one or more parsers")
	end

	local ok_update = ts.update(M.languages, { summary = true }):wait(timeout_ms)
	if not ok_update then
		error("nvim-treesitter update failed for one or more parsers")
	end
end

return M
