#!/bin/bash 

REPO_DIR=$(dirname "$(realpath "$0")")

set -a
. "$REPO_DIR/config.env"
set +a

mkdir -p "$CONFIG_DIR" && chmod 700 "$CONFIG_DIR"
( umask 077; read -rs -p "Paste token: " T; printf '%s' "$T" > "$TOKEN_FILE"; unset T )


