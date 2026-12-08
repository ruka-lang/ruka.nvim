local M = {}

-- Three levels up from lua/ruka/init.lua.
local plugin_root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h:h")

M.config = {
    -- Path to a local tree-sitter-ruka checkout, for working on the grammar.
    -- When unset, grammar_url is cloned into Neovim's cache directory.
    grammar_path = nil,
    grammar_url = "https://github.com/ruka-lang/tree-sitter-ruka",
    -- The command that starts the language server, which is part of the `ruka`
    -- tool. Set to false to start no server.
    server = { "ruka", "lsp" },
}

function M.setup(options)
    M.config = vim.tbl_deep_extend("force", M.config, options or {})
end

-- Starts the language server for a buffer, or joins the buffer to a server
-- already running for the same folder. Nothing is done, and nothing is said,
-- when the tool is not installed: highlighting works without it.
function M.start_server(buffer)
    local command = M.config.server
    if not command then
        return
    end

    command = { vim.fn.expand(command[1]), unpack(command, 2) }
    if vim.fn.executable(command[1]) ~= 1 then
        return
    end

    -- A package is the folder that holds a package.ruka. A lone file is served
    -- from its own folder.
    local root = vim.fs.root(buffer, { "package.ruka", ".git" })
        or vim.fs.dirname(vim.api.nvim_buf_get_name(buffer))

    vim.lsp.start({ name = "ruka", cmd = command, root_dir = root }, { bufnr = buffer })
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
