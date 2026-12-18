# Logins

`lua/yggdrasil/logins/`: the logins the work day needs, run one after another in the background
two seconds after nvim opens (`START_DELAY_MS`), under one `yggdrasil/progress` bar, so the morning
starts already logged in. Nothing runs without a UI, so headless runs and the specs never open a
browser.

The list lives in `vim.g.yggdrasil_login_list`, set in `lua/yggdrasil/options_local.lua` (git
ignored), since it names private accounts and the repo is public. Each entry:

- `name`: what the bar and the HUD call it
- `login`: the command that logs in, as a list
- `check`: optional, a command that exits 0 while the login still holds, so it is skipped
- `every_hours`: optional, run the login again only when the last success is this old
- `after`: optional, names of logins that must succeed first, skipped when one failed

```lua
vim.g.yggdrasil_login_list = {
  {
    name = "AWS",
    check = { "aws", "sts", "get-caller-identity", "--profile", "work" },
    login = { "aws", "sso", "login", "--profile", "work" },
  },
  {
    name = "CodeArtifact",
    login = { "aws", "codeartifact", "login", "--tool", "npm", "--domain", "...", "--repository", "..." },
    every_hours = 11,
    after = { "AWS" },
  },
}
```

An SSO login still needs its approval in the browser: AWS never lets that step be skipped, so the
login waits for the click (`TIMEOUT_MS`, 5 minutes) and the logins after it run on their own.

`yggdrasil_logins.json` in state keeps the last attempt per login (`at`, `ok`) and a lock
(`busy_until`, `LOCK_S`), so only one nvim logs in when several open at once. `:Login` /
`<leader>cL` runs them again ignoring `every_hours` and the lock, checks still skip a login that
holds. `hub_item()` puts them first in the HUD's Today tab, counting the ones that failed, and
`vim.g.yggdrasil_logins = false` turns it all off.
