local helper = require("reef.spec_helper")

describe("reef.state", function()
    local state_mod
    local vim_state
    local files

    --- Fake file system and JSON codec on the test vim: a file holds its lines, and a JSON text is
    --- "json:<n>", a key into a table of deep copies (enough to test the store's read/merge/write logic).
    local function install_fakes()
        files = {}
        local encoded = {}
        local function copy(value)
            if type(value) ~= "table" then
                return value
            end
            local out = {}
            for k, v in pairs(value) do
                out[k] = copy(v)
            end
            return out
        end
        vim.fn.readfile = function(path)
            if files[path] == nil then
                error("E484: Can't open file " .. path)
            end
            return files[path]
        end
        vim.fn.writefile = function(lines, path)
            files[path] = lines
            return 0
        end
        vim.fn.json_encode = function(value)
            encoded[#encoded + 1] = copy(value)
            return "json:" .. #encoded
        end
        vim.fn.json_decode = function(text)
            local id = tonumber(tostring(text):match("^json:(%d+)$"))
            if not id then
                error("E474: Invalid argument")
            end
            return copy(encoded[id])
        end
    end

    before_each(function()
        _, vim_state = helper.reset_vim()
        install_fakes()
        state_mod = helper.reload("reef.state")
    end)

    after_each(function()
        helper.clear_stub_modules("reef.state")
    end)

    it("requires a path", function()
        -- when / then
        assert.has_error(function()
            state_mod.new({})
        end)
    end)

    it("returns the default for a missing file or key", function()
        -- given
        local store = state_mod.new({ path = "/state.json" })

        -- when / then
        assert.is_false(store.get("java.references.show_tests", false))
        assert.is_nil(store.get("missing"))
        assert.are.equal("/state.json", store.path())
    end)

    it("writes a key and reads it back from the cache and from a new store", function()
        -- given
        local store = state_mod.new({ path = "/state.json" })

        -- when
        store.set("java.references.show_tests", true)

        -- then
        assert.is_true(store.get("java.references.show_tests", false))
        assert.is_true(state_mod.new({ path = "/state.json" }).get("java.references.show_tests", false))
    end)

    it("keeps keys that another store wrote to the same file", function()
        -- given
        local first = state_mod.new({ path = "/state.json" })
        local second = state_mod.new({ path = "/state.json" })
        first.get("a")

        -- when
        second.set("b", 2)
        first.set("a", 1)

        -- then
        local fresh = state_mod.new({ path = "/state.json" })
        assert.are.equal(1, fresh.get("a"))
        assert.are.equal(2, fresh.get("b"))
    end)

    it("toggles a boolean key from its default and returns the new value", function()
        -- given
        local store = state_mod.new({ path = "/state.json" })

        -- when
        local first = store.toggle("flag", false)
        local second = store.toggle("flag", false)

        -- then
        assert.is_true(first)
        assert.is_false(second)
        assert.is_false(store.get("flag"))
    end)

    it("treats an unparsable file as empty and warns", function()
        -- given
        files["/state.json"] = { "not json" }
        local store = state_mod.new({ path = "/state.json" })

        -- when
        local value = store.get("key", "default")

        -- then
        assert.are.equal("default", value)
        assert.are.equal(1, #vim_state.notifications)
        assert.matches("cannot parse /state.json", vim_state.notifications[1].message)
    end)

    it("uses a changed config.path for later reads and writes", function()
        -- given
        local store = state_mod.new({ path = "/old.json" })

        -- when
        store.config.path = "/new.json"
        store.set("key", "value")

        -- then
        assert.is_nil(files["/old.json"])
        assert.is_not_nil(files["/new.json"])
        assert.are.equal("/new.json", store.path())
    end)
end)
