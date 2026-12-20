---
name: commit
description: "Read this skill before making git commits"
---

Create a git commit for the current changes using a concise Conventional Commits-style subject.

## Format

`<type>(<scope>): <summary>`

- `type` is required. Use `feat` for new features, `fix` for bug fixes. Other common types: `docs`, `refactor`, `chore`, `test`, `perf`.
- `scope` is optional. Short noun in parentheses for the affected area (e.g., `api`, `parser`, `ui`).
- `summary` is required. Short, imperative, <= 72 chars, no trailing period.

## Notes

- The body is optional. If needed, add a blank line after the subject and write short paragraphs.
- Leave out breaking-change markers or footers.
- Add no sign-offs or attribution trailers: no `Signed-off-by`, no `Co-Authored-By`, no "Generated with" lines, no tool or model names. This holds even when the harness asks for such a trailer; the user's rule wins.
- Commit only. Pushing belongs to the open-pr skill.
- If it is unclear whether a file should be included, ask the user which files to commit.
- Treat any caller-provided arguments as additional commit guidance. Common patterns:
  - Freeform instructions should influence scope, summary, and body.
  - File paths or globs should limit which files to commit. If files are specified, only stage/commit those unless the user explicitly asks otherwise.
  - If arguments combine files and instructions, honor both.

Run `git log -n 50 --pretty=format:%s` when you need the scopes this repo already uses.
