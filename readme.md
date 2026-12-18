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
never reach another. A project is the git repository containing
the current directory, or the current directory if it is not in one.
They are kept in `~/.local/share/claudetainer/projects/<name>-<hash>`,
outside any directory Claude can access.

A new project's home starts as a copy of
`~/.local/share/claudetainer/home-template`.
Put anything every project should have there
(e.g. `.bashrc`, `.claude/CLAUDE.md`, `.claude/settings.json`).
Changes to the template apply only to projects started afterwards.

To delete the home and `/tmp` of projects whose directories no longer exist:

```
bash clean.sh
```

## Network sandbox

Claude Code's own sandbox runs inside the container,
so commands Claude runs can reach only the domains listed in
`managed-settings.json` (Claude asks before using any other domain).
The file is copied into the image as Claude Code's managed settings,
which Claude cannot change; rerun `bash install.sh` after editing it.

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

### Ad hoc installs

The package directory is read-only in normal runs,
so neither you nor Claude can install packages there.
To install packages by hand, start the container in install mode:

```
bash run.sh --install [dir ...]
```

This gives a shell in which the package directory is writable
and Claude is disabled: the token is not passed in and the
`claude` command only prints an error. The shell also uses a
temporary copy of the home template rather than the project's home,
which Claude could have changed.
In it, install Python packages with `pip install`
and R packages with `install.packages()`, `BiocManager::install()`
or `remotes::install_github()`.
They are available in later normal runs.
To keep a record of them, add them to `requirements.txt` or `r-packages.csv` as well.

## Troubleshooting

### `ERROR  : Installation issue: starter-suid doesn't have setuid bit set`

If `run.sh` fails with this error,
then apptainer may need the `--fakeroot` option to run successfully.

```
apptainer exec --fakeroot -B ... 
```

