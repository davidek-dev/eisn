---
name: work-issue
description: Takes one Linear issue (EIS-n) from plan to pull request - branch, implementation, independent review, PR and Linear status. Use when the owner says "work on EIS-n".
disable-model-invocation: true
---

# Work on one Linear issue

Argument: the issue key, for example `EIS-11`.

1. **Read the issue** with the Linear tools: title, description,
   milestone, blockers. If it is blocked, stop and say by what.
2. **Explore** with the `explorer` agent: where the change goes, which
   patterns already exist. Keep the result short.
3. **Plan** in five to ten lines: files, tests, open questions. If a
   question changes the scope, ask the owner before coding. Otherwise
   continue.
4. **Branch** from up-to-date `main` with the branch name Linear
   suggests (`gitBranchName`). Set the issue to In Progress.
5. **Implement** with the `implementer` agent, passing the issue text and
   the plan.
6. **Review** with the `reviewer` agent on the branch diff. Fix the
   blockers and the "fix now" findings with the implementer in the same
   branch. Review again only if there were blockers. Create a Linear issue
   only for findings in the "ticket" group, see "Tickets" in `CLAUDE.md`.
7. **Pull request** with the template in `.github/pull_request_template.md`,
   title in Conventional Commits form with the issue key. Link the PR in
   Linear and set the issue to In Review.
8. **Recap** for the owner: what changed, how it was tested, the PR link,
   new issues if there are any. Plain words, key points first.

Never merge on your own. The owner merges.

Issues can run in parallel without a limit, each in its own worktree.

Between issues, suggest that the owner runs `/clear`, so the next issue
starts with a fresh context.
