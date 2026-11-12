-- winbar を有効にし、nvim-navic が提供する文字列を表示
vim.o.winbar = "%{%v:lua.require'nvim-navic'.get_location()%}"
local navic = require("nvim-navic")
local capabilities = vim.lsp.protocol.make_client_capabilities()
vim.lsp.config('*', {
  on_attach = function(client, bufnr)
    -- nvim-navic の初期化
    if client.server_capabilities.documentSymbolProvider then
      navic.attach(client, bufnr)
    end

    -- Buffer local mappings.
    local opts = { buffer = bufnr }
    vim.keymap.set('n', 'gD', vim.lsp.buf.declaration, opts)
    -- ruby-lsp は同一位置の定義を重複して返す場合がある。
    -- 重複を除去し、候補が1件に畳めた場合は quickfix を開かず定義へ直接ジャンプする。
    local function goto_definition()
      vim.lsp.buf.definition({
        on_list = function(list)
          local seen, items = {}, {}
          for _, item in ipairs(list.items) do
            local key = table.concat({ item.filename, item.lnum, item.col }, ':')
            if not seen[key] then
              seen[key] = true
              table.insert(items, item)
            end
          end

          if #items == 1 then
            local item = items[1]
            local from = vim.fn.getpos('.')
            from[1] = vim.api.nvim_get_current_buf()
            vim.cmd("normal! m'")
            vim.fn.settagstack(vim.fn.win_getid(), {
              items = { { tagname = vim.fn.expand('<cword>'), from = from } },
            }, 't')
            vim.cmd.edit(vim.fn.fnameescape(item.filename))
            vim.api.nvim_win_set_cursor(0, { item.lnum, item.col - 1 })
            vim.cmd('normal! zv')
            return
          end

          vim.fn.setqflist({}, ' ', { title = list.title, items = items })
          vim.cmd('botright copen')
        end,
      })
    end
    vim.keymap.set('n', 'gd', goto_definition, opts)
    vim.keymap.set('n', 'K', vim.lsp.buf.hover, opts)
    vim.keymap.set('n', '<f2>', vim.lsp.buf.rename, opts)
    vim.keymap.set('n', 'gr', vim.lsp.buf.references, opts)
    vim.keymap.set('n', '<f8>', function()
      vim.lsp.buf.format { async = true }
    end, opts)
  end,
  capabilities = capabilities,
})

vim.lsp.config("pylsp", {
  settings = {
    pylsp = {
      plugins = {
        pycodestyle = {
          enabled = true,
          maxLineLength = 30,
          --ignore = { "E501", "W391" },
        },
        mccabe = { enabled = true, },
        autopep8 = { enabled = true, },
        napf = { enabled = true, },
        mypy = { enabled = true, }
      }
    }
  }
})
vim.lsp.enable("pylsp")

vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      diagnostics = {
        globals = { "vim" }
      }
    }
  }
})

vim.lsp.config("denols", {
})

vim.lsp.config("ruby-lsp", {
  cmd = { "rbenv", "exec", "ruby-lsp"},
  filetypes = { 'ruby', 'eruby' },
  root_markers = { 'Gemfile', '.git'}
})
vim.lsp.enable("ruby-lsp")

vim.lsp.config("rubocop", {
  cmd = { "bundle", "exec", "rubocop", "--lsp" },
  root_dir = require("lspconfig.util").root_pattern("Gemfile", ".git"),
})

vim.lsp.config("bashls", {
  cmd = {
    "node",
    vim.fn.stdpath("data") .. "/mason/packages/bash-language-server/node_modules/.bin/bash-language-server",
    "start"
  },
})
vim.lsp.enable("bashls")

vim.lsp.config("ts_ls", {
  filetypes = { 'javascript' },
})
vim.lsp.enable("ts_ls")

-- Diagnostic の設定
vim.diagnostic.enable(true)

-- ファイル保存時にも診断設定を再適用する
vim.api.nvim_create_autocmd("BufWritePost", {
  callback = function()
    vim.diagnostic.enable(true)
    vim.diagnostic.config({
      update_in_insert = true
    })
  end,
})
vim.diagnostic.config({
  update_in_insert = true,
  virtual_text = {
    format = function(diagnostic)
      return string.format(
        "(%s->%s) %s",
        diagnostic.source,
        diagnostic.code,
        diagnostic.message
      )
    end,
  },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = "!e",
      [vim.diagnostic.severity.WARN] = "!w",
      [vim.diagnostic.severity.INFO] = "!i",
      [vim.diagnostic.severity.HINT] = "!h",
    },
    linehl = {
      [vim.diagnostic.severity.ERROR] = "hl-DiagnosticSignError",
      [vim.diagnostic.severity.WARN] = "hl-DiagnosticSignWarn",
      [vim.diagnostic.severity.INFO] = "hl-DiagnosticSignInfo",
      [vim.diagnostic.severity.HINT] = "hl-DiagnosticSignHint",
    },
    numhl = {
      [vim.diagnostic.severity.ERROR] = "hl-DiagnosticSignError",
      [vim.diagnostic.severity.WARN] = "hl-DiagnosticSignWarn",
      [vim.diagnostic.severity.INFO] = "hl-DiagnosticSignInfo",
      [vim.diagnostic.severity.HINT] = "hl-DiagnosticSignHint",
    },
  },
})
