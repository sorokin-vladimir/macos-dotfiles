-- Follow the system appearance: Ghostty switches its theme with macOS, and
-- Neovim sets 'background' from the terminal, at startup and on every change.
-- Do not set 'background' or load a fixed style (tokyonight-day) here: that
-- pins the value and Neovim stops following the terminal.
return {
	{
		"folke/tokyonight.nvim",
		lazy = true,
		-- Used on a dark background; a light one always gets "day"
		opts = { style = "moon" },
	},
	{
		"LazyVim/LazyVim",
		-- By name, because LazyVim's default loader forces the style above
		opts = { colorscheme = "tokyonight" },
	},
}
