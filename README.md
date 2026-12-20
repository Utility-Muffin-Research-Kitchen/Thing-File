# Thing-File

Thing-File is UMRK's Jawaka-launchable fork of
[LoveRetro/NextCommander](https://github.com/LoveRetro/NextCommander), itself
an OpenDingux-oriented DinguxCommander fork.

It remains a two-pane commander-style file manager with the upstream operation
set: browse, view, edit text, view images, copy, move, symlink, rename, delete,
create directories, inspect disk usage, and execute files.

## UMRK changes

- app identity renamed to `Thing-File`
- binary renamed to `thing-file`
- native macOS preview build
- Miniloong Pocket 1 and RG DS Plus builds through the UMRK xylem-toolchain image
- local UMRK input adapter mirroring Catastrophe's virtual button model
- Jawaka `Thing-File.pak` package generation and Leaf-owned staging to
  `Apps/<platform>/`

## Build

```sh
make native
make package-native
make mlp1
make package-mlp1
make package-platform PLATFORM=mlp1
```

`package-platform PLATFORM=mlp1` (or `rgdsplus`) is the target Leaf dispatches
when staging Thing-File to a device.

## Run Desktop Preview

```sh
make run-native
```

Desktop controls follow Catastrophe's development mapping:

- arrows: move
- `A`: open/input
- `B`: parent/cancel
- `X`: selected-item operations
- `Y` or `H`: system menu
- `L` / `R`: page up/down
- `;` / `T`: page up/down trigger aliases
- `Space`: select highlighted item
- `Enter`: open source path in destination panel
- `Q`: quit from the main panel

On the handhelds, raw Leaf Gamepad button indices are normalized before they
reach the upstream Commander windows.

## Jawaka Package

`make package-native` or `make package-mlp1` creates:

```text
build/package/Thing-File.pak/          # native package
build/mlp1/package/Thing-File.pak/     # MLP1 package
  bin/thing-file
  launch.sh
  pak.json
  res/
```

`launch.sh` writes a temporary config with the active left/right panel defaults:

- left panel: `SDCARD_PATH`
- right panel: the second SD card (`UMRK_SECONDARY_SDCARD_PATH`) on the
  handhelds when there is one, otherwise `UMRK_PLATFORM_PATH` (or `SYSTEM_PATH`)

It sources `$SDCARD_PATH/.system/leaf/platforms/$PLATFORM/launcher/env.sh`
when present. Direct
launches can still override the panels with `UMRK_THING_FILE_LEFT` and
`UMRK_THING_FILE_RIGHT`.

To try a build on a unit, stage it over SSH from the sibling `Leaf` checkout:

```sh
make package-platform PLATFORM=mlp1
make -C ../Leaf xylem-stage XYLEM_STAGE_FLAGS="--pak $PWD/build/mlp1/package/Thing-File.pak"
```

For an RG DS Plus, build with `PLATFORM=rgdsplus` and add
`XYLEM_PLATFORM=rgdsplus`. Leaf's `--bundled` stages Thing-File with the other
bundled apps.

## Upstream And License Notes

Upstream history and credits are intentionally preserved. The upstream
repository does not currently publish GitHub license metadata or a `LICENSE`
file, so this fork does not add a new blanket license for the imported source.

See `README.txt` for the original DinguxCommander readme and credits.
