-- Headless smoke test: builds the parser, opens a Ruka file, and checks that
-- filetype detection, buffer options, and tree-sitter highlighting work.
--
-- Run from the plugin root: nvim --headless --clean -l tests/smoke.lua

local plugin_root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.runtimepath:prepend(plugin_root)
-- The plugin joins the runtimepath after startup, so source what Neovim
-- would have sourced from it at startup.
vim.cmd("filetype plugin on")
vim.cmd("runtime! ftdetect/ruka.lua")
vim.cmd("runtime! plugin/ruka.lua")

local failures = 0

local function check(condition, message)
    if condition then
        print("ok   " .. message)
    else
        print("FAIL " .. message)
        failures = failures + 1
    end
end

local function captures_at(row, col)
    local names = {}
    for _, capture in ipairs(vim.treesitter.get_captures_at_pos(0, row, col)) do
        table.insert(names, capture.capture)
    end
    return names
end

-- Start from a fresh clone so the test exercises fetching the grammar repo.
local grammar_clone = vim.fn.stdpath("cache") .. "/ruka.nvim/tree-sitter-ruka"
vim.fn.delete(grammar_clone, "rf")

require("ruka").build()
check(vim.uv.fs_stat(grammar_clone .. "/src/parser.c") ~= nil, "build clones the tree-sitter-ruka repo")
check(vim.uv.fs_stat(plugin_root .. "/parser/ruka.so") ~= nil, "build writes parser/ruka.so")
check(vim.uv.fs_stat(plugin_root .. "/queries/ruka/highlights.scm") ~= nil, "build copies highlight queries")

vim.cmd.edit(plugin_root .. "/tests/sample.ruka")
local buffer = vim.api.nvim_get_current_buf()

check(vim.bo.filetype == "ruka", ".ruka files get the ruka filetype")
check(vim.bo.commentstring == "// %s", "commentstring uses line comments")
check(vim.bo.shiftwidth == 4 and vim.bo.expandtab, "indents with four spaces")
check(vim.treesitter.highlighter.active[buffer] ~= nil, "tree-sitter highlighting is active")

local tree = vim.treesitter.get_parser(buffer, "ruka"):parse()[1]
check(not tree:root():has_error(), "sample parses without errors")

check(vim.tbl_contains(captures_at(1, 0), "keyword"), "`const` is a keyword")
check(vim.tbl_contains(captures_at(0, 0), "comment.documentation"), "doc comments are captured")
check(vim.tbl_contains(captures_at(3, 6), "function.method"), "method names are captured")

vim.cmd("cquit " .. (failures > 0 and 1 or 0))
