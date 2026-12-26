-- two real repos and the cwd moving between them, with persistence writing down where it saved
describe("the project whose session is open", function()
  local repos, kept, claire, inde, start, saved

  local function make_repo(name)
    local dir = vim.fn.tempname() .. "-" .. name
    vim.system({ "git", "init", "-q", dir }):wait()
    vim.fn.writefile({ name }, dir .. "/letter.txt")
    return assert(vim.uv.fs_realpath(dir))
  end

  before_each(function()
    start = vim.fn.getcwd()
    claire, inde, saved = make_repo("claire"), make_repo("inde"), {}
    kept = package.loaded["persistence"]
    package.loaded["persistence"] = {
      save = function()
        table.insert(saved, vim.fn.getcwd())
      end,
    }
    package.loaded["yggdrasil.repos"] = nil
    repos = require("yggdrasil.repos")
    repos.setup()
    vim.fn.chdir(claire)
  end)

  after_each(function()
    vim.cmd("silent! %bwipeout!")
    vim.api.nvim_del_augroup_by_name("yggdrasil_repos")
    package.loaded["persistence"] = kept
    package.loaded["yggdrasil.repos"] = nil
    vim.fn.chdir(start)
    vim.fn.delete(claire, "rf")
    vim.fn.delete(inde, "rf")
  end)

  it("stays Claire's while she reads one of Inde's letters", function()
    vim.cmd.edit(vim.fn.fnameescape(inde .. "/letter.txt"))
    assert.equal(inde, vim.fn.getcwd())
    assert.is_true(repos.is_home(claire))
    repos.save_branch_session()
    assert.same({ claire }, saved)
    assert.equal(inde, vim.fn.getcwd())
  end)

  it("is where persistence saves when nvim closes", function()
    vim.cmd.edit(vim.fn.fnameescape(inde .. "/letter.txt"))
    vim.api.nvim_exec_autocmds("User", { pattern = "PersistenceSavePre" })
    assert.equal(claire, vim.fn.getcwd())
  end)

  it("moves when she goes there herself", function()
    vim.fn.chdir(inde)
    assert.is_true(repos.is_home(inde))
  end)

  it("moves when she travels to the repo she was only visiting", function()
    local stubs = {
      ["yggdrasil.fog"] = {
        roll = function(_, opts)
          opts.on_covered()
        end,
      },
      ["yggdrasil.cinema.route"] = { stop = function() end, show = function() end },
      ["yggdrasil.repos.session"] = { load = function() end },
      ["yggdrasil.sound"] = { play = function() end },
    }
    local before = {}
    for name, stub in pairs(stubs) do
      before[name], package.loaded[name] = package.loaded[name] or false, stub
    end
    -- an unsaved letter stays open, so no buffer needs closing by Snacks here
    vim.cmd.edit(vim.fn.fnameescape(inde .. "/letter.txt"))
    vim.bo.modified = true
    repos.open(inde, nil, nil, function() end)
    for name, module in pairs(before) do
      package.loaded[name] = module or nil
    end
    assert.same({ claire }, saved)
    assert.is_true(repos.is_home(inde))
  end)
end)
