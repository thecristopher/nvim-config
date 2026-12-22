-- a project's session loaded behind a travel, with persistence stubbed out and real windows
describe("repos session", function()
  local session = require("yggdrasil.repos.session")
  local kept, file, fired, cover

  before_each(function()
    kept = package.loaded["persistence"]
    file, fired = vim.fn.tempname() .. ".vim", {}
    package.loaded["persistence"] = {
      current = function()
        return file
      end,
      fire = function(event)
        fired[#fired + 1] = event
      end,
    }
    vim.cmd("silent only")
    cover = vim.api.nvim_open_win(vim.api.nvim_create_buf(false, true), false, {
      relative = "editor",
      row = 0,
      col = 0,
      width = 10,
      height = 5,
    })
  end)

  after_each(function()
    package.loaded["persistence"] = kept
    vim.fn.delete(file)
    pcall(vim.api.nvim_win_close, cover, true)
    vim.cmd("silent only")
  end)

  it("never uncovers the page while Inde's project loads", function()
    vim.cmd("split")
    vim.fn.writefile({ "silent only", "let g:inde_song = 'Moonlight'" }, file)
    session.load()
    assert.equal("Moonlight", vim.g.inde_song)
    assert.is_true(vim.api.nvim_win_is_valid(cover))
    assert.equal(2, #vim.api.nvim_tabpage_list_wins(0))
    assert.same({ "LoadPre", "LoadPost" }, fired)
    assert.equal(file, vim.v.this_session)
  end)

  it("lands on Inde's file when the session only kept empty tabs", function()
    local root, cwd = vim.uv.fs_realpath(vim.fn.tempname():match(".*/")), vim.fn.getcwd()
    local song = root .. "/moonlight.txt"
    vim.fn.writefile({ "for Inde" }, song)
    vim.fn.writefile({
      "silent only",
      "cd " .. root,
      "badd +1 " .. song,
      "tabnew +setlocal\\ bufhidden=wipe",
      "tabrewind",
      "tabnext",
      "tabnext 2",
    }, file)
    session.load()
    vim.fn.chdir(cwd)
    assert.equal(1, #vim.api.nvim_list_tabpages())
    assert.is_true(vim.api.nvim_win_is_valid(cover))
    assert.equal(song, vim.api.nvim_buf_get_name(0))
    vim.cmd("bwipeout!")
  end)

  it("does nothing when Claire never saved a session there", function()
    session.load()
    assert.same({}, fired)
  end)

  it("keeps a split when Malenia is standing on a float", function()
    vim.api.nvim_set_current_win(cover)
    vim.cmd("noautocmd wincmd p")
    vim.cmd("split")
    vim.api.nvim_set_current_win(cover)
    session.close_splits()
    assert.equal("", vim.api.nvim_win_get_config(0).relative)
    assert.equal(2, #vim.api.nvim_tabpage_list_wins(0))
  end)
end)
