#!/bin/bash

REPO_DIR=$(dirname "$(realpath "$0")")

set -a
. "$REPO_DIR/config.env"
set +a

## Installs the Python packages in requirements.txt and the R packages in
## r-packages.csv into the package directory.
## Temporary home and /tmp for the install, isolated from the host's.
WORK_DIR=$(mktemp -d "$APP_DIR/install-tmp.XXXXXX")
trap 'rm -rf "$WORK_DIR"' EXIT

apptainer exec --containall --cleanenv --workdir "$WORK_DIR" \
  -B "$APP_DIR/packages:/opt/app" \
  -B "$REPO_DIR:/opt/repo:ro" \
  "$APP_DIR/container.sif" bash <<'END'
[ -x /opt/app/venv/bin/python ] || python3 -m venv /opt/app/venv
/opt/app/venv/bin/pip install -r /opt/repo/requirements.txt

mkdir -p /opt/app/R
Rscript /opt/repo/install-r-packages.r /opt/repo/r-packages.csv
END
