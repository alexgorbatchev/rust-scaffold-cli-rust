use std::{fs, process::Command};

#[test]
fn test_runner_cleans_success_failure_and_interrupted_children() {
    for (mode, expected) in [("success", 0), ("failure", 42), ("interrupt", 143)] {
        let root = tempfile::tempdir().unwrap();
        fs::create_dir(root.path().join("scripts")).unwrap();
        fs::create_dir(root.path().join(".tmp")).unwrap();
        fs::write(root.path().join(".tmp/sentinel"), b"keep").unwrap();
        fs::copy(
            concat!(env!("CARGO_MANIFEST_DIR"), "/scripts/test-run.sh"),
            root.path().join("scripts/test-run.sh"),
        )
        .unwrap();
        let output = Command::new("bash")
            .current_dir(root.path())
            .args([
                "scripts/test-run.sh",
                "bash",
                "-c",
                r#"
set -eu
case "$TMPDIR" in "$PWD"/.tmp/test.*) ;; *) exit 11 ;; esac
mkdir -p "$TMPDIR/generated-checks"
echo evidence > "$TMPDIR/generated-checks/check.log"
case "$1" in
  success)
    bash scripts/test-run.sh bash -c 'echo second > "$TMPDIR/second"'
    test -f "$TMPDIR/generated-checks/check.log"
    ;;
  failure) exit 42 ;;
  interrupt)
    trap 'test -f "$TMPDIR/generated-checks/check.log" && echo stopped > "$PWD/stopped"; exit 0' TERM
    kill -TERM "$PPID"
    sleep 10 &
    wait
    ;;
esac
"#,
                "fixture",
                mode,
            ])
            .output()
            .unwrap();
        assert_eq!(
            output.status.code(),
            Some(expected),
            "{mode}: {}",
            String::from_utf8_lossy(&output.stderr)
        );
        if mode == "interrupt" {
            assert_eq!(fs::read(root.path().join("stopped")).unwrap(), b"stopped\n");
        }
        let remaining: Vec<_> = fs::read_dir(root.path().join(".tmp"))
            .unwrap()
            .map(|entry| entry.unwrap().file_name())
            .collect();
        assert_eq!(remaining, ["sentinel"], "{mode} left scratch entries");
        assert_eq!(
            fs::read(root.path().join(".tmp/sentinel")).unwrap(),
            b"keep"
        );
    }
}
