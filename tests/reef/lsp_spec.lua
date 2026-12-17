local helper = require("reef.spec_helper")

describe("reef.lsp", function()
    local lsp_util

    before_each(function()
        helper.reset_vim()
        lsp_util = helper.reload("reef.lsp")
    end)

    after_each(function()
        helper.clear_stub_modules("reef.lsp")
    end)

    it("gets clients by name while preserving extra filters", function()
        -- given
        local captured_filter
        vim.lsp.get_clients = function(filter)
            captured_filter = filter
            return { { id = 1, name = filter.name } }
        end

        -- when
        local clients = lsp_util.get_clients_by_name("jdtls", { bufnr = 9 })

        -- then
        assert.are.same({ bufnr = 9, name = "jdtls" }, captured_filter)
        assert.are.same({ { id = 1, name = "jdtls" } }, clients)
    end)

    it("returns the first matching client and its id", function()
        -- given
        vim.lsp.get_clients = function()
            return {
                { id = 11, name = "lua_ls" },
                { id = 12, name = "lua_ls" },
            }
        end

        -- when
        local client = lsp_util.get_client_by_name("lua_ls")
        local client_id = lsp_util.get_client_id_by_name("lua_ls")

        -- then
        assert.are.same({ id = 11, name = "lua_ls" }, client)
        assert.are.equal(11, client_id)
    end)

    it("returns nil client id when no matching client exists", function()
        -- given
        vim.lsp.get_clients = function()
            return {}
        end

        -- when
        local client_id = lsp_util.get_client_id_by_name("missing")

        -- then
        assert.is_nil(client_id)
    end)
end)
