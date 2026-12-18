local helper = require("reef.spec_helper")

describe("reef.dap.lua", function()
    local dap_lua
    local dap

    before_each(function()
        helper.reset_vim()
        dap = { adapters = {} }
        helper.stub_module("dap", dap)
        vim.fn.isdirectory = function(path)
            return path:match("/extension$") and 1 or 0
        end
        dap_lua = helper.reload("reef.dap.lua")
    end)

    after_each(function()
        helper.clear_stub_modules({ "dap", "reef.dap.lua" })
    end)

    it("points to the Mason folder of the extension by default", function()
        -- when
        local path = dap_lua.default_extension_path()

        -- then
        assert.are.equal("/tmp/nvim-test-data/mason/packages/local-lua-debugger-vscode/extension", path)
    end)

    it("registers the local-lua adapter once", function()
        -- when
        local ok = dap_lua.ensure_adapter("/opt/ext/extension")
        local first = dap.adapters["local-lua"]
        local ok_again = dap_lua.ensure_adapter("/other/extension")

        -- then
        assert.is_true(ok)
        assert.is_true(ok_again)
        assert.are.equal(first, dap.adapters["local-lua"])
        assert.are.same({ "/opt/ext/extension/extension/debugAdapter.js" }, first.args)
        assert.are.equal("node", first.command)
    end)

    it("adds the extension path to a launch config that has none", function()
        -- given
        dap_lua.ensure_adapter("/opt/ext/extension")
        local got

        -- when
        dap.adapters["local-lua"].enrich_config({ name = "x" }, function(config)
            got = config
        end)

        -- then
        assert.are.same({ name = "x", extensionPath = "/opt/ext/extension" }, got)
    end)

    it("fails when the extension folder does not exist", function()
        -- when
        local ok, err = dap_lua.ensure_adapter("/missing/folder")

        -- then
        assert.is_false(ok)
        assert.are.equal("local-lua-debugger-vscode not found at /missing/folder (install via :Mason)", err)
        assert.is_nil(dap.adapters["local-lua"])
    end)

    it("fails without nvim-dap", function()
        -- given
        package.loaded["dap"] = nil
        package.preload["dap"] = function()
            error("module 'dap' not found")
        end

        -- when
        local ok, err = dap_lua.ensure_adapter("/opt/ext/extension")
        package.preload["dap"] = nil

        -- then
        assert.is_false(ok)
        assert.are.equal("nvim-dap not installed", err)
    end)
end)
