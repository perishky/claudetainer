# claudetainer

## Installation

```
bash install.sh
bash install-tools.sh
```

```
claude setup-token
bash save-token.sh 
```

## Start the container

```
bash run.sh
```

## Troubleshooting

### Installing additional Python packages

To install additional python packages,
use `--target /opt/bin/user-python` with pip3,
e.g. `pip3 install --target /opt/bin/user-python ipython`.

### `ERROR  : Installation issue: starter-suid doesn't have setuid bit set`

If `run.sh` fails with this error,
then apptainer may need the `--fakeroot` option to run successfully.

```
apptainer run --fakeroot -B ... 
```

