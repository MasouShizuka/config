local environment = require("utils.environment")

return {
    {
        "MeanderingProgrammer/render-markdown.nvim",
        cmd = {
            "RenderMarkdown",
        },
        cond = not environment.is_vscode and environment.treesitter_enable,
        dependencies = {
            "nvim-tree/nvim-web-devicons",
            "romus204/tree-sitter-manager.nvim",
        },
        event = {
            "User MarkdownFile",
        },
        opts = function()
            local icons = require("utils.icons")
            local utils = require("utils")

            -- https://github.com/OXY2DEV/markview.nvim
            utils.set_hl(0, "RenderMarkdownH1Bg", { bg = "#453244", fg = "#f38ba8" })
            utils.set_hl(0, "RenderMarkdownH2Bg", { bg = "#46393e", fg = "#fab387" })
            utils.set_hl(0, "RenderMarkdownH3Bg", { bg = "#464245", fg = "#f9e2af" })
            utils.set_hl(0, "RenderMarkdownH4Bg", { bg = "#374243", fg = "#a6e3a1" })
            utils.set_hl(0, "RenderMarkdownH5Bg", { bg = "#2e3d51", fg = "#74c7ec" })
            utils.set_hl(0, "RenderMarkdownH6Bg", { bg = "#393b54", fg = "#b4befe" })

            utils.set_hl(0, "RenderMarkdownH1", { fg = "#f38ba8" })
            utils.set_hl(0, "RenderMarkdownH2", { fg = "#fab387" })
            utils.set_hl(0, "RenderMarkdownH3", { fg = "#f9e2af" })
            utils.set_hl(0, "RenderMarkdownH4", { fg = "#a6e3a1" })
            utils.set_hl(0, "RenderMarkdownH5", { fg = "#74c7ec" })
            utils.set_hl(0, "RenderMarkdownH6", { fg = "#b4befe" })

            local overrides = {
                -- Override for different buftype values, @see :h 'buftype'.
                buftype = {},
            }
            for _, bt in ipairs(require("utils.buftype").skip_buftype_list) do
                overrides.buftype[bt] = {
                    enabled = false,
                }
            end

            return {
                latex = {
                    -- Turn on / off latex rendering.
                    enabled = false,
                },
                completions = {
                    -- Settings for in-process language server completions
                    lsp = { enabled = true },
                },
                heading = {
                    -- Replaces '#+' of 'atx_h._marker'.
                    -- Output is evaluated depending on the type.
                    -- | function | `value(context)`              |
                    -- | string[] | `cycle(value, context.level)` |
                    icons = {
                        icons.misc.format_header_1,
                        icons.misc.format_header_2,
                        icons.misc.format_header_3,
                        icons.misc.format_header_4,
                        icons.misc.format_header_5,
                        icons.misc.format_header_6,
                    },
                },
                code = {
                    -- Width of the code block background.
                    -- | block | width of the code block  |
                    -- | full  | full width of the window |
                    width = "block",
                    -- Determines how the top / bottom of code block are rendered.
                    -- | none  | do not render a border                               |
                    -- | thick | use the same highlight as the code body              |
                    -- | thin  | when lines are empty overlay the above & below icons |
                    -- | hide  | conceal lines unless language name or icon is added  |
                    border = "thin",
                },
                pipe_table = {
                    -- Pre configured settings largely for setting table border easier.
                    -- | heavy  | use thicker border characters     |
                    -- | double | use double line border characters |
                    -- | round  | use round border corners          |
                    -- | none   | does nothing                      |
                    preset = "round",
                },
                html = {
                    comment = {
                        -- Turn on / off HTML comment concealing.
                        conceal = false,
                    },
                },
                -- More granular configuration mechanism, allows different aspects of buffers to have their own
                -- behavior. Values default to the top level configuration if no override is provided. Supports
                -- the following fields:
                --   enabled, render_modes, debounce, anti_conceal, bullet, callout, checkbox, code, dash,
                --   document, heading, html, indent, inline_highlight, latex, link, padding, paragraph,
                --   pipe_table, quote, sign, win_options, yaml
                overrides = overrides,
            }
        end,
    },

    {
        "selimacerbas/mdkite.nvim",
        cmd = {
            "MdKite",
        },
        cond = not environment.is_vscode,
        dependencies = {
            "selimacerbas/kitehost.nvim",
        },
        opts = {},
    },

    {
        "yousefhadder/markdown-plus.nvim",
        init = function()
            require("utils").create_once_autocmd("User", {
                callback = function()
                    vim.api.nvim_create_autocmd("FileType", {
                        callback = function(args)
                            local utils = require("utils")

                            if utils.is_available("which-key.nvim") then
                                require("which-key").add({
                                    { "sm",  buffer = args.buf, group = "markdown",          mode = { "n", "x" } },
                                    { "smf", buffer = args.buf, group = "markdown footnote", mode = "n" },
                                    { "smt", buffer = args.buf, group = "markdown table",    mode = { "n", "x" } },
                                })
                            end

                            local function map_with_plug(mode, lhs, rhs, desc)
                                vim.keymap.set(mode, lhs, function()
                                    if not package.loaded["markdown-plus"] then
                                        utils.load_plugin("markdown-plus.nvim")
                                    end
                                    return rhs
                                end, { buf = args.buf, desc = desc, expr = true, silent = true })
                            end

                            -- Text Formatting
                            map_with_plug({ "n", "x" }, "smb", "<Plug>(MarkdownPlusBold)", "Toggle bold formatting")
                            map_with_plug({ "n", "x" }, "smi", "<Plug>(MarkdownPlusItalic)", "Toggle italic formatting")
                            map_with_plug({ "n", "x" }, "sms", "<Plug>(MarkdownPlusStrikethrough)", "Toggle strikethrough formatting")
                            map_with_plug({ "n", "x" }, "smc", "<Plug>(MarkdownPlusCode)", "Toggle inline code formatting")
                            map_with_plug({ "n", "x" }, "smh", "<Plug>(MarkdownPlusHighlight)", "Toggle highlight formatting")
                            map_with_plug({ "n", "x" }, "smu", "<Plug>(MarkdownPlusUnderline)", "Toggle underline formatting")
                            map_with_plug("x", "smC", "<Plug>(MarkdownPlusCodeBlock)", "Convert selection to code block")
                            map_with_plug({ "n", "x" }, "smx", "<Plug>(MarkdownPlusClearFormatting)", "Clear all formatting")

                            -- Headers & TOC
                            map_with_plug("n", "smtc", "<Plug>(MarkdownPlusGenerateTOC)", "Generate table of contents")
                            map_with_plug("n", "smtu", "<Plug>(MarkdownPlusUpdateTOC)", "Update table of contents")

                            -- Links
                            map_with_plug("n", "sml", "<Plug>(MarkdownPlusInsertLink)", "Insert markdown link")
                            map_with_plug("x", "sml", "<Plug>(MarkdownPlusSelectionToLink)", "Convert selection to link")
                            map_with_plug("n", "smU", "<Plug>(MarkdownPlusAutoLinkURL)", "Convert URL to markdown link")

                            -- Images
                            map_with_plug("n", "smp", "<Plug>(MarkdownPlusInsertImage)", "Insert markdown image")
                            map_with_plug("x", "smp", "<Plug>(MarkdownPlusSelectionToImage)", "Convert selection to image")

                            -- List Management
                            map_with_plug("i", "<cr>", "<Plug>(MarkdownPlusListEnter)", "Auto-continue list or split content")
                            map_with_plug("i", "<tab>", "<Plug>(MarkdownPlusListIndent)", "Indent list item")
                            map_with_plug("i", "<s-tab>", "<Plug>(MarkdownPlusListOutdent)", "Outdent list item")
                            map_with_plug("i", "<bs>", "<Plug>(MarkdownPlusListBackspace)", "Smart backspace (remove empty list)")
                            map_with_plug("n", "o", "<Plug>(MarkdownPlusNewListItemBelow)", "New list item below")
                            map_with_plug("n", "O", "<Plug>(MarkdownPlusNewListItemAbove)", "New list item above")
                            map_with_plug({ "n", "x" }, "<cr>", "<Plug>(MarkdownPlusToggleCheckbox)", "Toggle checkbox")

                            -- Quotes
                            map_with_plug({ "n", "x" }, "smq", "<Plug>(MarkdownPlusToggleQuote)", "Toggle blockquote")

                            -- Callouts
                            map_with_plug({ "n", "x" }, "smQ", "<Plug>(MarkdownPlusInsertCallout)", "Insert/wrap callout")

                            -- Footnotes
                            map_with_plug("n", "smff", "<Plug>(MarkdownPlusFootnoteInsert)", "Insert footnote")
                            map_with_plug("n", "smfd", "<Plug>(MarkdownPlusFootnoteDelete)", "Delete footnote")

                            -- Tables
                            map_with_plug("n", "smtt", "<Plug>(markdown-plus-table-create)", "Create new table")
                            map_with_plug("n", "smtf", "<Plug>(MarkdownPlusTableFormat)", "Format table")
                            map_with_plug("n", "<s-down>", "<Plug>(MarkdownPlusTableInsertRowBelow)", "Insert row below")
                            map_with_plug("n", "<s-up>", "<Plug>(MarkdownPlusTableInsertRowAbove)", "Insert row above")
                            map_with_plug("n", "dr", "<Plug>(MarkdownPlusTableDeleteRow)", "Delete row")
                            map_with_plug("n", "yr", "<Plug>(MarkdownPlusTableDuplicateColumn)", "Duplicate row")
                            map_with_plug("n", "<s-right>", "<Plug>(MarkdownPlusTableInsertColumnRight)", "Insert column right")
                            map_with_plug("n", "<s-left>", "<Plug>(MarkdownPlusTableInsertColumnLeft)", "Insert column left")
                            map_with_plug("n", "dc", "<Plug>(MarkdownPlusTableDeleteColumn)", "Delete column")
                            map_with_plug("n", "yc", "<Plug>(MarkdownPlusTableDuplicateColumn)", "Duplicate column")
                            map_with_plug("n", "smta", "<Plug>(MarkdownPlusTableToggleCellAlignment)", "Toggle cell alignment")
                            map_with_plug("n", "dC", "<Plug>(MarkdownPlusTableClearCell)", "Clear cell content")
                            map_with_plug("n", "<c-up>", "<Plug>(MarkdownPlusTableMoveRowUp)", "Move row up")
                            map_with_plug("n", "<c-down>", "<Plug>(MarkdownPlusTableMoveRowDown)", "Move row down")
                            map_with_plug("n", "<c-left>", "<Plug>(MarkdownPlusTableMoveColumnLeft)", "Move column left")
                            map_with_plug("n", "<c-right>", "<Plug>(MarkdownPlusTableMoveColumnRight)", "Move column right")
                            map_with_plug("n", "smtT", "<Plug>(MarkdownPlusTableTranspose)", "Transpose table")
                            map_with_plug("n", "smts", "<Plug>(MarkdownPlusTableSortAscending)", "Sort table by column (ascending)")
                            map_with_plug("n", "smtS", "<Plug>(MarkdownPlusTableSortDescending)", "Sort table by column (descending)")
                            map_with_plug("n", "smtv", "<Plug>(MarkdownPlusTableToCSV)", "Convert table to CSV")
                            map_with_plug("n", "smtV", "<Plug>(MarkdownPlusTableFromCSV)", "Convert CSV to table")
                            map_with_plug("n", "<left>", "<Plug>(MarkdownPlusTableNavLeft)", "Navigate to cell left or move cursor left")
                            map_with_plug("n", "<right>", "<Plug>(MarkdownPlusTableNavRight)", "Navigate to cell right or move cursor right")
                            map_with_plug("n", "<up>", "<Plug>(MarkdownPlusTableNavUp)", "Navigate to cell above or move cursor up")
                            map_with_plug("n", "<down>", "<Plug>(MarkdownPlusTableNavDown)", "Navigate to cell below or move cursor down")
                        end,
                        desc = "markdown-plus keymap",
                        group = vim.api.nvim_create_augroup("MarkdownPlusKeymap", { clear = true }),
                        pattern = "markdown",
                    })
                end,
                desc = "markdown-plus init",
                pattern = "IceLoad",
            })
        end,
        opts = {
            keymaps = {
                enabled = false,
            },

            table = {
                keymaps = {
                    enabled = false,
                    insert_mode_navigation = false,
                },
            },
        },
    },
}
