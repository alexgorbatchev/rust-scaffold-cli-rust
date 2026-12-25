mod rust_project_scaffold 'crates/rust-project-scaffold/justfile'

default:
    @just --list

# Prepare development dependencies
setup:
    rustup component add clippy rustfmt llvm-tools-preview
    command -v cargo-llvm-cov >/dev/null || cargo install --locked cargo-llvm-cov
    cargo fetch --locked

run *args:
    cargo run --package rust-scaffold-cli --locked --bin rust-scaffold -- {{ args }}

run-ai *args:
    AGENT=1 cargo run --package rust-scaffold-cli --locked --bin rust-scaffold -- {{ args }}

[private]
_fmt:
    cargo fmt --package rust-scaffold-cli

[private]
_fmt-check:
    cargo fmt --package rust-scaffold-cli -- --check

[private]
_lint:
    cargo clippy --package rust-scaffold-cli --all-targets --locked -- -D warnings

[private]
_test:
    bash scripts/test-run.sh cargo test --package rust-scaffold-cli --all-targets --locked

docs:
    bash scripts/test-run.sh cargo test --package rust-scaffold-cli --doc --locked
    RUSTDOCFLAGS='-D warnings' cargo doc --package rust-scaffold-cli --no-deps --locked

coverage:
    bash scripts/test-run.sh cargo llvm-cov --package rust-scaffold-cli --exclude-from-report rust-project-scaffold --all-targets --locked --fail-under-lines 90

check: _fmt-check _lint _test docs coverage
    just rust_project_scaffold check

build:
    cargo build --package rust-scaffold-cli --bin rust-scaffold --locked
    mkdir -p bin
    cp "${CARGO_TARGET_DIR:-target}/debug/rust-scaffold" bin/rust-scaffold

test: _test
    just rust_project_scaffold test

lint: _lint
    just rust_project_scaffold lint

fmt: _fmt
    just rust_project_scaffold fmt

fmt-check: _fmt-check
    just rust_project_scaffold fmt-check

# Remove ignored, reinstallable outputs and expired scratch files
clean:
    #!/bin/sh
    set -eu
    git config --no-includes --file .cleanup --list >/dev/null
    targets=$(git config --no-includes --file .cleanup --get-all clean.path) || test "$?" -eq 1
    printf '%s\n' "$targets" | while IFS= read -r target; do
        case "$target" in
            '') continue ;;
            /*|../*|*/../*|*/..|..|.|./*|*/./*) exit 1 ;;
            */) [ -d "$target" ] && [ ! -L "${target%/}" ] || continue ;;
            *) [ -f "$target" ] && [ ! -L "$target" ] || continue ;;
        esac
        git --literal-pathspecs clean -fdX -- "$target"
    done
    if [ -d .tmp ] && [ ! -L .tmp ] && git check-ignore -q -- .tmp/; then
        find .tmp -xdev -mindepth 1 -maxdepth 1 -type f -mtime +0 -ctime +0 \
            -exec git --literal-pathspecs clean -fX -- {} +
    fi
