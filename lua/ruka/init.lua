local M = {}

-- Three levels up from lua/ruka/init.lua.
local plugin_root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h:h")

M.config = {
    -- Path to a tree-sitter-ruka checkout. When unset, a sibling checkout
    -- (../tree-sitter-ruka) is used if present, otherwise grammar_url is cloned.
    grammar_path = nil,
    grammar_url = "https://github.com/ruka-lang/tree-sitter-ruka",
}

function M.setup(options)
    M.config = vim.tbl_deep_extend("force", M.config, options or {})
end

local function run(command)
    local result = vim.system(command, { text = true }):wait()
    if result.code ~= 0 then
        error(("ruka.nvim: `%s` failed:\n%s"):format(table.concat(command, " "), result.stderr))
    end
end

local function grammar_directory()
    if M.config.grammar_path then
        return vim.fn.fnamemodify(vim.fn.expand(M.config.grammar_path), ":p")
    end

    local sibling = vim.fs.normalize(plugin_root .. "/../tree-sitter-ruka")
    if vim.fn.isdirectory(sibling) == 1 then
        return sibling
    end

    local clone = vim.fn.stdpath("cache") .. "/ruka.nvim/tree-sitter-ruka"
    if vim.fn.isdirectory(clone) == 1 then
        run({ "git", "-C", clone, "pull", "--ff-only" })
    else
        run({ "git", "clone", "--depth", "1", M.config.grammar_url, clone })
    end
    return clone
end

-- Compiles the parser into parser/ruka.so and copies the grammar's queries
-- into queries/ruka/, both on this plugin's runtimepath, so Neovim's built-in
-- tree-sitter support finds them without nvim-treesitter.
function M.build()
    local grammar = grammar_directory()
    local source = grammar .. "/src"

    vim.fn.mkdir(plugin_root .. "/parser", "p")
    run({
        "cc", "-shared", "-fPIC", "-O2", "-std=c11",
        "-I", source,
        source .. "/parser.c",
        source .. "/scanner.c",
        "-o", plugin_root .. "/parser/ruka.so",
    })

    local queries = plugin_root .. "/queries/ruka"
    vim.fn.mkdir(queries, "p")
    for _, query in ipairs(vim.fn.glob(grammar .. "/queries/*.scm", false, true)) do
        vim.uv.fs_copyfile(query, queries .. "/" .. vim.fs.basename(query))
    end

    vim.notify("ruka.nvim: built parser from " .. grammar)
end

return M
