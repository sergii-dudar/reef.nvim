-- Buffer helpers.
--
-- • find_buf_by_path — loaded buffer of a file path
-- • open_scratch_split — show a scratch buffer in a bottom split (`q` closes it)

local reef_window = require("reef.window")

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

---Open a scratch buffer in a bottom split with standard options.
---Sets buftype=nofile, bufhidden=wipe, filetype=log, modifiable=false.
---Adds `q` keymap to close the split and return to the previous window.
---@param bufnr integer Buffer to show (should already have content set)
---@param opts? { max_height?: integer, filetype?: string } max_height: highest window height (default 10)
---@return integer prev_win Window that was active before opening the split
function M.open_scratch_split(bufnr, opts)
    opts = opts or {}
    local max_height = opts.max_height or 10
    -- reef_window.save_position()

    vim.bo[bufnr].buftype = "nofile"
    vim.bo[bufnr].bufhidden = "wipe"
    vim.bo[bufnr].filetype = opts.filetype or "log"
    vim.bo[bufnr].modifiable = false

    reef_window.bot_split()

    local split_win = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_buf(split_win, bufnr)

    local line_count = vim.api.nvim_buf_line_count(bufnr)
    vim.api.nvim_win_resize(split_win, -1, math.min(line_count + 1, max_height))

    vim.wo[split_win].wrap = true
    vim.keymap.set("n", "q", function()
        if vim.api.nvim_win_is_valid(split_win) then
            vim.api.nvim_win_close(split_win, true)
        end
        reef_window.restore_position()
    end, { buf = bufnr, silent = true })
end

return M
