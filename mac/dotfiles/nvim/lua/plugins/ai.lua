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
    -- Panel keymaps, active in every mode (n/i/v/x/s):
    --   TAB switches agent (plan/build), matching the OpenCode TUI.
    --   Enter and Shift+Enter both send the prompt; the Shift+Enter
    --   binding lives on the input window only.
    -- blink.cmp is disabled in the panel buffers (see init): it otherwise
    -- re-applies its insert keymaps on every InsertEnter and overwrites
    -- the panel's <Tab>/<Up>/<Down> there. Completion in the panels comes
    -- from the plugin's @, /, #, ~ pickers (telescope) instead.
    init = function()
      vim.api.nvim_create_autocmd('FileType', {
        pattern = { 'opencode', 'opencode_output' },
        callback = function(args)
          vim.b[args.buf].completion = false
        end,
      })
    end,
    opts = {
      keymap = {
        input_window = {
          ['<tab>'] = { 'switch_mode', mode = { 'n', 'i', 'v', 'x', 's' }, desc = 'Switch agent mode', defer_to_completion = true },
          ['<cr>'] = { 'submit_input_prompt', mode = { 'n', 'i', 'v', 'x', 's' }, desc = 'Send prompt' },
          ['<s-cr>'] = { 'submit_input_prompt', mode = { 'n', 'i', 'v', 'x', 's' }, desc = 'Send prompt' },
        },
        output_window = {
          ['<tab>'] = { 'switch_mode', mode = { 'n', 'i', 'v', 'x', 's' }, desc = 'Switch agent mode', defer_to_completion = true },
        },
      },
    },
  }
}
