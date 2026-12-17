#!/bin/bash

EXT_BASE=\$(dirname \$(realpath \$0))

set -a
. $EXT_BASE/config.env
set +a

apptainer exec -B $EXT_BASE:$BASE $EXT_BASE/container.sif bash <<'EOF'
mkdir -p \$PYTHON_DIR
pip3 install --target \$PYTHON_DIR -r requirements.txt

mkdir -p \$R_DIR
export R_LIBS_USER=\$R_DIR
Rscript install-r-packages.r
EOF
