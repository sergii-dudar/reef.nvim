local helper = require("reef.spec_helper")

describe("reef.java.pom", function()
    local pom
    local files

    before_each(function()
        helper.reset_vim()
        files = {}
        helper.stub_module("reef.file", {
            read_file = function(path)
                return files[path]
            end,
        })
        helper.stub_module("reef.xml", {
            parse = function(content)
                return { project = { artifactId = content:match("<artifactId>(.-)</artifactId>") } }
            end,
        })
        pom = helper.reload("reef.java.pom")
    end)

    after_each(function()
        helper.clear_stub_modules({ "reef.file", "reef.xml", "reef.java.pom" })
    end)

    it("extracts the artifactId from a module pom.xml", function()
        -- given
        files["/repo/module/pom.xml"] = "<project><artifactId>payment-api</artifactId></project>"

        -- when
        local artifact_id = pom.get_artifact_id("/repo/module")

        -- then
        assert.are.equal("payment-api", artifact_id)
    end)

    it("returns nil when pom.xml cannot be read", function()
        -- given
        files["/repo/missing/pom.xml"] = nil

        -- when
        local artifact_id = pom.get_artifact_id("/repo/missing")

        -- then
        assert.is_nil(artifact_id)
    end)
end)
