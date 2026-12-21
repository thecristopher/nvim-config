--- Exports local companion packages from a clean Neovim without loading plugins.
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)
local characters = require("yggdrasil.voice.characters")
local coverage = require("yggdrasil.voice.motion.coverage")
local package_builder = require("yggdrasil.voice.motion.package")
local regions = {}
for _, region in ipairs(require("yggdrasil.franchise.lore.elizabeth.regions")) do
  if region.character then
    regions[region.character] = region
  end
end

local function archive(dir, path, files)
  local result = vim
    .system({ "zip", "-q", "-X", path, "-@" }, {
      cwd = dir,
      stdin = table.concat(files, "\n") .. "\n",
      text = true,
    })
    :wait()
  assert(result.code == 0, result.stderr .. result.stdout)
end

local function build(dir, role)
  local spec = assert(characters.get(role.name))
  local manifest = package_builder.manifest(spec, role, regions[role.name])
  local files = vim.deepcopy(manifest.artwork)
  manifest.missing_references = {}
  for _, file in ipairs(manifest.references) do
    if vim.fn.filereadable(vim.fs.joinpath(root, file)) == 1 then
      table.insert(files, file)
    else
      table.insert(manifest.missing_references, file)
    end
  end
  local target = vim.fs.joinpath(dir, role.id .. ".zip")
  local work = vim.fs.joinpath(dir, role.id)
  assert(vim.fn.mkdir(work) == 1)
  assert(vim.fn.writefile({ vim.json.encode(manifest) }, work .. "/manifest.json") == 0)
  archive(work, target, { "manifest.json" })
  if #files > 0 then
    archive(root, target, files)
  end
  print(target)
end

assert(vim.fn.executable("zip") == 1, "Install zip to export companion packages")
local report = coverage.scan()
local dir = assert(vim.uv.fs_mkdtemp(vim.fs.joinpath(vim.uv.os_tmpdir(), "companions-XXXXXX")))
local found = false
for _, role in ipairs(report.cast) do
  if not arg[1] or arg[1] == role.id then
    build(dir, role)
    found = true
  end
end
assert(found, "Unknown companion ID")
assert(vim.fn.writefile(coverage.lines(report), dir .. "/coverage.txt") == 0)
