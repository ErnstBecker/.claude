---
name: commit-plan
description: Suggests commit message(s) based on staged changes. Splits into multiple commits when changes cover unrelated concerns.
---

# Commit Plan

Suggests `git add` + `git commit` blocks based on staged changes, following Conventional Commits format.

## Absolute rules

- **No body, no bullets, no footer** — subject line only per commit
- **No file names, repository name, or technical details** in the message itself
- **Do not execute the commit** — only suggest the commands
- **Do not ask about co-authors or issue references**
- **Do not run lint or formatting**

## Workflow

1. Run `git diff --staged --stat` to see what is staged
2. If nothing is staged, run `git diff --stat` to see unstaged changes
3. Analyze the **intent** of the changes (what and why), ignoring file-level details
4. Decide if the changes form one coherent intent or multiple unrelated concerns
5. For each logical group, pick the right type and write a short description in imperative mood, no trailing period
6. Output only the code block(s) — nothing else

## Commit types

- `feat` — new feature
- `fix` — bug fix
- `refactor` — restructuring without behavior change
- `perf` — performance improvement
- `docs` — documentation only
- `test` — tests
- `style` — formatting/style
- `chore` — maintenance, dependencies, build
- `ci` — CI/CD pipeline changes

## Splitting into multiple commits

Split only when the intents are **genuinely distinct** and separating them makes the git history cleaner (e.g., a bug fix mixed with a new feature, or UI changes mixed with CI config). Do not split arbitrarily.

- One intent → one block
- Multiple unrelated intents → one block per logical group, each listing only its own files

## Output format (single commit)

```
git add \
file1.go \
file2.go
git commit -m "feat(auth): add password reset via email"
```

## Output format (multiple commits)

```
git add \
file1.go \
file2.go
git commit -m "fix(auth): correct token expiry check"
```

```
git add \
file3.yml \
file4.yml
git commit -m "ci: add deploy workflow for staging"
```

Nothing else. No explanation, no extra context.
