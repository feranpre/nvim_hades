return {
	leader = " ",
	localleader = ",",

	-- carpeta donde se crean los proyectos nuevos (portada, <leader>p)
	projects_dir = "~/Proyectos",

	-- Bangle.js 2 (config.utils.bangle)
	bangle = {
		-- parte del nombre del reloj ("Bangle.js a1b2" si hay varios) o su
		-- dirección ("aa:bb:cc:dd:ee:ff")
		device = "Bangle.js",
		-- más opciones para la herramienta espruino (ver `espruino --help`)
		args = {},
	},

	-- Ren'Py (config.utils.renpy)
	renpy = {
		-- carpeta del SDK; nil: RENPY_SDK o la renpy-*-sdk más nueva de ~
		sdk = nil,
	},

	-- colorscheme = "tokyonight-storm",
	colorscheme = "catppuccin-frappe",
	-- colorscheme = "oldworld",

	colors = {
		todo = {
			TODO = "#07EDED",
			ERROR = "#DC2626",
			FIX = "#FBBF24",
			HACK = "#FBBF24",
			WARN = "#FBBF24",
			PREF = "#A0A0F4",
			NOTE = "#00F463",
			TEST = "#FEA7D8",
		},
		highlight = {
			CursorLineNr = { fg = "#CF3A46" },
			LineNr = { fg = "#fcd253" },
		},
	},
  -- icons used by other plugins
  -- stylua: ignore
  icons = {
    todo = {
      TODO = " ",
      ERROR = " ",
      FIX = " ",
      HACK = " ",
      WARN = " ",
      PERF = " ",
      NOTE = " ",
      TEST = "󰴄 ",
    },
    misc = {
      dots = "󰇘",
    },
    ft = {
      octo = "",
    },
    dap = {
      Stopped             = { "󰁕 ", "DiagnosticWarn", "DapStoppedLine" },
      Breakpoint          = " ",
      BreakpointCondition = " ",
      BreakpointRejected  = { " ", "DiagnosticError" },
      LogPoint            = ".>",
    },
    diagnostics = {
      Error = " ",
      Warn  = " ",
      Hint  = " ",
      Info  = " ",
    },
    git = {
      added    = " ",
      modified = " ",
      removed  = " ",
    },
cmp_icons = {
      cmp_r = "󰏿 ",
      nvim_lsp = "󰊕 ",
      spell = " ",
      luasnip = "󱄽 ",
      otter = "🦦 ",
      buffer = " ",
      path = " ",
      pandoc_references = " ",
      emoji = " ",
      tags = " ",
      latex_symbols = " ",
      treesitter = "󱘎 ",
      calc = " ",
    },

    kinds = {
      Array         = " ",
      Boolean       = "󰨙 ",
      Class         = " ",
      Codeium       = "󰘦 ",
      Color         = " ",
      Control       = " ",
      Collapsed     = " ",
      Constant      = "󰏿 ",
      Constructor   = " ",
      Copilot       = " ",
      Enum          = " ",
      EnumMember    = " ",
      Event         = " ",
      Field         = " ",
      File          = " ",
      Folder        = " ",
      Function      = "󰊕 ",
      Interface     = " ",
      Key           = " ",
      Keyword       = " ",
      Method        = "󰊕 ",
      Module        = " ",
      Namespace     = "󰦮 ",
      Null          = " ",
      Number        = "󰎠 ",
      Object        = " ",
      Operator      = " ",
      Package       = " ",
      Property      = " ",
      Reference     = " ",
      Snippet       = "󱄽 ",
      String        = " ",
      Struct        = "󰆼 ",
      Supermaven    = " ",
      TabNine       = "󰏚 ",
      Text          = " ",
      TypeParameter = " ",
      Unit          = " ",
      Value         = " ",
      Variable      = "󰀫 ",
    },
  },
	---@type table<string, string[]|boolean>?
	kind_filter = {
		default = {
			"Class",
			"Constructor",
			"Enum",
			"Field",
			"Function",
			"Interface",
			"Method",
			"Module",
			"Namespace",
			"Package",
			"Property",
			"Struct",
			"Trait",
		},
		markdown = false,
		help = false,
		-- you can specify a different filter for each filetype
		lua = {
			"Class",
			"Constructor",
			"Enum",
			"Field",
			"Function",
			"Interface",
			"Method",
			"Module",
			"Namespace",
			-- "Package", -- remove package since luals uses it for control flow structures
			"Property",
			"Struct",
			"Trait",
		},
	},
}
