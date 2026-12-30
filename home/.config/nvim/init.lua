vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

vim.opt.number = true
vim.opt.signcolumn = "yes"
vim.opt.cursorline = true
if vim.fn.has("mac") == 1 then
  vim.g.clipboard = "pbcopy"
end
vim.opt.clipboard = "unnamedplus"
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.expandtab = true
vim.opt.shiftwidth = 2
vim.opt.tabstop = 2
vim.opt.undofile = true
vim.opt.scrolloff = 4
vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.completeopt = "menuone,noselect,popup"
vim.opt.laststatus = 3
vim.opt.cmdheight = 0
vim.opt.showmode = false
vim.opt.showtabline = 0
vim.opt.termguicolors = true
vim.opt.breakindent = true
vim.opt.list = true
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }
vim.opt.inccommand = "split"
vim.opt.confirm = true

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system({ "git", "clone", "--filter=blob:none", "--no-checkout", "https://github.com/folke/lazy.nvim.git", lazypath })
  if vim.v.shell_error ~= 0 then error("Could not clone lazy.nvim") end
  vim.fn.system({ "git", "-C", lazypath, "checkout", "306a05526ada86a7b30af95c5cc81ffba93fef97" })
  if vim.v.shell_error ~= 0 then error("Could not check out locked lazy.nvim") end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  {
    "navarasu/onedark.nvim",
    priority = 1000,
    config = function()
      require("onedark").setup({ style = "dark" })
      require("onedark").load()
    end,
  },
  {
    "nvim-lualine/lualine.nvim",
    opts = function()
      local theme = require("lualine.themes.onedark")
      local foreground = theme.normal.c.fg
      local background = theme.normal.c.bg
      for _, sections in pairs(theme) do
        local accent = sections.a and sections.a.bg
        for _, colors in pairs(sections) do
          colors.fg = foreground
          colors.bg = background
          colors.gui = nil
        end
        if accent then sections.a.fg = accent end
      end
      return {
        options = {
          theme = theme,
          globalstatus = true,
          icons_enabled = false,
          section_separators = "",
          component_separators = "",
        },
        sections = {
          lualine_a = { { "mode", fmt = function(mode) return mode:sub(1, 1) end } },
          lualine_b = { "branch", "diff" },
          lualine_c = { { "filename", path = 0 } },
          lualine_x = {
            { "searchcount", maxcount = 999, timeout = 100 },
            "selectioncount",
            { "diagnostics", symbols = { error = "E:", warn = "W:", info = "I:", hint = "H:" } },
            "filetype",
          },
          lualine_y = {},
          lualine_z = { "location" },
        },
        extensions = { "neo-tree", "quickfix", "fzf", "lazy", "mason" },
      }
    end,
  },
  {
    "nvim-mini/mini.nvim",
    version = "*",
    event = "VeryLazy",
    config = function()
      require("mini.pairs").setup()
      require("mini.surround").setup()
      require("mini.ai").setup()
    end,
  },
  {
    "folke/todo-comments.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    event = { "BufReadPost", "BufNewFile" },
    opts = {
      signs = false,
      highlight = { keyword = "fg" },
    },
    keys = {
      { "]t", function() require("todo-comments").jump_next() end, desc = "Next TODO" },
      { "[t", function() require("todo-comments").jump_prev() end, desc = "Previous TODO" },
      { "<leader>st", "<cmd>TodoQuickFix<cr>", desc = "Project TODOs" },
    },
  },
  {
    "lukas-reineke/indent-blankline.nvim",
    main = "ibl",
    event = { "BufReadPost", "BufNewFile" },
    opts = {
      indent = { char = "│" },
      scope = { enabled = false },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    build = ":TSUpdate",
    config = function()
      require("nvim-treesitter").install({
        "bash", "css", "elixir", "heex", "html", "javascript", "json", "lua",
        "markdown", "markdown_inline", "python", "toml", "tsx", "typescript", "yaml",
      })
      vim.api.nvim_create_autocmd("FileType", {
        callback = function() pcall(vim.treesitter.start) end,
      })
    end,
  },
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = { "nvim-lua/plenary.nvim", "MunifTanjim/nui.nvim", "nvim-tree/nvim-web-devicons" },
    lazy = false,
    opts = {
      window = {
        position = "float",
        mappings = { l = "open", h = "close_node" },
      },
      filesystem = { follow_current_file = { enabled = true } },
    },
    keys = {
      { "<leader>e", "<cmd>Neotree toggle float reveal<cr>", desc = "File explorer" },
    },
  },
  {
    "MeanderingProgrammer/render-markdown.nvim",
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
    ft = "markdown",
    opts = {
      latex = { enabled = false },
      anti_conceal = { enabled = false },
      sign = { enabled = false },
      heading = {
        icons = { "Ⅰ ", "Ⅱ ", "Ⅲ ", "Ⅳ ", "Ⅴ ", "Ⅵ " },
        backgrounds = {
          "RenderMarkdownH1", "RenderMarkdownH2", "RenderMarkdownH3",
          "RenderMarkdownH4", "RenderMarkdownH5", "RenderMarkdownH6",
        },
      },
      code = {
        width = "block",
        left_pad = 2,
        right_pad = 2,
        border = "thin",
      },
      pipe_table = { preset = "round", cell = "trimmed" },
      win_options = {
        number = { default = vim.o.number, rendered = false },
        relativenumber = { default = vim.o.relativenumber, rendered = false },
        cursorline = { default = vim.o.cursorline, rendered = false },
        wrap = { default = vim.o.wrap, rendered = true },
        linebreak = { default = vim.o.linebreak, rendered = true },
        breakindent = { default = vim.o.breakindent, rendered = true },
        concealcursor = { default = vim.o.concealcursor, rendered = "nc" },
      },
    },
    keys = {
      { "<leader>m", "<cmd>RenderMarkdown toggle<cr>", desc = "Toggle markdown render" },
    },
  },
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {},
    keys = {
      { "]h", function() require("gitsigns").nav_hunk("next") end, desc = "Next git change" },
      { "[h", function() require("gitsigns").nav_hunk("prev") end, desc = "Previous git change" },
      { "<leader>gp", function() require("gitsigns").preview_hunk() end, desc = "Preview git change" },
      { "<leader>gr", function() require("gitsigns").reset_hunk() end, desc = "Reset git change" },
      { "<leader>gb", function() require("gitsigns").blame_line() end, desc = "Blame line" },
      { "<leader>gh", function() require("gitsigns").setqflist("all") end, desc = "All changes in repo" },
    },
  },
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    keys = {
      { "<leader>?", function() require("which-key").show({ global = false }) end, desc = "Buffer keymaps" },
    },
    opts = {
      preset = "modern",
      delay = 250,
      win = { border = "rounded", padding = { 0, 1 } },
      spec = {
        { "<leader>b", group = "buffers" },
        { "<leader>c", group = "code" },
        { "<leader>f", group = "find" },
        { "<leader>g", group = "git" },
        { "<leader>s", group = "search" },
        { "<leader>w", group = "windows" },
        { "s", group = "surround", mode = { "n", "x" } },
        { "sa", desc = "Add surrounding", mode = { "n", "x" } },
        { "sd", desc = "Delete surrounding" },
        { "sr", desc = "Replace surrounding" },
        { "sf", desc = "Find surrounding right" },
        { "sF", desc = "Find surrounding left" },
        { "sh", desc = "Highlight surrounding" },
        { "sn", desc = "Surround search range" },
        {
          mode = { "x", "o" },
          { "ia", desc = "Inside argument" },
          { "aa", desc = "Around argument" },
          { "if", desc = "Inside function call" },
          { "af", desc = "Around function call" },
          { "iq", desc = "Inside quotes" },
          { "aq", desc = "Around quotes" },
          { "ib", desc = "Inside brackets" },
          { "ab", desc = "Around brackets" },
        },
      },
    },
  },
  { "mason-org/mason.nvim", opts = {} },
  { "neovim/nvim-lspconfig" },
  {
    "ibhagwan/fzf-lua",
    commit = "5dca84ef44f37b960a128a43d044ee348ff86fb4",
    opts = {},
    keys = {
      { "<leader><space>", "<cmd>FzfLua files<cr>", desc = "Find files" },
      { "<leader>/", "<cmd>FzfLua live_grep<cr>", desc = "Grep" },
      { "<leader>,", "<cmd>FzfLua buffers<cr>", desc = "Buffers" },
      { "<leader>fr", "<cmd>FzfLua oldfiles<cr>", desc = "Recent files" },
      { "<leader>fR", "<cmd>FzfLua resume<cr>", desc = "Resume last search" },
      { "<leader>fh", "<cmd>FzfLua helptags<cr>", desc = "Search help" },
      { "<leader>sw", "<cmd>FzfLua grep_cword<cr>", desc = "Search word under cursor" },
      { "<leader>sD", "<cmd>FzfLua diagnostics_workspace<cr>", desc = "Workspace diagnostics" },
      { "<leader>ss", "<cmd>FzfLua lsp_document_symbols<cr>", desc = "Symbols" },
      { "<leader>sd", "<cmd>FzfLua diagnostics_document<cr>", desc = "Diagnostics" },
    },
  },
}, {
  install = { colorscheme = { "onedark" } },
  change_detection = { notify = false },
})

