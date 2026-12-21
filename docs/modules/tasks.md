# Project tasks

`:YggTask` lists detected build, test, lint, typecheck and server commands for the
current Git root. The picker shows the exact command and starts a process only
when you choose a task. Nothing is executed just by opening a project.

`:YggTasks` shows active processes and the last twelve finished tasks in the
current session. Enter opens up to 64 KiB of recent output. Press `r` to refresh,
`c` to request cancellation or `Q` to parse the log into quickfix while the
captured project is the current working directory. Cancellation sends a
termination signal to the process, not necessarily its entire process tree.
Tasks have a fifteen minute timeout.

Add trusted per project arguments in local options:

```lua
vim.g.yggdrasil_tasks = {
  ["/path/to/project"] = {
    build = { "npm", "run", "build" },
    check = { "npm", "run", "typecheck" },
  },
}
```

Commands are argument arrays, not shell strings. Custom names override detected
tasks. The runner does not read executable task definitions from arbitrary project
files; standard manifest scripts are only run on explicit selection. `:Trial`
still runs the original narrative test workflow, and a generic task does not
award affinity or infer that a PR is ready.

For optional history across sessions, set `vim.g.yggdrasil_task_history = true`.
Open **Task history** in `:Quest` for the current project. [Campaign](campaign.md)
keeps the latest 200 outcomes globally for up to 30 days by default. It records
the task name, project hash, completion time, status and duration. Arguments
and terminal output stay out of the database.
