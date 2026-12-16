-- short func to be able to add description
local remap = function(mode, before, after, desc)
    desc = desc or ""
    vim.api.nvim_set_keymap(mode, before, after, { noremap = true, silent = true, desc = desc })
end

--Remap space as leader key
remap("", "<Space>", "<Nop>")
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Normal --
remap("n", "<leader>w", ":w<cr>", "Write current buffer")
remap("n", "<leader>nn", ":noh<cr>", "Clear current search")

-- Better window navigation
-- This is taken over by Tmux navigation plugin
-- remap("n", "<C-h>", "<C-w>h")
-- remap("n", "<C-j>", "<C-w>j")
-- remap("n", "<C-k>", "<C-w>k")
-- remap("n", "<C-l>", "<C-w>l")

-- Tmux
remap("n", "<C-h>", "<cmd>TmuxNavigateLeft<cr>", "To left tmux pan")
remap("n", "<C-l>", "<cmd>TmuxNavigateRight<cr>", "To right tmux pan")
-- remap("n", "<C-j>", "<C-w>j")
-- remap("n", "<C-k>", "<C-w>k")
-- remap("n", "<C-l>", "<C-w>l")
--

-- Rex
-- In a Rex pane outside tmux, ctrl+h/j/k/l move between nvim windows, then on
-- to the next Rex pane when there is no window that way. They are set once
-- startup is over, so they replace the ones the tmux plugin makes as it loads.
if vim.env.REX_BLOCK and not vim.env.TMUX and vim.fn.executable("rex") == 1 then
    local navigate = function(wincmd, direction)
        return function()
            local win = vim.api.nvim_get_current_win()
            vim.cmd.wincmd(wincmd)
            if vim.api.nvim_get_current_win() == win then
                vim.system({
                    "rex", "api", "call", "-s", vim.env.REX_BLOCK,
                    "session.focus_direction", vim.json.encode({ direction = direction }),
                })
            end
        end
    end

    vim.api.nvim_create_autocmd("VimEnter", {
        callback = function()
            for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
                vim.keymap.set("n", "<C-" .. key .. ">", navigate(key, direction),
                    { silent = true, desc = "To " .. direction .. " window or Rex pane" })
            end
        end,
    })
end

remap("n", "<leader>ee", "<cmd>Oil<cr>", "Open current buffer dir")

-- Show netrw on the left side with width of 30
-- See nvim-tree.lua file for more
-- remap("n", "<leader>e", ":Lex 30<cr>")

-- Resize with arrows
remap("n", "<A-Up>", ":resize -2<CR>", "Resize current window horizontally (up)")
remap("n", "<A-Down>", ":resize +2<CR>", "Resize current window horizontally (down)")
remap("n", "<A-Left>", ":vertical resize +2<CR>", "Resize current window vertically (left)")
remap("n", "<A-Right>", ":vertical resize -2<CR>", "Resize current window vertically (right)")

-- Navigate buffers
remap("n", "<S-l>", ":bnext<CR>", "To next buffer")
remap("n", "<S-h>", ":bprevious<CR>", "To previous buffer")
remap("n", "<leader>q", ":bd<CR>", "Close buffer")
-- Navigate tabs
remap("n", "<leader>to", "<cmd>tabnew<CR>", "Open new tab") -- open new tab
remap("n", "<leader>tx", "<cmd>tabclose<CR>", "Close current tab") -- close current tab
remap("n", "<leader>tn", "<cmd>tabn<CR>", "Go to next tab") --  go to next tab
remap("n", "<leader>tp", "<cmd>tabp<CR>", "Go to previous tab") --  go to previous tab
remap("n", "<leader>tf", "<cmd>tabnew %<CR>", "Open current buffer in new tab") --  move current buffer to new tab

-- Scrolling
remap("n", "<C-d>", "<C-d>zz", "Scroll down")
remap("n", "<C-u>", "<C-u>zz", "Scroll up")

-- visual --
-- stay in indent mode
remap("v", "<", "<gv", "Decrease indent")
remap("v", ">", ">gv", "Increase indent")

-- Visual Block --
-- Move text up and down
remap("x", "J", ":move '>+1<CR>gv-gv", "Move selection down")
remap("x", "K", ":move '<-2<CR>gv-gv", "Move selection up")
remap("x", "<A-j>", ":move '>+1<CR>gv-gv", "Move selection right")
remap("x", "<A-k>", ":move '<-2<CR>gv-gv", "Move selection left")

-- Quickfix list
remap("n", "<leader>co", "<cmd>copen<CR>", "Open quickfix list")
remap("n", "<leader>cn", "<cmd>cnext<CR>", "Next quickfix list item")
remap("n", "<leader>cp", "<cmd>cprev<CR>", "Previous quickfix list item")
remap("n", "<leader>cc", "<cmd>cclose<CR>", "Close quickfix list")

vim.keymap.set("n", "<leader>cp", function()
    local path = vim.fn.expand("%:.")
    vim.fn.setreg("+", path)
    vim.notify("Copied " .. path)
end, { desc = "Copy file path relative to CWD" })
