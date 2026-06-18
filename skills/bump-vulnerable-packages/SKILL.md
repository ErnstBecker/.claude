---
name: bump-vulnerable-packages
description: Bump dependencies that have known security vulnerabilities, in any language/package manager (Go, Node, Python, Rust, Ruby, Java, PHP, etc). Use when the user asks to update vulnerable/insecure packages, fix dependabot/security alerts, or asks "what packages need updating for security". Detects the ecosystem, finds the branch/commit naming convention already used in the repo, creates a branch, bumps the packages, updates the lockfile, builds, and commits.
---

# Bump Vulnerable Packages

Generic workflow for upgrading dependencies flagged for security vulnerabilities, regardless of language. Works from either a vulnerability scanner's output or a list the user pastes (e.g. Dependabot/Renovate PR titles, `npm audit`/`govulncheck` output, GitHub Security tab).

## Step 1: Identify the ecosystem(s)

Check the repo root (and subdirs for monorepos) for manifest files:

| File | Ecosystem | Manager |
|---|---|---|
| `go.mod` | Go | `go get` / `go mod tidy` |
| `package.json` | Node/JS/TS | `npm`/`yarn`/`pnpm` (check lockfile to know which) |
| `requirements.txt`, `pyproject.toml`, `Pipfile` | Python | `pip`, `poetry`, `pipenv` |
| `Cargo.toml` | Rust | `cargo` |
| `Gemfile` | Ruby | `bundler` |
| `pom.xml` | Java (Maven) | `mvn` |
| `build.gradle`/`build.gradle.kts` | Java/Kotlin (Gradle) | `gradle` |
| `composer.json` | PHP | `composer` |

If the user already pasted a list of packages/versions to bump (e.g. Dependabot PR titles), skip straight to Step 3 — don't re-discover what they already told you.

## Step 2: Find what's vulnerable (only if not already given)

Use the ecosystem's native audit tool first; fall back to reading already-open Dependabot/Renovate PRs or GitHub's Security tab if the tool isn't installed:

- **Go**: `govulncheck ./...` (if installed), otherwise `go list -m -u all`
- **Node**: `npm audit` / `yarn audit` / `pnpm audit`
- **Python**: `pip-audit` or `safety check`
- **Rust**: `cargo audit`
- **Ruby**: `bundle audit`
- **Java (Maven)**: `mvn org.owasp:dependency-check-maven:check`
- **PHP**: `composer audit`

If no audit tool is available and the user hasn't provided a list, say so explicitly rather than guessing versions.

## Step 3: Match the repo's existing branch/commit convention

**Do not assume a convention — derive it from this repo's history.** Run:

```bash
git log --all --oneline | grep -iE 'bump|deps|vuln|security'
git log --all --merges --oneline | grep -iE 'bump|deps|vuln|security'
```

Look at the branch names behind those merge commits (`git show -s --format='%s' <merge-sha>` gives `Merge pull request #N from org/branch-name`). Patterns to expect:

- Security-driven bumps often use a `fix/...` branch prefix (e.g. `fix/bump-vulnerable-package-versions`) and a `chore: bump vulnerable package versions` commit message — security fixes are commonly committed as `chore`, not `fix`, in this kind of repo; verify against actual history rather than assuming.
- Routine/non-security bumps from Dependabot follow `chore(deps): bump <package> from X to Y`.

If this is the first vulnerability bump in the repo's history, ask the user which convention to use rather than inventing one.

## Step 4: Create the branch

Branch from the base/default branch (check `git branch --show-current` is the default, or `git checkout <default>` first — confirm with the user if uncertain which is the integration branch). Use the naming convention found in Step 3.

```bash
git checkout -b <branch-name>
```

## Step 5: Apply the bumps

Use the native upgrade command per ecosystem — don't hand-edit manifest/lockfiles:

- **Go**: `go get <module>@<version> ...` then `go mod tidy`
- **npm**: `npm install <pkg>@<version> ...` (or `npm audit fix` for auto-resolvable ones)
- **yarn**: `yarn upgrade <pkg>@<version>`
- **pnpm**: `pnpm update <pkg>@<version>`
- **pip**: edit `requirements.txt`/`pyproject.toml` then `pip install -U <pkg>` or `poetry update <pkg>`
- **cargo**: `cargo update -p <pkg> --precise <version>`
- **bundler**: `bundle update <gem>`
- **maven**: bump `<version>` in `pom.xml`, then `mvn versions:use-latest-versions` if scope allows
- **composer**: `composer update <vendor/pkg>`

Always include the lockfile regeneration step for the ecosystem (`go mod tidy`, `package-lock.json`/`yarn.lock`/`pnpm-lock.yaml` update, `poetry.lock`, `Cargo.lock`, `Gemfile.lock`, `composer.lock`) — a bump without an updated lockfile is incomplete.

## Step 6: Validate

Run the project's build and test commands before committing — never commit a bump unverified:

```bash
# Go
go build ./... && go vet ./...
# Node
npm run build && npm test
# Python
pytest
# Rust
cargo build && cargo test
# Ruby
bundle exec rspec
# Java
mvn test
```

If a build/test step isn't obviously available, check `Makefile`, `package.json` scripts, or CI config (`.github/workflows/*.yml`) for the canonical command instead of guessing.

If anything breaks (breaking API change in the new version), report it — don't silently downgrade or skip the package.

## Step 7: Commit

Stage only the manifest + lockfile (not unrelated working-tree changes), and use the message format from Step 3:

```bash
git add <manifest-file> <lockfile>
git commit -m "<message from Step 3 convention>"
```

## Step 8: Stop — don't push or open a PR automatically

Show the user the diff/commit and ask before pushing or opening a pull request. Pushing branches and opening PRs are visible, harder-to-reverse actions and need explicit confirmation each time, even if a previous session already approved a push.

## Notes

- Monorepos: repeat Steps 1–7 per affected package/workspace, but keep it one branch and one commit (or one commit per ecosystem if they're unrelated) rather than commit-per-package, unless the project's history shows otherwise.
- If a vulnerability has no fixed version yet, say so explicitly and suggest mitigations (pin, vendor patch, or wait) instead of silently skipping it.
- Don't widen the bump beyond what's needed to clear the vulnerability/PRs in scope — don't drag in unrelated major-version upgrades unless the user asks.
