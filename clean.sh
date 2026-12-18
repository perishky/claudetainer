#!/bin/bash

## Delete the home and /tmp directories of projects that no longer exist.

REPO_DIR=$(dirname "$(realpath "$0")")

set -a
. "$REPO_DIR/config.env"
set +a

STALE=()
for DIR in "$APP_DIR"/projects/*/; do
    [ -d "$DIR" ] || continue
    DIR=${DIR%/}
    PROJECT=$(head -n 1 "$DIR/path" 2>/dev/null)
    if [ -z "$PROJECT" ] || [ ! -d "$PROJECT" ]; then
        STALE+=("$DIR")
        printf '%8s  %s  (was %s)\n' "$(du -sh "$DIR" 2>/dev/null | cut -f1)" "$DIR" "${PROJECT:-unknown}"
    fi
done

if [ ${#STALE[@]} -eq 0 ]; then
    echo "No stale project directories."
    exit 0
fi

read -r -p "Delete these ${#STALE[@]} directories? [y/N] " ANSWER
if [ "$ANSWER" = "y" ] || [ "$ANSWER" = "Y" ]; then
    for DIR in "${STALE[@]}"; do
        ## some tools leave read-only files, which would stop rm
        chmod -R u+w "$DIR" 2>/dev/null
        rm -rf -- "$DIR" && echo "Deleted $DIR"
    done
else
    echo "Nothing deleted."
fi
