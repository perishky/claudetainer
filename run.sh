#!/bin/bash

EXT_BASE=\$(dirname \$(realpath \$0))

set -a
. $EXT_BASE/config.env
set +a

WD=$(realpath $(pwd))

BINDS="-B $WD:$WD"
for ARG in "$@"; do
    ABS_PATH=$(realpath "$ARG" 2>/dev/null)
    if [ $? -eq 0 ]; then
	BINDS="${BINDS} -B ${ABS_PATH}:${ABS_PATH}"
    else
	echo "Warning: could not resolve '${ARG}'"
    fi
done

# run
APPTAINERENV_CLAUDE_CODE_OAUTH_TOKEN=$(cat "$TOKEN_FILE") \
apptainer exec --containall --cleanenv \
  --home $EXT_BASE/home:/home/$NAME \
  --cwd $WD -B $EXT_BASE:$BASE $BINDS \
  $EXT_BASE/container.sif claude
