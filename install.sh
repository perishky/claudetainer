#!/bin/bash

REPO_DIR=$(dirname "$(realpath "$0")")

set -a
. "$REPO_DIR/config.env"
set +a

mkdir -p "$CONFIG_DIR" "$APP_DIR/home" "$APP_DIR/packages"

cd "$REPO_DIR"
cp requirements.txt "$APP_DIR/packages"
cp install-r-packages.r "$APP_DIR/packages"
apptainer build --force "$APP_DIR/container.sif" container.def
