return {
	{
		"3rd/image.nvim",
		ft = {
			"markdown",
			"vimwiki",
			"typst",
			"norg",
			"syslang",
			"asciidoc",
			"adoc",
		},
		opts = {
			backend = "sixel",
			processor = "magick_cli",
			integrations = {
				markdown = {
					only_render_image_at_cursor = true,
					resolve_image_path = function(document_path, image_path, fallback)
						local decoded = image_path:gsub("%%(%x%x)", function(hex)
							return string.char(tonumber(hex, 16))
						end)

						return fallback(document_path, decoded)
					end,
				},
			},
			max_height = 12,
			max_height_window_percentage = math.huge,
			max_width = 100,
			max_width_window_percentage = math.huge,
			window_overlap_clear_enabled = true,
			window_overlap_clear_ft_ignore = {
				"blink-cmp-menu",
				"blink-cmp-documentation",
				"blink-cmp-signature",
				"",
			},
		},
	},
	{
		"MeanderingProgrammer/render-markdown.nvim",
		ft = "markdown",
		opts = {},
	},
}
