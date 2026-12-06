-- Headless indentation tests for Ruka buffers.
--
-- Run from the plugin root: nvim --headless --clean -l tests/indent.lua

local plugin_root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.runtimepath:prepend(plugin_root)

-- The plugin joins the runtimepath after startup, so source what Neovim
-- would have sourced from it at startup.
vim.cmd("filetype plugin indent on")
vim.cmd("runtime! ftdetect/ruka.lua")

local failures = 0

local function check(actual, expected, message)
    if vim.deep_equal(actual, expected) then
        print("ok   " .. message)
    else
        print("FAIL " .. message)
        print("     expected " .. vim.inspect(expected))
        print("     actual   " .. vim.inspect(actual))
        failures = failures + 1
    end
end

local scratch = vim.fn.tempname() .. ".ruka"

-- Types `keys` into a fresh Ruka buffer, starting in normal mode.
local function type_into_buffer(keys)
    vim.cmd.edit({ scratch, bang = true })
    vim.api.nvim_buf_set_lines(0, 0, -1, false, {})
    local termcodes = vim.api.nvim_replace_termcodes(keys, true, false, true)
    vim.api.nvim_feedkeys(termcodes, "xt", false)
    return vim.api.nvim_buf_get_lines(0, 0, -1, false)
end

-- Indent the expression computes for each line of `lines`.
local function indents_for(lines)
    vim.cmd.edit({ scratch, bang = true })
    vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)

    local indents = {}
    for line_number = 1, #lines do
        vim.v.lnum = line_number
        table.insert(indents, vim.fn.eval(vim.bo.indentexpr))
    end
    return indents
end

check(
    type_into_buffer("iconst x = () {<CR>body<CR>}<Esc>"),
    { "const x = () {", "    body", "}" },
    "a line after `{` is indented, and `}` returns to the opening line's indent"
)

-- What autopairs plugins do on <CR> between brackets: split the pair, then
-- open a line above the closing bracket.
check(
    type_into_buffer("iconst x = () {}<Left><CR><Esc>Obody<Esc>"),
    { "const x = () {", "    body", "}" },
    "splitting `{}` indents the inner line, not the closing brace"
)

check(
    indents_for({
        "const main = () {",
        "    let p = point{",
        "        x = 1.0",
        "    }",
        "    if ready {",
        "        go()",
        "    } else {",
        "        stop()",
        "    }",
        "    call(",
        "        a,",
        "    )",
        "}",
    }),
    { 0, 4, 8, 4, 4, 8, 4, 8, 4, 4, 8, 4, 0 },
    "nested braces, data literals, `} else {`, and argument lists"
)

check(
    indents_for({
        "const area = match (s) {",
        "    circle(r) =>",
        "        3.14159 * r * r,",
        "    empty => 0.0,",
        "}",
    }),
    { 0, 4, 8, 4, 0 },
    "a match arm body after a trailing `=>` is indented for one line"
)

check(
    indents_for({
        'const s = "{"',
        "const t = '{' // {",
        "const u = 1",
    }),
    { 0, 0, 0 },
    "brackets inside strings, characters, and comments are ignored"
)

vim.cmd("cquit " .. (failures > 0 and 1 or 0))
