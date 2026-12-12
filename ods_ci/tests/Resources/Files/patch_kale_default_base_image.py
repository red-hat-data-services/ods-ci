#!/usr/bin/env python3
"""Set the Kale extension's defaultBaseImage setting to a given image reference.

The Data Science workbench images ship a JupyterLab user-settings file
(.jupyter/lab/user-settings/jupyterlab-kubeflow-kale/kale-settings.jupyterlab-settings)
with "defaultBaseImage": "ubi9/python-312". That setting has precedence over the
KALE_DEFAULT_BASE_IMAGE environment variable, so every pipeline step compiled by
Kale runs that image - unresolvable on a disconnected cluster. This helper
rewrites the setting in place, preserving the rest of the file.

Usage:
    patch_kale_default_base_image.py SETTINGS_FILE IMAGE_REFERENCE

The settings file is created with a minimal override if it does not exist yet
(a fresh workbench has no user-settings file; JupyterLab merges this override
with the system defaults).
"""

import json
import os
import sys


def main() -> int:
    if len(sys.argv) != 3:
        sys.stderr.write(__doc__)
        return 1
    settings_file, image_reference = sys.argv[1], sys.argv[2]

    def write_minimal_override(reason: str) -> None:
        os.makedirs(os.path.dirname(settings_file), exist_ok=True)
        override = {"defaultBaseImage": image_reference}
        with open(settings_file, 'w') as f:
            json.dump(override, f, indent=4)
            f.write('\n')
        print(f'{reason}; wrote minimal override: defaultBaseImage={image_reference}')

    if not os.path.exists(settings_file):
        write_minimal_override(f'created {settings_file}')
        return 0

    with open(settings_file) as f:
        content = f.read()

    lines = content.splitlines()
    out = []
    replaced = False
    for line in lines:
        if 'defaultBaseImage' in line and '"' in line:
            lead = line[: line.index('"')]
            out.append(f'{lead}"defaultBaseImage": "{image_reference}",')
            replaced = True
        else:
            out.append(line)
    if not replaced:
        write_minimal_override(f'defaultBaseImage line not found in {settings_file}')
        return 0

    with open(settings_file, 'w') as f:
        f.write('\n'.join(out) + '\n')
    print(f'patched {settings_file}: defaultBaseImage={image_reference}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
