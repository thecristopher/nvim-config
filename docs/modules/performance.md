# Performance guardrails

`./scripts/check-core.sh` prints the elapsed setup time for a fixed selection
of core modules in a real terminal with isolated state, no installed plugins
and expensive background features disabled. The smoke matrix sets
`YGG_CORE_SETUP_BUDGET_MS=3000` as a generous regression ceiling, not a target
for interactive startup. A smaller value can be used for local experiments.

`./scripts/startup.sh` measures the installed configuration in a terminal,
including the first frame, VeryLazy handlers and the deferred queue.
`:YggPerformance` supplies module timing and runtime counters inside Neovim.
These timings depend on hardware, installed plugins, terminal and cache state;
the isolated core number must not be compared directly with a full startup.

CI runs the smoke test before the specs on both supported operating systems and
all three Neovim versions. Superseded runs for the same ref are canceled.

## Repeatable installed startup measurements

Run `YGG_STARTUP_REPORT=/tmp/ygg-startup.csv ./scripts/startup.sh 20` from a
machine with the normal plugins already installed. The report includes each
run's three milestones, plus median, p95, minimum and maximum in the terminal.
A failed or missing milestone stops the benchmark rather than recording a
misleading zero. Keep the Neovim version, terminal size, file, profile and
plugin lock fixed for comparisons; the script does not clear caches, install
plugins or restore state. It opens the real configuration, so prefer a
dedicated installed `NVIM_APPNAME` for repeatable experiments.
