local helper = require("reef.spec_helper")

describe("reef.string", function()
    local string_util

    before_each(function()
        helper.reset_vim()
        string_util = helper.reload("reef.string")
    end)

    it("splits a qualified value at the last dot", function()
        -- given
        local value = "org.apache.commons.StringUtils"

        -- when
        local prefix, suffix = string_util.split_by_last_dot(value)

        -- then
        assert.are.equal("org.apache.commons", prefix)
        assert.are.equal("StringUtils", suffix)
    end)

    it("returns nil parts when the value has no dotted suffix", function()
        -- given
        local value = "StringUtils"

        -- when
        local prefix, suffix = string_util.split_by_last_dot(value)

        -- then
        assert.is_nil(prefix)
        assert.is_nil(suffix)
    end)

    it("checks substring containment with plain matching", function()
        -- given
        local value = "a+b*c"

        -- when
        local found_index = string_util.contains(value, "+b")
        local missing_index = string_util.contains(value, "b+d")

        -- then
        assert.are.equal(2, found_index)
        assert.is_nil(missing_index)
    end)
end)
