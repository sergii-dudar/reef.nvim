-- String helpers.
--
-- • split_by_last_dot — split a string at its last dot

local M = {}

--- Split a string at its last dot.
---@param str string e.g. "reactor.core.publisher.Flux"
---@return string|nil before e.g. "reactor.core.publisher"
---@return string|nil after e.g. "Flux"
function M.split_by_last_dot(str)
    local before, after = string.match(str, "^(.*)%.([^%.]+)$")
    return before, after
end

return M
