-- List helpers.
--
-- • findFirst — first element matching a predicate
-- • to_unique_list — deduplicated copy of a list

local M = {}

--- Return the first element of a list that matches the predicate.
---@param tbl [table]
---@param predicate function(table)
---@return table|nil
function M.findFirst(tbl, predicate)
    for _, v in ipairs(tbl) do
        if predicate(v) then
            return v
        end
    end
    return nil
end

--- Return a deduplicated copy of a list.
function M.to_unique_list(tbl)
    local seen_map = {}
    local unique = {}

    for _, v in ipairs(tbl) do
        if not seen_map[v] then
            seen_map[v] = true
            table.insert(unique, v)
        end
    end

    return unique
end

return M
