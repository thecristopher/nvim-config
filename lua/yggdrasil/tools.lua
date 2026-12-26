-- Every program Yggdrasil calls outside of nvim, what it unlocks and where it comes from. The
-- health check reads it and the Brewfile installs the ones Homebrew has.
local M = {}

---@class YggdrasilTool
---@field bin string|string[] the executable, or the ones that can stand in for each other
---@field gives string what it unlocks, in a few words
---@field brew? string the Homebrew formula, nil when it comes from somewhere else
---@field from? string where to get it when Homebrew has no formula
---@field required? boolean the editor barely works without it
---@field os? string only checked on this platform ("mac")

---@type YggdrasilTool[]
M.TOOLS = {
  { bin = "git", gives = "every git feature, the repo scanner", brew = "git", required = true },
  { bin = "rg", gives = "grep pickers and :grep", brew = "ripgrep", required = true },
  { bin = "fd", gives = "the file picker and a fast repo scan", brew = "fd" },
  { bin = "node", gives = "most LSP servers mason installs, Copilot", brew = "node" },
  { bin = "tree-sitter", gives = "building treesitter parsers", brew = "tree-sitter-cli" },
  {
    bin = "gh",
    gives = "CI in the statusline, review threads, :Review, :Reviews, :Standup, PRs, the desk",
    brew = "gh",
  },
  { bin = "lazygit", gives = "<leader>gg", brew = "lazygit" },
  { bin = "curl", gives = "album covers and lyrics", brew = "curl" },
  { bin = "chafa", gives = "portraits in terminals without images", brew = "chafa" },
  {
    bin = { "magick", "convert" },
    gives = "portraits as real images, the song's tint",
    brew = "imagemagick",
  },
  { bin = "rsvg-convert", gives = ":Snapshot", brew = "librsvg" },
  {
    bin = "terminal-notifier",
    gives = "desktop notifications when Claude finishes or needs you",
    brew = "terminal-notifier",
    os = "mac",
  },
  {
    bin = "ffmpeg",
    gives = "rebuilding sounds with scripts/sounds.py and leveling new studio takes",
    brew = "ffmpeg",
  },
  {
    bin = "claude",
    gives = "commit and PR drafts, :Review, the Claude panel",
    from = "https://claude.com/claude-code",
  },
  {
    bin = "codex",
    gives = "Codex beside the code (<leader>ao)",
    from = "brew install --cask codex",
  },
  {
    bin = "swiftc",
    gives = "the instant sound player, afplay is slower",
    from = "xcode-select --install",
    os = "mac",
  },
}

--- The tools this platform should have, in list order.
---@param tools YggdrasilTool[]
---@param on_mac boolean
---@return YggdrasilTool[]
function M.for_platform(tools, on_mac)
  return vim.tbl_filter(function(tool)
    return tool.os ~= "mac" or on_mac
  end, tools)
end

-- every executable that can stand for the tool, as a list
---@param tool YggdrasilTool
---@return string[]
local function bins(tool)
  local bin = tool.bin
  if type(bin) == "table" then
    return bin
  end
  return { bin }
end

--- Whether any of the tool's executables is on PATH.
---@param tool YggdrasilTool
---@param executable fun(bin: string): boolean
---@return boolean
function M.present(tool, executable)
  for _, bin in ipairs(bins(tool)) do
    if executable(bin) then
      return true
    end
  end
  return false
end

--- How to install a missing tool, in one short line.
---@param tool YggdrasilTool
---@param has_brew? boolean false points at the system's package manager instead of Homebrew
---@return string
function M.how_to_install(tool, has_brew)
  if tool.brew and has_brew == false then
    return ("install %s with your package manager"):format(tool.brew)
  end
  if tool.brew then
    return "`brew install " .. tool.brew .. "`"
  end
  return tool.from or "see its docs"
end

--- The name to show for a tool, the first of its executables.
---@param tool YggdrasilTool
---@return string
function M.name(tool)
  return bins(tool)[1]
end

return M
