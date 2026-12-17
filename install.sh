#!/bin/bash

EXT_BASE=\$(dirname \$(realpath \$0))

set -a
. $EXT_BASE/config.env
set +a

mkdir -p $CONFIG_DIR

cd $EXT_BASE; apptainer build container.sif container.def


