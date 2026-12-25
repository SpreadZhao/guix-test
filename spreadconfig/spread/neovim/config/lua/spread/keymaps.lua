local map = vim.keymap.set

map({ "n", "x", "o" }, "<leader>'", "'", { desc = "Jump to mark line" })
map({ "n", "v" }, "'", "$")
map("n", "<Esc>", "<CMD>nohlsearch<CR>")
map("n", "gk", "<C-o>", { desc = "go back" })
map("n", "gj", "<C-i>", { desc = "go forward" })
map("v", "/", '""y/\\V<C-R>=escape(@", \'/\\\')<CR><CR>', { desc = "Search Visual Selection" })

map("n", "<leader>fs", "<CMD>Oil<CR>", { desc = "File System" })
map("n", "<leader>nt", "<CMD>tabnew<CR><CMD>Oil<CR>", { desc = "New Tab" })
map("n", "<leader>lg", "<CMD>LazyGit<CR>", { desc = "LazyGit" })

map("n", "<leader>ff", "<CMD>FzfLua files<CR>", { desc = "Find Files" })
map("n", "<leader>ge", "<CMD>FzfLua buffers<CR>", { desc = "Find Buffers" })
map("n", "<leader>fh", "<CMD>FzfLua oldfiles<CR>", { desc = "Find History" })
map("n", "<leader>ft", "<CMD>FzfLua tabs<CR>", { desc = "Find Tab" })
map("n", "<leader>fk", "<CMD>FzfLua keymaps<CR>", { desc = "Find Keymaps" })
map("n", "<leader>fe", "<CMD>FzfLua live_grep resume=true<CR>", { desc = "Find Everything" })
map("n", "<leader>?", "<CMD>FzfLua helptags<CR>", { desc = "Find Helps" })
map("v", "<leader>fe", "<CMD>FzfLua grep_visual<CR>", { desc = "Find Under Cursor" })

map("n", "<leader>ot", "<CMD>Outline<CR>", { desc = "Toggle Outline" })
map("n", "<leader>of", "<CMD>OutlineFocus<CR>", { desc = "Focus Outline" })
map("n", "<leader>sw", "<CMD>set wrap!<CR>", { desc = "Toggle Wrap" })

map("n", "<leader>u", function()
	vim.cmd.packadd("nvim.undotree")
	require("undotree").open()
end, { desc = "Toggle Builtin Undotree" })
