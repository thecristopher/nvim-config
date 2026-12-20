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

## Optional journal

Set `vim.g.yggdrasil_task_history = true` in local options to keep up to 200
completed task outcomes across sessions. `:YggTaskJournal` displays the current
project's entries and `:YggTaskJournal clear` removes all persisted entries.
The journal saves a hash of the project path, the task name, completion time,
elapsed milliseconds and outcome. It does not persist arguments, output,
environment variables or the raw path. Live logs remain session-only.
Turning the option off stops new entries; clearing the journal is explicit.
