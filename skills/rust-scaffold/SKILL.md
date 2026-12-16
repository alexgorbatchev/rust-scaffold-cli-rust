---
name: rust-scaffold
description: Generate and inspect Rust CLI and library projects with rust-scaffold.
author: alexgorbatchev
metadata:
  created_on: 2026-10-14 13:34
  last_modified: 2026-12-16 08:08
  status: current
---

Use `AGENT=1` for compact output.

## Workflow

Confirm the target and project kind, preview with `--dry-run`, then create with the same options and check the result with `cli inspect` or `lib inspect`. Inspection checks syntax and component presence only; run the generated project's `just check` to compile and test it.

Pass `--repository` and `--author` for deterministic offline identity. Otherwise the owner comes from `gh api user -q .login` (network, configured auth), Git config, then the system user; the author from Git config, then the system name. After files are published, `git init -b main` and `cargo generate-lockfile` (may download registry metadata) run; `--no-git --no-lockfile` skips both.

Generation needs exclusive control of the target. `--force` replaces only generated paths and keeps unrelated files. Ordinary failures roll back; files are committed individually, so a crash is not atomic. A failed rollback keeps `.rust-scaffold-*` backup directories and reports their paths: keep them until restoration is verified. After exit 6, inspect the generated files and backups before retrying.

Stdout holds results, help, scripts and the guide; stderr one returned error. Home paths display as `~`. Exit statuses: 0 success (including inspection issues and hook warnings), 1 runtime/validation/output failure, 2 argument parsing failure, 6 generated files remain after a failure, 130 cancellation before publication.

## Commands

- `rust-scaffold cli create [path]` / `rust-scaffold lib create [path]`: create a project (aliases `init`, `new`; `cli` alias `project`). Optional path defaults to `.`.
- `rust-scaffold cli inspect [path]` / `rust-scaffold lib inspect [path]`: inspect standard components; path defaults to `.`.
- `rust-scaffold skill`: print the skill install instructions offline. `rust-scaffold skill install <dir>` installs it with Git into `<dir>/rust-scaffold`, rejecting an existing one, and prints `installed: <path>`.
- `rust-scaffold help [COMMAND]...`: help for a command path.
- `rust-scaffold completion` lists shells; `rust-scaffold completion bash`, `rust-scaffold completion zsh`, `rust-scaffold completion fish`, `rust-scaffold completion powershell` print the script. `--no-descriptions` bool default false omits descriptions.
- `--help` / `-h` bool default false on every command; global `--version` bool default false prints the raw version and a newline.

## Create options

Empty strings select the resolved default.

| Flag | Type | Default | Contract |
| --- | --- | --- | --- |
| `--name` / `-n` | string | empty | Target directory name; one ASCII alphanumeric, hyphen, underscore segment. |
| `--repository` / `-r` | string | empty | `https://github.com/<owner>/<name>`; HTTP(S) URL with host, without credentials, query, fragment, whitespace, or controls. |
| `--description` / `-d` | string | empty | `A command-line tool for <name>` or `A Rust library for <name>`. |
| `--author` / `-a` | string | empty | Discovered identity; single line. |
| `--rust-version` | string | empty | `1.85`; numeric two- or three-component version, at least 1.85. |
| `--edition` | string | empty | `2024`; or `2021`. |
| `--binary` / `-b` | string | empty | CLI only; project name without final `-cli`; one path segment, not `deps`, `examples`, `build` or `incremental`. |
| `--crate-name` / `-p` | string | empty | Project name with hyphens as underscores; an ASCII Rust identifier, not a keyword or `_`. |
| `--force` / `-f` | bool | false | Permit a nonempty target, overwrite generated files. |
| `--dry-run` | bool | false | List planned paths; no writes or hooks (identity discovery still runs). |
| `--no-git` | bool | false | Skip repository initialization (also skipped when `.git` exists). |
| `--no-lockfile` | bool | false | Skip `cargo generate-lockfile`. |

## Agent output

Create: `status`, `type` (`cli`/`lib`), `project`, `binary` or `crate_name`, `repository`, `rust_version`, `edition`, `target_dir`, `dry_run`, `files_created`, repeated `file`; failed hooks add `warnings_count` and repeated `warning` while generation still succeeds.

Inspect: `status`, `type`, `target_dir`, `score` (0–10, one decimal), boolean `has_*` checks, optional `package`, `repository`, `rust_version`, `edition`, `issues_count`, repeated `issue`. Both kinds report `has_cargo_manifest`, `has_justfile`, `has_gitignore`, `has_ci_workflow`, `has_license`, `has_readme`, `has_agents_doc`; CLI adds `has_release_workflow`, `has_agent_mode`, `has_clap`, `has_tree_help`, `has_skill`; library adds `has_rust_source`, `has_rust_test`.

## Contributing fixes

When you verify a bug in this tool or a mismatch between this skill and the tool, fix it in
<https://github.com/alexgorbatchev/rust-scaffold-cli-rust> with a regression test that fails without the fix, and open a
pull request. Use a minimal sanitized reproduction; keep raw logs, transcripts, credentials, private
endpoints and caller data out of the pull request.
