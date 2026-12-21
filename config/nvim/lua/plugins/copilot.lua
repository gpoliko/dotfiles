return {
  "zbirenbaum/copilot.lua",
  cmd = "Copilot",
  event = "InsertEnter",
  config = function()
    require('copilot').setup({
      panel = {
        enabled = true,
        auto_refresh = false,
        keymap = {
          jump_prev = "[[",
          jump_next = "]]",
          accept = "<CR>",
          refresh = "gr",
          open = "<M-CR>"  -- Option+Enter on MacBook Pro
        },
        layout = {
          position = "bottom",
          ratio = 0.4
        },
      },
      suggestion = {
        enabled = true,
        auto_trigger = true,  -- Changed to true for automatic suggestions
        hide_during_completion = true,
        debounce = 75,
        keymap = {
          accept = "<M-l>",  -- Option+L on MacBook Pro
          accept_word = false,
          accept_line = false,
          next = "<M-]>",  -- Option+] on MacBook Pro
          prev = "<M-[>",  -- Option+[ on MacBook Pro
          dismiss = "<C-]>",  -- Control+] on MacBook Pro
        },
      },
      filetypes = {
        yaml = false,
        markdown = false,
        help = false,
        gitcommit = false,
        gitrebase = false,
        hgcommit = false,
        svn = false,
        cvs = false,
        ["."] = false,
      },
      copilot_node_command = 'node',
      server_opts_overrides = {},
    })
  end,
}
