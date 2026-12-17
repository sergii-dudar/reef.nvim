local helper = require("reef.spec_helper")

describe("reef.java.common", function()
    local java_common

    before_each(function()
        helper.reset_vim()
        java_common = helper.reload("reef.java.common")
    end)

    it("matches abbreviated package segments against full package names", function()
        -- given
        local abbreviated = "r.c.p"
        local full = "reactor.core.publisher"

        -- when
        local matches = java_common.abbreviated_package_matches(abbreviated, full)
        local too_long = java_common.abbreviated_package_matches("r.c.p.extra", full)

        -- then
        assert.is_true(matches)
        assert.is_false(too_long)
    end)

    it("builds wildcard JDTLS queries from abbreviated class paths", function()
        -- given
        local class_path = "r.c.p.FluxFilterFuseable$Inner"

        -- when
        local query = java_common.build_abbreviated_query(class_path)

        -- then
        assert.are.equal("r*.c*.p*.FluxFilterFuseable", query)
    end)
end)
