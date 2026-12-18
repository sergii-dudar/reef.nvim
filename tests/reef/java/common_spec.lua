local helper = require("reef.spec_helper")
local tmp_dir = helper.tmp_dir

describe("reef.java.common", function()
    local java_common
    local state

    local function write_file(path, content)
        local file = assert(io.open(path, "w"))
        file:write(content)
        file:close()
    end

    before_each(function()
        _, state = helper.reset_vim()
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

    it("builds an FQCN from a Java file package declaration", function()
        -- given
        local file_path = tmp_dir .. "Foo.java"
        write_file(file_path, "package ua.example;\n\npublic class Foo {}\n")

        -- when
        local fqn = java_common.file_to_fqcn(file_path)

        -- then
        assert.are.equal("ua.example.Foo", fqn)
    end)

    it("detects test source files by path", function()
        -- given
        state.buffer_names[7] = "/repo/src/test/java/ua/example/FooTest.java"
        state.buffer_names[8] = "/repo/src/main/java/ua/example/Foo.java"

        -- when
        local test_file = java_common.is_test_file(7)
        local main_file = java_common.is_test_file(8)

        -- then
        assert.is_true(test_file)
        assert.is_false(main_file)
    end)
end)
