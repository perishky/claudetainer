#!/bin/bash

REPO_DIR=$(dirname "$(realpath "$0")")

set -a
. "$REPO_DIR/config.env"
set +a

## usage: run.sh [--install] [dir ...]
## --install: a shell for installing packages by hand, with the package
## directory writable and Claude disabled (no token, no claude command)
INSTALL_MODE=0
DIRS=()
for ARG in "$@"; do
    case "$ARG" in
        --install) INSTALL_MODE=1 ;;
        -h|--help) echo "Usage: $0 [--install] [dir ...]"; exit 0 ;;
        -*) echo "Unknown option '$ARG'. Usage: $0 [--install] [dir ...]"; exit 1 ;;
        *) DIRS+=("$ARG") ;;
    esac
done

if [ "$INSTALL_MODE" = 0 ] && [ ! -s "$TOKEN_FILE" ]; then
    echo "No token found in '$TOKEN_FILE'. Run save-token.sh first."
    exit 1
fi

## Folders Claude must not get, nor any folder that contains them
## (e.g. /, /home, $HOME): the token, the container's own files, the home folder
PROTECT_TREE=("$HOME" "$CONFIG_DIR" "$APP_DIR")
## Folders Claude must not get, nor anything inside them: credentials,
## the token, the package and home directories it mounts read-only or
## shares between projects, and this repo (it holds the sandbox settings)
PROTECT_INSIDE=("$CONFIG_DIR" "$APP_DIR" "$REPO_DIR"
    "$HOME/.ssh" "$HOME/.gnupg" "$HOME/.aws" "$HOME/.azure" "$HOME/.kube"
    "$HOME/.docker" "$HOME/.config" "$HOME/.claude" "$HOME/.local/share")

## on WSL, also protect the Windows user profile under /mnt
if grep -qi microsoft /proc/version 2>/dev/null; then
    WIN_HOME=$(cd /mnt/c 2>/dev/null && cmd.exe /c 'echo %USERPROFILE%' </dev/null 2>/dev/null | tr -d '\r')
    WIN_HOME=$(wslpath -u "$WIN_HOME" 2>/dev/null)
    if [ -n "$WIN_HOME" ] && [ -d "$WIN_HOME" ]; then
        PROTECT_TREE+=("$WIN_HOME")
        PROTECT_INSIDE+=("$WIN_HOME/.ssh" "$WIN_HOME/.aws" "$WIN_HOME/AppData")
    else
        echo "Warning: could not find your Windows profile; it is not protected."
    fi
fi

## resolve to absolute paths without symlinks
for i in "${!PROTECT_TREE[@]}"; do PROTECT_TREE[$i]=$(realpath -m "${PROTECT_TREE[$i]}"); done
for i in "${!PROTECT_INSIDE[@]}"; do PROTECT_INSIDE[$i]=$(realpath -m "${PROTECT_INSIDE[$i]}"); done

## true if $1 is $2 or inside it
is_within() {
    [ "$2" = "/" ] || [ "$1" = "$2" ] || [[ "$1" == "$2"/* ]]
}

check_dir() {
    for P in "${PROTECT_TREE[@]}"; do
        if is_within "$P" "$1"; then
            echo "Refusing to give Claude access to '$1': it contains '$P'. Use a subdirectory."
            exit 1
        fi
    done
    for P in "${PROTECT_INSIDE[@]}"; do
        if is_within "$1" "$P"; then
            echo "Refusing to give Claude access to '$1': it is in protected folder '$P'."
            exit 1
        fi
    done
}

WD=$(realpath "$(pwd)")
check_dir "$WD"

BINDS=(-B "$WD:$WD")
for ARG in "${DIRS[@]}"; do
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

## Install mode: packages writable, Claude unavailable. The token is not
## passed in, the claude command is replaced by a stub, and the shell uses a
## fresh copy of the home template (not the project's home, which Claude
## could have changed, e.g. a .bashrc that runs while packages are writable).
if [ "$INSTALL_MODE" = 1 ]; then
    INSTALL_DIR=$(mktemp -d "$APP_DIR/install-tmp.XXXXXX")
    trap 'chmod -R u+w "$INSTALL_DIR" 2>/dev/null; rm -rf "$INSTALL_DIR"' EXIT
    mkdir -p "$APP_DIR/home-template" "$INSTALL_DIR/tmp"
    cp -a "$APP_DIR/home-template" "$INSTALL_DIR/home"
    printf '#!/bin/sh\necho "Claude is disabled in install mode (run.sh --install)." >&2\nexit 1\n' \
        > "$INSTALL_DIR/claude-disabled"
    chmod 755 "$INSTALL_DIR/claude-disabled"
    echo "Install mode: the package directory is writable and Claude is disabled."
    echo "Install Python packages with pip and R packages with install.packages()."
    apptainer exec --containall --cleanenv --workdir "$INSTALL_DIR/tmp" \
      --home "$INSTALL_DIR/home:/home/$NAME" \
      -B "$INSTALL_DIR/claude-disabled:/usr/local/bin/claude:ro" \
      --cwd "$WD" -B "$APP_DIR/packages:/opt/app" "${BINDS[@]}" \
      "$APP_DIR/container.sif" bash -i
    exit $?
fi

## Each project gets its own home and /tmp, kept outside every directory
## Claude can reach (so Claude's sandbox still protects ~/.claude settings).
## A project is the git repository containing the working directory, or the
## working directory itself; its state lives in $APP_DIR/projects/<name>-<hash>.
PROJECT=$(git -C "$WD" rev-parse --show-toplevel 2>/dev/null) && PROJECT=$(realpath "$PROJECT") || PROJECT=$WD
PROJECT_ID="$(basename "$PROJECT")-$(printf '%s' "$PROJECT" | sha256sum | cut -c1-12)"
STATE_DIR="$APP_DIR/projects/$PROJECT_ID"
mkdir -p "$STATE_DIR/tmp"
printf '%s\n' "$PROJECT" > "$STATE_DIR/path"
## a new project's home starts as a copy of the home template
if [ ! -d "$STATE_DIR/home" ]; then
    mkdir -p "$APP_DIR/home-template"
    cp -a "$APP_DIR/home-template" "$STATE_DIR/home"
    echo "Created a new home for '$PROJECT' in '$STATE_DIR/home'."
fi

## Claude Code's own sandbox (bubblewrap, settings in managed-settings.json)
## runs inside the container, so Bash commands Claude runs are also limited
## to allowed network domains. Bubblewrap cannot bind-mount apptainer's root,
## which apptainer marks unbindable, so the shell starts in a nested mount
## namespace where the root is made private (as a mapped root user), then
## switches back to your own user id. /dev/full is needed by bubblewrap.
APPTAINERENV_CLAUDE_CODE_OAUTH_TOKEN=$(cat "$TOKEN_FILE") \
apptainer exec --containall --cleanenv --workdir "$STATE_DIR/tmp" \
  --home "$STATE_DIR/home:/home/$NAME" -B /dev/full \
  --cwd "$WD" -B "$APP_DIR/packages:/opt/app:ro" "${BINDS[@]}" \
  "$APP_DIR/container.sif" bash -c '
    exec unshare --map-root-user --mount --propagation private \
      unshare --user --map-user="$(id -u)" --map-group="$(id -g)" bash -i'
