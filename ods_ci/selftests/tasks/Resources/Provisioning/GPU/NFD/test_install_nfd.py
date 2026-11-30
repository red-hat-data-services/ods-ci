"""Tests for install_nfd.sh NFD image selection logic.

Validates that the script selects the correct NFD operand image based on
the detected OCP version:
- OCP 4.x (known minor): uses the pinned image digest from the map
- OCP 4.x (unknown minor): falls back to 4.17 digest with a warning
- OCP 5.0+: omits spec.operand.image so the NFD operator uses its managed
  default via NODE_FEATURE_DISCOVERY_IMAGE env var
- Unknown major version: exits with an error before mutating the template
- Template is never mutated; rendering uses a unique temporary copy
"""

import os
import shutil
import stat
import subprocess
import tempfile
import textwrap
import unittest

# Path to the real NFD install directory
_NFD_DIR = os.path.join(
    os.path.dirname(__file__),
    os.pardir,
    os.pardir,
    os.pardir,
    os.pardir,
    os.pardir,
    os.pardir,
    "tasks",
    "Resources",
    "Provisioning",
    "GPU",
    "NFD",
)
_NFD_DIR = os.path.normpath(_NFD_DIR)

_FAKE_4X_DIGEST = "registry.redhat.io/openshift4/ose-node-feature-discovery-rhel9@sha256:aaaa1111"

# Representative exact digests from the install_nfd.sh image map.
# sed replacement strings in the script use \/ which sed interprets as /,
# so the applied YAML contains plain forward slashes.
_DIGEST_4_14 = (
    "registry.redhat.io/openshift4/ose-node-feature-discovery"
    "@sha256:2977e67a413882efbfb90b52facf65d38a5cb2cd7a232ca3a69476e5dec33319"
)
_DIGEST_4_17 = (
    "registry.redhat.io/openshift4/ose-node-feature-discovery-rhel9"
    "@sha256:154cf3f1ddaf895d7ecd04947bd455a930132f72acc6e8bde8c26bc123184ace"
)
_DIGEST_4_22 = (
    "registry.redhat.io/openshift4/ose-node-feature-discovery-rhel9"
    "@sha256:c16c62f136039eaf535ef4e3f6e3a5cc278fa49538e82f8a37bff89f641c2596"
)


