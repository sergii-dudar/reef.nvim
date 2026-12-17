-- Java name helpers: abbreviated class paths ("r.c.p.Flux" for "reactor.core.publisher.Flux").
--
-- • has_abbreviated_segments — class path contains single-letter package segments
-- • abbreviated_package_matches — abbreviated package is a segment-wise prefix of a full package
-- • build_abbreviated_query — JDTLS workspace/symbol query with wildcards for abbreviated segments

local M = {}

--- Check if a Java class path contains abbreviated package segments.
--- Single-char lowercase segments are treated as abbreviated (e.g., "u" for "ua", "r" for "reactor").
---@param class_path string e.g. "u.r.paymentchargecalculation.core.service.MaskExtractor"
---@return boolean
function M.has_abbreviated_segments(class_path)
    local parts = vim.split(class_path, ".", { plain = true })
    for i = 1, #parts - 1 do
        if #parts[i] == 1 and parts[i]:match("^%l$") then
            return true
        end
    end
    return false
end

--- Check if an abbreviated package path matches a full package path.
--- Each segment of the abbreviated path must be a prefix of the corresponding full segment.
---@param abbreviated string e.g. "r.c.p"
---@param full string e.g. "reactor.core.publisher"
---@return boolean
function M.abbreviated_package_matches(abbreviated, full)
    local abbr_parts = vim.split(abbreviated, ".", { plain = true })
    local full_parts = vim.split(full, ".", { plain = true })
    if #abbr_parts > #full_parts then
        return false
    end
    for i, abbr in ipairs(abbr_parts) do
        if not vim.startswith(full_parts[i], abbr) then
            return false
        end
    end
    return true
end

--- Build a JDTLS workspace/symbol query from an abbreviated class path.
--- Expands abbreviated segments to wildcards (e.g., "r.c.p" → "r*.c*.p*").
---@param class_path string e.g. "r.c.p.FluxFilterFuseable"
---@return string query e.g. "r*.c*.p*.FluxFilterFuseable"
function M.build_abbreviated_query(class_path)
    local base = vim.split(class_path, "%$")[1]
    local parts = vim.split(base, ".", { plain = true })
    for i = 1, #parts - 1 do
        if #parts[i] == 1 and parts[i]:match("^%l$") then
            parts[i] = parts[i] .. "*"
        end
    end
    return table.concat(parts, ".")
end

return M
