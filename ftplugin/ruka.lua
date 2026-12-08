if vim.b.did_ftplugin then
    return
end
vim.b.did_ftplugin = true

vim.bo.commentstring = "// %s"
vim.bo.comments = "s1:/*,mb:*,ex:*/,://"
vim.bo.shiftwidth = 4
vim.bo.tabstop = 4
vim.bo.softtabstop = 4
vim.bo.expandtab = true

vim.b.undo_ftplugin = "setlocal commentstring< comments< shiftwidth< tabstop< softtabstop< expandtab<"

-- The parser only exists after :RukaBuild, so a missing parser is expected
-- on first install rather than an error.
local started = pcall(vim.treesitter.start)
if not started then
    vim.notify_once("ruka.nvim: no Ruka parser yet, run :RukaBuild", vim.log.levels.WARN)
end

require("ruka").start_server(vim.api.nvim_get_current_buf())
