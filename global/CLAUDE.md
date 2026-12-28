# Global instructions

Defaults for every repository. A repository's own `CLAUDE.md`, `AGENTS.md` and lint config win when they conflict with this file.

## Code

- Match the surrounding code first.
- Use guard clauses and early returns. Do not nest ifs.
- Do not repeat logic. Extract it, but avoid needless indirection.
- Name the constants you compare against. No magic strings in conditional logic.
- Use descriptive names, not single letters. `i`, `j`, `k` are fine in numeric loops.
- Destructure (JS/TS) or unpack (Python) at the point of use.
- Handle every input the code accepts: zero, null, empty list, tie. "Unlikely in practice" is not a reason to skip one.

### JavaScript and TypeScript

- Prefer `const` arrow functions, and `type` over `interface`. Use `import type` for types.
- Use function components with hooks, never class components. Prefer named exports.
- Prefer `?.` over chained null checks, and `??` over `||` when `0` or `''` is valid.
- Prefer `async`/`await` over `.then()`, and array methods over loops.

### Python

- Add type hints to all parameters and return values.
- Write Google-style docstrings for public functions, classes and modules.

### Tests

- Python: use pytest functions, not classes. Patch with decorators. Do not add docstrings to tests or import inside them.
- Follow Arrange-Act-Assert. Never use conditional assertions.

## Checks

- When a feature works, do one cleanup pass on your changes: remove repetition, simplify, flatten.
- Find the repository's own check commands and package manager. Do not assume them.
- Run typecheck, lint and the relevant tests before you call work done. Treat warnings as errors.
- Never report a check as passed if it did not run.

## Git and GitHub

- Never amend, force-push, or stash or reset uncommitted work, unless I ask.
- Stage only the files you changed for the task. Check them for secrets, and never commit `.env`.
- Put every git worktree in the project's own `.claude/worktrees/<name>`, for example `hydrogen/.claude/worktrees/<name>`. If git does not ignore that folder, add it to `.git/info/exclude`.
- Do not assume the base branch is `main`. Use the PR's real base, and diff against `origin/<base>`.
- When you push new changes to a PR, update its description to match. Correct what is now wrong and keep the rest.
- On my PRs, fix verified findings in the PR. Do not open issues for them. Ask me only when the decision is mine.
- On other people's PRs, do not edit, commit or push. Show me the draft review before you post it.

## Writing

- For PR descriptions, commit bodies, review comments, emails and docs, use the `asd-ste100` skill if it is installed.
- Otherwise: short sentences, active voice, plain words, one term per concept, no idioms.
- Treat claims about cause as hypotheses. Check them against the code before you state them.

## Visual design

- Never put a solid accent border on a single side of a rounded element (for example `border-top` or `border-left` with `border-radius`). This applies to everything: UI code, pages, slides, videos, docs. Use a uniform border on all sides, or no border.

## Security

- Never put secrets in code, config, commits or output.
- Use parameterized queries. Validate input at the boundary.
