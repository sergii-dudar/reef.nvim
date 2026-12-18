-- Java helpers: abbreviated class paths ("r.c.p.Flux" for "reactor.core.publisher.Flux"), the project root of a
-- buffer, the class name of a file.
--
-- • has_abbreviated_segments — class path contains single-letter package segments
-- • abbreviated_package_matches — abbreviated package is a segment-wise prefix of a full package
-- • build_abbreviated_query — JDTLS workspace/symbol query with wildcards for abbreviated segments
-- • get_buffer_project_path — get maven/gradle project root for current buffer
-- • file_to_fqcn — convert file path to fully qualified class name
-- • is_test_file — check if buffer is a test file
-- • java_class_to_proj_path — convert a class name to a project file path
-- • detect_project_type_at — build tool (maven/gradle) of the nearest project of a path
-- • get_build_layout — class, test class and report folders of a maven/gradle module

local M = {}

--- Check if a Java class path contains abbreviated package segments.
--- Single-char lowercase segments are treated as abbreviated (e.g., "u" for "ua", "r" for "reactor").
---@param class_path string e.g. "u.r.paymentchargecalculation.core.service.MaskExtractor"
---@return boolean
function M.has_abbreviated_segments(class_path)
    local parts = vim.split(class_path, ".", { plain = true })
    for i = 1, #parts - 1 do
        if #parts[i] == 1 and parts[i]:match("^%l$") then
            return true
        end
    end
    return false
end

--- Check if an abbreviated package path matches a full package path.
--- Each segment of the abbreviated path must be a prefix of the corresponding full segment.
---@param abbreviated string e.g. "r.c.p"
---@param full string e.g. "reactor.core.publisher"
---@return boolean
function M.abbreviated_package_matches(abbreviated, full)
    local abbr_parts = vim.split(abbreviated, ".", { plain = true })
    local full_parts = vim.split(full, ".", { plain = true })
    if #abbr_parts > #full_parts then
        return false
    end
    for i, abbr in ipairs(abbr_parts) do
        if not vim.startswith(full_parts[i], abbr) then
            return false
        end
    end
    return true
end

--- Build a JDTLS workspace/symbol query from an abbreviated class path.
--- Expands abbreviated segments to wildcards (e.g., "r.c.p" → "r*.c*.p*").
---@param class_path string e.g. "r.c.p.FluxFilterFuseable"
---@return string query e.g. "r*.c*.p*.FluxFilterFuseable"
function M.build_abbreviated_query(class_path)
    local base = vim.split(class_path, "%$")[1]
    local parts = vim.split(base, ".", { plain = true })
    for i = 1, #parts - 1 do
        if #parts[i] == 1 and parts[i]:match("^%l$") then
            parts[i] = parts[i] .. "*"
        end
    end
    return table.concat(parts, ".")
end

-- Get the project root directory for the current buffer
-- Returns the path containing .git, pom.xml, build.gradle, etc., or nil if not found
---@param bufnr? integer
function M.get_buffer_project_path(bufnr)
    bufnr = bufnr or vim.api.nvim_get_current_buf()

    -- Find project root by looking for common project markers
    local root_markers = {
        "pom.xml", -- Maven
        "build.gradle", -- Gradle
        "build.gradle.kts", -- Gradle Kotlin DSL
        "settings.gradle", -- Gradle multi-project
        "settings.gradle.kts",
        "gradlew", -- Gradle wrapper
        "mvnw", -- Maven wrapper
        "build.xml", -- Ant
        ".git", -- fallback
    }

    local root_dir = vim.fs.root(bufnr, root_markers)

    return root_dir
end

--- Find all enclosing class-like declaration names at a given line using tree-sitter.
--- Returns the chain from outermost to innermost, e.g. {"TestPerson", "TestPersonInner"}.
---@param content string file content
---@param line_num integer 1-indexed line number
---@return string[]
local function get_enclosing_classes(content, line_num)
    local ok, parser = pcall(vim.treesitter.get_string_parser, content, "java")
    if not ok or not parser then
        return {}
    end
    local trees = parser:parse()
    if not trees or #trees == 0 then
        return {}
    end
    local root = trees[1]:root()
    local ts_line = line_num - 1

    -- stylua: ignore
    local class_types = {
        class_declaration = true, interface_declaration = true,
        enum_declaration = true,  record_declaration = true,
        annotation_type_declaration = true,
    }

    local classes = {}
    local function walk(node)
        for child in node:iter_children() do
            local start_row, _, end_row, _ = child:range()
            if ts_line >= start_row and ts_line <= end_row then
                if class_types[child:type()] then
                    for grandchild in child:iter_children() do
                        if grandchild:type() == "identifier" then
                            table.insert(classes, vim.treesitter.get_node_text(grandchild, content))
                            break
                        end
                    end
                end
                walk(child)
            end
        end
    end

    walk(root)
    return classes
end

--- Extract package declaration from file content string.
---@param content string
---@return string|nil
local function extract_package(content)
    for line in content:gmatch("[^\r\n]+") do
        local pkg = line:match("^package%s+([%w%.]+)%s*;")
        if pkg then
            return pkg
        end
        if not line:match("^%s*$") and not line:match("^%s*[/*]") and not line:match("^%s*%*") then
            break
        end
    end
    return nil
end