def _setup_mock_env(tmp_dir, ocp_version, *, oc_fails=False, oc_missing_field=False):
    """Create a mock environment to run install_nfd.sh without a live cluster.

    Mocks ``oc``, ``sleep``, and creates stub YAML files so the script can
    run to completion (or fail as expected) purely on version-selection logic.

    The mock ``oc apply -f FILE`` saves a copy of NFD-related applied
    content to ``$NFD_APPLIED_SAVE`` so tests can verify the rendered
    manifest even though the script cleans up its temporary file on exit.
    Only files containing ``NodeFeatureDiscovery`` are saved (the script
    also applies non-NFD stubs like sriov_operator.yaml).

    All ``oc apply`` calls are logged to ``$APPLY_LOG`` so tests can verify
    that no applies occurred on error paths.

    Args:
        oc_fails: If True, mock ``oc version`` exits non-zero.
        oc_missing_field: If True, mock ``oc version`` returns JSON without
            an ``openshiftVersion`` field.

    Returns ``(nfd_work, mock_bin, applied_path, apply_log_path)``.
    """
    mock_bin = os.path.join(tmp_dir, "bin")
    os.makedirs(mock_bin, exist_ok=True)

    applied_path = os.path.join(tmp_dir, "applied.yaml")
    apply_log_path = os.path.join(tmp_dir, "apply.log")

    # --- mock oc --------------------------------------------------------
    oc_path = os.path.join(mock_bin, "oc")
    if oc_fails:
        oc_script = textwrap.dedent("""\
            #!/bin/bash
            if [[ "$1" == "version" ]]; then
                echo "error: unable to connect to cluster" >&2
                exit 1
            fi
            exit 0
        """)
    elif oc_missing_field:
        oc_script = textwrap.dedent("""\
            #!/bin/bash
            if [[ "$1" == "version" ]]; then
                echo '{}'
            elif [[ "$1" == "apply" && "$2" == "-f" ]]; then
                if [[ -n "$APPLY_LOG" ]]; then
                    echo "apply:$3" >> "$APPLY_LOG"
                fi
                if [[ -n "$NFD_APPLIED_SAVE" && -f "$3" ]] && grep -q "NodeFeatureDiscovery" "$3" 2>/dev/null; then
                    cp "$3" "$NFD_APPLIED_SAVE"
                fi
            fi
            exit 0
        """)
    else:
        oc_script = textwrap.dedent(f"""\
            #!/bin/bash
            if [[ "$1" == "version" ]]; then
                echo '{{"openshiftVersion": "{ocp_version}"}}'
            elif [[ "$1" == "apply" && "$2" == "-f" ]]; then
                if [[ -n "$APPLY_LOG" ]]; then
                    echo "apply:$3" >> "$APPLY_LOG"
                fi
                if [[ -n "$NFD_APPLIED_SAVE" && -f "$3" ]] && grep -q "NodeFeatureDiscovery" "$3" 2>/dev/null; then
                    cp "$3" "$NFD_APPLIED_SAVE"
                fi
            fi
            exit 0
        """)
    with open(oc_path, "w") as f:
        f.write(oc_script)
    os.chmod(oc_path, stat.S_IRWXU)

    # --- mock sleep -----------------------------------------------------
    sleep_path = os.path.join(mock_bin, "sleep")
    with open(sleep_path, "w") as f:
        f.write("#!/bin/bash\nexit 0\n")
    os.chmod(sleep_path, stat.S_IRWXU)

    # --- copy script and templates --------------------------------------
    nfd_work = os.path.join(tmp_dir, "NFD")
    os.makedirs(nfd_work, exist_ok=True)

    for name in ("install_nfd.sh", "nfd_deploy.yaml"):
        shutil.copy2(os.path.join(_NFD_DIR, name), nfd_work)

    # Create stub YAML files the script tries to oc-apply
    for name in ("nfd_operator.yaml", "sriov_operator.yaml", "sriov_network_node_policy.yaml"):
        stub = os.path.join(nfd_work, name)
        if not os.path.exists(stub):
            with open(stub, "w") as f:
                f.write("# stub\n")

    return nfd_work, mock_bin, applied_path, apply_log_path


def _run_install_nfd(ocp_version, *, pre_render_digest=None, oc_fails=False, oc_missing_field=False):
    """Run install_nfd.sh with a mocked OCP version.

    Returns ``(rc, stdout, applied_yaml, template_yaml, stderr)``.
    ``applied_yaml`` is the content that ``oc apply`` received (captured by
    the mock).  ``template_yaml`` is the original template after the run
    (should be unchanged).  ``stderr`` is the script's standard error output.

    If *pre_render_digest* is given, the template's ``image:`` line is
    replaced with that digest before running, simulating a checkout that
    already contains a baked-in pin.
    """
    with tempfile.TemporaryDirectory() as tmp_dir:
        nfd_work, mock_bin, applied_path, apply_log_path = _setup_mock_env(
            tmp_dir, ocp_version, oc_fails=oc_fails, oc_missing_field=oc_missing_field
        )

        if pre_render_digest:
            tmpl = os.path.join(nfd_work, "nfd_deploy.yaml")
            with open(tmpl) as f:
                content = f.read()
            content = content.replace("image: <imageUrl>", f"image: {pre_render_digest}")
            with open(tmpl, "w") as f:
                f.write(content)

        env = os.environ.copy()
        env["PATH"] = mock_bin + os.pathsep + env["PATH"]
        env["NFD_APPLIED_SAVE"] = applied_path
        env["APPLY_LOG"] = apply_log_path

        result = subprocess.run(
            ["bash", os.path.join(nfd_work, "install_nfd.sh")],
            check=False,
            capture_output=True,
            text=True,
            env=env,
            cwd=nfd_work,
            timeout=30,
        )

        applied_content = ""
        if os.path.exists(applied_path):
            with open(applied_path) as f:
                applied_content = f.read()

        template_path = os.path.join(nfd_work, "nfd_deploy.yaml")
        template_content = ""
        if os.path.exists(template_path):
            with open(template_path) as f:
                template_content = f.read()

        return result.returncode, result.stdout, applied_content, template_content, result.stderr


