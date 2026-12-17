#!/bin/bash

REPO_DIR=$(dirname "$(realpath "$0")")

set -a
. "$REPO_DIR/config.env"
set +a

if [ ! -s "$TOKEN_FILE" ]; then
    echo "No token found in '$TOKEN_FILE'. Run save-token.sh first."
    exit 1
fi

## refuse to share the home or root directory, which would expose the token
check_dir() {
    if [ "$1" = "$(realpath "$HOME")" ] || [ "$1" = "/" ]; then
        echo "Refusing to give Claude access to '$1'. Use a subdirectory."
        exit 1
    fi
}

WD=$(realpath "$(pwd)")
check_dir "$WD"

BINDS=(-B "$WD:$WD")
for ARG in "$@"; do
    if ABS_PATH=$(realpath "$ARG" 2>/dev/null); then
        check_dir "$ABS_PATH"
        BINDS+=(-B "$ABS_PATH:$ABS_PATH")
    else
        echo "Warning: could not resolve '$ARG'"
    fi
done

## use the host's git identity inside the container
GIT_NAME=$(git config --global user.name 2>/dev/null)
GIT_EMAIL=$(git config --global user.email 2>/dev/null)
if [ -n "$GIT_NAME" ]; then
    export APPTAINERENV_GIT_AUTHOR_NAME="$GIT_NAME" APPTAINERENV_GIT_COMMITTER_NAME="$GIT_NAME"
fi
if [ -n "$GIT_EMAIL" ]; then
    export APPTAINERENV_GIT_AUTHOR_EMAIL="$GIT_EMAIL" APPTAINERENV_GIT_COMMITTER_EMAIL="$GIT_EMAIL"
fi

## on-disk /tmp for the container (the default is a small in-memory one)
mkdir -p "$APP_DIR/tmp"

APPTAINERENV_CLAUDE_CODE_OAUTH_TOKEN=$(cat "$TOKEN_FILE") \
apptainer exec --containall --cleanenv --workdir "$APP_DIR/tmp" \
  --home "$APP_DIR/home:/home/$NAME" \
  --cwd "$WD" -B "$APP_DIR/packages:/opt/app" "${BINDS[@]}" \
  "$APP_DIR/container.sif" bash -i
