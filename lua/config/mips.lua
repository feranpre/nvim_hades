-- Ensamblador MIPS (MARS)
--
--   Resaltado:      parser "asm" de treesitter (instrucciones, registros,
--                   etiquetas, directivas). Archivos .s, .asm y .mips, y
--                   bloques ```mips en markdown / Quarto.
--   Autocompletado: asm-lsp (lo instala Mason) con el juego de instrucciones
--                   MIPS y el ensamblador MARS: instrucciones, registros y
--                   directivas, con su documentación (K).
--
-- asm-lsp usa x86 si no encuentra configuración, así que se crea una global
-- para MIPS (~/.config/asm-lsp/.asm-lsp.toml) si no existe. Un
-- .asm-lsp.toml en la raíz de un proyecto tiene prioridad sobre ella.

local M = {}

-- Diagnósticos desactivados: asm-lsp compila con gcc/clang del sistema, que
-- no entienden MIPS y llenarían el archivo de errores falsos
local CONFIG = [[
[default_config]
assembler = "mars"
instruction_set = "mips"

[opts]
diagnostics = false
default_diagnostics = false
]]

local function global_config_path()
	local base
	if vim.fn.has("mac") == 1 then
		base = vim.fs.joinpath(vim.env.HOME, "Library", "Application Support")
	elseif vim.fn.has("win32") == 1 then
		base = vim.env.APPDATA or vim.fs.joinpath(vim.env.HOME, "AppData", "Roaming")
	else
		base = vim.env.XDG_CONFIG_HOME or vim.fs.joinpath(vim.env.HOME, ".config")
	end
	return vim.fs.joinpath(base, "asm-lsp", ".asm-lsp.toml")
end

local function ensure_global_config()
	local path = global_config_path()
	if vim.uv.fs_stat(path) then
		return
	end

	vim.fn.mkdir(vim.fs.dirname(path), "p")
	local fd = io.open(path, "w")
	if fd then
		fd:write(CONFIG)
		fd:close()
		vim.notify("asm-lsp: configuración MIPS creada en " .. vim.fn.fnamemodify(path, ":~"), vim.log.levels.INFO)
	end
end

function M.setup()
	vim.filetype.add({
		extension = {
			mips = "asm",
		},
	})

	-- ```mips en markdown / Quarto se resalta con el parser de asm
	vim.treesitter.language.register("asm", { "asm", "mips" })

	vim.lsp.config("asm_lsp", {
		before_init = function()
			ensure_global_config()
		end,
	})
end

return M
