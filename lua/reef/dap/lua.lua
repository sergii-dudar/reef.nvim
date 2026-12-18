-- nvim-dap adapter for local-lua-debugger-vscode (installed with Mason). It debugs Lua that runs in a separate
-- Lua 5.x process (a plain .lua file, a busted run); osv cannot do that, it debugs the Lua of Neovim itself.
--
-- • default_extension_path — the Mason folder of the extension
-- • ensure_adapter — register the `local-lua` adapter once

local M = {}

--- Mason folder of the local-lua-debugger-vscode extension.
---@return string
function M.default_extension_path()
    return vim.fn.stdpath("data") .. "/mason/packages/local-lua-debugger-vscode/extension"
end

--- Lazily register the `local-lua` adapter (idempotent).
---@param ext_path? string extension folder (default: `default_extension_path()`)
---@return boolean ok, string|nil err
function M.ensure_adapter(ext_path)
    ext_path = ext_path or M.default_extension_path()
    local ok, dap = pcall(require, "dap")
    if not ok then
        return false, "nvim-dap not installed"
    end
    if vim.fn.isdirectory(ext_path) == 0 then
        return false, "local-lua-debugger-vscode not found at " .. ext_path .. " (install via :Mason)"
    end
    if not dap.adapters["local-lua"] then
        dap.adapters["local-lua"] = {
            type = "executable",
            command = "node",
            args = { ext_path .. "/extension/debugAdapter.js" },
            enrich_config = function(config, on_config)
                if not config["extensionPath"] then
                    config = vim.deepcopy(config)
                    config.extensionPath = ext_path
                end
                on_config(config)
            end,
        }
    end
    return true
end

return M
