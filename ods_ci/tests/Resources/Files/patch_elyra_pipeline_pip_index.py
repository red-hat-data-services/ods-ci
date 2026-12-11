#!/usr/bin/env python3
"""Rewrite the PIP_* default env vars of an Elyra .pipeline file to use a private pip mirror.

The "disconnected/run-pipelines-on-data-science-pipelines" sample in
ods-ci-notebooks-main ships pipeline-level defaults with PIP_INDEX_URL=pypi.org
and PIP_EXTRA_INDEX_URL=console.redhat.com. On an air-gapped cluster both are
unreachable: the notebooks' plain pip3 install cells burn pip's whole retry
budget and then fail silently, so the steps die importing packages the runtime
image does not ship (statsmodels, seaborn).

Elyra compiles pipeline_defaults.env_vars into every notebook step container
and pip honors the PIP_INDEX_URL / PIP_TRUSTED_HOST environment variables, so
pointing them at the cluster's pip mirror makes the existing pip cells work
unchanged.

Usage:
    patch_elyra_pipeline_pip_index.py PIPELINE_FILE PIP_INDEX_URL [PIP_TRUSTED_HOST]

All PIP_INDEX_URL / PIP_EXTRA_INDEX_URL / PIP_TRUSTED_HOST entries in every
pipeline's defaults are dropped and replaced. PIP_EXTRA_INDEX_URL is removed on
purpose: pip would still try to reach it and, like pypi.org, it is unreachable
on an air-gapped cluster.
"""

import json
import sys

PATCHED_VARS = ("PIP_INDEX_URL", "PIP_EXTRA_INDEX_URL", "PIP_TRUSTED_HOST")


def main() -> int:
    if len(sys.argv) < 3:
        sys.stderr.write(__doc__)
        return 1
    pipeline_file, pip_index_url = sys.argv[1], sys.argv[2]
    pip_trusted_host = sys.argv[3] if len(sys.argv) > 3 else ""

    with open(pipeline_file) as f:
        pipeline = json.load(f)

    for pipeline_entry in pipeline.get("pipelines", []):
        app_data = pipeline_entry.setdefault("app_data", {})
        properties = app_data.setdefault("properties", {})
        defaults = properties.setdefault("pipeline_defaults", {})
        env_vars = defaults.setdefault("env_vars", [])
        env_vars[:] = [v for v in env_vars if v.get("env_var") not in PATCHED_VARS]
        env_vars.append({"env_var": "PIP_INDEX_URL", "value": pip_index_url})
        if pip_trusted_host:
            env_vars.append({"env_var": "PIP_TRUSTED_HOST", "value": pip_trusted_host})

    with open(pipeline_file, "w") as f:
        json.dump(pipeline, f, indent=2)

    extra = f" PIP_TRUSTED_HOST={pip_trusted_host}" if pip_trusted_host else ""
    print(f"patched {pipeline_file}: PIP_INDEX_URL={pip_index_url}{extra}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