-- Read package from first line of Java file, combine with filename to get FQCN.
-- When line_num is provided, uses tree-sitter to resolve inner class nesting.
-- e.g. "package org.mapstruct;" + "Mapper.java" -> "org.mapstruct.Mapper"
-- e.g. with line_num inside inner class -> "org.example.Outer.Inner"
---@param file string
---@param line_num? integer 1-indexed line number (enables inner class resolution)
function M.file_to_fqcn(file, line_num)
    local f = io.open(file, "r")
    if not f then
        return vim.fn.fnamemodify(file, ":t:r")
    end

    if line_num then
        local content = f:read("*a")
        f:close()
        local pkg = extract_package(content)
        local classes = get_enclosing_classes(content, line_num)
        if #classes > 0 then
            local class_path = table.concat(classes, ".")
            if pkg then
                return pkg .. "." .. class_path
            end
            return class_path
        end
        -- Fallback to filename if tree-sitter fails
        local class_name = vim.fn.fnamemodify(file, ":t:r")
        if pkg then
            return pkg .. "." .. class_name
        end
        return class_name
    end

    -- Original behavior when no line_num: read line-by-line for package
    local pkg
    for line in f:lines() do
        pkg = line:match("^package%s+([%w%.]+)%s*;")
        if pkg then
            break
        end
        if not line:match("^%s*$") and not line:match("^%s*[/*]") and not line:match("^%s*%*") then
            break
        end
    end
    f:close()
    local class_name = vim.fn.fnamemodify(file, ":t:r")
    if pkg then
        return pkg .. "." .. class_name
    end
    return class_name
end

---@param bufnr? integer
function M.is_test_file(bufnr)
    bufnr = bufnr or vim.api.nvim_get_current_buf()
    local file_path = vim.api.nvim_buf_get_name(bufnr)
    return file_path:match("/src/test/") ~= nil
end

--- Build a glob pattern for local file lookup from an abbreviated class path.
--- Expands abbreviated segments to wildcards (e.g., "u" → "u*").
---@param classname string e.g. "u.r.paymentchargecalculation.core.service.MaskExtractor"
---@return string glob tail e.g. "u*/r*/paymentchargecalculation/core/service/MaskExtractor.java"
local function build_abbreviated_glob(classname)
    local base = vim.split(classname, "%$")[1]
    local parts = vim.split(base, ".", { plain = true })
    for i = 1, #parts - 1 do
        if #parts[i] == 1 and parts[i]:match("^%l$") then
            parts[i] = parts[i] .. "*"
        end
    end
    return table.concat(parts, "/") .. ".java"
end

--- Convert a Java class name to a project file path.
function M.java_class_to_proj_path(classname)
    local relative_path = classname:gsub("%.", "/") .. ".java"
    local file_path = vim.fn.glob("*/**/" .. relative_path)

    -- local file_path = vim.fn.findfile(file)
    -- resolve file full path from root

    if file_path ~= nil and #file_path ~= 0 then
        return file_path
    end

    -- Fallback: try with abbreviated segment expansion
    if M.has_abbreviated_segments(classname) then
        file_path = vim.fn.glob("*/**/" .. build_abbreviated_glob(classname))
        if file_path ~= nil and #file_path ~= 0 then
            return file_path
        end
    end

    return nil

    --[[ local full_path_src = src_dir .. relative_path
    local full_path_test = test_dir .. relative_path
    if util.is_file_exists(full_path_src) then
        return full_path_src
    elseif util.is_file_exists(full_path_test) then
        return full_path_test
    end
    -- then it's dependency lib
    return nil ]]
end

--- Detect the build tool for an explicit path (uncached, path-aware).
--- Walks up from `path` for each marker set and picks the NEAREST (deepest)
--- root, so a gradle module nested under a maven ancestor still resolves as
--- gradle. Ties favour maven (legacy precedence).
---@param path string|integer Directory/file path or bufnr to start the search from.
---@return "maven"|"gradle"|"unknown"
function M.detect_project_type_at(path)
    local maven_root = vim.fs.root(path, { "pom.xml" })
    local gradle_root =
        vim.fs.root(path, { "build.gradle", "build.gradle.kts", "settings.gradle", "settings.gradle.kts" })

    if maven_root and gradle_root then
        -- Deeper (longer) root path is the more specific / nearer project.
        return #gradle_root > #maven_root and "gradle" or "maven"
    elseif maven_root then
        return "maven"
    elseif gradle_root then
        return "gradle"
    end
    return "unknown"
end

--- Resolve the per-module build output layout for the given module path.
--- Detection is by build file (pom.xml vs build.gradle[.kts]), never by folder
--- presence, since a project may carry stale `target/` or `build/` dirs.
---
--- Gradle (jdtls/Eclipse buildship) compiles to `bin/main` / `bin/test`; pure
--- gradle CLI uses `build/classes/java/main|test`. We prefer whichever output
--- dir already exists (jdtls keeps `bin/` live while editing), falling back to
--- the gradle CLI layout.
---@param module_path string
---@return { tool: string, classes_dir: string, test_classes_dir: string, report_dir: string, generated_annotations_dir: string }
function M.get_build_layout(module_path)
    local function first_existing(candidates, fallback)
        for _, c in ipairs(candidates) do
            if vim.fn.isdirectory(c) == 1 then
                return c
            end
        end
        return fallback
    end

    if M.detect_project_type_at(module_path) == "gradle" then
        return {
            tool = "gradle",
            classes_dir = first_existing(
                { module_path .. "/bin/main", module_path .. "/build/classes/java/main" },
                module_path .. "/build/classes/java/main"
            ),
            test_classes_dir = first_existing(
                { module_path .. "/bin/test", module_path .. "/build/classes/java/test" },
                module_path .. "/build/classes/java/test"
            ),
            report_dir = module_path .. "/build/junit-report",
            generated_annotations_dir = module_path .. "/build/generated/sources/annotationProcessor",
        }
    end

    return {
        tool = "maven",
        classes_dir = module_path .. "/target/classes",
        test_classes_dir = module_path .. "/target/test-classes",
        report_dir = module_path .. "/target/junit-report",
        generated_annotations_dir = module_path .. "/target/generated-sources/annotations",
    }
end

return M
