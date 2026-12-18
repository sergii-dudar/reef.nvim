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

    describe("open_scratch_split", function()
        before_each(function()
            helper.stub_module("reef.window", {
                bot_split = function()
                    state.current_win = 200
                    state.bot_split_called = true
                end,
                restore_position = function()
                    state.restore_position_called = true
                end,
            })
            buffer_util = helper.reload("reef.buffer")
        end)

        after_each(function()
            helper.clear_stub_modules({ "reef.window", "reef.buffer" })
        end)

        it("opens a scratch buffer in a bottom split with expected options", function()
            -- given
            state.buffer_lines[17] = { "one", "two", "three" }

            -- when
            buffer_util.open_scratch_split(17, { max_height = 2, filetype = "dap-log" })

            -- then
            assert.is_true(state.bot_split_called)
            assert.are.equal("nofile", vim.bo[17].buftype)
            assert.are.equal("wipe", vim.bo[17].bufhidden)
            assert.are.equal("dap-log", vim.bo[17].filetype)
            assert.is_false(vim.bo[17].modifiable)
            assert.are.same({ win = 200, bufnr = 17 }, state.window_set_buf)
            assert.are.same({ win = 200, width = -1, height = 2 }, state.window_resize)
            assert.is_true(vim.wo[200].wrap)
            assert.are.equal("q", state.keymaps[1].lhs)
        end)

        it("uses a height of 10 lines when no max_height is given", function()
            -- given
            state.buffer_lines[18] = {}
            for i = 1, 30 do
                state.buffer_lines[18][i] = "line " .. i
            end

            -- when
            buffer_util.open_scratch_split(18)

            -- then
            assert.are.equal("log", vim.bo[18].filetype)
            assert.are.same({ win = 200, width = -1, height = 10 }, state.window_resize)
        end)

        it("closes the split with q and goes back to the saved window", function()
            -- given
            state.buffer_lines[19] = { "one" }
            state.valid_windows = { [200] = true }
            buffer_util.open_scratch_split(19)
            local closed

            vim.api.nvim_win_is_valid = function(win)
                return win == 200
            end
            vim.api.nvim_win_close = function(win, force)
                closed = { win = win, force = force }
            end

            -- when
            state.keymaps[1].rhs()

            -- then
            assert.are.same({ win = 200, force = true }, closed)
            assert.is_true(state.restore_position_called)
        end)
    end)
end)
