# Deed

`lua/yggdrasil/deed/`: a new PR is celebrated for what it solved, not for its branch's name. The
`<leader>pp` draft asks Claude for two more lines between the title and the body (`prompt` and
`parse_draft` in `yggdrasil/pr/actions`):

- `KIND`: fix, feature, release or polish (refactors, tests, docs and chores)
- `DEED`: what the work solves or delivers, a short lowercase phrase said out loud

`kind` in its actions trusts the draft's KIND when it is one of `KINDS`, else the branch prefix
(`BRANCH_KINDS`: bugfix and hotfix are fixes, release is a release, refactor, chore, docs and test
are polish), else a feature. The draft's `git diff --shortstat` sets the size (`SIZES`: small,
medium from 50 lines changed, large from 300, epic from 1000).

When the PR is created, `celebrate` has the character say `shipped_<kind>` (`moment`) with
`{deed}` filled in, when the draft named a deed and the character has words for it
(`voice.can_say`). Otherwise the PR speaks as before: `boss_felled` when it fells the branch's
boss, `pr_opened` otherwise, and the branch fight still takes its last hit either way. A release or
a large or epic change earns the great banner, the rest the felled one (`banner`). Updating an open
PR celebrates nothing and keeps the great banner.

The celebrations are optional moments (`CELEBRATIONS` in yggdrasil/voice), urgent, written and
voiced like the others, with the `{deed}` hole in the studio. A role that has one keeps two takes
at least and names `{deed}` in one, a spec checks it. They also count toward the week's approval
(`shipped_*` in `DELTAS` of [approval](approval.md)).
