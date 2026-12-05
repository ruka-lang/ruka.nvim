if vim.b.did_indent then
    return
end
vim.b.did_indent = true

vim.bo.indentexpr = "v:lua.require'ruka.indent'.get(v:lnum)"
-- Re-indent when a closing bracket is typed at the start of a line.
vim.bo.indentkeys = "0},0),0],!^F,o,O,e"
vim.bo.smartindent = false

vim.b.undo_indent = "setlocal indentexpr< indentkeys< smartindent<"
