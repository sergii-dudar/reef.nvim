local helper = require("reef.spec_helper")

describe("reef.list", function()
    local list_util

    before_each(function()
        helper.reset_vim()
        list_util = helper.reload("reef.list")
    end)

    it("finds the first item matching a predicate", function()
        -- given
        local values = {
            { name = "first", enabled = false },
            { name = "second", enabled = true },
            { name = "third", enabled = true },
        }

        -- when
        local found = list_util.findFirst(values, function(item)
            return item.enabled
        end)

        -- then
        assert.are.same({ name = "second", enabled = true }, found)
    end)

    it("returns nil when no item matches a predicate", function()
        -- given
        local values = { 1, 3, 5 }

        -- when
        local found = list_util.findFirst(values, function(item)
            return item % 2 == 0
        end)

        -- then
        assert.is_nil(found)
    end)

    it("deduplicates a list while preserving first-seen order", function()
        -- given
        local values = { "java", "lua", "java", "rust", "lua" }

        -- when
        local unique = list_util.to_unique_list(values)

        -- then
        assert.are.same({ "java", "lua", "rust" }, unique)
    end)
end)
