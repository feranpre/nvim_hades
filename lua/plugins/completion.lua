-- En el texto de markdown / Quarto / Rmd (fuera de los bloques de código),
-- "_" también abre la cursiva (_texto_)
local PROSE = { markdown = true, quarto = true, rmd = true }

local function in_prose()
    if not PROSE[vim.bo.filetype] then
        return false
    end
    local row = vim.api.nvim_win_get_cursor(0)[1] - 1
    return not require("config.utils.lists").in_code(0, row)
end

-- ¿Es la palabra escrita el principio del nombre de algún snippet?
local function starts_a_snippet(keyword, items)
    for _, item in ipairs(items) do
        local label = item.label:sub(1, 1) == "_" and item.label or "_" .. item.label
        if vim.startswith(label, keyword) then
            return true
        end
    end
    return false
end

return {
    {
        "saghen/blink.cmp",

        version = "1.*",

        dependencies = {
            "rafamadriz/friendly-snippets",
        },

        opts = {
            keymap = {
                preset = "default",

                ["<C-space>"] = {
                    "show",
                    "show_documentation",
                    "hide_documentation",
                },

                ["<C-e>"] = {
                    "hide",
                },

                -- Aceptar una sugerencia: solo Ctrl-y (del preset "default").
                -- Enter nunca acepta: siempre hace salto de línea.
                --
                -- Listas de markdown / Quarto / Rmd (config.utils.lists):
                -- Enter continúa la lista, Tab / S-Tab anidan y desanidan.
                -- Con el cursor justo detrás de la viñeta ("2. |"), Tab anida
                -- aunque esté abierto el menú
                ["<CR>"] = {
                    function()
                        return require("config.utils.lists").blink_enter()
                    end,
                    "fallback",
                },

                ["<Tab>"] = {
                    function()
                        return require("config.utils.lists").blink_tab(1, true)
                    end,
                    "select_next",
                    "snippet_forward",
                    function()
                        return require("config.utils.lists").blink_tab(1)
                    end,
                    "fallback",
                },

                ["<S-Tab>"] = {
                    function()
                        return require("config.utils.lists").blink_tab(-1, true)
                    end,
                    "select_prev",
                    "snippet_backward",
                    function()
                        return require("config.utils.lists").blink_tab(-1)
                    end,
                    "fallback",
                },
            },

            appearance = {
                nerd_font_variant = "mono",
            },

            completion = {
                menu = {
                    -- En texto, una palabra que empieza por "_" y no es un
                    -- snippet es cursiva: no se abre el menú
                    auto_show = function(ctx, items)
                        if not in_prose() or ctx.get_keyword():sub(1, 1) ~= "_" then
                            return true
                        end
                        for _, item in ipairs(items) do
                            if item.source_id == "snippets" then
                                return true
                            end
                        end
                        return false
                    end,
                },

                documentation = {
                    auto_show = true,
                    auto_show_delay_ms = 200,
                },
            },

            sources = {
                default = {
                    "lsp",
                    "path",
                    "snippets",
                    "buffer",
                    "rutas",
                },

                providers = {
                    -- Snippets solo al escribir una palabra que empieza por "_"
                    -- (_code_chunk_r, _fig...). Los de friendly-snippets, que no
                    -- llevan "_", también se piden con "_" delante (_for, _if...)
                    snippets = {
                        -- En texto, solo si lo escrito es el comienzo del nombre de
                        -- un snippet (_fi -> _fig); si no (_texto), es cursiva
                        should_show_items = function(ctx, items)
                            local keyword = ctx.get_keyword()
                            if keyword:sub(1, 1) ~= "_" then
                                return false
                            end
                            return not in_prose() or starts_a_snippet(keyword, items)
                        end,

                        transform_items = function(ctx, items)
                            local start = ctx.bounds.start_col - 1
                            for _, item in ipairs(items) do
                                if item.label:sub(1, 1) ~= "_" then
                                    item.label = "_" .. item.label
                                    item.filterText = item.label
                                    -- Que al aceptarlo se sustituya también el "_"
                                    if item.textEdit and item.textEdit.range then
                                        item.textEdit.range.start.character = start
                                    end
                                end
                            end
                            return items
                        end,
                    },

                    -- Los snippets que mandan los servidores de lenguaje (lua_ls...)
                    -- tampoco salen si la palabra no empieza por "_"
                    lsp = {
                        transform_items = function(ctx, items)
                            if ctx.get_keyword():sub(1, 1) == "_" then
                                return items
                            end
                            local snippet = require("blink.cmp.types").CompletionItemKind.Snippet
                            return vim.tbl_filter(function(item)
                                return item.kind ~= snippet
                            end, items)
                        end,
                    },

                    -- rutas relativas sin "./" dentro de cadenas y enlaces
                    -- ("DATOS_BASE/..."), en R, Quarto, Rmd y markdown
                    rutas = {
                        name = "Ruta",
                        module = "config.utils.blink_rutas",
                        score_offset = 5,
                    },
                },
            },

            fuzzy = {
                implementation = "prefer_rust_with_warning",
            },
        },
    },
}
