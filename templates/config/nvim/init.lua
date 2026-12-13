vim.g.mapleader = " "
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.softtabstop = 4
vim.opt.expandtab = true
vim.opt.clipboard = "unnamedplus"
vim.opt.completeopt = { "menu", "menuone", "noselect", "popup" }

vim.pack.add({
    "https://github.com/nvim-lua/plenary.nvim",
    { src = "https://github.com/nvim-telescope/telescope.nvim", version = vim.version.range("*") },
    "https://github.com/nvim-telescope/telescope-file-browser.nvim",
    { src = "https://github.com/folke/which-key.nvim", version = vim.version.range("*") },
    "https://github.com/neovim/nvim-lspconfig",
    "https://github.com/stevearc/conform.nvim",
    { src = "https://github.com/sheng-tse/jupynvim", version = vim.version.range("*") },
})

local function map(keys, action, desc)
    vim.keymap.set("n", keys, action, { desc = desc })
end

local wk = require("which-key")
wk.setup({
    delay = 300,
    icons = { mappings = false },
})
wk.add({
    { "<leader>f", group = "Files and buffers" },
    { "<leader>n", group = "Notebook" },
})

local telescope = require("telescope")
telescope.setup({})
telescope.load_extension("file_browser")
local builtin = require("telescope.builtin")
map("<leader>e", function()
    local path = vim.fn.expand("%:p:h")
    if vim.fn.isdirectory(path) ~= 1 then path = vim.fn.getcwd() end
    telescope.extensions.file_browser.file_browser({ path = path, cwd = path })
end, "Browse directory")
map("<leader>ff", builtin.find_files, "Find files in working directory")
map("<leader>fb", builtin.buffers, "Switch buffers")
map("<leader>fh", builtin.help_tags, "Search help")
map("<leader>fk", builtin.keymaps, "Search keymaps")

vim.lsp.config("basedpyright", {
    settings = {
        basedpyright = {
            disableOrganizeImports = true,
            analysis = { typeCheckingMode = "standard" },
        },
    },
    before_init = function(_, config)
        local python = config.settings.python or {}
        if not config.root_dir or python.pythonPath then return end
        local path = vim.fs.joinpath(config.root_dir, ".venv", "bin", "python")
        if vim.fn.executable(path) == 1 then
            python.pythonPath = path
            config.settings.python = python
        end
    end,
})

vim.api.nvim_create_autocmd("LspAttach", {
    callback = function(event)
        local client = vim.lsp.get_client_by_id(event.data.client_id)
        if not client then return end
        if client.name == "ruff" then
            client.server_capabilities.hoverProvider = false
        end
        if client:supports_method("textDocument/completion") then
            vim.lsp.completion.enable(true, client.id, event.buf, {
                autotrigger = true,
                commit_characters = false,
            })
        end
        if client:supports_method("textDocument/definition") then
            vim.keymap.set("n", "gd", vim.lsp.buf.definition, { buffer = event.buf, desc = "Go to definition" })
        end
        if client:supports_method("textDocument/declaration") then
            vim.keymap.set("n", "gD", vim.lsp.buf.declaration, { buffer = event.buf, desc = "Go to declaration" })
        end
    end,
})
vim.lsp.enable({ "basedpyright", "ruff", "rust_analyzer" })

local formatters = {
    python = { "ruff_format" },
    rust = { "rustfmt", lsp_format = "prefer" },
    lua = { "stylua" },
    sh = { "shfmt" },
    bash = { "shfmt" },
}
for _, ft in ipairs({
    "javascript", "javascriptreact", "typescript", "typescriptreact", "vue",
    "json", "jsonc", "json5", "yaml", "toml", "markdown", "html", "css", "scss", "less", "graphql",
}) do
    formatters[ft] = { "oxfmt" }
end

local conform = require("conform")
conform.setup({
    formatters_by_ft = formatters,
})
map("<leader>F", function()
    conform.format({ timeout_ms = 2000 })
end, "Format file")

require("jupynvim").setup({
    auto_venv = true,
    max_output_lines = 5000,
})
