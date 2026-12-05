-- Bracket-based indentation for Ruka. Ruka's structure is delimited by
-- brackets (`{}`, `.{}`, `()`, `[]`), so the indent of a line follows from
-- the brackets left open on the line above, plus one rule for bodies written
-- on the line after a trailing `=>` or `=`.
--
-- Neovim's built-in tree-sitter support has no indentation, and the
-- nvim-treesitter indenter only serves parsers it installed itself.

local M = {}

local openers = { ["{"] = true, ["("] = true, ["["] = true }
local closers = { ["}"] = true, [")"] = true, ["]"] = true }

-- Counts the brackets a line leaves open, skipping strings, character
-- literals, and comments. Closers before any opener on the line close
-- brackets from earlier lines; the line's own indent already accounts for
-- them, so they are not counted.
local function unclosed_brackets(line)
    local depth = 0
    local index = 1

    while index <= #line do
        local char = line:sub(index, index)

        if line:sub(index, index + 1) == "//" then
            break
        elseif char == '"' or char == "'" then
            -- Skip to the matching quote, stepping over escapes.
            index = index + 1
            while index <= #line and line:sub(index, index) ~= char do
                if line:sub(index, index) == "\\" then
                    index = index + 1
                end
                index = index + 1
            end
        elseif openers[char] then
            depth = depth + 1
        elseif closers[char] and depth > 0 then
            depth = depth - 1
        end

        index = index + 1
    end

    return depth
end

local function code_part(line)
    return (line:gsub("%s*//.*$", ""))
end

-- A line ending in `=>` or `=` continues on the next line.
local function ends_with_continuation(line)
    local code = code_part(line)
    return code:match("=>%s*$") ~= nil or code:match("[^=!<>]=%s*$") ~= nil
end

function M.get(line_number)
    local previous_number = vim.fn.prevnonblank(line_number - 1)
    if previous_number == 0 then
        return 0
    end

    local shift = vim.fn.shiftwidth()
    local previous_line = vim.fn.getline(previous_number)
    local indent = vim.fn.indent(previous_number)

    if unclosed_brackets(previous_line) > 0 or ends_with_continuation(previous_line) then
        indent = indent + shift
    else
        -- The line after a one-line continuation body returns to the indent
        -- of the line that started it.
        local before_previous = vim.fn.prevnonblank(previous_number - 1)
        if before_previous > 0 and ends_with_continuation(vim.fn.getline(before_previous)) then
            indent = indent - shift
        end
    end

    local current_line = vim.fn.getline(line_number)
    if current_line:match("^%s*[})%]]") then
        indent = indent - shift
    end

    return math.max(indent, 0)
end

return M
