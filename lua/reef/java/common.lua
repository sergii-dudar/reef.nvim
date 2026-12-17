-- Java helpers: abbreviated class paths ("r.c.p.Flux" for "reactor.core.publisher.Flux"), the project root of a
-- buffer, the class name of a file.
--
-- • has_abbreviated_segments — class path contains single-letter package segments
-- • abbreviated_package_matches — abbreviated package is a segment-wise prefix of a full package
-- • build_abbreviated_query — JDTLS workspace/symbol query with wildcards for abbreviated segments
-- • get_buffer_project_path — get maven/gradle project root for current buffer
-- • file_to_fqcn — convert file path to fully qualified class name
-- • is_test_file — check if buffer is a test file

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

return M
