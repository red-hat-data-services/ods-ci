from __future__ import annotations

import subprocess
import sys
import tempfile
from pathlib import Path

ODS_CI_DIR = Path(__file__).resolve().parents[2]
CLUSTER_RESOURCE = (ODS_CI_DIR / "tasks/Resources/RHODS_OLM/config/cluster.robot").as_posix()


def _run_validate_suite(cluster_type: str, install_type: str | None) -> tuple[int, str]:
    install_var = f"${{INSTALL_TYPE}}    {install_type}\n" if install_type is not None else ""
    suite_text = (
        "*** Settings ***\n"
        f"Resource    {CLUSTER_RESOURCE}\n\n"
        "*** Variables ***\n"
        f"{install_var}\n"
        "*** Test Cases ***\n"
        "Check RHOAI Install Type Validation\n"
        f"    Selected Cluster Type {cluster_type}\n"
        "    Validate RHOAI Install Type\n"
    )
    with tempfile.TemporaryDirectory() as tmpdir:
        tmp = Path(tmpdir)
        suite_file = tmp / "check_install_type.robot"
        suite_file.write_text(suite_text, encoding="utf-8")
        proc = subprocess.run(
            [
                sys.executable,
                "-m",
                "robot",
                "--outputdir",
                tmp.as_posix(),
                "--log",
                "NONE",
                "--report",
                "NONE",
                "--console",
                "none",
                suite_file.as_posix(),
            ],
            check=False,
            capture_output=True,
            text=True,
        )
        output_xml = (tmp / "output.xml").read_text(encoding="utf-8")
        return proc.returncode, output_xml


class TestOlmInstallTypeValidation:
    def test_managed_and_selfmanaged_ocp_accept_all_selfmanaged_rhoai_install_types(self):
        for cluster_type in ("selfmanaged", "managed"):
            for install_type in ("Cli", "OperatorHub", "Kustomize", "Helm", None):
                rc, output_xml = _run_validate_suite(cluster_type, install_type)
                assert (
                    rc == 0
                ), f"Expected success for cluster_type={cluster_type}, INSTALL_TYPE={install_type}: {output_xml}"

    def test_removed_addon_install_type_fails_on_both_cluster_types(self):
        for cluster_type in ("managed", "selfmanaged"):
            rc, output_xml = _run_validate_suite(cluster_type, "Addon")
            assert rc != 0
            assert "Unsupported INSTALL_TYPE" in output_xml
            assert "Addon" in output_xml

    def test_non_openshift_cluster_type_fails(self):
        rc, output_xml = _run_validate_suite("xKS", "Cli")
        assert rc != 0
        assert "Unsupported cluster_type" in output_xml
        assert "xKS" in output_xml

    def test_olm_tasks_and_during_upgrade_dryrun_accept_managed_ocp_cluster(self):
        test_vars = (ODS_CI_DIR / "test-variables.yml.example").as_posix()
        for suite, extra_vars in (
            ("tasks/Tasks/rhods_olm.robot", ["-v", "cluster_type:managed", "-v", "INSTALL_TYPE:Cli"]),
            (
                "tests/Tests/0200__rhoai_upgrade/0202__during_upgrade.robot",
                [
                    "-v",
                    "CLUSTER_TYPE:managed",
                    "-v",
                    "INSTALL_TYPE:Cli",
                    "-v",
                    "UPGRADE_TO_UPDATE_CHANNEL:stable",
                    "-v",
                    "UPGRADE_TO_VERSION:3.6.0",
                ],
            ),
        ):
            with tempfile.TemporaryDirectory() as tmpdir:
                proc = subprocess.run(
                    [
                        sys.executable,
                        "-m",
                        "robot",
                        "--dryrun",
                        "--outputdir",
                        tmpdir,
                        "-V",
                        test_vars,
                        *extra_vars,
                        suite,
                    ],
                    cwd=ODS_CI_DIR.as_posix(),
                    check=False,
                    capture_output=True,
                    text=True,
                )
                assert proc.returncode == 0, proc.stdout + proc.stderr
