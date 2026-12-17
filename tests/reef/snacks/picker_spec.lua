local helper = require("reef.spec_helper")

describe("reef.snacks.picker.multi_select", function()
    local picker_util
    local opened
    local calls

    --- Fake Snacks picker instance for the `confirm` action.
    ---@param selected table[] picker items `selected({ fallback = true })` returns
    local function fake_picker(selected)
        local picker = { closed = 0 }
        function picker:selected(opts)
            assert.is_true(opts.fallback)
            return selected
        end
        function picker:close()
            self.closed = self.closed + 1
            opened.on_close()
        end
        return picker
    end

    before_each(function()
        helper.reset_vim()
        opened = nil
        calls = {}
        _G.Snacks = {
            picker = {
                pick = function(opts)
                    opened = opts
                end,
            },
        }
        picker_util = helper.reload("reef.snacks.picker")
    end)

    after_each(function()
        _G.Snacks = nil
        helper.unload("reef.snacks.picker")
    end)

    --- Callback that records each call.
    local function record(result)
        calls[#calls + 1] = { result = result }
    end

    it("opens a picker with the prompt and one entry per item", function()
        -- given
        local items = { { name = "first" }, { name = "second" } }

        -- when
        picker_util.multi_select(items, "Pick some", record)

        -- then
        assert.are.equal("Pick some", opened.title)
        assert.is_false(opened.layout.preview)
        assert.are.equal(2, #opened.items)
        assert.are.equal("first", opened.items[1].text)
        assert.are.equal(items[2], opened.items[2].item)
        assert.are.equal(0, #calls)
    end)

    it("calls back once with the selected items when confirmed", function()
        -- given
        local items = { { name = "first" }, { name = "second" } }
        picker_util.multi_select(items, "Pick some", record)
        local picker = fake_picker({ opened.items[2] })

        -- when
        opened.confirm(picker, opened.items[2])
        opened.confirm(picker, opened.items[2])

        -- then
        assert.are.equal(1, picker.closed)
        assert.are.equal(1, #calls)
        assert.are.same({ items[2] }, calls[1].result)
    end)

    it("calls back with nil when the confirm has no selection", function()
        -- given
        picker_util.multi_select({ { name = "first" } }, "Pick some", record)

        -- when
        opened.confirm(fake_picker({}), nil)

        -- then
        assert.are.equal(1, #calls)
        assert.is_nil(calls[1].result)
    end)

    it("calls back once with nil when the picker closes without a confirm", function()
        -- given
        picker_util.multi_select({ { name = "first" } }, "Pick some", record)

        -- when
        opened.on_close()
        opened.on_close()

        -- then
        assert.are.equal(1, #calls)
        assert.is_nil(calls[1].result)
    end)

    it("formats an item with its format function, else its chunks, else its name", function()
        -- given
        local custom = { "custom" }
        local items = {
            {
                name = "formatted",
                format = function(item, picker_item)
                    assert.are.equal("formatted", item.name)
                    assert.are.equal("formatted", picker_item.text)
                    return custom
                end,
            },
            { name = "chunked", chunks = { { "Add", "Hl" }, { " chunked" } } },
            { name = "plain" },
        }
        picker_util.multi_select(items, "Pick some", record)

        -- when
        local formatted = vim.tbl_map(opened.format, opened.items)

        -- then
        assert.are.equal(custom, formatted[1])
        assert.are.same({ { "Add", "Hl" }, { " chunked" } }, formatted[2])
        assert.are.same({ { "plain" } }, formatted[3])
    end)
end)
