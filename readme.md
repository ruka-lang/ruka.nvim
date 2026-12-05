# `ruka.nvim`
[![License: APACHE](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](https://opensource.org/licenses/Apache-2.0) |
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

Neovim support for the `Ruka` programming language: filetype detection, buffer settings, and tree-sitter syntax highlighting. Requires Neovim 0.12 or later; it uses Neovim's built-in tree-sitter support and does not need nvim-treesitter. Building the parser needs a C compiler (`cc`).

## Install

With [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{
    dir = "~/ruka-lang/ruka.nvim",
    ft = "ruka",
    build = function()
        require("ruka").build()
    end,
}
```

`build` compiles the parser into `parser/ruka.so` and copies the highlight queries into `queries/ruka/`. Run `:RukaBuild` again after the grammar changes, then restart Neovim.

The grammar is taken from a sibling `tree-sitter-ruka` checkout when there is one, otherwise it is cloned. To use another checkout:

```lua
require("ruka").setup({ grammar_path = "~/src/tree-sitter-ruka" })
```

## Tests

```sh
nvim --headless --clean -l tests/smoke.lua
```

# License
`Ruka` is distributed under the terms of both the MIT license and the Apache License (Version 2.0). See license-apache and license-mit for details.
