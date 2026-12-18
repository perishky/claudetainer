#!/bin/bash

REPO_DIR=$(dirname "$(realpath "$0")")

set -a
. "$REPO_DIR/config.env"
set +a

mkdir -p "$CONFIG_DIR" "$APP_DIR/home-template" "$APP_DIR/projects" "$APP_DIR/packages"

cd "$REPO_DIR"
apptainer build --force "$APP_DIR/container.sif" container.def
