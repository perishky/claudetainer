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
bash run.sh [dir ...]
```

Claude can access the current working directory
and any additional directories given as arguments
(but not your home directory or `/`).
Git commits made in the container use the name and email
from your global git configuration.

## Troubleshooting

### Installing additional Python packages

Python packages are installed in a virtual environment
(`/opt/app/venv`) that is active in the container,
so additional packages can be installed with pip,
e.g. `pip install ipython`.

### `ERROR  : Installation issue: starter-suid doesn't have setuid bit set`

If `run.sh` fails with this error,
then apptainer may need the `--fakeroot` option to run successfully.

```
apptainer exec --fakeroot -B ... 
```

