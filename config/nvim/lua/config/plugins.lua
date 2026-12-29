-- Register build hooks before vim.pack.add so first-time installs work too.
local function run_build(name, command, cwd)
  local result = vim.system(command, { cwd = cwd }):wait()
  if result.code == 0 then return end

  local output = result.stderr or ""
  if output == "" then output = result.stdout or "" end
  if output == "" then output = "No output from build command." end
  vim.notify(("Build failed for %s:\n%s"):format(name, output), vim.log.levels.ERROR)
end

vim.api.nvim_create_autocmd("PackChanged", {
  group = vim.api.nvim_create_augroup("config-plugin-builds", { clear = true }),
  callback = function(event)
    local data = event.data
    if data.kind ~= "install" and data.kind ~= "update" then return end

    local name = data.spec.name
    if name == "telescope-fzf-native.nvim" and vim.fn.executable "make" == 1 then
      run_build(name, { "make" }, data.path)
    elseif name == "LuaSnip" and vim.fn.has "win32" ~= 1 and vim.fn.executable "make" == 1 then
      run_build(name, { "make", "install_jsregexp" }, data.path)
    elseif name == "markdown-preview.nvim" then
      if not data.active then vim.cmd.packadd "markdown-preview.nvim" end
      vim.fn["mkdp#util#install"]()
    elseif name == "nvim-treesitter" then
      if not data.active then vim.cmd.packadd "nvim-treesitter" end
      vim.cmd "TSUpdate"
    end
  end,
})

-- Keep the plugin inventory here; language-specific setup is in coding.lua.
---@type (string | vim.pack.Spec)[]
local plugins = {
  -- Shared dependencies.
  "https://github.com/nvim-lua/plenary.nvim",
  "https://github.com/MunifTanjim/nui.nvim",

  -- Colorschemes
  "https://github.com/ellisonleao/gruvbox.nvim",
  "https://github.com/catppuccin/nvim",
  "https://github.com/folke/tokyonight.nvim",
  "https://github.com/rose-pine/neovim",
  "https://github.com/duxlabs-dev/base46",
  "https://github.com/shaunsingh/nord.nvim",

  -- Interface, navigation, and editing helpers.
  "https://github.com/mikesmithgh/kitty-scrollback.nvim",
  { src = "https://github.com/nvim-neo-tree/neo-tree.nvim", version = vim.version.range "*" },
  "https://github.com/hedyhli/outline.nvim",
  "https://github.com/lukas-reineke/indent-blankline.nvim",
  "https://github.com/NMAC427/guess-indent.nvim",
  "https://github.com/folke/todo-comments.nvim",
  "https://github.com/lewis6991/gitsigns.nvim",
  "https://github.com/folke/which-key.nvim",
  "https://github.com/nvim-mini/mini.nvim",
  "https://github.com/nvim-telescope/telescope.nvim",
  "https://github.com/nvim-telescope/telescope-ui-select.nvim",
  "https://github.com/nvim-telescope/telescope-fzf-native.nvim", -- require make cmd

  -- Language servers, formatters, completion, and syntax parsing.
  "https://github.com/j-hui/fidget.nvim",
  "https://github.com/neovim/nvim-lspconfig",
  "https://github.com/mason-org/mason.nvim",
  "https://github.com/mason-org/mason-lspconfig.nvim",
  "https://github.com/WhoIsSethDaniel/mason-tool-installer.nvim",
  "https://github.com/stevearc/conform.nvim",
  "https://github.com/lervag/vimtex",
  "https://github.com/iamcco/markdown-preview.nvim",
  "https://github.com/L3MON4D3/LuaSnip",
  "https://github.com/rafamadriz/friendly-snippets",

  { src = "https://github.com/saghen/blink.cmp", version = vim.version.range "*" },
  { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
  { src = "https://github.com/nvim-treesitter/nvim-treesitter-textobjects", version = "main" },
}
vim.pack.add(plugins)

require("kitty-scrollback").setup()

local keymaps = require "config.keymaps"

-- Icons must be ready before plugins look for nvim-web-devicons.
if vim.g.have_nerd_font then
  require("mini.icons").setup()
  MiniIcons.mock_nvim_web_devicons()
end

---@diagnostic disable-next-line: missing-fields
require("tokyonight").setup { transparent = true }
require("gruvbox").setup { transparent_mode = true }
require("catppuccin").setup { flavour = "mocha", transparent_background = true, auto_integrations = true }
require("rose-pine").setup { variant = "moon", styles = { transparency = true } }
require("base46").setup {
  transparency = true,
  -- Let mini.tabline use Neovim's TabLine -> TabLineFill defaults.
  integrations = { tbline = false, ["mini-tabline"] = false },
  hl_override = {
    StatusLine = { fg = { "base05", "base00", 30 }, bg = "NONE" },
    TabLineFill = { link = "StatusLine" },
    MiniTablineCurrent = { fg = "base05", bold = true },
    MiniTablineVisible = { fg = "base05" },
    -- The ● suffix already marks modified buffers.
    MiniTablineModifiedCurrent = { link = "MiniTablineCurrent" },
    MiniTablineModifiedVisible = { link = "MiniTablineVisible" },
    MiniTablineModifiedHidden = { link = "MiniTablineHidden" },
    MiniTablineTabpagesection = { link = "MiniTablineHidden" },
  },
}
vim.g.nord_disable_background = true
vim.cmd.colorscheme "dms"

require("neo-tree").setup {}
require("ibl").setup {}
require("guess-indent").setup {}
require("todo-comments").setup { signs = false }
require("gitsigns").setup { on_attach = keymaps.git_attach }
require("outline").setup {}

-- Mini manages expression mappings and operator behavior itself.
local ai = require "mini.ai"
ai.setup {
  -- Avoid conflicts with the built-in incremental selection mappings on Neovim>=0.12 (see `:help treesitter-incremental-selection`)
  mappings = {
    around_next = "aN",
    inside_next = "iN",
  },
  -- Add functions (m), classes (c), blocks, and buffers; arguments use Mini's built-in spec.
  custom_textobjects = {
    o = ai.gen_spec.treesitter {
      a = { "@block.outer", "@conditional.outer", "@loop.outer" },
      i = { "@block.inner", "@conditional.inner", "@loop.inner" },
    },
    m = ai.gen_spec.treesitter { a = "@function.outer", i = "@function.inner" },
    c = ai.gen_spec.treesitter { a = "@class.outer", i = "@class.inner" },
    g = require("mini.extra").gen_ai_spec.buffer(),
  },
  n_lines = 500,
}

local gen_ai_keymaps_spec = function()
  local groups = { mode = { "o", "x" } }
  local labels = {
    a = "argument",
    c = "class",
    m = "function definition",
    g = "entire buffer",
    o = "block / conditional / loop",
  }
  for _, name in ipairs { "around", "inside", "around_next", "inside_next", "around_last", "inside_last" } do
    local prefix = ai.config.mappings[name]
    if prefix ~= "" then
      groups[#groups + 1] = { prefix, group = name:gsub("_", " ") }
      for id, description in pairs(labels) do
        groups[#groups + 1] = { prefix .. id, desc = description }
      end
    end
  end
  return groups
end

require("which-key").setup {
  delay = 0,
  icons = { mappings = vim.g.have_nerd_font },
  replace = {
    desc = {
      { "^<Plug>%((.*)%)$", "%1" },
      { "^<Plug>", "" },
      { "^%+", "" },
      { "<[cC]md>", "" },
      { "<[cC][rR]>", "" },
      { "<[sS]ilent>", "" },
      { "^lua%s+", "" },
      { "^call%s+", "" },
      { "^:%s*", "" },
    },
  },
  spec = {
    { "<leader>b", group = "Buffers", mode = "n" },
    { "<leader>f", group = "Find", mode = { "n", "v" } },
    { "<leader>h", group = "Git", mode = { "n", "v" } },
    { "<leader>t", group = "Toggle", mode = { "n", "v" } },
    { "<leader>u", group = "Utils", mode = { "n", "v" } },
    { "gr", group = "LSP actions", mode = { "n", "x" } },
    -- Describe Mini's objects without creating extra keymaps.
    gen_ai_keymaps_spec(),
  },
}

-- Add/delete/replace surroundings (brackets, quotes, etc.)
--
-- - saiw) - [S]urround [A]dd [I]nner [W]ord [)]Paren
-- - sd'   - [S]urround [D]elete [']quotes
-- - sr)'  - [S]urround [R]eplace [)] [']
-- see `https://github.com/nvim-mini/mini.nvim/blob/main/readmes/mini-surround.md`
require("mini.surround").setup {}

