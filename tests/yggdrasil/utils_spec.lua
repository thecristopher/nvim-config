local utils = require("yggdrasil.utils")

describe("hash", function()
  it("gives the same number for the same love letter every time", function()
    assert.equal(utils.hash("claire loves inde"), utils.hash("claire loves inde"))
  end)

  it("tells two different notes apart", function()
    assert.are_not.equal(utils.hash("malenia"), utils.hash("melina"))
  end)

  it("starts from the djb2 seed for empty text", function()
    assert.equal(5381, utils.hash(""))
  end)

  it("stays within 32 bits for long text", function()
    assert.is_true(utils.hash(("radahn"):rep(500)) < 4294967296)
  end)
end)

describe("executable_perm", function()
  it("lets everyone who can read Inde's script run it", function()
    assert.equal("rwxr-xr-x", utils.executable_perm("rw-r--r--"))
  end)

  it("keeps Wesker's private file private", function()
    assert.equal("rwx------", utils.executable_perm("rw-------"))
  end)

  it("leaves a script that already runs as it is", function()
    assert.equal("rwxr-xr-x", utils.executable_perm("rwxr-xr-x"))
  end)
end)

describe("platform", function()
  it("names the OS Malenia is running nvim on", function()
    assert.is_true(vim.tbl_contains({ "mac", "windows", "linux" }, utils.platform()))
  end)
end)

describe("write_state", function()
  local path

  before_each(function()
    path = vim.fn.tempname()
  end)

  after_each(function()
    os.remove(path)
  end)

  it("keeps Claire's note to Inde on disk", function()
    assert.is_true(utils.write_state(path, { "see you at the lighthouse" }))
    assert.same({ "see you at the lighthouse" }, vim.fn.readfile(path))
  end)

  it("appends Malenia's next line when asked to", function()
    utils.write_state(path, { "first date" })
    utils.write_state(path, { "anniversary" }, "a")
    assert.same({ "first date", "anniversary" }, vim.fn.readfile(path))
  end)

  it("reports a write it could not make", function()
    assert.is_false(utils.write_state("/nonexistent/haligtree/note", { "lost" }))
  end)

  it("replaces Claire's note whole and leaves no temporary file behind", function()
    utils.write_state(path, { "dinner at eight" })
    utils.write_state(path, { "dinner at nine, sorry Inde" })
    assert.same({ "dinner at nine, sorry Inde" }, vim.fn.readfile(path))
    assert.equal(0, #vim.fn.glob(path .. ".*.tmp", false, true))
  end)
end)

describe("read_json_state", function()
  local path

  before_each(function()
    path = vim.fn.tempname()
  end)

  after_each(function()
    os.remove(path)
  end)

  it("decodes Malenia's saved anniversary", function()
    utils.write_state(path, { vim.json.encode({ anniversary = "03-14" }) })
    assert.same({ anniversary = "03-14" }, utils.read_json_state(path))
  end)

  it("sees a new write from another nvim", function()
    utils.write_state(path, { vim.json.encode({ dates = 1 }) })
    utils.read_json_state(path)
    utils.write_state(path, { vim.json.encode({ dates = 12 }) })
    assert.same({ dates = 12 }, utils.read_json_state(path))
  end)

  it("gives every caller a table of its own", function()
    utils.write_state(path, { vim.json.encode({ playlist = "Claire and Inde" }) })
    utils.read_json_state(path).playlist = "Wesker's"
    assert.equal("Claire and Inde", utils.read_json_state(path).playlist)
  end)

  it("gives nil for a missing file or broken JSON", function()
    assert.is_nil(utils.read_json_state(path))
    utils.write_state(path, { "{ love notes" })
    assert.is_nil(utils.read_json_state(path))
  end)
end)

describe("list_dir", function()
  it("lists a folder's names in order", function()
    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir, "p")
    for _, name in ipairs({ "leon.mp3", "claire.mp3" }) do
      vim.fn.writefile({}, dir .. "/" .. name)
    end
    assert.same({ "claire.mp3", "leon.mp3" }, utils.list_dir(dir))
    vim.fn.delete(dir, "rf")
  end)

  it("gives an empty list for a missing folder without printing E484", function()
    vim.v.errmsg = ""
    assert.same({}, utils.list_dir("/nonexistent/raccoon_city"))
    assert.equal("", vim.v.errmsg)
  end)
end)

describe("window sizes across Neovim versions", function()
  after_each(function()
    vim.cmd("only")
  end)

  it("gives Claire's notes split the width she asks for", function()
    vim.cmd("vsplit")
    local win = vim.api.nvim_get_current_win()
    utils.set_width(win, 30)
    assert.equal(30, vim.api.nvim_win_get_width(win))
  end)

  it("gives Malenia's split the height she asks for", function()
    vim.cmd("split")
    local win = vim.api.nvim_get_current_win()
    utils.set_height(win, 5)
    assert.equal(5, vim.api.nvim_win_get_height(win))
  end)
end)

describe("uri_to_buf", function()
  it("finds the buffer for Inde's letter from its uri", function()
    local path = vim.fn.tempname() .. "_inde_letter.txt"
    local buf = utils.uri_to_buf("file://" .. path)
    -- macOS names the temp folder through a /private link, so only the file's own name is compared
    assert.equal(vim.fs.basename(path), vim.fs.basename(vim.api.nvim_buf_get_name(buf)))
    assert.equal(buf, utils.uri_to_buf("file://" .. path))
  end)
end)

describe("highlight_operation", function()
  it("glows a yank of Claire's line without an error", function()
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(buf)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "claire saves the day" })
    vim.api.nvim_buf_set_mark(buf, "[", 1, 0, {})
    vim.api.nvim_buf_set_mark(buf, "]", 1, 5, {})
    local event = { operator = "y", regtype = "v", visual = false, inclusive = true }
    assert.has_no.errors(function()
      utils.highlight_operation({ event = event, higroup = "Visual", timeout = 10 })
    end)
  end)
end)
