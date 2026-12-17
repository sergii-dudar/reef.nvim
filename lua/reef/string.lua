-- String helpers.
--
-- • split_by_last_dot — split a string at its last dot
-- • contains — plain (no pattern) substring search

local M = {}

--- Split a string at its last dot.
---@param str string e.g. "reactor.core.publisher.Flux"
---@return string|nil before e.g. "reactor.core.publisher"
---@return string|nil after e.g. "Flux"
function M.split_by_last_dot(str)
    local before, after = string.match(str, "^(.*)%.([^%.]+)$")
    return before, after
end

--- Check whether a string contains a substring.
---@param str string
---@param substr string compared as plain text, not as a Lua pattern
---@return integer|nil start index of the first match, nil when not found
function M.contains(str, substr)
    return string.find(str, substr, 1, true)
end

return M
