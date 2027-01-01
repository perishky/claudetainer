# claudetainer

Claudetainer is an apptainer solution for running Claude in a 
sandbox that has access to only the current working directory, 
directories for Python and R packages, a directory 
for saving Claude configurations and any 
additionally specifically requested directories. 
Claude authentication is by saved token.

## Installation

Configure directories and Claude version with `config.env` if desired. 
Defaults should work.
Changes to `config.env` take effect only after rerunning `bash install.sh`,
because the file is copied into the container image.

`install.sh` builds the image.
`install-tools.sh` installs the Python packages listed in `requirements.txt`
and the R packages listed in `r-packages.csv`
into a package directory outside the image.

```
bash install.sh
bash install-tools.sh
```

## Authenticate

Generate a token from an existing Claude installation, 
and then save it for authentication later.

> This requires a working version of claude code.
> Installation instructions can be found here:
> https://code.claude.com/docs/en/overview

```
claude setup-token
bash save-token.sh 
```

## Start the container

```
bash run.sh [--install] [dir ...]
```

Claude can access the current working directory
and any additional directories given as arguments.
`run.sh` refuses any directory that contains your home directory
(e.g. `/`, `/home`, your home itself, or on WSL `/mnt/c` and your Windows profile),
and any directory inside a protected location
(`~/.ssh`, `~/.config`, `~/.claude`, `~/.local/share`, this repo, and similar).
Git commits made in the container use the name and email from your global git configuration.

## Per-project home and /tmp

Each project gets its own home directory and `/tmp`, so settings,
shell history and temporary files made in one project
never reach another. A project is the current directory.
They are kept in `~/.local/share/claudetainer/projects/<name>-<hash>`.

A new project's home starts as a copy of
`~/.local/share/claudetainer/home-template`.
Put anything every project should have there
(e.g. `.bashrc`, `.claude/CLAUDE.md`, `.claude/settings.json`).
Changes to the template apply only to projects started afterwards.

To delete the home and `/tmp` of projects whose directories no longer exist:

```
bash clean.sh
```

## How the sandboxing works

Two sandboxes are layered, each covering what the other does not.

**The apptainer container** limits what Claude
can see on disk, i.e. the directories described above,
the per-project home and `/tmp`, and the package directory
(read-only except in install mode).
It also hides the host's processes and environment variables.
It does not limit the network.

**Claude Code's own sandbox** runs inside the container
and confines each Bash command Claude runs.
Such commands can reach only the domains listed in
`managed-settings.json`.
They also cannot change Claude's settings files
or run outside the sandbox.
`managed-settings.json` is copied read-only 
into the image as Claude Code's
managed settings. 
It can be changed only by editing it and rerunning 
`bash install.sh`.

## Installing packages

### Package lists

`requirements.txt` lists the Python packages to install, in pip's format.

`r-packages.csv` lists the R packages to install, one per row,
with a header row and two columns:

- `package`: the package name
- `source`: `cran`, `bioconductor`, or for GitHub packages the repository,
  e.g. `perishky/meffil` or `mlr-org/mlr3extralearners@*release`

```
package,source
ggplot2,cran
biomaRt,bioconductor
meffil,perishky/meffil
```

After editing either file, rerun the following (already installed packages are skipped):

```
bash install-tools.sh
```

### Ad hoc package installs

The package directory is read-only in normal runs,
so neither you nor Claude can install packages there.
To install packages by hand, start the container in install mode:

```
bash run.sh --install [dir ...]
```

This provides a shell in which the package directory is writable
and the `claude` command only prints an error. 

In it, Python packages can be installed with `pip install`
and R packages within R as usual.
Any installed packages will be available in later normal runs.

Packages can be added to
`requirements.txt` or `r-packages.csv` to ensure 
inclusion with later installations.

## Troubleshooting

### `ERROR  : Installation issue: starter-suid doesn't have setuid bit set`

If `run.sh` fails with this error,
then apptainer may need the `--fakeroot` option to run successfully.

```
apptainer exec --fakeroot -B ... 
```

### Claude Code refuses to start because the sandbox is unavailable

Claude Code's sandbox needs the host to allow unprivileged user namespaces which some systems (e.g. some HPC clusters) disable.
To check, run this on the host; it should print `ok`:

```
unshare --user --map-root-user --mount true && echo ok
```

Removing the sandbox settings from `managed-settings.json` would let
Claude start, but Bash commands could then reach any network address.

### Copy from and paste to Claude Code

Mouse functions require holding the `Shift` key.

Paste is available via `Ctrl+Shift+v`. 
