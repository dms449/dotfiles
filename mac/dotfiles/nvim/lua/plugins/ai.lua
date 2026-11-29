return {
  {
    'sudo-tee/opencode.nvim',
    dependencies = {
      -- Optional: choose a picker you already use, or keep vim.ui.select.
      -- 'folke/snacks.nvim',
      'nvim-telescope/telescope.nvim',
      -- 'ibhagwan/fzf-lua',
      -- 'nvim-mini/mini.pick',
      -- Optional: use your configured completion engine, or built-in completion.
      -- 'saghen/blink.cmp',
      -- 'hrsh7th/nvim-cmp',
      {
        'MeanderingProgrammer/render-markdown.nvim',
        opts = {
          anti_conceal = { enabled = false },
          file_types = { 'markdown', 'opencode_output' },
        },
        ft = { 'markdown', 'opencode_output' },
      },
    },
    -- TAB in the panel input toggles agent (plan/build), matching the OpenCode TUI.
    -- defer_to_completion lets blink keep TAB when its menu is open.
    opts = {
      keymap = {
        input_window = {
          ['<tab>'] = { 'switch_mode', mode = { 'n', 'i' }, desc = 'Switch agent mode', defer_to_completion = true },
        },
        output_window = {
          ['<tab>'] = { 'switch_mode', mode = { 'n', 'i' }, desc = 'Switch agent mode', defer_to_completion = true },
        },
      },
    },
  }
}
