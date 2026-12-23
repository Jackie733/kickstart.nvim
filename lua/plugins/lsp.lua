return {
  {
    'mason-org/mason.nvim',
    cmd = { 'Mason', 'MasonUpdate', 'MasonInstall', 'MasonUninstall', 'MasonLog' },
    opts = {},
  },
  {
    'b0o/SchemaStore.nvim',
    lazy = true,
  },
  {
    'neovim/nvim-lspconfig',
    event = { 'BufReadPre', 'BufNewFile' },
    config = function()
      local project = require 'core.project'

      local function map_lsp(event, keys, func, desc, mode)
        mode = mode or 'n'
        vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = desc })
      end

      local function root_dir(root_fn, fallback_to_cwd)
        return function(bufnr, on_dir)
          local root = root_fn(bufnr)
          if root then
            on_dir(root)
          elseif fallback_to_cwd then
            on_dir(vim.fn.getcwd())
          end
        end
      end

      local function ts_source_action(kinds)
        kinds = type(kinds) == 'table' and kinds or { kinds }
        vim.lsp.buf.code_action {
          apply = true,
          context = {
            only = kinds,
            diagnostics = {},
          },
        }
      end

      local function frontend_fix_all(bufnr)
        local clients = vim.lsp.get_clients { bufnr = bufnr }
        for _, client in ipairs(clients) do
          if client.name == 'oxlint' then
            client:exec_cmd({
              title = 'Apply Oxlint automatic fixes',
              command = 'oxc.fixAll',
              arguments = { { uri = vim.uri_from_bufnr(bufnr) } },
            }, { bufnr = bufnr })
            return
          end
        end
        for _, client in ipairs(clients) do
          if client.name == 'eslint' then
            ts_source_action { 'source.fixAll.eslint', 'source.fixAll' }
            return
          end
        end
        ts_source_action { 'source.fixAll', 'source.fixAll.ts' }
      end

      local function ts_go_to_source_definition(client, bufnr)
        local params = vim.lsp.util.make_position_params(vim.api.nvim_get_current_win(), client.offset_encoding)
        client:exec_cmd({
          command = 'typescript.goToSourceDefinition',
          title = 'Go to source definition',
          arguments = { params.textDocument.uri, params.position },
        }, { bufnr = bufnr }, function(err, result)
          if err then
            vim.notify('Go to source definition failed: ' .. err.message, vim.log.levels.ERROR)
            return
          end
          if not result or vim.tbl_isempty(result) then
            vim.notify('No source definition found', vim.log.levels.INFO)
            return
          end
          vim.lsp.util.show_document(result[1], client.offset_encoding, { focus = true })
        end)
      end

      local function disable_formatting(client)
        client.server_capabilities.documentFormattingProvider = false
        client.server_capabilities.documentRangeFormattingProvider = false
      end

      vim.api.nvim_create_autocmd('LspAttach', {
        group = vim.api.nvim_create_augroup('tsien-lsp-attach', { clear = true }),
        callback = function(event)
          map_lsp(event, '<leader>cr', vim.lsp.buf.rename, '[C]ode [R]ename')
          map_lsp(event, '<leader>ca', vim.lsp.buf.code_action, '[C]ode [A]ction', { 'n', 'x' })
          map_lsp(event, 'gD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
          map_lsp(event, 'gd', function()
            Snacks.picker.lsp_definitions()
          end, '[G]oto [d]efinition')
          map_lsp(event, 'gr', function()
            Snacks.picker.lsp_references()
          end, '[G]oto [R]eferences')
          map_lsp(event, 'gI', function()
            Snacks.picker.lsp_implementations()
          end, '[G]oto [I]mplementation')
          map_lsp(event, 'gy', function()
            Snacks.picker.lsp_type_definitions()
          end, '[G]oto T[y]pe Definition')
          map_lsp(event, '<leader>cs', function()
            Snacks.picker.lsp_symbols()
          end, '[C]ode [S]ymbols')
          map_lsp(event, '<leader>cS', function()
            Snacks.picker.lsp_workspace_symbols()
          end, '[C]ode Workspace [S]ymbols')
          map_lsp(event, 'K', function()
            vim.lsp.buf.hover()
          end, 'Hover Documentation')

          local client = vim.lsp.get_client_by_id(event.data.client_id)
          if client and client.name == 'vtsls' then
            map_lsp(event, '<leader>co', function()
              ts_source_action { 'source.organizeImports', 'source.organizeImports.ts' }
            end, '[C]ode [O]rganize Imports')
            map_lsp(event, '<leader>cU', function()
              ts_source_action { 'source.removeUnused', 'source.removeUnused.ts' }
            end, '[C]ode Remove [U]nused')
            map_lsp(event, 'gS', function()
              ts_go_to_source_definition(client, event.buf)
            end, '[G]oto [S]ource Definition')
          end

          if client and (client.name == 'vtsls' or client.name == 'oxlint' or client.name == 'eslint') then
            map_lsp(event, '<leader>cF', function()
              frontend_fix_all(event.buf)
            end, '[C]ode [F]ix All')
          end
        end,
      })

      vim.diagnostic.config {
        severity_sort = true,
        float = { border = 'rounded', source = 'if_many' },
        underline = { severity = vim.diagnostic.severity.ERROR },
        signs = vim.g.have_nerd_font and {
          text = {
            [vim.diagnostic.severity.ERROR] = TsienVim.icons.diagnostics.Error,
            [vim.diagnostic.severity.WARN] = TsienVim.icons.diagnostics.Warn,
            [vim.diagnostic.severity.INFO] = TsienVim.icons.diagnostics.Info,
            [vim.diagnostic.severity.HINT] = TsienVim.icons.diagnostics.Hint,
          },
        } or {},
        -- Rendered cleanly with multiline support by tiny-inline-diagnostic.nvim
        virtual_text = false,
      }

      -- Declare blink.cmp completion capabilities globally before LSPs start without eagerly loading blink.cmp.
      vim.lsp.config('*', {
        capabilities = {
          textDocument = {
            completion = {
              completionItem = {
                snippetSupport = true,
                deprecatedSupport = true,
                insertReplaceSupport = true,
                labelDetailsSupport = true,
                documentationFormat = { 'markdown', 'plaintext' },
                tagSupport = { valueSet = { 1 } },
                resolveSupport = {
                  properties = {
                    'documentation',
                    'detail',
                    'additionalTextEdits',
                    'command',
                    'data',
                  },
                },
                insertTextModeSupport = { valueSet = { 1 } },
              },
              completionList = {
                itemDefaults = {
                  'commitCharacters',
                  'editRange',
                  'insertTextFormat',
                  'insertTextMode',
                  'data',
                },
              },
              contextSupport = true,
              insertTextMode = 1,
            },
          },
        },
      })

      local vue_language_server_path = vim.fn.stdpath 'data' .. '/mason/packages/vue-language-server/node_modules/@vue/language-server'

      local ts_inlay_hints = {
        enumMemberValues = { enabled = true },
        functionLikeReturnTypes = { enabled = true },
        parameterNames = { enabled = 'literals' },
        parameterTypes = { enabled = true },
        propertyDeclarationTypes = { enabled = true },
        variableTypes = { enabled = false },
      }

      local servers = {
        lua_ls = {
          settings = {
            Lua = {
              completion = { callSnippet = 'Replace' },
            },
          },
        },
        vtsls = {
          root_dir = root_dir(project.frontend_root, true),
          filetypes = { 'javascript', 'javascriptreact', 'typescript', 'typescriptreact', 'vue' },
          settings = {
            vtsls = {
              autoUseWorkspaceTsdk = true,
              enableMoveToFileCodeAction = true,
              experimental = {
                maxInlayHintLength = 30,
                completion = { enableServerSideFuzzyMatch = true },
              },
              tsserver = {
                maxTsServerMemory = 4096,
                globalPlugins = {
                  {
                    name = '@vue/typescript-plugin',
                    location = vue_language_server_path,
                    languages = { 'vue' },
                    configNamespace = 'typescript',
                    enableForWorkspaceTypeScriptVersions = true,
                  },
                },
              },
            },
            typescript = {
              updateImportsOnFileMove = { enabled = 'always' },
              suggest = { completeFunctionCalls = true },
              inlayHints = ts_inlay_hints,
            },
            javascript = {
              updateImportsOnFileMove = { enabled = 'always' },
              suggest = { completeFunctionCalls = true },
              inlayHints = ts_inlay_hints,
            },
          },
          before_init = function(_, config)
            local root = type(config.root_dir) == 'string' and config.root_dir or vim.fn.getcwd()
            local ts_version = project.workspace_typescript_version(root)
            if not ts_version or project.supports_vue_typescript_plugin(ts_version) then
              return
            end

            -- Mutate config.settings in place: Neovim binds client.settings to config.settings
            -- before invoking before_init (vim.lsp.start already deep-copied config per client).
            config.settings = config.settings or {}
            config.settings.vtsls = config.settings.vtsls or {}
            if project.has_vue_workspace(root) then
              -- @vue/language-core 3.x requires TypeScript >= 5 (e.g. ts.isSatisfiesExpression).
              -- Fall back to vtsls's bundled TypeScript so Vue and TS LSP stay functional.
              config.settings.vtsls.autoUseWorkspaceTsdk = false
            else
              local plugins = config.settings.vtsls.tsserver and config.settings.vtsls.tsserver.globalPlugins or {}
              for _, plugin in ipairs(plugins) do
                if plugin.name == '@vue/typescript-plugin' then
                  plugin.enableForWorkspaceTypeScriptVersions = false
                end
              end
            end
          end,
          on_attach = function(client, bufnr)
            disable_formatting(client)
            if vim.bo[bufnr].filetype == 'vue' then
              -- Neovim 0.12 accepts a buffer or a client filter, never both.
              -- Treesitter owns Vue colors; retain semantic tokens in TS/JS buffers.
              vim.lsp.semantic_tokens.enable(false, { bufnr = bufnr })
            end
          end,
        },
        vue_ls = {
          root_dir = root_dir(project.frontend_root, true),
          on_attach = disable_formatting,
        },
        eslint = {
          root_dir = root_dir(project.eslint_root),
          settings = {
            workingDirectory = { mode = 'auto' },
            format = false,
          },
        },
        oxlint = {
          root_dir = root_dir(project.oxlint_root),
        },
        tailwindcss = {
          root_dir = root_dir(project.tailwindcss_root),
          filetypes = {
            'html',
            'css',
            'scss',
            'javascript',
            'javascriptreact',
            'typescript',
            'typescriptreact',
            'vue',
          },
          settings = {
            tailwindCSS = {
              includeLanguages = {
                html = 'html',
                javascript = 'javascript',
                javascriptreact = 'javascriptreact',
                typescript = 'typescript',
                typescriptreact = 'typescriptreact',
                vue = 'html',
              },
              experimental = {
                classRegex = {
                  { [[(?:cn|clsx|classNames|twMerge)\(([^)]*)\)]], [=[["'`]([^"'`]*).*?["'`]]=] },
                  { [[cva\(([^)]*)\)]], [=[["'`]([^"'`]*).*?["'`]]=] },
                  { [[tv\(([^)]*)\)]], [=[["'`]([^"'`]*).*?["'`]]=] },
                },
              },
            },
          },
        },
        html = {},
        cssls = {},
        jsonls = {
          before_init = function(_, config)
            config.settings = config.settings or {}
            config.settings.json = vim.tbl_deep_extend('force', config.settings.json or {}, {
              schemas = require('schemastore').json.schemas(),
              validate = { enable = true },
            })
          end,
        },
        yamlls = {
          before_init = function(_, config)
            config.settings = config.settings or {}
            config.settings.yaml = vim.tbl_deep_extend('force', config.settings.yaml or {}, {
              schemaStore = { enable = false, url = '' },
              schemas = require('schemastore').yaml.schemas(),
              validate = true,
              keyOrdering = false,
            })
          end,
        },
        basedpyright = {
          root_dir = root_dir(project.python_root, true),
          settings = {
            basedpyright = {
              disableOrganizeImports = true,
              analysis = {
                typeCheckingMode = 'standard',
                autoImportCompletions = true,
                diagnosticSeverityOverrides = {
                  reportUnusedImport = 'none',
                  reportUnusedVariable = 'none',
                },
              },
            },
          },
          before_init = function(_, config)
            local root = type(config.root_dir) == 'string' and config.root_dir or vim.fn.getcwd()
            config.settings = config.settings or {}
            config.settings.python = vim.tbl_deep_extend('force', config.settings.python or {}, {
              pythonPath = project.python_path_for_root(root),
            })
          end,
        },
        ruff = {
          root_dir = root_dir(project.python_root, true),
          init_options = {
            settings = {
              logLevel = 'error',
            },
          },
          on_attach = function(client)
            client.server_capabilities.hoverProvider = false
          end,
        },
        sqruff = {},
        taplo = {},
        sqls = {
          root_dir = root_dir(function(bufnr)
            return vim.fs.root(bufnr, { '.sqruff', '.git' })
          end, true),
          on_attach = disable_formatting,
        },
      }

      local dependencies = require 'core.dependencies'
      local server_names = vim.tbl_keys(dependencies.servers)
      table.sort(server_names)
      if vim.fn.executable 'sqls' == 1 or vim.fn.executable 'go' == 1 then
        table.insert(server_names, 'sqls')
      end
      for _, server_name in ipairs(server_names) do
        vim.lsp.config(server_name, servers[server_name])
      end

      vim.lsp.enable(server_names)
      vim.api.nvim_set_hl(0, '@lsp.type.component.vue', { link = '@type' })
    end,
  },
}
