local helper = require("reef.spec_helper")

describe("reef.buffer", function()
    local buffer_util
    local state

    before_each(function()
        _, state = helper.reset_vim()
        buffer_util = helper.reload("reef.buffer")
    end)

    it("finds a loaded buffer by normalized path", function()
        -- given
        state.buffers = { 1, 2 }
        state.loaded_buffers = { [1] = true, [2] = true }
        state.buffer_names = {
            [1] = "/repo/a.lua",
            [2] = "/repo/b.lua",
        }

        -- when
        local found = buffer_util.find_buf_by_path("/repo/b.lua")

        -- then
        assert.are.equal(2, found)
    end)

    it("returns nil when no loaded buffer matches the path", function()
        -- given
        state.buffers = { 1 }
        state.loaded_buffers = { [1] = false }
        state.buffer_names = { [1] = "/repo/a.lua" }

        -- when
        local found = buffer_util.find_buf_by_path("/repo/a.lua")

        -- then
        assert.is_nil(found)
    end)
end)
