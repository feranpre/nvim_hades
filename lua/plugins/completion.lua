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

                ["<CR>"] = {
                    "accept",
                    "fallback",
                },

                ["<Tab>"] = {
                    "select_next",
                    "snippet_forward",
                    "fallback",
                },

                ["<S-Tab>"] = {
                    "select_prev",
                    "snippet_backward",
                    "fallback",
                },
            },

            appearance = {
                nerd_font_variant = "mono",
            },

            completion = {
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
                        should_show_items = function(ctx)
                            return ctx.get_keyword():sub(1, 1) == "_"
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
