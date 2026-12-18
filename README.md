# reef.nvim

Shared Lua helpers for my Neovim config and my own plugins, for example
[mapstruct.nvim](https://github.com/sergii-dudar/mapstruct.nvim) and
[java-refactor-resolver.nvim](https://github.com/sergii-dudar/java-refactor-resolver.nvim). The plugins stand on it
like islands on a reef.

It is a library only: no commands, no keymaps and no `setup()`.

## Modules

- `reef.log`: a file logger for each component, in `stdpath("log")`.
- `reef.state`: a small key/value store kept in a JSON file.
- `reef.util`: helpers for the cursor, buffers and files.
- `reef.buffer`: find the loaded buffer of a file path, show a scratch buffer in a bottom split.
- `reef.window`: save the window and cursor view, and go back to it (one saved position for all callers).
- `reef.lsp`: find LSP clients by name.
- `reef.list`, `reef.string`: small list and string helpers.
- `reef.file`: read a file.
- `reef.xml`: an XML parser.
- `reef.ui.spinner`: a progress spinner in a notification.
- `reef.snacks.picker`: keep the target line in view after a picker jump.
- `reef.dap.lua`: the nvim-dap adapter of local-lua-debugger-vscode.
- `reef.rust.ts`: the Rust test or `main` at the cursor, and whether a file has tests.
- `reef.java.*`: Java helpers on top of jdtls and Treesitter:
  - `classpath`: the project classpath from jdtls.
  - `ts`: the class, method and test method under the cursor.
  - `jdtls`: find a class by name and open it, the full name of a workspace symbol.
  - `common`: search classes by an abbreviated package (`c.e.s.MyClass`), the project and the build layout
    (Maven / Gradle) of a path.
  - `pom`: the artifactId of a Maven project.

## Usage

```lua
local log = require("reef.log").new({ name = "MyPlugin", filename = "my-plugin.log" })
log.info("server started")

local state = require("reef.state").new({ path = vim.fn.stdpath("state") .. "/my-plugin.json" })
local show_tests = state.toggle("show_tests", false)
```

## Install

In the spec of a plugin that uses it ([lazy.nvim](https://github.com/folke/lazy.nvim)):

```lua
{
    "sergii-dudar/my-plugin.nvim",
    dependencies = { "sergii-dudar/reef.nvim" },
}
```

If your config calls `require("reef...")` while lazy.nvim reads the specs, put reef on the runtimepath before
`require("lazy").setup()`, in the same way as lazy.nvim itself:

```lua
local reefpath = vim.fn.stdpath("data") .. "/lazy/reef.nvim"
if not vim.uv.fs_stat(reefpath) then
    vim.fn.system({ "git", "clone", "https://github.com/sergii-dudar/reef.nvim.git", reefpath })
end
vim.opt.rtp:prepend(reefpath)

require("lazy").setup({
    -- ...
    performance = { rtp = { paths = { reefpath } } }, -- lazy.nvim resets the runtimepath
})
```

## Tests

Run `busted` in the repo root. `tests/reef/spec_helper.lua` is a fake `vim` for busted specs. My config and my
plugins use it too.

## Requirements

- Neovim 0.13 (the version I use and test with).
- [snacks.nvim](https://github.com/folke/snacks.nvim) for `reef.ui.spinner` and `reef.snacks.picker`.
- A running jdtls and the Java Treesitter parser for `reef.java.*`.

**Status: stable beta.** My config and my plugins use it every day, and it has automated tests. The API can still
change.