# Git

Quick keys under `<leader>g` include `N` for a new branch, `j` pull, `k` push, `m` merge
the base, `M` switch to the base and pull, `z`/`Z` stash/pop and `u` undo commit.
`QUICK_KEYS` supplies the keymaps and the toggleterm hint. The buffer picks the repo.
A sync keeps that directory through the fetch and checks the branch before merging.

## Providers

`:YggProvider` opens a picker for commit drafts, PR drafts and reviews.
Use `:YggProvider commit codex`, `:YggProvider pr ask` or `:YggProvider review claude`
to change one operation for this session. Claude is the default. Set a startup
preference with `vim.g.yggdrasil_git_provider = { commit = "codex", pr = "ask", review = "claude" }`.
A single string applies to all three. Rewrites keep the original provider.

The selected CLI receives the prompt, including relevant Git content. Codex uses
`exec` with a read-only sandbox and an ephemeral session. The CLI must support
`--ignore-user-config` and `--output-last-message`. Only its final message becomes
the draft. A failed request never switches providers automatically.

## Drafts

`<leader>pc` offers staged hunks only, all related files, or a manual file picker
(Tab marks files, Enter previews). The latter two add whole files to existing staging
in a private index. Selecting an already partially staged file adds all its edits.
Use staged hunks only to preserve a partial selection. Cancelling the prompt or
closing the draft before submission leaves staging alone. Ctrl-S rechecks the branch, HEAD and staged tree before applying
the preview. A failed hook leaves changes staged so you can fix and retry.

`<leader>pp` picks local source and destination branches and previews their diff. It
checks both revisions again on submit and asks before pushing the selected branch to
its matching name on origin. Fetch before drafting if remote branches have moved.

| Draft key | Action |
| --- | --- |
| `:w`, `:wall` | Save locally under Neovim’s state directory in `yggdrasil/drafts`. Reopen the same workflow with matching revisions to recover the draft. |
| Ctrl-D (Normal mode) | Inspect the changes, with a summary for large PRs. Press `q` to return. |
| Ctrl-R (Normal mode) | Ask for a rewrite with instructions. Edits made during generation take precedence. |
| Ctrl-H (Normal mode) | Restore one of the last ten versions kept in memory for this buffer. Restoring also keeps the current version. |
| Ctrl-S | Save and submit from Normal or Insert mode. |
| `:q!` | Discard unsaved edits. Previously saved text stays on disk. |

`:Review` accepts a number or full PR URL. The analysis and `d` diff both follow
the URL even when the editor has since switched projects.


Successful commits emit `User YggdrasilCommitted`. Creating or updating a pull request
emits `User YggdrasilPublished`. Both expose the original `root` and `branch` via
`event.data` even if another buffer is active when the operation finishes.
