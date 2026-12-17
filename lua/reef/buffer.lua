-- Buffer helpers.
--
-- • find_buf_by_path — loaded buffer of a file path

local M = {}

--- Find the loaded buffer of a file path (both sides compared as full paths).
---@param path string
---@return integer|nil
function M.find_buf_by_path(path)
    path = vim.fn.fnamemodify(path, ":p")
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(buf) then
            local name = vim.api.nvim_buf_get_name(buf)
            if name ~= "" and vim.fn.fnamemodify(name, ":p") == path then
                return buf
            end
        end
    end

    return nil
end

return M