vim.diagnostic.config({
  virtual_text = { spacing = 2, source = "if_many" },
  severity_sort = true,
  float = { border = "rounded", source = true },
})

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if client and client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, client.id, args.buf, { autotrigger = true })
    end
  end,
})

vim.lsp.enable({ "vtsls", "basedpyright", "lua_ls", "jsonls", "elixirls" })

vim.api.nvim_create_autocmd("TextYankPost", {
  group = vim.api.nvim_create_augroup("HighlightYank", { clear = true }),
  callback = function() vim.hl.on_yank({ timeout = 150 }) end,
})

vim.keymap.set("n", "<esc>", "<cmd>nohlsearch<cr>")
vim.keymap.set("n", "gd", vim.lsp.buf.definition, { desc = "Go to definition" })
vim.keymap.set("n", "gr", vim.lsp.buf.references, { desc = "Find references" })
vim.keymap.set("n", "<leader>cr", vim.lsp.buf.rename, { desc = "Rename symbol" })
vim.keymap.set({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, { desc = "Code action" })
vim.keymap.set("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Line diagnostics" })
vim.keymap.set("n", "<leader>cf", function()
  vim.lsp.buf.format({ async = true })
end, { desc = "Format buffer (LSP)" })
vim.keymap.set("n", "<S-h>", "<cmd>bprevious<cr>", { desc = "Previous buffer" })
vim.keymap.set("n", "<S-l>", "<cmd>bnext<cr>", { desc = "Next buffer" })
vim.keymap.set("n", "<leader>bd", "<cmd>confirm bdelete<cr>", { desc = "Close buffer" })
vim.keymap.set("n", "<leader>bn", "<cmd>enew<cr>", { desc = "New buffer" })
vim.keymap.set("n", "<leader>ww", "<cmd>write<cr>", { desc = "Save file" })
vim.keymap.set("n", "<leader>wv", "<cmd>vsplit<cr>", { desc = "Split vertically" })
vim.keymap.set("n", "<leader>ws", "<cmd>split<cr>", { desc = "Split horizontally" })
vim.keymap.set("n", "<C-h>", "<C-w>h", { desc = "Focus left window" })
vim.keymap.set("n", "<C-j>", "<C-w>j", { desc = "Focus lower window" })
vim.keymap.set("n", "<C-k>", "<C-w>k", { desc = "Focus upper window" })
vim.keymap.set("n", "<C-l>", "<C-w>l", { desc = "Focus right window" })
vim.keymap.set("x", "<", "<gv", { desc = "Indent left and keep selection" })
vim.keymap.set("x", ">", ">gv", { desc = "Indent right and keep selection" })
