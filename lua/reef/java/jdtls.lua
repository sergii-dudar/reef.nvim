-- JDTLS workspace/symbol class resolution.
--
-- • jdt_load_unique_class_list — batch-resolve multiple classes via JDTLS
-- • jdt_load_unique_class — resolve a single class name to its location

local M = {}

local list_util = require("reef.list")
local lsp_util = require("reef.lsp")
local string_util = require("reef.string")
local java_common = require("reef.java.common")

--- Resolve several class names (FQN, abbreviated FQN or simple name) to their workspace/symbol
--- items with one JDTLS request per name; `handler` gets a map class name -> symbol item once all
--- requests have answered.
---@param class_names [string]
---@param handler function([table])
function M.jdt_load_unique_class_list(class_names, handler)
    local all_items = {}
    class_names = list_util.to_unique_list(class_names)
    local pending = #class_names

    -- Request LSP to find the symbol
    local jdtls_client = lsp_util.get_client_by_name("jdtls")

    if not jdtls_client then
        vim.notify("⚠️ JDTLS is not connected to current buffer to resolve symbol request")
        return
    end

    -- vim.notify("✅ Jdtls items to load " .. pending)

    for _, class_name in ipairs(class_names) do
        if not class_name or class_name == "" then
            vim.notify("Please provide a class name.", vim.log.levels.WARN)
            return
        end

        -- vim.lsp.buf_request(0, "workspace/symbol", { query = class_name }, function(err, result, _, _)

        local class_name_query = vim.split(class_name, "%$")[1] -- we need only top level class, to position we have linenumber
        -- For abbreviated class paths, expand abbreviated segments to wildcards for JDTLS query
        if java_common.has_abbreviated_segments(class_name_query) then
            class_name_query = java_common.build_abbreviated_query(class_name_query)
        end
        -- vim.notify("requesting " .. class_name_query)
        jdtls_client:request("workspace/symbol", { query = class_name_query }, function(err, result, ctx)
            pending = pending - 1

            if err then
                vim.notify("⚠️ Error: " .. tostring(err), vim.log.levels.WARN)
                return
            end
            if not result or vim.tbl_isempty(result) then
                vim.notify("⚠️ Class not found: " .. class_name_query, vim.log.levels.WARN)
                return
            end

            -- dd(result)
            -- Filter for exact matches or the best candidate (usually the first Class/Interface)
            -- Note: might add filtering if we get too many results

            -- If multiple results, try to find the one that is a Class (Kind 5) or Interface (Kind 11)
            local target = nil
            -- dd(result)
            if #result > 1 then
                local class_package, simple_class_name = string_util.split_by_last_dot(class_name)

                local single_result = list_util.findFirst(result, function(item)
                    return java_common.abbreviated_package_matches(class_package, item.containerName)
                        and item.name == simple_class_name
                end)

                if single_result then
                    target = single_result
                else
                    vim.notify(
                        "⚠️ Found more than one lsp symbols, and not found unique by qualifier, first will be picked"
                    )
                    target = result[1]
                end
            else
                target = result[1]
            end
            target.name = class_name
            -- dd({ formater = build_fqn(target) })

            -- table.insert(all_items, target)
            all_items[class_name] = target

            if pending == 0 then
                -- vim.notify("✅ Jdtls items successfully loaded " .. #all_items)
                handler(all_items)
            end
        end)
    end
end

--- Resolve one class name to its workspace/symbol item (see `jdt_load_unique_class_list`).
---@param class_name string
---@param handler function(table)
function M.jdt_load_unique_class(class_name, handler)
    M.jdt_load_unique_class_list({ class_name }, function(responseList)
        handler(responseList[class_name])
    end)
end

return M
