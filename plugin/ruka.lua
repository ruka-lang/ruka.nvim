vim.api.nvim_create_user_command("RukaBuild", function()
    require("ruka").build()
end, { desc = "Build the Ruka tree-sitter parser and install its queries" })
