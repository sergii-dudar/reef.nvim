-- LSP client lookup helpers.
--
-- • get_clients_by_name — get all LSP clients by name (optionally buffer-scoped)
-- • get_client_by_name — get the first LSP client by name (optionally buffer-scoped)
-- • get_client_id_by_name — get LSP client ID by name
--
-- These wrap the built-in `vim.lsp.get_clients` (the canonical lookup API since
-- nvim 0.10) and are the single, preferred way to resolve a client by name.

local M = {}

--- Get all LSP clients matching `name`, optionally scoped to a buffer.
---@param name string client name (e.g. "jdtls")
---@param opts? { bufnr?: integer } extra filters forwarded to vim.lsp.get_clients
---@return vim.lsp.Client[]
function M.get_clients_by_name(name, opts)
    local filter = vim.tbl_extend("force", opts or {}, { name = name })
    return vim.lsp.get_clients(filter)
end

--- Get the first LSP client matching `name`, optionally scoped to a buffer.
---@param name string client name (e.g. "jdtls")
---@param opts? { bufnr?: integer } extra filters forwarded to vim.lsp.get_clients
---@return vim.lsp.Client|nil
function M.get_client_by_name(name, opts)
    return M.get_clients_by_name(name, opts)[1]
end

--[[ function M.get_client_id_by_name(name)
    local clients = vim.lsp.get_clients()
    for client_id, client in pairs(clients) do
        if client.name == name then
            return client_id
        end
    end
    return nil -- Return nil if no client with the specified name is found
end ]]

--- Get the id of the first LSP client matching `name`.
---@param name string client name (e.g. "jdtls")
---@return integer|nil
function M.get_client_id_by_name(name)
    local client = M.get_client_by_name(name)
    return client and client.id or nil
end

return M
