return {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
        "hrsh7th/cmp-nvim-lsp",
        "mason-org/mason-lspconfig.nvim",
        { "antosha417/nvim-lsp-file-operations", config = true },
        { "folke/neodev.nvim", opts = {} },
    },
    config = function()
        local lspconfig = require("lspconfig")
        local mason_lspconfig = require("mason-lspconfig")
        local cmp_nvim_lsp = require("cmp_nvim_lsp")

        vim.api.nvim_create_autocmd("LspAttach", {
            group = vim.api.nvim_create_augroup("UserLspConfig", {}),
            callback = function(ev)
                -- Notify when LSP attaches (via fidget)
                local client = vim.lsp.get_client_by_id(ev.data.client_id)
                if client then
                    local ok, fidget = pcall(require, "fidget")
                    if ok then
                        fidget.notify(client.name .. " attached", vim.log.levels.INFO)
                    else
                        vim.notify(client.name .. " attached", vim.log.levels.INFO)
                    end
                end

                local keymap = function(mode, l, r, desc)
                    desc = "LSP: " .. (desc or "")
                    vim.keymap.set(mode, l, r, { buffer = ev.buffer, silent = true, desc = desc })
                end

                -- set keybinds
                keymap("n", "gR", "<cmd>Telescope lsp_references<CR>", "Show references")
                keymap("n", "gD", vim.lsp.buf.declaration, "Go to declaration")
                keymap("n", "gd", "<cmd>Telescope lsp_definitions<CR>", "Show definitions")
                keymap("n", "gi", "<cmd>Telescope lsp_implementations<CR>", "Show implementations")
                keymap("n", "gt", "<cmd>Telescope lsp_type_definitions<CR>", "Show type definitions")
                keymap({ "n", "v" }, "<leader>la", vim.lsp.buf.code_action, "See available code actions")
                keymap("n", "<leader>rn", vim.lsp.buf.rename, "Rename symbol")
                keymap("n", "<leader>D", "<cmd>Telescope diagnostics bufnr=0<CR>", "Show buffer diagnostics")
                keymap("n", "<leader>d", vim.diagnostic.open_float, "Show line diagnostics")
                keymap("n", "<leader>lk", vim.diagnostic.goto_prev, "Go to previous diagnostic")
                keymap("n", "<leader>lj", vim.diagnostic.goto_next, "Go to next diagnostic")
                keymap("n", "K", vim.lsp.buf.hover, "Hover")
                keymap("n", "<leader>rs", ":LspRestart<CR>", "Restart LSP")
            end,
        })

        -- Go-to-definition into a dependency or the JDK yields `jar:` / `jrt:`
        -- URIs that Neovim cannot read, so the buffer stays empty and the
        -- cursor jump fails. Fill such buffers through the server's
        -- `decompile` command (attached sources when available, decompiled
        -- bytecode otherwise), like the VS Code client does.
        vim.api.nvim_create_autocmd("BufReadCmd", {
            group = vim.api.nvim_create_augroup("KotlinLspDecompile", {}),
            pattern = { "jar:/*", "jrt:/*" },
            callback = function(ev)
                local bufnr = ev.buf
                local uri = vim.api.nvim_buf_get_name(bufnr)
                local client = vim.lsp.get_clients({ name = "kotlin_lsp" })[1]

                local result, err
                if not client then
                    err = "kotlin_lsp is not running"
                else
                    local resp = client:request_sync(
                        "workspace/executeCommand",
                        { command = "decompile", arguments = { uri } },
                        10000,
                        0
                    )
                    if not resp then
                        err = "decompile request timed out"
                    elseif resp.err then
                        err = vim.inspect(resp.err)
                    elseif type(resp.result) == "table" and type(resp.result.code) == "string" then
                        result = resp.result
                    else
                        err = "empty decompile response"
                    end
                end
                if err then
                    vim.notify("kotlin_lsp: failed to load " .. uri .. ": " .. err, vim.log.levels.WARN)
                end

                local code = result and result.code or ("// Failed to load source: " .. tostring(err))
                vim.bo[bufnr].modifiable = true
                vim.api.nvim_buf_set_lines(
                    bufnr,
                    0,
                    -1,
                    false,
                    vim.split((code:gsub("\r\n", "\n")), "\n", { plain = true })
                )
                vim.bo[bufnr].modifiable = false
                vim.bo[bufnr].modified = false
                vim.bo[bufnr].readonly = true
                vim.bo[bufnr].swapfile = false
                vim.bo[bufnr].buftype = "nowrite"

                local lang = result and type(result.language) == "string" and result.language:lower() or ""
                if lang == "" then
                    lang = uri:match("%.kt$") and "kotlin" or "java"
                end
                -- An error in a ftplugin must not abort the jump itself.
                local ft_ok, ft_err = pcall(function()
                    vim.bo[bufnr].filetype = lang
                end)
                if not ft_ok then
                    vim.notify(
                        "kotlin_lsp: ftplugin error for " .. lang .. ": " .. tostring(ft_err),
                        vim.log.levels.WARN
                    )
                end
                pcall(vim.treesitter.start, bufnr, lang)

                if client and result and not vim.lsp.buf_is_attached(bufnr, client.id) then
                    pcall(vim.lsp.buf_attach_client, bufnr, client.id)
                end
            end,
        })

        -- used to enable autocompletion (assign to every lsp server config)
        local capabilities = cmp_nvim_lsp.default_capabilities()

        local signs = { Error = " ", Warn = " ", Hint = "󰠠 ", Info = " " }
        for type, icon in pairs(signs) do
            local hl = "DiagnosticSign" .. type
            vim.fn.sign_define(hl, { text = icon, texthl = hl, numhl = "" })
        end

        mason_lspconfig.setup({
            -- default handler for installed servers
            function(server_name)
                lspconfig[server_name].setup({
                    capabilities = capabilities,
                })
            end,
            -- list of servers for mason to install
            ensure_installed = {
                -- "html",
                -- "cssls",
                -- "tailwindcss",
                "lua_ls",
                -- "graphql",
                -- "emmet_ls",
            },
            ["graphql"] = function()
                -- configure graphql language server
                lspconfig["graphql"].setup({
                    capabilities = capabilities,
                    filetypes = { "graphql", "gql", "svelte", "typescriptreact", "javascriptreact" },
                })
            end,
            ["emmet_ls"] = function()
                -- configure emmet language server
                lspconfig["emmet_ls"].setup({
                    capabilities = capabilities,
                    filetypes = {
                        "html",
                        "typescriptreact",
                        "javascriptreact",
                        "css",
                        "sass",
                        "scss",
                        "less",
                        "svelte",
                    },
                })
            end,
            ["lua_ls"] = function()
                -- configure lua server (with special settings)
                lspconfig["lua_ls"].setup({
                    capabilities = capabilities,
                    settings = {
                        Lua = {
                            -- make the language server recognize "vim" global
                            diagnostics = {
                                globals = { "vim" },
                            },
                            completion = {
                                callSnippet = "Replace",
                            },
                        },
                    },
                })
            end,
            ["kotlin_lsp"] = function()
                lspconfig["kotlin_lsp"].setup({
                    capabilities = capabilities,
                    filetypes = { "kotlin", "kt", "kts" },
                })
            end,
        })
    end,
}
