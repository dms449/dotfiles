return {
  {
    "Exafunction/codeium.nvim",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "hrsh7th/nvim-cmp",
    },
    enabled = false,
    config = function()
      require("codeium").setup({

        enable_cmp_source = false,
        virtual_text = {
          enabled = false,

          -- These are the defaults

          -- Set to true if you never want completions to be shown automatically.
          manual = false,
          -- A mapping of filetype to true or false, to enable virtual text.
          filetypes = {},
          -- Whether to enable virtual text of not for filetypes not specifically listed above.
          default_filetype_enabled = true,
          -- How long to wait (in ms) before requesting completions after typing stops.
          idle_delay = 75,
          -- Priority of the virtual text. This usually ensures that the completions appear on top of
          -- other plugins that also add virtual text, such as LSP inlay hints, but can be modified if
          -- desired.
          virtual_text_priority = 65535,
          -- Set to false to disable all key bindings for managing completions.
          map_keys = true,
          -- The key to press when hitting the accept keybinding but no completion is showing.
          -- Defaults to \t normally or <c-n> when a popup is showing.
          accept_fallback = nil,
          -- Key bindings for managing completions in virtual text mode.
          key_bindings = {
            -- Accept the current completion.
            accept = "<Tab>",
            -- Accept the next word.
            accept_word = false,
            -- Accept the next line.
            accept_line = false,
            -- Clear the virtual text.
            clear = false,
            -- Cycle to the next completion.
            next = "<M-]>",
            -- Cycle to the previous completion.
            prev = "<M-[>",
          }
        }
      })
    end
  },
  {
    "nickjvandyke/opencode.nvim",
    -- Pinned to a `main` commit (2026-10-30); the latest stable release (v1.0.2) only supports OpenCode v1,
    -- and `main` is unreleased, so pin a hash to keep `:Lazy update` from moving it.
    commit = "4851ae503585dc5142ad66a98e8952a74e1f7b3a",
    dependencies = {
      {
        -- `snacks.nvim` integration is recommended, but optional
        ---@module "snacks" <- Loads `snacks.nvim` types for configuration intellisense
        "folke/snacks.nvim",
        optional = true,
        opts = {
          input = {}, -- Enhances `ask()`
          picker = {  -- Enhances `select()`
            actions = {
              opencode_send = function(picker)
                local items = vim.tbl_map(function(item)
                  return item.file
                      and require("opencode").format({ path = item.file, from = item.pos, to = item.end_pos })
                      or item.text
                end, picker:selected({ fallback = true }))
                require("opencode").prompt(table.concat(items, ", ") .. " ")
              end,
            },
            win = {
              input = {
                keys = {
                  ["<a-a>"] = { "opencode_send", mode = { "n", "i" } },
                },
              },
            },
          },
        },
      },
    },
    config = function()
      -- OpenCode v2 auto-discovers its background daemon via `~/.local/state/opencode/service.json`.
      -- If none is running, start the TUI in a snacks terminal (toggle it with `<C-.>`).
      local term_opts = { win = { position = "right", enter = false } }

      ---@type opencode.Opts
      vim.g.opencode_opts = {
        server = {
          start = function() require("snacks.terminal").open("opencode", term_opts) end,
        },
      }

      vim.o.autoread = true -- Required for `opts.events.reload`

      -- Recommended/example keymaps
      vim.keymap.set({ "n", "x" }, "<C-a>", function() require("opencode").prompt("@this: ") end,
        { desc = "Prompt opencode…" })
      vim.keymap.set({ "n", "x" }, "<C-x>", function() require("opencode").select() end,
        { desc = "Execute opencode action…" })
      vim.keymap.set({ "n", "t" }, "<C-.>", function() require("snacks.terminal").toggle("opencode", term_opts) end,
        { desc = "Toggle opencode" })

      -- v1-style append for `go`: OpenCode v2 removed the `/tui/*` API the plugin used to append to the
      -- TUI prompt without submitting (see opencode.nvim#322), so we type the rendered range mention into
      -- the opencode TUI's tmux pane with `tmux send-keys -l` instead. Falls back to the plugin's prefilled
      -- `ask()` input (trailing "..." convention) when no opencode TUI pane is found.

      ---Find the opencode TUI pane in tmux, preferring the one whose path shares the most with Neovim's cwd.
      ---@return string? pane_id
      local function find_opencode_pane()
        if vim.env.TMUX == nil then return nil end
        local ok, output =
          pcall(vim.fn.system, { "tmux", "list-panes", "-a", "-F", "#{pane_current_command}|#{pane_id}|#{pane_current_path}" })
        if not ok or vim.v.shell_error ~= 0 or type(output) ~= "string" then return nil end

        local nvim_cwd = vim.fn.getcwd()
        local function score(path)
          local pane_segments, cwd_segments = {}, {}
          for seg in path:gmatch("[^/]+") do table.insert(pane_segments, seg) end
          for seg in nvim_cwd:gmatch("[^/]+") do table.insert(cwd_segments, seg) end
          local n = 0
          for i = 1, math.min(#pane_segments, #cwd_segments) do
            if pane_segments[i] == cwd_segments[i] then n = n + 1 else break end
          end
          return n
        end

        local panes = {}
        for line in output:gmatch("[^\r\n]+") do
          local cmd, pane, path = line:match("^([^|]+)|([^|]+)|(.*)$")
          if cmd == "opencode" and pane then
            table.insert(panes, { id = pane, score = score(path) })
          end
        end

        if #panes == 0 then return nil end
        if #panes == 1 then return panes[1].id end
        table.sort(panes, function(a, b) return a.score > b.score end)
        -- Ambiguous tie (e.g. two opencode panes in the same worktree): don't guess
        if panes[1].score == panes[2].score then return nil end
        return panes[1].id
      end

      ---Type `text` into the opencode TUI pane without submitting.
      ---@param pane string
      ---@param text string
      ---@return boolean success
      local function tmux_append(pane, text)
        -- Newlines sent as terminal input would submit the draft prompt
        text = text:gsub("[\r\n]+", " ") .. " "
        local ok = pcall(vim.fn.system, { "tmux", "send-keys", "-t", pane, "-l", text })
        return ok and vim.v.shell_error == 0
      end

      ---Move tmux focus to the opencode pane so typing continues in its prompt.
      ---@param pane string
      local function tmux_focus(pane)
        -- switch-client handles the pane living in another window/session; select-pane ensures
        -- that exact pane is active once we're in its window
        vim.fn.system({ "tmux", "switch-client", "-t", pane })
        vim.fn.system({ "tmux", "select-pane", "-t", pane })
      end

      ---Whether the append operator should jump tmux focus to the opencode pane.
      ---Set per-invocation by the `go`/`goo`/`gO` mapping functions below.
      _G.opencode_append_focus = true

      function _G.opencode_append_operator(kind) ---@param kind "char" | "line" | "block"
        local start_pos = vim.api.nvim_buf_get_mark(0, "[")
        local end_pos = vim.api.nvim_buf_get_mark(0, "]")
        if start_pos[1] > end_pos[1] or (start_pos[1] == end_pos[1] and start_pos[2] > end_pos[2]) then
          start_pos, end_pos = end_pos, start_pos
        end
        local range = {
          from = { start_pos[1], start_pos[2] },
          to = { end_pos[1], end_pos[2] },
          kind = kind,
        }

        -- Render the range mention with the plugin's context API (no server connection needed)
        local text = require("opencode.context.builtins").this({
          buf = vim.api.nvim_get_current_buf(),
          cursor = vim.api.nvim_win_get_cursor(0),
          range = range,
          format = require("opencode.context").format,
        })

        if not text or text == "" then
          vim.notify("No range context to append", vim.log.levels.WARN, { title = "opencode" })
          return
        end

        local pane = find_opencode_pane()
        if pane and tmux_append(pane, text) then
          if _G.opencode_append_focus then tmux_focus(pane) end
          return
        end

        -- No opencode TUI pane found: open the range in the plugin's prefilled `ask()` input instead
        require("opencode.server.discovery")
          .get()
          :next(function(server)
            local context = require("opencode.context").new(server, range)
            return require("opencode.api.prompt").prompt("@this ...", context)
          end)
          :catch(function(err)
            if err then vim.notify(err, vim.log.levels.ERROR, { title = "opencode" }) end
          end)
      end

      local function append_operator(focus)
        _G.opencode_append_focus = focus
        vim.o.operatorfunc = "v:lua.opencode_append_operator"
        return "g@"
      end

      vim.keymap.set({ "n", "x" }, "go", function() return append_operator(true) end,
        { desc = "Add range to opencode (focus opencode)", expr = true })
      vim.keymap.set("n", "goo", function() return append_operator(true) .. "_" end,
        { desc = "Add line to opencode (focus opencode)", expr = true })
      -- Stack more ranges without leaving Neovim
      vim.keymap.set({ "n", "x" }, "gO", function() return append_operator(false) end,
        { desc = "Add range to opencode (stay in nvim)", expr = true })

      -- You may want these if you use the opinionated `<C-a>` and `<C-x>` keymaps above — otherwise consider `<leader>o…` (and remove terminal mode from the `toggle` keymap)
      -- vim.keymap.set("n", "+", "<C-a>", { desc = "Increment under cursor", noremap = true })
      -- vim.keymap.set("n", "-", "<C-x>", { desc = "Decrement under cursor", noremap = true })
    end,
  }
}
