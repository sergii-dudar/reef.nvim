local helper = require("reef.spec_helper")

describe("reef.window", function()
    local window
    local state
    local restored

    before_each(function()
        _, state = helper.reset_vim()
        restored = {}
        state.current_win = 10
        vim.fn.winsaveview = function()
            return { topline = 5, lnum = 7 }
        end
        vim.fn.winrestview = function(view)
            table.insert(restored, { win = state.current_win, view = view })
        end
        vim.api.nvim_win_call = function(win, fn)
            local prev = state.current_win
            state.current_win = win
            fn()
            state.current_win = prev
        end
        window = helper.reload("reef.window")
    end)

    it("goes back to the saved window and view once", function()
        -- given
        state.valid_windows = { [10] = true }
        window.save_position()
        state.current_win = 20

        -- when
        window.restore_position()
        window.restore_position()

        -- then
        assert.are.equal(10, state.current_win)
        assert.are.same({ { win = 10, view = { topline = 5, lnum = 7 } } }, restored)
    end)

    it("does not move to a saved window that is closed", function()
        -- given
        window.save_position()
        state.current_win = 20
        state.valid_windows = {}

        -- when
        window.restore_position()

        -- then
        assert.are.equal(20, state.current_win)
        assert.are.same({}, restored)
    end)

    it("restores the view of the saved window without a move", function()
        -- given
        window.save_position()
        state.current_win = 20

        -- when
        window.preserve_cursor()

        -- then
        assert.are.equal(20, state.current_win)
        assert.are.same({ { win = 10, view = { topline = 5, lnum = 7 } } }, restored)
    end)

    it("opens a bottom split after it saves the position", function()
        -- given
        state.valid_windows = { [10] = true }

        -- when
        window.bot_split()
        state.current_win = 30
        window.restore_position()

        -- then
        assert.are.same({ "botright split" }, state.commands)
        assert.are.equal(10, state.current_win)
    end)

    it("shares one saved position between all callers", function()
        -- given
        state.valid_windows = { [10] = true }
        window.save_position()
        state.current_win = 20

        -- when
        require("reef.window").restore_position()

        -- then
        assert.are.equal(10, state.current_win)
    end)
end)