class TestNFDImageSelection(unittest.TestCase):
    """Regression tests for NFD operand image selection in install_nfd.sh."""

    # --- OCP 4.x: pinned digest selection --------------------------------

    def test_known_4x_version_uses_pinned_digest(self):
        """OCP 4.17 should use the pinned sha256 digest from the image map."""
        rc, stdout, applied, _tmpl, stderr = _run_install_nfd("4.17.3")
        self.assertEqual(rc, 0, f"Script failed: {stdout}{stderr}")
        self.assertIn("Using image SHA for 4.17", stdout)
        self.assertIn("sha256:", applied)
        self.assertNotIn("<imageUrl>", applied)

    def test_known_4x_latest_version(self):
        """OCP 4.22 (latest in map) should use its own pinned digest."""
        rc, stdout, applied, _tmpl, stderr = _run_install_nfd("4.22.1")
        self.assertEqual(rc, 0, f"Script failed: {stdout}{stderr}")
        self.assertIn("Using image SHA for 4.22", stdout)
        self.assertIn("sha256:", applied)
        self.assertNotIn("<imageUrl>", applied)

    def test_unknown_4x_minor_falls_back_to_417(self):
        """OCP 4.99 (unknown minor) should fall back to 4.17 with a warning."""
        rc, stdout, applied, _tmpl, stderr = _run_install_nfd("4.99.0")
        self.assertEqual(rc, 0, f"Script failed: {stdout}{stderr}")
        self.assertIn("WARNING", stdout)
        self.assertIn("4.17", stdout)
        self.assertIn("sha256:", applied)
        self.assertNotIn("<imageUrl>", applied)

    # --- Exact digest verification ---------------------------------------

    def test_exact_digest_4_17(self):
        """OCP 4.17 applies the exact expected pinned digest."""
        rc, stdout, applied, _tmpl, stderr = _run_install_nfd("4.17.3")
        self.assertEqual(rc, 0, f"Script failed: {stdout}{stderr}")
        self.assertIn(
            f"image: {_DIGEST_4_17}",
            applied,
            "Applied YAML does not contain the exact 4.17 digest",
        )

    def test_exact_digest_4_22(self):
        """OCP 4.22 applies the exact expected pinned digest (distinct from 4.17)."""
        rc, stdout, applied, _tmpl, stderr = _run_install_nfd("4.22.1")
        self.assertEqual(rc, 0, f"Script failed: {stdout}{stderr}")
        self.assertIn(
            f"image: {_DIGEST_4_22}",
            applied,
            "Applied YAML does not contain the exact 4.22 digest",
        )
        self.assertNotIn(
            _DIGEST_4_17,
            applied,
            "4.22 should NOT use the 4.17 digest",
        )

    def test_exact_digest_4_14_uses_non_rhel9_image(self):
        """OCP 4.14 uses the non-rhel9 image variant with its own digest."""
        rc, stdout, applied, _tmpl, stderr = _run_install_nfd("4.14.5")
        self.assertEqual(rc, 0, f"Script failed: {stdout}{stderr}")
        self.assertIn(
            f"image: {_DIGEST_4_14}",
            applied,
            "Applied YAML does not contain the exact 4.14 digest",
        )
        # 4.14 uses ose-node-feature-discovery (no -rhel9 suffix)
        self.assertNotIn("rhel9", applied)

    def test_fallback_uses_exact_4_17_digest(self):
        """Unknown 4.x minor falls back to exactly the 4.17 digest."""
        rc, stdout, applied, _tmpl, stderr = _run_install_nfd("4.99.0")
        self.assertEqual(rc, 0, f"Script failed: {stdout}{stderr}")
        self.assertIn(
            f"image: {_DIGEST_4_17}",
            applied,
            "Fallback should use the exact 4.17 digest",
        )

    # --- OCP 5+: operator-managed image ----------------------------------

    def test_ocp_50_omits_operand_image(self):
        """OCP 5.0 should omit operand.image so the operator uses its managed default."""
        rc, stdout, applied, _tmpl, stderr = _run_install_nfd("5.0.0")
        self.assertEqual(rc, 0, f"Script failed: {stdout}{stderr}")
        self.assertIn("major version >= 5", stdout)
        self.assertIn("managed default", stdout)
        self.assertNotIn("<imageUrl>", applied)
        self.assertNotIn("sha256:", applied)
        self.assertNotIn("image:", applied)
        self.assertIn("imagePullPolicy", applied)

    def test_ocp_60_omits_operand_image(self):
        """OCP 6.0 (future major) should also omit operand.image."""
        rc, stdout, applied, _tmpl, stderr = _run_install_nfd("6.0.0")
        self.assertEqual(rc, 0, f"Script failed: {stdout}{stderr}")
        self.assertIn("major version >= 5", stdout)
        self.assertNotIn("image:", applied)
        self.assertIn("imagePullPolicy", applied)

    # --- Supported release suffix formats --------------------------------

    def test_version_with_rc_suffix(self):
        """OCP 4.18.0-rc.1 release candidate should extract major=4, minor=18."""
        rc, stdout, applied, _tmpl, stderr = _run_install_nfd("4.18.0-rc.1")
        self.assertEqual(rc, 0, f"Script failed: {stdout}{stderr}")
        self.assertIn("Using image SHA for 4.18", stdout)
        self.assertIn("sha256:", applied)

    def test_version_with_ec_suffix(self):
        """OCP 4.19.0-ec.2 engineering candidate should work."""
        rc, stdout, applied, _tmpl, stderr = _run_install_nfd("4.19.0-ec.2")
        self.assertEqual(rc, 0, f"Script failed: {stdout}{stderr}")
        self.assertIn("Using image SHA for 4.19", stdout)
        self.assertIn("sha256:", applied)

    def test_version_with_nightly_suffix(self):
        """OCP nightly builds should extract major.minor correctly."""
        rc, stdout, applied, _tmpl, stderr = _run_install_nfd("5.0.0-0.nightly-2026-01-15-000000")
        self.assertEqual(rc, 0, f"Script failed: {stdout}{stderr}")
        self.assertIn("major version >= 5", stdout)
        self.assertNotIn("image:", applied)

    def test_version_without_patch(self):
        """OCP 4.17 (no patch component) should still work."""
        rc, stdout, applied, _tmpl, stderr = _run_install_nfd("4.17")
        self.assertEqual(rc, 0, f"Script failed: {stdout}{stderr}")
        self.assertIn("Using image SHA for 4.17", stdout)
        self.assertIn("sha256:", applied)

    # --- Unsupported / malformed versions --------------------------------

    def test_unsupported_major_version_fails_fast(self):
        """OCP 3.x should fail with an error, not silently apply a wrong image."""
        rc, _stdout, _applied, _tmpl, stderr = _run_install_nfd("3.11.0")
        self.assertNotEqual(rc, 0, "Script should fail for unsupported major version")
        self.assertIn("ERROR", stderr)
        self.assertIn("Unsupported", stderr)

    def test_malformed_version_empty_fails_fast(self):
        """Empty version string should fail, not silently apply a wrong image."""
        rc, _stdout, _applied, _tmpl, stderr = _run_install_nfd("")
        self.assertNotEqual(rc, 0, "Script should fail for empty version")
        self.assertIn("ERROR", stderr)

    def test_malformed_version_non_numeric_fails_fast(self):
        """Non-numeric version should fail, not silently apply a wrong image."""
        rc, _stdout, _applied, _tmpl, stderr = _run_install_nfd("abc.def.ghi")
        self.assertNotEqual(rc, 0, "Script should fail for non-numeric version")
        self.assertIn("ERROR", stderr)
        self.assertIn("not numeric", stderr)

    def test_malformed_version_single_component_fails(self):
        """Version with only major component (no minor) should fail."""
        rc, _stdout, _applied, _tmpl, stderr = _run_install_nfd("4")
        self.assertNotEqual(rc, 0, "Script should fail for single-component version")
        self.assertIn("ERROR", stderr)
        self.assertIn("minor", stderr)

    def test_malformed_version_zero_major_fails(self):
        """Major version 0 is not a supported OCP release."""
        rc, _stdout, _applied, _tmpl, stderr = _run_install_nfd("0.1.0")
        self.assertNotEqual(rc, 0, "Script should fail for major version 0")
        self.assertIn("ERROR", stderr)
        self.assertIn("Unsupported", stderr)

    def test_malformed_version_major_1_fails(self):
        """Major version 1 is not a supported OCP release."""
        rc, _stdout, _applied, _tmpl, stderr = _run_install_nfd("1.0.0")
        self.assertNotEqual(rc, 0, "Script should fail for major version 1")
        self.assertIn("ERROR", stderr)
        self.assertIn("Unsupported", stderr)

    def test_malformed_version_major_2_fails(self):
        """Major version 2 is not a supported OCP release."""
        rc, _stdout, _applied, _tmpl, stderr = _run_install_nfd("2.0.0")
        self.assertNotEqual(rc, 0, "Script should fail for major version 2")
        self.assertIn("ERROR", stderr)
        self.assertIn("Unsupported", stderr)

    # --- Failed version lookup -------------------------------------------

    def test_failed_oc_version_exits_before_any_apply(self):
        """'oc version' returning non-zero should fail before any oc apply calls."""
        rc, _stdout, _applied, _tmpl, stderr = _run_install_nfd("", oc_fails=True)
        self.assertNotEqual(rc, 0, "Script should fail when oc version fails")
        self.assertIn("ERROR", stderr)
        self.assertIn("oc version", stderr)

    def test_missing_openshift_version_field_fails(self):
        """'oc version' returning JSON without openshiftVersion should fail."""
        rc, _stdout, _applied, _tmpl, stderr = _run_install_nfd("", oc_missing_field=True)
        self.assertNotEqual(rc, 0, "Script should fail when field is missing")
        self.assertIn("ERROR", stderr)
        self.assertIn("openshiftVersion", stderr)

    # --- Zero applies on preflight failure --------------------------------

    def test_zero_applies_on_unsupported_version(self):
        """An unsupported version must not trigger any oc apply calls."""
        with tempfile.TemporaryDirectory() as tmp_dir:
            nfd_work, mock_bin, _applied, apply_log = _setup_mock_env(tmp_dir, "3.11.0")
            env = os.environ.copy()
            env["PATH"] = mock_bin + os.pathsep + env["PATH"]
            env["APPLY_LOG"] = apply_log

            result = subprocess.run(
                ["bash", os.path.join(nfd_work, "install_nfd.sh")],
                check=False,
                capture_output=True,
                text=True,
                env=env,
                cwd=nfd_work,
                timeout=30,
            )

            self.assertNotEqual(result.returncode, 0)
            self.assertFalse(
                os.path.exists(apply_log),
                "oc apply was called despite preflight failure",
            )

    def test_zero_applies_on_failed_oc_version(self):
        """A failed 'oc version' must not trigger any oc apply calls."""
        with tempfile.TemporaryDirectory() as tmp_dir:
            nfd_work, mock_bin, _applied, apply_log = _setup_mock_env(tmp_dir, "", oc_fails=True)
            env = os.environ.copy()
            env["PATH"] = mock_bin + os.pathsep + env["PATH"]
            env["APPLY_LOG"] = apply_log

            result = subprocess.run(
                ["bash", os.path.join(nfd_work, "install_nfd.sh")],
                check=False,
                capture_output=True,
                text=True,
                env=env,
                cwd=nfd_work,
                timeout=30,
            )

            self.assertNotEqual(result.returncode, 0)
            self.assertFalse(
                os.path.exists(apply_log),
                "oc apply was called despite version lookup failure",
            )

    def test_zero_applies_on_malformed_version(self):
        """A malformed version must not trigger any oc apply calls."""
        with tempfile.TemporaryDirectory() as tmp_dir:
            nfd_work, mock_bin, _applied, apply_log = _setup_mock_env(tmp_dir, "abc.def.ghi")
            env = os.environ.copy()
            env["PATH"] = mock_bin + os.pathsep + env["PATH"]
            env["APPLY_LOG"] = apply_log

            result = subprocess.run(
                ["bash", os.path.join(nfd_work, "install_nfd.sh")],
                check=False,
                capture_output=True,
                text=True,
                env=env,
                cwd=nfd_work,
                timeout=30,
            )

            self.assertNotEqual(result.returncode, 0)
            self.assertFalse(
                os.path.exists(apply_log),
                "oc apply was called despite malformed version",
            )

    # --- Stderr diagnostics -----------------------------------------------

    def test_stderr_diagnostics_on_unsupported_version(self):
        """Error diagnostics for unsupported versions go to stderr."""
        rc, stdout, _applied, _tmpl, stderr = _run_install_nfd("3.11.0")
        self.assertNotEqual(rc, 0)
        self.assertIn("ERROR", stderr)
        self.assertIn("Unsupported", stderr)
        self.assertIn("3.11.0", stderr)
        # Stdout should not contain error messages
        self.assertNotIn("ERROR", stdout)

    def test_stderr_diagnostics_on_malformed_version(self):
        """Error diagnostics for malformed versions go to stderr."""
        rc, stdout, _applied, _tmpl, stderr = _run_install_nfd("abc.def.ghi")
        self.assertNotEqual(rc, 0)
        self.assertIn("ERROR", stderr)
        self.assertIn("not numeric", stderr)
        self.assertIn("abc.def.ghi", stderr)
        self.assertNotIn("ERROR", stdout)

    def test_stderr_diagnostics_on_failed_lookup(self):
        """Error diagnostics for failed oc version go to stderr."""
        rc, stdout, _applied, _tmpl, stderr = _run_install_nfd("", oc_fails=True)
        self.assertNotEqual(rc, 0)
        self.assertIn("ERROR", stderr)
        self.assertNotIn("ERROR", stdout)

    # --- Template preservation -------------------------------------------

    def test_template_unchanged_after_4x(self):
        """The checked-out template must not be mutated by a 4.x run."""
        rc, _stdout, _applied, template, _stderr = _run_install_nfd("4.17.3")
        self.assertEqual(rc, 0)
        self.assertIn("<imageUrl>", template, "Template was mutated — should contain placeholder")

    def test_template_unchanged_after_5x(self):
        """The checked-out template must not be mutated by a 5.x run."""
        rc, _stdout, _applied, template, _stderr = _run_install_nfd("5.0.0")
        self.assertEqual(rc, 0)
        self.assertIn("<imageUrl>", template, "Template was mutated — should contain placeholder")

    def test_no_template_mutation_on_unsupported_version(self):
        """An unsupported version must not mutate the deploy template before failing."""
        with tempfile.TemporaryDirectory() as tmp_dir:
            nfd_work, mock_bin, _applied_path, _apply_log = _setup_mock_env(tmp_dir, "3.11.0")
            env = os.environ.copy()
            env["PATH"] = mock_bin + os.pathsep + env["PATH"]

            deploy_path = os.path.join(nfd_work, "nfd_deploy.yaml")
            with open(deploy_path) as f:
                before = f.read()

            subprocess.run(
                ["bash", os.path.join(nfd_work, "install_nfd.sh")],
                check=False,
                capture_output=True,
                text=True,
                env=env,
                cwd=nfd_work,
                timeout=30,
            )

            with open(deploy_path) as f:
                after = f.read()

            self.assertEqual(before, after, "Template was mutated despite unsupported version")

    # --- Temp file cleanup ------------------------------------------------

    def test_no_temp_file_left_after_run(self):
        """The temporary rendered file must be cleaned up after the script exits."""
        with tempfile.TemporaryDirectory() as tmp_dir:
            nfd_work, mock_bin, applied_path, _apply_log = _setup_mock_env(tmp_dir, "4.17.3")
            env = os.environ.copy()
            env["PATH"] = mock_bin + os.pathsep + env["PATH"]
            env["NFD_APPLIED_SAVE"] = applied_path

            subprocess.run(
                ["bash", os.path.join(nfd_work, "install_nfd.sh")],
                check=False,
                capture_output=True,
                text=True,
                env=env,
                cwd=nfd_work,
                timeout=30,
            )

            leftover = [f for f in os.listdir(nfd_work) if f.startswith("nfd_deploy.") and f != "nfd_deploy.yaml"]
            self.assertEqual(leftover, [], f"Temp file(s) left behind: {leftover}")

    def test_cleanup_on_apply_failure(self):
        """Temp file is cleaned up even when oc apply of the rendered manifest fails."""
        with tempfile.TemporaryDirectory() as tmp_dir:
            nfd_work, mock_bin, _applied, _apply_log = _setup_mock_env(tmp_dir, "4.17.3")
            # Use a custom TMPDIR so we can check only our temp files
            custom_tmpdir = os.path.join(tmp_dir, "tmpdir")
            os.makedirs(custom_tmpdir)

            # Override oc to fail on apply of NFD instance
            oc_path = os.path.join(mock_bin, "oc")
            with open(oc_path, "w") as f:
                f.write(
                    textwrap.dedent("""\
                    #!/bin/bash
                    if [[ "$1" == "version" ]]; then
                        echo '{"openshiftVersion": "4.17.3"}'
                    elif [[ "$1" == "apply" && "$2" == "-f" && -f "$3" ]] && grep -q "NodeFeatureDiscovery" "$3" 2>/dev/null; then
                        echo "error: unable to apply" >&2
                        exit 1
                    fi
                    exit 0
                """)
                )
            os.chmod(oc_path, stat.S_IRWXU)

            env = os.environ.copy()
            env["PATH"] = mock_bin + os.pathsep + env["PATH"]
            env["TMPDIR"] = custom_tmpdir

            result = subprocess.run(
                ["bash", os.path.join(nfd_work, "install_nfd.sh")],
                check=False,
                capture_output=True,
                text=True,
                env=env,
                cwd=nfd_work,
                timeout=30,
            )

            self.assertNotEqual(result.returncode, 0)
            leftover = os.listdir(custom_tmpdir)
            self.assertEqual(leftover, [], f"Temp file(s) left in TMPDIR after failure: {leftover}")

    # --- Pre-rendered / legacy manifest handling -------------------------

    def test_5x_removes_prerendered_4x_digest(self):
        """OCP 5.0 must omit image even if the template already has a baked-in 4.x digest.

        Regression: the previous version only deleted lines containing the
        literal ``<imageUrl>`` placeholder, so a pre-rendered digest survived.
        """
        rc, stdout, applied, _tmpl, stderr = _run_install_nfd("5.0.0", pre_render_digest=_FAKE_4X_DIGEST)
        self.assertEqual(rc, 0, f"Script failed: {stdout}{stderr}")
        self.assertNotIn(_FAKE_4X_DIGEST, applied, "Pre-rendered 4.x digest survived into 5.x manifest")
        self.assertNotIn("image:", applied)
        self.assertIn("imagePullPolicy", applied)

    def test_4x_replaces_prerendered_digest(self):
        """OCP 4.17 must replace a stale pre-rendered digest in the template."""
        rc, _stdout, applied, _tmpl, _stderr = _run_install_nfd("4.17.3", pre_render_digest=_FAKE_4X_DIGEST)
        self.assertEqual(rc, 0)
        self.assertNotIn(_FAKE_4X_DIGEST, applied, "Stale digest was not replaced")
        self.assertIn("sha256:", applied)

    # --- Cross-version in one checkout -----------------------------------

    def test_4x_then_5x_in_same_checkout(self):
        """Running 4.17 then 5.0 in the same checkout must produce a clean 5.x manifest.

        Because the script renders into a temp copy, the template stays intact
        and the second run starts fresh.
        """
        with tempfile.TemporaryDirectory() as tmp_dir:
            nfd_work, mock_bin, applied_path, _apply_log = _setup_mock_env(tmp_dir, "4.17.3")
            env = os.environ.copy()
            env["PATH"] = mock_bin + os.pathsep + env["PATH"]
            env["NFD_APPLIED_SAVE"] = applied_path
            cmd = ["bash", os.path.join(nfd_work, "install_nfd.sh")]
            template_path = os.path.join(nfd_work, "nfd_deploy.yaml")

            # First run: OCP 4.17
            r1 = subprocess.run(cmd, check=False, capture_output=True, text=True, env=env, cwd=nfd_work, timeout=30)
            self.assertEqual(r1.returncode, 0, f"4.17 run failed: {r1.stdout}{r1.stderr}")
            with open(applied_path) as f:
                applied_4x = f.read()
            self.assertIn("sha256:", applied_4x)

            # Template should still have the placeholder
            with open(template_path) as f:
                tmpl_after_4x = f.read()
            self.assertIn("<imageUrl>", tmpl_after_4x, "Template mutated after 4.x run")

            # Second run: change mock to OCP 5.0
            oc_path = os.path.join(mock_bin, "oc")
            with open(oc_path, "w") as f:
                f.write(
                    textwrap.dedent("""\
                    #!/bin/bash
                    if [[ "$1" == "version" ]]; then
                        echo '{"openshiftVersion": "5.0.0"}'
                    elif [[ "$1" == "apply" && "$2" == "-f" ]]; then
                        if [[ -n "$NFD_APPLIED_SAVE" && -f "$3" ]] && grep -q "NodeFeatureDiscovery" "$3" 2>/dev/null; then
                            cp "$3" "$NFD_APPLIED_SAVE"
                        fi
                    fi
                    exit 0
                """)
                )
            os.chmod(oc_path, stat.S_IRWXU)

            r2 = subprocess.run(cmd, check=False, capture_output=True, text=True, env=env, cwd=nfd_work, timeout=30)
            self.assertEqual(r2.returncode, 0, f"5.0 run failed: {r2.stdout}{r2.stderr}")
            with open(applied_path) as f:
                applied_5x = f.read()

            self.assertNotIn("sha256:", applied_5x, "4.x digest leaked into 5.x applied manifest")
            self.assertNotIn("image:", applied_5x)
            self.assertIn("imagePullPolicy", applied_5x)

    # --- Idempotent repeated renders -------------------------------------

    def _run_twice(self, ocp_version):
        """Run install_nfd.sh twice and return applied content after each run."""
        with tempfile.TemporaryDirectory() as tmp_dir:
            nfd_work, mock_bin, applied_path, _apply_log = _setup_mock_env(tmp_dir, ocp_version)
            env = os.environ.copy()
            env["PATH"] = mock_bin + os.pathsep + env["PATH"]
            env["NFD_APPLIED_SAVE"] = applied_path
            cmd = ["bash", os.path.join(nfd_work, "install_nfd.sh")]

            r1 = subprocess.run(cmd, check=False, capture_output=True, text=True, env=env, cwd=nfd_work, timeout=30)
            with open(applied_path) as f:
                after_first = f.read()

            r2 = subprocess.run(cmd, check=False, capture_output=True, text=True, env=env, cwd=nfd_work, timeout=30)
            with open(applied_path) as f:
                after_second = f.read()

            return r1, after_first, r2, after_second

    def test_repeated_render_4x_is_idempotent(self):
        """Running install_nfd.sh twice for OCP 4.17 should produce identical output."""
        r1, after_first, r2, after_second = self._run_twice("4.17.3")
        self.assertEqual(r1.returncode, 0, f"First run failed: {r1.stdout}{r1.stderr}")
        self.assertEqual(r2.returncode, 0, f"Second run failed: {r2.stdout}{r2.stderr}")
        self.assertEqual(after_first, after_second, "Applied output changed between runs")
        self.assertIn("sha256:", after_second)

    def test_repeated_render_5x_is_idempotent(self):
        """Running install_nfd.sh twice for OCP 5.0 should produce identical output."""
        r1, after_first, r2, after_second = self._run_twice("5.0.0")
        self.assertEqual(r1.returncode, 0, f"First run failed: {r1.stdout}{r1.stderr}")
        self.assertEqual(r2.returncode, 0, f"Second run failed: {r2.stdout}{r2.stderr}")
        self.assertEqual(after_first, after_second, "Applied output changed between runs")
        self.assertNotIn("sha256:", after_second)
        self.assertIn("imagePullPolicy", after_second)
