---@meta
-- busted's pending takes only a name when it skips a spec on the spot, which the stub
-- lua-language-server ships does not allow. Nothing loads this file.

---@param name string why the spec is skipped
---@param block? fun()
function pending(name, block) end
