-- Persistent key/value state: one flat JSON object in a file the caller chooses. Keys are
-- dotted strings prefixed with the owning language/area (`java.references.show_tests`);
-- values are any JSON value.
--
-- The file is read once, on the first `get`, into a Lua table that serves every later
-- `get`. `set` re-reads the file (so a key written meanwhile by another Neovim instance
-- survives), changes the one key, rewrites the whole file with vim.fn.json_encode and
-- keeps the merged table as the new cache. A missing or unparsable file counts as empty.
--
-- Usage:
--   local state = require("reef.state").new({ path = vim.fn.stdpath("data") .. "/my-plugin.state.json" })
--   state.get("java.references.show_tests", false)
--   state.set("java.references.show_tests", true)
--   state.toggle("java.references.show_tests", false)
--
-- The store's functions are plain functions (`state.get(...)`, not `state:get(...)`), and
-- `state.config.path` may be changed later (e.g. by tests): every read and write uses it.

local M = {}

---@class reef.state.Config
---@field path string JSON file that holds the state

---@class reef.state.Store
---@field config reef.state.Config
---@field get fun(key: string, default?: any): any
---@field set fun(key: string, value: any)
---@field toggle fun(key: string, default?: boolean): boolean
---@field path fun(): string

--- Create a state store backed by the JSON file `opts.path`.
---@param opts reef.state.Config
---@return reef.state.Store
function M.new(opts)
    assert(type(opts) == "table" and type(opts.path) == "string", "reef.state.new: opts.path (string) is required")

    local store = {}

    store.config = {
        path = opts.path,
    }

    ---@return table<string, any>
    local function read()
        local ok, lines = pcall(vim.fn.readfile, store.config.path)
        if not ok or #lines == 0 then
            return {}
        end
        local decoded_ok, tbl = pcall(vim.fn.json_decode, table.concat(lines, "\n"))
        if not decoded_ok or type(tbl) ~= "table" then
            vim.notify(
                "persistent-state: cannot parse " .. store.config.path .. ", treating it as empty",
                vim.log.levels.WARN
            )
            return {}
        end
        return tbl
    end

    ---@param tbl table<string, any>
    local function write(tbl)
        -- "b": no newline after the last line (editorconfig: insert_final_newline = false)
        if vim.fn.writefile({ vim.fn.json_encode(tbl) }, store.config.path, "b") ~= 0 then
            vim.notify("persistent-state: cannot write " .. store.config.path, vim.log.levels.ERROR)
        end
    end

    local cache = nil ---@type table<string, any>|nil

    --- The cached state, loaded from the file on first use.
    ---@return table<string, any>
    local function data()
        if cache == nil then
            cache = read()
        end
        return cache
    end

    --- Read a key; `default` when it is absent (or JSON null).
    ---@param key string
    ---@param default? any
    ---@return any
    function store.get(key, default)
        local value = data()[key]
        if value == nil or value == vim.NIL then
            return default
        end
        return value
    end

    --- Write a key (nil removes it): re-read the file, change the key, save the whole table,
    --- and keep it as the cache.
    ---@param key string
    ---@param value any
    function store.set(key, value)
        local tbl = read()
        tbl[key] = value
        write(tbl)
        cache = tbl
    end

    --- Flip a boolean key (absent counts as `default`), save, and return the new value.
    ---@param key string
    ---@param default? boolean
    ---@return boolean
    function store.toggle(key, default)
        local value = not (store.get(key, default) == true)
        store.set(key, value)
        return value
    end

    --- The JSON file of this store.
    ---@return string
    function store.path()
        return store.config.path
    end

    return store
end

return M
