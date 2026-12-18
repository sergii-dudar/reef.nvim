local helper = require("reef.spec_helper")

describe("reef.java.jdtls", function()
    local jdtls

    before_each(function()
        helper.reset_vim()
        jdtls = helper.reload("reef.java.jdtls")
    end)

    it("joins a package container and a class with a dot", function()
        -- when
        local fqn = jdtls.symbol_fqn({ name = "Foo", containerName = "ua.example.core" })

        -- then
        assert.are.equal("ua.example.core.Foo", fqn)
    end)

    it("joins a class container and an inner class with a dollar sign", function()
        -- when
        local fqn = jdtls.symbol_fqn({ name = "Inner", containerName = "ua.example.Outer" })

        -- then
        assert.are.equal("ua.example.Outer$Inner", fqn)
    end)

    it("returns the name when the container is missing or empty", function()
        -- when
        local without = jdtls.symbol_fqn({ name = "Foo" })
        local empty = jdtls.symbol_fqn({ name = "Bar", containerName = "" })

        -- then
        assert.are.equal("Foo", without)
        assert.are.equal("Bar", empty)
    end)
end)
