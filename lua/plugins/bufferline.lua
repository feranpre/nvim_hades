return {
	{
		"akinsho/bufferline.nvim",

		event = "VeryLazy",

		dependencies = {
			"nvim-tree/nvim-web-devicons",
		},

		opts = {
			options = {
				mode = "buffers",

				numbers = "ordinal",

				-- sin cerrar ventanas (la consola de R se queda)
				close_command = function(buf)
					require("config.utils.console_win").delete_buf(buf)
				end,
				right_mouse_command = function(buf)
					require("config.utils.console_win").delete_buf(buf)
				end,

				left_mouse_command = "buffer %d",
				middle_mouse_command = nil,

				separator_style = "slant",

				show_buffer_close_icons = true,
				show_close_icon = false,

				show_buffer_icons = true,

				get_element_icon = function(buf)
					return require("nvim-web-devicons").get_icon(buf.path, buf.extension, { default = false })
				end,

				diagnostics = "nvim_lsp",
				diagnostics_update_in_insert = false,

				always_show_bufferline = true,

				hover = {
					enabled = true,
					delay = 200,
					reveal = { "close" },
				},

				sort_by = "id",

				custom_areas = {
					left = function()
						local buffers = vim.fn.getbufinfo({
							buflisted = 1,
						})

						return {
							{
								" 󰈚 " .. #buffers .. " ",
								"BufferLineIndicatorSelected",
							},
						}
					end,
				},
			},

			highlights = {},
		},

		config = function(_, opts)
			require("bufferline").setup(opts)

			-- Actualizar el contador cuando cambie el número de buffers.
			vim.api.nvim_create_autocmd({
				"BufAdd",
				"BufDelete",
				"BufWipeout",
			}, {
				callback = function()
					vim.schedule(function()
						vim.cmd("redrawtabline")
					end)
				end,
			})
		end,
	},
}
