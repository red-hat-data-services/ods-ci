"""Selftests for the Hive install diagnostics collector."""

import io
import os
import subprocess
import tarfile
import time
from pathlib import Path

import pytest

COLLECTOR = (
    Path(__file__).parents[1] / "tasks" / "Resources" / "Provisioning" / "Hive" / "collect_hive_install_diagnostics.sh"
)
BUNDLE_NAME = "log-bundle-20261222120000.tar.gz"


def make_bundle(path: Path) -> None:
    payload = b"bootstrap bootkube journal\n"
    with tarfile.open(path, "w:gz") as archive:
        member = tarfile.TarInfo("bootstrap/bootkube-journal.log")
        member.size = len(payload)
        archive.addfile(member, io.BytesIO(payload))


@pytest.fixture
def fake_oc(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> Path:
    bin_dir = tmp_path / "bin"
    state_dir = tmp_path / "state"
    bin_dir.mkdir()
    state_dir.mkdir()
    oc = bin_dir / "oc"
    oc.write_text(
        """#!/usr/bin/env bash
set -u
state_dir="${FAKE_OC_STATE_DIR:?}"
printf '%s\\n' "$*" >> "${state_dir}/calls.log"
if [[ "$1" == "get" ]]; then
    if [[ -f "${state_dir}/get_fails" ]]; then
        echo 'Unable to connect to the server' >&2
        exit 1
    fi
    printf 'hive-pod-0\\n'
    exit 0
fi
if [[ "$1" == "exec" ]]; then
    if [[ -f "${state_dir}/exec_forbidden" ]]; then
        echo 'Error from server (Forbidden): pods/exec is forbidden' >&2
        exit 1
    fi
    operation=""
    for arg in "$@"; do
        case "$arg" in
            *'for candidate in /output/log-bundle'*)
                operation="find"
                ;;
            *'cat -- "$1"'*)
                operation="cat"
                ;;
        esac
    done
    if [[ "$operation" == "find" ]]; then
        count=0
        [[ ! -f "${state_dir}/find_count" ]] || count="$(cat "${state_dir}/find_count")"
        count=$((count + 1))
        printf '%s' "$count" > "${state_dir}/find_count"
        threshold=0
        [[ ! -f "${state_dir}/bundle_threshold" ]] || threshold="$(cat "${state_dir}/bundle_threshold")"
        if (( count > threshold )); then
            printf '/output/%s\\n' "${FAKE_OC_BUNDLE_NAME}"
        fi
        exit 0
    fi
    if [[ "$operation" == "cat" ]]; then
        for remote_path in "$@"; do :; done
        case "$remote_path" in
            /output/log-bundle-*.tar.gz)
                [[ ! -f "${state_dir}/bundle_source" ]] || cat "${state_dir}/bundle_source"
                ;;
            /tmp/openshift-install-console.log)
                [[ ! -f "${state_dir}/console_source" ]] || cat "${state_dir}/console_source"
                ;;
            /output/.openshift_install.log)
                [[ ! -f "${state_dir}/installer_source" ]] || cat "${state_dir}/installer_source"
                ;;
            *)
                exit 1
                ;;
        esac
        exit $?
    fi
fi
exit 2
"""
    )
    oc.chmod(0o755)
    monkeypatch.setenv("PATH", f"{bin_dir}:{os.environ['PATH']}")
    monkeypatch.setenv("FAKE_OC_STATE_DIR", str(state_dir))
    monkeypatch.setenv("FAKE_OC_BUNDLE_NAME", BUNDLE_NAME)
    monkeypatch.setenv("HIVE_DIAGNOSTICS_POLL_INTERVAL", "0.01")
    return state_dir


def run_collector(output_dir: Path, timeout: int = 5) -> subprocess.CompletedProcess:
    return subprocess.run(
        [
            str(COLLECTOR),
            "caas-jenkins",
            "hive.openshift.io/cluster-deployment-name=sts-e2e-test,hive.openshift.io/job-type=provision",
            str(output_dir),
            "sts-e2e-test",
            str(timeout),
        ],
        capture_output=True,
        text=True,
        check=False,
        timeout=15,
    )


def test_collects_valid_bundle_and_auxiliary_logs(fake_oc: Path, tmp_path: Path) -> None:
    bundle_source = tmp_path / "source.tar.gz"
    make_bundle(bundle_source)
    (fake_oc / "bundle_source").write_bytes(bundle_source.read_bytes())
    (fake_oc / "console_source").write_text("installer console output\n")
    (fake_oc / "installer_source").write_text("openshift-install log\n")
    output_dir = tmp_path / "artifacts"

    result = run_collector(output_dir)

    assert result.returncode == 0, result.stdout + result.stderr
    bundle = output_dir / f"sts-e2e-test_{BUNDLE_NAME}"
    assert bundle.is_file()
    assert (output_dir / f"sts-e2e-test_{BUNDLE_NAME}.sha256").is_file()
    assert (output_dir / "sts-e2e-test_hive_installer_console.log").read_text() == "installer console output\n"
    assert (output_dir / "sts-e2e-test_openshift_install.log").read_text() == "openshift-install log\n"
    assert "Preserved Hive install log bundle" in result.stdout
    exec_calls = [line for line in (fake_oc / "calls.log").read_text().splitlines() if line.startswith("exec ")]
    assert exec_calls
    assert all("--container installer" in call for call in exec_calls)
    with tarfile.open(bundle, "r:gz") as archive:
        assert archive.extractfile("bootstrap/bootkube-journal.log").read() == b"bootstrap bootkube journal\n"
    assert not list(output_dir.glob("*.partial"))


def test_waits_for_late_bundle(fake_oc: Path, tmp_path: Path) -> None:
    bundle_source = tmp_path / "source.tar.gz"
    make_bundle(bundle_source)
    (fake_oc / "bundle_source").write_bytes(bundle_source.read_bytes())
    (fake_oc / "bundle_threshold").write_text("2")
    output_dir = tmp_path / "artifacts"

    result = run_collector(output_dir)

    assert result.returncode == 0, result.stdout + result.stderr
    assert int((fake_oc / "find_count").read_text()) >= 3
    assert (output_dir / f"sts-e2e-test_{BUNDLE_NAME}").is_file()


def test_invalid_bundle_is_kept_as_partial(fake_oc: Path, tmp_path: Path) -> None:
    (fake_oc / "bundle_source").write_bytes(b"not a gzip stream")
    output_dir = tmp_path / "artifacts"

    result = run_collector(output_dir, timeout=1)

    assert result.returncode == 1
    assert (output_dir / f"sts-e2e-test_{BUNDLE_NAME}.partial").read_bytes() == b"not a gzip stream"
    assert not (output_dir / f"sts-e2e-test_{BUNDLE_NAME}").exists()
    assert "incomplete or invalid bundle candidate" in result.stdout
    assert "Timed out waiting" in result.stdout


def test_exec_forbidden_is_best_effort(fake_oc: Path, tmp_path: Path) -> None:
    (fake_oc / "exec_forbidden").touch()
    output_dir = tmp_path / "artifacts"

    result = run_collector(output_dir, timeout=1)

    assert result.returncode == 1
    assert "Forbidden" in (output_dir / "sts-e2e-test_diagnostics_collector_errors.log").read_text()
    assert not list(output_dir.glob("*.tar.gz"))
    assert not list(output_dir.glob("*.partial"))


def test_process_can_be_terminated(fake_oc: Path, tmp_path: Path) -> None:
    output_dir = tmp_path / "artifacts"
    process = subprocess.Popen(
        [
            str(COLLECTOR),
            "caas-jenkins",
            "hive.openshift.io/cluster-deployment-name=sts-e2e-test,hive.openshift.io/job-type=provision",
            str(output_dir),
            "sts-e2e-test",
            "60",
        ],
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )
    time.sleep(0.2)

    process.terminate()
    output, _ = process.communicate(timeout=5)

    assert process.returncode == 0
    assert "Starting Hive diagnostics collector" in output
    assert "Hive diagnostics collector stopped" in output
    assert not list(output_dir.glob("*.partial"))


def test_sha256_contains_basename_only(fake_oc: Path, tmp_path: Path) -> None:
    bundle_source = tmp_path / "source.tar.gz"
    make_bundle(bundle_source)
    (fake_oc / "bundle_source").write_bytes(bundle_source.read_bytes())
    output_dir = tmp_path / "artifacts"

    result = run_collector(output_dir)

    assert result.returncode == 0, result.stdout + result.stderr
    sha_file = output_dir / f"sts-e2e-test_{BUNDLE_NAME}.sha256"
    assert sha_file.is_file()
    content = sha_file.read_text().strip()
    # Must be "<hash>  <basename>" not absolute path
    assert f"  sts-e2e-test_{BUNDLE_NAME}" in content
    assert "/" not in content.split()[-1] or content.split()[-1] == f"sts-e2e-test_{BUNDLE_NAME}"
    # Verify sha256sum -c works from output_dir
    check = subprocess.run(
        ["sha256sum", "-c", str(sha_file)], cwd=str(output_dir), capture_output=True, text=True, check=False
    )
    assert check.returncode == 0, check.stdout + check.stderr
