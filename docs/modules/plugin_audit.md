# Plugin audit

`:YggPlugins` compares lazy.nvim's resolved specs, its configured lock file and
the installed plugin Git HEADs. It does not fetch remotes, update plugins,
load them or rewrite the lock file. Press `f` to toggle exceptions and `r` to
refresh the local snapshot. A dot marks a loaded plugin.

Matched means the checkout matches its pin. Drift means the recorded and
installed commits differ. Unpinned and lock-only entries need manual review;
a lock-only entry can belong to a disabled plugin and is not automatically
stale. Local plugins and missing or unreadable checkouts have their own
labels. Standard detached, loose and packed refs are supported; Git worktree
pointers and unusual checkout layouts are reported as unreadable.

This is a reproducibility check, not a compatibility or vulnerability scanner.
