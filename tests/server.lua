-- Headless test of the language server: opens a Ruka file with a mistake in
-- it, and checks that the server starts, reports the mistake, finds where a
-- name is declared and says what it is.
--
-- It needs the `ruka` tool. Name it in RUKA when it is not on the PATH:
--     RUKA=~/src/ruka/bin/ruka nvim --headless --clean -l tests/server.lua

local plugin_root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.runtimepath:prepend(plugin_root)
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

local tool = vim.env.RUKA or "ruka"
if vim.fn.executable(tool) ~= 1 then
    print("skip no `" .. tool .. "` to run; name the tool in RUKA")
    vim.cmd("cquit 0")
end

require("ruka").setup({ server = { tool, "lsp" } })

local folder = vim.fn.tempname()
vim.fn.mkdir(folder, "p")
local path = folder .. "/main.ruka"
vim.fn.writefile({
    "/** Twice a number. */",
    "const twice = (n: int): int {",
    "    n * 2",
    "}",
    "",
    "const four = twice(wrong)",
}, path)

vim.cmd.edit(path)
local buffer = vim.api.nvim_get_current_buf()

local function client()
    return vim.lsp.get_clients({ bufnr = buffer, name = "ruka" })[1]
end

check(vim.wait(5000, function() return client() ~= nil and client().initialized end, 20),
    "the server starts for a Ruka file")

check(vim.wait(5000, function() return #vim.diagnostic.get(buffer) > 0 end, 20),
    "the server reports the mistake")

local found = vim.diagnostic.get(buffer)[1]
check(found ~= nil and found.message == "nothing here is named wrong", "the mistake is named as `ruka check` names it")
check(found ~= nil and found.lnum == 5 and found.col == 19, "the mistake is marked where it is")

local place = { textDocument = vim.lsp.util.make_text_document_params(buffer), position = { line = 5, character = 14 } }

local declared = client() and client():request_sync("textDocument/definition", place, 5000, buffer)
local range = declared and declared.result and declared.result.range
check(range ~= nil and range.start.line == 1 and range.start.character == 6, "a name leads to where it is declared")

local described = client() and client():request_sync("textDocument/hover", place, 5000, buffer)
local shown = described and described.result and described.result.contents.value or ""
check(shown:find("twice: (int) -> int", 1, true) ~= nil, "a name is shown with its type")
check(shown:find("Twice a number.", 1, true) ~= nil, "a name is shown with its doc comment")

-- Fixing the mistake takes the error away.
vim.api.nvim_buf_set_lines(buffer, 5, 6, false, { "const four = twice(2)" })
check(vim.wait(5000, function() return #vim.diagnostic.get(buffer) == 0 end, 20),
    "the error goes when the mistake is fixed")

require("ruka").setup({ server = false })
vim.cmd.edit(folder .. "/other.ruka")
vim.wait(200)
check(#vim.lsp.get_clients({ bufnr = vim.api.nvim_get_current_buf(), name = "ruka" }) == 0,
    "no server is started when it is turned off")

for _, running in ipairs(vim.lsp.get_clients()) do
    running:stop()
end
vim.fn.delete(folder, "rf")
vim.cmd("cquit " .. (failures > 0 and 1 or 0))