-- Ask Kitty for its actual italic face. Ordinary italics need not be cursive.
local mode_hl = "StatusLine"
if vim.tty and vim.env.TERM == "xterm-kitty" and #vim.api.nvim_list_uis() > 0 then
  vim.tty.query("kitty-query-italic_font", function(_, _, font)
    if font ~= "MapleMono-NF-CN-Italic" then return end
    mode_hl = "Italic"

    local function style_current_tab()
      if vim.g.colors_name ~= "dms" then return end
      vim.api.nvim_set_hl(0, "MiniTablineCurrent", { update = true, bold = false, italic = true })
    end
    style_current_tab()
    vim.api.nvim_create_autocmd("ColorScheme", { callback = style_current_tab })
  end)
end

local statusline = require "mini.statusline"
statusline.setup {
  use_icons = false, -- Keep file icons in the tabline only.
  content = {
    active = function()
      local mode = statusline.section_mode { trunc_width = 0 }
      local filetype = statusline.section_fileinfo { trunc_width = math.huge }

      -- Show each attached LSP / available formatter once; fallback LSPs are already included.
      local tools = {}
      for _, client in ipairs(vim.lsp.get_clients { bufnr = 0 }) do
        tools[client.name] = true
      end
      local formatters = require("conform").list_formatters_to_run(0)
      for _, formatter in ipairs(formatters) do
        tools[formatter.name] = true
      end
      local names = vim.tbl_keys(tools)
      table.sort(names)
      local info = table.concat(names, " · ")

      return statusline.combine_groups {
        { hl = mode_hl, strings = { mode ~= "Normal" and mode or "" } },
        "%*%=%<",
        { hl = "StatusLine", strings = { (info:gsub("%%", "%%%%")) } },
        { hl = "StatusLine", strings = { (filetype:gsub("%%", "%%%%")) } },
      }
    end,
  },
}

local tabline = require "mini.tabline"
tabline.setup {
  show_icons = vim.g.have_nerd_font,
  tabpage_section = "right",
  format = function(buf, label)
    local suffix = vim.bo[buf].modified and " ●" or ""
    return tabline.default_format(buf, label .. suffix)
  end,
}

-- Telescope prompt controls stay here; editor shortcuts are centralized.
require("telescope").setup {
  defaults = {
    mappings = {
      i = {
        ["<C-j>"] = require("telescope.actions").move_selection_next,
        ["<C-k>"] = require("telescope.actions").move_selection_previous,
      },
    },
  },
  extensions = {
    ["ui-select"] = { require("telescope.themes").get_dropdown() },
  },
}
pcall(require("telescope").load_extension, "fzf")
pcall(require("telescope").load_extension, "ui-select")
